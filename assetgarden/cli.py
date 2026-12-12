"""`ag` command line: concept | mesh | clean | qa | import | run | status | check | ... (see `ag --help`)."""
from __future__ import annotations

import json
import shutil
from pathlib import Path
from typing import Annotated, Optional

import typer
from rich.console import Console
from rich.table import Table

from . import invalidate, review
from .manifest import Asset, Project, concept_prompt, load_project
from .state import STAGES, State

app = typer.Typer(
    no_args_is_help=True,
    help="Local 3D asset pipeline for Godot.",
    # One paragraph per line (rich collapses single newlines). No square brackets: rich reads them as markup.
    epilog=(
        "Options by command (run `ag COMMAND --help` for details):\n\n"
        "concept, mesh, clean, qa, import, run:  --only ID, -g/--group GROUP, -t/--tag TAG (all repeatable), --force\n\n"
        "pick ID SEED\n\n"
        "add ID PROMPT  -g/--group GROUP  -c/--category CATEGORY  -s/--size METRES  -t/--tag TAG\n\n"
        "rename OLD NEW  --dry-run, --no-build\n\n"
        "reroll ASSET PART  --dry-run, --no-build, --same-seeds, --adopt-mesh\n\n"
        "zoo VIEW:  --only ID, -g/--group GROUP, -t/--tag TAG, -c/--category CATEGORY (all repeatable), --shots\n\n"
        "review VIEW:  --only ID, -g/--group GROUP, -t/--tag TAG, -c/--category CATEGORY (all repeatable), --zoo / --no-zoo\n\n"
        "status:  -g/--group GROUP, -t/--tag TAG (repeatable)\n\n"
        "Groups are the files in assets/ (assets/street.yaml is group street); tags are the `tags:` lists on entries.\n\n"
        "compare A B:  side-by-side QA numbers for two assets, then the zoo on both (--no-zoo to skip)\n\n"
        "world SECTION:  walk the world (or one section) in first person; --check, --shots\n\n"
        "new NAME --next-to SECTION --side SIDE:  start a section beside another; -d DESCRIPTION, --theme\n\n"
        "bench SECTION:  render numbers for a section (default: a generated dense woods tile); --scale, --world\n\n"
        "sounds:  build the ambient sounds (synthesized, or your files in sounds/); --force\n\n"
        "VIEW is one of: all, new, latest, pending, approved, rejected (zoo defaults to all, review to new)"
    ),
)
console = Console()

Only = Annotated[Optional[list[str]], typer.Option("--only", help="Asset ids to process (repeatable).")]
Force = Annotated[bool, typer.Option("--force", help="Re-run even if the stage is already done.")]
Group = Annotated[Optional[list[str]], typer.Option("--group", "-g", help="Only assets in these groups (repeatable); a group is a file in assets/.")]
Tag = Annotated[Optional[list[str]], typer.Option("--tag", "-t", help="Only assets with any of these tags (repeatable).")]


def _select(project: Project, only: list[str] | None, group: list[str] | None = None,
            tag: list[str] | None = None) -> list[Asset]:
    """--only picks ids; --group and --tag then narrow the selection (several values of one = any of them)."""
    known = {a.id: a for a in project.assets}
    missing = [i for i in only or [] if i not in known]
    if missing:
        raise typer.BadParameter(f"unknown asset ids: {missing}")
    groups = sorted({a.group for a in project.assets})
    bad = [g for g in group or [] if g not in groups]
    if bad:
        raise typer.BadParameter(f"unknown groups {bad}; choose from {', '.join(groups)}")
    tags = sorted({t for a in project.assets for t in a.tags})
    bad = [t for t in tag or [] if t not in tags]
    if bad:
        raise typer.BadParameter(f"unknown tags {bad}; in use: {', '.join(tags) or 'none'}")
    chosen = [known[i] for i in only] if only else list(project.assets)
    if group:
        chosen = [a for a in chosen if a.group in group]
    if tag:
        chosen = [a for a in chosen if set(a.tags) & set(tag)]
    if (group or tag) and not chosen:
        console.print("[yellow]no assets match that selection.[/]")
        raise typer.Exit(1)
    return chosen


def _run_stage(stage: str, only: list[str] | None, force: bool, group: list[str] | None = None,
               tag: list[str] | None = None) -> None:
    from . import stages

    project = load_project()
    state = State(project.config.data_root)
    runner = getattr(stages, stage)
    selected = _select(project, only, group, tag)
    todo = [a for a in selected if force or not state.done(a.id, stage)]
    skipped = len(selected) - len(todo)
    console.print(f"[bold]{stage}[/]: {len(todo)} to run, {skipped} already done")
    if todo:
        runner.run(project, state, todo)


@app.command()
def concept(only: Only = None, force: Force = False, group: Group = None, tag: Tag = None):
    """Stage 1: generate concept images from the style bible."""
    _run_stage("concept", only, force, group, tag)


@app.command()
def mesh(only: Only = None, force: Force = False, group: Group = None, tag: Tag = None):
    """Stage 2: image-to-3D with PBR textures."""
    _run_stage("mesh", only, force, group, tag)


@app.command()
def clean(only: Only = None, force: Force = False, group: Group = None, tag: Tag = None):
    """Stage 3: Blender cleanup, bake, collision, GLB export."""
    _run_stage("clean", only, force, group, tag)


@app.command()
def rig(only: Only = None, force: Force = False, group: Group = None, tag: Tag = None):
    """Stage 3b: rig and animate the assets that have `rig:` (SkinTokens, then Blender); docs/rigging.md."""
    _run_stage("rig", only, force, group, tag)


