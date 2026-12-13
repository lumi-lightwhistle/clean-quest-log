-- Clean Quest Log: the shared view state ns.S and the frame registry ns.F, created here before any file captures
-- them (docs/history/RESTRUCTURE-PLAN.md section 3, "One owner per shared field"). Each field has one owner, an area folder; the
-- other files only read it, or ask the owner through ns.
local _, ns = ...

------------------------------------------------------------------------------------------------------------------------
-- View state (ns.S). Owners:
--   sel                       UI/List (the selected quest; Core/Input's restore at login moves there in R4)
--   q, qRaw, qShut, offset    UI/List (the search, the zones shut for it, the list's first row; frac, the part of a
--                             row the wheel's glide is through)
--   flt                       UI/List (the list header's tab: "all" or "ready", quests ready to turn in)
--   pick, want, drawerOff     UI/Drawer (the picked chain step, the pane wish, the chain's scroll; build 2)
--   obj, mapZ, mapShut        UI/Drawer (the map's picked place, "end" or an objective's index; the zone chosen; the
--                             map folded to its strip; build 3)
--   tabOff                    UI/Drawer (the chain panel's Route / Rewards / XP & rep scroll; 13 Dec 2026)
--   pageOff                   UI/Page (the page's scroll)
-- Saved variables (ns.db, ns.cdb) are Settings/'s; the model ns.M is Data/Snapshot's.
------------------------------------------------------------------------------------------------------------------------
ns.S = ns.S or { sel = nil, pick = nil, want = false, q = "", qRaw = "", qShut = {}, offset = 0, flt = "all" }

------------------------------------------------------------------------------------------------------------------------
-- Frame registry (ns.F). Each key is owned by the file that builds it (docs/REPOMAP.md lists them by file).
------------------------------------------------------------------------------------------------------------------------
ns.F = {}
