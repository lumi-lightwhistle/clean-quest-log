-- Clean Quest Log: the game's quest panel (QuestMapFrame, Forever's quest log: the world map's side panel) and its quest
-- giver's portrait while the map is docked. A request to show the game's log (a tracker's click, the "!" button, M with
-- the panel's setting on) leaves the panel open on WorldMapFrame, and only the game's own secure code may shut it (QuestMapFrame_OnHide writes
-- the map's state: shut from here it would taint the map, docs/decisions.md). So the dock takes the map whatever the
-- panel's state and parks the panel out of sight: the same size, anchored off the screen; put back where the game had it
-- with the map (or once the game shuts it). The map's right gap (the panel's width while it is open) is
-- measured, not assumed, so the canvas still fills the slot. Never the panel's Show / Hide, never its scripts.
-- Closing the window in combat: only the game's own code may shut its map then, so the close box and L click Blizzard's
-- close button (D.BuildShut); from anything else the map is put away as the panel is and shut once combat ends (MapDockWatch.lua).
local _, ns = ...
local F = ns.F
local D = ns.MapDock

----------------------------------------
-- Parking: the panel and the quest giver's portrait its details page hangs off the map's right edge
-- (QuestFrame_ShowQuestPortrait: QuestModelScene, parented to the map, over our panes otherwise)
----------------------------------------
local parked = {} -- the frames parked, each its own anchors, till it goes back

-- The frames parked while docked: the panel, and the portrait while the map holds it.
local function parkable()
	local p, w, m = D.QuestPanel(), D.Map(), rawget(_G, "QuestModelScene")
	return p, m and w and m.GetParent and m:GetParent() == w and m or nil
end

function D.Parked() -- test hook
	return parked[D.QuestPanel()] ~= nil
end

-- Blizzard's own quest log in view: its panel open on the game's map, neither of them out of sight.
function D.PanelShown()
	local p = D.QuestPanel()
	return p and p:IsVisible() and not (D.IsOff(p) or D.IsOff(D.Map())) and true or false
end

local function park(f)
	if not (f and f:IsShown()) or D.IsOff(f) or ns.Locked(f) then
		return
	end
	local width, height = f:GetSize()
	parked[f] = D.Points(f) -- the game's own anchors (again, if the game set them anew while parked)
	f:SetSize(width, height) -- the size it has now, so nothing inside it lays out again
	D.PutOff(f)
end

-- The map itself off the screen, no blackout: the window went in combat and the game didn't shut it. Again each tick:
-- the game's panel layout moves its open map back.
function D.PutAway(w)
	D.HideChrome(w)
	if not D.IsOff(w) then
		D.NotePlace(w)
		D.PutOff(w)
		D.Unhang(w)
	end
end

-- What an add-on has taken from the parked panel to the map (Leatrix Maps' simple map frame: the search box and the settings button, on its
-- title bar): off the screen as the rest of it.
local function parkStrays(p)
	for _, holder in ipairs({ p, QuestScrollFrame }) do
		for _, f in ipairs({ holder:GetChildren() }) do
			if f:IsVisible() and D.Covers(f) then
				park(f)
			end
		end
	end
end

function D.Park()
	local p, portrait = parkable()
	park(p)
	park(portrait)
	if p and D.IsOff(p) and p:IsShown() then
		parkStrays(p)
	end
end

-- Back where the game had them: those it has shut itself (while docked), or, whole, all of them (the map put back).
function D.Unpark(whole)
	for f, pts in pairs(parked) do
		if whole or not f:IsShown() then
			parked[f] = nil
			if D.IsOff(f) then
				D.SetPoints(f, pts)
			end
		end
	end
end

----------------------------------------
-- The map's own parts while docked
----------------------------------------
-- Frame units from the map's right edge to its canvas's: the scroll container's inset, plus the panel's width while
-- the game has the panel open (measured; the game's 3 and questLogWidth as the fallback).
function D.RightGap(w)
	local c = w.ScrollContainer
	local right, cRight = w:GetRight(), c and c:GetRight()
	if right and cRight then
		local gap = right - cRight
		if gap >= 0 and gap < 1000 then
			return gap
		end
	end
	local p = D.QuestPanel()
	return D.IN_R + (p and p:IsShown() and (w.questLogWidth or 0) or 0)
end

-- What the game shows again of the map's own chrome while docked (SetDisplayState shows the side-panel toggle; the
-- maximised map's sync shows its blackout): hidden again. Docked only.
function D.HideChrome(w)
	for _, part in ipairs({ w.SidePanelToggle, w.BlackoutFrame }) do
		if part and part:IsShown() then
			part:Hide()
		end
	end
end

----------------------------------------
-- The title bar arrow
----------------------------------------
-- Windowed: the user clicks Blizzard's actual button. Moving its holder keeps both buttons and their scripts together.
-- Calling Maximize from Lua taints the canvas. Closing and reopening with miniWorldMap 0 can just reopen the log.

-- The lent arrow at our own button's size (the cog's, lock's and close box's): both hang on the window, so their
-- widths compare directly. The game lays its arrow out late (0 wide when first lent): sized then, from the docked tick.
function D.SizeArrow()
	local a = D.at.had.arrow
	local b = a and a.frame.MaximizeButton
	local have = b and b:GetWidth() * b:GetScale() or 0
	if have > 0 then
		local want = F.maxBtn:GetWidth() / have
		if math.abs(a.frame:GetScale() - want) > 1e-3 then
			a.frame:SetScale(want)
		end
	end
end

function D.LendArrow(w)
	local border, had = w.BorderFrame, D.at.had
	local mm = border and border.MaximizeMinimizeFrame
	local b = mm and mm.MaximizeButton
	if not b or D.Maxed(w) or had.arrow or ns.Locked(mm) then
		return
	end
	had.arrow = { frame = mm, parent = mm:GetParent(), points = D.Points(mm), scale = mm:GetScale(),
		strata = mm:GetFrameStrata(), level = mm:GetFrameLevel(), alpha = mm:GetAlpha() }
	mm:ClearAllPoints()
	mm:SetParent(ns.frame)
	mm:SetPoint("CENTER", F.maxBtn, "CENTER")
	D.SizeArrow()
	-- over the title bar's border, where our own button sits (Window.lua's OVER_F lifts F.arrow on each relayout)
	F.arrow = mm
	mm:SetFrameStrata(F.maxBtn:GetFrameStrata())
	ns.SetTreeLevel(mm, F.maxBtn:GetFrameLevel())
	F.maxBtn:Hide()
	ns.CoverArrow() -- drawn as ours (UI/Frame/Mode.lua)
