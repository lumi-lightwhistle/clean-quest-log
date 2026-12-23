"""The space report (the bloat guards, 16 Dec 2026): what the add-ons folder holds, so design rounds' working files
don't build up again (the lean-down audit found 4.4 GB in ..\\CQL-session-prompts). Reads only; it never deletes.

Usage: python tools/space.py            the add-ons folder's top folders by size; each round folder of
                                        CQL-session-prompts and CQT-session-prompts, flagged when over 20 MB or closed
                                        (not in its repo's "Open rounds" list:
                                        CQL docs/STATUS.md, CQT CLAUDE.local.md); every git worktree of the
                                        add-ons' repos and whether its branch is merged
       python tools/space.py --top N    only the N biggest rounds of each prompts folder (the flagged ones always show)
       python tools/space.py --self-test   the reading of the Open rounds list, on made-up text

A round folder keeps the brief, the published playground's source, the chosen art, the reference crops the next step
needs and the scripts; renders, candidates, frames and number arrays go in the session's scratchpad. A closed round's
folder is deleted by the session that closes it (..\\CLAUDE.md, the user's standing OK of 16 Dec 2026). The hand-over
runs this (docs/agents/workflow.md). Exit 0 always: it reports; it never deletes.
"""
import argparse
import os
import re
import subprocess
import sys
from pathlib import Path

ADDONS = Path(__file__).resolve().parent.parent.parent
# Each prompts folder, its repo and the file listing its open rounds ("Open rounds: `name`, `name`"). CQT's line is in
# CLAUDE.local.md (not in git): CQT has no STATUS, and a repo file there needs a PR.
PROMPTS = {"CQL-session-prompts": ("Clean Quest Log", "docs/STATUS.md"),
           "CQT-session-prompts": ("Clean Quest Tracker", "CLAUDE.local.md")}
ROUND_CAP = 20 * 1024 * 1024


# ---------------------------------------------------------------------------------------------------- sizes
def size(path):
    """(bytes, files) under path, links not followed."""
    total = files = 0
    if path.is_file():
        return path.stat().st_size, 1
    for root, dirs, names in os.walk(path, followlinks=False):
        for n in names:
            try:
                total += os.lstat(os.path.join(root, n)).st_size
                files += 1
            except OSError:
                pass
    return total, files


def human(n):
    for unit in ("B", "KB", "MB", "GB"):
        if n < 1024 or unit == "GB":
            return ("%.1f %s" % (n, unit)) if unit != "B" else "%d B" % n
        n /= 1024.0


# ---------------------------------------------------------------------------------------------------- worktrees
def git(repo, *args):
    r = subprocess.run(["git", "-C", str(repo), *args], capture_output=True, text=True)
    return r.stdout.strip() if r.returncode == 0 else ""


def worktrees():
    """[(repo, path, branch, merged into)] for every worktree but each repo's own checkout. A branch counts as merged
    when it is an ancestor of main (or master) or of the branch the repo's own checkout is on."""
    out = []
    for repo in sorted(p for p in ADDONS.iterdir() if (p / ".git").is_dir()):
        current = git(repo, "branch", "--show-current")
        bases = [b for b in ("main", "master", current) if b and git(repo, "rev-parse", "--verify", "-q", b)]
        entry = {}
        for line in git(repo, "worktree", "list", "--porcelain").splitlines() + [""]:
            if line.startswith("worktree "):
                entry = {"path": Path(line[9:])}
            elif line.startswith("branch "):
                entry["branch"] = line[7:].replace("refs/heads/", "", 1)
            elif line == "detached":
                entry["branch"] = None
            elif not line and entry:
                if entry["path"].resolve() != repo.resolve():
                    b = entry.get("branch")
                    into = [x for x in dict.fromkeys(bases) if b and x != b and subprocess.run(
                        ["git", "-C", str(repo), "merge-base", "--is-ancestor", b, x], capture_output=True).returncode == 0]
                    out.append((repo.name, entry["path"], b or "(detached)", into))
                entry = {}
    return out


