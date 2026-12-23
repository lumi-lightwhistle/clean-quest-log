-- Clean Quest Log: what a player's picks (Core/LookRules.lua) make of every colour in ns.C (Logic.LookColors), of the
-- game's own art (Logic.LookArt) and of the quests' difficulty colours (Logic.QuestTone); pure. The numbers are the
-- round's prototype's (docs/decisions/colours.md).
local _, ns = ...
local Logic = ns.Logic
local hex = Logic.HexRGB

----------------------------------------
-- What each job's colour is now: the choice or your own colour, after the sliders
----------------------------------------
-- An own colour is eased into the lightness its job can be read at: panels dark, gold and green bright on them, ink
-- dark on the paper. Returns the colour, and whether it had to be eased.
local SAFE = { panel = { 0, 0.33 }, gold = { 0.66, 1 }, line = { 0.32, 0.92 }, btn = { 0.16, 0.46 }, green = { 0.66, 1 },
	ink = { 0, 0.44 } }
function Logic.SafeColor(part, c)
	local L, C, H = Logic.ToLCH(c)
	local lo, hi = SAFE[part][1], SAFE[part][2]
	if L < lo or L > hi then
		return Logic.FromLCH(math.max(lo, math.min(hi, L)), C, H), true
	end
	return c, false
end

-- The parts' colours: { panel, glow, warm, gold, line, btn, ready, done, link, heads (nil: the page's ink) }.
function Logic.LookJobs(o)
	local st, lt, ed = o.strong / 100, o.light / 100, o.rim / 100
	local function tune(c, l)
		l = l or 1
		if st == 1 and l == 1 then
			return c
		end
		local L, C, H = Logic.ToLCH(c)
		return Logic.FromLCH(L * l, C * st, H)
	end
	local function base(part)
		if o[part] == "own" then
			return (Logic.SafeColor(part, hex(o.own[part]))) -- the colour alone: `tune` takes what follows as a lightness
		end
		return hex(Logic.LookChoice(part, o[part])[3])
	end
	local J = { st = st, lt = lt, ed = ed }
	local P = Logic.LookChoice("panel", o.panel)
	if P then
		J.glow, J.warm = P.glow, P.warm
	else -- your own: a little light; a brown or an orange keeps the text warm
		local _, _, H = Logic.ToLCH(hex(o.own.panel))
		J.glow, J.warm = 0.35, H > 30 and H < 100 and 0.85 or 0.55
	end
	J.panel = Logic.SafeColor("panel", tune(base("panel"), lt))
	J.gold, J.line, J.btn = tune(base("gold")), tune(base("line"), ed), tune(base("btn"))
	J.ready, J.link = base("green"), base("ink")
	if o.green == "own" then
		local L, C, H = Logic.ToLCH(J.ready)
		J.done = tune(Logic.FromLCH(L * 0.78, C * 0.75, H))
	else
		J.done = tune(hex(Logic.LookChoice("green", o.green)[4]))
	end
	J.heads = o.ink ~= "own" and hex(Logic.LookChoice("ink", o.ink)[4]) or nil
	return J
end

