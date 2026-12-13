-- Clean Quest Log: the window's life: rendering from the model, show / hide / toggle, the 0.1 s ticker and 1 s
-- watchdog, the wheel glide, OpenQuest. Creates ns.Input, the table the App files share.
local _, ns = ...
local F = ns.F
local Snap = ns.Snapshot

local I = {}
ns.Input = I

----------------------------------------
-- Rendering everything from the model
----------------------------------------
function ns.ApplyIdeas()
	ns.ApplyFrameIdeas()
	ns.ApplyListIdeas()
	ns.ApplyPageIdeas()
end

function ns.RenderAll()
	if not ns.frame then
		return
	end
	ns.Questie.BecameReady()
	ns.EnsureSelection()
	ns.ApplyIdeas()
	ns.RenderList()
	local opening = ns.pageOpening
	ns.pageOpening = nil
	ns.RenderPage(opening)
	ns.RenderXP()
	ns.RenderDrawer()
	ns.RenderButtons()
end

function ns.OnModel()
	if ns.frame and ns.frame:IsShown() then
		ns.RenderAll()
	end
end

----------------------------------------
-- Show / hide / toggle; the 0.1 s ticker (levels, arrows, buttons) and the 1 s watchdog
----------------------------------------
local ticks = 0

local function tick()
	local f = ns.frame
	if not (f and f:IsShown()) then
		return
	end
	if F.level ~= f:GetFrameLevel() then
		ns.ApplyLevels()
	end
	I.ArrowCheck()
	ns.RenderButtons()
	if ns.Questie.BecameReady() then
		ns.RenderAll()
	end
	-- Questie itself becoming ready (after its database) opens the way to the chain pane (ns.PaneCan).
	local ready = ns.Questie.QuestieReady()
	if ready ~= I.questieReady then
		I.questieReady = ready
		ns.RenderPageHead()
		ns.RenderDrawer()
	end
	ticks = ticks + 1
	if ticks % 10 == 0 then
		Snap.Watchdog()
		ns.CheckChainParty()
	end
end

local function play(kit)
	local id = SOUNDKIT and SOUNDKIT[kit]
	if id and PlaySound then
		pcall(PlaySound, id)
	end
end

local function onShow()
	ns.ApplyLevels()
	ns.pageOpening = true
	ns.JumpChain()
	if Snap.dirty or not ns.M then
		Snap.Rebuild()
	else
		ns.RenderAll()
	end
	ns.SyncDrawer()
	I.questieReady = ns.Questie.QuestieReady()
	I.esc.quiet = false
	I.esc:Show()
	if not I.ticker then
		I.ticker = C_Timer.NewTicker(0.1, tick)
	end
	play("IG_QUEST_LOG_OPEN")
end

local function onHide()
	if I.ticker then
		I.ticker:Cancel()
		I.ticker = nil
	end
	I.esc.quiet = true
	I.esc:Hide()
	I.esc.quiet = false
	I.ClearArrows()
	if ns.Abandon.id then
		ns.Abandon.Close()
	end
	if F.search and F.search:HasFocus() then
		F.search:ClearFocus()
	end
	play("IG_QUEST_LOG_CLOSE")
end
I.OnShow, I.OnHide = onShow, onHide

function ns.Show()
	if ns.frame and not ns.frame:IsShown() then
		ns.frame:Show()
	end
end

function ns.Hide()
	if ns.frame and ns.frame:IsShown() then
		ns.frame:Hide()
	end
end

function ns.Toggle()
	if not ns.frame then
		return
	end
	if ns.frame:IsShown() then
		ns.Hide()
	else
		ns.Show()
	end
end

----------------------------------------
-- The wheel's glide and the thumbs' drag (the list, the page, the chain pane)
----------------------------------------
-- A notch moves the pane's target; the offset eases out (1 - (1 - t)^3) to it over WHEEL_TIME (CQT's 0.2 s) or `dur`; a
-- notch mid-run restarts to the combined target. get() reads the offset; set(v) draws v, returns the kept (clamped).
local WHEEL_TIME = 0.2
local glides, glider = {}, nil
local function glide(self, el)
	local busy = false
	for key, g in pairs(glides) do
		local now = g.get()
		g.t = g.t + el
		local p = math.min(1, g.t / g.dur)
		local v = p >= 1 and g.to or g.from + (g.to - g.from) * (1 - (1 - p) ^ 3)
		if math.abs(g.to - v) < 0.25 then
			v = g.to
		end
		if now ~= g.at then
			glides[key] = nil
		else
			g.at = g.set(v)
			if g.at ~= v or v == g.to then
				glides[key] = nil
			else
				busy = true
			end
		end
	end
	if not busy then
		self:SetScript("OnUpdate", nil)
	end
