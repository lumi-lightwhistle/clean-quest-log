"""The add-on's Lua as players get it (docs/RELEASING.md): the comments and the spaces at a line's end taken out, every line left where
it is. So an error a player reports ("UI/List/ListRows.lua:120") names the same line of that release's tag here. The repo keeps them.

Usage: python tools/strip.py --out FOLDER   the shipped files (the .toc's, and Media/) as a release has them, in FOLDER/CleanQuestLog
       python tools/strip.py --in-place     this very checkout's Lua: only on GitHub's machines, before the packager copies it
       python tools/strip.py --self-test

Each file is compiled before and after (Lua 5.1, lupa) and both have to come out the same to the byte, line numbers included;
one that doesn't stops the run with nothing written. Exit 1 then, 77 when lupa is missing.
"""
import argparse
import os
import re
import shutil
import sys
from pathlib import Path

import sync_game

ROOT = Path(__file__).resolve().parent.parent
PART = re.compile(r"""--\[(?P<c>=*)\[.*?\](?P=c)\]          # a long comment
    | --[^\n]*                                              # a comment
    | \[(?P<s>=*)\[.*?\](?P=s)\]                            # a long string
    | "(?:\\.|[^"\\])*" | '(?:\\.|[^'\\])*'                 # a string
    | [ \t\r]+(?=\n|\Z)                                     # spaces at a line's end""", re.S | re.X)


def strip(text):
    def one(m):
        s = m.group()
        if s.startswith("--"):
            return "\n" * s.count("\n") or " "  # (a space: a long comment may stand between two words)
        return s if s.strip() else ""
    text = PART.sub(one, text)
    return PART.sub(lambda m: m.group() if m.group().strip() else "", text)  # what stood before a comment


def compiled():
    from lupa import lua51
    lua = lua51.LuaRuntime(encoding=None)
    return lua.eval(b"function(s, name) local f, err = loadstring(s, name) if not f then error(err, 0) end return string.dump(f) end")


def stripped(files):
    """{ path: its Lua without them }; files: { path: bytes }. Raises ValueError for one that isn't the same program after."""
    dump, out = compiled(), {}
    for path, data in files.items():
        new = strip(data.decode("utf-8")).encode("utf-8")
        name = b"@" + path.encode()
        if dump(data, name) != dump(new, name) or data.count(b"\n") != new.count(b"\n"):
            raise ValueError("%s: not the same without its comments" % path)
        out[path] = new
    return out


def lua_files(root):
    return {f: (root / f).read_bytes() for f in sync_game.toc_files(root) if f.endswith(".lua")}


def self_test():
    problems = []
    cases = [("a = 1 -- one\n--[[ two\nlines ]] b = 2  \n", "a = 1\n\n b = 2\n"),
             ('s = "-- not one" --one\nt = \'it\\\'s -- no\'\n', 's = "-- not one"\nt = \'it\\\'s -- no\'\n'),
             ("s = [[ -- kept  \n]] --[==[ gone ]] ]==]\n", "s = [[ -- kept  \n]]\n"),
             ("return--[[]]1\n", "return 1\n"), ('s = "a\\\\" -- c\n', 's = "a\\\\"\n')]
    for text, want in cases:
        got = strip(text)
        if got != want:
            problems.append("%r gave %r, want %r" % (text, got, want))
        stripped({"x.lua": text.encode()})
    dump = compiled()
    if dump(b"a = 1\nb = 2\n", b"@x") == dump(b"a = 1\n\nb = 2\n", b"@x"):
        problems.append("a line moved isn't noticed")
    for p in problems:
        print("FAIL " + p)
    print("strip self-test: %s" % ("%d problem(s)" % len(problems) if problems else "ok"))
    return 1 if problems else 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out")
    ap.add_argument("--in-place", action="store_true")
    ap.add_argument("--self-test", action="store_true")
    a = ap.parse_args()
    try:
        compiled()
    except ImportError:
        print("lupa is missing: pip install lupa")
        return 77
    if a.self_test:
        return self_test()
    if a.in_place and os.environ.get("GITHUB_ACTIONS") != "true" or not (a.in_place or a.out):
        print("--in-place is for GitHub's machines (it would take the comments out of your files); here: --out FOLDER")
        return 2
    files = lua_files(ROOT)
    try:
        new = stripped(files)
    except ValueError as err:
        print("strip: %s; nothing written" % err)
        return 1
    dest = ROOT if a.in_place else Path(a.out) / "CleanQuestLog"
    for f in [] if a.in_place else sync_game.shipped(ROOT):
        (dest / f).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(ROOT / f, dest / f)
    for f, data in new.items():
        (dest / f).write_bytes(data)
    print("strip: %d Lua files, %.0f KB, now %.0f KB" % (len(files), sum(map(len, files.values())) / 1024,
                                                         sum(map(len, new.values())) / 1024))
    return 0


if __name__ == "__main__":
    sys.exit(main())