----------------------------------------
-- Every colour of the window by its job (ns.C keys, "rowTitle.done" a table's inside); the ones not here never change
-- (the XP bar, party counts, item and standing colours, the parchment and its text, the settings window)
----------------------------------------
local JOBS = {
	panel = [[stripTop stripBottom headTop headBottom searchBand gainBack mapBg surfTop surfMid surfFoot chainTop chainFoot
		chainOpenTop chainOpenFoot chainNotch prizeTop prizeFoot pathStep mapBack.top mapBack.foot]],
	glow = "surfGlow",
	rail = "rail.ahead",
	cream = [[headHover searchInk zone rwPlateText rwPlateCap rwSlot.light trayText chainInk chainEmpty chainPick
		chainTitle pickTitle rowHot.ahead rowSubMine rwStep boxLip hereCard mapBack.ink]],
	mute = [[headLabel headSec headOff count right hereNote rowSub rowSubDone rowSubPick rowTitle.ahead traySub
		trayLabel beadDigit.ahead chainWord chainTab prizeSub pathName]],
	gold = [[gold titleText hereName headOnHover searchRest rwPlateDiv rwGroup.top rwGroup.foot rwGroup.edge chainYou
		chainTabOn placeName.done placeName.ahead placeName.hot placeHot bandTop bandFoot bandEdge bandHot pickBand
		pickEdge rowBand foldArrow rowTop rowFoot boxHot boxGlow boxTick
		pathWorldName pathHere pathHereName pathArrow pathArrowHot mapBack.btnHot]],
	lit = "chainLit",
	line = [[headDivider thumb hereEdge edgeTop edgeMid edgeFoot rwPlateRule askRim askRimHot chainLine
		chainRule zoneRule boxEdge pathLine mapBack.line]],
	metal = "seam capLine",
	btn = "barJoinDark barJoinLight pathWorld",
	ready = "done",
	done = "rowTitle.done rowHot.done rail.done chainDone beadDigit.done rwYours",
	link = "turnin turninHot",
	heads = "title head capInk",
}

-- A hue moved the share k of the way to another, the short way round.
local function near(h, to, k)
	return h + ((to - h + 540) % 360 - 180) * k
end

-- How a colour of a job follows it: f(L, C, H, J, now, c) gives the new colour (nil: as it is). `now`: the part is at
-- "now", so only the sliders touch it. The numbers put today's own colour of the job (a panel's 22160f, the gold ffd970,
-- the copper c98f4c ...) on the picked one and keep the others as far from it as they are today.
local FOLLOW = {}

function FOLLOW.panel(L, C, H, J, now)
	if now then
		return Logic.FromLCH(L * J.lt, C * J.st, H)
	end
	local pL, pC, pH = Logic.ToLCH(J.panel)
	return Logic.FromLCH(L * pL / 0.215, pC * math.sqrt(C / 0.024), pH)
end

function FOLLOW.glow(L, C, H, J, now)
	if now then
		return Logic.FromLCH(L * math.min(1.1, J.lt), C * J.st, H)
	end
	local _, pC, pH = Logic.ToLCH(J.panel)
	return Logic.FromLCH(L * (0.72 + 0.28 * J.glow), 0.15 * J.glow * math.min(1, 0.35 + pC * 26) * J.st,
		pC < 0.008 and 60 or pH)
end

function FOLLOW.rail(L, C, H, J, now)
	if now then
		return Logic.FromLCH(L, C * J.st, H)
	end
	local _, pC, pH = Logic.ToLCH(J.panel)
	return Logic.FromLCH(L, pC * 0.9, pH)
end

function FOLLOW.cream(L, C, H, J, now)
	return Logic.FromLCH(L, C * (now and 1 or J.warm) * math.min(1.1, J.st), H)
end

function FOLLOW.mute(L, C, H, J, now)
	local w = now and 1 or J.warm
	local _, _, pH = Logic.ToLCH(J.panel)
	return Logic.FromLCH(L, C * w * math.min(1.1, J.st), near(H, pH, w < 0.7 and 0.12 or 0))
end

-- The game's yellow and today's bright gold become the picked gold itself; a pressed or lit gold a step brighter.
function FOLLOW.gold(L, C, H, J, now)
	if now then
		return Logic.FromLCH(L, C * J.st, H)
	end
	local gL, gC, gH = Logic.ToLCH(J.gold)
	if L > 0.91 and C > 0.12 then
		return Logic.FromLCH(math.min(0.97, gL * 1.04), gC * 0.9, gH)
	elseif L > 0.8 and C > 0.12 and H > 82 and H < 97 then
		return J.gold
	end
	return Logic.FromLCH(L * (gL / 0.9) ^ 0.7, C * gC / 0.131, near(gH, gH + H - 90, 0.5))
