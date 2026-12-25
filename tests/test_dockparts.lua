-- dockparts: the docked map's one state (UI/Map/MapDock.lua) and the parts it borrows of the game's map (UI/Map/MapDockParts.lua): a move
-- between states that isn't allowed is kept as an error, not passed over; one part that breaks (a game patch) leaves the others to come and go.
local function open()
	local w = T.FakeMap()
	w.minimizedWidth, w.minimizedHeight = 640, 500 -- a client whose own small map isn't of our slot's size
	w:SetSize(640, 500)
	w:SetFrameStrata("HIGH")
	local filter = CreateFrame("Button", nil, w)
	filter:SetPoint("LEFT", w.NavBar, "RIGHT", 10, -2)
	w.WorldMapTrackingOptionsButton = filter
	w.BorderFrame.Bg = w.BorderFrame:CreateTexture(nil, "BACKGROUND")
	local hit = { 1, 2, 3, 4 }
	w.SetHitRectInsets = function(_, ...)
		hit = { ... }
	end
	w.GetHitRectInsets = function()
		return unpack(hit)
	end
	T.MockLog()
	T.FakeQuestie()
	return T.Load(), w
end

T.test("a move between states that isn't allowed: done, so the map isn't stuck, and kept for /cql check", function()
	T.ExpectErrors()
	local ns = open()
	local D = ns.MapDock
	T.eq(D.Stands(), "away")
	D.To("shutting")
	T.eq(#ns.errors, 0, "an allowed one: nothing kept")
	D.To("docked", { had = {} })
	T.eq(D.Stands(), "docked", "done")
	T.eq(#ns.errors, 1)
	T.eq(ns.errors[1].area, "docked map")
	T.ok(ns.errors[1].msg:find("from shutting to docked", 1, true), ns.errors[1].msg)
end)
T.catches("if not MOVES[was.is][is] then", "if false then")

-- Where the game has its map, and each part of it: read before it docks, and again after.
local function look(w)
	local out = {}
	for name, f in pairs({ map = w, path = w.NavBar, filter = w.WorldMapTrackingOptionsButton }) do
		local p, rel, to, x, y = f:GetPoint(1)
		out[name] = ("%s %s %s %.1f %.1f, scale %.2f, %s"):format(p, tostring(rel), to, x, y, f:GetScale(), f:GetFrameStrata())
	end
	out.size = ("%.1f x %.1f"):format(w:GetSize())
	out.border, out.toggle, out.solid = w.BorderFrame:IsShown(), w.SidePanelToggle:IsShown(), not w:IsFrameBuffer()
	out.backdrop, out.clicks = w.BorderFrame.Bg:IsShown(), table.concat({ w:GetHitRectInsets() }, " ")
	return out
end

-- { [the part] = the function of ours it needs, made to break }
for part, needs in pairs({ nav = "HoldNav", arrow = "LendArrow", panel = "Park" }) do
	T.test("one part breaks (" .. part .. "): the map docks all the same, and goes back whole", function()
		T.ExpectErrors()
		local ns, w = open()
		local D = ns.MapDock
		local was = look(w)
		local at = ns[needs] and ns or D
		at[needs] = function()
			error("changed by a patch")
		end
		ns.Show()
		w.deliver()
		w.deliver()
		T.eq(D.Stands(), "docked")
		T.eq(select(2, w:GetPoint(1)), ns.F.mmMap, "in its slot")
		T.eq(w.BorderFrame:IsShown(), false, "its own window's border hidden")
		T.eq(w:GetFrameStrata(), ns.frame:GetFrameStrata(), "in the window's strata")
		T.ok(ns.F.shut:IsShown() and ns.F.shut:IsEnabled(), "the game's close button over ours")
		T.ok(ns.F.shut:GetAlpha() == 0 and ns.F.shutCover:IsShown() and not ns.F.close:IsShown(), "unseen, ours drawn as ever")
		WOW.mouseOver[ns.F.shut] = true
		WOW.NextFrame()
		T.eq(ns.F.shutCover.over, true, "and lit as the pointer is on it")
		WOW.mouseOver[ns.F.shut] = nil
		local kept = false
		for _, e in ipairs(ns.errors) do
			kept = kept or e.area == "docked map: " .. part and e.msg:find("changed by a patch", 1, true) ~= nil
		end
		T.ok(kept, "the error kept, its part named")
		ns.Hide()
		WOW.NextFrame()
		T.eq(D.Stands(), "away")
		T.same(look(w), was, "back as the game had it")
		T.ok(not ns.F.shut:IsShown() and not ns.F.shutCover:IsShown() and ns.F.close:IsShown(), "our own close box again")
	end)
end
-- a part that breaks takes the rest with it
T.catches('ns.Try("docked map: " .. name, part[way], w, had[name])', "part[way](w, had[name])", "(nav)")
-- the game's map back without its backdrop; dead to clicks on its title band; its close button seen over ours; ours not back
T.catches("\t\tif bg and was.bg then", "\t\tif false then", "(nav)")
T.catches("\t\tw:SetHitRectInsets(unpack(was.hit))\n", "", "(nav)")
-- of our slot's size, or in our window's strata, once put back
T.catches("\tif width then\n\t\tw:SetSize(width, height)", "\tif false then\n\t\tw:SetSize(width, height)", "(nav)")
T.catches("\t\tw:SetFrameStrata(was.strata)\n", "", "(nav)")
T.catches("\tb:SetAlpha(0) -- ours is drawn", "\t-- ours is drawn", "(nav)")
T.catches("\t\tF.shutCover:SetShown(on)\n", "", "(nav)")
T.catches("ns.Layout.close.glyph, function()\n\t\treturn b\n", "ns.Layout.close.glyph, function()\n", "(nav)")

T.test("docked and at rest: nothing of the game's map is placed, sized or set again", function()
	local ns, w = open()
	ns.Show()
	w.deliver()
	w.deliver()
	WOW.Advance(0.2)
	T.eq(ns.MapDock.Stands(), "docked", "fixture")
	local n, opens = {}, #w.opens
	for name, f in pairs({ map = w, path = w.NavBar, filter = w.WorldMapTrackingOptionsButton }) do
		for _, m in ipairs({ "SetPoint", "SetSize", "SetScale", "SetFrameStrata", "SetHitRectInsets" }) do
			local real = f[m]
			f[m] = function(...)
				n[#n + 1] = name .. ":" .. m
				return real(...)
			end
		end
	end
	WOW.Advance(1)
	T.eq(table.concat(n, " "), "")
	T.eq(#w.opens, opens)
end)
T.catches("\thad.size, had.stale = { width, height }, nil\n", "\thad.stale = nil\n")

T.test("a client whose map has another inset: its canvas fills the slot all the same", function()
	local ns, w = open()
	w.inset = 43
	ns.Show()
	w.deliver()
	w.deliver()
	T.near(w.ScrollContainer:GetWidth(), ns.F.mmMap:GetWidth(), 0.01)
end)
T.catches("if gap >= 0 and gap < 1000 then", "if false then")
