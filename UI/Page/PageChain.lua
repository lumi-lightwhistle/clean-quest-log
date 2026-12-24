-- Clean Quest Log: the quest chain's header at the top of the page (round 49, the user's picks "32" and "36", 23 Dec 2026,
-- docs/decisions/chain-panel.md): "Step 3 of 6" over the step's own map or painting, and at its right what comes next over one
-- groove holding every step, longer with the chain up to the most the name may take. The whole bar shows or hides the chain
-- over the map; open, it is one band with the panel's strip (UI/Frame/ChainBand.lua). It stands under the header's own foot
-- line, over the page's scroll area, which starts under it (F.pageBar). With a chain step on the page (UI/Page/PageStep.lua) it
-- says that step and what follows it, its piece of the bar brighter. A quest with no chain has none; nor have the Quest | Chain
-- tabs (they say the same).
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
	ns.Tip(b, "Quest chain", { { key = (b.open and "Hide" or "Show") .. " the chain over the map", dim = true } })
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
		if self.band.over then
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
-- What comes after step `at`: "Next" and the first quest of it, cut to the room both have ("+2": as many more at once); after
-- the last, "The last step". Returns where the words start (units).
local function drawNext(b, chain, at)
	local N, right = B.next, L.page.w - B.r
	local y = -U(N.y + L.head.ink * N.font)
	local name, more, id = Logic.StepAfter(chain, at)
	b.nextId = id
	b.next:SetShown(name ~= nil)
	b.name:SetPoint("RIGHT", b, "TOPLEFT", U(right), y)
	b.name:SetWidth(0)
	if not name then
		b.name:SetText(at >= chain.total and "The last step" or "")
		local w = b.name:GetStringWidth() / L.k
		b.name:SetWidth(U(w + 0.1))
		return right - w
	end
	b.next:SetText("Next")
	local label = b.next:GetStringWidth() / L.k + N.gap
	local plus = more > 0 and " +" .. more or ""
	b.name:SetText(plus)
	local room = B.most - label - (more > 0 and b.name:GetStringWidth() / L.k or 0)
	b.name:SetText(name)
	if b.name:GetStringWidth() / L.k > room then
		ns.CutName(b.name, name, room) -- UI/List/ListRows.lua
		b.name:SetWidth(0)
	end
	b.name:SetText(b.name:GetText() .. plus)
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
	local G, px = B.bar, ns.XPPixel()
	local gap = px * math.max(1, math.floor((n > G.many and G.tight or G.gap) / px + 0.5))
	local one = math.min(G.step, (B.most - G.edge - gap * (n - 1)) / (n - 1 + G.mine))
	one = px * math.max(1, math.floor(one / px + 0.01))
	local mine = px * math.floor(one * G.mine / px + 0.5)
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
	local shown = r and r.step <= chain.total and r.step or nil -- a step outside the count (a loop's): none
	local at, open = shown or chain.current, ns.MapChainOpen()
	ns.Place(b, F.page, 0, 0, W, B.h)
	local key = table.concat({ tostring(chain), chain.current, chain.total, tostring(shown), tostring(open), W, L.k,
		ns.ChainArt.seen, ns.Tex("heads", "look"), tostring(b:GetLeft()), tostring(b:GetTop()) }, "|")
	b.open, b.sel = open, S.sel
	if b.key == key then
		return
	end
	b.key = key
	b.word:SetPoint("LEFT", b, "TOPLEFT", U(B.word.x), -U(L.chainBand.mid + L.head.ink * B.word.font))
	b.word:SetText(("Step %d of %d"):format(at, chain.total))
	local words = math.min(drawNext(b, chain, at), drawBar(b, chain.total, chain.current, shown))
	local place = ns.HeadPictures() and ns.ChainPlace(ns.ChainPart(chain, r or at)) or nil
	ns.DrawChainBand(b.band, W, B.ground, open and B.open or 1, place, words)
end

-- The header for the selected quest and the room it takes at the page's top (F.pageBar, units; 0: none).
function K.PlaceBar()
	local b = F.chainBar
	local chain = not ns.ExampleQuest() and ns.MapChainPlace() ~= "tab" and ns.SelectedChain() or nil
	F.pageBar = chain and B.h or 0
	if chain then
		draw(b, chain)
	end
	b:SetShown(chain ~= nil)
end

-- The page after a drawer render (ns.SyncDrawer): the chain shown or hidden, a step picked or let go anywhere: another
-- step (or your quest again) drawn on it; else the header alone.
function ns.SyncChainPage()
	if not F.pageContent or ns.ExampleQuest() then
		return
	end
	local r = ns.StepOnPage()
	if (r and r.id) ~= F.pageStep then
		ns.RenderPage(true, "step")
		ns.RenderButtons()
	elseif (F.pageBar or 0) > 0 then
		K.PlaceBar()
	end
end
