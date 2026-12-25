-- Clean Quest Log: the log lent to the settings window or Edit mode (docs/decisions/settings.md): they show in it what their settings change.
-- The player's own view is put by meanwhile, whole and here alone, and comes back as it was; unless the player goes on from what is lent
-- (a quest picked, Back): then that is theirs. Nothing lent is saved. What each page shows: UI/Options/OptionsShow.lua.
local _, ns = ...

----------------------------------------
-- What is lent, and what is the player's own
----------------------------------------
-- { sel, page, want (its quest, whether its page shows, whether its chain is to), view (its name), example ("quest" or "chain", made up
-- (UI/Page/PageExample.lua): the quest selected stays the player's), sample (a made-up list, UI/List/ListSample.lua), out (the quest list
-- is out, however the player left it) }
local lent
-- The player's, while one is lent: { sel, page, want, map (the one docked), panel (their chain's, while the example chain has one), left
-- (their page as it stood, while an example is on it) }
local own

-- What the view lent has as `what`; nil: none is lent, or it has none.
function ns.Lent(what)
	return lent and lent[what] or nil
end

-- The player's own view. Their quest gone from the log meanwhile, it is on the one selected since (ns.EnsureSelection).
function ns.OwnView()
	local S = ns.S
	if not own then
		return { sel = S.sel, page = ns.SwapOpen(), want = S.want, map = ns.MapDock.Showing() }
	elseif not (own.sel and ns.M and ns.M.byId[own.sel]) then
		own.sel = S.sel
	end
	return own
end

-- What an example has of its own in place of the player's: a list's place, a chain's panel, a page's scroll. From what `was` lent to what is.
local function change(was, to, mine)
	if (was.sample ~= nil) ~= (to.sample ~= nil) then
		ns.PutListBy("sample", to.sample ~= nil, 0)
	end
	if to.example == "chain" and was.example ~= "chain" then
		mine.panel = ns.TurnPanel()
	elseif was.example == "chain" and to.example ~= "chain" then
		ns.TurnPanel(mine.panel)
		mine.panel = nil
	end
	if to.example and not was.example then
		mine.left = mine.page and ns.PageAsLeft() or nil
	elseif was.example and not to.example then
		ns.PageBack(to.page and mine.left or nil)
		mine.left = nil
	end
end

----------------------------------------
-- Lending it, and having it back
----------------------------------------
-- View v from now on, nil: the player's own again. At once, with no motion, drawn only where it differs from what is there. The map comes
-- back with the player's own from the example chain, which had turned it.
function ns.Lend(v)
	if not (v or lent) then
		return
	end
	local S, was, mine = ns.S, lent or {}, ns.OwnView()
	local to = v or mine
	local sel, page, want, hidden = S.sel, ns.SwapOpen(), S.want, ns.ListHidden()
	if v then
		v.out = true
	end
	lent, own = v, v and mine
	ns.ShowSelected(to.sel)
	change(was, to, mine)
	ns.WantChain(to.want, true)
	if was.example == "chain" and not to.example and to.page == mine.page then
		ns.MapDock.Next(mine.map)
	end
	local other = sel ~= to.sel or was.example ~= to.example -- another quest, in the list and on the page
	local same = not other and page == to.page and hidden == ns.ListHidden() and (not to.page or want == to.want)
	ns.ShowView(to.page, same, other or was.sample ~= to.sample or nil)
	if same and was.sample ~= to.sample then -- (else drawn with the view)
		ns.DrawSample()
	end
end

-- The player goes on from what is lent: it is their view now, the list out as it shows; an example quest or chain goes, and the wish for its
-- chain, which was not theirs. An example list stays in the list for as long as the settings are on it. Not drawn.
function ns.TakeView()
	if not own then
		return
	end
	local was, mine = lent, own
	ns.SaveListHidden(ns.ListHidden())
	lent, own = was.sample and { sample = was.sample } or nil, nil
	change(was, lent or {}, mine)
	if was.example then
		ns.WantChain(false, true)
	end
end

-- The player hides or shows the quest list while a view is lent: as they left it, in that one too.
function ns.LeaveList()
	if lent then
		lent.out = nil
	end
end
