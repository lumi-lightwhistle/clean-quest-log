"""Checks the add-on zip the packager built (docs/RELEASING.md): what players would install, before it ships.

Usage: python tools/zipcheck.py ZIP [--summary FILE] [--self-test]

- One folder, CleanQuestLog/, holding the .toc; its Version line is a real version (not "dev").
- Every file the .toc names is in the zip, and every Lua file in the zip is named by the .toc.
- No comments in the Lua: tools/strip.py was run.
- Only the add-on's own parts: the .toc, CHANGELOG.md, LICENSE and the folders Core, Data, UI, App, Settings and Media.
  Anything else (tools, tests, docs, notes, a stray file) is an error.
- --summary appends a Markdown report (size, file counts, the file list folded) for the run's page.
Exit 1 on any problem.
"""
import re
import sys
import tempfile
import zipfile
from pathlib import Path

import strip

PACKAGE = "CleanQuestLog"
TOP_FILES = {"CleanQuestLog.toc", "CHANGELOG.md", "LICENSE"}
TOP_DIRS = {"Core", "Data", "UI", "App", "Settings", "Media"}


def check(zpath):
    """(problems, names, toc version, size in bytes)."""
    problems = []
    with zipfile.ZipFile(zpath) as z:
        names = sorted(n for n in z.namelist() if not n.endswith("/"))
        toc_name = "%s/%s.toc" % (PACKAGE, PACKAGE)
        toc = z.read(toc_name).decode("utf-8-sig") if toc_name in names else None
        lua = {n: z.read(n).decode("utf-8").replace("\r\n", "\n") for n in names if n.endswith(".lua")}  # (the packager writes \r\n)
    problems += ["comments left in %s (tools/strip.py)" % n for n, text in lua.items() if strip.strip(text) != text]
    if toc is None:
        return ["no %s in the zip" % toc_name], names, None, Path(zpath).stat().st_size
    for n in names:
        if not n.startswith(PACKAGE + "/"):
            problems.append("outside the %s/ folder: %s" % (PACKAGE, n))
            continue
        rel = n[len(PACKAGE) + 1:]
        head = rel.split("/", 1)[0]
        if "/" not in rel and rel not in TOP_FILES or "/" in rel and head not in TOP_DIRS:
            problems.append("not part of the add-on: %s" % rel)
    m = re.search(r"^## Version:\s*(\S+)", toc, re.M)
    version = m.group(1) if m else None
    if not version or version == "dev" or version.startswith("@"):
        problems.append("the .toc's Version is %r, not a release's" % version)
    listed = [line.strip().replace("\\", "/") for line in toc.splitlines()
              if line.strip() and not line.startswith("#")]
    have = {n[len(PACKAGE) + 1:] for n in names}
    for f in listed:
        if f not in have:
            problems.append("the .toc names %s, missing from the zip" % f)
    for f in sorted(have):
        if f.endswith(".lua") and f not in listed:
            problems.append("%s is in the zip but not in the .toc" % f)
    return problems, names, version, Path(zpath).stat().st_size


def summary(zpath, problems, names, version, size):
    parts = {}
    for n in names:
        rel = n[len(PACKAGE) + 1:] if n.startswith(PACKAGE + "/") else n
        key = rel.split("/", 1)[0] if "/" in rel else "(top)"
        parts[key] = parts.get(key, 0) + 1
    out = ["### The zip: %s" % Path(zpath).name, "",
           ("**%d problem(s)**" % len(problems)) if problems else "Checked: only the add-on, everything the .toc needs.",
           "", "Version %s, %d files, %.0f KB: %s" % (version, len(names), size / 1024,
                                                     ", ".join("%s %d" % kv for kv in sorted(parts.items()))), ""]
    out += ["- " + p for p in problems]
    out += ["", "<details><summary>Every file</summary>", "", "```"] + names + ["```", "", "</details>", ""]
    return "\n".join(out)


def self_test():
    """A good zip passes; a stray file, a missing Lua file, an unlisted one and a dev version each fail."""
    toc = "## Interface: 16001\n## Version: %s\n\nCore\\Core.lua\nUI\\A.lua\n"
    cases = [("good", {"Core/Core.lua": "", "UI/A.lua": "", "Media/X.tga": "", "CHANGELOG.md": "", "LICENSE": ""}, "0.2.0", 0),
             ("stray", {"Core/Core.lua": "", "UI/A.lua": "", "tools/x.py": ""}, "0.2.0", 1),
             ("missing", {"Core/Core.lua": ""}, "0.2.0", 1),
             ("unlisted", {"Core/Core.lua": "", "UI/A.lua": "", "UI/B.lua": ""}, "0.2.0", 1),
             ("comments", {"Core/Core.lua": "-- why\n", "UI/A.lua": ""}, "0.2.0", 1),
             ("comments, packed", {"Core/Core.lua": "a = 1\r\n-- why\r\n", "UI/A.lua": ""}, "0.2.0", 1),
             ("none, packed", {"Core/Core.lua": "a = 1\r\n\r\nb = 2\r\n", "UI/A.lua": ""}, "0.2.0", 0),
             ("dev", {"Core/Core.lua": "", "UI/A.lua": ""}, "dev", 1)]
    fails = []
    with tempfile.TemporaryDirectory() as d:
        for name, files, ver, want in cases:
            zp = Path(d, name + ".zip")
            with zipfile.ZipFile(zp, "w") as z:
                z.writestr("%s/%s.toc" % (PACKAGE, PACKAGE), toc % ver)
                for f, body in files.items():
                    z.writestr("%s/%s" % (PACKAGE, f), body)
            got = len(check(zp)[0])
            if (got > 0) != bool(want):
                fails.append("%s: %d problem(s), want %s" % (name, got, "some" if want else "none"))
    for f in fails:
        print(f)
    print("zipcheck self-test: %s" % ("FAILED" if fails else "ok"))
    return 1 if fails else 0


def main(argv):
    if "--self-test" in argv:
        return self_test()
    if not argv or argv[0].startswith("-"):
        print(__doc__)
        return 2
    zpath = argv[0]
    problems, names, version, size = check(zpath)
    for p in problems:
        print("zipcheck: " + p)
    print("zipcheck: %s, version %s, %d files, %.0f KB: %s" % (Path(zpath).name, version, len(names), size / 1024,
                                                              "FAILED" if problems else "ok"))
    if "--summary" in argv:
        with open(argv[argv.index("--summary") + 1], "a", encoding="utf-8", newline="\n") as f:
            f.write(summary(zpath, problems, names, version, size))
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
