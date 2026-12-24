-- Clean Quest Log: the hand on the settings' controls (round 75, 24 Dec 2026, docs/decisions/settings-feel.md). A control acts as the
-- button goes down; slid off before letting go, it goes back; one that can't be taken back (Done, Reset) waits for the release.
-- The wheel and the arrow keys change what is under the pointer (the keys rest in a fight). Undo, beside Done, takes back the
-- last change: all of a drag, or of a run of the wheel or a key on one control, is one.
local _, ns = ...
local K = ns.Opt

----------------------------------------
-- A press, held
----------------------------------------
-- While the button is held on b: K.held = { b, spec and before (the settings as they were; none: nothing changes till the
-- release), move(h) at once and each frame, up(h) at the end, done(h) after it }. What the pointer passes over meanwhile is
-- not tried.
local hand = CreateFrame("Frame")

local function follow()
	local h = K.held
	if not h then
		hand:SetScript("OnUpdate", nil)
	elseif IsMouseButtonDown and not IsMouseButtonDown("LeftButton") and h.old then
		K.LetGo() -- let go where the game didn't say so (another window)
	else
		h.old = true
		if h.move then
			h.move(h)
		end
	end
end

-- b let go (nil: whatever is held).
function K.LetGo(b)
	local h = K.held
	if not h or b and h.b ~= b then
		return
	end
	hand:SetScript("OnUpdate", nil)
	if h.up then
		ns.Try("settings press", h.up, h)
	end
	K.held = nil
	if h.before then
		K.Changed(h.spec, h.before)
	end
	if h.done then
		h.done(h)
	end
	K.Refresh()
	K.Aim()
end

local guarded = ns.Guard("settings press", follow, function()
	K.LetGo()
end)

function K.Grab(b, h)
	K.LetGo()
	h.b = b
	K.held = h
	K.Untip()
	hand:SetScript("OnUpdate", guarded)
	if h.move then
		h.move(h)
	end
end

-- Button b acts as the button goes down: down() gives what K.Grab takes, or nil. click: the same whole, for a click with no
-- press before it (from code).
function K.Presses(b, down, click)
	local pressed
	b:SetScript("OnMouseDown", function(self, button)
		if button == "LeftButton" then
			pressed = true
			local ok, h = ns.Try("settings press", down, self)
			if ok and h then
				K.Grab(self, h)
			end
		end
	end)
	b:SetScript("OnMouseUp", function(self, button)
		if button == "LeftButton" then
			K.LetGo(self)
		end
	end)
	b:SetScript("OnClick", function(self)
		if not pressed then
			click(self)
		end
		pressed = nil
	end)
	b:HookScript("OnHide", function(self)
		K.LetGo(self)
	end)
end

-- What a press on a control of `spec` holds: at() says which value the pointer is on, each frame (nil: none, and what was there
-- before comes back); up() at the end.
function K.HoldPick(spec, at, up)
	local h, now = { spec = spec, before = not spec.tab and ns.SettingsNow(spec) or nil, up = up }, K.Value(spec)
	function h.move()
		local v = at()
		if v ~= now then
			now = v
			if v ~= nil then
				K.Set(spec, v)
			elseif h.before then
				K.PutBack(spec, ns.SettingsSince(h.before))
			end
			K.Refresh()
		end
	end
	return h
end

-- A press that only shows until it is let go: dn, its spring, follows the pointer off it and back.
function K.PressIn(b, dn)
	b:HookScript("OnMouseDown", function(self, button)
		if button == "LeftButton" and self.can ~= false then
			dn:Go(1)
			K.Grab(self, { move = function()
				dn:Go(K.Over(self) and 1 or 0)
			end, up = function()
				dn:Go(0)
			end })
		end
	end)
	b:HookScript("OnMouseUp", function(self)
		K.LetGo(self)
	end)
	b:HookScript("OnHide", function(self)
		K.LetGo(self)
	end)
end

----------------------------------------
-- Undo: the last change, whole
----------------------------------------
-- { spec, before, since (what ns.PutSettings takes), by (the control it is a run of nudges on), now (as it left them), was (the
-- change before it) }
local last

-- What was changed since `before`, if anything, is what Undo takes back.
function K.Changed(spec, before, by)
	local since, was = ns.SettingsSince(before), last
	if by and last and last.by == by then
		was = last.was
		last = was -- a run back where it began is no change: the one before it is the last again
	end
	if since then
		if was then
			was.was = nil
		end
		last = { spec = spec, before = before, since = since, by = by, now = ns.SettingsNow(spec), was = was }
	end
end

-- fn() as one change; by: a nudge of that control, one with the nudges of it just before.
function K.Change(spec, fn, by)
	if K.held and K.held.before or spec.tab then
		fn()
		return
	end
	local run = by and last and last.by == by
	local before = run and last.before or ns.SettingsNow(spec)
	fn()
	K.Changed(spec, before, by)
end

-- The run is over: the next nudge is a change of its own.
function K.EndRun()
	if last then
		last.by = nil
	end
end

function K.CanUndo()
	return last ~= nil
end

-- since: what ns.SettingsSince gave (nil: nothing).
function K.PutBack(spec, since)
	if since then
		K.Kept()
		if since.held ~= nil then -- what isn't ours alone to save (the map's icons): put back the way it was picked
			spec.set(since.held)
		end
		ns.PutSettings(since)
	end
end

function K.Undo()
	local u = last
	last = nil
	if u then
		K.PutBack(u.spec, u.since)
		K.Refresh()
	end
end

-- The settings open again: changed elsewhere meanwhile, there is nothing to take back.
function K.CheckUndo()
	if last and ns.SettingsSince(last.now) then
		last = nil
	end
end

-- Saved for good, or left with its theme: nothing to take back.
function K.NoUndo()
	last = nil
end

----------------------------------------
-- The wheel and the arrow keys
----------------------------------------
-- c: the control under the pointer (nil or false: none).
function K.Under(c)
	K.under = c or nil
	ns.Input.ArrowCheck()
end

local function rests(c)
	return K.held or c.cover and c.cover:IsShown() or K.ThemeAsked()
end

-- d steps on in control c; keys: by an arrow key (c.Next: its value then, nil when it takes none).
function K.Nudge(c, d, keys)
	local spec = c.spec
	if rests(c) then
		return
	end
	local v = c.Next(d, keys)
	if v ~= nil and v ~= K.Value(spec) then
		K.Pick(spec, v, c)
	end
end

-- Part b of row r is (a part of) control c: the row stays pointed at, the wheel and the keys are c's. still: not the wheel (the
-- pictures).
function K.Takes(r, b, c, still)
	K.PassHover(r, b)
	b:HookScript("OnEnter", function()
		K.Under(c)
	end)
	b:HookScript("OnLeave", function()
		K.Under(r.Enter and K.Over(r) and r.only)
	end)
	if r.hot then
		r.only = (r.only == nil or r.only == c) and c -- two of them: neither is the row's
	end
	if not still then
		b:EnableMouseWheel(true)
		b:SetScript("OnMouseWheel", function(_, d)
			K.Nudge(c, d)
		end)
	end
end

-- What the arrow keys are for now (App/Keys.lua asks): nil nothing, 1 a row of choices, else how many there are to a line.
function K.KeysFor()
	local c = K.under
	if not (c and c.Next and c:IsVisible()) or rests(c) then
		return nil
	end
	return c.line or 1
end

-- An arrow key: `dx` along, `dy` a line down.
function K.Key(dx, dy)
	local c = K.under
	if c and c.Next then
		K.Nudge(c, dx + dy * (c.line or 0), true)
	end
end
