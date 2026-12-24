-- Clean Quest Log: the row of colours for a kind of quest or a chain's step (24 Dec 2026, docs/decisions/settings.md), on Settings > Theme
-- and in Edit mode's boxes: the theme's own first, a dot in it, then the ten (Logic.QUEST_SWATCHES), then "More...", the game's colour
-- wheel. Pointed at, one shows on the log; pressed, it is worn. In words beside them: which it is now, or which is tried.
local _, ns = ...
local L, C = ns.Layout, ns.C
local Logic = ns.Logic
local O, OC, A = L.opt, C.opt, C.optA
local K = ns.Opt
local P = K.P
local S = O.swatch
local mix = ns.Mix
local WHITE = C.white
local hex = Logic.HexRGB

local THEMES = "" -- what stands for "the theme's own" among the values

-- The theme's own colour for p (Logic.OwnColor), whatever the player made of it; and the one it has now.
function K.OwnPlain(p)
	if p.part then
		return { ns.KindPlain(p.kind.key, p.part) }
	end
	return ns.ThemeColor("rowTitle." .. p.kind.state)
end

function K.OwnNow(p)
	local own = ns.LookWorn().own
	return own and own[p.key] and hex(own[p.key]) or K.OwnPlain(p)
end

----------------------------------------
-- One colour
----------------------------------------
local function swatch(row, spec, i, x, size)
	local c = Logic.QUEST_SWATCHES[i - 1]
	local b = K.Frame("Button", row, x, 0, size, size)
	b.value, b.says = c and c[1] or THEMES, c and c[2]:lower() or "default"
	local fill = K.Fill(b, c and hex(c[1]) or WHITE, 1)
	K.Edge(b, WHITE, S.edge, O.edge)
	local dark = K.Fill(b, K.BLACK, 1, "ARTWORK", 3)
	b.ring = K.Edge(b, OC.accent, 0, S.on, S.out, "OVERLAY")
	if not c then
		for n, d in ipairs(S.dot) do
			local t = K.Solid(b, "ARTWORK", n == 1 and WHITE or OC.window, 1, n)
			t:SetSize(P(d), P(d))
			t:SetPoint("CENTER")
			K.Round(t, b)
		end
	end
	local on, dn
	local function draw()
		K.Recolor(b.ring, OC.accent, mix(A.tileHot * b.hot.x, 1, on.x))
		dark:SetAlpha(O.press.tile[3] * dn.x)
	end
	b.hot = K.Hot(b, draw)
	on, dn = ns.Spring(0, draw, 0.01, 1, b), ns.Spring(0, draw, 0.01, 1, b)
	function b.Dress(is, snap)
		b.on = is
		on:Go(is and 1 or 0, snap)
		draw()
	end
	function b.Paint(rgb)
		fill:SetColorTexture(rgb[1], rgb[2], rgb[3], 1)
	end
	b:HookScript("OnEnter", function(self)
		row.over = self
		K.Point("try", K.TryOf(spec, self.value))
		row.Say()
	end)
	b:HookScript("OnLeave", function(self)
		row.over = row.over ~= self and row.over or nil
		K.Point("try", nil)
		row.Say()
	end)
	K.Presses(b, function(self)
		return K.HoldPick(spec, function()
			local over = K.Over(self)
			dn:Go(over and 1 or 0)
			return over and self.value or nil
		end, function()
			dn:Go(0)
		end)
	end, function(self)
		K.Pick(spec, self.value)
	end)
	return b
end

----------------------------------------
-- The row
----------------------------------------
-- From x, y in `parent` to its pixel `to`; D: { size, gap }; says: the words beside it. row.Of(p) says whose colours they are.
function K.Swatches(parent, p, x, y, to, D, says)
	local size, step = D.size, D.size + D.gap
	local row = K.Frame("Frame", parent, x, y, to - x, size)
	local list = {}
	local function own()
		local set = ns.LookWorn().own
		return set and set[row.p.key]
	end
	local spec = { label = "Colour", get = function()
		return own() or THEMES
	end, set = function(v)
		K.ShutWheel()
		ns.SetOwnColor(row.p.key, v ~= THEMES and v or nil)
	end, try = function(v)
		return { look = false, part = row.p.key, v = v ~= THEMES and v or nil }
	end }
	for i = 1, #Logic.QUEST_SWATCHES + 1 do
		list[i] = swatch(row, spec, i, (i - 1) * step + (i > 1 and S.first or 0), size)
	end
	K.Put(K.Solid(row, "BORDER", OC.sideLine), row, size + (D.gap + S.first) / 2, S.line, 1, size - 2 * S.line)
	local from = #list * step + S.first + S.more
	row.more = K.Button(row, "More...", from, 0, to - x - from, size, false, D.font, A.back, function()
		K.OpenWheel(row.p, K.OwnNow(row.p))
	end)
	function row.Say()
		local over = row.over and row.over:IsVisible() and not row.over.on and row.over
		says:SetText(over and "Trying " .. over.says or "Now: " .. (row.now or "your own"))
	end
	function row.Of(which)
		row.p = which
	end
	row.p, row.list = p, list
	row:HookScript("OnHide", function(self)
		self.over = nil
		K.ShutWheel(self.p)
	end)
	function row:Refresh(snap)
		local v = own()
		self.now = nil
		list[1].Paint(K.OwnPlain(self.p))
		for _, b in ipairs(list) do
			local is = b.value == (v or THEMES)
			b.Dress(is, snap)
			self.now = is and b.says or self.now
		end
		self.more.Lit(self.now == nil, A.back)
		self.Say()
	end
	return K.Add(row, spec)
end

-- The words beside a row of them: their right edge at x, their middle at y.
function K.RightWords(parent, size, x, y, c, a)
	local fs = K.Text(parent, size, "", nil, nil, c, a)
	fs:ClearAllPoints()
	fs:SetPoint("RIGHT", parent, "TOPLEFT", P(x), -P(y))
	fs:SetJustifyH("RIGHT")
	return fs
end
