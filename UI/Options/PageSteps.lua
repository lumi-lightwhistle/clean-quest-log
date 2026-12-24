-- Clean Quest Log: Settings > Theme > Chain steps (the user's pick, 24 Dec 2026, docs/decisions/settings.md): the steps behind you, yours
-- and those to come, each with one colour, its name's and its piece's of the bar. The window is low meanwhile, the example chain in its
-- real place over it (Data/ExampleChain.lua).
local _, ns = ...
local L, C = ns.Layout, ns.C
local Logic = ns.Logic
local O, A = L.opt, C.optA
local K = ns.Opt
local T = O.stairs
local WHITE = C.white

----------------------------------------
-- Three steps, the colour of one
----------------------------------------
local picked = 2 -- yours

local function can()
	return ns.Questie.Loaded()
end

-- One of the three: its piece of the bar, its name in its colour, what it means.
local function tile(p, spec, i, s)
	local w = (O.wide - 2 * T.gap) / 3
	local b = K.Tile(p, spec, i, nil, (i - 1) * (w + T.gap), T.y, w, T.h)
	K.Fill(b.pic, K.BLACK, O.theme.shade)
	local B, next = T.bar, s.state == "ahead"
	local bar = K.Put(K.Solid(b.pic, "ARTWORK", K.BLACK), b.pic, B[1], B[2], B[3], B[4])
	if next then
		local rim = K.Frame("Frame", b.pic, B[1] - 1, B[2] - 1, B[3] + 2, B[4] + 2)
		local edge = K.Edge(rim, WHITE, 1, 1)
		ns.Paint(function()
			K.Recolor(edge, C.chainRim, T.rim)
		end)
	end
	local name = K.Text(b.pic, O.font.name, s.name, T.x, T.name)
	local note = K.Text(b.pic, O.font.small, s.note, T.x, T.note, WHITE, A.say)
	ns.Paint(function()
		local c = C.rowTitle[s.state]
		name:SetTextColor(c[1], c[2], c[3])
		if not next then
			c = s.state == "done" and C.chainDone or C.chainYou
			bar:SetColorTexture(c[1], c[2], c[3], 1)
		end
	end)
	function b.Name(on)
		K.Ink(note, WHITE, ns.Mix(A.say, A.back, on))
	end
	return b
end

function K.StepsPart(p)
	K.KeepColours(p, K.EachTheme)
	local all, list = Logic.CHAIN_STEPS, {}
	local says = K.RightWords(p, O.font.say, O.wide, T.row + O.swatch.size / 2, WHITE, A.back)
	local row = K.Swatches(p, Logic.OwnColor(all[picked].key), 0, T.row, #Logic.QUEST_SWATCHES * (O.swatch.size + O.swatch.gap) + T.more,
		O.swatch, says)
	local spec = { label = "Step", tab = true, get = function()
		return picked
	end, set = function(i)
		picked = i
		K.ShutWheel()
	end, try = function() end }
	for i, s in ipairs(all) do
		list[i] = tile(p, spec, i, s)
	end
	local tiles = K.Tiles(p, spec, list)
	p.row = row
	-- Without Questie there are no chains: all of it faint, and why.
	local cover = K.Frame("Frame", p, 0, T.y - O.tile.on, O.wide, T.row + O.swatch.size - T.y + O.tile.on)
	cover.raise = 60
	cover:EnableMouse(true)
	K.Live(p, "Step's colour", function(snap)
		local ok = can()
		row.Of(Logic.OwnColor(all[picked].key))
		row:Refresh(snap)
		cover:SetShown(not ok)
		tiles.mark:SetShown(ok)
		row:SetAlpha(ok and 1 or A.dim)
		for _, b in ipairs(list) do
			b:SetAlpha(ok and 1 or A.dim)
		end
		if not ok then
			says:SetText(K.QUESTIE)
		end
	end)
	function p.At(key) -- Edit mode's "More settings" (ns.OpenOptions)
		for i, s in ipairs(all) do
			picked = s.key == key and i or picked
		end
	end
	local own = K.KeepHint("Shown on an example chain until you leave this part.")
	K.Hint(p, function()
		return can() and own() or "Quest chains come from Questie."
	end)
end
