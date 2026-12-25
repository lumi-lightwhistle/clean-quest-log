-- items (Core/Items.lua): an item's name comes late. Whoever shows one without it asks for it by that alone, once; the names of a frame are
-- drawn together; an answer without a name draws nothing. And its tooltip, the same on the page and in the chain's panel.
local function open(items)
	T.MockLog()
	T.FakeQuestie({ items = items })
	local ns = T.Load({ cdb = { selected = 6184, drawerWant = true } })
	ns.Show()
	WOW.Advance(1)
	return ns
end

-- How often each item is asked for from now on; put back by its second result.
local function asking()
	local n, real = {}, Item.CreateFromItemID
	Item.CreateFromItemID = function(self, id)
		n[id] = (n[id] or 0) + 1
		return real(self, id)
	end
	return n, function()
		Item.CreateFromItemID = real
	end
end

local function counter(t, name)
	local n, real = { 0 }, t[name]
	t[name] = function(...)
		n[1] = n[1] + 1
		return real(...)
	end
	return n
end

local function named(id, name)
	WOW.items[id] = { name = name, quality = 3, icon = 133345, cached = true }
end

-- The words the pool draws, joined.
local function words(p)
	local out = {}
	for i = 1, p.n.text or 0 do
		out[i] = p.list.text[i]:GetText()
	end
	return table.concat(out, ", ")
end

T.test("an item without a name is asked for once; the names of a frame are drawn together; an answer without one draws nothing", function()
	local asked, restore = asking()
	local ok, err = pcall(function()
		local ns = open({ [5001] = { questRewards = { 6187 } }, [5002] = { questRewards = { 6185 } } })
		ns.SetChainView("rewards")
		ns.RenderChainPanel()
		ns.RenderChainPanel()
		T.same(asked, { [5001] = 1, [5002] = 1 }, "however often it is drawn")
		local gives, steps = counter(ns, "RenderGives"), counter(ns.DrawerKit, "DrawSteps")
		WOW.Say("GET_ITEM_INFO_RECEIVED", 5001, false)
		T.eq(gives[1], 0, "no such item, or not now: nothing to draw")
		ns.RenderChainPanel()
		T.same(asked, { [5001] = 2, [5002] = 1 }, "the next draw asks for that one again")
		steps[1] = 0
		named(5001, "Shadowmore's Ring")
		named(5002, "Late Blade")
		WOW.Fire("GET_ITEM_INFO_RECEIVED", 5001, true)
		WOW.Fire("GET_ITEM_INFO_RECEIVED", 5002, true)
		T.eq(gives[1], 0, "not in the answer's own frame")
		WOW.NextFrame()
		T.eq(gives[1], 1, "two names, one draw")
		T.eq(steps[1], 0, "of what the chain gives alone")
		T.ok(words(ns.F.tabPool):find("Shadowmore's Ring", 1, true) and words(ns.F.tabPool):find("Late Blade", 1, true), words(ns.F.tabPool))
		WOW.Say("GET_ITEM_INFO_RECEIVED", 5001, true)
		T.eq(gives[1], 1, "said again: nobody waits for it")
	end)
	restore()
	assert(ok, err)
end)
-- asked for at every draw
T.catches("\tif asked[id] then\n\t\treturn\n\tend\n", "")
-- an answer without a name draws what waits for it, which asks again, and so on for ever
T.catches("if asked[id] ~= nil and info(id) then", "if asked[id] ~= nil then")
-- an item the server couldn't name once is never asked for again
T.catches("asked[id] = asked[id] and false", "asked[id] = asked[id]")

T.test("a loading screen can lose the answer: asked for again after one", function()
	local asked, restore = asking()
	local ok, err = pcall(function()
		local ns = open({ [5001] = { questRewards = { 6187 } } })
		T.eq(asked[5001], 1)
		WOW.Fire("PLAYER_ENTERING_WORLD")
		ns.RenderChainPanel()
		T.eq(asked[5001], 2)
	end)
	restore()
	assert(ok, err)
end)
-- the answer a loading screen lost waited for the whole session
T.catches("asked[id] = false -- a loading screen", "-- a loading screen")

T.test("a reward the game hasn't loaded: its tooltip in the panel says its name, is filled in once it has, and goes with its button", function()
	local set, num, owner = GameTooltip.SetItemByID, GameTooltip.NumLines, GameTooltip.SetOwner
	local text, dead = GameTooltip.SetText, false
	-- as the game (docs/agents/quirks/quests.md): empty for an item it hasn't loaded, and deaf until it has an owner again
	GameTooltip.SetItemByID = function(_, id)
		local item = WOW.items[id]
		WOW.tooltip.lines = item and item.cached and { { text = "the game's own: " .. item.name } } or {}
		dead = #WOW.tooltip.lines == 0
	end
	GameTooltip.NumLines = function()
		return #WOW.tooltip.lines
	end
	GameTooltip.SetOwner = function(...)
		dead = false
		return owner(...)
	end
	GameTooltip.SetText = function(...)
		if not dead then
			text(...)
		end
	end
	local ok, err = pcall(function()
		local ns = open({ [5001] = { questRewards = { 6187 } } })
		ns.Snapshot.Details.cache[6187] = { id = 6187, final = true, rewards = {}, choices = { { itemID = 5001, name = "Ring", quality = 3 } } }
		ns.RenderChainPanel()
		local b = ns.F.trayPool.list.item[1]
		T.eq(b.item.itemID, 5001, "fixture")
		WOW.RunScript(b, "OnEnter")
		T.ok(GameTooltip:IsShown() and GameTooltip:IsOwned(b))
		T.eq(WOW.tooltip.lines[1] and WOW.tooltip.lines[1].text, "Ring")
		named(5001, "Ring")
		ns.Redraw({ gives = true })
		T.eq(WOW.tooltip.lines[1].text, "the game's own: Ring", "under the pointer")
		b:Hide()
		T.eq(GameTooltip:IsShown(), false, "none left standing")
	end)
	GameTooltip.SetItemByID, GameTooltip.NumLines, GameTooltip.SetOwner, GameTooltip.SetText = set, num, owner, text
	assert(ok, err)
end)
-- the tooltip left empty
T.catches('GameTooltip:SetOwner(self, "ANCHOR_RIGHT")\n\t\tlocal qc', "local qc")
-- a tooltip whose icon has another item, or none, left as it was
T.catches("\tns.Place(b, p.parent, x, y, s, s)\n\tns.Retip(b)\n", "\tns.Place(b, p.parent, x, y, s, s)\n")
