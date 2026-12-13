-- Clean Quest Log: the title bar (PLAN.md 4.3, 4.9, 4.10): the title, the book portrait and its ring, the close box.
-- ns.BuildFrame (UI/Frame/Window.lua) calls the builders in today's order. The ready badge on the ring is gone (build
-- 1, 11 Dec 2026: the list header's Ready tab has its count); the cog beside the close box (ns.BuildCog, called by
-- UI/Header/Toolbar.lua's ns.BuildToolbar after the headers; moved here in design round build C).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F

local BOOK = "Interface\\QuestFrame\\UI-QuestLog-BookIcon"
local MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"

local U = ns.U

------------------------------------------------------------------------------------------------------------------------
-- Title, book and close box (after the window's stone, before its gild)
------------------------------------------------------------------------------------------------------------------------
function ns.BuildTitleBar(f, face)
	if f.SetTitle then
		f:SetTitle("Quest Log")
	end
	local title = f.TitleContainer and f.TitleContainer.TitleText
	if title then
		title:SetTextColor(C.titleText[1], C.titleText[2], C.titleText[3])
		title:ClearAllPoints()
		title:SetPoint("TOP", f, "TOP", 0, -U(L.title.y))
	end

	-- Book portrait (as Kerzo: own texture, 64 x 64 at TOPLEFT (-6, 7), OVERLAY -1)
	-- Made on the face; ns.BuildRing moves it over the list's header, under the ring's corner, cut to the ring's hole.
	local book = face:CreateTexture(nil, "OVERLAY", nil, -1)
	F.book = book
	book:SetTexture(BOOK)
	ns.PlaceBox(book, f, L.book)

	-- Close button: the template's, with the red-button exit atlases the mock shows filling the hit box (812, 4.5)
	-- 21 x 21 (this client has them, 32 x 32; it has no UI-Panel-MinimizeButton atlases, whose files are the fallback).
	local close = f.CloseButton
	if close then
		F.close = close
		local function art(setter, atlas, file)
			if ns.HasAtlas(atlas) then
				close[setter .. "Atlas"](close, atlas)
			elseif close[setter .. "Texture"] then
				close[setter .. "Texture"](close, file)
			end
		end
		art("SetNormal", "RedButton-Exit", "Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
		art("SetPushed", "RedButton-exit-pressed", "Interface\\Buttons\\UI-Panel-MinimizeButton-Down")
		art("SetHighlight", "RedButton-Highlight", "Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight")
		art("SetDisabled", "RedButton-Exit-Disabled", "Interface\\Buttons\\UI-Panel-MinimizeButton-Disabled")
		ns.PlaceBox(close, f, L.close)
		close:SetScript("OnClick", function()
			ns.Hide()
		end)
	end
end

------------------------------------------------------------------------------------------------------------------------
-- The ring over the list's header (build 1): the list's header now runs under the portrait ring, so the book moves to
-- its own frame just over the panes (ns.ApplyLevels: L+13), cut round to the ring's hole (Layout `ring`, per frame);
-- in Classic the NineSlice's portrait corner and its gild go with it, over the book, so the ring stays whole over the
-- header (header-ux round 2: "keep the book whole"). A painted frame's ring is its own art, over everything (L+21).
------------------------------------------------------------------------------------------------------------------------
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
	ns.PlaceRing()
end

-- The mask on the hole of the frame's ring, and the lifted corner over the list's header.
function ns.PlaceRing()
	if not F.ring then
		return
	end
	ns.PlaceBox(F.bookMask, ns.frame, L.ring)
	F.ringMetal:Show()
end

------------------------------------------------------------------------------------------------------------------------
-- The cog, beside the close box (built after the pane headers, by ns.BuildToolbar)
------------------------------------------------------------------------------------------------------------------------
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
	cog:SetScript("OnClick", function(self)
		if ns.OpenIdeaMenu then
			ns.OpenIdeaMenu(self)
		end
	end)
end
