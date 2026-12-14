-- Clean Quest Log: the window's art: the stone and its edges, the gild over the metal, the knots, the frame ideas.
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
	-- Stone (the template's Bg), tiled; warm / shade tint it.
	local bg = f.Bg
	if not bg then
		bg = face:CreateTexture(nil, "BACKGROUND")
		F.faceRegions[#F.faceRegions + 1] = bg
	end
	F.rock = bg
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
	local edges = face:CreateTexture(nil, "ARTWORK")
	F.edges = edges
	ns.Media(edges, "StoneEdges")
	edges:SetBlendMode("MOD")
	edges:SetPoint("TOPLEFT", f, "TOPLEFT", U(L.edges.x), -U(L.edges.y))
	edges:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -U(L.edges.r), U(L.edges.b))
end

function ns.BuildFrameGild(f, chrome)
	-- Gild: the NineSlice drawn again on ADD in bronze-gold, on its top layer: above the metal, under the title.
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

	-- Title knots (gold), on the chrome frame
	F.knots = {}
	for i, x in ipairs({ L.knots.x1, L.knots.x2 }) do
		local t = chrome:CreateTexture(nil, "OVERLAY")
		ns.Media(t, "TitleKnot")
		ns.Place(t, f, x, L.knots.y, L.knots.w, L.knots.h)
		if i == 2 then
			t:SetTexCoord(1, 0, 0, 1)
		end
		F.knots[i] = t
	end
end

----------------------------------------
-- Frame ideas
----------------------------------------
-- The stone's tints, built once: ns.SetGradient and SetVertexColor only read them.
local function shaded(c)
	return { c[1] * 0.55, c[2] * 0.55, c[3] * 0.55 }
end
local PLAIN = { 1, 1, 1 }
local SHADED = { [PLAIN] = shaded(PLAIN), [C.warm] = shaded(C.warm) }

-- Frame ideas that re-tint or show textures.
function ns.ApplyFrameIdeas()
	local warm = ns.Idea("warm") and C.warm or PLAIN
	if ns.Idea("shade") then
		ns.SetGradient(F.rock, warm, SHADED[warm])
	else
		ns.SetGradient(F.rock, warm, warm)
		F.rock:SetVertexColor(warm[1], warm[2], warm[3], 1)
	end
	F.edges:SetShown(ns.Idea("edges"))
	for _, g in ipairs(F.gild) do
		g:SetShown(ns.Idea("gild"))
	end
	local knots = ns.Idea("knots") and not ns.InMapMode() -- Map mode has Blizzard's plain title
	for _, t in ipairs(F.knots) do
		t:SetShown(knots)
	end
end
