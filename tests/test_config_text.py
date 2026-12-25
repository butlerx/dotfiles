"""Regression tests for the non-destructive custom config validator."""

import configparser
import tempfile
import unittest
from pathlib import Path

from check_config_text import check_file


class ConfigTextTests(unittest.TestCase):
    def test_normalizes_text_only_when_requested(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "settings.conf"
            path.write_bytes(b"value=one\r\nnext=two")
            with self.assertRaises(ValueError):
                check_file(path, False)
            check_file(path, True)
            self.assertEqual(path.read_bytes(), b"value=one\nnext=two\n")

    def test_weechat_inherited_options_are_valid(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "weechat" / "irc.conf"
            path.parent.mkdir()
            path.write_text("[server]\nexample.password\n", encoding="utf-8")
            check_file(path, False)

    def test_desktop_options_need_values(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "app.desktop"
            path.write_text("[Desktop Entry]\nExec\n", encoding="utf-8")
            with self.assertRaises(configparser.Error):
                check_file(path, False)

    def test_generated_json_is_not_reformatted(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "package-lock.json"
            path.write_bytes(b'{"value":1}')
            check_file(path, True)
            self.assertEqual(path.read_bytes(), b'{"value":1}')


if __name__ == "__main__":
    unittest.main()
