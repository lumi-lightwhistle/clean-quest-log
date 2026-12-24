# In-game probes, the scenes and the pixel check

The `/run` probes that measure the window in game, the fixed list of scenes to photograph, and the pixel check
(`tools/shotdiff.py`) that compares two sets of those pictures. The game is always open: never start it. Grants, in this
order: "World of Warcraft", "wow.exe", "File Explorer" (`docs/agents/workflow.md`). This machine's paths and screen:
`CLAUDE.local.md`.

## The probes
One line each, typed into chat as written. `tests/test_golden.lua` runs every line of this file that starts with
`/run`, in this order, on the stub: each must stay under 255 characters (WoW drops a longer line silently) and run
without error, so a renamed name fails offline first. Write no other line that starts with `/run`.

P1, the converter: an object's edges in screen pixels from the top-left, converted as `/cql check` converts the
window's; prints `name true|hidden left top right bottom`.
```
/run CQLR=function(n,o)local U,h=UIParent,select(2,GetPhysicalScreenSize())local s,l,b,w,t=o:GetEffectiveScale()*h/U:GetHeight()/U:GetEffectiveScale(),o:GetRect()print(n,o:IsVisible()or"hidden",(" %.1f"):rep(4):format(l*s,h-(b+t)*s,(l+w)*s,h-b*s))end
```
P2 measures the window, the chain pane, its steps' view and the XP bar's channel (P1 first):
```
/run local N=CleanQuestLog._internal local F=N.F CQLR("window",N.frame)CQLR("pane",F.drawer)CQLR("steps",F.drawerArea)CQLR("xp",F.xpf.channel)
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
P10 takes the shot. The game does so only on a key press or a click, never from a timer.
```
/run Screenshot()
```

## The scenes
Set on 24 Dec 2026 for the rework: the log in every state worth comparing. Type them in order, from a fresh `/reload`.

| Region | Scenes |
|---|---|
| closed | S1 list, S2 list end, S3 search, S4 search none, S5 ready, S10 area quest, S11 item rewards, S13 edit mode, S14 list hidden |
| open | S6 page, S8 step |
| rewards | S7 chain rewards |
| long | S9 long chain |
| popup | S12 abandon popup |
| settings | S15 general, S16 theme, S17 quest names, S19 background, S20 zone headings, S21 sizes, S22 quest page |
| steps | S18 chain steps, S23 quest chain |
| low | S24 map |

```
/run local N=CleanQuestLog._internal N.SwapBack()N.DropSearch()N.SelectQuest(5243)N.SetFilter("all")N.S.listPos=0 N.RenderList()
/run local N=CleanQuestLog._internal N.S.listPos=1e5 N.RenderList()
/run local N=CleanQuestLog._internal N.OpenSearch()N.F.search:SetText("the")N.F.search:ClearFocus()
/run CleanQuestLog._internal.F.search:SetText("zzz")
/run local N=CleanQuestLog._internal N.DropSearch()N.SetFilter("ready")
/run local N=CleanQuestLog._internal N.SetFilter("all")N.PickQuest(5246,true)
/run CleanQuestLog._internal.SetChainView("rewards")
/run local N=CleanQuestLog._internal N.SetChainView("steps")N.PickStep(2)
/run CleanQuestLog._internal.PickQuest(84151,true)
/run CleanQuestLog._internal.PickQuest(93422,true)
/run CleanQuestLog._internal.PickQuest(5243,true)
/run local N=CleanQuestLog._internal N.Abandon.Open(N.S.sel)
/run local N=CleanQuestLog._internal N.Abandon.Close()N.SwapBack()N.ToggleEdit()
/run local N=CleanQuestLog._internal N.ToggleEdit()N.SetListHidden(true)
/run local N=CleanQuestLog._internal N.SetListHidden(false)N.OpenOptions("General")
/run CleanQuestLog._internal.OpenOptions("Theme",1)
/run CleanQuestLog._internal.OpenOptions("Theme",2,"normal")
/run CleanQuestLog._internal.OpenOptions("Theme",3)
/run CleanQuestLog._internal.OpenOptions("Quest list",1)
/run CleanQuestLog._internal.OpenOptions("Quest list",2)
/run CleanQuestLog._internal.OpenOptions("Quest list",3)
/run CleanQuestLog._internal.OpenOptions("Quest page")
/run CleanQuestLog._internal.OpenOptions("Quest chain")
/run CleanQuestLog._internal.OpenOptions("Map")
```
Then this line leaves Settings, and P11 prints the newest error kept (any area; `/cql check` lists them): nil.
```
/run local N=CleanQuestLog._internal N.ToggleOptions()N.SwapBack()
/run print(CleanQuestLog._internal.lastError)
```
The quests are the user's of 24 Dec: 5246 has a chain, 84151 one of 29 steps, 93422 an area and no chain, 5243 items to
choose from. When one has left the log, put another of its kind in this list.

## The pixel check
1. P3: note the quest and `want`. The old build first, before anything is copied: `/reload`, L, P8, the cursor off the
   window. Each scene: its line, 4 s, P10. Quicker: `..\CQL-rework-pictures\pass.py` (outside git: the pictures show the
   character and the chat) does a pass in two minutes, a button taking each shot and setting the next, and names them.
2. The copy, the `/reload` (or restart), then the same again. Both sets in one sitting: the character's place, log and
   level show. The approved look, to compare by eye: `2026-12-24-e270e62\` in that folder.
3. Each scene: `python tools/shotdiff.py diff REGION BEFORE AFTER` says "within the noise floor" (`pass.py compare` does
   all 24). Look at the map by eye: it differs after every login (Questie shuffles its dots' colours; the darker pieces
   EllesmereUI lays over unexplored land and the game's own overlap in any order), so the regions leave it out.
4. Put back P3's quest (`CleanQuestLog._internal.SelectQuest(id,true)`) and pane wish (P4 or P5), P9; `/cql check` ends
   "check: all pass"; the smoke pass (`docs/testing.md`, "In game"). Combat stays on the user's list.

**The regions** hold where the window stood on 24 Dec. Moved or resized: P1, P2, and P1's `CQLR` on
`WorldMapFrame.ScrollContainer`, the map. `top`, `left`, `side` and `foot` are what lies above, left of, right of and
under the map in the window, `pane` the chain panel as high as it is in that scene, `panel` a low Settings page's box.
Give each region its lines (`shotdiff.py rects REGION "top true ..." ...`), then take two sets of the old build and run
`noise REGION A B --save` for each region with one of its scenes.

**shotdiff** (`python tools/shotdiff.py -h`): regions, rects, floors and thresholds live in `tools/shotdiff.json`. A
region is the union of its rects, compared whole: changed pixels (a channel off by more than `threshold`) are counted
inside and in the outer `ring` px band apart, with the largest changed boxes in screen pixels. "Within the noise
floor": inside changes at most `factor` times the pair's, plus `slack`. A shot that isn't the full screen is a crop:
give `--at X,Y` (its top-left). `--self-test` checks all of it on synthetic images (prereview runs it).
