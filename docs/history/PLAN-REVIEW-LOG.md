# Clean Quest Log: plan review log (append-only)

Each round: the date, the plan that was sent (PLAN.md at that time), Codex's review as returned by
`.claude/hooks/codex_plan_review.py` (the full text is also saved in `.claude/codex-reviews/`), and what was done with
each finding (accepted, or rejected with a reason). Approval means "Verdict: Go" with no medium or high finding open.
At most 5 rounds; if round 5 ends without approval, stop and ask the user.

## Before round 1 (9 Dec 2026)
- Recon done: spec, mock CSS/JS slices, the mock's `gen_data.py` (chain rules), Kerzo slices (frame template,
  art, Questie bridge, L key, map hooks, Spoken, TomTom), CleanQuestTracker `AGENTS.md`, `quirks.md`,
  `testing.md`, test stub and the `OpenQuest` call site in `CQT-open-in-log` (read only).
- The user's answers (spec §10): names and local git as proposed, Codex via the project script; Kerzo will be
  disabled; cog opens a Blizzard menu of the 20 idea switches; Share uses the real share call.

## Round 1 (9 Dec 2026, 11:18): "Verdict: Go with changes"
Sent: PLAN.md round 1. Saved review: `.claude/codex-reviews/2026-12-09 111837 manual.md`.

Codex's findings, verbatim in substance:
1. Abandon: the tracker uses `QuestMapQuestOptions_AbandonQuest`; the lower-level calls aren't verified. Capture the
   quest ID at popup open, recheck on Accept, wait for confirmed removal before success or moving the selection; test
   a quest disappearing while the popup is open.
2. Combat input: resetting `SetPropagateKeyboardInput` on PLAYER_REGEN_DISABLED conflicts with the plan's own combat
   rule; the one-frame reset can cross into combat. Test combat right after a consumed arrow key; verify Esc order.
3. Snapshot completeness: indices plus watches can't recover unwatched quests under collapsed headers. Move the check
   to M1 with a concrete test; check whether the XP getter reads the given quest or the selected one.
4. Live updates: QUEST_WATCH_UPDATE arrives before counts settle. Add a delayed refresh; test progress and the move
   to ready with the page open.
5. Proof checks: `gen_data.py` is absent from the workspace (use `data.js` rows as exact expected outputs); the copied
   `luacheck.py` never fails on free names (add the allowlist comparison or drop the claim).

Decisions (all accepted; details in PLAN.md section 10, round 1):
1. Accepted: popup captures ID; Accept rechecks presence and `CanAbandonQuest`; Blizzard's own call sequence;
   success only on QUEST_REMOVED or a snapshot without the quest, 5 s timeout; popup closes if its quest leaves.
2. Accepted with a redesign: Esc through a catcher frame in `UISpecialFrames` (no keyboard capture, works in combat);
   arrows captured only over the list and out of combat; the one-frame reset removed; the REGEN_DISABLED reset kept
   (runs before lockdown; DialogKey in this client does the same, `DialogKey_Numy\main.lua` 120-124) and it also
   disables keyboard input.
3. Accepted: fallback removed; M1 in-game test; if headers hide quests, the user chooses the fix before M2; XP getter
   compared against select-read-restore.
4. Accepted: QUEST_WATCH_UPDATE, 0.5 s second rebuild, one-second signature check while shown; "live" suite.
5. Accepted: `gen_data.py` and `questdb.py` copied to `tools/reference/`; chain suite compares exactly with `data.js`
   from a QuestieDB fixture; new `check_lua.py` fails on any free name outside `tools/globals.txt`.

Also changed by Claude: scale calibration (k, c) in 4.2, since Kerzo's XML sizes suggest its window wasn't at scale 1.

## Round 2 (9 Dec 2026, 11:23): Verdict: Go with changes
Review file: `.claude\codex-reviews\2026-12-09 112358 manual.md`.

Findings:
1. The combat test assumes its result: the stub runs PLAYER_REGEN_DISABLED before lockdown by construction. Test
   both orders; check on Forever that movement keys work right after the list consumes an arrow; redesign before M2
   if cleanup needs a protected call after lockdown starts.
