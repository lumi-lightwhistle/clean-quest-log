-- Clean Quest Log: /cql check [questID], the in-game self-check (PLAN.md 4.12, 4.11): the client's APIs, atlases
-- and strings, the window's boxes in pixels against the mock, and the snapshot's report for a quest.
local _, ns = ...
local L = ns.Layout
local F = ns.F
local Snap = ns.Snapshot
local I = ns.Input

------------------------------------------------------------------------------------------------------------------------
-- /cql check [questID]: the in-game self-check (PLAN.md 4.12)
------------------------------------------------------------------------------------------------------------------------
local ATLASES = {
	"QuestLogBackground", "QuestDetailsBackgrounds", "RedButton-Exit", "RedButton-exit-pressed", "RedButton-Highlight",
	"RedButton-Exit-Disabled",
}

local APIS = {
	"C_QuestLog.GetInfo", "C_QuestLog.GetNumQuestLogEntries", "C_QuestLog.GetLogIndexForQuestID",
	"C_QuestLog.GetSelectedQuest", "C_QuestLog.SetSelectedQuest", "C_QuestLog.IsOnQuest", "C_QuestLog.IsComplete",
	"C_QuestLog.ReadyForTurnIn", "C_QuestLog.GetQuestObjectives", "C_QuestLog.GetQuestTagInfo",
	"C_QuestLog.GetQuestWatchType", "C_QuestLog.AddQuestWatch", "C_QuestLog.RemoveQuestWatch",
	"C_QuestLog.IsPushableQuest", "C_QuestLog.SetAbandonQuest", "C_QuestLog.GetAbandonQuest",
	"C_QuestLog.GetAbandonQuestItems", "C_QuestLog.CanAbandonQuest", "C_QuestLog.AbandonQuest",
	"C_QuestLog.RequestLoadQuestByID", "C_QuestLog.GetMaxNumQuestsCanAccept", "C_QuestLog.GetTitleForQuestID",
	"GetQuestLogRewardXP", "HaveQuestRewardData", "GetQuestLogQuestText", "GetNumQuestLogChoices",
	"GetQuestLogChoiceInfo", "GetNumQuestLogRewards", "GetQuestLogRewardInfo", "GetQuestLogRewardMoney",
	"GetQuestLogItemLink", "GetAbandonQuestItems", "QuestLogPushQuest", "QuestUtil.ShareQuest",
	"StaticPopup_Visible", "C_Item.GetItemInfo", "Item.CreateFromItemID", "C_Texture.GetAtlasInfo",
	"NineSliceUtil.GetLayout", "MenuUtil.CreateContextMenu", "SetOverrideBindingClick", "RegisterStateDriver",
	"OpenWorldMap",
	"GetPhysicalScreenSize", "GetQuestDifficultyColor", "issecretvalue",
	"C_CurrencyInfo.GetCoinTextureString", "GetMoneyString",
}

local STRINGS = { "ABANDON_QUEST_CONFIRM", "ABANDON_QUEST_CONFIRM_WITH_ITEMS", "ACCEPT", "CANCEL", "QUEST_TAG_ATLAS",
	"ITEM_QUALITY_COLORS" }

local function lookup(path)
	local v = _G
	for part in path:gmatch("[^%.]+") do
		if type(v) ~= "table" then
			return nil
		end
		v = rawget(v, part)
	end
	return v
end

local function fmt(v)
	return ("%.1f"):format(v)
end

-- A region's box in window units (x, y from the window's top-left, y down), using the window's own scale.
local function box(region)
	local f = ns.frame
	local l, t, r, b = region:GetLeft(), region:GetTop(), region:GetRight(), region:GetBottom()
	if not (l and t and r and b) then
		return nil
	end
	local s = region:GetEffectiveScale() / f:GetEffectiveScale()
	local k = L.k
	return (l * s - f:GetLeft()) / k, (f:GetTop() - t * s) / k, (r - l) * s / k, (t - b) * s / k
end
I.Box = box

