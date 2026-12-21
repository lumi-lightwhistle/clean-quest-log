----------------------------------------
-- Clean Quest Log: the XP bar, the window's only one, in the footer: the game's own XP bar's height and twenty dividers
-- (14 Dec 2026, the user's pick H1 + N1), from the frame's left edge to C2. Two parts on CQL's own soft tube texture
-- (xp_bar): your XP (the rested blue) and the XP your completed quests will give you (ice, lime when turning them in
-- would level you), feathered into each other, under a still glass top light. Dividers: bronze posts or hairlines
-- (db.xpDividers). Nothing moves; the selected quest is not on the bar (the user, 14 Dec 2026). Tooltip: XPTips.lua;
-- numbers: XPRules.lua; boxes: Layout.xpf.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic

local W8 = "Interface\\Buttons\\WHITE8X8"
local DIR = ns.MEDIA .. "Themes\\default\\"
local BAR = DIR .. "xp_bar" -- CQL's own soft tube (tools/make_art.py), tinted per part

local U = ns.U

----------------------------------------
-- Building
----------------------------------------
local function tex(parent, layer, sub)
	return parent:CreateTexture(nil, layer, nil, sub)
end

-- A gradient of vertex colours a to b (r, g, b, a) over t's own texture: "HORIZONTAL" left to right, "VERTICAL" bottom
-- to top (the client's order).
local function grad(t, dir, a, b)
	ns.Gradient(t, dir, a[1], a[2], a[3], a[4], b[1], b[2], b[3], b[4])
end

-- One screen pixel in layout units at the bar; L.xpf.post.unit without the screen's size.
function ns.XPPixel()
	local ok, _, ph = pcall(GetPhysicalScreenSize)
	local uh = UIParent:GetHeight() * UIParent:GetEffectiveScale()
	if ok and ph and ph > 0 and uh > 0 then
		return uh / (L.k * ns.frame:GetEffectiveScale() * ph)
	end
	return L.xpf.post.unit
end

-- Places a region by fill-box units (x from the channel's left end, y down from its top).
local function inFill(region, x, y, w, h)
	local P = L.xpf.fill
	ns.Place(region, ns.frame, P.x + x, P.y + y, w, h)
	region:Show()
end

-- The level 60 stone on t, `w` units wide (the chain panel's XP bar wears it too).
function ns.XPStone(t, w)
	t:SetTexture(DIR .. "xp_stone60", "REPEAT", "CLAMP")
	t:SetTexCoord(0, w / L.xpf.stone, 0, 1)
end

local function showText(Y)
	Y.text:SetShown(Y.hover and true or false)
end

-- Places the channel, the dividers (posts or hairlines), the text and the hit frame. The bar fills the footer section:
-- the window's seam above and lip below are its frame (the user, 14 Dec 2026). The dividers are whole screen pixels
-- (ns.XPPixel), as the game draws them, L.xpf.step apart (a twentieth of the bar with the quest list shown; narrower
-- with it hidden, the same step: fewer, none within a pixel of the end; round 40, 21 Dec 2026).
local function place(Y, px)
	local f, P, X = ns.frame, L.xpf.fill, L.xpf
	local T = X.post
	local bw = P.bw
	Y.bw, Y.px = bw, px
	-- The window's border draws over the footer (ns.ApplyLevels), so the channel runs `tuck` under it each side
	local k = X.tuck
	ns.Place(Y.channel, f, P.x - k, P.y, bw + 2 * k, P.f)
	local lines = ns.XPDividers() == "lines"
	local d = T.div * px
	local step = X.step or bw / X.segs
	for i, post in ipairs(Y.posts) do
		local x = P.x + step * i
		local dark, lit = Y.lines[i][1], Y.lines[i][2]
		if step * i > bw - px then
			post:Hide()
			dark:Hide()
			lit:Hide()
		elseif lines then
			post:Hide()
			ns.Place(dark, f, x - px / 2, P.y, px, P.f)
			ns.Place(lit, f, x + px / 2, P.y, px, P.f)
			dark:Show()
			lit:Show()
		else
			dark:Hide()
			lit:Hide()
			ns.Place(post, f, x - d / 2, P.y - T.up * px, d, P.f + (T.up + T.down) * px)
			post:Show()
		end
	end
	Y.text:ClearAllPoints()
	Y.text:SetPoint("CENTER", f, "TOPLEFT", U(P.x + bw / 2), -U(P.y + P.f / 2))
	ns.Place(Y.hit, f, P.x, P.y - 3, bw, P.f + 6)
end

-- The fill's layers on root, bottom up: channel, earned, ready, the join (the ready part fading in over the earned),
-- the glass top light (ADD), the level 60 stone.
local function buildFill(Y, root)
	Y.channel = tex(root, "BACKGROUND", 0)
	Y.channel:SetColorTexture(C.xpfChannel[1], C.xpfChannel[2], C.xpfChannel[3], 1)
	Y.earned = tex(root, "BORDER", 0)
	Y.earned:SetTexture(BAR)
	Y.earned:SetVertexColor(C.xpfEarned[1], C.xpfEarned[2], C.xpfEarned[3], 1)
	Y.ready = tex(root, "BORDER", 1)
	Y.ready:SetTexture(BAR)
	Y.join = tex(root, "BORDER", 2)
	Y.join:SetTexture(BAR)
	Y.glass = tex(root, "ARTWORK", 0)
	Y.glass:SetTexture(W8)
	Y.glass:SetBlendMode("ADD")
	local g = C.xpfGlass
	grad(Y.glass, "VERTICAL", { g[1], g[2], g[3], 0 }, g)
	Y.stone = tex(root, "ARTWORK", 3)
end

-- Over the fill on top: the dividers (bronze posts, bridging the seam to the lip, or hairlines: a dark and a light
-- screen pixel over the fill) and the centre text (outlined).
local function buildFrame(Y, top)
	local X = L.xpf
	Y.posts, Y.lines = {}, {}
	local dk, lt = C.xpfLineDark, C.xpfLineLight
	for i = 1, X.segs - 1 do
		-- D4: bronze from the footer seam to the lip, drawn 1:1 (xp_divider's 5 x 23 corner)
		local post = tex(top, "BACKGROUND", 1)
		post:SetTexture(DIR .. "xp_divider")
		post:SetTexCoord(0, 5 / 8, 0, 23 / 32)
		Y.posts[i] = post
		local dark, lit = tex(top, "BACKGROUND", 1), tex(top, "BACKGROUND", 1)
		dark:SetColorTexture(dk[1], dk[2], dk[3], dk[4])
		lit:SetColorTexture(lt[1], lt[2], lt[3], lt[4])
		Y.lines[i] = { dark, lit }
	end
	Y.text = ns.Text(top, X.font, C.white, nil, "OVERLAY")
	Y.text:SetJustifyH("CENTER")
	if Y.text.SetFont and Y.text.GetFont then
		local file, size = Y.text:GetFont()
		if file then
			Y.text:SetFont(file, size, "OUTLINE")
		end
	end
end

-- Hover: the hit frame owns one tooltip, lit by the part under the pointer (readyHit; ns.XPHover). Returns hit, ready.
local function buildHit(Y, top)
	local hit = CreateFrame("Frame", nil, top)
	Y.hit = hit
	hit:EnableMouse(true)
	local ready = CreateFrame("Frame", nil, hit)
	Y.readyHit = ready
	ready:Hide()
	ready:EnableMouse(false)
	ns.XPHover(hit, {
		spans = function()
			return { ns.XPSpan("ready", ready) }
		end,
		show = function(self, key)
			ns.XPTooltip5(self, key == "bar" and "cur" or key)
		end,
		enter = function()
			Y.hover = true
			showText(Y)
		end,
		leave = function()
			Y.hover = false
			showText(Y)
			ns.XPTipHiHide()
		end,
	})
	hit:SetScript("OnHide", ns.XPTipHiHide) -- the window shut under the pointer: no leave to hide our parts
	return hit, ready
end

function ns.BuildXPF()
	local f = ns.frame
	local Y = {}
	F.xpf = Y
	local root = CreateFrame("Frame", nil, F.footer)
	Y.root = root
	root:SetAllPoints(F.footer)
	root:EnableMouse(false)
	buildFill(Y, root)
	local top = CreateFrame("Frame", nil, root)
	Y.top = top
	top:SetAllPoints(root)
	top:EnableMouse(false)
	buildFrame(Y, top)
	local hit, ready = buildHit(Y, top)
	ns.LevelNew(top)
	ns.LevelNew(hit)
	ns.LevelNew(ready)
	place(Y, ns.XPPixel())
	-- The dividers and text over the footer seam and the frame's lip (L+22, as ns.ApplyLevels).
	ns.SetTreeLevel(top, f:GetFrameLevel() + 22)
end

----------------------------------------
-- Rendering: every part set or hidden when an input changed (lean-down SP3, L4), else nothing
----------------------------------------
local function code(c)
	return ("|cff%02x%02x%02x"):format(math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5),
		math.floor(c[3] * 255 + 0.5))
end

local CENTRE = { white = C.white, max = C.xpfMax }

-- Everything a draw reads that can change: the player, the ready quests, the fill box, the pixel, the scale, the
-- dividers, the hover (the rest of L.xpf, the colours and textures are fixed at load).
local function drawKey(M, P, px)
	local p = M.player
	return table.concat({ p.level, p.xp, p.max, tostring(p.atMax), M.readyXP, M.readyN, P.x, P.y, P.f, P.bw, px, L.k,
		tostring(ns.XPDividers()), tostring(F.xpf.hover) }, ":")
end

function ns.RenderXPF()
	local M = ns.M
	local Y = F.xpf
	local P, X = L.xpf.fill, L.xpf
	Y.hit.spansMoved = true -- the hover picks its part again (ns.XPHover), drawn or not
	local px = ns.XPPixel()
	local key = drawKey(M, P, px)
	if key == Y.drawn then
		return
	end
	Y.drawn = key
	place(Y, px)
	local bw = Y.bw
	local o = Logic.XPBar(M.player, M.readyXP, M.readyN, bw, px, X.feather * px)
	Y.d = o

	Y.earned:Hide()
	Y.ready:Hide()
	Y.join:Hide()
	Y.glass:Hide()
	Y.stone:Hide()
	Y.readyHit:Hide()
	Y.readyW = 0
	-- The parts at either end of the bar run `tuck` on under the window's border (the bar's own ends are the border's)
	local k = X.tuck
	local function out(x, w)
		local x1 = x + w >= bw - 0.01 and w + k or w
		return x <= 0.01 and -k or x, x <= 0.01 and x1 + k or x1
	end
	if not o.capped then
		local j = o.join
		local c = o.levelUp and C.xpfGreen or C.xpfIce -- lime only when turning them in would level you
		-- The earned part runs on under the join; the ready part starts where the join is whole
		local ce = j and j.x1 or o.c
		if ce > 0 then
			local x, w = out(0, ce)
			inFill(Y.earned, x, 0, w, P.f)
		end
		if o.r - o.c > 0 then
			local r0 = j and j.x1 or o.c
			Y.readyW = o.r - o.c
			Y.ready:SetVertexColor(c[1], c[2], c[3], 1)
			local x, w = out(r0, o.r - r0)
			inFill(Y.ready, x, 0, w, P.f)
			inFill(Y.readyHit, o.c, 0, o.r - o.c, P.f)
		end
		if j then
			grad(Y.join, "HORIZONTAL", { c[1], c[2], c[3], 0 }, { c[1], c[2], c[3], 1 })
			inFill(Y.join, j.x0, 0, j.x1 - j.x0, P.f)
		end
		local e = math.max(o.c, o.r)
		if e > 0 then
			local G = X.glass
			local x, w = out(0, e)
			inFill(Y.glass, x, G.y * px, w, G.h * px)
		end
	else
		ns.XPStone(Y.stone, bw + 2 * k)
		inFill(Y.stone, -k, 0, bw + 2 * k, P.f)
	end
	local s = {}
	for i, part in ipairs(Logic.XPCentre(M.player, o)) do
		s[i] = code(CENTRE[part[2]]) .. part[1] .. "|r"
	end
	Y.text:SetText(table.concat(s))
	showText(Y)
end

----------------------------------------
-- The entry point
----------------------------------------
function ns.RenderXP()
	if not ns.M or not ns.XPShow() then -- the XP bar off: its footer is hidden (UI/Frame/Relayout.lua)
		return
	end
	if not F.xpf then
		ns.BuildXPF()
	end
	F.xpf.root:Show()
	ns.RenderXPF()
end
