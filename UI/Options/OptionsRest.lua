-- Clean Quest Log: what pointing at the settings does, and how long it waits first (round 75, 24 Dec 2026,
-- docs/decisions/settings-feel.md): a choice rested on shows on the log and goes again once the pointer has left; the list folds or
-- opens for what is pointed at; a tooltip comes. Each after a rest, so a pointer passing by changes nothing. The rests: L.opt.rest.
local _, ns = ...
local K = ns.Opt
local R = ns.Layout.opt.rest

----------------------------------------
-- Its tooltips: after a rest, softly; at once while one is up or has just gone
----------------------------------------
local tipWait, tipAt, tipFor = nil, -1, nil

-- Someone else's tooltip by now: left whole.
local tipK
local function drawTip()
	if not (tipFor and GameTooltip:IsOwned(tipFor)) then
		tipFor = nil
		GameTooltip:SetAlpha(1)
	elseif tipK.x == 0 and tipK.to == 0 then
		tipFor, tipAt = nil, GetTime()
		GameTooltip:Hide()
		GameTooltip:SetAlpha(1)
	else
		GameTooltip:SetAlpha(tipK.x)
	end
end
tipK = ns.Spring(0, drawTip, 0.02)

-- Over its owner, or under it (owner.tipUnder), where what is over it has to stay in sight.
function K.Tip(owner, title, line)
	local warm = tipFor ~= nil or GetTime() - tipAt < R.warm
	ns.Drop(tipWait)
	tipWait = ns.Wait(warm and R.next or R.tip, "settings tip", function()
		tipWait = nil
		if not owner:IsVisible() then
			return
		end
		GameTooltip:SetOwner(owner, owner.tipUnder and "ANCHOR_BOTTOM" or "ANCHOR_TOP")
		GameTooltip:SetText(title, 1, 1, 1, 1, true)
		if line then
			GameTooltip:AddLine(line, 0.62, 0.62, 0.62, true)
		end
		GameTooltip:Show()
		if not tipFor then
			tipK:Go(0, true)
		end
		tipFor = owner
		tipK:Go(1)
		drawTip()
	end)
end

function K.Untip()
	tipWait = ns.Drop(tipWait)
	if tipFor then
		tipK:Go(0)
	end
end

----------------------------------------
-- Pointing at a choice shows it on the log after a rest, so a pointer passing by changes nothing; leaving puts the log back
-- after a longer one, so going from one to the next never passes through the saved look
----------------------------------------
-- What is pointed at: a tile's or button's `try` ({ values = { field = value } } or { look (false: the worn one), part, v }) and a row's `peek`,
-- what the list has to show for it to be seen ("empty": its own ground; "open": a zone's quests).
local want, on, waits = {}, {}, {}
local triedAt = -1
local stillX, stillY -- where the pointer was as a question closed (K.Still)
K.want = want

local show = {}

function show.try()
	if stillX then
		local x, y = GetCursorPosition()
		if want.try and x == stillX and y == stillY then
			waits.try = ns.Wait(R.next, "settings pointed at", show.try)
			return
		end
		stillX, stillY = nil, nil
	end
	local was, t = on.try, want.try
	on.try, triedAt = t, GetTime()
	if (was and was.look ~= nil) or (t and t.look ~= nil) then
		ns.TryLook(t and t.look, t and t.part, t and t.v)
	end
	ns.TrySettings(t and t.values)
end

function show.peek()
	on.peek = want.peek
	ns.BlendList(function()
		ns.PeekList(on.peek)
		ns.Redraw({ list = true })
	end)
end

-- A question closed: what lay under it is not tried until the pointer moves (in game, 24 Dec 2026: Cancel put on the log the
-- theme that happened to be under the button).
function K.Still()
	stillX, stillY = GetCursorPosition()
end

local function rest(what)
	if what == "peek" then
		return want.peek and R.fold or R.unfold
	elseif not want.try then
		return R.back
	end
	return (on.try or GetTime() - triedAt < R.warm) and R.next or R.try
end

local function aim(what)
	waits[what] = ns.Drop(waits[what])
	if want[what] ~= on[what] and not K.held then
		waits[what] = ns.Wait(rest(what), "settings pointed at", function()
			waits[what] = nil
			show[what]()
		end)
	end
end

function K.Point(what, v)
	if want[what] ~= v then
		want[what] = v
		aim(what)
	end
end

-- The button is let go (OptionsHand.lua): what the pointer is on by now.
function K.Aim()
	aim("try")
	aim("peek")
end

-- Pointed at no more (the window or its page goes): the log as saved.
function K.Rest()
	for _, what in ipairs({ "try", "peek" }) do
		want[what], waits[what] = nil, ns.Drop(waits[what])
		if on[what] then
			show[what]()
		end
	end
	K.Under(nil)
end

-- A click keeps what `try` showed: nothing is left to take back.
function K.Kept()
	want.try, on.try, waits.try = nil, nil, ns.Drop(waits.try)
end