@app.command()
def qa(only: Only = None, force: Force = False, group: Group = None, tag: Tag = None):
    """Stage 4: turntable renders, metrics, contact sheet."""
    _run_stage("qa", only, force, group, tag)


@app.command(name="import")
def import_(only: Only = None, force: Force = False, group: Group = None, tag: Tag = None):
    """Stage 5: copy GLBs into the Godot project and run headless import."""
    _run_stage("godot_import", only, force, group, tag)


@app.command()
def run(only: Only = None, force: Force = False, group: Group = None, tag: Tag = None):
    """Run all stages in order, batch-by-stage. Assets marked `rejected` or edited since their last build are reset first."""
    project = load_project()
    state = State(project.config.data_root)
    review.observe(project, state)  # notice approvals before a rebuild changes the build time
    selected = _select(project, only, group, tag)
    if group or tag:
        only = [a.id for a in selected]  # the stages below then work on exactly this selection
    invalidate.apply(project, state, selected, log=console.print)
    for fn in (concept, mesh, clean, rig, qa, import_):
        fn(only=only, force=force)


@app.command()
def pick(asset_id: str, seed: int):
    """Choose which concept image (seed) an asset is built from. Resets mesh and later stages."""
    project = load_project()
    parent = next((a for a in project.assets if asset_id == a.id or asset_id.startswith(a.id + "__")), None)
    if parent is None or (asset_id != parent.id and asset_id not in {p.id for p in parent.part_assets()}):
        raise typer.BadParameter(f"unknown asset id: {asset_id} (parts are <asset>__<part>)")
    if parent.parts and asset_id == parent.id:
        raise typer.BadParameter(f"{asset_id} is built from parts; pick a part: "
                                 f"{', '.join(p.id for p in parent.part_assets())}")
    state = State(project.config.data_root)
    image = state.asset_dir(asset_id) / "concept" / f"seed_{seed}_cut.png"
    if not image.exists():
        raise typer.BadParameter(f"no concept image for seed {seed} ({image})")
    info = {k: v for k, v in state.get(asset_id).get("concept", {}).items() if k not in ("ok", "at")}
    state.mark(asset_id, "concept", True, **{**info, "chosen_seed": seed})
    state.reset(asset_id, "mesh")
    if parent.id != asset_id:  # a part changed: the parent must redo mesh onward too
        state.reset(parent.id, "mesh")
    # The mesh stage skips assets whose raw GLB exists, so remove the one built from the old seed.
    (state.asset_dir(asset_id) / "mesh" / "raw.glb").unlink(missing_ok=True)
    console.print(f"{asset_id}: concept seed {seed} chosen; run `ag run --only {parent.id}` to rebuild it")


ZOO_VIEWS = ("all", "new", "latest", "pending", "approved", "rejected")
VIEW_HELP = ("all | new (needs review: pending, rejected, or rebuilt since approved) | "
             "latest (pending + rejected) | pending | approved | rejected")
Category = Annotated[Optional[list[str]], typer.Option("--category", "-c", help="Only these categories (repeatable), e.g. prop_large.")]


def _view(project: Project, state: State, which: str, only: list[str] | None,
          category: list[str] | None, group: list[str] | None = None,
          tag: list[str] | None = None) -> tuple[list[Asset], set[str]]:
    """Assets in a named view, plus the ids that are approved-but-rebuilt-since."""
    if which not in ZOO_VIEWS:
        raise typer.BadParameter(f"unknown view {which!r}; choose from {', '.join(ZOO_VIEWS)}")
    unknown = [c for c in category or [] if c not in project.config.categories]
    if unknown:
        raise typer.BadParameter(f"unknown categories {unknown}; choose from {', '.join(project.config.categories)}")
    rebuilt = review.observe(project, state)
    chosen = _select(project, only, group, tag)  # --only wins over the view, and validates the ids
    if not only:
        if which == "new":
            chosen = [a for a in chosen if review.needs_review(a, rebuilt)]
        elif which == "latest":
            chosen = [a for a in chosen if a.status in ("pending", "rejected")]
        elif which != "all":
            chosen = [a for a in chosen if a.status == which]
    if category:
        chosen = [a for a in chosen if a.category in category]
    return chosen, rebuilt


def _imported_ids() -> set[str]:
    import json

    from .stages.godot_import import GODOT_PROJECT

    f = GODOT_PROJECT / "assets" / "manifest.json"
    if not f.exists():  # nothing imported yet (a new world)
        return set()
    return {e["id"] for e in json.loads(f.read_text("utf-8"))}


