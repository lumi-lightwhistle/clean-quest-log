-- Clean Quest Log: the quest's buttons (Abandon / Track / Share) on the page's strip, and their states; with another step
-- of the chain on the page (UI/Page/PageStep.lua) one in their place, "Back to your step". Track and Share are the quest
-- actions the list's rows share (Data/QuestActions.lua); the popup is UI/Popups/Abandon.lua.
local _, ns = ...
local L = ns.Layout
local F = ns.F

-- None while the page shows the settings' example quest: no button acts on the quest under it.
local function selectedId()
	local S, M = ns.S, ns.M
	return not ns.ExampleQuest() and S.sel and M and M.byId[S.sel] and S.sel or nil
end

----------------------------------------
-- Building
----------------------------------------
-- One bar (round 39, the user's pick, 21 Dec 2026, docs/decisions/page.md): three red thirds edge to edge, caps only at
-- the bar's two ends (noL / noR: none that side, the middle runs to the edge), the art drawn past the box by its clear
-- margins (L.buttons.clear: top and foot, shares of its height, measured on today's buttons; `s`, the caps' outer side,
-- a share of their width: the user, 21 Dec, saw gaps at both ends) so the red fills it, flush with the page above, the
-- footer below and the window's edges; at each join a line, dark on the left third's edge and light on the right's
-- (`join` wide each, 1 in from the top and foot).
local function shape(b, noL, noR)
	local s = b.slices
	if not s then -- the UIPanelButtonTemplate fallback: as it comes
		return
	end
	local B, U = L.buttons, ns.U
	local th = B.h / (1 - B.clear.t - B.clear.b) -- the art's height
	local up, down = U(B.clear.t * th), U(B.clear.b * th)
	local l, c, r = s[1], s[2], s[3]
	local cw = l:GetWidth() * th / B.h -- the caps keep the art's aspect
	local side = B.clear.s * cw
	for _, t in ipairs({ l, c, r, b.hl }) do
		t:ClearAllPoints()
	end
	l:SetPoint("TOPLEFT", b, "TOPLEFT", -side, up)
	l:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", -side, -down)
	r:SetPoint("TOPRIGHT", b, "TOPRIGHT", side, up)
	r:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", side, -down)
	l:SetWidth(cw)
	r:SetWidth(cw)
	c:SetPoint("TOPLEFT", noL and b or l, noL and "TOPLEFT" or "TOPRIGHT", 0, noL and up or 0)
	c:SetPoint("BOTTOMRIGHT", noR and b or r, noR and "BOTTOMRIGHT" or "BOTTOMLEFT", 0, noR and -down or 0)
	l:SetShown(not noL)
	r:SetShown(not noR)
	b.hl:SetPoint("TOPLEFT", b, "TOPLEFT", noL and 0 or -side, up)
	b.hl:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", noR and 0 or side, -down)
end

-- A greyed third keeps the lit art's gold rims (the user, 21 Dec 2026: the grey ones made Share look "lost a pixel in
-- height"): strips of the enabled art's own top and bottom rows (L.buttons.rim, shares of its height), over each shown
-- slice's grey ones while the button is off. No atlas info (a fallback button): none.
local RIM_ART = { "128-RedButton-Left", "_128-RedButton-Center", "128-RedButton-Right" }

local function rims(b)
	local info = C_Texture and C_Texture.GetAtlasInfo
	if not (b.slices and info) then
		return
	end
	local B = L.buttons
	local R, th = B.rim, B.h / (1 - B.clear.t - B.clear.b) -- the art's height (shape)
	b.rims = {}
	for i, slice in ipairs(b.slices) do
		local a = slice:IsShown() and info(RIM_ART[i])
		if a and (a.file or a.filename) then
			local l, r = a.leftTexCoord or 0, a.rightTexCoord or 1
			local t, btm = a.topTexCoord or 0, a.bottomTexCoord or 1
			for _, edge in ipairs({ { "TOP", t, t + R.t * (btm - t), R.t }, { "BOTTOM", btm - R.b * (btm - t), btm, R.b } }) do
				local x = b:CreateTexture(nil, "BACKGROUND", nil, 1)
				x:SetTexture(a.file or a.filename)
				x:SetTexCoord(l, r, edge[2], edge[3])
				x:SetPoint(edge[1] .. "LEFT", slice, edge[1] .. "LEFT", 0, 0)
				x:SetPoint(edge[1] .. "RIGHT", slice, edge[1] .. "RIGHT", 0, 0)
				x:SetHeight(ns.U(th * edge[4]))
				x:Hide()
				b.rims[#b.rims + 1] = x
			end
		end
	end
end

-- ns.SetActive, and the rims shown while the button is off (set only when that changes: the 0.1 s poll).
local function setActive(b, on)
	ns.SetActive(b, on)
	local off = not b.active
	if b.rims and b.rimsOff ~= off then
		b.rimsOff = off
		for _, x in ipairs(b.rims) do
			x:SetShown(off)
		end
	end
end

local function joinLine(b, right)
	local B = L.buttons
	local t = b:CreateTexture(nil, "ARTWORK", nil, 1)
	t:SetTexture("Interface\\Buttons\\WHITE8X8")
	ns.PaintVertex(t, right and ns.C.barJoinDark or ns.C.barJoinLight)
	local x = right and -ns.U(B.join) or 0
	t:SetPoint("TOPLEFT", b, right and "TOPRIGHT" or "TOPLEFT", x, -ns.U(1))
	t:SetPoint("BOTTOMLEFT", b, right and "BOTTOMRIGHT" or "BOTTOMLEFT", x, ns.U(1))
	t:SetWidth(ns.U(B.join))
	return t
end

function ns.BuildButtons()
	local f = ns.frame
	local B = L.buttons
	local function make(box, text, left, right) -- left, right: another third on that side
		local b = ns.RedButton(F.pageStrip, box.w, B.h, text, B.font, left, right)
		b.keepRim = true -- greyed in a look's own colours: its rim stays lit too (Core/ButtonArt.lua)
		shape(b, b.noL, b.noR)
		rims(b)
		ns.Paint(function() -- the game's art's rims, only over the game's art
			for _, x in ipairs(b.rims or {}) do
				x:SetAlpha(ns.C.art.btn and 0 or 1)
			end
		end)
		ns.Place(b, f, box.x, B.y, box.w, B.h)
		b.joins = { left = left and joinLine(b, false) or nil, right = right and joinLine(b, true) or nil }
		return b
	end
	F.abandon = make(B.abandon, "Abandon", false, true)
	F.track = make(B.track, "Track", true, true)
	F.share = make(B.share, "Share", true, false)
	F.stepBack = make(B.stepBack, "Back to your step", false, false)
	F.stepBack:Hide()
	F.stepBack:SetScript("OnClick", ns.LeaveStep)
	F.abandon:SetScript("OnClick", function()
		ns.Abandon.Open(selectedId())
	end)
	F.track:SetScript("OnClick", function()
		ns.ToggleTrack(selectedId())
	end)
	F.share:SetScript("OnClick", function()
		ns.ShareQuest(selectedId())
	end)

	ns.BuildPopup(f)
end

-- Enabled states and the Track label: on show, a new selection, the events below and ns.ButtonsTick.
function ns.RenderButtons()
	local A = ns.Abandon
	if not F.abandon then
		return
	end
	local id = selectedId()
	local step = not ns.ExampleQuest() and ns.StepOnPage() ~= nil
	F.stepBack:SetShown(step)
	for _, b in ipairs({ F.abandon, F.track, F.share }) do
		b:SetShown(not step)
	end
	local combat = ns.InCombat()
	local stock = ns.StockAbandonShown()
	setActive(F.abandon, id and not combat and not stock and not A.id)
	setActive(F.track, id ~= nil and (ns.CanUntrack() or not ns.IsTracked(id)))
	ns.SetLabel(F.track, ns.IsTracked(id) and "Untrack" or "Track")
	setActive(F.share, id and not combat and ns.CanShare(id))
	if A.id and F.popup:IsShown() then
		if stock then
			A.Close()
			return
		end
		ns.SetActive(F.popup.accept, A.named and not combat)
	end
end

-- The ticker's check (App/Lifecycle.lua, while the window shows): the game's own abandon popup comes and goes with no
-- event, so the buttons redraw when it does; all else they show has its event below, or the selection's redraw.
local stockWas
function ns.ButtonsTick()
	local stock = ns.StockAbandonShown()
	if stock ~= stockWas then
		stockWas = stock
		ns.RenderButtons()
	end
end

for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "GROUP_ROSTER_UPDATE",
	"QUEST_WATCH_LIST_CHANGED" }) do
	ns.On(event, function()
		if ns.Snapshot.Shown() then -- show draws them
			ns.RenderButtons()
		end
	end)
end