end

function ns.Glide(key, get, set, d, hi, dur)
	local now = get()
	local g = glides[key]
	if not g or g.at ~= now then
		g = { to = now }
		glides[key] = g
	end
	g.get, g.set, g.at = get, set, now
	g.to = math.max(0, math.min(hi, g.to + d))
	g.dur, g.from, g.t = dur or WHEEL_TIME, now, 0
	glider = glider or CreateFrame("Frame")
	glider:SetScript("OnUpdate", glide)
end

function ns.StopGlide(key)
	glides[key] = nil
end

-- A slim scroll's thumb that drags: a frame (thumb.grip) over the texture, which takes no mouse. While held the offset
-- follows the pointer directly (no glide). info() returns total, H and hi (default total - H), in units.
local GRIP_RAISE = 4 -- above the rows (area + 2) and their buttons (+ 3), under the seams

function ns.ThumbDrag(area, thumb, key, get, set, info)
	local grip = CreateFrame("Frame", nil, area)
	thumb.grip = grip
	grip.raise = GRIP_RAISE
	grip:SetFrameLevel(area:GetFrameLevel() + GRIP_RAISE)
	grip:SetAllPoints(thumb)
	grip:EnableMouse(true)
	grip:Hide()
	local drag
	local function pointer()
		local _, y = GetCursorPosition()
		return y / area:GetEffectiveScale() / ns.Layout.k
	end
	local function stop()
		drag = nil
		grip:SetScript("OnUpdate", nil)
	end
	local function step()
		local down = rawget(_G, "IsMouseButtonDown")
		if not drag or (down and not down("LeftButton")) then
			stop()
			return
		end
		local total, H, hi = info()
		local th = math.max(ns.Layout.thumb.minH, H * H / total)
		if total <= H or H <= th then
			return
		end
		local v = drag.off + (drag.y - pointer()) * (total - H) / (H - th)
		v = math.max(0, math.min(hi or (total - H), v))
		if v ~= get() then
			set(v)
		end
	end
	grip:SetScript("OnMouseDown", function(_, button)
		if button == "LeftButton" then
			ns.StopGlide(key)
			drag = { y = pointer(), off = get() }
			grip:SetScript("OnUpdate", step)
		end
	end)
	grip:SetScript("OnMouseUp", stop)
	grip:SetScript("OnHide", stop)
	return grip
end

function ns.ShowGrip(thumb, on)
	local grip = thumb.grip
	if grip then
		grip:SetFrameLevel(grip:GetParent():GetFrameLevel() + GRIP_RAISE)
		grip:SetShown(on)
	end
end

----------------------------------------
-- The warm-up: the first open's work done ahead, so the chain pane doesn't draw a beat after the window
----------------------------------------
-- With the window closed, once Questie is ready (or WARM_GIVEUP s on) everything is drawn once; polled each WARM_POLL.
----------------------------------------
local WARM_POLL, WARM_GIVEUP = 1, 60

function ns.Prewarm()
	local f = ns.frame
	if not f or f:IsShown() or I.warmed then
		return false
	end
	I.warmed = true
	if Snap.dirty or not ns.M then
		Snap.Rebuild()
	end
	ns.RenderAll()
	return true
end

function I.StartWarmUp()
	if I.warmTicker or I.warmed then
		return
	end
	local waited = 0
	I.warmTicker = C_Timer.NewTicker(WARM_POLL, function()
		waited = waited + WARM_POLL
		if ns.frame and ns.frame:IsShown() then
			return
		end
		if I.warmed or ns.Questie.QuestieReady() or waited >= WARM_GIVEUP then
			I.warmTicker:Cancel()
			I.warmTicker = nil
			ns.Prewarm()
		end
	end)
end

----------------------------------------
-- OpenQuest
----------------------------------------
-- True only when the quest is in the log and is now selected and shown (the window opens, a hiding search is cleared).
function ns.OpenQuest(questID)
	questID = tonumber(questID)
	if not (questID and ns.frame) then
		return false
	end
	if not (C_QuestLog.IsOnQuest and C_QuestLog.IsOnQuest(questID)) then
		return false
	end
	if Snap.dirty or not (ns.M and ns.M.byId[questID]) then
		Snap.Rebuild()
	end
	if not (ns.M and ns.M.byId[questID]) then
		return false
	end
	ns.Show()
	local q = ns.M and ns.M.byId[questID]
	if not q then
		return false
	end
	local S = ns.S
	if (S.q or "") ~= "" and not ns.Logic.SearchHit(q, S.q) then
		ns.ClearSearch()
	end
	ns.RevealZone(q.zone)
	ns.RenderList()
	return ns.SelectQuest(questID, true) and S.sel == questID and ns.frame:IsShown() and true or false
end