2. M1 depends on M2 features: the collapsed-header test asks for a row and `OpenQuest` before they exist. M1's
   `/cql check` should report whether a known unwatched quest appears before and after collapsing its header, with
   the quest count and ready XP; test the row and `OpenQuest` in M2.
3. Snapshot absence is unsafe as proof of abandonment (a collapsed header could hide the quest). Require a matching
   removal event or an independent membership check; keep any item-loss warning the stock dialog shows.
4. The chain differs from its reference: `gen_data.py` uses the Alliance faction mask, not the player's race mask;
   `questdb.py` omits the completed-predecessor fallback. Use the faction mask; test any intentional fallback apart
   from mock parity.
5. Screenshot baseline: the mock opens only zones with non-sample quests and opens the drawer after 700 ms. Match the
   zone state, wait for fonts and the drawer animation, normalise browser zoom.

Decisions (all accepted; details in PLAN.md section 10, round 2):
1. Accepted with a redesign: no keyboard capture. Arrows are override bindings only over the list and out of combat;
   a `SecureHandlerStateTemplate` owner's `_onstate-combat` snippet clears them with `self:ClearBindings()` in the
   restricted environment, whatever the event order (ForeverFishing in this client: `Journal.lua` 34-51,
   `FishingControls.lua` 1019-1026). Keys suite runs both orders; in-game step Down, W, then combat.
2. Accepted: `/cql check <questID>` membership report in M1; row, counts and `OpenQuest` with the header collapsed
   in M2.
3. Accepted: removal only by QUEST_REMOVED for the ID or `IsOnQuest` false; Accept rechecks with `IsOnQuest`; the
   popup reads `GetAbandonQuestItems()` like the stock flow and shows the stock warning text.
4. Accepted: faction mask from `UnitFactionGroup` (77 / 178); no fallback in v1 (non-goal); parity suite as Alliance,
   separate Horde / unknown-faction test.