def _show_zoo(project: Project, chosen: list[Asset], rebuilt: set[str], filtered: bool,
              shots: bool = False, label: str = "") -> None:
    """Open the zoo (or render screenshots) for the chosen assets that are in the Godot project."""
    import json
    import subprocess
    from pathlib import Path

    from .stages.godot_import import GODOT_PROJECT, godot_exe, run_godot

    cfg = project.config
    imported = _imported_ids()
    ids = [a.id for a in chosen if a.id in imported]
    missing = [a.id for a in chosen if a.id not in imported]
    if missing:
        console.print(f"[yellow]not imported yet, skipped:[/] {', '.join(missing)}")
    if not ids:
        console.print("[yellow]nothing to show[/] for that selection.")
        raise typer.Exit(1)
    args = [f"--ids={','.join(ids)}"] if filtered else []
    # label colours: a rebuilt-since-approved asset is labelled "rebuilt" rather than "approved"
    args.append("--status=" + ",".join(
        f"{a.id}:{'rebuilt' if a.id in rebuilt else a.status}" for a in chosen if a.id in imported))
    console.print(f"zoo: {len(ids)} asset(s){f' ({label})' if label else ''}")
    if shots:
        out = Path(cfg.data_root) / "qa" / "zoo"
        glow = []  # night shots only make sense for assets with emissive parts
        for a in chosen:
            f = State(cfg.data_root).asset_dir(a.id) / "clean" / "metrics.json"
            if f.exists() and json.loads(f.read_text("utf-8")).get("emissive_coverage", 0) > 0:
                glow.append(a.id)
        console.print(f"night shots for {len(glow)} glowing asset(s)")
        res = run_godot(cfg, ["--", f"--shots={out.as_posix()}", f"--glow={','.join(glow)}", *args],
                        Path(cfg.data_root) / "logs" / "godot_zoo.log", timeout_min=5, isolated=True)
        console.print(f"zoo screenshots: {out}" if res.ok else f"[red]zoo failed[/] ({res.killed or res.returncode})")
        raise typer.Exit(0 if res.ok else 1)
    console.print("WASD move, mouse look, Shift run, Space jump, N day/night, Esc release mouse, F11 window/full screen, F10 next monitor. Close the window to exit.")
    subprocess.run([godot_exe(cfg), "--path", str(GODOT_PROJECT), "--fullscreen", *(["--", *args] if args else [])])


def _facts(project: Project, state: State, a: Asset) -> dict[str, str]:
    """One column of the compare table, from the asset's last QA measurement (`-` when it has none)."""
    mf = state.asset_dir(a.id) / "qa" / "measure.json"
    m = json.loads(mf.read_text("utf-8")) if mf.exists() else {}
    cat = project.config.categories[a.category]
    d = m.get("dims_m", {})
    return {
        "category": a.category, "status": a.status, "size_m": f"{a.size_m:g}",
        "parts": ", ".join(p.name for p in a.parts) if a.parts else "-",
        "tris": f"{m['tris']:,} / {cat.tri_budget:,}" if m else "-",
        "dims (x y z m)": f"{d['x']:g} x {d['y']:g} x {d['z_up']:g}" if d else "-",
        "texel px/m": f"{m['texel_density_px_per_m']:,} (want {cat.texel_target:g}+)" if m else "-",
        "open edges": f"{m['boundary_edges']:,}" if m else "-",
        "texture": f"{cat.texture} px",
    }


@app.command()
def compare(
    a: Annotated[str, typer.Argument(help="First asset id.")],
    b: Annotated[str, typer.Argument(help="Second asset id.")],
    zoo_after: Annotated[bool, typer.Option("--zoo/--no-zoo", help="Open the zoo on the two assets (default).")] = True,
):
    """Compare two assets side by side: a table of the QA numbers, then the zoo on just those two.

    Example:  ag compare windmill windmill_capped
    """
    project = load_project()
    state = State(project.config.data_root)
    ids = {x.id: x for x in project.assets}
    for i in (a, b):
        if i not in ids:
            raise typer.BadParameter(f"unknown asset id: {i}")
    fa, fb = (_facts(project, state, ids[i]) for i in (a, b))
    t = Table("", a, b)
    for k in fa:
        t.add_row(k, fa[k], fb[k] if fb[k] == fa[k] else f"[yellow]{fb[k]}[/]")
    console.print(t)
    if zoo_after:
        chosen, rebuilt = _view(project, state, "all", [a, b], None)
        _show_zoo(project, chosen, rebuilt, True, False)


@app.command()
def zoo(
    which: Annotated[str, typer.Argument(help=VIEW_HELP)] = "all",
    only: Only = None,
    category: Category = None,
    group: Group = None,
    tag: Tag = None,
    shots: Annotated[bool, typer.Option("--shots", help="Render screenshots to <data_root>/qa/zoo and exit.")] = False,
):
    """Open the Godot asset zoo to walk around the imported assets in first person.

    Examples:  ag zoo new   |   ag zoo -g market   |   ag zoo -t trial   |   ag zoo --only crate_01 --only bench_park
    """
    project = load_project()
    chosen, rebuilt = _view(project, State(project.config.data_root), which, only, category, group, tag)
    filtered = bool(only or category or group or tag or which != "all")
    _show_zoo(project, chosen, rebuilt, filtered, shots, label=which if which != "all" and not only else "")


