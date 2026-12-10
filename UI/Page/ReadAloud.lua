-- Clean Quest Log: the page's Read aloud button (PLAN.md 4.6): Spoken's own round Play button beside the title,
-- bound to the quest, with the mock's toast and tooltip.
local _, ns = ...
local L = ns.Layout
local F = ns.F
local K = ns.PageKit -- created in UI/Page/PagePane.lua

local U = ns.U

------------------------------------------------------------------------------------------------------------------------
-- Read aloud: Spoken's own round Play button (PLAN.md 4.6, CQT TrackerSpoken.lua, Kerzo puenteSpoken.lua), shown
-- only when Spoken is loaded and has audio for the quest
------------------------------------------------------------------------------------------------------------------------
local function speaking(ui, b)
	if type(ui.StateOf) == "function" then
		local ok, state = pcall(ui.StateOf, ui, b.questID)
		return ok and state == "stop"
	end
	return b.soundData ~= nil
end

local function readTip(self)
	ns.Tip(self, "Read aloud", { { key = "Plays the quest text", dim = true } })
end

-- The button for quest q (made on first use), bound to it; nil when Spoken can't play it.
local function playButton(q)
	local ui, spoken = ns.SpokenUI()
	if not (ui and ns.SpokenShows(q.id)) then
		return nil
	end
	local B = F.pageBlocks
	if B.play == nil then
		local ok, b = pcall(spoken.CreateRoundButton, spoken, F.pageContent, "play")
		if not (ok and type(b) == "table" and b.SetScript) then
			B.play = false
			return nil
		end
		b:Hide() -- shown by the title block once bound
		b.setPlayState = ui.FollowQueue
		ns.LevelNew(b)
		B.play = b
	end
	local b = B.play
	if not b then
		return nil
	end
	b:SetSize(U(L.play.size), U(L.play.size))
	if b.cqlQuest ~= q.id then
		b.soundData = nil
		b.cqlQuest = q.id
	end
	b.questID = q.id
	if not pcall(ui.BindPlayButton, ui, b, q.id, q.title or "", "Clean Quest Log's page") then
		return nil
	end
	-- Spoken's click (play, stop, replay), then the mock's toast when a line starts; the mock's tooltip.
	local bound = b:GetScript("OnClick")
	b:SetScript("OnClick", function(self, ...)
		local before = speaking(ui, self)
		if bound then
			pcall(bound, self, ...) -- Spoken's own click; a failure there stays out of our button
		end
		if not before and speaking(ui, self) then
			ns.Toast("Reading the quest text aloud")
		end
	end)
	b:SetScript("OnEnter", readTip)
	b:SetScript("OnLeave", GameTooltip_Hide)
	if type(ui.SetPlayButtonState) == "function" then
		pcall(ui.SetPlayButtonState, ui, b)
	end
	return b
end
K.PlayButton = playButton