end

-- The light under the pointer over the chain header: the gold, light, paler and a little warmer, never a brown.
function FOLLOW.lit(_, _, _, J)
	local gL, gC, gH = Logic.ToLCH(J.gold)
	return Logic.FromLCH(math.max(gL, 0.86), gC * 0.7, gC > 0.06 and gH - 14 or gH)
end

function FOLLOW.line(L, C, H, J, now)
	if now then
		return Logic.FromLCH(L * J.ed, C * J.st, H)
	end
	local lL, lC, lH = Logic.ToLCH(J.line)
	return Logic.FromLCH(L * lL / 0.8, C * lC / 0.105, lH)
end

-- Lines drawn as the frame's own metal: as bright against the picked colour as they are in the frame's grey art.
function FOLLOW.metal(L, C, H, J, now, c)
	if now then
		return Logic.FromLCH(L * J.ed, C * J.st, H)
	end
	local k = Logic.Grey(c) / 0.6
	return { math.min(1, J.line[1] * k), math.min(1, J.line[2] * k), math.min(1, J.line[3] * k) }
end

function FOLLOW.btn(L, C, H, J, now)
	if now then
		return Logic.FromLCH(L, C * J.st, H)
	end
	local _, bC, bH = Logic.ToLCH(J.btn)
	return Logic.FromLCH(L, C * bC / 0.124, bH)
end

function FOLLOW.ready(_, _, _, J)
	return J.ready
end

function FOLLOW.done(L, C, H, J, now)
	if now then
		return Logic.FromLCH(L, C * J.st, H)
	end
	local dL, dC, dH = Logic.ToLCH(J.done)
	if L > 0.6 then -- a done step's name: the look's own green, soft as it is
		return J.done
	end
	return Logic.FromLCH(math.min(0.93, L * dL / 0.73), C * dC / 0.193, near(dH, dH + H - 143, 0.4))
end

function FOLLOW.link(L, _, _, J, now)
	if now then
		return nil
	end
	if L < 0.42 then
		return J.link
	end
	local l, c, h = Logic.ToLCH(J.link) -- under the pointer: lighter and stronger
	return Logic.FromLCH(l + 0.1, c * 1.25, h)
end

function FOLLOW.heads(_, _, _, J)
	return J.heads
end

-- Which part a job's colours follow, and whether its sliders are all at rest (then "now" changes nothing at all).
local PART_OF = { panel = "panel", glow = "panel", rail = "panel", cream = "panel", mute = "panel", gold = "gold", lit = "gold",
	line = "line", metal = "line", btn = "btn", ready = "green", done = "green", link = "ink", heads = "ink" }

local function walk(base, fn)
	for job, names in pairs(JOBS) do
		for name in names:gmatch("%S+") do
			local a, b = name:match("^(%w+)%.(%w+)$")
			local c = a and base[a][b] or base[name]
			fn(job, name, c, a, b)
		end
	end
end

-- The names above, for the tests: { job = "...", ... }.
Logic.LOOK_JOBS = JOBS

-- What the picks make of the window's colours: { ["headTop"] = { r, g, b [, a] }, ["rowTitle.done"] = ..., ... }, from
-- `base`, the colours as Core/Colors.lua writes them. Alphas stay.
function Logic.LookColors(base, o)
	local J = Logic.LookJobs(o)
	local out = {}
	walk(base, function(job, name, c)
		local now = o[PART_OF[job]] == "now"
		local new
		if not (now and J.st == 1 and J.lt == 1 and J.ed == 1) then
			local L, C, H = Logic.ToLCH(c)
			new = FOLLOW[job](L, C, H, J, now, c)
		end
		out[name] = new and { new[1], new[2], new[3], c[4] } or c
	end)
	return out, J
end

