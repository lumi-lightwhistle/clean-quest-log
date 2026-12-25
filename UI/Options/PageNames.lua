-- Clean Quest Log: Settings > Quest names (round 82, 25 Dec 2026, docs/decisions/settings.md): the colours of the quests in the list,
-- whichever theme is worn (a chain's steps have their own: UI/Drawer/Chain/ChainRows.lua). Five sets, each a little list in its colours; under them what each colour means, the six kinds of
-- quest, each a click away from colours of its own for its number and its name (Swatches.lua). A set picked lets those go.
local _, ns = ...
local L, C = ns.Layout, ns.C
local Logic = ns.Logic
local O, OC, A = L.opt, C.opt, C.optA
local K = ns.Opt
local P = K.P
local N = O.names

local function levelOf(kind)
	return "[" .. Logic.KindLevel(kind, ns.M and ns.M.player and ns.M.player.level or 1) .. "]"
end

-- "[66] Wolf", `size` high on f, its left at x, its middle at y: w.no, w.name.
local function words(f, size, text, x, y)
	local w = { no = K.Text(f, size, "", x, y), name = K.Text(f, size, text) }
	w.name:ClearAllPoints()
	w.name:SetPoint("LEFT", w.no, "RIGHT", P(math.floor(size * 0.5)), 0)
	return w
end

----------------------------------------
-- The sets
----------------------------------------
local SAMPLE = { { "deadly", "Wolf" }, { "normal", "Bear" }, { "easy", "Fish" }, { "ready", "Done" } }

local function set(p, spec, i, c)
	local b = K.Tile(p, spec, c[1], (i - 1) * (N.w + N.gap), p.y, N.w, N.h)
	K.Named(b, c[2], O.font.small, O.tile.says + O.tile.line / 2)
	K.Fill(b.pic, OC.sample, 1)
	local lines = {}
	for n, s in ipairs(SAMPLE) do
		local w = words(b.pic, O.font.sample, s[2], N.x, N.y + (n - 0.5) * N.line)
		K.Ink(w.no, Logic.QuestTone(c[1], s[1], 1), A.level)
		K.Ink(w.name, Logic.QuestTone(c[1], s[1], 2))
		lines[n] = w
	end
	function b.Draw()
		for n, s in ipairs(SAMPLE) do
			lines[n].no:SetText(levelOf(Logic.QuestKind(s[1])))
		end
	end
	return b
end

local function sets(p)
	local spec, list = { label = "Quest names", get = function()
		local worn = ns.LookWorn()
		return not worn.quests and worn.names or nil -- (colours of the player's own: none of the sets)
	end, set = function(v)
		K.ShutWheel()
		ns.SetColor("names", v)
	end, try = function(v)
		return { look = false, part = "names", v = v }
	end }, {}
	for i, c in ipairs(Logic.QUEST_NAMES) do
		list[i] = set(p, spec, i, c)
	end
	K.Tiles(p, spec, list, #list)
	p.y = p.y + N.h + O.tile.says + O.tile.line + N.under
end

----------------------------------------
-- The kinds
----------------------------------------
local function kindLine(k)
	local no, name = Logic.OwnColor(k.no), Logic.OwnColor(k.title)
	local w
	return { note = k.note, light = "quests:" .. k.key, Name = function(r, x, y)
		w = words(r, O.font.line, k.name, x, y)
	end, Tones = function()
		return { K.ColorNow(name), K.ColorNow(no) }
	end, Ink = function(tones)
		w.no:SetText(levelOf(k))
		K.Ink(w.no, tones[2], A.level)
		K.Ink(w.name, tones[1])
	end, Changed = function()
		return K.OwnHex(no) ~= nil or K.OwnHex(name) ~= nil
	end, keys = { k.no, k.title }, rows = { { "Number", no }, { "Name", name } } }
end

function K.NamesPage(p)
	local first = K.Title(p, "Quest names", levelOf(Logic.QUEST_KINDS[1])
		.. " is the quest's level. The colour is how hard it is.\nThese colours are for your quest list.")[1]
	K.Live(p, "Level", function() -- (a level more, meanwhile)
		first:SetText(levelOf(Logic.QUEST_KINDS[1]) .. " is the quest's level. The colour is how hard it is.")
	end)
	sets(p)
	K.Head(p, "What each colour means", "Click a line to change it", O.colour.head)
	local lines = {}
	for i, k in ipairs(Logic.QUEST_KINDS) do
		lines[i] = kindLine(k)
	end
	K.ColourLines(p, lines, { O.colour.h, O.colour.x })
end
