-- Clean Quest Log: the shared view state ns.S and the frame registry ns.F, created here before any file captures
-- them. Each field has one owner, an area folder; the other files only read it, or ask the owner through ns.
local _, ns = ...

----------------------------------------
-- View state (ns.S). Owners:
--   sel                       UI/List (the selected quest)
--   q, qRaw, qShut, offset    UI/List (the search, the zones shut for it, the list's first row; frac, the part of a
--                             row the wheel's glide is through)
--   flt                       UI/List (the list header's tab: "all" or "ready", quests ready to turn in)
--   want, drawerOff           UI/Drawer (the pane wish, the chain's scroll)
--   pick, obj, mapZ           ns.SetPick only (UI/Drawer/Pane/DrawerSlide.lua): the picked chain step; the picked
--                             place, "end" or an objective's index; its zone, the map's
--   tabOff                    UI/Drawer (the chain panel's Route / Rewards / XP & rep scroll)
--   pageOff                   UI/Page (the page's scroll)
--   mmTab                     UI/Frame/MapChain.lua (Map mode's page tab: "quest" or "chain")
--   swapOpen                  UI/Frame/Swap.lua (Swap: true while the picked quest's page stands in the list's place)
-- Saved variables (ns.db, ns.cdb) are Settings/'s; the model ns.M is Data/Snapshot's.
----------------------------------------
ns.S = ns.S or { sel = nil, pick = nil, want = false, q = "", qRaw = "", qShut = {}, offset = 0, flt = "all" }

----------------------------------------
-- Frame registry (ns.F). Each key is owned by the file that builds it (docs/REPOMAP.md lists them by file).
----------------------------------------
ns.F = {}
