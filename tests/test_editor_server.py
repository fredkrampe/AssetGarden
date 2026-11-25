"""The section editor's server keeps its port to itself (assetgarden/editor.py bind)."""
import unittest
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


if __name__ == "__main__":
    unittest.main()