----------------------------------------
-- The game's own art in the picked colours: tints for desaturated art (nil: the art as it is)
----------------------------------------
local function times(c, k)
	return { math.min(1, c[1] * k), math.min(1, c[2] * k), math.min(1, c[3] * k) }
end

-- The same held to 1 with its hue kept: a gold cut off in its red alone turns green (seen in game, 22 Dec 2026).
local function upTo(c, k)
	k = math.min(k, 1 / math.max(c[1], c[2], c[3], 1e-6))
	return { c[1] * k, c[2] * k, c[3] * k }
end

-- What a colour lacks of k times itself once held to 1: added over the art (ADD).
local function rest(c, k)
	return { math.min(1, math.max(0, c[1] * k - 1)), math.min(1, math.max(0, c[2] * k - 1)),
		math.min(1, math.max(0, c[3] * k - 1)) }
end

-- gold: the gold glyphs and beads; metal: the frame ({ under, over }: the metal and its gild, both grey art);
-- line: small art with a metal rim; stone: the title bar's rock ({ under, over }: over is flat); done: a done step's bead;
-- btn: { face, rim } for our own buttons (nil: Blizzard's red ones).
function Logic.LookArt(o, J)
	local art = {}
	local st, lt, ed = J.st, J.lt, J.ed
	local gold = o.gold == "now" or o.gold == "game"
	if not gold or st ~= 1 then
		art.gold = upTo(J.gold, 1 / 0.72)
	end
	if o.line ~= "now" or st ~= 1 or ed ~= 1 then
		-- the frame reads 0.6 bright on screen today, its gild counted in: the metal alone 1 / 1.34 of that
		local k = 1.34 / 0.6
		art.metal = { times(J.line, k), rest(J.line, k) }
		art.line = upTo(J.line, 1 / 0.6)
	end
	if o.panel ~= "now" or st ~= 1 or lt ~= 1 then
		local k = 1 / 0.098 -- the rock's own brightness
		local over = rest(J.panel, k)
		art.stone = { times(J.panel, k), { over[1] * 0.098, over[2] * 0.098, over[3] * 0.098 } }
	end
	if o.green ~= "now" or st ~= 1 then
		art.done = upTo(J.done, 0.8 / 0.44)
	end
	if o.btn ~= "now" or not gold or st ~= 1 then
		local face, g = J.btn, gold and hex("e4ba23") or J.gold
		if o.btn == "now" then -- the game's own red, its strength alone
			local L, C, H = Logic.ToLCH(hex("640403"))
			face = Logic.FromLCH(L, C * st, H)
		end
		local rim = {} -- the red buttons' metal: silver, a little of its gold and its red in it
		for i = 1, 3 do
			rim[i] = math.min(1, (0.58 + 0.117 * g[i] + 0.29 * face[i]) / 0.8)
		end
		art.btn = { face = face, rim = rim }
	end
	return art
end

----------------------------------------
-- Quest names (the "names" part): the game's difficulty colours, the same said softer, or only on the level
----------------------------------------
Logic.SOFT_TONES = { normal = hex("eccf87"), easy = hex("86bf78"), hard = hex("e2a067"), deadly = hex("e0705c"),
	grey = hex("99938a") }
Logic.NAME_CREAM = hex("e6dfcf")

-- Which difficulty one of the game's colours says.
function Logic.DifficultyTone(r, g, b)
	if math.abs(r - g) < 0.08 and math.abs(g - b) < 0.08 then
		return "grey"
	elseif g > r then
		return "easy"
	elseif g < 0.3 then
		return "deadly"
	elseif g < 0.66 then
		return "hard"
	end
	return "normal"
end

-- The colour as the picks say it: the game's own, or its softer tone.
function Logic.QuestTone(names, r, g, b)
	if names == nil or names == "game" then
		return r, g, b
	end
	local c = Logic.SOFT_TONES[Logic.DifficultyTone(r, g, b)]
	return c[1], c[2], c[3]
end