@app.command()
def world(
    section: Annotated[Optional[str], typer.Argument(help="Only this section (as named in world.yaml); default: the whole world.")] = None,
    at: Annotated[Optional[str], typer.Option("--at", help="Load the whole world but start in this section (random: one picked at random).")] = None,
    check: Annotated[bool, typer.Option("--check", help="Validate world.yaml and the sections, then exit.")] = False,
    shots: Annotated[bool, typer.Option("--shots", help="Render screenshots along the walk path to <data_root>/qa/world and exit.")] = False,
    hour: Annotated[Optional[float], typer.Option("--hour", min=0, max=24, help="Start at this time of day (0-24; default early afternoon). Screenshots keep the clock stopped there.")] = None,
    weather: Annotated[Optional[str], typer.Option("--weather", help="Fix the weather: fair, overcast, rain or fog (default: it changes on its own). R changes it while walking.")] = None,
    season: Annotated[Optional[str], typer.Option("--season", help="The time of year: spring, summer, autumn or winter (or 0-4). Default: a walk goes on from the last one's day, screenshots are at midsummer. Y changes it while walking.")] = None,
    glow: Annotated[bool, typer.Option("--glow", help="Screenshots with the walker's glow lit (L while walking).")] = False,
    day: Annotated[Optional[int], typer.Option("--day", min=1, help="Start on this day of the walk (default 1): events that come every few nights show on the days they are due.")] = None,
    look: Annotated[Optional[str], typer.Option("--look", help="With --shots: two more pictures looking at X,Z in the section's frame (an event's spot, a new prop).")] = None,
):
    """Walk the world in first person: the sections in world.yaml, placed on their grid of 48 m tiles.

    The walker strolls the section's path on its own; WASD takes over, P resumes strolling, Shift hurries,
    N hurries on to the next part of the day, T stops the clock, G changes the wind, R the weather, Y the season, L lights a warm glow to see by at night, Esc releases the mouse,
    F11 switches between full screen and a window, F10 moves it to the next monitor. Conventions for building sections: docs/sections.md.

    E opens `ag edit` on the section you are in, with where you stand marked; save there and the game swaps the
    section in where you are (any section file that changes, e.g. regenerated by a script, is swapped in too).

    The time of day runs on its own, an hour a minute, and so does the weather (unless --weather fixes it).
    The seasons turn with the days, a week each; a walk goes on from the day the last one reached.

    F picks a section to walk to (Enter), fly to (Shift+Enter: as a bird, on the magic carpet, in a balloon, on a broomstick, as a
    will-o'-the-wisp or as thistledown, Tab switches;
    Space lands) or jump to (Ctrl+Enter);
    `ag walk` sets off to one from the start.

    Examples:  ag world   |   ag world market_lane   |   ag world --at alder_wood   |   ag world --at random   |   ag world --check   |   ag world --hour 5.5 --weather rain   |   ag world --season winter   |   ag world gods_acre --shots --hour 23 --day 2 --look 4,-6
    """
    import subprocess
    from pathlib import Path

    from .stages.godot_import import GODOT_PROJECT, godot_exe, run_godot

    project = load_project()
    if section and at:
        raise typer.BadParameter("give a section to show alone, or --at to start in one, not both", param_hint="--at")
    if at == "random":
        at = _random_section()
    _build_world(project, [s for s in (section, at) if s])
    if check:
        return
    if look is not None:
        if not shots or not section:
            raise typer.BadParameter("--look goes with a section and --shots", param_hint="--look")
        try:
            lx, lz = (float(v) for v in look.split(","))
        except ValueError:
            raise typer.BadParameter("X,Z in the section's frame, e.g. 4,-12.5", param_hint="--look")
    args = (([f"--section={section}"] if section else []) + ([f"--from={at}"] if at else []) + _time_args(hour, weather, season)
            + ([f"--day={day}"] if day is not None else []))
    cfg = project.config
    if shots:
        out = Path(cfg.data_root) / "qa" / "world" / ((section or "all") + (f"_{hour:g}h" if hour is not None else "")
                                                      + (f"_{weather}" if weather else "") + (f"_{season}" if season else "")
                                                      + (f"_d{day}" if day is not None else "") + ("_glow" if glow else ""))
        res = run_godot(cfg, ["res://world/world.tscn", "--", *args, *(["--glow"] if glow else []),
                              *([f"--look={lx:g},{lz:g}"] if look is not None else []), f"--shots={out.as_posix()}"],
                        Path(cfg.data_root) / "logs" / "godot_world.log", timeout_min=5, isolated=True)
        console.print(f"world screenshots: {out}" if res.ok else f"[red]world failed[/] ({res.killed or res.returncode})")
        raise typer.Exit(0 if res.ok else 1)
    console.print("Strolling on its own: WASD take over, P resume, Shift hurry, N next part of the day, T stop the clock, Y next season, J field guide, M map, Q look closer, use or talk (benches, bells, pumps, lanterns, villagers, fishing, shelter from rain...), K finds, Tab journal, errands and progress, C camera (click to take, wheel to zoom), V photo album, Esc release mouse, F11 window/full screen, F10 next monitor, E edit this section.")
    subprocess.run([godot_exe(cfg), "--path", str(GODOT_PROJECT), "--fullscreen", "res://world/world.tscn", "--", *args,
                    _edit_with()])


def _random_section() -> str:
    """A section of world.yaml picked at random (for --at random)."""
    import random

    from . import world as worldmap

    try:
        names = [s.name for s in worldmap.load_world().sections]
    except Exception as e:
        raise typer.BadParameter(f"world.yaml: {e}")
    if not names:
        raise typer.BadParameter("world.yaml lists no sections", param_hint="--at")
    pick = random.choice(names)
    console.print(f"starting at random in [bold]{pick}[/]")
    return pick


def _edit_with() -> str:
    """Tells the game which Python runs `ag edit` when E is pressed (world/editor_link.gd)."""
    import sys
    return f"--edit-with={Path(sys.executable).as_posix()}"


def _build_world(project, sections: list[str]):
    """Check world.yaml (and that each of `sections` is in it), write world.json and rebuild changed scenes."""
    from . import world as worldmap

    try:
        w = worldmap.load_world()
    except Exception as e:
        raise typer.BadParameter(f"world.yaml: {e}")
    names = [s.name for s in w.sections]
    for section in sections:
        if section not in names:
            raise typer.BadParameter(f"unknown section {section!r}; world.yaml lists: {', '.join(names)}")
    try:  # worked out once: problems and write_json both need it, and it takes seconds for the whole world
        ground = worldmap.terrain_world(w, worldmap.load_sections(w))
    except Exception:
        ground = None  # problems() works it out again and says what is wrong
    found = worldmap.problems(w, _imported_ids(), {a.id for a in project.assets}, ground=ground)
    for msg in found:
        console.print(f"[red]{msg}[/]")
    if found:
        raise typer.Exit(1)
    worldmap.write_json(w, ground=ground)
    built = worldmap.build_scenes(w, ground=ground)
    console.print(f"world: {len(names)} section(s): {', '.join(names)}"
                  + (f"; rebuilt {', '.join(f.stem for f in built)}" if built else ""))
    for msg in worldmap.warnings(w, ground=ground):
        console.print(f"[yellow]{msg}[/]")
    return w


