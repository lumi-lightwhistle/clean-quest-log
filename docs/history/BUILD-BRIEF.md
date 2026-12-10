Build the Clean Quest Log WoW add-on from its approved plan.

**Approval:** I (the user) approve `Clean Quest Log\PLAN.md` as it stands after Codex's round 5. The plan review loop is over; do not run more plan rounds. Build it.

**Read first:**
- `C:\Users\jackp\Desktop\WoW Forever Add-ons\Clean Quest Log\PLAN.md` — the full plan: files, layout, behaviour, data, milestones M0–M5, proof checks (section 6), risks, assumptions, and every review decision (section 10). It is the source of truth together with the mock.
- `PLAN-REVIEW-LOG.md` (same folder) — only if you need the history behind a decision.
- The mock: `..\Clean Quest Log - Mockup\index.html` + `data.js` + `assets\` at `#heroic-gilded`, and `BUILD-SPEC.md` there. The mock wins over the spec. Read slices, not whole files.

**Do:**
1. Build milestones M0 to M5 in order, as PLAN.md section 5 says, with the proof checks in section 6 (scope-aware globals check, offline tests via lupa Lua 5.1 with a WoW stub, TOC check, art check). Show each test suite failing once on purpose.
2. M1 ends with an in-game step: **ask me before the first copy** into `D:\World of Warcraft\_forever_\Interface\AddOns\CleanQuestLog\`. Then I restart the game, run `/cql check` and `/cql check <questID>` (before and after collapsing a header), and take a screenshot with the game's screenshot key. Calibrate k, run the absolute-size check, and settle the two in-game unknowns before M2. If collapsed headers hide quests, ask me before M2. After the first copy, copy only changed files; tell me when a change needs a full restart (new files or TGAs) and when `/reload` is enough.
3. After M5, have Codex inspect the code read-only, at most 2 rounds: `python ".claude/hooks/codex_plan_review.py"` from `C:\Users\jackp\Desktop\WoW Forever Add-ons` (see `.claude\hooks` for how to point it at code instead of a plan, or ask me).
4. Give me the in-game checklist from PLAN.md 6.6 and A4.

**Don't:**
- Touch Kerzo, Questie, CleanQuestTracker (or its worktrees), saved variables, or other add-ons. They are read-only references. Ship none of Kerzo's art or code.
- Start WoW. I test in the instance I have open.
- Commit, push or create a GitHub repo. `git init` locally is fine.
- Delete anything without asking.

**Integration contract:** CleanQuestTracker calls `_G.CleanQuestLog.OpenQuest(questID)` through `pcall` and expects `true` only when the quest was opened (PLAN.md A6).

**Done means** (PLAN.md section 3): the window matches the mock 1:1 (every spec §2 box within 1 unit, per the comparison procedure in 4.2), I confirm the spec §4 behaviours in game, the proof checks pass, and Codex's code inspection approves. Report what was and wasn't checked in game.

Save tokens: read slices, and use a cheaper subagent for wide searches.
