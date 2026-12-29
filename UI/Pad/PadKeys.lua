-- Clean Quest Log: what each of the controller's buttons does (round 83, docs/decisions/gamepad.md, "The buttons"): the same ones as in
-- the game's own log, ours on those it leaves free. By where the pointer is (P.At): a part of the log, or what lies over it.
-- A key that isn't in the part's table is the game's: passed on.
local _, ns = ...
local F = ns.F
local P = ns.Pad

-- Kept from the game, and nothing more: nothing moves under what asks a question.
local function nothing() end

----------------------------------------
-- The pointer
----------------------------------------
local function up()
	P.UpDown(-1)
end

local function down()
	P.UpDown(1)
end

-- A step across now; held, more of them. False where there is none.
local function across(way)
	return P.Across(way) and function(again)
		if again then
			P.Across(way)
		end
	end
end

local function click()
	local _, stop = P.At()
	if stop and stop.Click and stop:IsVisible() then
		stop:Click("LeftButton")
	end
end

----------------------------------------
-- Map, chain, quest or list: from one to the next
----------------------------------------
-- The press goes on to the game, which moves from its own quest list to its map with it.
local function toMap()
	if P.ToMap() then
		return nil
	end
	return nothing
end

local function toChain()
	if not (F.drawer:IsVisible() or ns.HasChain()) then
		return toMap()
	end
	return function()
		if not F.drawer:IsVisible() then
			ns.ShowChain()
		end
		if F.drawer:IsVisible() then
			P.Enter("chain")
		end
	end
end

local function toPage()
	P.Enter("page")
end

----------------------------------------
-- A quest
----------------------------------------
-- The one it is on: the row's in the list (r: the row), else the page's.
local function quest()
	local part, _, r = P.At()
	if part ~= "list" then
		return ns.S.sel
	end
	return r and r.kind == "quest" and r.q.id or nil
end
P.Quest = quest

local function focus()
	local id = quest()
	if id and not ns.ListSampled() then
		ns.FocusClick(id)
		P.Say()
	end
end

local function more()
	local part, stop, r = P.At()
	if part == "list" and r then
		P.OpenMenu(stop, ns.RowEntries(r))
	elseif part == "page" and stop and stop.item then
		P.OpenMenu(stop, ns.ItemEntries(stop.item))
	elseif part == "page" and ns.M and ns.M.byId[ns.S.sel or 0] then
		P.OpenMenu(F.pageStrip, ns.RowEntries({ kind = "quest", q = ns.M.byId[ns.S.sel], page = true }))
	end
end

----------------------------------------
-- Each part's
----------------------------------------
function P.Typing()
	return F.search and F.search:HasFocus()
end

local function endSearch()
	F.search:ClearFocus()
end

local function backFromList()
	if ns.SearchOpen() then
		ns.CloseSearch()
	else
		ns.Hide()
	end
end

local function heads(way)
	return function()
		P.Heads(way)
	end
end

local function nextQuest(way)
	return function()
		ns.MoveSelection(way)
		P.Enter("page", true)
	end
end

local function view(which)
	return function()
		ns.SetChainView(which)
		P.Enter("chain", true)
	end
end

local KEYS = {
	list = { PAD1 = click, PAD2 = backFromList, PAD3 = focus, PAD4 = more, PADLSHOULDER = heads(-1), PADRSHOULDER = heads(1),
		PADBACK = function()
			ns.OpenSearch()
		end },
	page = { PAD1 = click, PAD2 = ns.SwapBack, PAD3 = focus, PAD4 = more, PADLSHOULDER = nextQuest(-1), PADRSHOULDER = nextQuest(1) },
	chain = { PAD1 = click, PAD2 = toPage, PAD3 = focus, PAD4 = nothing, PADLSHOULDER = view("steps"), PADRSHOULDER = view("rewards") },
	menu = { PAD1 = click, PAD2 = function()
		P.ShutMenu()
	end, PADDLEFT = nothing, PADDRIGHT = nothing },
	popup = { PAD1 = function()
		F.popup.accept:Click()
	end, PAD2 = function()
		F.popup.cancel:Click()
	end, PADDUP = nothing, PADDDOWN = nothing, PADDLEFT = nothing, PADDRIGHT = nothing },
	ask = { PAD1 = function()
		F.mapAsk.use:Click()
	end, PAD2 = function()
		F.mapAsk.later:Click()
	end, PADDUP = nothing, PADDDOWN = nothing },
	sort = { PAD1 = function()
		ns.SortPress(select(2, P.At()))
		P.Say()
	end, PAD2 = function()
		ns.SortBack()
		P.Say()
	end, PADDUP = function()
		return ns.SortCarry(-1) or up()
	end, PADDDOWN = function()
		return ns.SortCarry(1) or down()
	end, PADDLEFT = nothing, PADDRIGHT = nothing },
	tray = { PAD1 = click, PAD2 = function()
		F.guestTray:Hide()
	end },
	options = { PAD1 = function()
		ns.OptionsPress(select(2, P.At()))
	end, PAD2 = function()
		ns.OptionsBack()
	end, PAD3 = function()
		ns.OptionsUndo()
	end, PADLSHOULDER = function()
		ns.OptionsTurn(-1)
		P.Enter("options", true)
	end, PADRSHOULDER = function()
		ns.OptionsTurn(1)
		P.Enter("options", true)
	end },
}
local LOG = { list = true, page = true, chain = true }

-- Left and Right, looked at as they are pressed: in the log, where there is nothing more that way: over to the next part.
local ACROSS = {
	list = { PADDLEFT = toMap },
	page = { PADDLEFT = toChain },
	chain = { PADDLEFT = toMap, PADDRIGHT = function()
		return toPage
	end },
	ask = { PADDLEFT = function()
		return P.Across(-1) and click or nothing
	end, PADDRIGHT = function()
		return P.Across(1) and click or nothing
	end },
	options = {},
}
for key, way in pairs({ PADDLEFT = -1, PADDRIGHT = 1 }) do
	ACROSS.options[key] = function()
		if ns.OptionsAcross(select(2, P.At()), 0) then
			return function()
				ns.OptionsAcross(select(2, P.At()), way)
			end
		end
		return across(way) or nothing
	end
end

local AGAIN = { PADDUP = true, PADDDOWN = true, PADDLEFT = true, PADDRIGHT = true }

function P.Repeats(key)
	return AGAIN[key] or false
end

-- What a press of `key` does now (called with true as it goes on, held); nil: it is the game's.
function P.KeyFor(key)
	local part = P.At()
	if not part then
		return nil
	elseif part == "list" and P.Typing() then -- in the search box: its words stay, the pointer goes on
		if key == "PAD1" or key == "PADDDOWN" or key == "PADDUP" then
			return endSearch
		end
	end
	local way = key == "PADDLEFT" and -1 or key == "PADDRIGHT" and 1
	local over = way and (ACROSS[part] or {})[key]
	local step = way and LOG[part] and across(way)
	if step then
		return step
	elseif over then
		return over()
	elseif way and LOG[part] then
		return nothing
	end
	return KEYS[part][key] or key == "PADDUP" and up or key == "PADDDOWN" and down
		or not LOG[part] and (key == "PAD3" or key == "PAD4" or key:find("SHOULDER")) and nothing or nil
end

-- B, where the game asks for it itself.
function P.Back()
	local fn = P.KeyFor("PAD2")
	if fn then
		fn()
	end
end
