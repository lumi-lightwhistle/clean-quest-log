-- rest: the window open with nothing going on (rework stage 4). It must cost next to nothing: the docked map is looked at whole only every tenth
-- of a second, the log a little at a time, the party not at all out of a group. And whatever the game does to its map is still put right
-- in the very next frame, before anyone sees it, though the add-on had been at rest.
local function open(page)
	local w = T.FakeMap()
	w:SetFrameStrata("HIGH")
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ cdb = { selected = 3509, drawerWant = true } })
	if page then
		ns.OpenSwap(true)
	end
	ns.Show()
	w.deliver()
	w.deliver()
	WOW.Advance(2)
	T.eq(ns.MapDock.Stands(), "docked", "fixture")
	return ns, w
end

-- Counts calls to t[name] from now on.
local function counter(t, name)
	local n, real = { 0 }, t[name]
	t[name] = function(...)
		n[1] = n[1] + 1
		return real(...)
	end
	return n
end

T.test("the docked map at rest: looked at whole ten times a second, not each frame", function()
	local ns = open(true)
	local whole, stack, marks = counter(ns.MapDock, "Park"), counter(ns, "Stack"), counter(ns.MapMarks, "Sync")
	for _ = 1, 150 do -- (0.15 s)
		WOW.NextFrame()
	end
	T.ok(whole[1] >= 1 and whole[1] <= 2, "its place, in 150 frames: " .. whole[1])
	T.ok(stack[1] <= 2 and marks[1] <= 2, "the order of the windows, and our marks")
end)
-- a whole look each frame; none any more
T.catches("elseif now >= had.still and now < had.due then", "elseif false then")
T.catches("elseif now >= had.still and now < had.due then", "elseif now >= had.still then")

-- What the game does to its map by itself, and how it must stand a frame later.
local GAME = {
	moved = { function(w)
		w:ClearAllPoints()
		w:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, 0)
	end, function(ns, w)
		return select(2, w:GetPoint(1)) == ns.F.mmMap
	end },
	sized = { function(w)
		w:SetSize(400, 300)
	end, function(ns, w)
		return math.abs(w.ScrollContainer:GetWidth() - ns.F.mmMap:GetWidth()) < 0.01
	end },
	raised = { function(w)
		w:Raise()
	end, function(ns, w)
		return ns.Raised(ns.F.mmOver) > ns.Raised(w)
	end },
	toggle = { function(w)
		w.SidePanelToggle:Show()
	end, function(_, w)
		return not w.SidePanelToggle:IsShown()
	end },
	blackout = { function(w)
		w.BlackoutFrame:Show()
	end, function(_, w)
		return not w.BlackoutFrame:IsShown()
	end },
	panel = { function(w)
		w.questLogWidth = 330
		QuestMapFrame:Show()
	end, function(ns)
		return ns.MapDock.IsOff(QuestMapFrame)
	end },
	portrait = { function(w)
		QuestModelScene = CreateFrame("Frame", nil, w)
		QuestModelScene:SetPoint("TOPLEFT", w, "TOPRIGHT")
	end, function(ns)
		return ns.MapDock.IsOff(QuestModelScene)
	end },
	turned = { function(w)
		w.setMap(947)
	end, function(ns)
		return ns.F.mmPath.map == 947
	end },
}
for what, g in pairs(GAME) do
	T.test("the game does something to its map while all is at rest (" .. what .. "): put right in the next frame", function()
		local ns, w = open()
		g[1](w)
		T.ok(not g[2](ns, w), "fixture: the game did it")
		WOW.NextFrame()
		T.ok(g[2](ns, w), "put right")
		QuestModelScene = nil
	end)
end
T.catches('\tput("rel", rel)\n\tput("x", x)\n\tput("y", y)\n', "", "(moved)")
T.catches('\tput("width", width)\n\tput("height", height)\n', "", "(sized)")
T.catches('\tput("level", ns.Raised(w))\n', "", "(raised)")
T.catches('put("chrome", toggle and toggle:IsShown() or black and', 'put("chrome", black and', "(toggle)")
T.catches('put("chrome", toggle and toggle:IsShown() or black and black:IsShown())', 'put("chrome", toggle and toggle:IsShown())', "(blackout)")
T.catches('put("panel", p and p:IsShown() and (D.IsOff(p) and "off" or "on"))', 'put("panel", p and p:IsShown() and D.IsOff(p))', "(panel)")
T.catches('put("portrait", m and m:IsShown() and (D.IsOff(m) and "off" or "on"))', 'put("portrait", nil)', "(portrait)")

T.test("a fight that begins while all is at rest: the map is locked for us in the next frame", function()
	local ns, w = open()
	w.IsProtected = function()
		return true
	end
	WOW.EnterCombat()
	T.eq(ns.F.close:IsShown(), false, "fixture: the game's own close button over ours")
	WOW.NextFrame()
	T.eq(ns.F.close:IsShown(), true, "ours again under it")
end)
T.catches('\tput("fight", ns.InCombat())\n', "")

T.test("the log at rest: a little of it read at a time, all of it in five seconds", function()
	local ns = open()
	local reads = counter(C_QuestLog, "GetInfo")
	local most = 0
	for _ = 1, 50 do
		local before = reads[1]
		WOW.Advance(0.1)
		most = math.max(most, reads[1] - before)
	end
	T.ok(most <= math.ceil((#ns.M.log + 1) / 50), "entries read at once: " .. most)
	T.ok(reads[1] >= #ns.M.log, "all of them in five seconds: " .. reads[1])
end)
T.catches("Snap.Watch(I.WATCH_EVERY * 10)", "Snap.Watch(1)")

-- What can be another in the log with no event said.
local QUIET = {
	title = function()
		for _, e in ipairs(WOW.log) do
			if e.header then
				e.header = "Elsewhere"
				return
			end
		end
	end,
	level = function()
		WOW.player.level = WOW.player.level + 1
	end,
	xp = function()
		WOW.player.xp = WOW.player.xp + 5
	end,
	gone = function(ns)
		WOW.RemoveQuest(ns.M.quests[#ns.M.quests].id, true)
	end,
}
for what, change in pairs(QUIET) do
	T.test("a change of the log no event told of (" .. what .. "): the model has it within five seconds", function()
		local ns = open()
		local before = ns.Snapshot.Build()
		change(ns)
		local now = ns.Snapshot.Build()
		T.ok(not ns.Snapshot.Same(before, now), "fixture: another log")
		WOW.Advance(ns.Input.WATCH_EVERY + 0.1)
		for _, k in ipairs({ "zones", "count" }) do
			T.same(ns.M[k], now[k], k)
		end
		T.eq(ns.M.player.level, now.player.level)
		T.eq(ns.M.player.xp, now.player.xp)
	end)
end
T.catches("return (info and info.title or false) == was", "return true", "(title)")
T.catches("\t\t\tand pl.level == M.player.level and pl.xp == M.player.xp and pl.max == M.player.max\n", "", "(xp)")

T.test("out of a group nobody is asked about the chain's steps", function()
	local ns = open(true)
	T.ok(ns.DrawerIsOpen(), "fixture: a chain shows")
	local asked = counter(ns.Party, "Who")
	WOW.Advance(3)
	T.eq(asked[1], 0)
end)
T.catches("\tif not ns.Party.InGroup() then\n\t\treturn on, \"\"\n\tend\n", "")
