# Releasing

How a change reaches players. The user's pick: `docs/decisions/process.md`, "Releasing".

## The flow
1. **Branch and PR.** Claude opens the PR from the user's account. The title is the changelog line players read:
   `feat: ...` (New), `fix: ...` (Fixed), `perf: ...` (Faster); `refactor`, `docs`, `chore`, `ci`, `test` stay out.
   A PR with more for players lists them in its description as list items: `- feat: ...` (a long one may wrap).
   GitHub drops the PR's title and description when it has one commit, and takes the commit's: merge with `--subject` and `--body-file`.
2. **Checks** (`.github/workflows/ci.yml`, `title.yml`), required on main:
   - `checks`: `tools/prereview.py`.
   - `zip`: the packager builds the zip (uploads nothing) and `tools/zipcheck.py` checks it. The run's page shows the
     zip's contents and the changelog if you released after this PR. The artifact "CleanQuestLog" is the add-on folder,
     for 14 days: download it and Extract All into `Interface\AddOns` (Windows makes the `CleanQuestLog` folder)
     to try the PR in game.
   - `title`: the PR title has a type.
3. **Merge.** Squash only, so the PR title is the commit. Auto-merge: `gh pr merge --auto --squash` merges once
   green. Dependabot's monthly PR (the actions the workflows use) is the user's to merge, once its checks pass.
4. **Release.** Actions > Release > Run workflow (or `gh workflow run release.yml`, optionally with
   `-f kind=beta`, `-f version=1.0.0` or `-f dry_run=true`). `release.yml` runs `tools/prereview.py`,
   `tools/release.py` (the version and changelog), puts the version in the `.toc`, takes the comments out of the Lua, builds and checks the zip,
   uploads to CurseForge, pushes the tag `vX.Y.Z` and makes the GitHub release with the zip. Nothing is committed:
   the repo's `.toc` says `Version: dev`, so a copy from the repo shows "dev" in the settings window.

## Set-up, once (the user's steps; Claude does the ones marked, with the user's OK)
1. Settings > General > Danger zone > Change visibility > Public. Email settings: "Keep my email addresses private".
2. Settings > General > Pull requests: squash only, default message "Pull request title and description", "Allow
   auto-merge", "Automatically delete head branches" (Claude: `gh api -X PATCH repos/...`).
3. Settings > Rules > Rulesets > New ruleset > Import a ruleset: `.github/ruleset-main.json` (main only through a
   PR, squash, checks `checks`, `zip`, `title` from GitHub Actions, no force push or delete; nobody bypasses it).
4. Delete the old branch `release-please--branches--main--components--CleanQuestLog` on GitHub.
5. CurseForge (authors.curseforge.com, World of Warcraft, Addons): create the project as Clean Quest Tracker's is: categories
   Quests & Leveling and HUDs, MIT, the avatar `docs/icon-400.png`, the description `docs/curseforge-description.html` (source view).
   Its number goes in the `.toc` (`## X-Curse-Project-ID`), a token in the secret `CF_API_TOKEN`. Review starts with the first file.

## Versions and the changelog (`tools/release.py`)
- From the first-parent commits on main since the last `vX.Y.Z` tag (before the first: commit `fcedfc6`, main on
  17 Dec 2026). Before 1.0: a feat raises the minor number, a fix or perf the patch; from 1.0: `!` the major.
- **Words written by hand win:** a `## X.Y.Z` section in `CHANGELOG.md`, above the last release, is the next release and its
  notes (1.0.0, the first: the titles before it were notes to ourselves).
- `version` sets the number by hand; it must be above the last release. After a beta with a
  higher number, the next release takes that number: a mistyped beta number sticks until its tag is deleted.
- It stops when there is nothing for players since the last release, on a second beta of the same commit, and on code
  older than a release or beta that is out (an old run started again: use Run workflow instead).
- The whole changelog (every tagged release, newest first, a line across the page between them, the headings' icons as
  Clean Quest Tracker's) is written into the zip's `CHANGELOG.md`; CurseForge shows it. The repo's `CHANGELOG.md` is not changed.
- `python tools/release.py` previews the next release here; `--self-test` checks it on a made-up repo.

## Packaging
- `BigWigsMods/packager@v2`, config `.github/pkgmeta.yml`. Interface 16001 is WoW Forever, game version 1.60.1.
- **Game versions need nothing by hand.** Each release looks up what is live and what is on the test realm (`tools/game_versions.py`)
  and writes it in the zip's `## Interface`; the packager makes CurseForge's Supported Game Versions from that. The live version is
  always in it. The repo's own line is what is used when the lookup gets no answer (the run then shows a warning).
- **After a game patch:** a hotfix (the same 1.60.x) needs nothing. For a new 1.60.x the last release already covers, because it was
  on the test realm then, nothing either. Otherwise release once more; with nothing new for players, give the version by hand.
  New quests in it: "What quests give", below.
- `tools/zipcheck.py ZIP`: one `CleanQuestLog/` folder; a real version; every file the `.toc` names, every Lua file
  named; nothing but the `.toc`, `CHANGELOG.md`, `LICENSE`, `Core`, `Data`, `UI`, `App`, `Settings`, `Media`.
- Players get the Lua without its comments (`tools/strip.py`; the repo and the copy in your game keep them): 40% less to load from disk.
  Every line stays where it is, so a player's error (`UI/List/ListRows.lua:120`) is that line of the release's tag:
  `git show v1.2.3:UI/List/ListRows.lua | sed -n 120p`. Both are compiled and must come out the same, or the run stops.
  To see it here: `python tools/strip.py --out FOLDER`.
- Locally: the packager is a bash script, and Git Bash has no `zip` (the 17 Dec dry run used a stand-in that calls
  Python's zipfile). CI's `zip` job is the real check.

## What quests give (`Data/QuestChoices.lua`; why: `docs/decisions/quest-rewards.md`)
Our own list of the quests with a choice of items. Worth bringing up to date before the release that follows a patch with new quests (the user
starts and shuts the game):
1. Copy `tools/CQLQuests` into `Interface\AddOns`, log in on any character and play on. After some minutes it says "done" in the chat: it has asked
   the game about every quest there may be. Shut the game, which writes them to its file.
2. `python tools/quest_choices.py` says what would change; `--write` writes it. It refuses files it can't be sure to read right.
3. Start the game again and type `/cqlquests`. Every quest is on disk now, as for someone who installs the add-on late: it says how many the
   game leaves choices out of, and names any quest the add-on shows otherwise than the list.
4. Take `CQLQuests` out of `Interface\AddOns`.

## Uploads
- CurseForge: once the `.toc` has `## X-Curse-Project-ID: <number>` and the repo has the secret `CF_API_TOKEN`
  (https://authors.curseforge.com/#/settings/api-tokens). Until then the upload step skips itself.
- Wago or WoWInterface later: add `## X-Wago-ID` / `## X-WoWI-ID` to the `.toc`, the secret `WAGO_API_TOKEN` /
  `WOWI_API_TOKEN`, and that variable to the "Upload to CurseForge" step's `env` in `release.yml`.

## When something fails
- Checks red: fix on the branch; the PR merges once green.
- Release failed before "Push the tag": nothing shipped; run it again.
- The upload worked but the tag push failed: don't rerun (CurseForge would get the file twice); push the tag by hand
  on the run's commit, then make the release as below.
- The tag is pushed but the GitHub release failed: a rerun stops (that code is out already); make it by hand:
  `gh release create vX.Y.Z <zip> --title X.Y.Z --notes-file <notes>` (the zip and notes are on the run's page).
