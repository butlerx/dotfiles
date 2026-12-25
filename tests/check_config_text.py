"""Validate custom text configs without rewriting their application syntax."""

import argparse
import configparser
import json
import re
import sys
from pathlib import Path


def check_file(path: Path, fix: bool) -> None:
    text = path.read_text(encoding="utf-8")
    if "\x00" in text:
        raise ValueError("unexpected binary content in a text configuration")
    normalized = text.removeprefix("\ufeff").replace("\r\n", "\n")
    if normalized and not normalized.endswith("\n"):
        normalized += "\n"
    generated_json = path.name in {"package-lock.json", "nvim-pack-lock.json"}
    if text != normalized and not generated_json:
        if not fix:
            raise ValueError("text needs UTF-8/LF/final-newline normalization")
        path.write_text(normalized, encoding="utf-8")
    if path.suffix == ".json":
        json.loads(normalized)
    first = next(
        (
            line.strip()
            for line in normalized.splitlines()
            if line.strip() and not line.lstrip().startswith(("#", ";"))
        ),
        "",
    )
    if path.suffix in {".ini", ".desktop", ".service", ".socket"} or re.fullmatch(
        r"\[[^\]]+\]", first
    ):
        # These formats permit repeated options (e.g. systemd Environment).
        parser = configparser.ConfigParser(
            interpolation=None, strict=False, allow_no_value="weechat" in path.parts
        )
        parser.read_string(normalized)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--fix", action="store_true")
    parser.add_argument("files", nargs="+", type=Path)
    args = parser.parse_args()
    failed = False
    for path in args.files:
        try:
            check_file(path, args.fix)
        except (OSError, UnicodeError, ValueError, configparser.Error) as error:
            print(f"{path}: {error}", file=sys.stderr)
            failed = True
    return int(failed)


if __name__ == "__main__":
    raise SystemExit(main())
