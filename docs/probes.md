# In-game probes and the pixel check

The `/run` probes that measure the window in game, and the pixel check (`tools/shotdiff.py`) that compares the
window's pixels before and after a change. The game is always open: never start it. Grants, in this order: "World of
Warcraft", "wow.exe", "File Explorer" (`docs/agents/workflow.md`). This machine's paths and screen: `CLAUDE.local.md`.

## The probes
One line each, typed into chat as written. `tests/test_golden.lua` runs every line of this file that starts with
`/run`, in this order, on the stub: each must stay under 255 characters (WoW drops a longer line silently) and run
without error, so a renamed name fails offline first. Write no other line that starts with `/run`.

P1, the converter: an object's edges in screen pixels from the top-left, converted as `/cql check` converts the
window's; prints `name true|hidden left top right bottom`.
```
/run CQLR=function(n,o)local U,h=UIParent,select(2,GetPhysicalScreenSize())local s,l,b,w,t=o:GetEffectiveScale()*h/U:GetHeight()/U:GetEffectiveScale(),o:GetRect()print(n,o:IsVisible()or"hidden",(" %.1f"):rep(4):format(l*s,h-(b+t)*s,(l+w)*s,h-b*s))end
```
P2 measures the window, the chain pane, its selection panel and the XP bar's channel (P1 first):
```
/run local N=CleanQuestLog._internal local F=N.F CQLR("window",N.frame)CQLR("pane",F.drawer)CQLR("tray",F.tray)CQLR("xp",F.xpf.channel)
```
P3, the state: the pane open, the saved pane wish, the selected quest.
```
/run local N=CleanQuestLog._internal print("drawer open:",N.DrawerIsOpen(),"want:",N.cdb.drawerWant,"quest:",N.S.sel)
```
P4 and P5 shut and open the chain pane. They write the saved pane wish: at the end, put back what P3 printed.
```
/run CleanQuestLog._internal.SetDrawer(false)
/run CleanQuestLog._internal.SetDrawer(true)
```
P6 opens our abandon popup for the selected quest and measures it (never press Accept); P7 closes it, as Cancel does.
```
/run local N=CleanQuestLog._internal N.Abandon.Open(N.S.sel)CQLR("popup",N.F.popup)
/run CleanQuestLog._internal.Abandon.Close()
```
P8 puts a still grey screen behind all UI (BACKGROUND strata, mid grey), so the world can't move behind the window's
edges and the popup; P9 hides it (so does `/reload`). Take every shot of a pass the same way (all with it), since
shots with and without it don't compare.
```
/run CQLB=CQLB or CreateFrame("Frame",nil,UIParent)CQLB:SetAllPoints()CQLB:SetFrameStrata("BACKGROUND")local t=CQLB.t or CQLB:CreateTexture()CQLB.t=t t:SetAllPoints()t:SetColorTexture(.5,.5,.5)CQLB:Show()
/run CQLB:Hide()
```
P10 stops the XP bar's motion and takes the shot in the same frame (no saved variable changes; any XP render restarts
the motion, so stop it in the same line as the shot); P11 restarts it.
```
/run CleanQuestLog._internal.F.xpf.fx:SetScript("OnUpdate",nil)Screenshot()
/run CleanQuestLog._internal.RenderXP()
```
P12 prints the last error caught by `WithSelected`: nil.
```
/run print(CleanQuestLog._internal.lastError)
```

## The pixel check
The probes, the noise floor and the "before" shots run on the installed (old) build; then the copy, the restart (or
`/reload`, as `AGENTS.md` step 4 says), the "after" shots and the rest of the pass. Shots are the game's own (the
`Screenshot()` in P10), read from the game's Screenshots folder (read only; the path is in `CLAUDE.local.md`); note
each new file's name as it lands. Don't move the window or change the UI scale during a pass: the rects are measured
once per pass.

**Steps.** Old build first, before anything is copied.
1. The same starting state on both builds: select a quest with a chain, clear any search, then `/reload` (it clears
   the search, the list's scroll and the chain's expanded step, as the restart in step 4 will; the selection and the
   pane wish are saved). Then the log open (L; the pane shows), the cursor off the window. P3: note the quest and
   `want`.
2. Measure. P1, then P2 with the pane open; zoom the chat and record the lines:
   `python tools/shotdiff.py rects open "window true 120.2 55.6 ..." "pane true ..." ...` (every printed line, as
   printed, except an edge off the screen, clipped to it, or shotdiff refuses the shots; hidden objects are kept
   apart and left out of the region). P4, wait 2 s, P2, `rects closed ...`. P6, `rects popup "popup true ..."`, P7.
   `python tools/shotdiff.py show` prints what is on file.
3. Noise floor and "before" shots. P8. For each region (open: P5; closed: P4; popup: P6), wait 2 s, P10: shot A.
   Close and reopen the log (L, L; P4 or P6 again for those states), wait 2 s, P10: shot B.
   `python tools/shotdiff.py noise <region> A B --save` records that region's floor. A is its "before" shot. Then P7,
   the pane wish back (P4 or P5), P9. Still on the old build: `/cql check`'s last line, noted.
4. The copy (`docs/agents/workflow.md`: `cmp`, new and changed files, the list of old files the new `.toc` no longer
   names). The user restarts the game, or `/reload` when that is enough.
5. After: the same quest (it is saved), no search, L, the cursor off the window; P1 again (the restart cleared
   `CQLR`), P8; for each region as in 3, wait 2 s, P10: shot C; `python tools/shotdiff.py diff <region> A C` must say
   "within the noise floor". P7, the pane wish back, P9.
6. The XP bar moves again (P11): two zooms of the bar a second apart show it in different states.
7. P12 prints nil; `/cql check` ends "check: all pass" (compare with the old build's line from step 3); one look at a
   zoom of the window (scale 0.5), and another wherever shotdiff reports a change; the smoke pass (`docs/testing.md`,
   "In game"). Combat stays on the user's list.

**shotdiff** (`python tools/shotdiff.py -h`): regions, rects, floors and thresholds live in `tools/shotdiff.json`. A
region is the union of its rects, compared whole: changed pixels (a channel off by more than `threshold`) are counted
inside and in the outer `ring` px band apart (where JPEG blocks mix in the world behind), with the largest changed
boxes in screen pixels. "Within the noise floor": inside changes at most `factor` times the pair's, plus `slack`. A
shot that isn't the full screen in `screen` is a crop: give `--at X,Y` (its top-left); shotdiff refuses a crop that
doesn't contain the region's rects, and two shots of different sizes. `burst` takes the median of a burst of frames
and finds a moving streak in each (it moves when two frames show it at different places). `--self-test` checks all
of it on synthetic images (prereview runs it).
