-- Clean Quest Log: the toolbar: All tab, count pill, search box and the cog (PLAN.md 4.4, 4.12); the cog's menu is
-- in Settings/Ideas.lua.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local Logic = ns.Logic
local F = ns.F

local TAB = "Interface\\QuestFrame\\UI-QuestLogSortTab-"
local PLUS, MINUS = "Interface\\Buttons\\UI-PlusButton-UP", "Interface\\Buttons\\UI-MinusButton-UP"
local PLUS_HI = "Interface\\Buttons\\UI-PlusButton-Hilight"

local U = ns.U

------------------------------------------------------------------------------------------------------------------------
-- Building and rendering (PLAN.md 4.4); the cog's menu is in Settings/Ideas.lua
------------------------------------------------------------------------------------------------------------------------
function ns.BuildToolbar()
	local f = ns.frame

	-- All tab: the sort tab 3-slice, plus/minus icon at x 9, "All" 12.5 gold.
	local all = CreateFrame("Button", nil, f)
	F.all = all
	ns.PlaceBox(all, f, L.all)
	local h = L.all.h
	local cap = L.all.capW * h / 32
	local l = all:CreateTexture(nil, "BACKGROUND")
	l:SetTexture(TAB .. "Left")
	l:SetPoint("TOPLEFT")
	l:SetPoint("BOTTOMLEFT")
	l:SetWidth(U(cap))
	local r = all:CreateTexture(nil, "BACKGROUND")
	r:SetTexture(TAB .. "Right")
	r:SetPoint("TOPRIGHT")
	r:SetPoint("BOTTOMRIGHT")
	r:SetWidth(U(cap))
	local m = all:CreateTexture(nil, "BACKGROUND")
	m:SetTexture(TAB .. "Middle")
	m:SetPoint("TOPLEFT", l, "TOPRIGHT")
	m:SetPoint("BOTTOMRIGHT", r, "BOTTOMLEFT")
	local icon = all:CreateTexture(nil, "ARTWORK")
	all.icon = icon
	icon:SetSize(U(L.all.icon.w), U(L.all.icon.h))
	icon:SetPoint("LEFT", all, "LEFT", U(L.all.padL), U(L.all.padB / 2))
	icon:SetTexture(PLUS)
	local hi = all:CreateTexture(nil, "HIGHLIGHT")
	hi:SetTexture(PLUS_HI)
	hi:SetBlendMode("ADD")
	hi:SetAllPoints(icon)
	all.label = ns.Text(all, L.all.font, C.gold)
	all.label:SetPoint("LEFT", icon, "RIGHT", U(L.all.gap), 0)
	all.label:SetText("All")
	all:SetScript("OnClick", function()
		if ns.ToggleAll then
			ns.ToggleAll()
		end
	end)

	-- Count pill: InsetFrameTemplate3.
	local pill = CreateFrame("Frame", nil, f, "InsetFrameTemplate3")
	F.pill = pill
	pill:EnableMouse(true)
	pill.text = ns.Text(pill, L.pill.font, C.pill)
	pill.readyIcon = pill:CreateTexture(nil, "OVERLAY")
	ns.ReadyIcon(pill.readyIcon)
	pill.readyIcon:SetSize(U(L.pill.ready.w), U(L.pill.ready.h))
	pill.readyText = ns.Text(pill, L.pill.font, C.ice)
	pill:SetScript("OnEnter", function(self)
		local M = ns.M
		if M then
			ns.Tip(self, "Quest log", {
				{ key = "Quests", value = M.count .. " of " .. M.max },
				{ key = "Ready to turn in", value = tostring(M.readyN) },
			})
		end
	end)
	pill:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)

	-- Search box: Blizzard's SearchBoxTemplate.
	local sb = CreateFrame("EditBox", "CleanQuestLogSearchBox", f, "SearchBoxTemplate")
	F.search = sb
	sb:SetAutoFocus(false)
	sb:SetSize(U(L.search.w), U(L.search.h))
	sb:SetFont(ns.FRIZ, U(L.search.font), "")
	sb:SetTextColor(1, 1, 1)
	-- Inside the mock's box: glass, text and placeholder at the mock's insets (the frame starts artL right of the box).
	local s = L.search
	if sb.searchIcon then
		sb.searchIcon:ClearAllPoints()
		sb.searchIcon:SetSize(U(s.icon.w), U(s.icon.w))
		sb.searchIcon:SetPoint("LEFT", sb, "LEFT", U(s.icon.x - s.artL), 0)
	end
	sb:SetTextInsets(U(s.textL - s.artL), U(s.textR), 0, 0)
	if sb.Instructions then
		sb.Instructions:SetText("Search")
		sb.Instructions:SetFont(ns.FRIZ, U(s.font), "")
		sb.Instructions:SetTextColor(s.hint[1], s.hint[2], s.hint[3])
		sb.Instructions:ClearAllPoints()
		sb.Instructions:SetPoint("TOPLEFT", sb, "TOPLEFT", U(s.textL - s.artL), 0)
		sb.Instructions:SetPoint("BOTTOMRIGHT", sb, "BOTTOMRIGHT", -U(s.textR), 0)
	end
	sb:HookScript("OnTextChanged", function(self)
		if ns.SetSearch then
			ns.SetSearch(self:GetText() or "")
		end
	end)
	sb:SetScript("OnEscapePressed", function(self)
		if (self:GetText() or "") ~= "" then
			self:SetText("")
		else
			self:ClearFocus()
		end
	end)
	sb:SetScript("OnEnterPressed", function(self)
		self:ClearFocus()
	end)
	if sb.clearButton then
		sb.clearButton:HookScript("OnClick", function()
			sb:SetText("")
			sb:SetFocus()
		end)
	end

	-- Cog: CleanQuestTracker's Settings.tga on a dark slot.
	local cog = CreateFrame("Button", nil, f)
	F.cog = cog
	ns.PlaceBox(cog, f, L.cog)
	local slot = cog:CreateTexture(nil, "BACKGROUND")
	slot:SetAllPoints(cog)
	slot:SetColorTexture(C.cogSlot[1], C.cogSlot[2], C.cogSlot[3], 1)
	local inner = cog:CreateTexture(nil, "BORDER")
	inner:SetPoint("TOPLEFT", U(1), -U(1))
	inner:SetPoint("BOTTOMRIGHT", -U(1), U(1))
	inner:SetColorTexture(C.cogInner[1], C.cogInner[2], C.cogInner[3], 1)
	local gear = cog:CreateTexture(nil, "ARTWORK")
	ns.Media(gear, "Cog")
	gear:SetPoint("TOPLEFT", U(L.cog.gear), -U(L.cog.gear))
	gear:SetPoint("BOTTOMRIGHT", -U(L.cog.gear), U(L.cog.gear))
	gear:SetVertexColor(C.cogGear[1], C.cogGear[2], C.cogGear[3])
	cog.gear = gear
	local glow = cog:CreateTexture(nil, "HIGHLIGHT")
	ns.Media(glow, "Cog")
	glow:SetAllPoints(gear)
	glow:SetBlendMode("ADD")
	glow:SetAlpha(0.3)
	cog:SetScript("OnEnter", function(self)
		ns.Tip(self, "Settings", { { key = "Clean Quest Log options", dim = true } })
	end)
	cog:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	cog:SetScript("OnClick", function(self)
		if ns.OpenIdeaMenu then
			ns.OpenIdeaMenu(self)
		end
	end)
