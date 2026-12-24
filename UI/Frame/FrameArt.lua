-- Clean Quest Log: the window's art: the stone and the gild over the metal.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F

local ROCK = "Interface\\FrameGeneral\\UI-Background-Rock"
local STREAKS = "Interface\\FrameGeneral\\UI-Frame-TopTileStreaks"

local U = ns.U

-- t's own colour gone while the look tints it by c (nil: the art as it comes); from one look to the next, as much as c says.
local function grey(t, c)
	if c and c.grey then
		t:SetDesaturation(c.grey)
	else
		t:SetDesaturated(c ~= nil)
	end
end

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
	-- the look's panels: the rock grey, tinted, and what the tint can't reach added flat over it
	local over
	ns.Paint(function()
		local s = C.art.stone
		grey(bg, s and s[1])
		local c = s and s[1] or C.white
		bg:SetVertexColor(c[1], c[2], c[3])
		if s and not over then
			over = f:CreateTexture(nil, "BACKGROUND", nil, -7) -- just over the rock (the template's Bg, -8)
			over:SetAllPoints(bg)
			over:SetBlendMode("ADD")
		end
		if over then
			over:SetShown(s ~= nil)
			c = s and s[2] or C.white
			over:SetColorTexture(c[1], c[2], c[3], 1)
		end
	end)
end

-- The metal and its gild in the look's frame colour: the game's bronze under a gold gild while that is Copper; else both
-- grey, the metal tinted and the gild adding what the tint can't reach.
function ns.PaintMetal(piece, gild)
	ns.Paint(function()
		local m = C.art.metal
		grey(piece, m and m[1])
		grey(gild, m and m[2])
		local c, g = m and m[1] or C.white, m and m[2] or C.gild
		piece:SetVertexColor(c[1], c[2], c[3])
		gild:SetVertexColor(g[1], g[2], g[3], m and (g.a or 1) or ns.GILD) -- alpha
	end)
end

-- t shows the art `piece` does.
function ns.CopyArt(t, piece)
	local atlas = piece.GetAtlas and piece:GetAtlas()
	if atlas then
		t:SetAtlas(atlas)
	else
		t:SetTexture(piece:GetTexture())
		if piece.GetTexCoord then
			t:SetTexCoord(piece:GetTexCoord())
		end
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
				ns.CopyArt(g, piece)
				g:SetAllPoints(piece)
				g:SetBlendMode("ADD")
				ns.PaintMetal(piece, g)
				F.gild[#F.gild + 1] = g
				if piece == nine.TopLeftCorner then
					F.gildCorner = g -- lifted with the corner over the list's header (ns.BuildRing)
				end
			end
		end
	end
end
