"""Lists the textures in Media/ that no code loads: every test of every suite runs with the texture setters logging
their paths (texture names are often built, e.g. ns.MEDIA .. L.xpf.fill), and each file never seen is then grepped by
its stem in the add-on's Lua, so a name the tests don't reach still counts.

Usage: python tools/media_usage.py          the unused files (exit 1 if any)
       python tools/media_usage.py --seen   also every path the tests loaded
"""
import argparse
import os
import re
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SETTERS = ("SetTexture", "SetMask", "SetNormalTexture", "SetPushedTexture", "SetHighlightTexture",
           "SetDisabledTexture", "SetCheckedTexture", "SetThumbTexture", "SetStatusBarTexture", "AddMaskTexture")
LOG = """
local mt = getmetatable(UIParent)
local idx = mt.__index
MEDIA_SEEN = {}
local wrap = {}
local SET = {}
for _, k in ipairs({%s}) do SET[k] = true end
mt.__index = function(self, k)
	local v
	if type(idx) == "function" then v = idx(self, k) else v = idx[k] end
	if SET[k] and type(v) == "function" then
		local w = wrap[k]
		if not w then
			local f = v
			w = function(s, path, ...)
				if type(path) == "string" then MEDIA_SEEN[path] = true end
				return f(s, path, ...)
			end
			wrap[k] = w
		end
		return w
	end
	return v
end
""" % ", ".join('"%s"' % s for s in SETTERS)


def suite_paths(suite):
    from lupa import lua51

    def state():
        lua = lua51.LuaRuntime(unpack_returned_tuples=True)
        lua.globals().CQL_ROOT = ROOT.as_posix()
        lua.execute((ROOT / "tests" / "wow.lua").read_text(encoding="utf-8"))
        lua.execute(LOG)
        for name in ("harness.lua", "test_%s.lua" % suite):
            lua.execute((ROOT / "tests" / name).read_text(encoding="utf-8"))
        return lua

    seen = set()
    for name in list(state().globals().T.order.values()):
        lua = state()
        lua.eval("function(n) pcall(T.tests[n]) end")(name)
        seen |= {str(p) for p in lua.globals().MEDIA_SEEN.keys()}
    return seen


def norm(path):
    p = path.replace("\\", "/").lower()
    p = re.sub(r"^interface/addons/cleanquestlog/", "", p)
    return re.sub(r"\.(tga|blp|png)$", "", p)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--seen", action="store_true")
    a = ap.parse_args()
    suites = sorted(p.stem[5:] for p in (ROOT / "tests").glob("test_*.lua"))
    seen = set()
    with ProcessPoolExecutor(max_workers=min(8, os.cpu_count() or 1)) as ex:
        for s in ex.map(suite_paths, suites):
            seen |= s
    loaded = {norm(p) for p in seen}
    lua = "\n".join(re.sub(r"--.*", "", p.read_text(encoding="utf-8", errors="replace"))  # comments don't count
                    for d in ("Core", "Settings", "Data", "UI", "App") for p in (ROOT / d).rglob("*.lua"))
    unused, by_name = [], []
    for f in sorted(f for f in (ROOT / "Media").rglob("*") if f.is_file()):
        rel = f.relative_to(ROOT).as_posix()
        if norm(rel) in loaded:
            continue
        if re.search(r"(?:[\"'\\/]|%%s)%s[\"'.:]" % re.escape(f.stem), lua):  # "Name", \Name., %sName: (|T escapes)
            by_name.append(rel)
        else:
            unused.append((rel, f.stat().st_size))
    if a.seen:
        for p in sorted(seen):
            print("seen   " + p)
    for rel in by_name:
        print("named  %s (not reached by a test, but its name is in the Lua)" % rel)
    for rel, size in unused:
        print("UNUSED %s (%d bytes)" % (rel, size))
    print("media: %d loaded by the tests, %d only named, %d unused (%d bytes)"
          % (len(loaded), len(by_name), len(unused), sum(s for _, s in unused)))
    return 1 if unused else 0


if __name__ == "__main__":
    sys.exit(main())
