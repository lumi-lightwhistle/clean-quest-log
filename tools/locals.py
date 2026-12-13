"""Which file-locals a block of lines uses from the rest of its file (docs/history/RESTRUCTURE-PLAN.md 6, before each move): run it
on the lines about to move to another file; each name it lists becomes a copied library alias, a call through its
owner on ns, or an area-kit entry in the new file, and check_lua's globals pass fails on any that is missed.

Usage: python tools/locals.py FILE FIRST-LAST     e.g. python tools/locals.py Data/Snapshot.lua 254-425
       python tools/locals.py --self-test

The lines are compiled alone by Lua 5.1 (lupa), so every name they don't declare themselves reads as a global
(GETGLOBAL / SETGLOBAL in the bytecode, every nested function included; check_lua.py's reader). Those names are
matched with the locals the whole file has in scope where the lines start (the main chunk's debug info): a match is a
file-local the lines use. The lines must be whole top-level statements (a function cut in half doesn't compile).
ns and the add-on name, which every file gets from `...`, are listed apart; the remaining names are true globals
(tools/globals.txt covers them). Exit 0, or 1 when the lines don't compile alone, 77 without lupa.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from check_lua import GETGLOBAL, SETGLOBAL, Reader  # noqa: E402

NO_LUA = 77
VARARG_LOCALS = {"ns", "ADDON", "_"}  # `local ADDON, ns = ...`: every file has them


def read_function(r):
    """One function of a Lua 5.1 dump: {"code", "consts", "protos", "lines", "locvars": [(name, startpc, endpc)]}."""
    import struct
    r.string()  # source
    r.int()  # linedefined
    r.int()  # lastlinedefined
    r.take(4)  # nups, numparams, is_vararg, maxstacksize
    code = [r.uint(r.ins_size) for _ in range(r.int())]
    consts = []
    for _ in range(r.int()):
        t = r.take(1)[0]
        if t == 0:
            consts.append(None)
        elif t == 1:
            consts.append(bool(r.take(1)[0]))
        elif t == 3:
            consts.append(struct.unpack("<d" if r.little else ">d", r.take(r.num_size))[0])
        elif t == 4:
            consts.append(r.string())
        else:
            raise ValueError("unknown constant type %d" % t)
    protos = [read_function(r) for _ in range(r.int())]
    lines = [r.int() for _ in range(r.int())]
    locvars = [(r.string(), r.int(), r.int()) for _ in range(r.int())]
    for _ in range(r.int()):  # upvalue names
        r.string()
    return {"code": code, "consts": consts, "protos": protos, "lines": lines, "locvars": locvars}


def free_names(fn, out):
    """{name: first line} of every global read or write in fn and its nested functions."""
    for pc, ins in enumerate(fn["code"]):
        if ins & 0x3F in (GETGLOBAL, SETGLOBAL):
            name = fn["consts"][ins >> 14]
            line = fn["lines"][pc] if pc < len(fn["lines"]) else 0
            out[name] = min(out.get(name, line), line)
    for p in fn["protos"]:
        free_names(p, out)
    return out


def runtime():
    from lupa import lua51
    return lua51.LuaRuntime(encoding="latin-1")


def compile_chunk(lua, src, name):
    dump = lua.eval("""function(src, name)
        local f, err = loadstring(src, name)
        if not f then return nil, err end
        return string.dump(f), false
    end""")
    data, err = dump(src, name)
    if data is None:
        return None, err
    if isinstance(data, str):
        data = data.encode("latin-1")
    return read_function(Reader(bytes(data))), None


def in_scope(main, first):
    """{name: declaration line} of the main chunk's locals in scope at the first instruction on or after line first."""
    lines = main["lines"]
    pc = next((i for i, ln in enumerate(lines) if ln >= first), len(lines))
    out = {}
    for name, start, end in main["locvars"]:
        if start <= pc < end and not name.startswith("("):
            out[name] = lines[start - 1] if 0 < start <= len(lines) else 0
    return out


def decl_line(lines, name, near):
    """The line of the `local` statement that declares name, looking back from where the bytecode puts it (a
    `local function` is placed at its `end`)."""
    pat = re.compile(r"\blocal\b(?:\s+function)?\s+[\w\s,]*?\b%s\b" % re.escape(name))
    for i in range(min(near, len(lines)), 0, -1):
        if pat.search(lines[i - 1].split("--", 1)[0]):
            return i
    return near


