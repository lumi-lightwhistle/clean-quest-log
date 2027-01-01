-- Clean Quest Log: the chain panel's two views and their scrolling: the steps (F.drawerArea) and what they give
-- (F.tabArea), in one box under the strip and over the final reward. Each has a slim bar, brighter while the pointer is on
-- the panel, dragged by its grip, the wheel's glide (Core/Scroll.lua), and at both ends the panel's surface again over what
-- scrolls, softly, while more lies that way. Offsets: S.panel.off, S.panel.gainsOff.
local _, ns = ...
local L = ns.Layout
local F = ns.F
local K = ns.DrawerKit

local U = ns.U
local min, max = math.min, math.max

----------------------------------------
-- Where: the views' box
----------------------------------------
local function topY()
	return L.chainTabs.h + K.FoldH()
end

-- What the panel holds besides a view: its strip, the finished steps' line (K.FoldH) and the final reward (F.trayLift, 0
-- with none).
function K.HeadH()
	return topY() + (F.trayLift or 0)
end

function K.ChainAreaH()
	return max(0, L.wing.h - K.HeadH())
end

----------------------------------------
-- A view
----------------------------------------
-- An end's fade: a slice of the pane's surface over the rows (raise), clear toward them.
local function makeFade(body, top)
	local fr = CreateFrame("Frame", nil, body)
	fr.raise, fr.top = 8, top -- over a view's rows, their icons and hovers
	fr.surf = ns.Surface(fr, "BACKGROUND", -8, "chain")
	ns.LevelNew(fr)
	fr:Hide()
	return fr
end

-- `left`: how far there is still to go that way (L.chainFade.full).
local function placeFade(fr, left)
	local h = L.chainFade[fr.top and "top" or "foot"]
	fr:SetShown(left > 0.5)
	if left <= 0.5 then
		return
	end
	fr:SetAlpha(min(1, left / L.chainFade.full))
	local W, H = L.wing.w, L.wing.h
	local y = fr.top and topY() or topY() + K.ChainAreaH() - h
	ns.Place(fr, F.drawerBody, 0, y, W, h)
	ns.PlaceSurface(fr.surf, W, H, 0, W, y, y + h, fr.top and 1 or 0, fr.top and 0 or 1)
end

local function makeView(body, key, field, wheel)
	local v = { key = key, total = 0, air = 0, wheel = wheel }
	function v.off()
		return ns.S.panel[field]
	end
	local area = CreateFrame("Frame", nil, body)
	v.area = area
	area:SetClipsChildren(true)
	local content = CreateFrame("Frame", nil, area)
	v.content = content
	content:SetPoint("TOPLEFT", area, "TOPLEFT", 0, 0)
	content:SetSize(U(L.wing.w), U(1))
	-- slim as the list's (L.lbar: `r` in from the pane's edge), its grip wider than the bar
	local thumb = ns.ScrollBar(body, area, 9) -- over the soft ends
	v.thumb = thumb
	v.top, v.foot = makeFade(body, true), makeFade(body, false)
	function v.set(off)
		off = ns.SlimScroll(content, area, thumb, off, v.total, K.ChainAreaH(), L.lbar.r, L.lbar.top, 0)
		ns.S.panel[field] = off
		if v == K.StepsView then
			K.DrawRest(off, off + K.ChainAreaH())
		end
		placeFade(v.top, off)
		placeFade(v.foot, v.total - v.air - K.ChainAreaH() - off)
		return off
	end
	-- the content slid `off` up, past either end too, with no bar and no soft ends (ChainFold.lua's slide)
	function v.place(off)
		ns.S.panel[field] = off
		K.DrawRest(off, off + K.ChainAreaH())
		ns.ScrollTo(content, area, off)
		ns.ShowBar(thumb, false)
		ns.ShowGrip(thumb, false)
		v.top:Hide()
		v.foot:Hide()
	end
	v.grip = ns.ThumbDrag(area, thumb, key, v.off, v.set, function()
		return v.total, K.ChainAreaH(), nil, K.ChainAreaH() - L.lbar.top
	end)
	v.grip:SetHitRectInsets(-U(L.lbar.gap), -U(L.lbar.hit), 0, 0) -- not over the rows
	ns.HoverThumb(body, thumb)
	return v
end

local steps, gains

function K.BuildViews(body)
	steps = makeView(body, "chain", "off", L.wing.wheel)
	gains = makeView(body, "gains", "gainsOff", L.chainGains.wheel)
	F.drawerArea = steps.area
	F.drawerContent = steps.content
	F.drawerThumb = steps.thumb
	F.drawerGrip = steps.grip
	F.tabArea = gains.area
	F.tabContent = gains.content
	F.tabThumb = gains.thumb
	F.tabGrip = gains.grip
	F.chainFades = { steps = { steps.top, steps.foot }, rewards = { gains.top, gains.foot } }
	K.StepsView, K.GainsView = steps, gains
	body:EnableMouseWheel(true)
	body:SetScript("OnMouseWheel", function(_, delta)
		ns.WheelDrawer(-delta * (K.OnRewards() and gains or steps).wheel)
	end)
end

-- Both views in their box; the one S.panel.view names shows.
function K.PlaceViews()
	for _, v in ipairs({ steps, gains }) do
		local on = (v == gains) == K.OnRewards()
		ns.Place(v.area, F.drawerBody, 0, topY(), L.wing.w, max(K.ChainAreaH(), 1))
		v.content:SetWidth(U(L.wing.w))
		v.area:SetShown(on)
		v.thumb.rail:SetShown(on)
		if not on then
			v.top:Hide()
			v.foot:Hide()
		end
	end
end

-- A view drawn: `total` high, the last `air` of it empty (nothing more to come: no fade over that), its scroll kept in
-- range.
function K.SetTotal(v, total, air)
	v.total, v.air = total, air
	v.content:SetHeight(U(max(total, 1)))
	v.set(v.off())
end

----------------------------------------
-- Scrolling the view shown
----------------------------------------
function ns.ScrollDrawer(d) -- test hook
	local v = K.OnRewards() and gains or steps
	v.set(v.off() + d)
end

-- As that, now; true when it moved.
function ns.ScrollChain(d)
	local v = K.OnRewards() and gains or steps
	local was = v.off()
	ns.StopGlide(v.key)
	return v.set(was + d) ~= was
end

-- Where a controller's pointer starts in the chain: the step on the page, else yours.
function ns.ChainStart()
	local yours
	for _, row in ipairs(F.chainRows) do
		if row:IsVisible() and row.data then -- (on Rewards none is)
			if row.picked then
				return row
			end
			yours = yours or row.data.state == "current" and row or nil
		end
	end
	return yours
end

function ns.WheelDrawer(d, dur)
	local v = K.OnRewards() and gains or steps
	ns.Glide(v.key, v.off, v.set, d, max(0, v.total - K.ChainAreaH()), dur)
end
