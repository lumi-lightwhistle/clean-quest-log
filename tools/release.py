"""The next release's version and changelog, from the titles of the commits on main since the last release
(docs/RELEASING.md). Run by the Release workflow and, as a preview, by CI's zip job; read only, apart from --changelog.

Usage: python tools/release.py [--kind release|beta] [--version X.Y.Z] [--pr-title TITLE] [--pr-body TEXT]
                               [--changelog FILE] [--github-output FILE] [--self-test]

- The last release is the newest `vX.Y.Z` tag on HEAD's history; before the first one, 0.0.0 and the commit BASE (main when
  the pipeline was set up, 17 Dec 2026, nothing ever released).
- A version written by hand: a `## X.Y.Z` section in CHANGELOG.md, above the last release, is the next one, and its text is the
  notes instead of the titles (1.0.0, the first). Once out it stays there: later changelogs use that text for it.
- Commits are read with --first-parent, so a PR counts once by its title (squash-merged: the title is the commit;
  a merge commit, "Merge pull request #N from ...": the PR title is its body's first line).
  `feat` lines go under "✨ New", `fix` under "🐛 Fixed", `perf` under "⚡ Faster"; other types (docs, chore, ci, refactor, test)
  are not for players and stay out. A title like `fix(map): a pick shows at once (#12)` becomes "A pick shows at once".
- The next version: before 1.0, a feat or a `!` (breaking) raises the minor number, anything else the patch; from 1.0,
  `!` raises the major, feat the minor. --version sets it by hand (the first CurseForge release, say 1.0.0). A beta
  is the next version plus `-beta.N`; after a beta with a higher number, that number is next.
- It stops (exit 1) when there is no player-facing line since the last release and no --version, when --version isn't
  above the last release or isn't the one written by hand, on a second beta of the same commit, and on
  code older than a release or beta that is out (an old run started again).
- A big PR may list more lines for players in its description, each as a list item `- feat: ...` (or fix, perf): the
  squash commit's body is the PR's description, so they count with its title. GitHub wraps that body at 72 characters,
  so an item runs on until an empty line, a new list item, a heading, a rule, a code block or a comment.
- --pr-title (and --pr-body) add a would-be commit on top (CI's preview of "if you release after this PR").
- --changelog writes the whole changelog: this version, then every earlier tagged release (betas left out),
  newest first, with a line across the page between one release and the next. The packager ships it and CurseForge shows it.
- Prints `version`, `tag` and the version's notes; --github-output also appends them to that file.
"""
import datetime
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BASE = "fcedfc6a366895b06d07937fc49d69c27b9c8752"
SECTIONS = [("feat", "✨ New"), ("fix", "🐛 Fixed"), ("perf", "⚡ Faster")]  # as Clean Quest Tracker's
TITLE = re.compile(r"^(?P<type>[a-z]+)(?:\([^)]*\))?(?P<bang>!)?:\s*(?P<text>.+?)\s*$")
TAG = re.compile(r"^v(\d+)\.(\d+)\.(\d+)(?:-beta\.(\d+))?$")
DIVIDER = "\n\n---\n\n"  # a line across the page; right under text, without the empty line, it would make a heading
# A line break inside a paragraph or a list item: no empty line, list item, heading, rule, code block or comment comes
# next. As in Markdown, of the numbers only "1." starts a list there ("... at level / 60. It hides" runs on).
WRAP = re.compile(r"[ \t]*\r?\n(?![ \t]*(?:\r?\n|\Z|[-*+][ \t]|1[.)][ \t]|#{1,6}[ \t]|[-*_]{3}|```|~~~|<!--))[ \t]*")

CAPITAL = re.compile(r"""^["'\u201c\u2018]?\w""")  # a line's first letter, after a quote mark too


def git(*args, cwd=ROOT):
    return subprocess.run(["git", *args], cwd=cwd, capture_output=True, text=True, encoding="utf-8",
                          check=True).stdout


