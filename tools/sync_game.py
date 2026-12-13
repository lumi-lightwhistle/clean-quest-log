"""Compares the add-on as the working tree has it with the installed copy the game loads, and copies what differs.

Usage: python tools/sync_game.py            dry run: files changed, missing in the game folder, and extras there
       python tools/sync_game.py --apply    copy the changed and missing files (extras are only listed)
       python tools/sync_game.py --verify   every file the installed .toc names and every Media file is there, byte
                                            for byte (run it before asking the user to /reload or restart)
       python tools/sync_game.py --remove PATH ...   delete these extras from the game folder (only after the user's yes)
The shipped set is the working tree's CleanQuestLog.toc, every file it lists, and Media/ (not git: a milestone may be
uncommitted). The installed folder is read from CLAUDE.local.md ("Installed add-on"), or --dest.
After a sync: /reload is enough for changed Lua; a new or removed .toc file or a new or changed TGA needs a restart.
"""
import argparse
import filecmp
import re
import shutil
import sys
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


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--apply", action="store_true")
    ap.add_argument("--verify", action="store_true")
    ap.add_argument("--remove", nargs="+", metavar="PATH")
    ap.add_argument("--dest")
    a = ap.parse_args()
    dest = Path(a.dest) if a.dest else installed_dir()
    if not dest or not dest.is_dir():
        print("no installed folder (CLAUDE.local.md or --dest): %s" % dest)
        return 2
    want = shipped(ROOT)
    missing = [f for f in want if not (ROOT / f).exists()]
    if missing:
        print("the .toc names files the working tree lacks: " + ", ".join(missing))
        return 1
    have = set(installed(dest))
    changed = [f for f in want if f in have and not filecmp.cmp(ROOT / f, dest / f, shallow=False)]
    absent = [f for f in want if f not in have]
    extra = sorted(have - set(want))
    if a.remove:
        bad = [f for f in a.remove if f not in extra]
        if bad:
            print("not extras, refused: " + ", ".join(bad))
            return 1
        for f in a.remove:
            (dest / f).unlink()
            print("removed  " + f)
        return 0
    if a.verify:
        dtoc = toc_files(dest) if (dest / TOC).exists() else []
        bad = [f for f in [TOC] + dtoc if not (dest / f).exists()]
        bad += ["%s differs" % f for f in changed] + ["%s missing" % f for f in absent]
        for b in bad:
            print("FAIL " + b)
        print("verify: %s (%d files shipped)" % ("FAILED" if bad else "OK", len(want)))
        return 1 if bad else 0
    for f in changed:
        print("changed  " + f)
    for f in absent:
        print("missing  " + f)
    for f in extra:
        print("extra    " + f)
    if a.apply:
        for f in changed + absent:
            (dest / f).parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(ROOT / f, dest / f)
        print("copied %d file(s) to %s" % (len(changed + absent), dest))
    else:
        print("sync: %d changed, %d missing, %d extra (dry run; --apply copies)" % (len(changed), len(absent), len(extra)))
    restart = any(f == TOC or f.endswith(".tga") for f in absent) or any(f.endswith((".tga", ".toc")) for f in changed)
    if changed or absent:
        print("then: " + ("a full game restart (new or changed .toc or textures)" if restart else "/reload"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
