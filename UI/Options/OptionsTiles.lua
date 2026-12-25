-- Clean Quest Log: the settings' picture tiles (round 66, docs/decisions/settings.md; round 75, 24 Dec 2026: how they feel): each is a
-- small picture the caller draws; held, it sinks a little; the picked one's line glides from picture to picture.
local _, ns = ...
local L, C = ns.Layout, ns.C
local O, OC = L.opt, C.opt
local K = ns.Opt
local P = K.P

----------------------------------------
-- One: its picture is the caller's (b.pic, cut to it); its line says the pointer is on it
----------------------------------------
-- spec: as a choice's; v: the one it stands for; dark: its picture is dimmed. b.Name(on, hot): how its name looks, the caller's.
function K.Tile(parent, spec, v, x, y, w, h, dark)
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
	b.over = over
	if dark then
		K.Fill(over, K.BLACK, T.dim, "BACKGROUND")
	end
	local press = K.Fill(over, K.BLACK, 1, "ARTWORK")
	b.edges = K.Edge(over, OC.tile, 1, T.edge, T.edge, "OVERLAY")
	local hot, dn, on
	local function draw()
		local d = dn.x
		local i = d * (math.min(w, h) * D[1] + D[2])
		under:SetShown(d > 0)
		press:SetShown(d > 0)
		press:SetAlpha(D[3] * d)
		b.pic:SetScale((w - 2 * i) / w)
		K.Recolor(b.edges, { ns.MixRGB(OC.tile, OC.page, hot.x) }, 1)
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
	end)
	b:HookScript("OnLeave", function()
		K.Point("try", nil)
	end)
	K.Presses(b, function(self)
		return K.HoldPick(spec, function()
			local over = K.Over(self)
			dn:Go(over and 1 or 0)
			return over and v or nil
		end, function()
			dn:Go(0)
		end)
	end, function()
		K.Pick(spec, v)
	end)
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
	g.mark, mark.edges = mark, K.Edge(mark, OC.gold, 1, T.on, T.on, "OVERLAY")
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

----------------------------------------
-- A picture's name under it, gold with it
----------------------------------------
-- `down` from b's foot to its middle.
function K.Named(b, name, size, down)
	b.says = K.Text(b, size, name)
	b.says:ClearAllPoints()
	b.says:SetPoint("CENTER", b, "BOTTOM", 0, -P(down) - ns.U(O.ink * size))
	function b.Name(on, hot)
		K.InkBetween(b.says, { ns.MixRGB(OC.page, C.white, hot) }, OC.gold, on)
	end
	return b
end