def parse(title):
    """(type, breaking, line for players) of a conventional title, or None."""
    m = TITLE.match(title.strip())
    if not m:
        return None
    text = re.sub(r"\s*\(#\d+\)$", "", m.group("text"))
    return m.group("type"), bool(m.group("bang")) or "BREAKING CHANGE" in title, CAPITAL.sub(lambda c: c.group().upper(), text)


def tags(cwd, which):
    """The vX.Y.Z[-beta.N] tags, newest first: [(name, (x, y, z), beta or None)]. which: --merged (HEAD's history),
    --no-merged (the rest) or --points-at (on HEAD itself)."""
    out = []
    for name in git("tag", which, "HEAD", "--list", "v*", cwd=cwd).split():
        m = TAG.match(name)
        if m:
            out.append((name, tuple(int(m.group(i)) for i in (1, 2, 3)), int(m.group(4)) if m.group(4) else None))
    return sorted(out, key=lambda t: (t[1], t[2] is None, t[2] or 0), reverse=True)


def titles(since, until, cwd):
    """[(title, body)] of the first-parent commits, newest first."""
    rng = "%s..%s" % (since, until) if since else until
    out = git("log", "--first-parent", "--format=%s%x1f%b%x1e", rng, cwd=cwd)
    return [tuple((c.split("\x1f") + [""])[:2]) for c in (x.strip("\n") for x in out.split("\x1e")) if c.strip()]


def extra(body):
    """The `- feat: ...` items of a commit's body (a PR's description), each on one line again."""
    return [m.group(1) for m in re.finditer(r"^- ((?:feat|fix|perf)\b.*)$", WRAP.sub(" ", body or ""), re.M)]


def notes(commits):
    """{section: [lines]} and whether any is breaking, from (title, body) newest first, listed oldest first."""
    got, breaking = {}, False
    for title, body in reversed(commits):
        if re.match(r"Merge pull request #\d+ from ", title):  # GitHub's merge commit: the PR title, then its text
            title, _, body = (body.strip() + "\n").partition("\n")
        for line in [title] + extra(body):
            p = parse(line)
            if not p:
                continue
            breaking |= p[1]
            for typ, head in SECTIONS:
                if p[0] == typ:
                    got.setdefault(head, []).append(p[2])
    return got, breaking


def render(version, date, got, words=None):
    """A version's section: the text written for it, or the titles' lines."""
    out = ["## %s (%s)" % (version, date), ""]
    if words:
        return "\n".join(out + [words, ""])
    for _, head in SECTIONS:
        if got.get(head):
            out += ["### " + head, ""] + ["- " + line for line in got[head]] + [""]
    return "\n".join(out)


def bump(last, got, breaking):
    x, y, z = last
    if x == 0:
        return (0, y + 1, 0) if breaking or got.get(SECTIONS[0][1]) else (0, y, z + 1)
    if breaking:
        return (x + 1, 0, 0)
    return (x, y + 1, 0) if got.get(SECTIONS[0][1]) else (x, y, z + 1)


def by_hand(cwd):
    """{(x, y, z): text} of CHANGELOG.md's `## X.Y.Z` sections."""
    path = Path(cwd) / "CHANGELOG.md"
    text = path.read_text(encoding="utf-8") if path.exists() else ""
    parts = re.split(r"^## (\d+)\.(\d+)\.(\d+)\b.*$", text, flags=re.M)[1:]
    return {tuple(int(n) for n in parts[i:i + 3]): parts[i + 3].strip() for i in range(0, len(parts), 4)}


