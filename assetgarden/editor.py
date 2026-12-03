"""`ag edit <section>`: a top-view section editor in the browser, served from this machine only.

The page (assetgarden/editor_static/) loads the section's YAML as JSON, together with the imported assets'
footprints and the neighbouring sections (drawn faintly beyond the tile edge). Saving validates the section,
writes godot/world/sections/<name>.yaml and rebuilds <name>.tscn. "Walk it" saves and opens the section in
Godot.

Opened from the game (E in `ag world` or `ag walk`, world/editor_link.gd, with `--from-game`) there is no "Walk
it": the game reloads the section by itself when it is saved. The page marks where you stood ("you are here",
`--at`), and the game moves that mark (POST /api/here) when E is pressed again in the same section. The page polls
GET /api/here, which also tells the server the page is still open. `--url-file` gets the page's address once it is
served, and `--parent-pid` stops the editor when the game that started it has gone.
"""
from __future__ import annotations

import json
import os
import socket
import subprocess
import sys
import threading
import time
import webbrowser
from http import HTTPStatus
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

from pydantic import ValidationError

from . import footprint, foreground, sections, terrain
from . import world as worldmap
from .manifest import ROOT

STATIC = Path(__file__).parent / "editor_static"
MANIFEST = ROOT / "godot" / "assets" / "manifest.json"
STEP = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}
TYPES = {".html": "text/html; charset=utf-8", ".js": "text/javascript; charset=utf-8", ".css": "text/css; charset=utf-8"}


def section_json(sec: sections.Section) -> dict:
    return json.loads(sec.model_dump_json())


def asset_catalogue(known: dict[str, str]) -> list[dict]:
    """Imported assets with their size in metres: w across (x), d front to back (z), h tall, and the base where
    they meet the ground (bw x bd, centred at bx, bz; a tree's trunk rather than its canopy)."""
    if not MANIFEST.exists():
        return []
    out = []
    for e in json.loads(MANIFEST.read_text("utf-8")):
        dims = e.get("dims_m") or {}
        s = e.get("size_m", 1.0)
        a = {"id": e["id"], "group": e.get("group") or known.get(e["id"], ""), "category": e.get("category", ""),
             "w": dims.get("x", s), "d": dims.get("y", s), "h": dims.get("z_up", s)}
        base = footprint.cached_base(MANIFEST.parent / f"{e['id']}.glb")
        a.update(base or {"bw": a["w"], "bd": a["d"], "bx": 0.0, "bz": 0.0})
        out.append(a)
    return sorted(out, key=lambda a: (a["group"], a["id"]))



def _wettest(a: float | None, b: float | None) -> float | None:
    """The higher of two water levels, either of which may be None."""
    return b if a is None else a if b is None else max(a, b)

PAGE_OPEN_S = 4.0  # the page polls /api/here every 1.5 s: polled within this long, it is still open


