-- Clean Quest Log: the title bar (PLAN.md 4.3, 4.9, 4.10): the title, the book portrait, the close box and the
-- ready badge on the portrait ring. ns.BuildFrame (UI/Frame/Window.lua) calls the builders in today's order.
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
	-- On the face, so the NineSlice's portrait ring (one level up) draws over its edges as in the mock.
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
-- The ready badge
------------------------------------------------------------------------------------------------------------------------
-- The ready badge on the portrait ring: rim, ring and centre circles cut round with TempPortraitAlphaMask.
function ns.BuildBadge(chrome, f)
	local b = CreateFrame("Frame", nil, chrome)
	F.badge = b
	local box = L.badge
	ns.Place(b, f, box.x, box.y, box.w, box.h)
	b:EnableMouse(true)
	local function circle(d, r, g, bl, a, dy, layer, sub)
		local t = b:CreateTexture(nil, layer or "ARTWORK", nil, sub)
		t:SetColorTexture(r, g, bl, a)
		t:SetSize(U(d), U(d))
		t:SetPoint("CENTER", b, "CENTER", 0, -U(dy or 0))
		local m = b:CreateMaskTexture()
		m:SetTexture(MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		m:SetAllPoints(t)
		t:AddMaskTexture(m)
		return t
	end
	b.shade = circle(box.w + 2 * 3.3, 0, 0, 0, 0.3, 1, "BACKGROUND", 0)
	b.rim = circle(box.w + 2 * (box.ring + box.rim), C.badgeRim[1], C.badgeRim[2], C.badgeRim[3], 1, 0, "BORDER", 0)
	b.ring = circle(box.w + 2 * box.ring, C.badgeRing[1], C.badgeRing[2], C.badgeRing[3], 1, 0, "BORDER", 1)
	b.centre = circle(box.w, 1, 1, 1, 1, 0, "ARTWORK", 0)
	ns.SetGradient(b.centre, ns.Hex("2c1f12"), ns.Hex("0c0805"))
	b.text = ns.Text(b, box.font, C.ice)
	b.text:SetJustifyH("CENTER")
	b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
	b:SetScript("OnEnter", function(self)
		local M = ns.M
		if not M then
			return
		end
		ns.Tip(self, "Ready to turn in", {
			{ key = "Quests", value = tostring(M.readyN) },
			{ key = "Experience", value = "+" .. ns.Logic.Fmt(M.readyXP) .. " XP" },
		})
	end)
	b:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
end

function ns.RenderBadge()
	local M = ns.M
	F.badge:SetShown(ns.Idea("badge"))
	F.badge.text:SetText(M and tostring(M.readyN) or "0")
end
