-- Clean Quest Log: the shared view state ns.S and the frame registry ns.F, created here before any file captures
-- them. Each field has one owner, an area folder; the other files only read it, or ask the owner through ns.
local _, ns = ...

----------------------------------------
-- View state (ns.S). Owners:
--   sel                       UI/List (the selected quest)
--   q, qRaw, qShut, listPos   UI/List (the search, the zones shut for it, how far the list is scrolled, in units)
--   flt                       UI/List (the list header's tab: "all" or "ready", quests ready to turn in)
--   peek                      UI/List (what the list shows for a setting pointed at: ListPeek.lua)
--   want                      ns.WantChain only (UI/Drawer/Pane/ChainState.lua: whether the quest chain is to show)
--   panel                     UI/Drawer (where the chain's panel stands: a table of its own for each quest, ChainState.lua says what
--                             is in it; the picked step and place in it by ns.SetPick only)
--   pageOff, goalsOpen        UI/Page (the page's scroll; the finished goals unfolded, PageGoals.lua)
--   swapOpen                  UI/Frame/Swap.lua (Swap: true while the picked quest's page stands in the list's place)
-- Saved variables (ns.db, ns.cdb) are Settings/'s; the model ns.M is Data/Snapshot's.
----------------------------------------
ns.S = ns.S or { sel = nil, want = false, q = "", qRaw = "", qShut = {}, listPos = 0, flt = "all" }

----------------------------------------
-- Frame registry (ns.F). Each key is owned by the file that builds it (`python tools/where.py F.key` finds it).
----------------------------------------
ns.F = {}