def _time_args(hour: Optional[float], weather: Optional[str], season: Optional[str] = None) -> list[str]:
    args = [f"--hour={hour}"] if hour is not None else []
    if weather is not None:
        if weather not in ("fair", "overcast", "rain", "fog"):
            raise typer.BadParameter("fair, overcast, rain or fog", param_hint="--weather")
        args.append(f"--weather={weather}")
    if season is not None:
        try:
            ok = season in ("spring", "summer", "autumn", "winter") or 0 <= float(season) <= 4
        except ValueError:
            ok = False
        if not ok:
            raise typer.BadParameter("spring, summer, autumn, winter or 0-4", param_hint="--season")
        args.append(f"--season={season}")
    return args


@app.command()
def walk(
    start: Annotated[str, typer.Argument(metavar="FROM", help="The section to start in (as named in world.yaml).")],
    to: Annotated[list[str], typer.Argument(metavar="TO...", help="The section to walk to; name several for a tour, walked in turn.")],
    stop: Annotated[bool, typer.Option("--stop", help="Stop near the middle of each section reached (P walks on).")] = False,
    scenic: Annotated[bool, typer.Option("--scenic", help="Prefer ways through sections not walked in yet, over the shortest.")] = False,
    hour: Annotated[Optional[float], typer.Option("--hour", min=0, max=24, help="Start at this time of day (0-24; default early afternoon).")] = None,
    weather: Annotated[Optional[str], typer.Option("--weather", help="Fix the weather: fair, overcast, rain or fog (default: it changes on its own).")] = None,
    season: Annotated[Optional[str], typer.Option("--season", help="The time of year: spring, summer, autumn or winter (or 0-4). Default: it goes on from the last walk's day.")] = None,
):
    """Walk from one section to another (or to several in turn): the shortest way along the walk paths, then on.

    The whole world is loaded. The route is printed at the start, and the info panel (I) shows how far is
    left. WASD takes over as in `ag world`; P or H gives it back and it finds the way again from there.
    Shift hurries it along. F picks somewhere else to walk to, to fly to with Shift+Enter, or to jump to with
    Ctrl+Enter.

    Examples:  ag walk chapel_hill alder_wood   |   ag walk thorn_green reed_lough --hour 19.5
               ag walk thorn_green fairy_ring ladys_well windmill_rise --stop   |   ag walk lakeside duck_mere --scenic
    """
    import subprocess

    from .stages.godot_import import GODOT_PROJECT, godot_exe

    project = load_project()
    _build_world(project, [start, *to])
    args = [f"--from={start}", f"--to={','.join(to)}", *(["--stop"] if stop else []), *(["--scenic"] if scenic else []),
            *_time_args(hour, weather, season)]
    console.print(f"Walking from {start} to {' then '.join(to)}: Shift hurry, WASD take over, P or H hand back"
                  f"{' (and walk on after a stop)' if stop else ''}, I shows how far is left, F somewhere else, J field guide, M map, Q look closer, use or talk (benches, bells, pumps, lanterns, villagers, fishing, shelter from rain...), K finds, Tab journal, errands and progress, C camera (click to take, wheel to zoom), V photo album, F11 window/full screen, F10 next monitor, E edit this section.")
    subprocess.run([godot_exe(project.config), "--path", str(GODOT_PROJECT), "--fullscreen", "res://world/world.tscn", "--", *args,
                    _edit_with()])


