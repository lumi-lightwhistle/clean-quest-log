-- Clean Quest Log: the window's art: the stone and the gild over the metal.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F

local ROCK = "Interface\\FrameGeneral\\UI-Background-Rock"
local STREAKS = "Interface\\FrameGeneral\\UI-Frame-TopTileStreaks"

local U = ns.U

----------------------------------------
-- Building (ns.BuildFrame calls these in order)
----------------------------------------
function ns.BuildFrameStone(f, face)
	-- Stone (the template's Bg), tiled and untinted: it shows only round the panes (the warm / shade tints and the
	-- dark edges over it went 17 Dec 2026: covered, not one pixel changed in game).
	local bg = f.Bg
	if not bg then
		bg = face:CreateTexture(nil, "BACKGROUND")
		F.faceRegions[#F.faceRegions + 1] = bg
	end
	bg:SetTexture(ROCK, "REPEAT", "REPEAT")
	bg:SetHorizTile(true)
	bg:SetVertTile(true)
	bg:ClearAllPoints()
	bg:SetPoint("TOPLEFT", f, "TOPLEFT", U(L.fbg.x), -U(L.fbg.y))
	bg:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -U(L.win.w - L.fbg.x - L.fbg.w), U(L.win.h - L.fbg.y - L.fbg.h))
	if f.TopTileStreaks then
		f.TopTileStreaks:SetTexture(STREAKS, "REPEAT", false)
		f.TopTileStreaks:SetHorizTile(true)
	end
end

function ns.BuildFrameGild(f)
	-- Gild: the NineSlice drawn again on ADD in bronze-gold, on its top layer: above the metal, under the title. Always
	-- on (its switch went 17 Dec 2026: the gilded frame is the one frame).
	F.gild = {}
	local nine = f.NineSlice
	-- The top bar down L.topDrop: the two top corners move, and the top and side edges follow.
	if nine then
		for _, key in ipairs({ "TopLeftCorner", "TopRightCorner" }) do
			local piece = nine[key]
			if piece and piece:GetNumPoints() > 0 then
				local points = {}
				for i = 1, piece:GetNumPoints() do
					points[i] = { piece:GetPoint(i) }
				end
				piece:ClearAllPoints()
				for _, pt in ipairs(points) do
					piece:SetPoint(pt[1], pt[2], pt[3], pt[4] or 0, (pt[5] or 0) - U(L.topDrop))
				end
			end
		end
	end
	if nine then
		for _, piece in ipairs({ nine:GetRegions() }) do
			if piece:IsObjectType("Texture") then
				local g = nine:CreateTexture(nil, "OVERLAY", nil, 7)
				local atlas = piece.GetAtlas and piece:GetAtlas()
				if atlas then
					g:SetAtlas(atlas)
				else
					g:SetTexture(piece:GetTexture())
					if piece.GetTexCoord then
						g:SetTexCoord(piece:GetTexCoord())
					end
				end
				g:SetAllPoints(piece)
				g:SetBlendMode("ADD")
				g:SetVertexColor(C.gild[1], C.gild[2], C.gild[3], 0.42) -- alpha
				F.gild[#F.gild + 1] = g
				if piece == nine.TopLeftCorner then
					F.gildCorner = g -- lifted with the corner over the list's header (ns.BuildRing)
				end
			end
		end
	end
end