end

-- Pill, All icon and search box placement for the current model and ideas.
function ns.RenderToolbar(allOn)
	local M = ns.M
	local pill = F.pill
	local tidy, badge = ns.Idea("tidy"), ns.Idea("badge")
	local count = M and (M.count .. "/" .. M.max) or "0/0"
	local readyN = M and M.readyN or 0
	local p = L.pill
	pill.text:ClearAllPoints()
	pill.readyIcon:ClearAllPoints()
	pill.readyText:ClearAllPoints()
	pill:ClearAllPoints()
	if tidy then
		pill.text:SetText(C.code.gold .. "Quests|r " .. count)
		local w = pill.text:GetStringWidth() / L.k
		local showReady = not badge
		pill.readyIcon:SetShown(showReady)
		pill.readyText:SetShown(showReady)
		local extra = 0
		if showReady then
			pill.readyText:SetText(tostring(readyN))
			extra = p.ready.ml + p.ready.w + p.ready.gap + pill.readyText:GetStringWidth() / L.k
		end
		local total = w + extra + 2 * (p.pad + p.cap)
		pill:SetSize(U(total), U(p.h))
		pill:SetPoint("TOPRIGHT", ns.frame, "TOPRIGHT", -U(p.right), -U(p.y))
		pill.text:SetPoint("LEFT", pill, "LEFT", U(p.pad + p.cap), 0)
		if showReady then
			pill.readyIcon:SetPoint("LEFT", pill.text, "RIGHT", U(p.ready.ml), 0)
			pill.readyText:SetPoint("LEFT", pill.readyIcon, "RIGHT", U(p.ready.gap), 0)
		end
	else
		local text = "Quests " .. count
		if not badge then
			text = text .. " \194\183 " .. C.code.ice .. readyN .. " ready|r"
		end
		pill.text:SetText(text)
		pill.readyIcon:Hide()
		pill.readyText:Hide()
		ns.PlaceBox(pill, ns.frame, L.pillOld)
		pill.text:SetPoint("CENTER", pill, "CENTER", 0, 0)
	end
	if allOn ~= nil then
		F.all.icon:SetTexture(allOn and MINUS or PLUS)
	end
	local search = ns.Idea("search")
	F.search:SetShown(search)
	local s = L.search
	ns.Place(F.search, ns.frame, (tidy and s.x or s.xOld) + s.artL, s.y, s.w - s.artL - s.artR, s.h)
	if not search then
		F.search:ClearFocus()
		if (F.search:GetText() or "") ~= "" then
			F.search:SetText("") -- a hidden box mustn't keep filtering the list
		end
	end
end
