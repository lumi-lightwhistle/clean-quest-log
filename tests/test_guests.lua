-- guests: what other add-ons hang on the game's map (UI/Map/MapGuests.lua): a frame that would cover our window is out of the way while the map is
-- docked, whoever made it, and back as it was after; what stays inside the map isn't touched.
T.Borrow("test_redirect.lua")

-- Leatrix Maps' simple map frame, as its 1.60.48 lays it out: a title bar and a black backdrop hung on the map, as wide as the map and the
-- game's quest panel, a footer under it with the game's own coordinates in it; laid out again when the map shows and the panel comes or goes.
local function leatrix(w, p, by)
	local s = w.ScrollContainer
	s:ClearAllPoints()
	s:SetPoint("TOPLEFT", w.TitleCanvasSpacerFrame, "BOTTOMLEFT", 0, 0)
	s:SetPoint("BOTTOMLEFT", w, "BOTTOMLEFT", 2, 2)
	s:SetPoint("RIGHT", w.TitleCanvasSpacerFrame, "RIGHT", 0, 0)
	local X = { title = CreateFrame("Frame", nil, w), back = CreateFrame("Frame", nil, w), foot = CreateFrame("Frame", nil, w) }
	for _, f in pairs(X) do
		WOW.madeBy[f] = by
	end
	X.title:SetHeight(22)
	X.title:SetFrameStrata("HIGH")
	X.title:SetFrameLevel(w:GetFrameLevel() + 2000)
	X.foot:SetHeight(20)
	X.coords = CreateFrame("Frame", nil, w)
	X.coords:SetSize(100, 15)
	function X.lay()
		local q = p:IsShown() and w.questLogWidth or 0
		X.title:ClearAllPoints()
		X.title:SetPoint("BOTTOMLEFT", s, "TOPLEFT", 0, 0)
		X.title:SetPoint("BOTTOMRIGHT", s, "TOPRIGHT", q, 0)
		X.foot:ClearAllPoints()
		X.foot:SetPoint("TOPLEFT", s, "BOTTOMLEFT", 0, 0)
		X.foot:SetPoint("TOPRIGHT", s, "BOTTOMRIGHT", q, 0)
		X.back:ClearAllPoints()
		X.back:SetPoint("TOPLEFT", X.title, "TOPLEFT", -1, 1)
		X.back:SetPoint("BOTTOMRIGHT", X.foot, "BOTTOMRIGHT", 1, -1)
		X.coords:SetParent(X.foot)
		X.coords:ClearAllPoints()
		X.coords:SetPoint("TOPLEFT", s, "BOTTOMLEFT", 40, -2)
	end
	local function lay()
		X.lay()
	end
	w:HookScript("OnShow", lay)
	p:HookScript("OnShow", lay)
	p:HookScript("OnHide", lay)
	X.lay()
	return X
end

local function game(by, opts)
	local w, p = REDIRECT.game()
	WOW.cvars.questLogOpen = "0"
	T.MockLog()
	QuestScrollFrame = CreateFrame("ScrollFrame", nil, p)
	opts = opts or {}
	opts.cdb = { selected = 6184 }
	local ns = T.Load(opts)
	return ns, w, p, leatrix(w, p, by)
end

-- Whether a frame lies over our window beside the map; anywhere: whether it is seen at all.
local function seen(ns, f, anywhere)
	return f:IsVisible() and f:GetAlpha() > 0 and not ns.MapDock.IsOff(f) and (anywhere or ns.MapDock.Covers(f))
end

local function frames(n)
	WOW.now = WOW.now + ((n or 0) > 9 and 1 or 0)
	for _ = 1, n or 4 do
		WOW.NextFrame()
	end
end