@app.command()
def bench(
    section: Annotated[Optional[str], typer.Argument(help="A section from world.yaml; default: a generated dense woods tile.")] = None,
    scale: Annotated[float, typer.Option(help="Generated woods only: scale the number of props; 1 (about 480) fills the tile, below 1 thins it.")] = 1.0,
    whole: Annotated[bool, typer.Option("--world", help="Load the whole world (all sections, the hills, the lakes) and walk SECTION's path in it.")] = False,
):
    """Measure how a section renders: a camera walks its path in Godot (vsync off) and reports frame times,
    draw calls, triangles and objects drawn, and how long startup took. Without a section it benches a
    generated dense woods tile. With --world the section is walked inside the whole world.

    Examples:  ag bench   |   ag bench --scale 2   |   ag bench mill_road   |   ag bench brook_fields --world
    """
    from pathlib import Path

    from . import bench as benchmod
    from . import world as worldmap
    from .stages.godot_import import run_godot

    project = load_project()
    cfg = project.config
    if whole and section is None:
        raise typer.BadParameter("--world needs a section to walk")
    if section is None:
        missing = sorted({i for ids, _, _ in benchmod.WOODS_MIX for i in ids} - _imported_ids())
        if missing:
            raise typer.BadParameter(f"not imported into Godot yet: {', '.join(missing)}")
        n, _ = benchmod.write_stress_scene(scale)
        name = benchmod.BENCH_NAME
        console.print(f"bench: generated {name} with {n} props")
    else:
        w = worldmap.load_world()
        if section not in [s.name for s in w.sections]:
            raise typer.BadParameter(f"unknown section {section!r}")
        worldmap.write_json(w)
        worldmap.build_scenes(w)
        name = section
    out = Path(cfg.data_root) / "qa" / "bench" / f"{name}{'_world' if whole else ''}.json"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.unlink(missing_ok=True)
    where = f"--section={name}" if whole else f"--scene={name}"
    res = run_godot(cfg, ["res://world/world.tscn", "--", where, f"--bench={out.as_posix()}"],
                    Path(cfg.data_root) / "logs" / "godot_bench.log", timeout_min=5, isolated=True)
    if not out.exists():
        console.print(f"[red]bench failed[/] ({res.killed or res.returncode}); see {Path(cfg.data_root) / 'logs' / 'godot_bench.log'}")
        raise typer.Exit(1)
    r = benchmod.summary(out)
    alone = "in the whole world" if whole else "alone"
    console.print(f"{r['section']} ({alone}, {r['sections']} section(s)): {r['props']} props, {r['frames']} frames "
                  f"at {r['resolution'][0]}x{r['resolution'][1]} on {r['gpu']}")
    console.print(f"  startup        world built in {r['build_ms']:,.0f} ms, first frame {r['first_frame_ms'] / 1000:,.2f} s after launch")
    for key, label in (("frame_ms", "frame ms"), ("cpu_ms", "render CPU ms"), ("gpu_ms", "render GPU ms"),
                       ("draw_calls", "draw calls"), ("triangles", "triangles"), ("objects", "objects")):
        st, fmt = r[key], (",.2f" if key.endswith("_ms") else ",.0f")
        console.print(f"  {label:<14} avg {st['avg']:>12{fmt}}   p95 {st['p95']:>12{fmt}}   max {st['max']:>12{fmt}}")
    console.print(f"  video memory   {r['video_mem_mb']:,g} MB      (full numbers: {out})")


@app.command()
def sounds(
    force: Annotated[bool, typer.Option(help="Rewrite every sound, not only those that changed.")] = False,
):
    """Build the world's ambient sounds into godot/sounds/: synthesized loops (brook, wind, birds, crickets),
    or the file you put in sounds/ under the same name (sounds/brook.ogg replaces the synthesized brook).
    `ag world` does this by itself; run it to see where each sound comes from.

    Examples:  ag sounds   |   ag sounds --force
    """
    from . import sounds as soundsmod
    from .manifest import ROOT

    for sid, where in soundsmod.build(force=force):
        colour = "yellow" if where.startswith("missing") else "green"
        console.print(f"  {sid:<14} [{colour}]{where}[/]")
    console.print(f"supply your own as {soundsmod.SUPPLIED.relative_to(ROOT).as_posix()}/<id>.ogg or .wav "
                  "(a looping sound must loop seamlessly)")


@app.command(name="new")
def new_cmd(
    name: Annotated[str, typer.Argument(help="The new section's name (lowercase, underscores).")],
    next_to: Annotated[str, typer.Option("--next-to", help="An existing section it joins.")],
    side: Annotated[str, typer.Option("--side", help="Which side of --next-to: east, west, north or south.")],
    description: Annotated[str, typer.Option("--description", "-d", help="One line for world.yaml.")] = "",
    theme: Annotated[str, typer.Option(help="Main asset group(s) it draws on, e.g. woods.")] = "",
):
    """Start a section beside an existing one: adds it to world.yaml on the right grid cell and writes its
    YAML with connectors facing the neighbour's, so the roads meet. Then lay it out with `ag edit NAME`.

    Example:  ag new east_woods --next-to mill_road --side east --theme woods -d "Woodland with a track"
    """
    from . import world as worldmap

    w = worldmap.load_world()
    try:
        entry, sec = worldmap.new_section(w, name, next_to, side, theme)
    except ValueError as e:
        raise typer.BadParameter(str(e))
    entry.description = description
    from . import sections as secmod
    secmod.save(sec, worldmap.section_file(name))
    worldmap.add_to_world_yaml(entry)
    joins = ", ".join(f"{c.name} ({c.kind}, {c.width:g} m)" for c in sec.connectors) or "no connectors on that edge"
    console.print(f"{name}: grid {list(entry.grid)}, {side} of {next_to}; joins it at {joins}")
    console.print(f"next: `ag edit {name}` to lay out roads, the walk path and props")


@app.command(name="edit")
def edit_cmd(
    section: Annotated[str, typer.Argument(help="The section to edit, as named in world.yaml.")],
    port: Annotated[int, typer.Option(help="Port for the editor page (the next free one is used if taken).")] = 8765,
    browser: Annotated[bool, typer.Option("--browser/--no-browser", help="Open the page in the browser.")] = True,
    at: Annotated[Optional[str], typer.Option("--at", help="Mark 'you are here' at X,Z[,YAW] (metres in the section, yaw in degrees).")] = None,
    url_file: Annotated[Optional[Path], typer.Option("--url-file", help="Write the page's address to this file once it is served.")] = None,
    parent_pid: Annotated[Optional[int], typer.Option("--parent-pid", help="Stop the editor when this process (the game) ends.")] = None,
    from_game: Annotated[bool, typer.Option("--from-game", help="Opened from the game: no 'Walk it'; the game reloads the section on save.")] = False,
):
    """Edit a section from above in the browser: drag props, buildings, roads and the walk path.

    Saving writes godot/world/sections/<section>.yaml and rebuilds its scene; "Walk it" opens it in Godot.
    A section listed in world.yaml without a file yet starts empty. Ctrl+C stops the editor.

    While walking (`ag world`, `ag walk`), E opens this editor on the section you are in, with where you stand
    marked; save, and the game swaps the section in where you are.

    Examples:  ag edit mill_road   |   ag edit market_lane --port 9000
    """
    from . import editor
    from .stages.godot_import import GODOT_PROJECT, godot_exe

    project = load_project()
    try:
        cmd = [godot_exe(project.config), "--path", str(GODOT_PROJECT), "--fullscreen"]
    except Exception:
        cmd = None
    try:
        here = None
        if at:
            v = [float(t) for t in at.split(",")]
            if len(v) not in (2, 3):
                raise ValueError("--at takes X,Z or X,Z,YAW")
            here = {"x": v[0], "z": v[1], "yaw": v[2] if len(v) == 3 else 0.0}
        ed = editor.Editor(section, cmd, {a.id: a.group for a in project.assets}, here, from_game)
    except ValueError as e:
        raise typer.BadParameter(str(e))
    editor.serve(ed, port, browser, url_file, parent_pid)