5. Accepted: "Comparison procedure" in 4.2 (explicit states after fonts and `transitionend`, zone state saved with
   the boxes, units from `.win`'s width; in game, static boxes plus first row and pitch, measured by window width).

Also changed by Claude: R14 (guard secret values before arithmetic), after seeing ForeverFishing use `issecretvalue`.

## Round 3 (9 Dec 2026, 11:37): Verdict: Go with changes
Review file: `.claude\codex-reviews\2026-12-09 113707 manual.md`.

Findings:
1. Opening our Abandon popup changes Blizzard's pending abandon target; with the stock confirmation open for A,
   opening and cancelling ours for B must leave the stock dialog acting on A. Simplest: one confirmation at a time.
2. The mock extractor can hang in M0: 92069 and 2741 have no chain, so `setDrawer(true)` leaves the drawer closed
   and no `transitionend` arrives. Wait for expected geometry with a timeout; open the abandon popup explicitly.
3. The screenshot can't validate overall scale: dividing by the window's own width passes a wrongly scaled window.
   Keep that for relative layout; check 836 x 558 independently from the effective UI scale and the original
   screenshot size.
4. The quest-detail cache needs invalidation: a read before reward data loads can cache an empty grid. Re-read when
   data arrives; clear on removal; test rewards appearing while the page stays open.

Decisions (all accepted; details in PLAN.md section 10, round 3):
1. Accepted: Abandon greyed while `StaticPopup_Visible` reports a stock abandon popup; ours closes if one appears;
   Blizzard's popups are only read.
2. Accepted: poll for expected open/closed drawer geometry and finished finite animations, 3 s limit, loud failure;
   popup opened, measured, cancelled.
3. Accepted: separate absolute-size check (effective scale, physical screen size, original screenshot file).
4. Accepted: cache only complete details; request and re-render on QUEST_DATA_LOAD_RESULT / GET_ITEM_INFO_RECEIVED /
   item load; drop on removal and turn-in, all on level-up; "details" suite.

Also changed by Claude (from Kerzo, which targets this client, read while round 3 ran; PLAN.md was left untouched
during the review): abandon off in combat; `AbandonQuest()` only when `C_QuestLog.GetAbandonQuest()` returns our
quest; item IDs from `C_QuestLog.GetAbandonQuestItems()` turned into names for `ABANDON_QUEST_CONFIRM_WITH_ITEMS`.

## Round 4 (9 Dec 2026, 11:41): Verdict: Go with changes
Review file: `.claude\codex-reviews\2026-12-09 114104 manual.md`.

Findings:
1. Abandon still had a race: the stock popup could open for A and our Accept be pressed before the 0.1 s check,
   re-staging B so the staged-ID check passes. Check both stock popups synchronously before every
   `SetAbandonQuest()`; test that ordering and assert A stays staged; keep Accept disabled until every item is named.
2. The closed drawer could cover the window: at L+1 it sat above the window's own rock background, so its art could
   show or its controls take clicks in gutters. Put the opaque face above the drawer; disable drawer-body input
   when closed; test the pane gutter and the exposed tab.
3. Simplify the absolute-size check: pixels per unit = physical height / `UIParent:GetHeight()`; compare against
   identifiable anchors; the bronze trim overhangs the rectangle by more than the tolerance.
4. Missing reward-data API: without `HaveQuestRewardData`, an early empty read passes vacuously. Keep it
   provisional and retry on data arrival; test a delayed reward and a genuinely rewardless quest.

Decisions (all accepted; details in PLAN.md section 10, round 4):
1. Accepted: synchronous test at the start of each staging handler (frame-scan fallback); Accept greyed until all
   items are named; abandon suite cases (a)-(d).
2. Accepted: opaque, mouse-enabled face with the window frame's own textures above the whole drawer subtree;
   `ApplyLevels` from L, re-run when L changes; closed drawer body hidden, tab only; drawer suite and in-game step.
3. Accepted: that formula; anchors at pane, button-row and close-button edges; screenshot taken without moving
   the window after `/cql check`.
4. Accepted: final only when data is known loaded (`HaveQuestRewardData`, else QUEST_DATA_LOAD_RESULT after our
   request, else 3 s); details suite with the API present and removed.

Also changed by Claude (not from the review): no selection changes in combat (Kerzo, written for this client,
never does it: `nucleo\configuracion.lua` 224, 282), so uncached text and rewards fill in after combat and Share is
greyed in combat; the overall-size factor c removed (1:1 is exactly 836 x 558 units); Spoken's method-call form
spelled out (CQT `Tracker\TrackerSpoken.lua` 68); the drawer's level range sized for its depth.

## Round 5, the last allowed (9 Dec 2026, 11:52): Verdict: Go with changes
Review file: `.claude\codex-reviews\2026-12-09 115249 manual.md`.

Findings:
1. The reward cache can still lock in an empty result: 3 s counted as proof of loading, so a reward arriving at
   4 s stays invisible. Keep unconfirmed empty reads provisional; retry on reopen or data arrival; test a failed
   load result and a reward after the timeout.
2. The abandon warning can go stale: Accept re-stages and checks the ID, but the items shown came from when the
   popup opened. Re-read after staging; if changed, refresh and require another Accept; test cancelling popup A,
   opening B, then A's pending item-name callback.
3. The chain rule differs from the generator on branches: the generator marks the first `future` row as next,
   which can precede current when two quests share a step (`gen_data.py` 82). Follow it; add a same-step fixture.
4. The global-name check promises more than it proves: CQT's checker treats locals as declared throughout a file.
   Use a scope-aware check or narrow the claim.
Codex also noted: this is round five, and the hand-over requires Claude to stop and ask the user before building.

Decisions (all accepted; details in PLAN.md section 10, round 5):
1. Accepted: no timeout and no failed load confirms; unconfirmed reads stay provisional, re-read on page reopen and
   data events (never from rebuilds); details suite adds failed-load and late-reward cases.
2. Accepted: Accept re-reads items after staging and abandons only if unchanged, else refreshes and needs another
   Accept; per-opening token on item callbacks; abandon suite cases (e) and (f).
3. Accepted: next = first future row in row order, as the generator; same-step branch fixture.
4. Accepted: scope-aware check from compiled bytecode (GETGLOBAL/SETGLOBAL), itself tested on a stray global that
   shares a local's name.

Outcome: five rounds, every verdict "Go with changes", none "Go". All findings are applied to PLAN.md. Per the
rules nothing is built; the user is asked how to proceed.
