"""Proof check 1 (PLAN.md 6.1): structure and globals of every Lua file.

Usage: python tools/check_lua.py [--self-test]

1. Structure: CQT's tools/luacheck.py (balanced blocks and brackets) on every Lua file of the add-on, found by
   discovery as check_toc.py finds them (docs/history/RESTRUCTURE-PLAN.md 5.3: every *.lua outside tools, tests, docs and hidden
   folders), and on every Lua file under tests.
2. Globals, scope-aware: each add-on file (the .toc's list) is compiled by Lua 5.1 (lupa) and its bytecode
   (string.dump, every nested function) is read for GETGLOBAL and SETGLOBAL, and for the fields read of a global
   (C_QuestLog.GetInfo). The compiler's own scoping decides what is global, so a local of the same name elsewhere in the
   file doesn't hide a stray global. A read of what the stand-in game (tests/wow.lua) doesn't have, or any write other
   than the add-on's declared globals, fails (exit 1).
--self-test checks the checker on a file whose stray global shares its name with a local elsewhere in it and that misspells
a function of the game's, and the structure pass on a made-up add-on with a malformed test file and a malformed file under
a new folder: all must fail.
"""
import struct
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import luacheck  # noqa: E402
from check_toc import addon_lua  # noqa: E402

WRITES = {"CleanQuestLog", "CleanQuestLogDB", "CleanQuestLogCharDB", "SLASH_CLEANQUESTLOG1"}
GETGLOBAL, GETTABLE, SETGLOBAL = 5, 6, 7


class Reader:
    def __init__(self, data):
        self.d, self.i = data, 0
        assert data[:4] == b"\x1bLua" and data[4] == 0x51, "not Lua 5.1 bytecode"
        self.little = data[6] == 1
        self.int_size, self.size_t, self.ins_size, self.num_size = data[7], data[8], data[9], data[10]
        self.i = 12

    def take(self, n):
        b = self.d[self.i:self.i + n]
        self.i += n
        return b

    def uint(self, size):
        return int.from_bytes(self.take(size), "little" if self.little else "big")

    def int(self):
        return self.uint(self.int_size)

    def string(self):
        n = self.uint(self.size_t)
        if n == 0:
            return None
        return self.take(n)[:-1].decode("utf-8", "replace")

    def function(self, out, parts=None):
        """Reads one function, the ones in it too: what it reads and writes of globals goes in `out`, and in `parts` (its first
        line, its last, the lines of its own code); a file's own code is from 0."""
        self.string()  # source
        first, last = self.int(), self.int()
        self.take(4)  # nups, numparams, is_vararg, maxstacksize
        code = [self.uint(self.ins_size) for _ in range(self.int())]
        consts = []
        for _ in range(self.int()):
            t = self.take(1)[0]
            if t == 0:
                consts.append(None)
            elif t == 1:
                consts.append(bool(self.take(1)[0]))
            elif t == 3:
                fmt = "<d" if self.little else ">d"
                consts.append(struct.unpack(fmt, self.take(self.num_size))[0])
            elif t == 4:
                consts.append(self.string())
            else:
                raise ValueError("unknown constant type %d" % t)
        for _ in range(self.int()):
            self.function(out, parts)
        lines = [self.int() for _ in range(self.int())]
        if parts is not None:
            parts.append((first, last, set(lines)))
        for _ in range(self.int()):  # locvars
            self.string()
            self.int()
            self.int()
        for _ in range(self.int()):  # upvalue names
            self.string()
        held = None  # what the last instruction read, a global or a field of one: (its register, its name)
        for pc, ins in enumerate(code):
            op, to, line = ins & 0x3F, (ins >> 6) & 0xFF, lines[pc] if pc < len(lines) else 0
            key, of = (ins >> 14) & 0x1FF, (ins >> 23) & 0x1FF
            if op in (GETGLOBAL, SETGLOBAL):
                name = consts[ins >> 14]
                out.append(("read" if op == GETGLOBAL else "write", name, line))
                held = (to, name) if op == GETGLOBAL else None
            elif op == GETTABLE and held and of == held[0] and key >= 256 and isinstance(consts[key - 256], str):
                held = (to, held[1] + "." + consts[key - 256])
                out.append(("field", held[1], line))
            else:
                held = None


