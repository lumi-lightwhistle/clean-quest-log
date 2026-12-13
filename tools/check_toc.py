"""Proof check 3 (PLAN.md 6.3): the .toc lists every add-on Lua file and each one exists; Interface 16001; the
saved-variable names; the optional dependencies. Exit 1 on any problem.

Usage: python tools/check_toc.py [--self-test]

Add-on files are found by discovery (docs/history/RESTRUCTURE-PLAN.md 5.3): every *.lua outside tools, tests, docs and hidden
folders, the root's own included, so a new folder (App, Settings) is covered without a list to update; check_lua.py
finds them the same way. --self-test runs the check on a made-up add-on whose file under a new folder isn't in its
.toc: that must fail.
"""
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
NOT_ADDON = {"tools", "tests", "docs"}
WANT = {
    "Interface": "16001",
    "SavedVariables": "CleanQuestLogDB",
    "SavedVariablesPerCharacter": "CleanQuestLogCharDB",
    "OptionalDeps": "Questie, QuestieDB, Spoken, Spoken_Quests, TomTom, CleanQuestTracker",
}


def addon_lua(root):
    """Every add-on Lua file under root, sorted: the root's own and every folder's but tools, tests, docs and hidden
    ones (.git, .github, .claude), at any depth."""
    out = list(root.glob("*.lua"))
    for d in root.iterdir():
        if d.is_dir() and d.name not in NOT_ADDON and not d.name.startswith("."):
            out += [p for p in d.rglob("*.lua") if not any(s.startswith(".") for s in p.relative_to(d).parts[:-1])]
    return sorted(out)


def check(root):
    """(the .toc's files, problems)."""
    toc = root / "CleanQuestLog.toc"
    tags, files, bad = {}, [], []
    for line in toc.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if line.startswith("##"):
            k, _, v = line[2:].partition(":")
            tags[k.strip()] = v.strip()
        elif line and not line.startswith("#"):
            files.append(line)
    for k, v in WANT.items():
        if tags.get(k) != v:
            bad.append("## %s is %r, want %r" % (k, tags.get(k), v))
    listed = set()
    for f in files:
        p = root / f.replace("\\", "/")
        listed.add(p.resolve())
        if not p.is_file():
            bad.append("listed but missing: " + f)
    for p in addon_lua(root):
        if p.resolve() not in listed:
            bad.append("not listed: " + p.relative_to(root).as_posix())
    if len(set(files)) != len(files):
        bad.append("a file is listed twice")
    return files, bad


def self_test():
    with tempfile.TemporaryDirectory() as d:
        root = Path(d)
        for rel in ("Core/Core.lua", "App/Boot.lua", "tests/test_x.lua", "tools/x.lua", ".git/hooks/x.lua"):
            (root / rel).parent.mkdir(parents=True, exist_ok=True)
            (root / rel).write_text("-- %s\n" % rel, encoding="utf-8")
        toc = ["## %s: %s" % kv for kv in WANT.items()] + ["Core\\Core.lua"]
        (root / "CleanQuestLog.toc").write_text("\n".join(toc) + "\n", encoding="utf-8")
        _, bad = check(root)
    ok = bad == ["not listed: App/Boot.lua"]
    print("self-test: an add-on file under a new folder, missing from the .toc, is %s%s"
          % ("flagged" if ok else "MISSED", "" if ok else " (problems: %s)" % bad))
    return 0 if ok else 1


def main():
    if "--self-test" in sys.argv:
        return self_test()
    files, bad = check(ROOT)
    for b in bad:
        print("  " + b)
    print("toc: %d files, %s" % (len(files), "%d problems" % len(bad) if bad else "OK"))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
