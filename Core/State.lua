-- Clean Quest Log: the shared view state ns.S and the frame registry ns.F, created here before any file captures
-- them (RESTRUCTURE-PLAN.md section 3, "One owner per shared field"). Each field has one owner, an area folder; the
-- other files only read it, or ask the owner through ns.
local _, ns = ...

------------------------------------------------------------------------------------------------------------------------
-- View state (ns.S). Owners:
--   sel                       UI/List (the selected quest; Core/Input's restore at login moves there in R4)
--   q, qRaw, qShut, offset    UI/List (the search, the zones shut for it, the list's first row)
--   step, want, drawerOff     UI/Drawer (the open chain step, the drawer wish, the drawer's scroll)
--   pageOff                   UI/Page (the page's scroll)
-- Saved variables (ns.db, ns.cdb) are Settings/'s; the model ns.M is Data/Snapshot's.
------------------------------------------------------------------------------------------------------------------------
ns.S = ns.S or { sel = nil, step = nil, want = false, q = "", qRaw = "", qShut = {}, offset = 0 }

------------------------------------------------------------------------------------------------------------------------
-- Frame registry (ns.F). Each key is owned by the file that builds it (docs/REPOMAP.md lists them by file).
------------------------------------------------------------------------------------------------------------------------
ns.F = {}
