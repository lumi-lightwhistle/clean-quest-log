-- spoken: Read aloud (PLAN.md 4.6): Spoken's round Play button beside the title, shown only when Spoken is loaded and
-- has audio for the quest, at the mock's box with the title 8 + 14.4 narrower; bound through
-- VoiceOver.QuestOverlayUI:BindPlayButton as CQT does; the mock's tooltip and toast; Spoken missing or failing.
local B = dofile(CQL_ROOT .. "/tests/fixtures/boxes.lua")
local D = B.states.default.boxes
local TOL = 0.05

-- The mock's page text: its left and width (Map mode's page is narrower: Layout ps.contentW).
local MOCK_X, MOCK_W = D["div#ps>div.ph:0"].x, 380.53

-- A page region's box in the mock's window units (the page moved up under its header in build 1: y is measured back
-- from where the mock's page starts; Map mode puts the page in its panel: x is measured back from the page text's
-- right edge, where the Play button sits).
local function box(ns, region)
	local wl, wt = WOW.AbsRect(ns.frame)
	local l, t, r, b = WOW.AbsRect(region)
	local P = ns.Layout.ps
	local dx = (P.x + P.padL + P.contentW) - (MOCK_X + MOCK_W)
	-- the page's top pad was the mock's 13 (the page review's "Compact" made it L.ps.padT)
	-- and a chain's header stands over it (round 44 part 2)
	local bar = ns.F.pageBar or 0
	local up = P.padT - 13 + (bar > 0 and bar + ns.Layout.chainBar.padT - P.padT or 0)
	return { x = l - wl - dx, y = wt - t - (P.y - D["div#ps"].y) - up, w = r - l, h = t - b }
end

-- The page text's full width (Map mode's).
local function fullW(ns)
	return ns.Layout.ps.contentW
end

-- A stand-in for Spoken and Spoken_Quests' overlay: a queue of quest lines; the bound click plays or stops.
local function fakeSpoken(opts)
	opts = opts or {}
	local log = { binds = {}, plays = 0, made = 0 }
	local queue = {}
	local ui = {}
	function ui:ShowsTrackerButton(id)
		return not (opts.silent and opts.silent[id])
	end
	function ui:BindPlayButton(b, id, title, origin)
		if opts.bindFails then
			error("bind failed")
		end
		log.binds[#log.binds + 1] = { id = id, title = title, origin = origin }
		b:SetScript("OnClick", function(self)
			if opts.clickFails then
				error("play failed")
			end
			if queue[id] then
				queue[id] = nil
			else
				queue[id] = true
				self.soundData = { questID = id }
				log.plays = log.plays + 1
			end
		end)
		b:SetScript("OnEnter", function()
			log.spokenTip = true
		end)
	end
	function ui:StateOf(id)
		return queue[id] and "stop" or "play"
	end
	function ui:SetPlayButtonState()
		log.states = (log.states or 0) + 1
	end
	ui.FollowQueue = function() end
	VoiceOver = { QuestOverlayUI = ui }
	Spoken = { CreateRoundButton = function(_, parent, kind)
		if opts.createFails then
			error("no button")
		end
		log.kind = kind
		log.made = log.made + 1
		local b = CreateFrame("Button", nil, parent)
		b:SetSize(12, 12)
		return b
	end }
	return log
end

local function open(sel, opts)
	T.MockLog()
	T.FakeQuestie()
	local log = opts ~= false and fakeSpoken(opts) or nil
	local ns = T.Load({ cdb = { selected = sel or 6184 } })
	ns.Show()
	return ns, log
end

T.test("Spoken absent: no button, the title the page's full width", function()
	local ns = open(6184, false)
	T.ok(not ns.F.pageBlocks.play, "no button")
	T.near(box(ns, ns.F.pageBlocks.title).w, fullW(ns), TOL, "title width")
	T.eq(ns.SpokenShows(6184), false)
end)

T.test("Spoken with audio: Play at the mock's box, the title 22.4 narrower, bound to the quest", function()
	local ns, log = open(6184)
	local b = ns.F.pageBlocks.play
	T.ok(b and b:IsShown(), "button shown")
	local m = D["div#ps>div.ph:0>i.play"]
	local g = box(ns, b)
	for _, f in ipairs({ "x", "y", "w", "h" }) do
		T.near(g[f], m[f], TOL, "play." .. f)
	end
	T.near(box(ns, ns.F.pageBlocks.title).w, D["div#ps>div.ph:0>h2"].w - (MOCK_W - fullW(ns)), TOL,
		"title width beside it")
	T.eq(log.kind, "play", "Spoken's round Play button")
	local last = log.binds[#log.binds]
	T.same(last, { id = 6184, title = "Flint Shadowmore", origin = "Clean Quest Log's page" })
	T.ok(log.states and log.states > 0, "its state drawn")
	T.eq(b:GetFrameLevel(), ns.F.pageContent:GetFrameLevel() + 1, "a level above the page text's frame")
end)

T.test("no audio for this quest: hidden, the title full width", function()
	local ns = open(6184, { silent = { [6184] = true } })
	local b = ns.F.pageBlocks.play
	T.ok(not (b and b:IsShown()), "hidden")
	T.near(box(ns, ns.F.pageBlocks.title).w, fullW(ns), TOL)
end)

T.test("a click plays (toast) and a second stops (no toast); the mock's tooltip", function()
	local ns, log = open(6184)
	local b = ns.F.pageBlocks.play
	b:Click()
	T.eq(log.plays, 1)
	T.eq(ns.lastToast, "Reading the quest text aloud")
	ns.lastToast = nil
	b:Click()
	T.eq(log.plays, 1)
	T.eq(ns.lastToast, nil, "stopping toasts nothing")
	b:GetScript("OnEnter")(b)
	T.eq(WOW.tooltip.lines[1].text, "Read aloud")
	T.eq(WOW.tooltip.lines[2].text, "Plays the quest text")
	T.eq(log.spokenTip, nil, "the mock's tooltip, not Spoken's")
	-- a rebuild rebinds without stacking clicks
	ns.RenderAll()
	b:Click()
	T.eq(log.plays, 2, "one play per click after a rebind")
end)

T.test("a new quest rebinds the same button and drops the old line", function()
	local ns, log = open(6184)
	local b = ns.F.pageBlocks.play
	b:Click()
	T.ok(b.soundData, "a line held")
	ns.SelectQuest(3509)
	T.eq(ns.F.pageBlocks.play, b, "the same button")
	T.eq(log.made, 1)
	T.eq(log.binds[#log.binds].id, 3509)
	T.eq(b.soundData, nil)
	T.eq(b.questID, 3509)
end)

T.test("Spoken failing: no button, the page renders", function()
	local ns = open(6184, { createFails = true })
	T.eq(ns.F.pageBlocks.play, false)
	T.near(box(ns, ns.F.pageBlocks.title).w, fullW(ns), TOL)
	local ns2 = open(6184, { bindFails = true })
	local b = ns2.F.pageBlocks.play
	T.ok(not (b and b:IsShown()), "hidden when binding fails")
	T.near(box(ns2, ns2.F.pageBlocks.title).w, fullW(ns2), TOL)
end)

T.test("Spoken's click failing: no Lua error from our button, no toast", function()
	local ns = open(6184, { clickFails = true })
	local b = ns.F.pageBlocks.play
	T.ok(b and b:IsShown(), "the button is there")
	local ok, err = pcall(b.Click, b)
	T.ok(ok, "the click raised: " .. tostring(err))
	T.eq(ns.lastToast, nil)
end)
