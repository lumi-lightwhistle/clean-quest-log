-- Clean Quest Log: the chain's second lines as a setting has them go over into how the next one does (the user, 24 Dec 2026: "only the
-- thing that changes", docs/decisions/settings-feel.md): lines that come open between the steps, those that go close up, the steps under
-- them and the panel's foot moving along. All else holds still at full strength. A new choice on the way goes on from what is on the screen. Who asks for it: ns.Soften (UI/Frame/Blend.lua).
local _, ns = ...
local L = ns.Layout
local F = ns.F
local K = ns.DrawerKit

local PACE, KICK, NEAR = 0.85, 0.5, 0.004 -- as the rest of the log's (UI/Frame/Blend.lua)
local ROOM = 0.35 -- how far the steps are apart before a new line is seen, and when one that goes is gone: never on the next step's name

local run -- { from, to (plans), now (the one on the screen), lines }
local far -- how far along

----------------------------------------
-- Between two plans of the steps (ChainRender.lua)
----------------------------------------
-- The same steps under the same places, nothing folded or shut in in one and not in the other: the one can go over into the other.
local function alike(a, b)
	if not (a and b and a.chain == b.chain and a.box == b.box and a.folded == b.folded and #a.heads == #b.heads) then
		return false
	end
	for k in ipairs(a.chain.rows) do
		if (a.rows[k] == nil) ~= (b.rows[k] == nil) then
			return false
		end
	end
	return true
end

local function between(a, b, k)
	local mix = ns.Mix
	local p = { chain = b.chain, parts = b.parts, box = b.box, folded = b.folded, apart = b.apart, heads = {}, rows = {}, more = { n = b.more.n }, places = b.places, far = {}, need = mix(a.need, b.need, k),
		total = mix(a.total, b.total, k), high = b.high and mix(a.high or b.high, b.high, k), off = mix(a.off, b.off, k) }
	for i, h in ipairs(b.heads) do
		p.heads[i] = { part = h.part, y = mix(a.heads[i].y, h.y, k) }
	end
	for i, r in pairs(b.rows) do
		p.rows[i] = { y = mix(a.rows[i].y, r.y, k), h = mix(a.rows[i].h, r.h, k), two = r.two }
		p.far[i] = mix(a.far[i], b.far[i], k)
	end
	for i, m in pairs(b.more) do
		if i ~= "n" then
			p.more[i] = setmetatable({ y = mix(a.more[i].y, m.y, k), h = mix(a.more[i].h, m.h, k) }, { __index = m })
		end
	end
	return p
end

----------------------------------------
-- The second lines
----------------------------------------
-- What each step's say on the screen, how strong: { [row] = { { words, strength, r, g, b }, ... } }.
local function seen()
	local out = {}
	for k, row in ipairs(F.chainRows) do
		local t = {}
		for _, fs in ipairs(row:IsShown() and row.data and { row.sub, row.was } or {}) do
			if fs:IsShown() then
				t[#t + 1] = { fs:GetText(), fs:GetAlpha(), fs:GetTextColor() }
			end
		end
		out[k] = t
	end
	return out
end

-- From `was` (seen) to the lines as they are drawn now: { fs, a (its strength), to }.
local function lines(was)
	local out = {}
	for k, row in ipairs(F.chainRows) do
		local words, from, old = row:IsShown() and row.sub:IsShown() and row.sub:GetText() or nil, 0, nil
		for _, q in ipairs(was[k] or {}) do
			if q[1] == words then
				from = q[2]
			elseif not old or q[2] > old[2] then
				old = q
			end
		end
		if words and from < 1 then
			out[#out + 1] = { fs = row.sub, a = from, to = 1 }
		end
		if old and row:IsShown() and row.data then
			out[#out + 1] = { fs = K.OldLine(row, old), a = old[2], to = 0 }
		end
	end
	return out
end

local function showLines(k)
	for _, q in ipairs(run.lines) do
		local go = q.to == 1 and (k - ROOM) / (1 - ROOM) or k / (1 - ROOM)
		q.fs:SetAlpha(ns.Mix(q.a, q.to, ns.Clamp(go, 0, 1)))
	end
end

----------------------------------------
-- On its way
----------------------------------------
-- Over, before the steps are drawn: each has the one line it is drawn with, whole.
function K.EndBlend()
	local r = run
	if r then
		run = nil
		far:Go(1, true)
		for _, q in ipairs(r.lines) do
			q.fs:SetAlpha(1)
			q.fs:SetShown(q.to == 1)
		end
	end
	return r
end

-- All of it there, now.
function ns.LandSteps()
	local r = K.EndBlend()
	if r and F.drawerChain == r.to.chain and ns.DrawerIsOpen() then
		K.PlacePlan(r.to)
	end
end

local function draw()
	local k = far.x
	if not run then
		return
	elseif k == far.to and not far:Moving() or not F.drawer:IsVisible() then
		ns.LandSteps()
		return
	end
	run.now = between(run.from, run.to, k)
	K.PlacePlan(run.now, true)
	showLines(k)
end

-- redraw() draws the chain as the setting that changed has it.
function ns.BlendSteps(redraw)
	local from = F.drawer:IsVisible() and (run and run.now or F.chainPlan)
	K.DrawRest()
	local was = from and seen()
	redraw()
	local to = F.chainPlan
	if not from or not F.drawer:IsVisible() or from == to or not alike(from, to) then
		return
	end
	run = { from = from, to = to, now = from, lines = lines(was) }
	far = far or ns.Spring(0, draw, NEAR, PACE)
	far:Go(0, true)
	far:Go(1, false, KICK)
	draw()
end
