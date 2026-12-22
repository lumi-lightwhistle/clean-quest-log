-- Clean Quest Log: the places in the chain's panel (round 44 part 2, docs/decisions/chain-panel.md): the steps are listed
-- under the place they are done in (Logic.ChainParts), its name and a thin line over them, a dungeon's or raid's with the
-- game's swirl. A click turns the docked map to it, the same one again turns it back; the place the map already shows
-- does nothing.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local K = ns.DrawerKit

local U = ns.U

----------------------------------------
-- The pointer on a place
----------------------------------------
-- A click would change the map: it has a map, and another place shows (or a place's own click is to be undone).
local function live(b)
	local z = b.part and b.part.z
	return z ~= nil and (ns.S.mapZ == z or not ns.MapShowsZone(z))
end

local function look(b)
	local P, hot = L.chainPlace, b.over and live(b)
	local c = hot and C.placeName.hot or (b.part.state == "done" and C.placeName.done or C.placeName.ahead)
	b.name:SetTextColor(c[1], c[2], c[3])
	c = C.placeHot
	if hot then
		local r = C.chainRule
		ns.Gradient(b.line, "HORIZONTAL", c[1], c[2], c[3], P.hot, r[1], r[2], r[3], P.hotTo)
		return
	end
	c = C.chainRule
	ns.Gradient(b.line, "HORIZONTAL", c[1], c[2], c[3], P.a, c[1], c[2], c[3], P.to)
end

local function enter(b)
	b.over = true
	look(b)
	local pt = b.part
	local lines = { { key = ns.Logic.StepRange(pt.steps) } }
	if live(b) then
		lines[2] = { key = ns.S.mapZ == pt.z and "Click for your quest's map" or "Click to show its map", dim = true }
	elseif pt.z then
		lines[2] = { key = "On your map now", dim = true }
	end
	ns.Tip(b, pt.name .. (pt.k == 2 and " (raid)" or pt.k == 1 and " (dungeon)" or ""), lines)
end

local function leave(b)
	b.over = nil
	look(b)
	GameTooltip_Hide()
end

----------------------------------------
-- Making and filling one
----------------------------------------
function K.MakeHead(parent)
	local b = CreateFrame("Button", nil, parent)
	b.name = ns.Text(b, L.chainPlace.font, C.placeName.ahead)
	b.swirl = b:CreateTexture(nil, "ARTWORK")
	b.line = b:CreateTexture(nil, "ARTWORK")
	b.line:SetTexture(K.WHITE)
	b:SetScript("OnEnter", enter)
	b:SetScript("OnLeave", leave)
	b:SetScript("OnClick", function(self)
		ns.PickPlace(self.part.z)
		if self.over then
			enter(self)
		end
	end)
	ns.LevelNew(b)
	return b
end

-- Fills and places place pt (Logic.ChainParts) at y in the rows' content, w wide and h high.
function K.FillHead(b, pt, parent, x, y, w, h)
	local P = L.chainPlace
	b.part = pt
	ns.Place(b, parent, x, y, w, h)
	local mid = h - P.mid
	local nx = P.x
	b.swirl:SetShown(pt.k > 0)
	if pt.k > 0 then
		nx = P.dx
		ns.SetIcon(b.swirl, pt.k == 2 and "Raid" or "Dungeon")
		local v = pt.state == "done" and 0.75 or 1
		b.swirl:SetVertexColor(v, v, v, 1)
		ns.PlaceSwirl(b.swirl, b, P.sx, mid - P.swirl / 2, P.swirl)
	end
	b.name:SetPoint("LEFT", b, "TOPLEFT", U(nx), -U(mid + L.head.ink * P.font))
	local lx = nx + K.Fit(b.name, pt.name, w - nx - P.r) + P.gap
	local lw = w - P.r - lx
	b.line:SetShown(lw > 1)
	if lw > 1 then
		ns.Place(b.line, b, lx, mid, lw, P.line)
	end
	look(b)
	b:Show()
end