@app.command(name="review")
def review_cmd(
    which: Annotated[str, typer.Argument(help=VIEW_HELP)] = "new",
    only: Only = None,
    category: Category = None,
    group: Group = None,
    tag: Tag = None,
    zoo_first: Annotated[bool, typer.Option("--zoo/--no-zoo", help="Open the zoo on the selection first (default), or skip it.")] = True,
):
    """Walk through the assets awaiting review: look at them in the zoo, then approve or reject each.

    Approving or rejecting edits `status` in the asset's assets/<group>.yaml for you. Rejected assets are rebuilt by the next `ag run`.
    """
    project = load_project()
    state = State(project.config.data_root)
    chosen, rebuilt = _view(project, state, which, only, category, group, tag)
    imported = _imported_ids()
    todo = [a for a in chosen if a.id in imported]
    unbuilt = [a.id for a in chosen if a.id not in imported]
    if unbuilt:
        console.print(f"[yellow]not built yet, skipped:[/] {', '.join(unbuilt)}")
    if not todo:
        console.print("[green]nothing to review.[/]")
        return
    t = Table("asset", "group", "category", "status", "note")
    for a in todo:
        t.add_row(a.id, a.group, a.category, a.status, "rebuilt since approved" if a.id in rebuilt else "")
    console.print(t)
    if zoo_first:
        console.print("Opening the zoo on these; close the window when you have looked, then answer the prompts.")
        _show_zoo(project, todo, rebuilt, filtered=True, label=which)
    counts = {"approved": 0, "rejected": 0, "skipped": 0}
    for i, a in enumerate(todo, 1):
        note = ", rebuilt since approved" if a.id in rebuilt else ""
        choice = ""
        while choice not in ("a", "r", "s", "q"):
            try:
                reply = typer.prompt(f"[{i}/{len(todo)}] {a.id} ({a.status}{note})  [a]pprove / [r]eject / [s]kip / [q]uit", default="s")
            except typer.Abort:
                reply = "q"
            choice = reply.strip().lower()[:1]
        if choice == "q":
            break
        if choice == "s":
            counts["skipped"] += 1
            continue
        new = "approved" if choice == "a" else "rejected"
        if not review.set_status(a.id, new):
            console.print(f"[red]could not find {a.id} in assets/; edit its status by hand[/]")
            continue
        if new == "approved":
            review.mark_reviewed(state, a)
        counts[new] += 1
        console.print(f"  {a.id}: {new}")
    console.print(f"approved {counts['approved']}, rejected {counts['rejected']}, skipped {counts['skipped']}")
    if counts["rejected"]:
        console.print("run `ag run` to rebuild the rejected assets from new seeds")


@app.command()
def add(
    asset_id: Annotated[str, typer.Argument(help="Lowercase id: letters, digits, underscores.")],
    prompt_text: Annotated[str, typer.Argument(metavar="PROMPT", help="What to generate, e.g. 'park bench with weathered wood slats'.")],
    group: Annotated[str, typer.Option("--group", "-g", help="Which assets/<group>.yaml to add it to; a new name starts a new group file.")],
    category: Annotated[str, typer.Option("--category", "-c", help="prop_small | prop_medium | prop_large | landmark (see config.yaml).")],
    size: Annotated[float, typer.Option("--size", "-s", help="Real-world size in metres (the main/vertical extent).")],
    tag: Tag = None,
):
    """Append a new asset to a group file in assets/ (validated; the file is left untouched on error)."""
    import json
    import re

    from .manifest import ASSETS_DIR, NAME_RE, ROOT

    if not re.match(NAME_RE, group):
        raise typer.BadParameter(f"invalid group {group!r}: lowercase letters, digits and underscores only")
    path = ROOT / ASSETS_DIR / f"{group}.yaml"
    is_new = not path.exists()
    original = path.read_text(encoding="utf-8") if not is_new else f"# Group: {group}. See assets/README.md.\nassets:\n"
    tags = f" tags: [{', '.join(tag)}]," if tag else ""
    entry = (f"  - {{ id: {asset_id}, category: {category}, size_m: {size:g}, status: pending,{tags} "
             f"prompt: {json.dumps(prompt_text)} }}")
    path.write_text(original.rstrip() + "\n" + entry + "\n", encoding="utf-8", newline="\n")
    try:
        load_project()
    except Exception as e:  # pydantic/yaml errors: restore and report
        if is_new:
            path.unlink()
        else:
            path.write_text(original, encoding="utf-8", newline="\n")
        errs = getattr(e, "errors", None)
        msg = "; ".join(f"{'.'.join(map(str, x['loc'][-1:]))}: {x['msg']}" for x in errs()) if errs else str(e)
        raise typer.BadParameter(msg)
    where = f"{ASSETS_DIR}/{path.name}" + (" (new group)" if is_new else "")
    console.print(f"added [bold]{asset_id}[/] to {where}; run `ag run --only {asset_id}` to build it")


