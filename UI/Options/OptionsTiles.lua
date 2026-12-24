-- Clean Quest Log: the settings' picture tiles (round 66, docs/decisions/settings.md; round 75, 24 Dec 2026: how they feel): each is a
-- small picture the caller draws; held, it sinks a little; the picked one's line glides from picture to picture.
local _, ns = ...
local L, C = ns.Layout, ns.C
local O, OC, A = L.opt, C.opt, C.optA
local K = ns.Opt
local P = K.P
local mix = ns.Mix
local WHITE = C.white

----------------------------------------
-- One: its picture is the caller's (b.pic, cut to it); its line says the pointer is on it
----------------------------------------
-- edge: how strong its line is at rest. spec: as a choice's (waits(v): picking v asks first, so it is not done till the release);
-- v: the one it stands for; tip: its name. b.Name(on, hot): how its name looks, the caller's.
function K.Tile(parent, spec, v, tip, x, y, w, h, edge)
	local T, D = O.tile, O.press.tile
	local b = K.Frame("Button", parent, x, y, w, h)
	b.value, b.box = v, { x, y, w, h }
	local under = K.Fill(b, K.BLACK, 0.5)
	b.pic = CreateFrame("Frame", nil, b)
	b.pic:SetSize(P(w), P(h))
	b.pic:SetPoint("CENTER")
	b.pic:SetClipsChildren(true)
	local over = CreateFrame("Frame", nil, b)
	over:SetAllPoints()
	over.raise = 20 -- over its picture
	over:SetFrameLevel(b:GetFrameLevel() + 20)
	local dark = K.Fill(over, K.BLACK, 1, "ARTWORK")
	b.edges = K.Edge(over, WHITE, edge or A.tile, T.edge, T.edge, "OVERLAY")
	local hot, dn, on
	local function draw()
		local d = dn.x
		local i = d * (math.min(w, h) * D[1] + D[2])
		under:SetShown(d > 0)
		dark:SetShown(d > 0)
		dark:SetAlpha(D[3] * d)
		b.pic:SetScale((w - 2 * i) / w)
		local r, g, bl = ns.MixRGB(WHITE, OC.accent, hot.x)
		K.Recolor(b.edges, { r, g, bl }, mix(edge or A.tile, A.tileHot, hot.x))
		if b.Name then
			b.Name(on.x, hot.x)
		end
	end
	hot = K.Hot(b, draw)
	dn, on = ns.Spring(0, draw, 0.01, 1, b), ns.Spring(0, draw, 0.01, 1, b)
	-- Picked or not (b.on).
	function b.Dress(snap)
		on:Go(b.on and 1 or 0, snap)
		draw()
	end
	b:HookScript("OnEnter", function(self)
		K.Point("try", K.TryOf(spec, self.value)) -- as things are now
		if tip then
			K.Tip(self, tip)
		end
	end)
	b:HookScript("OnLeave", function()
		K.Point("try", nil)
		K.Untip()
	end)
	local function pick()
		K.Pick(spec, v)
	end
	K.Presses(b, function(self)
		if spec.waits and spec.waits(v) then
			dn:Go(1)
			return { move = function()
				dn:Go(K.Over(self) and 1 or 0)
			end, up = function(h)
				dn:Go(0)
				h.done = K.Over(self) and pick or nil
			end }
		end
		return K.HoldPick(spec, function()
			local over = K.Over(self)
			dn:Go(over and 1 or 0)
			return over and v or nil
		end, function()
			dn:Go(0)
		end)
	end, pick)
	return b
end

----------------------------------------
-- A set of them as one control: which is picked, and each one's picture as things are now (b.Draw; `snap`: it wasn't seen)
----------------------------------------
-- line: how many there are side by side (the arrow keys; none: they go one by one).
function K.Tiles(r, spec, list, line)
	local T = O.tile
	local g = CreateFrame("Frame", nil, r)
	g:SetSize(1, 1)
	g:SetPoint("TOPLEFT")
	g.tiles, r.tiles, g.line = list, list, line
	local mark = CreateFrame("Frame", nil, r)
	mark.raise = 30 -- over them all
	mark:SetFrameLevel(r:GetFrameLevel() + 30)
	g.mark, mark.edges = mark, K.Edge(mark, OC.accent, 1, T.on, T.on, "OVERLAY")
	for _, t in ipairs(mark.edges) do
		K.Free(t)
	end
	local at = {}
	local function draw()
		mark:SetPoint("TOPLEFT", P(at[1].x), -P(at[2].x))
		mark:SetSize(P(at[3].x), P(at[4].x))
	end
	for i = 1, 4 do
		at[i] = ns.Spring(0, draw, 0.15, 1, g)
	end
	for _, b in ipairs(list) do
		K.Takes(r, b, g, true)
		K.Reach(b, 1, 1, 1, 1)
	end
	function g.Next(way, keys)
		for i, b in ipairs(list) do
			if keys and b.on then
				return list[ns.Clamp(i + way, 1, #list)].value
			end
		end
	end
	function g:Refresh(snap)
		local v, was, now = K.Value(spec), self.on, nil
		for _, b in ipairs(list) do
			b.on = b.value == v
			now = b.on and b or now
			b.Dress(snap)
			if b.Draw then
				b.Draw(snap)
			end
		end
		self.on = now
		mark:SetShown(now ~= nil)
		if now then
			for i, s in ipairs(at) do
				s:Go(now.box[i], snap or not was)
			end
			draw()
		end
	end
	return K.Add(g, spec)
end
