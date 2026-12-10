-- Clean Quest Log: the Spoken lookups (PLAN.md 4.6): Spoken's overlay UI when it is loaded, and whether it would
-- read a quest's text aloud. The page's Read aloud button (UI/Page/ReadAloud.lua) asks these.
local _, ns = ...

------------------------------------------------------------------------------------------------------------------------
-- Spoken's overlay (VoiceOver.QuestOverlayUI) and Spoken itself, when both have what the page needs
------------------------------------------------------------------------------------------------------------------------
local function spokenUI()
	local env = rawget(_G, "VoiceOver")
	local ui = type(env) == "table" and rawget(env, "QuestOverlayUI")
	local spoken = rawget(_G, "Spoken")
	if type(ui) == "table" and type(spoken) == "table" and type(spoken.CreateRoundButton) == "function"
		and type(ui.ShowsTrackerButton) == "function" and type(ui.BindPlayButton) == "function" then
		return ui, spoken
	end
	return nil
end
ns.SpokenUI = spokenUI

-- Whether Spoken would play this quest's text (its part and tracker button are on and a voice pack has the line).
function ns.SpokenShows(id)
	local ui = spokenUI()
	if not (ui and id) then
		return false
	end
	local ok, shows = pcall(ui.ShowsTrackerButton, ui, id)
	return ok and shows and true or false
end
