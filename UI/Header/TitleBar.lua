-- Clean Quest Log: the title bar: the title, the book portrait and its ring, the close box (ns.BuildFrame calls them in
-- order), and the cog (ns.BuildCog, called by ns.BuildToolbar after the headers).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F

local BOOK = "Interface\\QuestFrame\\UI-QuestLog-BookIcon"
local MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"

local U = ns.U

-- A close box's look: the red-button exit atlases (this client has them, 32 x 32; it has no UI-Panel-MinimizeButton
-- atlases, whose files are the fallback), or our own in a look with its own buttons.
function ns.CloseArt(b)
	ns.ButtonArt(b, "SetNormal", "RedButton-Exit", "Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
	ns.ButtonArt(b, "SetPushed", "RedButton-exit-pressed", "Interface\\Buttons\\UI-Panel-MinimizeButton-Down")
	ns.ButtonArt(b, "SetHighlight", "RedButton-Highlight", "Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight")
	ns.ButtonArt(b, "SetDisabled", "RedButton-Exit-Disabled", "Interface\\Buttons\\UI-Panel-MinimizeButton-Disabled")
	ns.TitleButton(b, "GlyphClose", L.cog.glyph)
end

----------------------------------------
-- Title, book and close box (after the window's stone, before its gild)
----------------------------------------
function ns.BuildTitleBar(f, face)
	if f.SetTitle then
		f:SetTitle("Quest Log")
	end
	local title = f.TitleContainer and f.TitleContainer.TitleText
	if title then
		title:SetTextColor(C.titleText[1], C.titleText[2], C.titleText[3])
		ns.PaintText(title, C.titleText)
		title:ClearAllPoints()
		title:SetPoint("TOP", f, "TOP", 0, -U(L.title.y))
	end

	-- Book portrait (own texture, 64 x 64 at TOPLEFT (-6, 7), OVERLAY -1); ns.BuildRing moves it to the list's header.
	local book = face:CreateTexture(nil, "OVERLAY", nil, -1)
	F.book = book
	book:SetTexture(BOOK)
	ns.PlaceBox(book, f, L.book)

	-- Close button: the template's, filling the hit box, 21 x 21. While the map is docked Blizzard's own takes its place
	-- (ns.MapDock.BuildShut).
	local close = f.CloseButton
	if close then
		F.close = close
		ns.CloseArt(close)
		ns.PlaceBox(close, f, L.close)
		close:SetScript("OnClick", function()
			ns.Hide()
		end)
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
-- The same red face as the close box, a gold cog.
function ns.BuildCog()
	local f = ns.frame
	local cog = ns.RedSquare(f, L.cog, "GlyphCog")
	F.cog = cog
	ns.PlaceBox(cog, f, L.cog)
	cog:SetScript("OnEnter", function(self)
		ns.Tip(self, "Options")
	end)
	cog:SetScript("OnLeave", GameTooltip_Hide)
	cog:SetScript("OnClick", function()
		ns.ToggleOptions() -- the settings window beside the log (UI/Options/; the user's pick, 15 Dec 2026)
	end)
end
