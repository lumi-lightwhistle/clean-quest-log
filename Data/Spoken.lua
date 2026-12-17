-- Clean Quest Log: the Spoken lookups: its overlay UI when loaded, and whether it would read a quest aloud (asked by
-- UI/Page/ReadAloud.lua).
local _, ns = ...

----------------------------------------
-- Spoken's overlay (VoiceOver.QuestOverlayUI) and Spoken itself, when both have what the page needs
----------------------------------------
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

-- Whether Spoken would play this quest's text (its part and tracker button are on, a voice pack has it).
function ns.SpokenShows(id)
	local ui = spokenUI()
	if not (ui and id) then
		return false
	end
	local ok, shows = ns.CallOut("Spoken", ui.ShowsTrackerButton, ui, id)
	return ok and shows and true or false
end