def listed(text):
    """The names in backticks of the text's "Open rounds" list, however many lines it is wrapped over: to the next blank
    line, heading or list item. None when it has none. A name too many keeps a folder; one missed would have it deleted
    (23 Dec 2026: only the first line was read, and ten open rounds said "CLOSED: delete")."""
    lines = text.splitlines()
    for i, line in enumerate(lines):
        if "Open rounds" in line:
            part = [line.split("Open rounds", 1)[1]]
            for more in lines[i + 1:]:
                if not more.strip() or re.match(r"\s*([-*+]|#+|\d+\.)\s", more):
                    break
                part.append(more)
            return set(re.findall(r"`([^`]+)`", " ".join(part)))
    return None


def open_rounds(repo, listing):
    """The open rounds the listing file names (listed), or None when it can't be read or has no such list."""
    status = ADDONS / repo / listing
    try:
        return listed(status.read_text(encoding="utf-8"))
    except OSError:
        return None


def self_test():
    cases = [
        ("one line", "- Open rounds: `a`, `b`\n- Next: `c`\n", {"a", "b"}),
        ("wrapped over three lines", "## Guards. Open rounds: `a`,\n  `b`, `c`,\n  `d`\n\n## Next `e`\n", {"a", "b", "c", "d"}),
        ("up to the next list item", "- Open rounds: `a` (built),\n  `b`\n- `Releases/`: old\n", {"a", "b"}),
        ("up to the next heading", "Open rounds: `a`\n## `b`\n", {"a"}),
        ("not what stands before it", "`x`. Open rounds: `a`\n", {"a"}),
        ("a list with none open", "Open rounds: none\n\n`a`\n", set()),
        ("no such list", "Rounds: `a`\n", None),
    ]
    fails = ["%s: %r, want %r" % (name, listed(text), want) for name, text, want in cases if listed(text) != want]
    for f in fails:
        print("FAIL " + f)
    print("space self-test: %s" % ("FAILED" if fails else "ok"))
    return 1 if fails else 0


def rel(path):
    try:
        return Path(path).resolve().relative_to(ADDONS).as_posix()
    except ValueError:
        return str(path)


# ---------------------------------------------------------------------------------------------------- report
def main():
    ap = argparse.ArgumentParser(description="Sizes of the add-ons folder, its round folders and worktrees. Reads only.")
    ap.add_argument("--top", type=int, metavar="N")
    ap.add_argument("--self-test", action="store_true")
    a = ap.parse_args()
    if a.self_test:
        return self_test()

    tops = [(size(p), p.name + ("/" if p.is_dir() else "")) for p in ADDONS.iterdir()]
    tops.sort(key=lambda t: -t[0][0])
    print("%s: %s in %d files" % (ADDONS.name, human(sum(s for (s, _), _ in tops)), sum(f for (_, f), _ in tops)))
    for (s, f), name in tops:
        if s >= 1024 * 1024:
            print("  %10s %8d files  %s" % (human(s), f, name))
    print("  (folders and files under 1 MB not shown)")

    flagged = 0
    for prompts, (repo, listing) in PROMPTS.items():
        base = ADDONS / prompts
        if not base.is_dir():
            continue
        opened = open_rounds(repo, listing)
        rounds = sorted(((size(p), p.name) for p in base.iterdir()), key=lambda t: -t[0][0])
        print("\n%s: %d rounds, %s%s" % (prompts, len(rounds), human(sum(s for (s, _), _ in rounds)),
                                         "" if opened is not None else " (%s/%s has no Open rounds list)" % (repo, listing)))
        for i, ((s, f), name) in enumerate(rounds):
            notes = (["OVER 20 MB"] if s > ROUND_CAP else []) + (
                ["CLOSED: delete"] if opened is not None and name not in opened else [])
            flagged += bool(notes)
            if a.top is None or i < a.top or notes:
                print("  %10s %8d files  %s%s" % (human(s), f, name, "  " + ", ".join(notes) if notes else ""))
    print("\n%d round folder(s) flagged (over 20 MB, or closed: not in the repo's Open rounds list)" % flagged)

    trees = worktrees()
    print("\nGit worktrees: %d" % len(trees))
    for repo, path, branch, into in trees:
        print("  %s  %s  [%s]  %s" % (repo, rel(path), branch,
                                      "merged into " + ", ".join(into) if into else "NOT merged"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
