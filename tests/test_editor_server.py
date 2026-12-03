"""The section editor's server keeps its port to itself (assetgarden/editor.py bind), and talks to the world's
E key (world/editor_link.gd): "you are here", and stopping when the game has gone."""
import json
import os
import subprocess
import sys
import threading
import unittest
import urllib.request
from http.server import BaseHTTPRequestHandler

from assetgarden import editor


class EditorPortTest(unittest.TestCase):
    def test_second_server_moves_to_the_next_port(self):
        first = editor.bind(BaseHTTPRequestHandler, 18765)
        try:
            port = first.server_address[1]
            second = editor.bind(BaseHTTPRequestHandler, port)
            try:
                self.assertNotEqual(second.server_address[1], port)
            finally:
                second.server_close()
        finally:
            first.server_close()

    def test_no_free_port_says_which_were_tried(self):
        first = editor.bind(BaseHTTPRequestHandler, 18785)
        try:
            port = first.server_address[1]
            with self.assertRaisesRegex(RuntimeError, f"from {port} to {port}"):
                editor.bind(BaseHTTPRequestHandler, port, tries=1)
        finally:
            first.server_close()


class YouAreHereTest(unittest.TestCase):
    """The world's E key: the game moves "you are here" and learns whether the page is open to show it."""

    def setUp(self):
        ed = editor.Editor.__new__(editor.Editor)  # no world.yaml needed for these endpoints
        ed.here, ed.here_seq, ed.page_seen = {"x": 1.0, "z": 2.0, "yaw": 0.0}, 0, 0.0
        self.ed = ed
        self.server = editor.bind(editor.make_handler(ed), 18805)
        self.url = f"http://127.0.0.1:{self.server.server_address[1]}/api/here"
        threading.Thread(target=self.server.serve_forever, daemon=True).start()
        self.addCleanup(self.server.server_close)
        self.addCleanup(self.server.shutdown)

    def call(self, data=None):
        req = urllib.request.Request(self.url, None if data is None else json.dumps(data).encode())
        with urllib.request.urlopen(req, timeout=5) as r:
            return json.loads(r.read())

    def test_the_game_moves_the_mark_and_the_page_follows(self):
        self.assertFalse(self.call({"x": 3, "z": -4, "yaw": 90})["page_open"])  # no page has asked yet
        seen = self.call()  # the page polls
        self.assertEqual(seen, {"here": {"x": 3.0, "z": -4.0, "yaw": 90.0}, "here_seq": 1})
        self.assertTrue(self.call({"x": 5, "z": 6})["page_open"])  # it polled just now
        self.assertEqual(self.call()["here_seq"], 2)

    def test_the_page_counts_as_closed_once_it_stops_polling(self):
        self.call()
        self.ed.page_seen -= editor.PAGE_OPEN_S + 1
        self.assertFalse(self.call({"x": 0, "z": 0})["page_open"])


class EndWithGameTest(unittest.TestCase):
    def test_alive(self):
        self.assertTrue(editor.alive(os.getpid()))
        done = subprocess.run([sys.executable, "-c", "import os; print(os.getpid())"], capture_output=True, text=True)
        self.assertFalse(editor.alive(int(done.stdout)))

    def test_the_editor_stops_when_the_game_has_gone(self):
        game = subprocess.Popen([sys.executable, "-c", "import time; time.sleep(0.5)"])
        server = editor.bind(BaseHTTPRequestHandler, 18825)
        try:
            editor.end_with(game.pid, server, every=0.1)
            t = threading.Thread(target=server.serve_forever)
            t.start()
            t.join(10)  # serve_forever returns once the watcher shuts it down
            self.assertFalse(t.is_alive())
        finally:
            game.wait()
            server.server_close()


if __name__ == "__main__":
    unittest.main()
