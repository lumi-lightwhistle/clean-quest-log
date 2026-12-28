-- Clean Quest Log: another step of the quest chain on the page (round 44 part 2, the user's pick "On the page", 22 Dec
-- 2026, docs/decisions/chain-panel.md): the step picked in the chain's panel stands in the quest's place while the chain
-- shows. Only what the add-on knows of a quest you don't have: its title, level, kind and place, whether it is done, what
-- to do and who takes it, who gives it, what it gives (no story text). The paper is a little paler and the buttons give
-- way to one, "Back to your step" (UI/Footer/Buttons.lua). Your own step, or the same step again, lets it go.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local K = ns.PageKit

local BM = L.block -- each block's CSS margins (mt, mb)

----------------------------------------
-- What it reads: a quest and its details in the shape the page's blocks read (PageRender.lua's ctx.q, ctx.e)
----------------------------------------
-- The step's items as the rewards block takes them: the choices, the rest. The game's tooltip index is your own quest's:
-- left out (the item's own tooltip shows). When the database can't tell a choice from a reward all stand as the choices,
-- under "One or more of 3" in "Choose one"'s place.
local function gives(id)
	local it = ns.Questie.PanelItems(id)
	local choose, fixed = ns.Logic.GiveSplit(it)
	local function plain(list)
		local out = {}
		for i, x in ipairs(list) do
			out[i] = { itemID = x.itemID, name = x.name, texture = x.texture, quality = x.quality, count = x.count }
		end
		return out
	end
	if it and it.guess and #it.items > 1 then
		return plain(fixed), {}, ns.Logic.ChoiceWords({ items = it.items, kind = "some" })
	end
	return plain(choose), plain(fixed)
end

-- Fills the render's ctx for chain row r.
function K.StepCtx(ctx, r)
	local choices, rewards, some = gives(r.id)
	ctx.step = r
	ctx.q = { id = r.id, title = r.title, level = r.level, xp = r.xp }
	ctx.e = { obj = r.obj, choices = choices, rewards = rewards, some = some, money = ns.GoldOf(r.id) }
	ctx.turnin = r["end"] or nil
end

-- Whether the step on the page shows one of these items (ids: { [id] = true }) without its name.
function ns.StepWants(ids)
	local e = F.pageStep and F.page:IsVisible() and F.pageEntry
	for _, list in ipairs(e and { e.choices, e.rewards } or {}) do
		for _, it in ipairs(list) do
			if ids[it.itemID] and not it.name then
				return true
			end
		end
	end
	return false
end

----------------------------------------
-- Its own blocks
----------------------------------------
-- The line under its title, as your own quest's (PageBlocks.lua): the kind of place it takes you to, unless outdoors, then
-- "Done", what it needs of you (in green: you have it), "In your log" (a side quest), "Repeatable" (one you can take now), or "Not yet".
local KINDS = { "Dungeon", "Raid", "PvP" } -- a place's kind (Logic.PlaceKind)
function K.AddStepLevel(ctx)
	local r = ctx.step
	local at = (ns.Questie.StepPlaces(r) or {}).at
	local pic = at and L.headPlace.at[at.z]
	local kind = at and KINDS[pic and pic.k or at.k]
	local done = r.state == "done"
	local need = not done and ns.Logic.NeedText(r, "|cff" .. K.Hex(C.stepDone)) or nil
	local again = not done and ns.Logic.AgainNow(r) and not r.during
	K.AddLevelLine(ctx, { icon = K.KIND_ICON[kind or ""], level = r.level, kind = kind, whole = need ~= nil,
		state = done and "Done" or need or r.during and ns.DURING or r.state == "log" and "In your log" or again and "Repeatable" or "Not yet",
		color = done and C.stepDone or again and C.turnin or C.stepNotYet })
end

-- "Given by", and who, a link to them on the map; an item's or an unknown start has no one to name.
function K.AddGiver(ctx)
	local s = ctx.step.start
	if s and s.name then
		K.AddHeading(ctx, "Given by")
		K.Add(ctx, BM.para.mt, BM.para.mb, K.PlaceGiver, "giver", s)
	end
end

----------------------------------------
-- The paper
----------------------------------------
-- A little paler while the page is another step's: the pane's art and the text fade's copy of it.
function K.PaperFor(step)
	local D = L.chainStep
	local grey, bright = step and D.pale or 0, step and D.bright or 1
	K.TonePaper(F.pagePaper, grey, bright)
	K.TonePaper(F.pageFadeFrame.paper, grey, bright)
end
