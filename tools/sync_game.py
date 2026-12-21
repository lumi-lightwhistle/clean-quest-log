"""Compares the add-on as the working tree has it with the installed copy the game loads, and copies what differs.

Usage: python tools/sync_game.py            dry run: files changed, missing in the game folder, and extras there
       python tools/sync_game.py --apply PATH ...   copy only these changed or missing files: your own, when other
                                            sessions share the checkout (the rest are listed, not copied)
       python tools/sync_game.py --apply    copy every changed and missing file (extras are only listed)
       python tools/sync_game.py --verify [PATH ...]   every file the installed .toc names and every Media file is
                                            there, byte for byte, or only these (run it before asking the user to
                                            /reload or restart)
       python tools/sync_game.py --remove PATH ...   delete these extras from the game folder (only after the user's yes)
       python tools/sync_game.py --self-test   a copy of two changed files, one named, in a temporary folder
The shipped set is the working tree's CleanQuestLog.toc, every file it lists, and Media/ (not git: a milestone may be
uncommitted). The installed folder is read from CLAUDE.local.md ("Installed add-on"), or --dest.
After a sync, AGENTS.md step 4 says whether /reload is enough or the game needs a restart.
"""
import argparse
import contextlib
import filecmp
import io
import re
import shutil
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TOC = "CleanQuestLog.toc"


def installed_dir():
    local = ROOT / "CLAUDE.local.md"
    if local.exists():
        m = re.search(r"`([A-Za-z]:\\[^`]*?CleanQuestLog)\\?`", local.read_text(encoding="utf-8"))
        if m:
            return Path(m.group(1))
    return None


def toc_files(root):
    out = []
    for line in (root / TOC).read_text(encoding="utf-8-sig").splitlines():
        line = line.strip()
        if line and not line.startswith("#"):
            out.append(line.replace("\\", "/"))
    return out


def shipped(root):
    files = [TOC] + toc_files(root)
    files += [p.relative_to(root).as_posix() for p in sorted((root / "Media").rglob("*")) if p.is_file()]
    return files


def installed(dest):
    return [p.relative_to(dest).as_posix() for p in sorted(dest.rglob("*")) if p.is_file()]


def sync(root, dest, apply=None, verify=None, remove=None):
    """The dry run, or --apply / --verify / --remove: apply and verify are None (not asked), [] (every file) or the
    paths named. Returns the exit code."""
    want = shipped(root)
    missing = [f for f in want if not (root / f).exists()]
    if missing:
        print("the .toc names files the working tree lacks: " + ", ".join(missing))
        return 1
    have = set(installed(dest))
    changed = [f for f in want if f in have and not filecmp.cmp(root / f, dest / f, shallow=False)]
    absent = [f for f in want if f not in have]
    extra = sorted(have - set(want))
    named = [f.replace("\\", "/") for f in (apply or verify or [])]
    unknown = [f for f in named if f not in want]
    if unknown:
        print("not shipped (the .toc's files and Media/), refused: " + ", ".join(unknown))
        return 1
    if remove:
        bad = [f for f in remove if f not in extra]
        if bad:
            print("not extras, refused: " + ", ".join(bad))
            return 1
        for f in remove:
            (dest / f).unlink()
            print("removed  " + f)
        return 0
    if verify is not None:
        dtoc = toc_files(dest) if (dest / TOC).exists() else []
        bad = [f for f in [TOC] + dtoc if not (dest / f).exists() and (not named or f in named)]
        bad += ["%s differs" % f for f in changed if not named or f in named]
        bad += ["%s missing" % f for f in absent if not named or f in named]
        for b in bad:
            print("FAIL " + b)
        print("verify: %s (%d files %s)" % ("FAILED" if bad else "OK", len(named or want),
                                            "named" if named else "shipped"))
        return 1 if bad else 0
    for f in changed:
        print("changed  " + f)
    for f in absent:
        print("missing  " + f)
    for f in extra:
        print("extra    " + f)
    if apply is not None:
        copy = [f for f in changed + absent if not named or f in named]
        for f in copy:
            (dest / f).parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(root / f, dest / f)
        print("copied %d file(s) to %s" % (len(copy), dest))
        same = [f for f in named if f not in copy]
        if same:
            print("already the same, not copied: " + ", ".join(same))
        left = [f for f in changed + absent if f not in copy]
        if left:
            print("not copied (not named; another session's?): " + ", ".join(left))
    else:
        copy = changed + absent
        print("sync: %d changed, %d missing, %d extra (dry run; --apply PATH ... copies)" % (len(changed), len(absent),
                                                                                         len(extra)))
    restart = any(f == TOC or f.endswith(".tga") for f in absent if f in copy) or any(
        f.endswith((".tga", ".toc")) for f in changed if f in copy)
    if copy:
        print("then: " + ("a full game restart (new or changed .toc or textures)" if restart else "/reload"))
    return 0


def self_test():
    """Two files changed, one named: only it is copied, the other is listed, and verify of the named one passes."""
    problems = []
    with tempfile.TemporaryDirectory() as tmp:
        root, dest = Path(tmp) / "repo", Path(tmp) / "game"
        for base in (root, dest):
            (base / "Media").mkdir(parents=True)
            (base / TOC).write_bytes(b"## Interface: 16001\nA.lua\nB.lua\n")
            (base / "Media" / "x.tga").write_bytes(b"x")
        for name in ("A.lua", "B.lua"):
            (dest / name).write_bytes(b"-- old\n")
            (root / name).write_bytes(b"-- mine\n" if name == "A.lua" else b"-- another session's\n")
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            code = sync(root, dest, apply=["A.lua"])
            vcode = sync(root, dest, verify=["A.lua"])
            whole = sync(root, dest, verify=[])
            refused = sync(root, dest, apply=["C.lua"])
        text = out.getvalue()
        if code or (dest / "A.lua").read_bytes() != b"-- mine\n":
            problems.append("the named file wasn't copied")
        if (dest / "B.lua").read_bytes() != b"-- old\n":
            problems.append("a file not named was copied")
        if "not copied (not named; another session's?): B.lua" not in text:
            problems.append("the file left alone isn't reported")
        if vcode or not whole:
            problems.append("verify: named %d, whole %d (want 0, 1)" % (vcode, whole))
        if not refused:
            problems.append("a path that isn't shipped was accepted")
    for line in problems:
        print("FAIL " + line)
    print("sync_game self-test: %s" % ("%d problem(s)" % len(problems) if problems else "ok"))
    return 1 if problems else 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--apply", nargs="*", metavar="PATH")
    ap.add_argument("--verify", nargs="*", metavar="PATH")
    ap.add_argument("--remove", nargs="+", metavar="PATH")
    ap.add_argument("--dest")
    ap.add_argument("--self-test", action="store_true")
    a = ap.parse_args()
    if a.self_test:
        return self_test()
    dest = Path(a.dest) if a.dest else installed_dir()
    if not dest or not dest.is_dir():
        print("no installed folder (CLAUDE.local.md or --dest): %s" % dest)
        return 2
    return sync(ROOT, dest, a.apply, a.verify, a.remove)


if __name__ == "__main__":
    sys.exit(main())