class Editor:
    def __init__(self, name: str, godot_cmd: list[str] | None, known: dict[str, str],
                 here: dict | None = None, from_game: bool = False):
        self.name = name
        self.godot_cmd = godot_cmd
        self.known = known
        self.here = here  # {x, z, yaw}: where the walker stood (section frame, yaw in degrees), or None
        self.here_seq = 0  # bumped each time the game moves it
        self.from_game = from_game
        self.page_seen = 0.0  # time.monotonic() of the page's last poll
        self.world = worldmap.load_world()
        entry = next((s for s in self.world.sections if s.name == name), None)
        if entry is None:
            raise ValueError(f"{name} is not in world.yaml; add it there (with its grid cell) first")
        self.grid = entry.grid
        self.path = worldmap.section_file(name)

    def load(self) -> sections.Section:
        if self.path.exists():
            return sections.load(self.path)
        return sections.Section(name=self.name)  # a new, empty section

    def neighbours(self) -> list[dict]:
        out = []
        for edge, (dx, dy) in STEP.items():
            cell = (self.grid[0] + dx, self.grid[1] + dy)
            other = next((s for s in self.world.sections if tuple(s.grid) == cell), None)
            if other is None:
                continue
            f = worldmap.section_file(other.name)
            data = section_json(sections.load(f)) if f.exists() else None
            # offset of the neighbour's origin in this section's frame (rows run north, which is -z)
            out.append({"edge": edge, "name": other.name, "offset": [dx * sections.TILE_M, -dy * sections.TILE_M],
                        "section": data})
        return out

    def ground(self, sec: sections.Section | None = None) -> dict:
        """The section's ground for the editor: heights on the 1 m grid (row by row from the north edge) and the
        water level over each sample (None where there is no lake or stream), as `ag world` builds them."""
        loaded = worldmap.load_sections(self.world)
        loaded[self.name] = sec or self.load()
        world = worldmap.terrain_world(self.world, loaded)
        entry = next(s for s in self.world.sections if s.name == self.name)
        ox, oz = worldmap.origin(entry)
        try:
            lakes = worldmap.lake_areas(self.world, world)
        except ValueError:
            lakes = []  # a spilling lake: `ag world` reports it
        tile = terrain.sample_tile(world, (ox, oz))
        n, s = terrain.GRID_N, terrain.GRID_STEP_M
        water = [_wettest(terrain.water_level(lakes, ox - sections.HALF + i * s, oz - sections.HALF + j * s),
                          world.stream_level(ox - sections.HALF + i * s, oz - sections.HALF + j * s))
                 for j in range(n) for i in range(n)]
        return {"n": n, "heights": tile.heights, "water": water}

    def state(self) -> dict:
        return {"section": section_json(self.load()), "assets": asset_catalogue(self.known),
                "neighbours": self.neighbours(), "tile": sections.TILE_M, "file": str(self.path.relative_to(ROOT)),
                "can_walk": self.godot_cmd is not None and not self.from_game, "from_game": self.from_game,
                "here": self.here, "here_seq": self.here_seq, "ground": self.ground()}

    def poll_here(self) -> dict:
        self.page_seen = time.monotonic()
        return {"here": self.here, "here_seq": self.here_seq}

    def move_here(self, data: dict) -> dict:
        """The game moved "you are here". Says whether the page is open to show it (if not, the game opens it)."""
        self.here = {"x": float(data["x"]), "z": float(data["z"]), "yaw": float(data.get("yaw", 0.0))}
        self.here_seq += 1
        return {"ok": True, "page_open": time.monotonic() - self.page_seen < PAGE_OPEN_S}

    def save(self, data: dict) -> dict:
        sec = sections.Section(**data)
        if sec.name != self.name:
            raise ValueError(f"name must stay {self.name}")
        sections.save(sec, self.path)
        loaded = worldmap.load_sections(self.world)
        loaded[self.name] = sec
        self.path.with_suffix(".tscn").write_text(worldmap.scene_text(self.world, self.name, loaded), "utf-8", newline="\n")
        catalogue = {a["id"] for a in asset_catalogue(self.known)}
        problems = sec.problems() + [f"{i} is not imported" for i in sorted(sec.asset_ids() - catalogue)]
        return {"ok": True, "problems": problems, "ground": self.ground(sec)}

    def walk(self) -> None:
        worldmap.write_json(self.world)
        worldmap.build_scenes(self.world)
        proc = subprocess.Popen([*self.godot_cmd, "res://world/world.tscn", "--", f"--section={self.name}",
                                 f"--edit-with={Path(sys.executable).as_posix()}"])
        foreground.bring_to_front_later(proc.pid)  # otherwise it opens behind the browser


