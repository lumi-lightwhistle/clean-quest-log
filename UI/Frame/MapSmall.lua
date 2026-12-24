-- Clean Quest Log: the small map (round 44 part 5, the user's pick, 22 Dec 2026, docs/decisions/map-light.md): a place the
-- pointer is on and the docked map can't show (another zone's, under the open chain panel, outside a zoomed view): its
-- zone's map in the game's own tooltip box beside the page, level with the name pointed at, from one side of its frame to the
-- other (the user's pick, 23 Dec 2026), darkened but for the place, a person marked and ringed, a goal's places ringed as on
-- the docked map, and what a click on its line does. From one line
-- to the next it stays and slides along. Over the docked map and the chain panel (ns.LevelMapOver), no mouse.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Li = ns.MapLight

local B = L.mm.small
local WIDE = L.mm.light.wide

local pic, shade, mark, rings -- the picture, the darkness, a person's mark, a goal's rings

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
	shade = ns.Shade(over, C.mapShade)
	local top = on(over)
	mark = Li.MakeMark(top, { mark = B.mark, glow = B.glow, ring = B.ring })
	rings = ns.Rings(top)
	for _, side in ipairs({ "TOP", "BOTTOM" }) do -- (the box's own frame is the picture's at its sides)
		local t = top:CreateTexture(nil, "OVERLAY")
		t:SetColorTexture(C.mapSmallRim[1], C.mapSmallRim[2], C.mapSmallRim[3], C.mapSmallRim[4])
		t:SetPoint(side .. "LEFT")
		t:SetPoint(side .. "RIGHT")
		t:SetHeight(B.rim)
	end
	f.name = ns.Text(f.on, B.title, C.mapLabel.title)
	f.side = ns.Text(f.on, B.line)
	f.where = ns.Text(f.on, B.line, C.mapLabel.line)
	f.foot = ns.Text(f.on, B.line, C.mapLabel.act)
	f.mark, f.shade, f.rings = mark, shade, rings
	ns.LevelMapOver() -- over the chain panel (UI/Frame/Window.lua)
end

----------------------------------------
-- Drawing
----------------------------------------
-- The rings the docked map would draw round a goal's points, as small as the picture.
local function layRings(pts)
	local m, R = L.mmBox.map, L.mm.light.around
	local list, crowd = ns.Logic.LitRings(pts, m.w, m.h, R)
	local k = B.pw / m.w
	for _, r in ipairs(list) do
		r.x, r.y, r.r = r.x * k, r.y * B.ph / m.h, crowd and B.crowd or math.max(B.least, r.r * k)
	end
	rings:Lay(list, crowd, { x0 = 0, y0 = 0, x1 = B.pw, y1 = B.ph })
end

-- A line of its words, the middle of its capitals `mid` down: at the left, at the right ("RIGHT") or in the middle ("CENTER").
local function line(f, fs, mid, size, at)
	fs:ClearAllPoints()
	local x = at == "CENTER" and B.w / 2 or at and B.w - B.padX or B.padX
	fs:SetPoint(at or "LEFT", f, "TOPLEFT", x, -(mid + L.head.ink * size))
end

-- Text s, cut to end in "..." when it is wider than `room`.
local function fit(fs, s, room)
	fs:SetText(s)
	if fs:GetStringWidth() > room then
		ns.CutName(fs, s, room / L.k) -- UI/List/ListRows.lua
		fs:SetWidth(0)
	end
end

-- Its words and picture for place p; false when its zone has no map art. The box's height is set.
local function fill(f, p, foot, no)
	if not ns.DrawMapArt(pic, p.ui, B.pw, B.ph) then
		return false
	end
	local person = p.look ~= nil
	local w, k = B.w - 2 * B.padX, B.pw / WIDE
	fit(f.name, p.title or "", w)
	line(f, f.name, B.mid, B.title)
	local c = person and C.note[p.kind or "not"] or C.mapLabel.line
	f.side:SetText(person and p.note or p.count or "")
	f.side:SetTextColor(c[1], c[2], c[3])
	local room = w - f.name:GetStringWidth() - B.gap
	local under = f.side:GetStringWidth() > room -- a long name and a long note: the note on a line of its own
	local y = B.mid + B.under -- the next line's middle
	if under then
		line(f, f.side, y, B.line)
		y = y + B.step
	else
		line(f, f.side, B.mid + B.level, B.line, "RIGHT")
	end
	fit(f.where, p.where or "", w)
	line(f, f.where, y, B.line)
	y = y + B.pic
	pic:SetPoint("TOPLEFT", f, "TOPLEFT", B.edge, -y)
	y = y + B.ph + B.pic
	line(f, f.foot, y, B.line, "CENTER")
	f.foot:SetText(foot)
	c = no and C.mapLabel.no or C.mapLabel.act
	f.foot:SetTextColor(c[1], c[2], c[3])
	f:SetSize(B.w, y + B.foot)
	local wide, tall = WIDE, WIDE * B.ph / B.pw
	shade:Draw(p.pts, wide, tall, k, person and B.person or B.goal)
	if person then
		rings:Clear()
		mark:Place(p.pts[1][1] / 100 * B.pw, p.pts[1][2] / 100 * B.ph)
	else
		layRings(p.pts)
	end
	mark:Set(p.look, true, true)
	return true
end

-- Where it stands beside the page: at the map's edge by the list, how far down: level with the name pointed at, whole on
-- the map.
local function stand(f, owner)
	local m, slot = L.mmBox.map, F.mmMap
	local top, foot, st = owner:GetTop(), owner:GetBottom(), slot:GetTop()
	local k = owner:GetEffectiveScale() / slot:GetEffectiveScale()
	local mid = top and foot and st and st - (top + foot) / 2 * k or m.h / 2
	local h = f:GetHeight()
	return m.y + math.max(B.clear, math.min(m.h - B.clear - h, mid - h / 2))
end

local function place(f, y)
	local m = L.mmBox.map
	f.y = y
	f:SetPoint("TOPLEFT", ns.frame, "TOPLEFT", L.mmBox.side == "left" and m.x + B.inset or m.x + m.w - B.inset - B.w, -y)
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

local shown = {} -- what it was drawn from: the place, the words at its foot; its way to it: since `at`, `from`, `to`

-- Each frame it shows: its rings, its way from one line's height to the next's.
local function tick(f, now)
	rings:Tick(now)
	if shown.at then
		local t = math.min(1, (now - shown.at) / L.mm.light.glide)
		place(f, shown.from + (shown.to - shown.from) * ns.Logic.Glide(t, C.mapShade[4]))
		shown.at = t < 1 and shown.at or nil
	end
end

-- The small map for place p, or none (nil, or no art for its zone); map: the docked one's.
function Li.SyncSmall(p, map)
	if not p then
		if Li.small or shown.p then
			Li.small, shown.p, shown.at = nil, nil, nil
			if F.mapSmall then
				Li.Show(F.mapSmall, false)
			end
		end
		return
	end
	local foot, no = click(p, map)
	local now = GetTime()
	if shown.p == p and shown.foot == foot then
		if Li.small then
			tick(F.mapSmall, now)
		end
		return
	end
	if not F.mapSmall then
		build()
	end
	local f = F.mapSmall
	local was, again = Li.small, shown.p and shown.p.key == p.key
	shown.p, shown.foot = p, foot
	local ok = L.mmBox.map and ns.InMapMode() and fill(f, p, foot, no)
	Li.small = ok and p or nil
	if not ok then
		Li.Show(f, false)
		return
	end
	local y = stand(f, p.owner)
	if was and not again then -- from another line: it slides there
		shown.at, shown.from, shown.to = now, f.y, y
	else
		shown.at = nil
		place(f, y)
	end
	if not again then
		if not was then
			Li.Show(f, false)
		end
		if p.look then
			mark:Play()
		else
			rings:Play(now)
		end
	end
	Li.Fade(f, 1, L.mm.light.show)
end