end

-- In our title bar still: an add-on that lays out the game's own title bar (Leatrix Maps) takes it along, each time the map changes size.
function D.KeepArrow()
	local a = D.at.had.arrow
	if a and select(2, a.frame:GetPoint(1)) ~= F.maxBtn then
		a.points = D.Points(a.frame)
		a.frame:ClearAllPoints()
		a.frame:SetPoint("CENTER", F.maxBtn, "CENTER")
		ns.SetTreeLevel(a.frame, F.maxBtn:GetFrameLevel())
	end
end

-- a: what it had as it was lent (nil: it never was).
function D.ReturnArrow(a)
	if a then
		local mm = a.frame
		mm:ClearAllPoints()
		mm:SetParent(a.parent)
		mm:SetScale(a.scale)
		for _, point in ipairs(a.points) do
			mm:SetPoint(unpack(point))
		end
		mm:SetFrameStrata(a.strata)
		ns.SetTreeLevel(mm, a.level)
		F.arrow = nil
		mm:SetAlpha(a.alpha)
		F.maxBtn:Show()
		ns.CoverArrow()
	end
end

----------------------------------------
-- The close box and the L key: the game shuts its own map (the user, 22 Dec 2026: "Closes fully")
----------------------------------------
-- In combat HideUIPanel is refused to add-on code, not to Blizzard's own on a real press. So while the map is docked a
-- close button of Blizzard's (UIPanelCloseButton, its click script never set here: it shuts its parent, the map) stands
-- in our close box's place, looking the same, and the L key's secure button clicks it too (App/Keys.lua). The window
-- goes with it (PostClick), or alone if the game refused (D.Close puts the map away). Never on a map that isn't docked:
-- disabled then, so L leaves the game's own map open.
function D.BuildShut()
	local w = D.Map()
	if not (w and F.close) then
		return
	end
	local b = CreateFrame("Button", nil, w, "UIPanelCloseButton")
	F.shut = b
	b:SetAlpha(0) -- ours is drawn under it
	F.shutCover = ns.TitleCover(F.close, "GlyphClose", ns.Layout.close.glyph, function()
		return b
	end)
	b:SetAllPoints(F.close)
	b:SetScript("PostClick", function()
		ns.Hide()
	end)
	D.HoldShut(false)
end

-- Ours stays under it on a locked map: a click raises the window over that map (ns.Stack leaves it be).
function D.HoldShut(on)
	if F.shut then
		F.shut:SetEnabled(on)
		F.shut:SetShown(on)
		F.shutCover:SetShown(on)
		F.close:SetShown(not on or ns.Locked(D.Map()))
	end
end

----------------------------------------
-- Put away and back: fn run while the map is shut (a pick's Quest Objectives, App/MapChoice.lua)
----------------------------------------
-- The docked map let go and shut as D.Close does, fn run, then opened again the game's way (D.Open: C_Map.OpenWorldMap,
-- the game's WORLD_MAP_OPEN shows it) at the map it showed, and docked again; the window stays open. Blizzard's quest
-- providers hear CVAR_UPDATE only while the map shows (QuestDataProviderMixin:OnShow / OnHide, forever branch), so a
-- write in fn reaches none of them; the show then rebuilds their pins in the game's own call (MapCanvasMixin:OnShow).
-- Out of combat only, docked and settled; true when fn ran (false: nothing done, or the game kept its map shown and it stays docked).
function D.Cycle(fn)
	local w = D.Map()
	if not (D.Docked() and w:IsShown()) or ns.InCombat() then
		return false
	end
	local view = { ui = w:GetMapID() }
	D.Leave(true)
	local shut = not w:IsShown()
	if shut then
		fn()
	end
	D.Open(view) -- shut: the game's open; still shown (refused): taken again now
	return shut
end
