-- Clean Quest Log: the title bar: the title, the book portrait and its ring, the close box (ns.BuildFrame calls them in
-- order), and the cog (ns.BuildCog, called by ns.BuildToolbar after the headers).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F

local BOOK, BOOK_FILE = "questlog-up-c60", "Interface\\QuestFrame\\UI-QuestLog-BookIcon" -- the older one: a client without the atlas
local MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"

local U = ns.U

-- Our look for a button of Blizzard's that stands where one of ours does while the map is docked (its maximise button, Mode.lua;
-- its close button, MapDockPanel.lua): drawn on a frame of ours that takes no mouse, theirs clear, so its clicks stay the
-- game's own. button() gives theirs, or nil.
function ns.TitleCover(over, glyph, size, button)
	local c = CreateFrame("Frame", nil, ns.frame)
	c.raise = 4 -- over the lent frame's buttons
	c:SetAllPoints(over)
	c:EnableMouse(false)
	c:Hide()
	local look = ns.HeadBox.TitleArt(c, glyph, size)
	ns.WhileShown(c, "title bar", function() -- shown only over a lent one
		local b = button()
		if b then
			c.over = b:IsMouseOver() or nil
			c.down = c.over and b:GetButtonState() == "PUSHED" or nil
			look()
		end
	end)
	return c
end

----------------------------------------
-- Title, book and close box (after the window's stone, before its gild)
----------------------------------------
function ns.BuildTitleBar(f, face)
	f:SetTitle(MAP_AND_QUEST_LOG)
	local title = f.TitleContainer and f.TitleContainer.TitleText
	if title then
		title:SetTextColor(C.titleText[1], C.titleText[2], C.titleText[3])
		ns.PaintText(title, C.titleText)
		title:ClearAllPoints()
		title:SetPoint("TOP", f, "TOP", 0, -U(L.title.y))
	end

	-- Book portrait (own texture, OVERLAY -1); ns.BuildRing moves it to the list's header.
	local book = face:CreateTexture(nil, "OVERLAY", nil, -1)
	F.book = book
	ns.Atlas(book, BOOK, BOOK_FILE)
	ns.PlaceBox(book, f, L.book)

	-- Close button: the template's, filling its box. While the map is docked Blizzard's own takes its place
	-- (ns.MapDock.BuildShut).
	local close = f.CloseButton
	if close then
		F.close = close
		ns.PlaceBox(close, f, L.close)
		close:SetScript("OnClick", function()
			ns.Hide()
		end)
		ns.HeadBox.TitleButton(close, "GlyphClose", L.close.glyph)
	end
end

----------------------------------------
-- The ring over the list's header
----------------------------------------
-- The list's header runs under the ring, so the book gets its own frame over the panes and the border (ns.ApplyLevels:
-- L+26), cut to the ring's hole (Layout `ring`); the NineSlice's portrait corner and its gild go with it.
function ns.BuildRing(f)
	local ring = CreateFrame("Frame", nil, f)
	F.ring = ring
	ring:SetAllPoints(f)
	ring:EnableMouse(false)
	local book = F.book
	book:SetParent(ring)
	book:SetDrawLayer("ARTWORK", 0)
	local mask = ring:CreateMaskTexture()
	F.bookMask = mask
	mask:SetTexture(MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	book:AddMaskTexture(mask)
	local back = ring:CreateTexture(nil, "BACKGROUND")
	F.bookBack = back
	back:SetColorTexture(0, 0, 0)
	ns.PlaceBox(back, f, L.bookBack)
	back:AddMaskTexture(mask)
	local metal = CreateFrame("Frame", nil, ring)
	F.ringMetal = metal
	metal:SetAllPoints(f)
	metal:EnableMouse(false)
	local corner = f.NineSlice and f.NineSlice.TopLeftCorner
	if corner then
		for _, t in ipairs({ corner, F.gildCorner }) do
			local layer, sub = t:GetDrawLayer()
			t:SetParent(metal)
			t:SetDrawLayer(layer, sub)
		end
	end
	ns.BuildTitleCap(metal) -- UI/Frame/BarArt.lua
	ns.PlaceRing()
end

function ns.PlaceRing()
	if not F.ring then
		return
	end
	ns.PlaceBox(F.bookMask, ns.frame, L.ring)
end

----------------------------------------
-- The cog, beside the close box (built after the pane headers, by ns.BuildToolbar)
----------------------------------------
function ns.BuildCog()
	local f = ns.frame
	local cog = CreateFrame("Button", nil, f)
	F.cog = cog
	ns.PlaceBox(cog, f, L.cog)
	cog:SetScript("OnEnter", function(self)
		ns.Tip(self, "Options")
	end)
	cog:SetScript("OnLeave", GameTooltip_Hide)
	cog:SetScript("OnClick", function()
		ns.ToggleOptions() -- the settings window over the map (UI/Options/)
	end)
	ns.HeadBox.TitleButton(cog, "GlyphCog", L.cog.glyph, true) -- lit while the settings are open (OptionsWindow.lua)
end
