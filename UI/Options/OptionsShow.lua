-- Clean Quest Log: what the log shows beside each page of the settings (round 82, 25 Dec 2026, docs/decisions/settings.md): example quests
-- that have everything the settings change (UI/List/ListSample.lua, Data/ExampleChain.lua), or the player's own; and the bar over the foot
-- of the chain's column that says which. How it is lent, and the player's own comes back after: UI/Frame/Lend.lua.
local _, ns = ...
local L, C = ns.Layout, ns.C
local O, OC, A = L.opt, C.opt, C.optA
local px = ns.Px
local K = ns.Opt

----------------------------------------
-- The views, by the name a page (`shows`) or a setting on it (r.view) asks for
----------------------------------------
-- page: a quest's page in the list's place; want: its chain; sample: the example list.
local VIEWS = {
	chain = { page = true, want = true },
	page = { page = true },
	quests = { want = true, sample = "kinds" },
	zones = { want = true, sample = "heads" },
	list = { sample = "kinds" },
	long = { sample = "long" },
	grounds = { sample = "grounds" },
}
local mine = false -- the player's own quests

-- The first of the player's quests with a chain, the selected one before any.
local function chained(own)
	local M, has = ns.M, ns.Questie.HasChain
	if not (M and ns.Questie.Ready()) or own.sel and M.byId[own.sel] and has(own.sel) then
		return own.sel
	end
	for _, q in ipairs(M.quests) do
		if has(q.id) then
			return q.id
		end
	end
	return own.sel
end

-- The log as what is on show needs it; shut: the player's own again.
function K.ShowLog(shut)
	local v = not shut and VIEWS[K.ViewAsked() or ns.OPTION_PAGES[K.Win.current].shows]
	if not v then
		ns.Lend(nil)
		return
	end
	local own = ns.OwnView()
	local to = { sel = own.sel, page = v.page or false, want = v.want or false }
	if mine then
		to.sel = v.want and chained(own) or own.sel
		to.page = to.page and to.sel ~= nil
	else
		to.example, to.sample = true, v.sample
	end
	ns.Lend(to)
end

-- The settings open again: the examples first.
function K.ShowExamples()
	mine = false
end

----------------------------------------
-- The bar
----------------------------------------
-- On `parent`, which lies over the log; f.Place(): where the chain's column is now.
function K.ShowBar(parent)
	local S = O.show
	local f = CreateFrame("Frame", nil, parent)
	f:EnableMouse(true)
	local box = K.Box(f, S.r)
	local label = K.Text(f, O.font.more, "Show", S.x, S.h / 2, OC.page)
	local x = S.x + math.ceil(K.WordsW(label)) + S.gap
	f.pick = K.Choice(f, { label = "Show", moves = true, o = { { "examples", "Example quests" }, { "mine", "My quests" } }, get = function()
		return mine and "mine" or "examples"
	end, set = function(v)
		mine = v == "mine"
		K.ShowLog()
	end }, x, (S.h - S.seg) / 2, nil, S.seg, true, O.font.more, S.pad)
	local w = x + f.pick.w + S.end_
	box.At(0, 0, w, S.h)
	box.Paint(OC.show.ground, OC.show.edge, A.show)
	function f.Place()
		local W = L.wing
		ns.Place(f, parent, W.x + W.w / 2 - px(w) / 2, L.mmBox.map.y + px(S.y), px(w), px(S.h))
	end
	return f
end