local function union(list)
	local x0, y0, x1, y1
	for _, region in ipairs(list) do
		local x, y, w, h = box(region)
		if x then
			x0, y0 = math.min(x0 or x, x), math.min(y0 or y, y)
			x1, y1 = math.max(x1 or x + w, x + w), math.max(y1 or y + h, y + h)
		end
	end
	if not x0 then
		return nil
	end
	return x0, y0, x1 - x0, y1 - y0
end

function ns.CheckLines(questID)
	local out, fails = {}, 0
	local function line(ok, text)
		if ok == false then
			fails = fails + 1
			out[#out + 1] = ns.C.code.fail .. "FAIL|r " .. text
		elseif ok == true then
			out[#out + 1] = ns.C.code.pass .. "ok|r " .. text
		else
			out[#out + 1] = text
		end
	end
	local f = ns.frame
	if not f then
		line(false, "window not built (PLAYER_LOGIN not seen)")
		return out, fails
	end

	-- Atlases (and every one the red buttons, ready icon and tag map need)
	local missing = {}
	local names = {}
	for _, a in ipairs(ATLASES) do
		names[#names + 1] = a
	end
	for _, a in ipairs(ns.RedButtonAtlases()) do
		names[#names + 1] = a
	end
	local tags = rawget(_G, "QUEST_TAG_ATLAS")
	names[#names + 1] = type(tags) == "table" and tags.COMPLETED or "QUEST_TAG_ATLAS.COMPLETED"
	for _, a in ipairs(names) do
		if not ns.HasAtlas(a) then
			missing[#missing + 1] = a
		end
	end
	line(#missing == 0, ("atlases %d/%d%s"):format(#names - #missing, #names,
		#missing > 0 and (": missing " .. table.concat(missing, ", ")) or ""))
	line(not ns.fallbackButtons, ns.fallbackButtons and "red buttons: fell back to UIPanelButtonTemplate"
		or "red buttons: 3-slice atlases")

	-- APIs and global strings
	missing = {}
	for _, name in ipairs(APIS) do
		if lookup(name) == nil then
			missing[#missing + 1] = name
		end
	end
	line(nil, ("APIs %d/%d present%s"):format(#APIS - #missing, #APIS,
		#missing > 0 and (" (absent: " .. table.concat(missing, ", ") .. ")") or ""))
	missing = {}
	for _, name in ipairs(STRINGS) do
		if lookup(name) == nil then
			missing[#missing + 1] = name
		end
	end
	line(#missing == 0, ("global strings %d/%d%s"):format(#STRINGS - #missing, #STRINGS,
		#missing > 0 and (": missing " .. table.concat(missing, ", ")) or ""))
	line(nil, "abandon popup test: " .. (type(rawget(_G, "StaticPopup_Visible")) == "function"
		and "StaticPopup_Visible" or "StaticPopup1..N scan"))

	-- Fonts
	local probe = f:CreateFontString(nil, "OVERLAY")
	local friz = probe:SetFont(ns.FRIZ, 12, "")
	local morpheus = probe:SetFont(ns.MORPHEUS, 12, "")
	line(friz ~= false and morpheus ~= false, ("fonts: Friz %s, Morpheus %s"):format(tostring(friz ~= false),
		tostring(morpheus ~= false)))
	probe:Hide()

	-- Add-ons
	local Q = ns.Questie
	line(nil, ("Questie %s (ready %s, data from %s, contract %d), Spoken %s, rotation %s"):format(
		tostring(Q.Source() ~= nil), tostring(Q.Ready()),
		Q.Source() == "public" and "QuestieDB's API" or tostring(Q.Source() or "nothing"), Q.CONTRACT,
		tostring(rawget(_G, "Spoken") ~= nil or rawget(_G, "VoiceOver") ~= nil), tostring(ns.rotation)))

	-- Boxes: the window must be shown for rects.
	if not f:IsShown() then
		line(nil, "open the window (/cql) and run /cql check again for the measurements")
	else
		local x, y, w, h = box(f)
		-- The chain pane widens the window by dx (build 2): what hangs off its right side moves with it.
		local dx = ns.IsWide() and L.wide.dx or 0
		local winW = L.win.w + dx
		line(math.abs(w - winW) < 0.6 and math.abs(h - L.win.h) < 0.6,
			("window %s x %s units (mock %s x 558%s), k %s, scale %s"):format(fmt(w), fmt(h), fmt(winW),
				dx > 0 and ", pane open" or "", tostring(L.k), fmt(f:GetScale())))
		local tid, tdetail = ns.Theme()
		line(nil, ("theme %s%s (art %s, NineSlice %s)"):format(tid, ns.ThemeOn() and (", " .. tdetail) or "",
			tostring(F.themeArt and F.themeArt:IsShown() or false), tostring(f.NineSlice and f.NineSlice:IsShown())))
		local nine = f.NineSlice
		if nine then
			local top, bottom = {}, {}
			for _, key in ipairs({ "TopLeftCorner", "TopEdge", "TopRightCorner" }) do
				top[#top + 1] = nine[key]
			end
			for _, key in ipairs({ "BottomLeftCorner", "BottomEdge", "BottomRightCorner" }) do
				bottom[#bottom + 1] = nine[key]
			end
			local tx, ty, tw, th = union(top)
			local bx, by, bw, bh = union(bottom)
			-- Texture quads, padding included, so they don't measure k against the mock's visible art; k and the top
			-- drop were fitted on the M1 screenshot (Layout.lua). The quads show the drop applied and the layout used.
			if tx then
				line(nil, ("frame top art (%s, %s) %s x %s, top drop %s"):format(fmt(tx), fmt(ty), fmt(tw), fmt(th),
					fmt(L.topDrop or 0)))
			end
			if bx then
				line(nil, ("frame bottom art (%s, %s) %s x %s, layout %s"):format(fmt(bx), fmt(by), fmt(bw), fmt(bh),
					tostring(nine.layoutType)))
			end
			for _, key in ipairs({ "TopLeftCorner", "TopEdge", "TopRightCorner", "LeftEdge", "RightEdge",
				"BottomLeftCorner", "BottomEdge", "BottomRightCorner" }) do
				local piece = nine[key]
				if piece then
					local px, py, pw, ph = box(piece)
					if px then
						line(nil, ("  %s %s (%s, %s) %s x %s"):format(key, tostring(piece.GetAtlas and piece:GetAtlas()),
							fmt(px), fmt(py), fmt(pw), fmt(ph)))
					end
				end
			end
		end
		if F.close then
			local cx, cy, cw, ch = box(F.close)
			line(math.abs(cx - L.close.x - dx) < 0.6 and math.abs(cy - L.close.y) < 0.6 and math.abs(cw - L.close.w) < 0.6,
				("close box (%s, %s) %s x %s (mock %s, 4.5, 21 x 21)"):format(fmt(cx), fmt(cy), fmt(cw), fmt(ch),
					fmt(L.close.x + dx)))
			local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("RedButton-Exit")
			if info then
				line(nil, ("close atlas native %d x %d"):format(info.width or 0, info.height or 0))
			end
		end
		local title = f.TitleContainer and f.TitleContainer.TitleText
		if title then
			local tx, ty, tw = box(title)
			if tx then
				local mid = tx + tw / 2
				line(math.abs(mid - winW / 2) < 1 and math.abs(ty - L.title.y) < 1,
					("title centre %s, top %s (mock %s, %s)"):format(fmt(mid), fmt(ty), fmt(winW / 2), fmt(L.title.y)))
			end
		end
		local function check(name, region, b)
			local rx, ry, rw, rh = box(region)
			if not rx then
				return
			end
			local ok = math.abs(rx - b.x) < 0.6 and math.abs(ry - b.y) < 0.6 and (not b.w or math.abs(rw - b.w) < 0.6)
				and (not b.h or math.abs(rh - b.h) < 0.6)
			line(ok, ("%s (%s, %s) %s x %s"):format(name, fmt(rx), fmt(ry), fmt(rw), fmt(rh)))
		end
		check("list", F.list, L.list)
		check("page", F.page, L.page)
		local H = L.head
		check("list header", F.listHead, { x = L.listHead.x, y = H.y, w = L.listHead.w, h = H.cap + H.line })
		check("page header", F.pageHead, { x = L.pageHead.x, y = H.y, w = L.pageHead.w, h = H.cap + H.line })
		check("cog", F.cog, { x = L.cog.x + dx, y = L.cog.y, w = L.cog.w, h = L.cog.h })
		if ns.ThemeOn() and F.xpf then
			check("xp rim", F.xpf.rim, L.xpf.rim) -- the painted bar (XP bar FINAL)
		else
			check("xp bar", F.xp.bar, L.xpb)
		end
		check("abandon", F.abandon, { x = L.buttons.abandon.x, y = L.buttons.y, w = L.buttons.abandon.w, h = L.buttons.h })
		check("button strip", F.pageStrip, L.strip)
		check("footer", F.footer, L.foot)
		if dx > 0 then
			check("chain pane", F.drawer, L.wing)
			check("tray", F.tray, L.tray)
		else
			line(nil, "chain pane shut (open it with Map for its boxes)")
		end

		-- Absolute size (4.2): p = physical height / UIParent height; the window in screen pixels from the top-left.
		local pw, ph = GetPhysicalScreenSize()
		local uh = UIParent:GetHeight()
		local p = ph / uh
		local px1 = ph / (uh * UIParent:GetEffectiveScale()) -- pixels per scale-1 unit
		local es = f:GetEffectiveScale()
		local sh = uh * UIParent:GetEffectiveScale()
		local x0 = f:GetLeft() * es * px1
		local y0 = (sh - f:GetTop() * es) * px1
		local wpx, hpx = f:GetWidth() * es * px1, f:GetHeight() * es * px1
		line(nil, ("screen %d x %d px, UIParent %s x %s units, p = %.4f px per unit"):format(pw, ph,
			fmt(UIParent:GetWidth()), fmt(uh), p))
		line(math.abs(wpx - winW * p) < p and math.abs(hpx - 558 * p) < p,
			("window in pixels: origin (%.1f, %.1f), size %.1f x %.1f (expected %.1f x %.1f)"):format(x0, y0, wpx, hpx,
				winW * p, 558 * p))
		line(nil, ("anchors in pixels: list left %.1f, list top %.1f, page right %.1f, buttons %.1f-%.1f"):format(
			x0 + 6.1 * p, y0 + 66 * p, x0 + 828.2 * p, y0 + 533.2 * p, y0 + 552.6 * p))
		line(nil, "now take the screenshot without moving the window")
	end

	-- The two unknowns of 4.11 and the snapshot
	local lines = Snap.Report(questID)
	for _, l in ipairs(lines) do
		line(nil, l)
	end
	line(nil, ("GetQuestLogRewardXP by selection: %s (set from this report)"):format(tostring(Snap.xpBySelect)))
	return out, fails
end

-- Prints the check and saves this run, colour codes stripped, through ns.SaveChecks (Settings keeps the last five in
-- CleanQuestLogDB.checks, written to disk on /reload or logout), so the results can be read without copying chat.
function ns.Check(questID)
	local out, fails = ns.CheckLines(questID)
	for _, l in ipairs(out) do
		ns.Print(l)
	end
	local summary = fails == 0 and "check: all pass" or ("check: %d failed"):format(fails)
	ns.Print(fails == 0 and (ns.C.code.pass .. summary .. "|r") or (ns.C.code.fail .. summary .. "|r"))
	local plain = {}
	for i, l in ipairs(out) do
		plain[i] = (l:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
	end
	plain[#plain + 1] = summary
	ns.SaveChecks({ quest = questID, time = date and date("%Y-%m-%d %H:%M:%S") or nil, lines = plain })
end
