-- Clean Quest Log: the quest chain's header at the top of the page (round 49, the user's picks "32" and "36", 23 Dec 2026,
-- docs/decisions/chain-panel.md): "Step 3 of 6" over the step's own map or painting, and at its right what comes next over one
-- groove holding every step, longer with the chain up to the most the name may take. The whole bar shows or hides the chain
-- over the map; open, it is one band with the panel's strip (UI/Frame/ChainBand.lua). It stands under the header's own foot
-- line, over the page's scroll area, which starts under it (F.pageBar). With a chain step on the page (UI/Page/PageStep.lua) it
-- says that step and what follows it, its piece of the bar brighter. Where the chain opens several quests at once it says how many,
-- and names them under the pointer (27 Dec 2026, docs/decisions/chain.md). A quest with no chain has none.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
local K = ns.PageKit

local U = ns.U
local B = L.chainBar
local BLACK = { 0, 0, 0 }

----------------------------------------
-- Building
----------------------------------------
local function tip(b)
	local lines = {}
	for i, r in ipairs(b.several and b.several.rows or {}) do
		lines[i] = { key = Logic.StepTitle(r), value = Logic.NeedText(r, "|cff" .. K.Hex(C.note.past)), bad = true }
	end
	lines[#lines + 1] = { key = (b.open and "Hide" or "Show") .. " the chain over the map", dim = true }
	ns.Tip(b, b.several and b.several.title or "Quest chain", lines)
end

-- The quest under the pointer: the one that comes next, on its name; else the one whose step the header says.
local function pointed(b)
	local after = b.nextId and (b.next:IsMouseOver() or b.name:IsMouseOver())
	return after and b.nextId or F.pageStep or b.sel
end

-- What it hangs on: beside the page, not on it, shown when the page is. The page's squeeze under a held right button
-- (UI/Frame/SwapPress.lua) opened hairline gaps between the map's pieces: dark stripes (the user, 23 Dec 2026).
local function holder(pane)
	local h = CreateFrame("Frame", nil, pane:GetParent())
	h:SetAllPoints(pane)
	local function follow()
		h:SetShown(pane:IsShown())
	end
	pane:HookScript("OnShow", follow)
	pane:HookScript("OnHide", follow)
	h:SetScript("OnShow", follow) -- the page hidden while the window was
	return h
end

function K.BuildBar(pane)
	local b = CreateFrame("Button", nil, holder(pane))
	F.chainBar = b
	b.raise = 6 -- over the page's text and its pinned rewards, under the press's wash (ns.SetTreeLevel)
	b:SetFrameLevel(pane:GetFrameLevel() + b.raise)
	b.band = ns.ChainBand(b, B.hot)
	b.cast = b:CreateTexture(nil, "BACKGROUND") -- its shade on the page under it
	b.cast:SetTexture("Interface\\Buttons\\WHITE8X8")
	b.cast:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, 0)
	b.cast:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", 0, 0)
	b.cast:SetHeight(U(B.cast.h))
	local s = C.rwPlateCast
	ns.Gradient(b.cast, "VERTICAL", s[1], s[2], s[3], 0, s[1], s[2], s[3], B.cast.a)
	b.word = ns.Text(b, B.word.font, C.chainInk)
	b.next = ns.Text(b, B.next.font, C.chainNext)
	b.name = ns.Text(b, B.next.font, C.chainName)
	b.bar = ns.Groove(b, "ARTWORK", 0)
	ns.Paint(function()
		b.key = nil -- another look: drawn again
	end)
	b:SetScript("OnClick", function(self)
		if ns.LinkClick(pointed(self), true) then
			return
		end
		if ns.MapChainOpen() then
			ns.HideChain()
		else
			ns.ShowChain()
		end
		if self.over then
			tip(self)
		end
	end)
	b:HookScript("OnEnter", tip)
	b:HookScript("OnLeave", GameTooltip_Hide)
	ns.ArmRightBack(b) -- a right-click goes Back, as anywhere on the page (UI/Frame/Swap.lua)
	b:Hide()
end

----------------------------------------
-- Drawing
----------------------------------------
-- What comes after step `at`: "Next" and its quest, cut to the room both have; "Opens 3 quests",
-- "Choose 1 of 2"; after the last, "The last step"; on one the last step opens, "After" and that step's quest, as on a side quest (side: its
-- row; under a choice whose every quest opens it, that step). Returns where the words start (units).
local function drawNext(b, chain, at, side)
	local N, right = B.next, L.page.w - B.r
	local y = -U(N.y + L.head.ink * N.font)
	local name, id, several = Logic.StepAfter(chain, at)
	local word = "Next"
	if side then
		local by = side.by
		local step = by.choice and side.whole
		word, name, id, several = "After", step and "step " .. by.step or by.title, not step and by.id or nil, nil
	elseif several then
		word, name = several[1], several[2]
	elseif at > chain.total then
		word, name, id = "After", Logic.StepAfter(chain, chain.total - 1)
		if not name then -- (you did one of several)
			name = "the last step"
		end
	end
	b.nextId, b.several = id, several
	b.next:SetShown(name ~= nil)
	b.name:SetPoint("RIGHT", b, "TOPLEFT", U(right), y)
	b.name:SetWidth(0)
	if not name then
		b.name:SetText(at >= chain.total and "The last step" or "")
		local w = b.name:GetStringWidth() / L.k
		b.name:SetWidth(U(w + 0.1))
		return right - w
	end
	b.next:SetText(word)
	local label = b.next:GetStringWidth() / L.k + N.gap
	local room = B.most - label
	b.name:SetText(name)
	if b.name:GetStringWidth() / L.k > room then
		ns.CutName(b.name, name, room) -- UI/List/ListRows.lua
		b.name:SetWidth(0)
	end
	local w = b.name:GetStringWidth() / L.k
	b.name:SetWidth(U(w + 0.1))
	b.next:SetPoint("RIGHT", b, "TOPLEFT", U(right - w - N.gap), y)
	return right - w - label
