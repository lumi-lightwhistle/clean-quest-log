"""App/GameNames.lua: the game's names the add-on reads, for /cql check.

Usage: python tools/gamenames.py [--write | --against ADDONS]

From the compiled code (check_lua.py's reader): every global of the game's, and every field read of its tables (C_QuestLog.GetInfo). Left
out: Lua's own, the add-on's own, and what is read with rawget(_G, "Name"): other add-ons and what the game loads when it is first needed.
Without --write it says whether the file is as the code has it (exit 1: it isn't); prereview asks that.
--against ADDONS (the Interface/AddOns folder of the game's own UI code, github.com/Gethe/wow-ui-source, branch forever): which of the names
its documents and its code don't know (what is there for its older versions is passed by). One its own UI never uses can be missing there.
"""
import collections
import re
import sys
import textwrap
from pathlib import Path

from check_lua import ROOT, WRITES, globals_of, runtime, toc_files

FILE = ROOT / "App" / "GameNames.lua"
LUA = set("""_G assert error ipairs math next pairs pcall print rawget select setmetatable string table tonumber tostring type unpack wipe
    xpcall""".split())
OLDER = {"Classic", "Vanilla", "TBC", "Wrath", "Cata", "Mists"}  # folders of the game's code for its older versions
HEAD = """-- Clean Quest Log: every name of the game's that the add-on reads, for /cql check (App/Check.lua). Written by tools/gamenames.py from the
-- compiled code: prereview fails while it isn't as the code has it.
local _, ns = ...

----------------------------------------
-- The globals first, then each table's
----------------------------------------
ns.GameNames = [[
%s
]]
"""


def names():
    """{"": the globals, "C_QuestLog": its fields that are read, "Enum.GameRule": ...}"""
    lua, out = runtime(), collections.defaultdict(set)
    for path in toc_files():
        for kind, name, _ in globals_of(lua, path)[0] or []:
            table, _, key = name.rpartition(".")
            if kind != "write" and name.split(".")[0] not in LUA | WRITES:
                out[table].add(key)
    for table in [t for t in out if t]:  # it is there when its fields are
        above, _, key = table.rpartition(".")
        out[above].discard(key)
    return {t: n for t, n in out.items() if n}


def text(found):
    lines = []
    for table in sorted(found):
        lines += textwrap.wrap((table + ": " if table else "") + " ".join(sorted(found[table])), 130, subsequent_indent="  ")
    return HEAD % "\n".join(lines)


def stale():
    """What to do about App/GameNames.lua, or None when it is as the code has it."""
    now = FILE.read_text(encoding="utf-8") if FILE.exists() else ""
    return None if now == text(names()) else "App/GameNames.lua isn't as the code has it: python tools/gamenames.py --write"


def against(folder):
    docs, code = collections.defaultdict(set), []
    for path in Path(folder).rglob("*.lua"):
        if OLDER & set(path.parts):
            continue
        t = path.read_text(encoding="utf-8", errors="replace")
        if "APIDocumentation" in path.as_posix():
            table = re.search(r'Namespace = "(\w+)"', t)
            docs[table.group(1) if table else ""].update(re.findall(r'\n\t\t\{\n\t\t\tName = "(\w+)"', t))
            for enum, fields in re.findall(r'Name = "(\w+)",\n\t\t\tType = "(?:Enumeration|Constants)",(.*?)\n\t\t\},', t, re.S):
                docs["Enum." + enum] = docs["Constants." + enum] = set(re.findall(r'Name = "(\w+)"', fields))
        else:
            code.append(re.sub(r'--[^\n]*|"[^"\n]*"', '""', t))
    code = "\n".join(code)

    def known(table, name):
        said = r"(?<![.:\w])%s\s*[.:]\s*%s\b" % (re.escape(table), name) if table else r"(?<![.:\w])%s\b" % name
        return name in docs[table] or re.search(said, code) is not None
    print("not known: " + (", ".join(sorted((t + "." if t else "") + n for t, ns in names().items() for n in ns if not known(t, n))) or "none"))
    return 0


def main():
    if "--against" in sys.argv:
        return against(sys.argv[sys.argv.index("--against") + 1])
    if "--write" in sys.argv:
        FILE.write_text(text(names()), encoding="utf-8", newline="\n")
    print(stale() or "App/GameNames.lua: as the code has it")
    return 1 if stale() else 0


if __name__ == "__main__":
    sys.exit(main())