def plan(cwd=ROOT, kind="release", version=None, pr_title=None, pr_body=None, today=None):
    """{version, tag, notes, changelog}; raises SystemExit when there is nothing to release."""
    today = today or datetime.datetime.now(datetime.timezone.utc).date().isoformat()
    later = [] if pr_title else tags(cwd, "--no-merged")  # a PR's preview may be of a branch behind main
    if later:
        raise SystemExit("This is older code than %s, already out: release from the newest main." % later[0][0])
    all_tags = tags(cwd, "--merged")
    releases = [t for t in all_tags if t[2] is None]
    known = subprocess.run(["git", "cat-file", "-e", BASE + "^{commit}"], cwd=cwd, capture_output=True)
    base = BASE if known.returncode == 0 else None  # the start of the first release's notes
    since, last = releases[0][:2] if releases else (base, (0, 0, 0))
    words = by_hand(cwd)
    ahead = [v for v in words if v > last]
    if len(ahead) > 1:
        raise SystemExit("CHANGELOG.md has %d versions that aren't out: keep one." % len(ahead))
    lines = titles(since, "HEAD", cwd)
    if pr_title:
        lines.insert(0, (pr_title, pr_body or ""))
    got, breaking = notes(lines)
    if not got and not version and not ahead:
        raise SystemExit("Nothing for players since %s: no feat, fix or perf titles." % (since or "the start"))
    if version:
        if not re.fullmatch(r"\d+\.\d+\.\d+", version):
            raise SystemExit("--version must look like 1.2.3, not %r" % version)
        nxt = version
        if tuple(int(n) for n in version.split(".")) <= last:
            raise SystemExit("%s is not above the last version, %d.%d.%d." % ((version,) + last))
        if ahead and version != "%d.%d.%d" % ahead[0]:
            raise SystemExit("CHANGELOG.md has the words for %d.%d.%d, not out yet: release that, or change its number." % ahead[0])
    elif ahead:
        nxt = "%d.%d.%d" % ahead[0]
    else:
        nxt = "%d.%d.%d" % max([bump(last, got, breaking)] + [t[1] for t in all_tags])  # not below a beta's number
    if kind == "beta":
        same = [] if pr_title else [t[0] for t in tags(cwd, "--points-at") if t[2] is not None]
        if same:
            raise SystemExit("%s is this same code: nothing has been merged since." % same[0])
        n = max([t[2] for t in all_tags if t[2] is not None and "%d.%d.%d" % t[1] == nxt] + [0]) + 1
        nxt = "%s-beta.%d" % (nxt, n)
    section = render(nxt, today, got, words[ahead[0]] if ahead else None)
    parts = [section]
    for i, (name, number, _) in enumerate(releases):  # every earlier release, newest first, from the commits between tags
        prev = releases[i + 1][0] if i + 1 < len(releases) else base
        date = git("log", "-1", "--format=%cs", name, cwd=cwd).strip()
        parts.append(render(name[1:], date, notes(titles(prev, name, cwd))[0], words.get(number)))
    return {"version": nxt, "tag": "v" + nxt, "notes": section,
            "changelog": "# Changelog\n\n" + DIVIDER.join(p.strip() for p in parts) + "\n"}


def main(argv):
    import argparse
    sys.stdout.reconfigure(encoding="utf-8")  # a Windows console can't print the headings' icons otherwise
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--kind", choices=["release", "beta"], default="release")
    ap.add_argument("--version")
    ap.add_argument("--pr-title")
    ap.add_argument("--pr-body")
    ap.add_argument("--changelog")
    ap.add_argument("--github-output")
    ap.add_argument("--self-test", action="store_true")
    a = ap.parse_args(argv)
    if a.self_test:
        return self_test()
    p = plan(kind=a.kind, version=a.version or None, pr_title=a.pr_title or None,
             pr_body=a.pr_body)
    if a.changelog:
        Path(a.changelog).write_text(p["changelog"], encoding="utf-8", newline="\n")
    print("version=%s\ntag=%s\n\n%s" % (p["version"], p["tag"], p["notes"]))
    if a.github_output:
        with open(a.github_output, "a", encoding="utf-8", newline="\n") as f:
            f.write("version=%s\ntag=%s\nnotes<<NOTES_END\n%s\nNOTES_END\n" % (p["version"], p["tag"], p["notes"]))
    return 0