def file_locals(src, first, last, lua=None, name="chunk"):
    """(locals {name: (declared line, first use line)}, vararg locals, globals, error)."""
    lua = lua or runtime()
    whole, err = compile_chunk(lua, src, "@" + name)
    if whole is None:
        return None, None, None, "the file doesn't compile: %s" % err
    lines = src.split("\n")
    # Blank lines keep the block's own line numbers in its dump.
    block = "\n" * (first - 1) + "\n".join(lines[first - 1:last])
    part, err = compile_chunk(lua, block, "@%s:%d-%d" % (name, first, last))
    if part is None:
        return None, None, None, "lines %d-%d don't compile alone (cover whole statements): %s" % (first, last, err)
    free = free_names(part, {})
    scope = in_scope(whole, first)
    used = {n: (decl_line(lines, n, scope[n]), free[n]) for n in free if n in scope and n not in VARARG_LOCALS}
    vararg = sorted(n for n in free if n in scope and n in VARARG_LOCALS)
    glob = sorted(n for n in free if n not in scope)
    return used, vararg, glob, None


def report(rel, first, last, used, vararg, glob):
    out = ["%s %d-%d uses %d file-local%s from the rest of the file:" % (rel, first, last, len(used),
                                                                        "" if len(used) == 1 else "s")]
    for n in sorted(used, key=lambda k: used[k][0]):
        out.append("  %-16s declared line %d, first used line %d" % (n, used[n][0], used[n][1]))
    if vararg:
        out.append("also: %s (from `...`: every file has it)" % ", ".join(vararg))
    if glob:
        out.append("globals: %s" % ", ".join(glob))
    return out


def self_test():
    src = "\n".join([
        "-- a file",                                     # 1
        "local ADDON, ns = ...",                         # 2
        "local S = {}",                                  # 3
        "local function helper()",                       # 4
        "  return 1",                                    # 5
        "end",                                           # 6
        "local shown",                                   # 7
        "do local hidden = 3 end",                       # 8
        "local function a() return S.x, helper() end",   # 9  the block: 9-12
        "function shown() return ns.y end",              # 10
        "local inner = 4",                               # 11
        "local function b() return inner, hidden, print end",  # 12
        "local later = 5",                               # 13
        "return a, b, later",                            # 14
    ])
    fails = []
    lua = runtime()
    used, vararg, glob, err = file_locals(src, 9, 12, lua)
    if err:
        fails.append("the synthetic block: " + err)
    else:
        if sorted(used) != ["S", "helper", "shown"]:
            fails.append("the synthetic block uses S, helper and shown (a forward-declared function), not %s"
                         % sorted(used))
        if used.get("S") != (3, 9) or used.get("helper") != (4, 9) or used.get("shown") != (7, 10):
            fails.append("declaration and first-use lines (a local function's is its first line): %s" % used)
        if vararg != ["ns"]:
            fails.append("ns listed apart: %s" % vararg)
        if sorted(glob) != ["hidden", "print"]:
            fails.append("a block-scoped local elsewhere stays global: %s" % glob)
    cut = "\n".join(src.split("\n")[:8] + ["local function c()", "  return S", "end"])
    _, _, _, err = file_locals(cut, 9, 10, lua)
    if not (err and "don't compile alone" in err):
        fails.append("a function cut in half must be refused: %s" % err)
    for f in fails:
        print("FAIL locals self-test: " + f)
    print("locals self-test: %s" % ("%d failed" % len(fails) if fails else "OK"))
    return 1 if fails else 0


def main():
    if "--self-test" in sys.argv:
        try:
            return self_test()
        except ImportError:
            print("locals: needs lupa (pip install lupa)")
            return NO_LUA
    if len(sys.argv) != 3 or not re.fullmatch(r"\d+-\d+", sys.argv[2]):
        print(__doc__.split("\n\n")[1])
        return 2
    path = Path(sys.argv[1])
    path = path if path.is_absolute() else ROOT / path
    first, last = (int(v) for v in sys.argv[2].split("-"))
    src = path.read_bytes().decode("utf-8").replace("\r\n", "\n")
    try:
        used, vararg, glob, err = file_locals(src, first, last, name=path.name)
    except ImportError:
        print("locals: needs lupa (pip install lupa)")
        return NO_LUA
    if err:
        print("locals: " + err)
        return 1
    rel = path.relative_to(ROOT).as_posix() if ROOT in path.parents else str(path)
    for line in report(rel, first, last, used, vararg, glob):
        print(line)
    return 0


if __name__ == "__main__":
    sys.exit(main())
