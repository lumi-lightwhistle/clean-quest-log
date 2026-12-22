-- Clean Quest Log: another step of the quest chain on the page (round 44 part 2, the user's pick "On the page", 22 Dec
-- 2026, docs/decisions/chain-panel.md): the step picked in the chain's panel stands in the quest's place while the chain
-- shows. Only what the add-on knows of a quest you don't have: its title, level, kind and place, whether it is done, what
-- to do and who takes it, who gives it, what it gives (no story text). The paper is a little paler and the buttons give
-- way to one, "Back to your step" (UI/Footer/Buttons.lua). Your own step, or the same step again, lets it go.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local P = ns.PageText
local K = ns.PageKit

local U = ns.U
local BM = L.block -- each block's CSS margins (mt, mb)
local DOT = " \194\183 "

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
	ctx.e = { obj = r.obj, choices = choices, rewards = rewards, some = some }
	ctx.turnin = r["end"] or nil
end

-- An item of the step on the page has its name now (the client's cache answers late): the page again.
ns.On("GET_ITEM_INFO_RECEIVED", function(_, id)
	local e = F.pageStep and F.page:IsVisible() and F.pageEntry
	for _, list in ipairs(e and { e.choices, e.rewards } or {}) do
		for _, it in ipairs(list) do
			if it.itemID == id and not it.name then
				ns.RenderPage()
				return
			end
		end
	end
end)

----------------------------------------
-- Its own blocks
----------------------------------------
-- "Level 60 · Dungeon · Blackrock Spire" and, at the right, "Done" or "Not yet".
local function stateLine(ctx, top, r)
	local B, x0, W = ctx.B, ctx.x0, ctx.W
	local at = (ns.Questie.StepPlaces(r) or {}).at
	local parts = {}
	if r.level then
		parts[#parts + 1] = "Level " .. r.level
	end
	if at and at.k > 0 then
		parts[#parts + 1] = at.k == 2 and "Raid" or "Dungeon"
	end
	parts[#parts + 1] = at and at.name or r.zone
	local done = r.state == "done"
	local c = done and C.stepDone or C.stepNotYet
	B.stepState:SetText(done and "Done" or "Not yet")
	B.stepState:SetTextColor(c[1], c[2], c[3])
	local w = B.stepState:GetStringWidth() / L.k
	local mid = -U(top + P.chip.lh / 2)
	B.stepState:SetPoint("LEFT", ctx.content, "TOPLEFT", U(x0 + W - w), mid)
	B.stepLine:SetWidth(U(W - w - P.chipGap.x))
	B.stepLine:SetText(table.concat(parts, DOT))
	B.stepLine:SetPoint("LEFT", ctx.content, "TOPLEFT", U(x0), mid)
	B.stepLine:Show()
	B.stepState:Show()
	return P.chip.lh
end

function K.AddStepLine(ctx)
	K.Add(ctx, BM.chips.mt, BM.chips.mb, stateLine, "stepline", ctx.step)
end

-- "Given by", and who, a link to them on the map; an item's or an unknown start has no one to name.
function K.AddGiver(ctx)
	local s = ctx.step.start
	if s and s.name then
		K.AddHeading(ctx, "Given by")
		K.Add(ctx, BM.para.mt, BM.para.mb, K.PlaceGiver, "giver", s)
	end
end

function K.BuildStep(B, content)
	B.stepLine = ns.Text(content, P.chip.size, C.chip, nil, "OVERLAY", false)
	B.stepState = ns.Text(content, P.chip.size, C.stepNotYet, nil, "OVERLAY", false)
end

----------------------------------------
-- The paper
----------------------------------------
-- A little paler while the page is another step's: the pane's art and the text fade's copy of it.
function K.PaperFor(step)
	local D = L.chainStep
	local v = step and D.bright or 1
	for _, t in ipairs({ F.pageArt, F.pageFadeFrame and F.pageFadeFrame.parch }) do
		t:SetDesaturation(step and D.pale or 0)
		if t == F.pageArt then
			t:SetVertexColor(v, v, v)
		else -- the fade keeps its own clear top
			ns.Gradient(t, "VERTICAL", v, v, v, 1, v, v, v, 0)
		end
	end
end
