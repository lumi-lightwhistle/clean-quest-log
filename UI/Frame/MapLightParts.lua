-- Clean Quest Log: the parts of the map highlight (UI/Frame/MapLight.lua, MapSmall.lua, MapBack.lua; round 44 part 5, 22 Dec
-- 2026, docs/decisions/map-light.md): the fade, a person's mark with its ring, the words in the game's own tooltip box.
-- Makes ns.MapLight.
local _, ns = ...
local L = ns.Layout
local C = ns.C

local Li = {} -- MapLight.lua: peek (what the pointer is on), lit, small (what shows); MapGo.lua: go (the clicked place)
ns.MapLight = Li

----------------------------------------
-- The fade: a frame to a strength (0 none, 1 whole), `secs` for the whole way, from where it stands
----------------------------------------
local goal, secs, driver = {}, {}, nil -- by frame, while it fades: where to, how long

local function fade(_, el)
	for f, to in pairs(goal) do
		local a, d = f:GetAlpha(), el / secs[f]
		a = a < to and math.min(to, a + d) or math.max(to, a - d)
		f:SetAlpha(a)
		if a == to then
			goal[f] = nil
			f:SetShown(to > 0)
		end
	end
	if next(goal) == nil then
		driver:SetScript("OnUpdate", nil)
	end
end

-- Lets frame f show, or hides it, at once.
function Li.Show(f, on)
	goal[f] = nil
	f:SetAlpha(on and 1 or 0)
	f:SetShown(on)
end

local run = ns.Guard("map light", fade, function()
	for f, to in pairs(goal) do
		Li.Show(f, to > 0) -- an error: where each was going, at once (ST1)
	end
end)

function Li.Fade(f, to, s)
	local off = math.abs((f:IsShown() and f:GetAlpha() or 0) - to)
	if goal[f] == to or not goal[f] and (off == 0 or to > 0 and off < 0.004) then -- (the client rounds an alpha)
		return
	end
	if not f:IsShown() then
		f:SetAlpha(0)
		f:Show()
	end
	goal[f], secs[f] = to, s
	driver = driver or CreateFrame("Frame")
	driver:SetScript("OnUpdate", run)
end

----------------------------------------
-- A person's mark: Questie's own icon, larger, and a ring round it
----------------------------------------
-- The icon by what they are: "ready" (your quest can be handed in), "not" (it can't yet: grey), "giver" (a step's).
local ICON = { ready = "complete", ["not"] = "incomplete", giver = "giver" }
local FALL = { ready = "UI-QuestIcon-TurnIn-Normal", ["not"] = "UI-QuestIcon-TurnIn-Normal", giver = "QuestNormal" }

local Mark = {}
Mark.__index = Mark