def globals_of(lua, path):
    src = path.read_text(encoding="utf-8")
    dump = lua.eval("""function(src, name)
        local f, err = loadstring(src, name)
        if not f then return nil, err end
        return string.dump(f), false
    end""")
    data, err = dump(src, "@" + path.name)
    if data is None:
        return None, err
    if isinstance(data, str):
        data = data.encode("latin-1")
    out = []
    Reader(bytes(data)).function(out)
    return out, None


def game():
    """Whether the stand-in game has a name ("GetTime", "C_QuestLog.GetInfo"), as a function."""
    lua = runtime()
    lua.execute((ROOT / "tests" / "wow.lua").read_text(encoding="utf-8"))
    return lua.eval("""function(name)
        local v = _G
        for part in name:gmatch("[^%.]+") do
            v = v[part]
            if type(v) ~= "table" then break end
        end
        return v ~= nil
    end""")


def toc_files():
    out = []
    for line in (ROOT / "CleanQuestLog.toc").read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if line and not line.startswith("#") and line.endswith(".lua"):
            out.append(ROOT / line.replace("\\", "/"))
    return out


def check_globals(lua, files, has):
    bad = []
    for path in files:
        found, err = globals_of(lua, path)
        if found is None:
            bad.append("%s: does not compile: %s" % (path.name, err))
            continue
        for kind, name, line in found:
            if kind != "write" and name.split(".")[0] not in WRITES and not has(name):
                bad.append("%s:%d: %s isn't in the stand-in game: misspelled, or to be added to tests/wow.lua" % (path.name, line, name))
            elif kind == "write" and name not in WRITES:
                bad.append("%s:%d: global write %s" % (path.name, line, name))
    return bad


def structure_files(root):
    """The structure pass's files: the add-on's (discovered) and every Lua file under tests."""
    return sorted(set(addon_lua(root)) | set((root / "tests").rglob("*.lua")))


def check_structure(files):
    errs = []
    for p in files:
        errs += luacheck.check(str(p))[1]
    return errs


def runtime():
    from lupa import lua51
    return lua51.LuaRuntime(encoding="latin-1")


def self_test():
    src = """local function a()
    local helper = 1
    return helper
end
local function b()
    return helper, C_QuestLog.IsOnQuset(1)
end
return a, b
"""
    broken = "-- one end too few\nlocal function f()\n  if true then\n    return 1\nend\n"
    with tempfile.TemporaryDirectory() as d:
        p = Path(d) / "stray.lua"
        p.write_text(src, encoding="utf-8")
        bad = check_globals(runtime(), [p], game())
        root = Path(d) / "addon"
        for rel, text in (("Core/Core.lua", "-- fine\nlocal x = 1\n"), ("tests/test_broken.lua", broken),
                          ("App/Broken.lua", broken), ("tools/ignored.lua", broken)):
            (root / rel).parent.mkdir(parents=True, exist_ok=True)
            (root / rel).write_text(text, encoding="utf-8")
        files = structure_files(root)
        errs = check_structure(files)
        names = sorted(f.relative_to(root).as_posix() for f in files)
    flagged = any("helper" in b for b in bad) and any("C_QuestLog.IsOnQuset" in b for b in bad)
    print("self-test: a stray global 'helper' beside a local 'helper' and a misspelled function of the game's are %s" % (
        "flagged" if flagged else "MISSED"))
    caught = [any(name in e for e in errs) for name in ("test_broken.lua", "Broken.lua")]
    found = names == ["App/Broken.lua", "Core/Core.lua", "tests/test_broken.lua"]
    print("self-test: a malformed test file is %s; a malformed add-on file under a new folder is %s%s" % (
        "flagged" if caught[0] else "MISSED", "flagged" if caught[1] else "MISSED",
        "" if found else " (files scanned: %s)" % names))
    return 0 if flagged and found and all(caught) else 1


def main():
    if "--self-test" in sys.argv:
        return self_test()
    lua_files = structure_files(ROOT)
    errs = check_structure(lua_files)
    failed = bool(errs)
    if errs:
        print("\n".join(errs))
    print("structure: %d files, %s" % (len(lua_files), "FAILED" if failed else "OK"))
    files = toc_files()
    bad = check_globals(runtime(), files, game())
    for b in bad:
        print("  " + b)
    print("globals: %d add-on files, %s" % (len(files), "%d problems" % len(bad) if bad else "OK"))
    return 1 if failed or bad else 0


if __name__ == "__main__":
    sys.exit(main())