@app.command()
def rename(
    old: Annotated[str, typer.Argument(help="Current asset id.")],
    new: Annotated[str, typer.Argument(help="New id: lowercase letters, digits, underscores.")],
    dry_run: Annotated[bool, typer.Option("--dry-run", help="Show what would change and exit.")] = False,
    no_build: Annotated[bool, typer.Option("--no-build", help="Rename only; skip the rebuild (the next `ag run` does it).")] = False,
):
    """Rename an asset id everywhere, then rebuild it under the new name.

    Updates its entry in assets/<group>.yaml, the data folders (including parts), the ids in each state.json and removes the old
    id's files from the Godot project. Meshes are kept, so nothing is re-meshed: the clean, qa and import
    stages re-run, which takes a few minutes. An approved asset stays approved.
    """
    from . import rename as rn

    project = load_project()
    try:
        plan = rn.make_plan(project, old, new)
    except rn.RenameError as e:
        raise typer.BadParameter(str(e))
    for line in plan.describe():
        console.print(("would: " if dry_run else "") + line)
    if dry_run:
        return
    rn.apply_plan(plan)
    console.print(f"renamed [bold]{old}[/] -> [bold]{new}[/]")
    if no_build:
        console.print(f"skipped the rebuild; run `ag run --only {new}` to finish")
        return
    run(only=[new], force=False)


@app.command()
def prompt(asset_id: str):
    """Print the composed concept prompt for one asset (no GPU needed)."""
    project = load_project()
    asset = next((a for a in project.assets if a.id == asset_id), None)
    if asset is None:
        raise typer.BadParameter(f"unknown asset id: {asset_id}")
    console.print(concept_prompt(project.style, asset))
    console.print(f"[dim]negative:[/] {project.style.negative_prompt.strip()}")


@app.command()
def status(group: Group = None, tag: Tag = None):
    """Show per-asset stage status (in assets/<group>.yaml order)."""
    project = load_project()
    state = State(project.config.data_root)
    rebuilt = review.observe(project, state)
    t = Table("asset", "group", "category", *STAGES, "manifest", "stale")
    for a in _select(project, None, group, tag):
        s = state.get(a.id)
        cells = ["[green]ok[/]" if s.get(st, {}).get("ok") else "[dim]-[/]" for st in STAGES]
        stale = invalidate.stale_tiers(project, state, a)
        manifest = a.status + ("*" if a.id in rebuilt else "")  # * = rebuilt since you approved it
        t.add_row(a.id, a.group, a.category, *cells, manifest, f"[yellow]{','.join(stale)}[/]" if stale else "")
    console.print(t)
    if rebuilt:
        console.print("[dim]* approved, but rebuilt since; `ag review new` to look again[/]")


@app.command()
def check():
    """Validate manifests and report which external tools are available."""
    project = load_project()
    console.print(f"manifest OK: {len(project.assets)} assets, data root {project.config.data_root}")
    counts: dict[str, int] = {}
    for a in project.assets:
        counts[a.group] = counts.get(a.group, 0) + 1
    console.print("  groups: " + ", ".join(f"{g} ({n})" for g, n in counts.items()))
    for name, configured in (("blender", project.config.blender), ("godot", project.config.godot)):
        found = configured or shutil.which(name)
        console.print(f"  {name}: {found or '[red]not found[/]'}")
    console.print(f"  uv: {shutil.which('uv') or '[red]not found[/]'}")


@app.command()
def reroll(
    asset: Annotated[str, typer.Argument(help="A multi-part asset id.")],
    part: Annotated[str, typer.Argument(help="The part name to re-roll (as in its assets/<group>.yaml, e.g. awning).")],
    dry_run: Annotated[bool, typer.Option("--dry-run", help="Show what would change and exit.")] = False,
    no_build: Annotated[bool, typer.Option("--no-build", help="Reset only; skip the rebuild (the next `ag run` does it).")] = False,
    same_seeds: Annotated[bool, typer.Option("--same-seeds", help="Keep the current seeds (only useful after editing the part's prompt: "
                                                                  "the same seeds then give new images).")] = False,
    adopt_mesh: Annotated[bool, typer.Option("--adopt-mesh", help="Also accept pending size_m/category/tri_budget edits, "
                                                                  "when they were made to this part only.")] = False,
):
    """Re-roll one part of a multi-part asset and keep all the other parts exactly as they are.

    Edit the part's prompt in its assets/<group>.yaml first if you want a different look; either way it gets fresh seeds, a
    new mesh and texture, and the asset is re-assembled and re-checked. Without this command, editing one part's
    prompt makes `ag run` re-roll every part.
    """
    from . import reroll as rr

    project = load_project()
    state = State(project.config.data_root)
    try:
        plan = rr.make_plan(project, state, asset, part, same_seeds=same_seeds, adopt_mesh=adopt_mesh)
    except rr.RerollError as e:
        raise typer.BadParameter(str(e))
    for line in plan.describe():
        console.print(("would: " if dry_run else "") + line)
    if dry_run:
        return
    rr.apply_plan(project, state, plan)
    console.print(f"reset [bold]{plan.part_id}[/]")
    if no_build:
        console.print(f"skipped the rebuild; run `ag run --only {asset}` to finish")
        return
    run(only=[asset], force=False)