def make_handler(editor: Editor):
    class Handler(BaseHTTPRequestHandler):
        def log_message(self, *args):  # quiet
            pass

        def _send(self, status, body: bytes, ctype: str):
            self.send_response(status)
            self.send_header("Content-Type", ctype)
            self.send_header("Content-Length", str(len(body)))
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            self.wfile.write(body)

        def _json(self, status, obj):
            self._send(status, json.dumps(obj).encode("utf-8"), "application/json")

        def do_GET(self):
            if self.path == "/api/here":
                return self._json(HTTPStatus.OK, editor.poll_here())
            if self.path == "/api/state":
                try:
                    return self._json(HTTPStatus.OK, editor.state())
                except Exception as e:
                    return self._json(HTTPStatus.INTERNAL_SERVER_ERROR, {"error": str(e)})
            name = "index.html" if self.path in ("/", "/index.html") else self.path.lstrip("/")
            f = STATIC / name
            if "/" in name or "\\" in name or not f.is_file():
                return self._send(HTTPStatus.NOT_FOUND, b"not found", "text/plain")
            self._send(HTTPStatus.OK, f.read_bytes(), TYPES.get(f.suffix, "application/octet-stream"))

        def do_POST(self):
            # only same-origin requests (the page itself); refuses posts from other sites open in the browser
            origin = self.headers.get("Origin")
            if origin and origin != f"http://{self.headers.get('Host')}":
                return self._json(HTTPStatus.FORBIDDEN, {"error": "cross-origin request refused"})
            length = int(self.headers.get("Content-Length") or 0)
            try:
                data = json.loads(self.rfile.read(length) or b"{}")
                if self.path == "/api/here":
                    return self._json(HTTPStatus.OK, editor.move_here(data))
                if self.path == "/api/save":
                    return self._json(HTTPStatus.OK, editor.save(data))
                if self.path == "/api/walk":
                    if editor.godot_cmd is None:
                        raise ValueError("Godot is not configured")
                    result = editor.save(data)
                    editor.walk()
                    return self._json(HTTPStatus.OK, result)
                return self._json(HTTPStatus.NOT_FOUND, {"error": "unknown"})
            except ValidationError as e:
                msgs = [f"{'.'.join(str(x) for x in err['loc'])}: {err['msg']}" for err in e.errors()]
                return self._json(HTTPStatus.BAD_REQUEST, {"error": "; ".join(msgs)})
            except Exception as e:
                return self._json(HTTPStatus.BAD_REQUEST, {"error": str(e)})

    return Handler


class ExclusiveServer(ThreadingHTTPServer):
    """An HTTP server that will not share its port. The standard one sets SO_REUSEADDR, which on Windows lets
    a second server bind a port another is already listening on (both then answer, at random), so a second
    `ag edit` would silently take over the first one's port instead of moving to the next."""
    allow_reuse_address = False

    def server_bind(self) -> None:
        if hasattr(socket, "SO_EXCLUSIVEADDRUSE"):  # Windows
            self.socket.setsockopt(socket.SOL_SOCKET, socket.SO_EXCLUSIVEADDRUSE, 1)
        super().server_bind()


def bind(handler, port: int, tries: int = 20) -> ExclusiveServer:
    """A server on the first free port from `port` on."""
    for p in range(port, port + tries):
        try:
            return ExclusiveServer(("127.0.0.1", p), handler)
        except OSError:
            continue
    raise RuntimeError(f"no free port from {port} to {port + tries - 1}")


def alive(pid: int) -> bool:
    """Whether process `pid` is still running."""
    if sys.platform == "win32":
        import ctypes
        k32 = ctypes.windll.kernel32
        h = k32.OpenProcess(0x1000, False, pid)  # PROCESS_QUERY_LIMITED_INFORMATION
        if not h:
            return False
        code = ctypes.c_ulong()
        ok = k32.GetExitCodeProcess(h, ctypes.byref(code))
        k32.CloseHandle(h)
        return bool(ok) and code.value == 259  # STILL_ACTIVE
    try:
        os.kill(pid, 0)
    except OSError:
        return False
    return True


def end_with(pid: int, server: ThreadingHTTPServer, every: float = 2.0) -> threading.Thread:
    """Stop serving once process `pid` (the game that opened the editor) has gone."""
    def watch():
        while alive(pid):
            time.sleep(every)
        print(f"the game (process {pid}) has closed: stopping the editor", flush=True)
        server.shutdown()
    t = threading.Thread(target=watch, daemon=True)
    t.start()
    return t


def serve(editor: Editor, port: int = 8765, open_browser: bool = True, url_file: Path | None = None,
          parent_pid: int | None = None) -> None:
    server = bind(make_handler(editor), port)
    if server.server_address[1] != port:
        print(f"port {port} is taken (another `ag edit`?), using {server.server_address[1]}", flush=True)
    url = f"http://127.0.0.1:{server.server_address[1]}/"
    print(f"editing {editor.name} at {url}  (Ctrl+C to stop)", flush=True)
    if url_file is not None:
        url_file.parent.mkdir(parents=True, exist_ok=True)
        url_file.write_text(url, "utf-8")
    if parent_pid is not None:
        end_with(parent_pid, server)
    if open_browser:
        threading.Timer(0.5, webbrowser.open, (url,)).start()
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()