def self_test():
    """A made-up repo: titles to sections, wrapped items, the bumps, betas, a tag's own section, the refusals."""
    fails = []

    def check(what, got, want):
        if got != want:
            fails.append("%s: got %r, want %r" % (what, got, want))

    def refused(what, **options):
        try:
            plan(d, **options)
            fails.append("%s: want a refusal" % what)
        except SystemExit:
            pass

    for title, want in (("feat: \"choose one\" shows", "\"Choose one\" shows"), ("fix: a chain", "A chain"), ("fix: /cql check", "/cql check")):
        check("a line's capital", parse(title)[2], want)

    with tempfile.TemporaryDirectory() as d:
        # Inside a git hook or `git rebase --exec`, GIT_DIR and the like name the real repo and this would write to it:
        # drop them all. A made-up one goes in first, to show that they are dropped.
        os.environ["GIT_DIR"] = str(Path(d, "from-a-hook"))
        for name in [n for n in os.environ if n.upper().startswith("GIT_")]:
            del os.environ[name]
        os.environ.update(GIT_AUTHOR_DATE="2026-12-20T10:00:00Z", GIT_COMMITTER_DATE="2026-12-20T10:00:00Z",
                          GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM="1")  # no signing or hooks of this machine

        def run(*args):
            subprocess.run(args, cwd=d, check=True, capture_output=True)

        def commit(title):
            run("git", "commit", "-q", "--allow-empty", "-m", title)

        run("git", "init", "-q")
        check("a git hook's GIT_DIR left alone", Path(d, "from-a-hook").exists(), False)
        run("git", "config", "user.email", "t@example.com")
        run("git", "config", "user.name", "t")
        def log(text):
            Path(d, "CHANGELOG.md").write_text("# Changelog\n" + text, encoding="utf-8")

        log("")
        run("git", "add", "-A")
        commit("chore: start")
        commit("docs: notes")
        refused("only docs and chore since the start")
        log("\n## 0.1.0\n\nThe first version.\n\n### New\n\n- By hand\n")
        p = plan(d, today="2026-12-20")
        check("a version by hand is next", p["version"], "0.1.0")
        check("its own words", p["notes"], "## 0.1.0 (2026-12-20)\n\nThe first version.\n\n### New\n\n- By hand\n")
        check("and a beta of it", plan(d, kind="beta")["version"], "0.1.0-beta.1")
        check("its number given", plan(d, version="0.1.0")["version"], "0.1.0")
        refused("a number that isn't the one by hand", version="0.3.0")
        run("git", "tag", "v0.1.0")
        refused("nothing since the version by hand")
        commit("fix(map): a pick shows at once (#3)")
        p = plan(d)
        check("fix before 1.0", p["version"], "0.1.1")
        check("fix line", "- A pick shows at once" in p["notes"], True)
        check("titles, not the words of the last one", "By hand" in p["notes"], False)
        log("\n## 0.3.0\n\nA.\n\n## 0.2.0\n\nB.\n\n## 0.1.0\n\nThe first version.\n")
        refused("two versions by hand that aren't out")
        log("\n## 0.1.0\n\nThe first version.\n")
        run("git", "commit", "-q", "--allow-empty", "-m", "feat: Map mode", "-m",
            "Why it changed.\n\n- feat: the chain over the map\n- fix: a row's hover\n* fix: a squashed commit\n\n"
            "- feat: a long line that GitHub\nwraps at 72 characters,\n  indented or not\n- fix: one more\n"
            "## Tested\nYes.")
        commit("perf: idle calls down")
        p = plan(d)
        check("feat before 1.0", p["version"], "0.2.0")
        check("sections in order", re.findall(r"### (.+)", p["notes"]), ["✨ New", "🐛 Fixed", "⚡ Faster"])
        check("lines from the body", ["- The chain over the map" in p["notes"], "- A row's hover" in p["notes"],
                                      "squashed" in p["notes"]], [True, True, False])
        check("a wrapped item is read whole, and ends", [
            "- A long line that GitHub wraps at 72 characters, indented or not\n" in p["notes"],
            "- One more\n" in p["notes"]], [True, True])
        text = "- fix: one\r\ntwo\r\n\r\nWhy.\r\n- perf: three\r\n```\r\nx"
        check("a wrapped item in a PR's text (CRLF)", notes([("docs: a", text)])[0],
              {"🐛 Fixed": ["One two"], "⚡ Faster": ["Three"]})
        check("a wrapped item goes on after a number", extra("- fix: hidden at level\n60. Back at 59"),
              ["fix: hidden at level 60. Back at 59"])
        for end in ("1. a", "  - a", "# a", "---", "***", "```", "~~~", "<!-- a -->"):
            check("an item ends at " + end, extra("- fix: one\n%s\nb" % end), ["fix: one"])
        check("a released version keeps its own words", p["changelog"].rstrip().endswith(
            "## 0.1.0 (2026-12-20)\n\nThe first version."), True)
        check("a line between one release and the next, none before the first or after the last",
              re.findall(r"^(?:## [\d.]+|---)", p["changelog"], re.M), ["## 0.2.0", "---", "## 0.1.0"])
        check("an empty line on both sides of it", p["changelog"].count("\n\n---\n\n## "), 1)
        check("none in the notes of one release", "---" in p["notes"], False)
        check("beta", plan(d, kind="beta")["version"], "0.2.0-beta.1")
        run("git", "tag", "v0.2.0-beta.1")
        refused("a second beta of the same commit", kind="beta")
        check("a beta with a PR on top", plan(d, kind="beta", pr_title="fix: a")["version"], "0.2.0-beta.2")
        check("a release of the beta's commit", plan(d)["version"], "0.2.0")
        commit("docs: more notes")
        check("second beta", plan(d, kind="beta")["version"], "0.2.0-beta.2")
        run("git", "tag", "v0.5.0-beta.1")
        check("a release after a beta numbered by hand", plan(d)["version"], "0.5.0")
        run("git", "tag", "-d", "v0.5.0-beta.1")
        check("by hand", plan(d, version="1.0.0")["version"], "1.0.0")
        run("git", "tag", "v1.0.0")
        commit("fix: after one")
        p = plan(d, pr_title="feat!: new save format")
        check("breaking after 1.0", p["version"], "2.0.0")
        check("earlier release's section", "## 1.0.0 (2026-12-20)" in p["changelog"], True)
        check("its lines", p["changelog"].count("- Map mode"), 1)
        check("betas left out", "beta" in p["changelog"], False)
        check("plain fix after 1.0", plan(d)["version"], "1.0.1")
        run("git", "commit", "-q", "--allow-empty", "-m", "Merge pull request #7 from o/feat-x", "-m",
            "feat: the merged PR's title\n\n- fix: a line from its text")
        p = plan(d)
        check("a merge commit's PR title", ["- The merged PR's title" in p["notes"], "- A line from its text" in
                                            p["notes"], p["version"]], [True, True, "1.1.0"])
        refused("v1.0.0 exists", version="1.0.0")
        refused("a number below the last release", version="0.9.0")
        run("git", "switch", "-q", "-c", "later")
        commit("feat: later")
        run("git", "tag", "v1.1.0")
        run("git", "switch", "-q", "-")
        refused("an old run after a newer release")
        refused("an old run, numbered by hand", version="3.0.0")
        check("a preview of a branch behind main", plan(d, pr_title="docs: a")["version"], "1.1.0")
    for f in fails:
        print(f)
    print("release self-test: %s" % ("FAILED" if fails else "ok"))
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