-- Where a frame is and how deep: as its add-on has it.
local function stands(f, w)
	local out = { tostring(f:GetParent()), f:GetAlpha(), f:GetFrameStrata(), f:GetFrameLevel() - w:GetFrameLevel(), tostring(f:IsShown()) }
	for i = 1, f:GetNumPoints() do
		local p, rel, to, x, y = f:GetPoint(i)
		out[#out + 1] = ("%s %s %s %.1f %.1f"):format(p, tostring(rel), to, x, y)
	end
	return table.concat(out, ", ")
end

for _, by in ipairs({ "Leatrix_Maps", "SomebodysMap", "" }) do
	T.test("a frame round the map (" .. (by ~= "" and by or "nobody can say whose") .. ") never covers our list, and is back for the game's own map", function()
		local ns, w, p, X = game(by)
		local function clear(what)
			frames()
			T.ok(ns.frame:IsShown(), "fixture: our window, " .. what)
			for name, f in pairs({ title = X.title, back = X.back, foot = X.foot }) do
				T.ok(not seen(ns, f), what .. ": " .. name .. " out of the way")
			end
			T.ok(X.coords:IsVisible(), what .. ": the game's coordinates still seen")
			T.ok(X.coords:GetBottom() >= w.ScrollContainer:GetBottom(), what .. ": inside the map, at its foot")
		end
		ns.Show()
		clear("opened with L")
		ns.Hide()
		WOW.now = WOW.now + 1
		QuestMapFrame_OpenToQuestDetails(4866)
		clear("a tracker's click")
		p:Hide()
		clear("the game's quest panel shut, its add-on laying it out anew")
		p:Show()
		ns.Hide()
		frames()
		w:Show()
		X.lay()
		local want = {}
		for name, f in pairs(X) do
			want[name] = type(f) == "table" and stands(f, w) or nil
		end
		w:Hide()
		ns.Show()
		clear("opened again")
		ns.MapDock.HandOver()
		frames()
		T.ok(w:IsShown(), "fixture: the game's map alone")
		for name, was in pairs(want) do
			T.ok(seen(ns, X[name], true), name .. " seen again")
			T.eq(stands(X[name], w), was, name .. " as its add-on had it")
		end
	end)
end
T.catches("ns.Locked(f)) and f:IsVisible() and D.Covers(f) then", "ns.Locked(f)) and false then", "(Leatrix_Maps)")
T.catches("part:SetPoint(at, w.ScrollContainer, at, x, UP)", "part:SetPoint(p, w.ScrollContainer, at, x, UP)", "(Leatrix_Maps)")
T.catches("was.parent:GetFrameLevel() + was.level", "was.level", "(Leatrix_Maps)")

-- One more frame of an add-on's, w x h, its top left x, y from the map's.
local function hang(on, w, x, y, width, height, kind)
	local f = CreateFrame(kind or "Frame", nil, on)
	WOW.madeBy[f] = "SomebodysMap"
	f:SetSize(width, height)
	f:SetPoint("TOPLEFT", w.ScrollContainer, "TOPLEFT", x, y)
	return f
end

T.test("left alone: what stays inside the map, a panel beside our window, the game's own; what covers us is found however late it comes", function()
	local ns, w = game("Leatrix_Maps")
	ns.Show()
	frames()
	local mw, mh = w.ScrollContainer:GetWidth(), w.ScrollContainer:GetHeight()
	local kept = {
		["over the whole map"] = hang(w, w, 0, 0, mw, mh),
		["a button at the map's corner"] = hang(w, w, 4, -4, 32, 32, "Button"),
		["an icon a little past its edge"] = hang(w.ScrollContainer, w, -5, -40, 32, 32),
		["a panel left of our window"] = hang(w, w, -360, 0, 352, mh),
	}
	local gone = {
		["over the list"] = hang(w.ScrollContainer, w, mw - 20, 0, 300, mh),
		["over the bar above the map"] = hang(w, w, 0, 20, mw, 20),
	}
	frames(40)
	for what, f in pairs(kept) do
		T.ok(seen(ns, f, true) and select(2, f:GetPoint(1)) == w.ScrollContainer, what .. ": left alone")
	end
	for what, f in pairs(gone) do
		T.ok(not seen(ns, f, true), what .. ": out of the way")
	end
	T.ok(w.NavBar:GetParent() == w and w.ScrollContainer:IsVisible(), "the game's own parts")
	local late = hang(w.ScrollContainer, w, mw - 20, 0, 300, mh)
	frames(40)
	T.ok(not seen(ns, late, true), "one more, later")
end)
T.catches('n = n + holder:GetNumChildren()', "n = n")
T.catches("across > math.min(REACH * s, w * fs / 4)", "across > 0")
T.catches("along > math.min(REACH * s, h * fs / 4)", "false")

T.test("Settings > Map: their frames back while the switch is off, away again as it is turned on", function()
	local ns, w, p, X = game("Leatrix_Maps")
	ns.Show()
	frames()
	T.ok(not seen(ns, X.back, true))
	ns.KeepSettings({ hideFrames = false })
	frames(40)
	T.ok(seen(ns, X.back) and seen(ns, X.title), "off: as their add-on has them")
	T.ok(X.coords:GetParent() == X.foot, "the coordinates with them")
	ns.KeepSettings({ hideFrames = true })
	T.ok(not seen(ns, X.back, true) and not seen(ns, X.title, true), "on: at once")
end)
T.catches("\t\tframesBack(g)\n\tend\n\tD.FillTray", "\tend\n\tD.FillTray")

T.test("a frame its add-on takes elsewhere meanwhile stays there; one it moves again goes back to the new place", function()
	local ns, w, p, X = game("Leatrix_Maps")
	ns.Show()
	frames()
	X.back:SetParent(UIParent)
	X.title:ClearAllPoints()
	X.title:SetPoint("BOTTOMLEFT", w.ScrollContainer, "TOPLEFT", 7, 3)
	frames(40)
	T.ok(not seen(ns, X.title, true), "moved again: out of the way again")
	T.ok(seen(ns, X.back, true), "taken elsewhere: seen there at once")
	function X.lay() end -- (it says nothing more)
	ns.MapDock.HandOver()
	frames()
	T.ok(X.back:GetParent() == UIParent and seen(ns, X.back, true), "where its add-on took it")
	local _, rel, _, x, y = X.title:GetPoint(1)
	T.ok(rel == w.ScrollContainer and x == 7 and y == 3, "the new place")
end)
T.catches("\t\tfollow(g.away)\n", "\n")
T.catches("\t\t\t\taway[f] = nil\n\t\t\t\tback(f, was)\n", "\n")

T.test("a menu or a dialog of theirs over our list is left alone; a frame placed anew where it covers us no more is seen again", function()
	local ns, w = game("Leatrix_Maps")
	ns.Show()
	frames()
	local mw = w.ScrollContainer:GetWidth()
	for _, strata in ipairs({ "DIALOG", "FULLSCREEN_DIALOG", "TOOLTIP" }) do
		local menu = hang(w, w, mw - 40, -60, 196, 96)
		menu:SetFrameStrata(strata)
		frames(40)
		T.ok(seen(ns, menu), strata .. ": over our list, as its add-on opened it")
	end
	local list = hang(w, w, mw - 40, -60, 196, 96)
	list:SetAlpha(0.8)
	frames(40)
	T.ok(not seen(ns, list, true), "a frame that is none of those: away")
	list:ClearAllPoints()
	list:SetPoint("TOPLEFT", w.ScrollContainer, "TOPLEFT", 60, -60)
	frames(40)
	T.ok(seen(ns, list, true) and list:GetAlpha() == 0.8, "in the middle of the map: there, as clear as it was")
	local _, rel, _, x, y = list:GetPoint(1)
	T.ok(rel == w.ScrollContainer and x == 60 and y == -60, "where its add-on put it")
end)
T.catches("POPS[f:GetFrameStrata()] or ", "")
T.catches("or not D.IsOff(f) then\n\t\t\t\taway[f] = nil", "then\n\t\t\t\taway[f] = nil")
T.catches("not D.IsOff(f) then\n\t\t\t\taway[f] = nil\n\t\t\t\tback(f, was)", "not D.IsOff(f) then\n\t\t\t\twas.points = D.Points(f)\n\t\t\t\toff(f)")

T.test("the switch turned off in a fight, the map locked: nothing the game refuses, all back as the fight ends", function()
	local ns, w, p, X = game("Leatrix_Maps")
	ns.Show()
	frames()
	w.IsProtected = function()
		return true
	end
	WOW.EnterCombat()
	ns.KeepSettings({ hideFrames = false })
	frames(40)
	T.ok(not seen(ns, X.back, true), "left as it is")
	WOW.LeaveCombat()
	frames(40)
	T.ok(seen(ns, X.back) and X.coords:GetParent() == X.foot, "back")
end)
T.catches("next(g.lent)) and not ns.Locked(w) then", "next(g.lent)) then")

T.test("one of theirs that fails on its way back leaves the others to come back: frames and buttons", function()
	T.ExpectErrors()
	local ns, w, p, X = game("Leatrix_Maps")
	local bs = {}
	for i = 1, 4 do
		bs[i] = hang(w, w, 60 + 30 * i, 24, 22, 22, "Button")
	end
	ns.Show()
	frames(40)
	T.eq(bs[1]:GetParent(), ns.F.guestTray, "fixture")
	local function breaks()
		error("its add-on's own")
	end
	bs[2].SetPoint, X.back.SetPoint = breaks, breaks
	ns.MapDock.HandOver()
	frames()
	for _, i in ipairs({ 1, 3, 4 }) do
		T.ok(bs[i]:GetParent() == w and bs[i]:IsVisible(), "button " .. i)
	end
	T.ok(seen(ns, X.title, true) and X.coords:GetParent() == X.foot, "the title bar and the coordinates")
	T.eq(ns.MapDock.Stands(), "away")
end)
T.catches('ns.Try("map guests", D.BackWhence, h.f, h.was)', "D.BackWhence(h.f, h.was)")

T.test("what its title bar takes from the game stays ours: the filter button, the maximise button, the panel's search box", function()
	local ns, w, p, X = game("Leatrix_Maps")
	local filter = CreateFrame("Button", nil, w)
	filter:SetSize(32, 32)
	filter:SetPoint("LEFT", w.NavBar, "RIGHT", 10, -2)
	w.WorldMapTrackingOptionsButton = filter
	local search = CreateFrame("Frame", nil, QuestScrollFrame)
	search:SetSize(200, 17)
	search:SetPoint("TOPLEFT", p, "TOPLEFT", 0, 0)
	ns.Show()
	QuestMapFrame_OpenToQuestDetails(4866)
	frames()
	local arrow = ns.F.arrow
	T.ok(arrow and select(2, arrow:GetPoint(1)) == ns.F.maxBtn, "fixture: the arrow lent")
	filter:ClearAllPoints()
	filter:SetPoint("TOPRIGHT", w.ScrollContainer, "TOPRIGHT", -4, -2)
	arrow:ClearAllPoints()
	arrow:SetPoint("RIGHT", w, "TOPRIGHT", -20, -8)
	search:ClearAllPoints()
	search:SetPoint("TOPLEFT", w.ScrollContainer, "TOPRIGHT", 10, 20)
	frames(40)
	T.eq(select(2, filter:GetPoint(1)), ns.F.mmFilterSlot, "the filter button in our band")
	T.eq(select(2, arrow:GetPoint(1)), ns.F.maxBtn, "the maximise button in our title bar")
	T.ok(ns.MapDock.IsOff(search), "the search box with the rest of the game's panel")
	ns.MapDock.HandOver()
	frames()
	T.eq(select(2, arrow:GetPoint(1)), w, "after: where its add-on had put them")
	T.eq(select(2, search:GetPoint(1)), w.ScrollContainer)
end)
T.catches("D.FilterGone(w) or w:GetNumPoints()", "w:GetNumPoints()")
T.catches("\t\tD.KeepArrow()\n", "\n")
T.catches("\t\tparkStrays(p)\n", "\n")

----------------------------------------
-- Their buttons on our title bar: the tray (UI/Map/MapTray.lua)
----------------------------------------
-- Leatrix Maps' two buttons over the map, the second placed by the first, with its word beside it.
local function buttons(w, by)
	local b = {}
	b.disc = hang(w.ScrollContainer, w, 300, 24, 22, 22, "Button")
	b.terrain = CreateFrame("Button", nil, w.ScrollContainer)
	b.terrain:SetSize(22, 22)
	b.terrain:SetPoint("RIGHT", b.disc, "LEFT", -6, 0)
	b.word = b.terrain:CreateFontString()
	b.word:SetFont("Fonts\\FRIZQT__.TTF", 10, "")
	b.word:SetText("Zone map")
	b.word:SetPoint("RIGHT", b.terrain, "LEFT", -8, 0)
	for _, f in ipairs({ b.disc, b.terrain }) do
		f:SetFrameLevel(w:GetFrameLevel() + 2005)
		WOW.madeBy[f] = by
	end
	return b
end

T.test("other add-ons' buttons on our title bar: in the tray behind one button of ours, their own, and back as they were", function()
	WOW.addonMeta.Leatrix_Maps = { Title = "|cffff0000Leatrix Maps|r" }
	local ns, w = game("Leatrix_Maps")
	local F = ns.F
	local b = buttons(w, "Leatrix_Maps")
	local onMap = hang(w.ScrollContainer, w, 4, -4, 32, 32, "Button")
	local was = { stands(b.disc, w), stands(b.terrain, w), stands(onMap, w) }
	local clicks = 0
	b.disc:SetScript("OnClick", function()
		clicks = clicks + 1
	end)
	ns.Show()
	frames(40)
	T.ok(F.guestBtn:IsVisible(), "our button")
	T.ok(F.guestBtn:GetRight() < F.cog:GetLeft(), "before the cog")
	T.ok(not F.guestTray:IsShown() and not b.disc:IsVisible(), "the tray shut")
	T.eq(stands(onMap, w), was[3], "a button on the map stays there")
	T.eq(F.guestTip.text:GetText(), "Leatrix Maps\226\128\153 buttons are in here")
	T.ok(F.guestTip:IsVisible())
	F.guestBtn:Click()
	T.ok(b.disc:IsVisible() and b.terrain:IsVisible(), "open: both there")
	T.ok(not F.guestTip:IsShown() and ns.db.tipMapTray, "the tip has said it")
	T.ok(b.terrain:GetRight() <= b.disc:GetLeft(), "in the order they stood")
	for _, f in ipairs({ b.disc, b.terrain }) do
		T.ok(f:GetLeft() > F.guestTray:GetLeft() and f:GetRight() < F.guestTray:GetRight() and f:GetTop() < F.guestTray:GetTop()
			and f:GetBottom() > F.guestTray:GetBottom(), "inside it")
	end
	T.eq(b.word:GetAlpha(), 0, "what it says beside itself: no room")
	b.disc:Click()
	T.eq(clicks, 1, "its own click")
	WOW.now = WOW.now + 1
	frames()
	for _ = 1, 8 do -- (the dock's own look is not each frame)
		b.disc:ClearAllPoints() -- which has its add-on place it anew
		b.disc:SetPoint("TOPLEFT", w.ScrollContainer, "TOPLEFT", 310, 24)
		frames(1)
		T.ok(select(2, b.disc:GetPoint(1)) == F.guestTray, "in its slot again before the frame is drawn")
	end
	local first, width = F.guestTray:GetRight() - b.disc:GetRight(), F.guestTray:GetWidth()
	b.terrain:Hide()
	frames(1)
	T.ok(F.guestTray:GetWidth() < width and math.abs(F.guestTray:GetRight() - b.disc:GetRight() - first) < 0.1, "one hidden by its add-on: no gap")
	b.terrain:Show()
	WOW.Fire("GLOBAL_MOUSE_DOWN", "LeftButton")
	T.ok(b.disc:IsVisible(), "a press elsewhere, on a menu it has opened: still there")
	F.guestBtn:Click()
	T.ok(not F.guestTray:IsShown(), "our button again shuts it")
	F.guestBtn:Click()
	ns.MapDock.HandOver()
	frames()
	T.ok(not F.guestBtn:IsVisible(), "gone with the map")
	T.eq(stands(b.disc, w), (was[1]:gsub("300%.0", "310.0")), "back, at its new place")
	T.eq(stands(b.terrain, w), was[2])
	T.eq(b.word:GetAlpha(), 1)
	T.ok(b.disc:IsVisible())
	w:Hide()
	ns.Show()
	frames(40)
	T.ok(F.guestBtn:IsVisible() and not F.guestTip:IsShown(), "again: the button, no tip")
end)
T.catches("F.guestTray and rel:GetParent() == F.guestTray", "rel:GetParent() == F.guestTray")
T.catches("(s.framed or D.Covers(f) or restsOn(f, g))", "true")
T.catches("\t\tkeep:Go()\n", "\n")
T.catches("if h.f:IsShown() then", "if true then")
T.catches("t[1]:SetAlpha(t[2])", "t[1]:SetAlpha(0)")
T.catches("return a.left < b.left", "return a.left > b.left")
T.catches("\t\t\th.was.points = D.Points(f)\n", "\n")
T.catches("ns.TipMapTraySeen() or F.guestTray:IsShown()", "F.guestTray:IsShown()")
T.catches("\tD.EmptyTray(g)\n", "\n")

T.test("the tray: nothing to hold, no button; one hung on a frame that is away is held too, a protected one never; the tip names no one it can't", function()
	WOW.addonMeta.SomebodysMap = { Title = "|T132115:16:16:0:0|t Somebody\226\128\153s Map by |cff55d2ffD4KiR|r" }
	local ns, w, p, X = game("Leatrix_Maps")
	local F = ns.F
	ns.Show()
	frames(40)
	T.ok(not F.guestBtn, "none")
	local locked = hang(w, w, 200, 24, 22, 22, "Button")
	locked.IsProtected = function()
		return true
	end
	frames(40)
	T.ok(not F.guestBtn and locked:GetParent() == w, "a protected one stays")
	local b = hang(w, w, 0, 0, 22, 22, "Button")
	b:ClearAllPoints()
	b:SetPoint("RIGHT", X.title, "RIGHT", -40, 0)
	frames(40)
	T.ok(F.guestBtn:IsVisible() and b:GetParent() == F.guestTray, "hung on a title bar now away")
	T.eq(F.guestTip.text:GetText(), "Somebody\226\128\153s Map\226\128\153s buttons are in here", "its name alone, without its maker")
	local c = hang(w, w, 240, 24, 22, 22, "Button")
	WOW.madeBy[c] = "AnotherMap"
	frames(40)
	T.eq(F.guestTip.text:GetText(), "Your map add-ons\226\128\153 buttons are in here", "two add-ons")
	F.guestTip.close:Click()
	frames(40)
	T.ok(not F.guestTip:IsShown() and ns.db.tipMapTray, "its x: for good")
	b:Hide()
	c:Hide()
	frames(40)
	T.ok(not F.guestBtn:IsShown(), "all hidden by their add-ons: no button")
end)
T.catches(':gsub("|T.-|t", "")', "")
T.catches(':gsub("%s+by%s.*$", "")', "")
T.catches("not ns.Protected(f)", "true")
T.catches("g.away[rel] or ", "")
T.catches("return #list > 0\nend\n\n-- With each look", "return #list >= 0\nend\n\n-- With each look")

T.test("the tray: a wide button has the room it needs, all are drawn over it, a word on a button stays, one hung on another comes too; one taken back goes", function()
	local ns, w, p, X = game("Leatrix_Maps")
	local F = ns.F
	ns.Show()
	local wide = hang(w, w, 200, 24, 46, 22, "Button")
	local word = wide:CreateFontString()
	word:SetFont("Fonts\\FRIZQT__.TTF", 10, "")
	word:SetText("Zones")
	word:SetPoint("CENTER", wide, "CENTER", 0, 0)
	local first = hang(w, w, 0, 0, 22, 22, "Button")
	first:ClearAllPoints()
	first:SetPoint("RIGHT", X.title, "RIGHT", -40, 0)
	local beside = first:CreateFontString()
	beside:SetFont("Fonts\\FRIZQT__.TTF", 10, "")
	beside:SetText("Zone map")
	beside:SetAlpha(0.7)
	beside:SetPoint("RIGHT", first, "LEFT", -40, 0)
	local second = hang(w, w, 0, 0, 22, 22, "Button")
	second:ClearAllPoints()
	second:SetPoint("RIGHT", first, "LEFT", -6, 0)
	second:SetFrameStrata("LOW")
	frames(40)
	F.guestBtn:Click()
	frames()
	local tray = F.guestTray
	for what, f in pairs({ wide = wide, first = first, second = second }) do
		T.ok(f:GetParent() == tray and f:IsVisible(), what .. ": in the tray")
		T.ok(f:GetLeft() >= tray:GetLeft() and f:GetRight() <= tray:GetRight(), what .. ": inside it")
		T.ok(f:GetFrameStrata() == tray:GetFrameStrata() and f:GetFrameLevel() > tray:GetFrameLevel(), what .. ": over it")
	end
	T.ok(first:GetLeft() >= wide:GetRight() or first:GetRight() <= wide:GetLeft(), "none over another")
	T.ok(second:GetRight() <= first:GetLeft(), "in the order they stood")
	T.eq(word:GetAlpha(), 1, "the word on it")
	first:SetParent(UIParent)
	first:ClearAllPoints()
	first:SetPoint("CENTER", UIParent, "CENTER", 5, 6)
	frames(40)
	local _, rel, _, x, y = first:GetPoint(1)
	T.ok(first:GetParent() == UIParent and rel == UIParent and x == 5 and y == 6, "taken elsewhere by its add-on: left there")
	T.eq(beside:GetAlpha(), 0.7, "its word beside it too")
end)
T.catches("g.wide = math.max(g.wide, h.f:GetWidth() / L.k + T.gap)", "")
T.catches("\t\tf:SetFrameStrata(strata)\n", "\n")
T.catches("\t\tf:SetFrameLevel(level)\n", "\n")
T.catches("if tl and (tr <= l or tl >= r) then", "if tl then")
T.catches("\t\tf = rel\n\tend\n\treturn false", "\t\tf = UIParent\n\tend\n\treturn false")
T.catches("\t\t\tsayAgain(table.remove(g.tray, i))\n", "\n")
T.catches("sayAgain(table.remove(g.tray, i))", "table.remove(g.tray, i)")

T.test("the tray: a button with nothing of its add-on's written on it is named by the file that made it; one of the game's files names none", function()
	WOW.addonMeta.MapUtils = { Title = "|T132115:16|t " }
	local ns, w = game("Leatrix_Maps")
	ns.Show()
	for i, file in ipairs({ "Interface/AddOns/MapUtils/mapmenu.lua:479", "Interface/AddOns/Blizzard_UIPanels/Shared.xml:12" }) do
		local b = hang(w, w, 20 + 30 * i, 24, 22, 22, "Button")
		WOW.madeIn[b], WOW.madeBy[b] = file, ""
	end
	frames(40)
	ns.F.guestBtn:Click()
	frames()
	T.eq(ns.F.guestTray.names[1]:GetText(), "MapUtils", "its folder's name: its title is a picture alone")
	T.eq(ns.F.guestTray.names[2]:GetText(), "Other")
end)
T.catches('if folder and not folder:find("^Blizzard_") then', "if false then")
T.catches('return title ~= "" and title or by', "return title")
T.catches('if folder and not folder:find("^Blizzard_") then', "if folder then")

T.test("the tray: a long button with a word on it, hung on the title of the map's border (Mapster's), and back; another's small ones no wider for it", function()
	local ns, w = game("Leatrix_Maps")
	local title = CreateFrame("Frame", nil, w.BorderFrame)
	w.BorderFrame.TitleContainer = title
	title:SetAllPoints(w.BorderFrame)
	local long = CreateFrame("Button", nil, title)
	WOW.madeIn[long] = "Interface/AddOns/Mapster/Config.lua:170"
	long:SetSize(95, 18)
	long:SetPoint("TOPRIGHT", title, "TOPRIGHT", -48, -1)
	local a, b = hang(w, w, 100, 24, 22, 22, "Button"), hang(w, w, 130, 24, 22, 46, "Button")
	local was = stands(long, w)
	ns.Show()
	frames(40)
	ns.F.guestBtn:Click()
	frames()
	local tray = ns.F.guestTray
	T.ok(long:GetParent() == tray and long:IsVisible() and title:GetParent() == w.BorderFrame, "in the tray, the title itself left alone")
	for _, f in ipairs({ long, a, b }) do
		T.ok(f:GetLeft() > tray:GetLeft() and f:GetRight() < tray:GetRight() and f:GetTop() < tray:GetTop() and f:GetBottom() > tray:GetBottom(), "inside")
	end
	T.ok(b:GetTop() < long:GetBottom() - 4 or b:GetBottom() > long:GetTop() + 4, "a high one clear of the other add-on's row")
	T.ok(b:GetLeft() - a:GetRight() > 0 and b:GetLeft() - a:GetRight() < 20, "the small ones side by side")
	ns.Hide()
	frames(40)
	T.eq(stands(long, w), was, "back on the map's border")
end)
T.catches("slot = math.max(slot, h.f:GetHeight() / L.k + T.gap)", "")
T.catches("out[#out + 1] = border and border.TitleContainer", "")
T.catches(" or w <= LONG and h <= LOW)", ")")

T.test("the tray by add-on: a row for each with its name before its buttons and a line between two, as they came, the unnamed last; full, a second row", function()
	WOW.addonMeta.Leatrix_Maps = { Title = "|cffff0000Leatrix Maps|r" }
	WOW.addonMeta.SomebodysMap = { Title = string.rep("A very long name ", 9) }
	local ns, w = game("Leatrix_Maps")
	local F, tray = ns.F
	ns.Show()
	local b = {}
	for i, by in ipairs({ "", "Leatrix_Maps", "SomebodysMap", "Leatrix_Maps", "Leatrix_Maps", "Leatrix_Maps", "Leatrix_Maps", "Leatrix_Maps" }) do
		b[i] = hang(w, w, 20 + 30 * i, 24, 22, 22, "Button")
		WOW.madeBy[b[i]] = by
	end
	frames(40)
	F.guestBtn:Click()
	frames()
	tray = F.guestTray
	local function middle(f)
		return (f:GetTop() + f:GetBottom()) / 2
	end
	T.eq(tray.names[1]:GetText(), "Leatrix Maps")
	T.ok(tray.names[1]:GetWidth() >= tray.names[1]:GetStringWidth() and tray.names[1]:GetWidth() > 20, "whole")
	T.eq(tray.names[3]:GetText(), "Other", "the one no one can name, though it came first")
	for i, first in ipairs({ b[2], b[3], b[1] }) do
		local name = tray.names[i]
		T.ok(name:IsShown() and math.abs(middle(name) - middle(first)) < 0.6, i .. ": the name level with its buttons")
		T.ok(name:GetLeft() > tray:GetLeft() and name:GetRight() < first:GetLeft(), i .. ": before them, inside the tray, however long")
		T.ok(math.abs(first:GetLeft() - b[2]:GetLeft()) < 0.1, i .. ": the buttons of all in line")
		T.eq(tray.rules[i]:IsShown(), i > 1, i .. ": a line over all but the first")
	end
	T.ok(middle(b[7]) == middle(b[2]) and middle(b[8]) < middle(b[2]) and math.abs(b[8]:GetLeft() - b[2]:GetLeft()) < 0.1, "a sixth: in a second row")
	for i, above in pairs({ [2] = b[8], [3] = b[3] }) do
		T.ok(tray.rules[i]:GetTop() < above:GetBottom(), "the line under the row above")
	end
	T.ok(middle(b[3]) < middle(b[8]) and middle(b[1]) < middle(b[3]) and b[1]:GetBottom() > tray:GetBottom(), "one add-on under another")
	b[3]:Hide()
	frames(2)
	T.eq(tray.names[2]:GetText(), "Other", "all of an add-on's hidden: its row gone")
	T.ok(not tray.names[3]:IsShown() and not tray.rules[3]:IsShown())
end)
T.catches("by[OTHER] and g ~= by[OTHER] and #list or #list + 1", "#list + 1")
T.catches("math.min(t:GetStringWidth() / L.k, T.name)", "0")
T.catches("t:SetShown(g ~= nil)", "t:Show()")
T.catches("y = y + tall(g, slot) + T.line\n\t\tend\n\tend\n\tlocal h", "y = y + slot + T.line\n\t\tend\n\tend\n\tlocal h")
