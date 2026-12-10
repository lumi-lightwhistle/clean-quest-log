-- Clean Quest Log: namespace, Public, event hub, combat flag, After / Print, public API, slash /cql (PLAN.md 4.1).
-- Saved settings live in Settings/Settings.lua, the ideas in Settings/Ideas.lua.
local ADDON, ns = ...

-- The public table: CleanQuestTracker calls CleanQuestLog.OpenQuest(questID) through pcall (PLAN.md A6).
local API = rawget(_G, "CleanQuestLog") or {}
CleanQuestLog = API
ns.API = API
ns.ADDON = ADDON
API._internal = ns -- for the offline tests only; nothing in the add-on reads it

------------------------------------------------------------------------------------------------------------------------
-- Secret values (R14): every number from the game passes this before arithmetic; a secret skips that update.
------------------------------------------------------------------------------------------------------------------------
function ns.Public(v)
	local secret = rawget(_G, "issecretvalue")
	if secret and v ~= nil then
		local ok, isSecret = pcall(secret, v)
		if not ok or isSecret then
			return nil
		end
	end
	return v
end

------------------------------------------------------------------------------------------------------------------------
-- Events
------------------------------------------------------------------------------------------------------------------------
local handlers = {}
local hub = CreateFrame("Frame")
ns.hub = hub

function ns.On(event, fn)
	if not handlers[event] then
		handlers[event] = {}
		if event ~= "ADDON_LOADED" then
			pcall(hub.RegisterEvent, hub, event)
		end
	end
	local list = handlers[event]
	list[#list + 1] = fn
end

hub:RegisterEvent("ADDON_LOADED")
hub:SetScript("OnEvent", function(_, event, ...)
	if event == "ADDON_LOADED" then
		if ... ~= ADDON then
			return
		end
		ns.LoadSettings()
	end
	local list = handlers[event]
	if list then
		for _, fn in ipairs(list) do
			fn(event, ...)
		end
	end
end)

-- Combat: PLAYER_REGEN_DISABLED can arrive before or after lockdown starts; either one counts (R5).
ns.combat = false
ns.On("PLAYER_REGEN_DISABLED", function()
	ns.combat = true
end)
ns.On("PLAYER_REGEN_ENABLED", function()
	ns.combat = false
end)

function ns.InCombat()
	return InCombatLockdown() or ns.combat
end

function ns.After(seconds, fn)
	C_Timer.After(seconds, fn)
end

function ns.Print(msg)
	local frame = rawget(_G, "DEFAULT_CHAT_FRAME")
	if frame then
		frame:AddMessage(ns.C.code.gold .. "Clean Quest Log:|r " .. tostring(msg))
	else
		print("Clean Quest Log: " .. tostring(msg))
	end
end

------------------------------------------------------------------------------------------------------------------------
-- Public API (PLAN.md 4.12): wired in Core/Input.lua, so a call before PLAYER_LOGIN just answers false.
------------------------------------------------------------------------------------------------------------------------
function API.OpenQuest(questID)
	if ns.OpenQuest then
		return ns.OpenQuest(questID) and true or false
	end
	return false
end

function API.Toggle()
	if ns.Toggle then
		ns.Toggle()
	end
end

------------------------------------------------------------------------------------------------------------------------
-- Slash: /cql toggles; /cql check [questID] prints the in-game self-check (Core/Input.lua).
------------------------------------------------------------------------------------------------------------------------
SLASH_CLEANQUESTLOG1 = "/cql"
SlashCmdList.CLEANQUESTLOG = function(msg)
	msg = tostring(msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
	local cmd, arg = msg:match("^(%S*)%s*(.-)$")
	cmd = (cmd or ""):lower()
	if cmd == "check" then
		if ns.Check then
			ns.Check(tonumber(arg))
		end
	else
		API.Toggle()
	end
end
