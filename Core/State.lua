-- Clean Quest Log: the shared view state ns.S and the frame registry ns.F, created here before any file captures
-- them. Each field has one owner, an area folder; the other files only read it, or ask the owner through ns.
local _, ns = ...

----------------------------------------
-- View state (ns.S). Owners:
--   sel                       UI/List (the selected quest)
--   q, qRaw, qShut, listPos   UI/List (the search, the zones shut for it, how far the list is scrolled, in units)
--   flt                       UI/List (the list header's tab: "all" or "ready", quests ready to turn in)
--   peek                      UI/List (what the list shows for a setting pointed at: ListPeek.lua)
--   want                      UI/Drawer (the pane wish)
--   chainView                 UI/Drawer (the chain panel's view: "steps", nil too, or "rewards"; not saved)
--   drawerOff, tabOff         UI/Drawer (the scroll of its steps, and of its rewards)
--   pick, obj, mapZ, home     ns.SetPick only (UI/Drawer/Pane/DrawerSlide.lua): the picked chain step, on the page; "end"
--                             once your turn-in was clicked (its mark stays on the map); the zone the map was turned to;
--                             the map (its ID) a click on the page turned it from
--   pageOff, goalsOpen        UI/Page (the page's scroll; the finished goals unfolded, PageGoals.lua)
--   mmTab                     UI/Frame/MapChain.lua (Map mode's page tab: "quest" or "chain")
--   swapOpen                  UI/Frame/Swap.lua (Swap: true while the picked quest's page stands in the list's place)
-- Saved variables (ns.db, ns.cdb) are Settings/'s; the model ns.M is Data/Snapshot's.
----------------------------------------
ns.S = ns.S or { sel = nil, pick = nil, want = false, q = "", qRaw = "", qShut = {}, listPos = 0, flt = "all" }

----------------------------------------
-- Frame registry (ns.F). Each key is owned by the file that builds it (docs/REPOMAP.md lists them by file).
----------------------------------------
ns.F = {}
