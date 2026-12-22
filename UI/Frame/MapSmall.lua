-- Clean Quest Log: the small map (round 44 part 5, the user's pick, 22 Dec 2026, docs/decisions/map-light.md): a place the
-- pointer is on and the docked map can't show (another zone's, under the open chain panel, outside a zoomed view): its
-- zone's map in the game's own tooltip box beside the page, level with the name pointed at, darkened but for the place,
-- a person marked and ringed, a goal's points lit, and what a click on its line does. Over the docked map and the chain
-- panel (ns.LevelMapOver), no mouse.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Li = ns.MapLight

local B = L.mm.small
local WIDE = L.mm.light.wide

local pic, glow, shade, mark -- the picture, the light on a goal's points, the darkness, a person's mark

----------------------------------------
-- Making
----------------------------------------
local function on(parent)
	local f = CreateFrame("Frame", nil, parent)
	f:EnableMouse(false)
	f:SetAllPoints(parent)
	return f
end

local function build()
	local f = Li.Box(F.mmOver)
	F.mapSmall = f
	f:Hide()
	f.ground = f:CreateTexture(nil, "BACKGROUND", nil, -8) -- the box lets what is under it through: the chain panel's words
	f.ground:SetColorTexture(C.mapSmallGround[1], C.mapSmallGround[2], C.mapSmallGround[3])
	f.ground:SetPoint("TOPLEFT", B.ground, -B.ground)
	f.ground:SetPoint("BOTTOMRIGHT", -B.ground, B.ground)
	pic = CreateFrame("Frame", nil, f)
	pic:EnableMouse(false)
	pic:SetSize(B.pw, B.ph)
	pic.raise = 2 -- over the box's ground (ns.SetTreeLevel)
	f.pic = pic
	local over = on(pic) -- over the picture's tiles, one over the other
	glow = ns.Shade(over, C.mapGoalLight, 0)
	shade = ns.Shade(over, C.mapShade, 1)
	local top = on(over)
	mark = Li.MakeMark(top, { mark = B.mark, glow = B.glow, ring = B.ring })
	for _, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
		local flat = side == "TOP" or side == "BOTTOM"
		local t = top:CreateTexture(nil, "OVERLAY")
		t:SetColorTexture(C.mapSmallRim[1], C.mapSmallRim[2], C.mapSmallRim[3], C.mapSmallRim[4])
		t:SetPoint(flat and side .. "LEFT" or "TOP" .. side)
		t:SetPoint(flat and side .. "RIGHT" or "BOTTOM" .. side)
		if flat then
			t:SetHeight(B.rim)
		else
			t:SetWidth(B.rim)
		end
	end
	f.name = ns.Text(f.on, B.title, C.mapLabel.title)
	f.side = ns.Text(f.on, B.line)
	f.where = ns.Text(f.on, B.line, C.mapLabel.line)
	f.foot = ns.Text(f.on, B.line, C.mapLabel.act)
	f.foot:SetPoint("CENTER", f, "BOTTOM", 0, B.padFoot + B.lineH / 2)
	f.mark, f.shade, f.glow = mark, shade, glow
	ns.LevelMapOver() -- over the chain panel (UI/Frame/Window.lua)
end

----------------------------------------
-- Drawing
----------------------------------------
-- Its words and picture for place p; false when its zone has no map art. The box's height is set.
local function fill(f, p, foot, no)
	if not ns.DrawMapArt(pic, p.ui, B.pw, B.ph) then
		return false
	end
	local person = p.look ~= nil
	local w, k = B.w - 2 * B.padX, B.pw / WIDE
	f.name:SetText(p.title)
	f.name:SetPoint("LEFT", f, "TOPLEFT", B.padX, -(B.padTop + B.titleH / 2))
	local c = person and C.note[p.kind or "not"] or C.mapLabel.line
	f.side:SetText(person and p.note or p.count or "")
	f.side:SetTextColor(c[1], c[2], c[3])
	local room = w - f.name:GetStringWidth() - B.gap
	local under = f.side:GetStringWidth() > room -- a long name and a long note: the note on a line of its own
	local y = B.padTop + B.titleH
	f.side:ClearAllPoints()
	if under then
		f.side:SetPoint("LEFT", f, "TOPLEFT", B.padX, -(y + B.lineH / 2))
		y = y + B.lineH
	else
		f.side:SetPoint("RIGHT", f, "TOPLEFT", B.w - B.padX, -(B.padTop + B.titleH / 2))
	end
	f.where:SetText(p.where or "")
	f.where:SetPoint("LEFT", f, "TOPLEFT", B.padX, -(y + B.lineH / 2))
	y = y + B.lineH + B.gap
	pic:SetPoint("TOPLEFT", f, "TOPLEFT", B.padX, -y)
	y = y + B.ph
	f.foot:SetText(foot)
	c = no and C.mapLabel.no or C.mapLabel.act
	f.foot:SetTextColor(c[1], c[2], c[3])
	f:SetSize(B.w, y + B.foot + B.lineH + B.padFoot)
	local wide, tall = WIDE, WIDE * B.ph / B.pw
	shade:Draw(p.pts, wide, tall, k, person and B.person or B.goal)
	if person then
		glow:Clear()
		mark:Place(p.pts[1][1] / 100 * B.pw, p.pts[1][2] / 100 * B.ph)
	else
		glow:Draw(p.pts, wide, tall, k, B.light, true)
	end
	mark:Set(p.look, true, true)
	return true
end

-- Beside the page: the map's edge by the list, level with the name pointed at, whole on the map.
local function place(f, owner)
	local m, slot = L.mmBox.map, F.mmMap
	local top, foot, st = owner:GetTop(), owner:GetBottom(), slot:GetTop()
	local k = owner:GetEffectiveScale() / slot:GetEffectiveScale()
	local mid = top and foot and st and st - (top + foot) / 2 * k or m.h / 2
	local h = f:GetHeight()
	local y = math.max(B.clear, math.min(m.h - B.clear - h, mid - h / 2))
	local x = L.mmBox.side == "left" and m.x + B.inset or m.x + m.w - B.inset - B.w
	f:SetPoint("TOPLEFT", ns.frame, "TOPLEFT", x, -(m.y + y))
end

-- What a click on place p's line does while the docked map shows `map`; true after it: nothing, in combat (goTo,
-- UI/Drawer/Pane/DrawerSlide.lua).
local function click(p, map)
	local here = p.ui == map
	if ns.InCombat() and (not here or (Li.Hidden(p, true))) then
		return "The map can't turn in combat", true
	end
	return here and "Click to show it" or "Click to go there", false
end

local shown = {} -- what it was drawn from: the place, the words at its foot

-- The small map for place p, or none (nil, or no art for its zone); map: the docked one's.
function Li.SyncSmall(p, map)
	if not p then
		if Li.small or shown.p then
			Li.small, shown.p = nil, nil
			if F.mapSmall then
				Li.Show(F.mapSmall, false)
			end
		end
		return
	end
	local foot, no = click(p, map)
	if shown.p == p and shown.foot == foot then
		return
	end
	if not F.mapSmall then
		build()
	end
	local f = F.mapSmall
	local again = shown.p and shown.p.key == p.key
	shown.p, shown.foot = p, foot
	local ok = L.mmBox.map and ns.InMapMode() and fill(f, p, foot, no)
	Li.small = ok and p or nil
	if not ok then
		Li.Show(f, false)
		return
	end
	place(f, Li.peek.owner)
	if not again then
		Li.Show(f, false)
	end
	Li.Fade(f, 1, L.mm.light.show)
end