-- On frame f, its sizes S (`mark`, `glow`, `ring`: the ring's square at rest).
function Li.MakeMark(f, S)
	local m = setmetatable({ f = f, S = S }, Mark)
	m.ring = f:CreateTexture(nil, "BACKGROUND")
	ns.Media(m.ring, "MapRing")
	m.glow = f:CreateTexture(nil, "BACKGROUND", nil, 1)
	ns.Atlas(m.glow, "UI-QuestPoi-OuterGlow")
	m.glow:SetBlendMode("ADD")
	m.glow:SetVertexColor(C.mapMarkGlow[1], C.mapMarkGlow[2], C.mapMarkGlow[3], C.mapMarkGlow[4])
	m.shade = f:CreateTexture(nil, "ARTWORK", nil, 0) -- the icon's own shape in black, a little down
	m.shade:SetVertexColor(0, 0, 0, L.mm.light.shadowA)
	m.icon = f:CreateTexture(nil, "ARTWORK", nil, 1)
	m.ring:SetSize(S.ring, S.ring)
	m.glow:SetSize(S.glow, S.glow)
	m.icon:SetSize(S.mark, S.mark)
	m.shade:SetSize(S.mark, S.mark)
	return m
end

function Mark:Place(x, y)
	for _, t in ipairs({ self.ring, self.glow, self.icon }) do
		t:SetPoint("CENTER", self.f, "TOPLEFT", x, -y)
	end
	self.shade:SetPoint("CENTER", self.f, "TOPLEFT", x, -y - L.mm.light.shadow)
end

-- Shows it as `look` (ICON's), or hides it (nil); its ring and, once ready, the glow behind it, or the icon alone.
function Mark:Set(look, ring, glow)
	for _, t in ipairs({ self.shade, self.icon }) do
		t:SetShown(look ~= nil)
	end
	self.ring:SetShown(look ~= nil and ring)
	self.glow:SetShown(look == "ready" and glow)
	if not look then
		return
	end
	local file = ns.Questie.KindIcon(ICON[look])
	for _, t in ipairs({ self.icon, self.shade }) do
		if file then
			t:SetTexture(file)
			t:SetTexCoord(0, 1, 0, 1)
		else
			ns.Atlas(t, FALL[look])
		end
		t:SetDesaturated(look ~= "ready")
	end
	local c = look == "ready" and C.mapRing or C.mapRingNot
	self.ring:SetDesaturated(look ~= "ready") -- its glow is a warmer white
	self.ring:SetVertexColor(c[1], c[2], c[3])
	self.ring:SetAlpha(c[4] * L.mm.light.ring.a)
end

-- The ring once: in from wide, bright, then at rest round the mark.
function Mark:Play()
	local R = L.mm.light.ring
	local g = self.anim
	if not g then
		g = self.ring:CreateAnimationGroup()
		self.anim = g
		local sc = g:CreateAnimation("Scale")
		sc:SetScaleFrom(R.from, R.from)
		sc:SetScaleTo(1, 1)
		sc:SetDuration(R.secs)
		sc:SetSmoothing("OUT")
		for _, a in ipairs({ { 0, 1, 0, 0.4 }, { 1, R.a, 0.4, 0.6 } }) do -- from, to, its start and length of `secs`
			local al = g:CreateAnimation("Alpha")
			al:SetFromAlpha(a[1])
			al:SetToAlpha(a[2])
			al:SetStartDelay(a[3] * R.secs)
			al:SetDuration(a[4] * R.secs)
		end
	end
	g:Stop()
	g:Play()
end

function Mark:Stop()
	if self.anim then
		self.anim:Stop()
	end
end

----------------------------------------
-- The game's own tooltip box, and words in it
----------------------------------------
-- A frame that looks as the game's tooltips do (TooltipBackdropTemplate), taking no mouse; b.on: the frame over its
-- ground its words are on.
function Li.Box(parent)
	local ok, b = pcall(CreateFrame, "Frame", nil, parent, "TooltipBackdropTemplate")
	if not ok then
		b = CreateFrame("Frame", nil, parent)
	end
	b:EnableMouse(false)
	b.on = CreateFrame("Frame", nil, b)
	b.on:EnableMouse(false)
	b.on:SetAllPoints(b)
	b.on.raise = 2 -- over the ground's own frame (ns.SetTreeLevel)
	b.on:SetFrameLevel(b:GetFrameLevel() + 2)
	return b
end

local function words(b, key, size, c)
	local fs = b[key]
	if not fs then
		fs = ns.Text(b.on, size)
		b[key] = fs
	end
	fs:SetTextColor(c[1], c[2], c[3])
	return fs
end

-- A line of text in box b at y, `s` nil: none; returns the y under it and how wide it is.
function Li.Line(b, key, s, size, h, c, y)
	local fs = words(b, key, size, c)
	fs:SetShown(s ~= nil)
	if not s then
		return y, 0
	end
	fs:SetText(s)
	fs:SetPoint("CENTER", b, "TOP", 0, -(y + h / 2))
	return y + h, fs:GetStringWidth()
end

-- The label's words for place p (MapLight.lua): its name, where, how far the quest is. Sizes the box; returns its width
-- and height.
function Li.FillLabel(b, p)
	local A = L.mm.light.label
	local y, w1, w2, w3 = A.padTop, nil, nil, nil
	y, w1 = Li.Line(b, "title", p.title, A.title, A.titleH, p.look == "not" and C.mapLabel.titleNot or C.mapLabel.title, y)
	y, w2 = Li.Line(b, "line", p.line, A.line, A.lineH, C.mapLabel.line, y)
	y, w3 = Li.Line(b, "note", p.note, A.line, A.lineH, C.note[p.kind or "not"], p.note and y + A.note or y)
	local w, h = math.max(w1, w2, w3) + 2 * A.padX, y + A.padFoot
	b:SetSize(w, h)
	return w, h
end