end

-- The bar: a piece for each step, yours longer and softly lit, the finished ones green, the ones to come as dark as on the open
-- chain's line (L.chainLine; the user, 23 Dec 2026); the step on the page (shown) brighter.
-- All a whole number of screen pixels, so every step and gap is as long as the next.
-- Returns where it starts.
local function drawBar(b, n, cur, shown)
	local G, px = B.bar, ns.Pixel()
	ns.GrooveDark(b.bar)
	local gap = ns.Thick(n > G.many and G.tight or G.gap)
	local one = math.min(G.step, (B.most - G.edge - gap * (n - 1)) / (n - 1 + G.mine))
	one = px * math.max(1, math.floor(one / px + 0.01))
	local mine = ns.Whole(one * G.mine)
	local x1 = L.page.w - B.r - G.edge / 2
	local x0 = x1 - (n - 1) * (one + gap) - mine
	ns.PlaceGroove(b.bar, x0, x1, G.y)
	local x = x0
	for i = 1, n do
		local to = x + (i == cur and mine or one)
		local ahead = i > cur
		local c = i < cur and C.chainDone or i == cur and C.chainYou or i == shown and C.chainEmpty or BLACK
		ns.GrooveStep(b.bar, i, x, to, c, ahead and (i == shown and G.shown or L.chainLine.ahead) or 1,
			(ahead and -0.6 or i == shown and 1.5 or 1) * L.groove.gloss)
		if i == cur then
			ns.GrooveLight(b.bar, x, to)
		end
		x = to + gap
	end
	ns.GrooveSteps(b.bar, n)
	return x0 - G.edge / 2
end

-- The header for the chain, as it is now: each part set only when what it shows changed (every drawer render calls it).
local function draw(b, chain)
	local S, W = ns.S, L.page.w
	local r = ns.StepOnPage()
	local by, shown = r and r.by, r and r.step or nil -- a side quest has no piece of the bar
	local at, open = by and r.under.step or shown or chain.current, ns.MapChainOpen()
	ns.Place(b, F.page, 0, 0, W, B.h)
	local key = table.concat({ tostring(chain), chain.current, chain.total, tostring(r and r.id), tostring(open), W, ns.Pixel(),
		ns.ChainArt.seen }, "|")
	b.open, b.sel = open, not ns.ExampleQuest() and S.sel or nil -- (the settings' example: nothing to link)
	if b.key == key then
		return
	end
	b.key = nil
	b.word:SetPoint("LEFT", b, "TOPLEFT", U(B.word.x), -U(L.chainBand.mid + L.head.ink * B.word.font))
	-- where it opens several it isn't over: no "of 4"
	b.word:SetText(by and "Side quest" or (at > chain.total and "Opens next" or chain.opened[1] and at == chain.total and "Step %d" or "Step %d of %d"):format(at, chain.total))
	local words = math.min(drawNext(b, chain, at, by and r), drawBar(b, chain.total, chain.current, shown))
	local own = r and (r.fork or r.choice or by) and (ns.Questie.StepPlaces(r) or {}).at -- (its part is no place)
	local place = ns.ChainPlace(own or ns.ChainPart(chain, r or at))
	ns.DrawChainBand(b.band, W, B.ground, open and B.open or 1, place, words)
	b.key = key
end

-- The header for the selected quest and the room it takes at the page's top (F.pageBar, units; 0: none).
function K.PlaceBar()
	local b = F.chainBar
	local chain = ns.SelectedChain()
	F.pageBar = chain and B.h or 0
	if chain then
		draw(b, chain)
	end
	b:SetShown(chain ~= nil)
end

-- The page shows another step of the chain than the one picked, or one let go: it is drawn with the chain (Core/Draw.lua).
function ns.PageBehind()
	ns.SettlePick()
	local r = ns.StepOnPage()
	return F.pageContent ~= nil and (r and r.id) ~= F.pageStep
end

-- The header after a drawer render (ns.SyncDrawer): the chain shown or hidden.
function ns.SyncChainPage()
	if (F.pageBar or 0) > 0 then
		K.PlaceBar()
	end
end
