-- A stand-in for the WoW client API, enough to load Clean Quest Log outside the game and test it (tests/run.lua).
-- It is not an emulator. Frames keep what the tests read (levels, shown state, mouse, anchors, sizes, parents,
-- regions, scripts, text, draw layers and sublevels, animation loop modes); every other method listed in NOOP does
-- nothing but remember its last arguments (f._calls[name], for the golden frame tree), and an unknown method is an
-- error, so the add-on can't call something the stand-in doesn't know about without the tests saying so.
--
-- WOW.now                 the clock GetTime() reads; WOW.Advance(seconds) moves it, running OnUpdate scripts,
--                         C_Timer callbacks and tickers in 0.05 s steps
-- WOW.log                 the quest log top to bottom: { header = "Zone", collapsed = bool } or { quest = id }
-- WOW.quests[id]          { title, level, complete, xp, objectives, tag, elite, desc, obj, choices, rewards, money,
--                           items (abandon items, item IDs), pushable, canAbandon, difficulty (GetInfo's
--                           difficultyLevel when it differs from level) }
-- WOW.collapseHides       true: GetInfo skips quests under a collapsed header (the in-game unknown, PLAN.md 4.11)
-- WOW.xpSelected          true: GetQuestLogRewardXP reads the selected quest, not its argument
-- WOW.lockdown            InCombatLockdown(); WOW.inCombat drives the "[combat]" state driver
-- WOW.bindings[key]       { owner, button } from SetOverrideBindingClick
-- WOW.Fire(event, ...)    sends an event to every frame that registered it
-- WOW.mapArt[uiMapID]     { layer = { layerWidth, layerHeight, tileWidth, tileHeight }, tiles = { fileID, ... } }:
--                         the map's art layer (C_Map.GetMapArtLayers / GetMapArtLayerTextures); WOW.playerMap: the
--                         player's map (GetBestMapForUnit)
-- WOW.explored[uiMapID]   what you have explored of it, as GetExploredMapTextures gives it; WOW.Explore(uiMapID): all of it
-- WOW.questsOnMap[uiMapID] the log quests the game has a POI for on that map (C_QuestLog.GetQuestsOnMap's questIDs)
-- CreateFrame("QuestPOIFrame") the game's quest blob frame: f.mapID (SetMapID), f.blobs (DrawBlob's quest IDs in
--                         order, emptied by DrawNone), f.fill / f.border (textures), f.fillAlpha / f.borderAlpha,
--                         f.scalar
-- WOW.Reset()             empties the game side; tests/run.lua calls it before each suite

WOW = { now = 1000, frames = {}, printed = {}, calls = {} }

local function count(name)
	WOW.calls[name] = (WOW.calls[name] or 0) + 1
end

function WOW.Reset()
	WOW.log, WOW.quests, WOW.watches = {}, {}, {}
	WOW.collapseHides, WOW.xpSelected = false, false
	WOW.lockdown, WOW.inCombat = false, false
	WOW.secure, WOW.blockedPanels = false, nil
	WOW.bindings, WOW.bindKeys = {}, { TOGGLEQUESTLOG = { "L" } }
	WOW.cvars = { ActionButtonUseKeyDown = "1" }
	WOW.selected, WOW.focused = 0, 0
	WOW.place, WOW.instance = nil, nil
	WOW.staged = 0
	WOW.abandoned, WOW.setAbandon, WOW.selectCalls = {}, {}, {}
	WOW.items, WOW.itemCallbacks = {}, {}
	WOW.rewardData, WOW.loadRequests, WOW.gold = {}, {}, {}
	WOW.player = { level = 56, xp = 7802, max = 187900, faction = "Alliance", maxLevel = 60 }
	WOW.addons = {}
	WOW.addonMeta = {} -- C_AddOns.GetAddOnMetadata's answers: { [addon] = { [field] = value } }
	WOW.inGroup = false
	WOW.progress = {}
	WOW.party = {} -- the other members: { name, full, quests = { [id] = true } } (C_QuestLog.IsUnitOnQuest's answer, but for one that is `away`)
	WOW.missingAtlas = {}
	WOW.mouseOver = {}
	WOW.tooltip = { lines = {}, shown = false }
	WOW.printed = {}
	WOW.calls = {}
	WOW.keyboardCalls = {}
	WOW.timers, WOW.tickers = {}, {}
	WOW.popups, WOW.redLines, WOW.held = {}, {}, nil
	WOW.maxQuests = 25
	WOW.mapArt, WOW.explored = {}, {}
	WOW.questsOnMap = {}
	WOW.playerMap = nil
	for i = 1, 4 do
		local p = _G["StaticPopup" .. i]
		if p then
			p:Hide()
			p.which = nil
		end
	end
	if GameTooltip then
		GameTooltip:Hide()
	end
end

----------------------------------------
-- Frames
----------------------------------------
-- Methods the stand-in doesn't model. Each does nothing except remember its last arguments in f._calls[name]
-- ({ n = count, ... }), so the golden frame tree (tests/test_golden.lua) sees the visual calls: SetTexCoord,
-- SetBlendMode, SetGradient, SetRotation, SetJustifyH / V, SetWordWrap, SetSpacing, the animation settings and the
-- rest. Recording changes no behaviour: every one still returns nothing.
local NOOP = {}
for name in ([[SetClampedToScreen SetMovable RegisterForDrag SetUserPlaced SetDontSavePosition
	SetHitRectInsets SetJustifyH SetJustifyV SetShadowOffset SetShadowColor SetSpacing SetMaxLines SetNonSpaceWrap
	SetTexCoord SetBlendMode SetDesaturated SetDesaturation SetHorizTile SetVertTile SetSnapToPixelGrid
	SetTexelSnappingBias SetRotation SetGradient SetClipsChildren StartMoving
	StopMovingOrSizing SetResizable SetPropagateMouseClicks SetPropagateMouseMotion RegisterForClicks
	SetMotionScriptsWhileDisabled SetAutoFocus SetMaxLetters SetTextInsets SetFontObject SetNormalFontObject
	SetHighlightFontObject SetDisabledFontObject SetPushedTextOffset SetDuration SetOrder SetFromAlpha
	SetToAlpha SetOffset SetScaleFrom SetScaleTo SetSmoothing SetStartDelay SetOrigin SetChildKey SetTarget
	SetDegrees SetEndDelay SetWordWrap SetIgnoreParentScale SetClampRectInsets
	SetHighlightLocked LockHighlight UnlockHighlight SetCountInvisibleLetters SetHistoryLines SetMultiLine
	SetTextToFit SetObeyStepOnDrag SetMinMaxValues SetValueStep SetOrientation SetStatusBarTexture SetVertexOffset
	SetAlphaGradient SetMask SetFixedFrameStrata SetFixedFrameLevel SetFlattensRenderLayers SetCollapsesLayout
	SetToplevel SetDisplayInfo SetScrollChild SetHorizontalScroll SetCursorPosition HighlightText EnableMouseWheel
	SetMouseClickEnabled SetMouseMotionEnabled SetDrawEdge RegisterUnitEvent SetStartPoint SetEndPoint SetThickness]]):gmatch("%S+") do
	NOOP[name] = function(self, ...)
		if type(self) ~= "table" then
			return
		end
		local calls = rawget(self, "_calls")
		if not calls then
			calls = {}
			rawset(self, "_calls", calls)
		end
		calls[name] = { n = select("#", ...), ... }
	end
end
-- The game reads a gradient's two colours at the call: kept as they were then, whatever the add-on fills them with next.
-- And a texture with one takes no SetAlpha till a SetVertexColor undoes it (seen in game, 24 Dec 2026): methods:SetAlpha.
local keep = NOOP.SetGradient
NOOP.SetGradient = function(self, way, a, b)
	self._graded, self._alpha = true, 1
	return keep(self, way, { r = a.r, g = a.g, b = a.b, a = a.a }, { r = b.r, g = b.g, b = b.b, a = b.a })
end
WOW.FORBIDDEN = { EnableKeyboard = true } -- PLAN.md 4.12: never called

local Frame = {}
local methods = {}

local function new(kind, parent, name)
	local f = setmetatable({ _kind = kind, _scripts = {}, _events = {}, _shown = true, _points = {}, _children = {},
		_regions = {}, _alpha = 1, _scale = 1, _level = 0, _mouse = false, _attrs = {}, _enabled = true }, Frame)
	if name then
		f._name = name
		_G[name] = f
	end
	WOW.frames[#WOW.frames + 1] = f
	WOW.order = WOW.order or setmetatable({}, { __mode = "k" })
	WOW.order[f] = #WOW.frames
	return f
end

-- (a table, as the game's: its own function is there whatever has been hooked on one frame)
Frame.__index = setmetatable({}, { __index = function(_, key)
	local m = methods[key]
	if m then
		return m
	end
	if NOOP[key] then
		return NOOP[key]
	end
	if WOW.FORBIDDEN[key] then
		return function()
			WOW.keyboardCalls[#WOW.keyboardCalls + 1] = key
		end
	end
	return nil
end })

local REGION_KINDS = { Texture = true, FontString = true, MaskTexture = true, Line = true }

function methods:GetObjectType()
	return self._kind
end
function methods:IsObjectType(kind)
	return self._kind == kind or (kind == "Frame" and not REGION_KINDS[self._kind] and self._kind ~= "AnimationGroup")
end
function methods:GetName()
	return self._name
end
function methods:GetParent()
	return self._parent
end
function methods:SetParent(parent)
	local old = self._parent
	if old then
		local list = REGION_KINDS[self._kind] and old._regions or old._children
		for i = #list, 1, -1 do
			if list[i] == self then
				table.remove(list, i)
			end
		end
	end
	self._parent = parent
	if parent then
		local list = REGION_KINDS[self._kind] and parent._regions or parent._children
		list[#list + 1] = self
	end
end
function methods:GetNumChildren()
	return #self._children
end
function methods:GetChildren()
	return unpack(self._children)
end
function methods:GetRegions()
	return unpack(self._regions)
end
-- Set over a hooked one, the hooks are gone (ns.Press's, say): the add-on never means that.
function methods:SetScript(handler, fn)
	local from = debug.getinfo(2, "S").source
	if self._hooked and self._hooked[handler] and from:find("^@") and not from:find("tests/[%w_]+%.lua$") then
		error(handler .. " set over what was hooked to it: hook it too, or set it first", 2)
	end
	self._scripts[handler] = fn
	if handler == "OnUpdate" and fn and WOW.updaters and not WOW.updaters[self] then
		WOW.updaters[self] = true
		WOW.updDirty = true
	end
end
function methods:GetScript(handler)
	return self._scripts[handler]
end
function methods:HookScript(handler, fn)
	self._hooked = self._hooked or {}
	self._hooked[handler] = true
	if handler == "OnUpdate" and WOW.updaters then
		WOW.updaters[self] = true
		WOW.updDirty = true
	end
	local old = self._scripts[handler]
	self._scripts[handler] = function(...)
		if old then
			old(...)
		end
		return fn(...)
	end
end
function methods:RegisterEvent(event)
	self._events[event] = true
end
function methods:UnregisterEvent(event)
	self._events[event] = nil
end
-- The mouse button held, if any: a press and a release run through this say so (IsMouseButtonDown).
local function run(self, handler, ...)
	if handler == "OnMouseDown" then
		WOW.held = ... or "LeftButton"
	elseif handler == "OnMouseUp" then
		WOW.held = nil
	end
	local fn = self._scripts[handler]
	if fn then
		return fn(self, ...)
	end
end
WOW.RunScript = run
function methods:IsVisible()
	local f = self
	while f do
		if not f._shown then
			return false
		end
		f = f._parent
	end
	return true
end
-- As in the game, a frame's coming and going reaches every frame that shows in it, the frame's own script first; and one that a script
-- on the way sets off itself comes after all of them, whatever became of its frame meanwhile (WOW.nested = "at once": inside the call).
-- In game 16 Dec 2026: the map opened by our window's OnShow had its own OnShow after our open; Blizzard's code says it of both
-- ("OnShow can be deferred", HelpTip.lua; Blizzard_ProfessionsRecipeCrafterDetails.lua, Blizzard_Tutorials_RPE.lua ...).
local waiting -- { frame, its script }, in order, while one runs
local function tell(list, handler)
	if waiting and WOW.nested == "at once" then
		for _, f in ipairs(list) do
			run(f, handler)
		end
		return
	end
	local first = not waiting
	waiting = waiting or {}
	for _, f in ipairs(list) do
		waiting[#waiting + 1] = { f, handler }
	end
	if first then
		local i, err = 1, nil
		while waiting[i] do
			local ok, why = pcall(run, waiting[i][1], waiting[i][2])
			i, err = i + 1, err or not ok and why or nil
		end
		waiting = nil
		if err then
			error(err, 0)
		end
	end
end
local function seen(self, list)
	list[#list + 1] = self
	for _, c in ipairs(self._children) do
		if c._shown and c._parent == self then
			seen(c, list)
		end
	end
	return list
end
function methods:Show()
	if not self._shown then
		self._shown = true
		if self:IsVisible() then
			tell(seen(self, {}), "OnShow")
		end
	end
end
function methods:Hide()
	if self._shown then
		local was = self:IsVisible() and seen(self, {}) or {}
		self._shown = false
		tell(was, "OnHide")
	end
end
-- fn(...) as in another frame's OnShow: what it sets off in its turn comes once it is over.
function WOW.InShow(fn, ...)
	local list, f = { ... }, CreateFrame("Frame")
	f:Hide()
	f:SetScript("OnShow", function()
		fn(unpack(list))
	end)
	f:Show()
end
function methods:SetShown(shown)
	if shown then
		self:Show()
	else
		self:Hide()
	end
end
function methods:IsShown()
	return self._shown
end
-- A frame "using its parent's level" (the game's DialogBorderDarkTemplate, seen in game 9 Dec 2026) draws at its
-- parent's level and ignores SetFrameLevel.
function methods:SetFrameLevel(level)
	if self._useParentLevel then
		return
	end
	self._level = level
end
function methods:GetFrameLevel()
	if self._useParentLevel and self._parent then
		return self._parent:GetFrameLevel()
	end
	return self._level
end
-- As this client (in game, 14 Dec 2026): a strata's toplevel frames draw in the order they were raised, whatever
-- their levels; Raise puts the frame last in that order (a counter) and leaves its level.
WOW.raises = 0
function methods:Raise()
	WOW.raises = WOW.raises + 1
	self._raised = WOW.raises
end
function methods:GetRaisedFrameLevel()
	return self._raised or 0
end
function methods:SetFrameStrata(strata)
	self._strata = strata
end
function methods:GetFrameStrata()
	return self._strata or "MEDIUM"
end
function methods:EnableMouse(on)
	self._mouse, self._mouseSet = on and true or false, true
end
function methods:IsMouseEnabled()
	if self._mouseSet == nil and (self._kind == "Button" or self._kind == "CheckButton" or self._kind == "EditBox") then
		return true -- these take it as they are made
	end
	return self._mouse
end
function methods:GetButtonState()
	return self._state or "NORMAL"
end
function methods:GetRotation()
	local c = rawget(self, "_calls")
	return c and c.SetRotation and c.SetRotation[1] or 0
end
function methods:GetHitRectInsets()
	local c = rawget(self, "_calls")
	c = c and c.SetHitRectInsets or { 0, 0, 0, 0 }
	return c[1], c[2], c[3], c[4]
end
function methods:IsMouseOver()
	return WOW.mouseOver[self] and true or false
end
function methods:SetAlpha(a)
	if self._graded then
		return
	end
	self._alpha = a
end
function methods:GetAlpha()
	return self._alpha
end
-- Alpha as drawn (seen in game, 17 Dec 2026): a frame ignoring its parent's alpha drops its ancestors' alpha, but a
-- frame buffer's (its children drawn into one image, shown at its alpha) applies all the same. WOW.DrawnAlpha(f).
function methods:SetIgnoreParentAlpha(v)
	self._ignoreAlpha = v and true or nil
end
function methods:IsIgnoringParentAlpha()
	return self._ignoreAlpha == true
end
function methods:SetIsFrameBuffer(v)
	self._buffer = v and true or nil
end
function methods:IsFrameBuffer()
	return self._buffer == true
end
function WOW.DrawnAlpha(f)
	local a, cut, p = f._alpha or 1, f._ignoreAlpha, f:GetParent()
	while p do
		if not cut or p._buffer then
			a = a * (p._alpha or 1)
		end
		cut = cut or p._ignoreAlpha
		p = p:GetParent()
	end
	return a
end
function methods:SetScale(s)
	self._scale = s
end
function methods:GetScale()
	return self._scale
end
function methods:GetEffectiveScale()
	local s, f = 1, self
	while f do
		s = s * (f._scale or 1)
		f = f._parent
	end
	return s
end
function methods:SetAttribute(k, v)
	if self._protected and WOW.lockdown then
		error("blocked: SetAttribute on a protected frame in combat lockdown", 2)
	end
	self._attrs[k] = v
end

-- Anchors and sizes
function methods:SetPoint(point, a, b, c, d)
	local rel, relPoint, x, y
	if type(a) == "table" then
		rel, relPoint, x, y = a, b, c, d
		if type(relPoint) == "number" then
			relPoint, x, y = point, b, c
		end
	elseif type(a) == "string" then
		rel, relPoint, x, y = _G[a], b, c, d
	elseif type(a) == "number" then
		rel, relPoint, x, y = self._parent, point, a, b
	else
		rel, relPoint, x, y = self._parent, relPoint or point, 0, 0
	end
	for i, p in ipairs(self._points) do
		if p[1] == point then
			table.remove(self._points, i)
			break
		end
	end
	self._points[#self._points + 1] = { point, rel, relPoint or point, x or 0, y or 0 }
end
function methods:ClearAllPoints()
	self._points = {}
	self._all = nil
end
function methods:SetAllPoints(rel)
	rel = rel or self._parent
	self._points = { { "TOPLEFT", rel, "TOPLEFT", 0, 0 }, { "BOTTOMRIGHT", rel, "BOTTOMRIGHT", 0, 0 } }
	self._all = rel
end
function methods:GetNumPoints()
	return #self._points
end
function methods:GetPoint(i)
	local p = self._points[i or 1]
	if p then
		return p[1], p[2], p[3], p[4], p[5]
	end
end
function methods:SetSize(w, h)
	self._w, self._h = w, h
end
function methods:SetWidth(w)
	self._w = w
end
function methods:SetHeight(h)
	self._h = h
end
function methods:GetWidth()
	if self._w then
		return self._w
	end
	if self._all then
		return self._all:GetWidth()
	end
	if #self._points >= 2 then
		local l, _, r = WOW.AbsRect(self)
		if l then
			return (r - l) / self:GetEffectiveScale()
		end
	end
	if self._kind == "FontString" then
		return self:GetStringWidth()
	end
	return 0
end
function methods:GetHeight()
	if self._h then
		return self._h
	end
	if self._all then
		return self._all:GetHeight()
	end
	if #self._points >= 2 then
		local _, t, _, b = WOW.AbsRect(self)
		if t then
			return (t - b) / self:GetEffectiveScale()
		end
	end
	if self._kind == "FontString" then
		return self:GetStringHeight()
	end
	return 0
end
function methods:GetSize()
	return self:GetWidth(), self:GetHeight()
end
-- Anchor resolution: a region's rectangle in absolute (scale 1) units, y up, from its anchors, sizes and scales.
-- UIParent and WorldFrame fill the screen. Offsets are in the region's own scale. Returns nil when unresolved.
local resolving = {}
local function absRect(r)
	if r == UIParent or r == WorldFrame then
		return 0, 768, UIParent._w, 0
	end
	if resolving[r] or #r._points == 0 then
		return nil
	end
	resolving[r] = true
	local es = r:GetEffectiveScale()
	local L, R, T, B, CX, CY
	for _, p in ipairs(r._points) do
		local pt, rel, relPt, x, y = p[1], p[2], p[3], p[4], p[5]
		local rl, rt, rr, rb
		if rel then
			rl, rt, rr, rb = absRect(rel)
		end
		if not rl then
			resolving[r] = nil
			return nil
		end
		local ax = relPt:find("LEFT") and rl or relPt:find("RIGHT") and rr or (rl + rr) / 2
		local ay = relPt:find("TOP") and rt or relPt:find("BOTTOM") and rb or (rt + rb) / 2
		ax, ay = ax + x * es, ay + y * es
		if pt:find("LEFT") then
			L = ax
		elseif pt:find("RIGHT") then
			R = ax
		else
			CX = ax
		end
		if pt:find("TOP") then
			T = ay
		elseif pt:find("BOTTOM") then
			B = ay
		else
			CY = ay
		end
	end
	resolving[r] = nil
	local w = r._w or (r._kind == "FontString" and r:GetStringWidth()) or nil
	local h = r._h or (r._kind == "FontString" and r:GetStringHeight()) or nil
	w, h = w and w * es, h and h * es
	if not (L and R) then
		if L and w then
			R = L + w
		elseif R and w then
			L = R - w
		elseif CX and w then
			L, R = CX - w / 2, CX + w / 2
		else
			return nil
		end
	end
	if not (T and B) then
		if T and h then
			B = T - h
		elseif B and h then
			T = B + h
		elseif CY and h then
			T, B = CY + h / 2, CY - h / 2
		else
			return nil
		end
	end
	return L, T, R, B
end
WOW.AbsRect = absRect

local function edge(self, i)
	local v = select(i, absRect(self))
	return v and v / self:GetEffectiveScale()
end
function methods:GetLeft()
	return edge(self, 1)
end
function methods:GetTop()
	return edge(self, 2)
end
function methods:GetRight()
	return edge(self, 3)
end
function methods:GetBottom()
	return edge(self, 4)
end
function methods:GetRect()
	local l, t, r, b = absRect(self)
	if not l then
		return nil
	end
	local es = self:GetEffectiveScale()
	return l / es, b / es, (r - l) / es, (t - b) / es
end

-- As this client: in the screen's own pixels, whatever the frame's scale.
function methods:GetScaledRect()
	local l, t, r, b = absRect(self)
	if l then
		return l, b, r - l, t - b
	end
end

-- With a controller (tests/test_pad.lua turns its interface on). A frame's click is a button's alone; what a frame is told as the pointer
-- comes to it and leaves; the pad's presses, which a fight refuses an add-on to turn on, off or pass on.
function methods:HasScript(handler)
	return handler ~= "OnClick" or self._kind == "Button" or self._kind == "CheckButton"
end
function methods:FocusEnter()
	WOW.RunScript(self, "OnEnter", false)
end
function methods:FocusExit()
	WOW.RunScript(self, "OnLeave", false)
end
local function padCall(self, name, v)
	if not InputUtil.IsGamepadUIEnabled() then
		WOW.keyboardCalls[#WOW.keyboardCalls + 1] = name
	elseif InCombatLockdown() then
		error("blocked: " .. name .. " in combat lockdown", 3)
	end
	self[name == "EnableGamePadButton" and "_pad" or "_passes"] = v
end
function methods:EnableGamePadButton(on)
	padCall(self, "EnableGamePadButton", on)
end
function methods:SetPropagateKeyboardInput(on)
	padCall(self, "SetPropagateKeyboardInput", on)
end
-- Text
function methods:SetText(t)
	if self._kind == "Button" or self._kind == "CheckButton" then
		local fs = self._fontString
		if fs then
			fs:SetText(t)
		end
		self._text = t
		return
	end
	self._text = t ~= nil and tostring(t) or nil
	if self._kind == "EditBox" then
		run(self, "OnTextChanged", self._userInput or false)
	end
end
function methods:GetText()
	if (self._kind == "Button" or self._kind == "CheckButton") and self._fontString then
		return self._fontString:GetText()
	end
	return self._text
end
function methods:SetFont(path, size, flags)
	self._font = { path, size, flags }
	return true
end
function methods:GetFont()
	local f = self._font or { "Fonts\\FRIZQT__.TTF", 12, "" }
	return f[1], f[2], f[3]
end
-- Text width: a fixed 0.5 em per character (letters only; colour codes and texture escapes stripped).
local function plain(t)
	return tostring(t or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "  ")
end
function methods:GetStringWidth()
	local size = self._font and self._font[2] or 12
	return #plain(self._text) * size * (WOW.letter or 0.5) -- letter: how wide one is, of its height
end
function methods:GetUnboundedStringWidth()
	return self:GetStringWidth()
end
function methods:GetStringHeight()
	local size = self._font and self._font[2] or 12
	if not self._text or self._text == "" then
		return 0
	end
	local w = self._w
	local lines = 1
	if w and w > 0 then
		lines = math.max(1, math.ceil(self:GetStringWidth() / w))
	end
	return lines * size * 1.15
end
function methods:GetLineHeight()
	return self._font and self._font[2] or 12
end
function methods:GetNumLines()
	return 1
end
function methods:SetFontString(fs)
	self._fontString = fs
end
-- A colour brings its alpha (1 when not given) in place of SetAlpha's (seen in game, 22 Dec 2026).
function methods:SetTextColor(r, g, b, a)
	self._color = { r, g, b, a }
	self._alpha = a or 1
end
function methods:GetTextColor()
	local c = self._color or { 1, 1, 1, 1 }
	return c[1], c[2], c[3], c[4]
end

-- Textures. SetTexture's wrap and filter arguments and SetAtlas's are kept as given (_texArgs, _atlasArgs).
function methods:SetTexture(tex, ...)
	self._texture = tex
	self._atlas = nil
	self._texArgs = select("#", ...) > 0 and { n = select("#", ...), ... } or nil
	return true
end
function methods:GetTexture()
	return self._texture
end
function methods:SetColorTexture(r, g, b, a)
	self._texture = "color"
	self._colorTex = { r, g, b, a }
end
-- An atlas the game hasn't: one a test took away, or the larger picture by its own name (the game picks the size: docs/decisions/page.md).
local function noAtlas(name)
	return WOW.missingAtlas[name] or name:find("-2x$") ~= nil
end
function methods:SetAtlas(name, ...)
	if noAtlas(name) then
		return false
	end
	self._atlas = name
	self._atlasArgs = select("#", ...) > 0 and { n = select("#", ...), ... } or nil
	return true
end
function methods:GetAtlas()
	return self._atlas
end
-- Button art: Set<State>Atlas / Set<State>Texture make (or reuse) the state's texture region.
for _, state in ipairs({ "Normal", "Pushed", "Highlight", "Disabled" }) do
	local key = "_" .. state:lower()
	local function region(self)
		if not self[key] then
			self[key] = self:CreateTexture(nil, state == "Highlight" and "HIGHLIGHT" or "ARTWORK")
			self[key]:SetAllPoints(self)
		end
		return self[key]
	end
	methods["Set" .. state .. "Atlas"] = function(self, name)
		return region(self):SetAtlas(name)
	end
	methods["Set" .. state .. "Texture"] = function(self, tex)
		region(self):SetTexture(tex)
	end
end
-- A texture's strength is one: its colour's and SetAlpha's, whichever came last (seen in game, 22 and 23 Dec 2026).
function methods:SetVertexColor(r, g, b, a)
	self._vertex = { r, g, b, a }
	self._alpha, self._graded = a or 1, nil
end
function methods:GetVertexColor()
	local c = self._vertex or { 1, 1, 1 }
	return c[1], c[2], c[3], self._alpha
end
-- Regions keep their draw layer, the template they name and their sublevel (the drawer orders overlapping textures by
-- sublevel); SetDrawLayer changes both. Masks: AddMaskTexture keeps the list (_masks).
local function newRegion(kind, parent, name, layer, inherits, sublevel)
	local t = new(kind, nil, name)
	t:SetParent(parent)
	t._layer, t._inherits, t._sublevel = layer, inherits, sublevel
	return t
end
function methods:CreateTexture(name, layer, inherits, sublevel)
	return newRegion("Texture", self, name, layer, inherits, sublevel)
end
function methods:CreateMaskTexture(name, layer, inherits, sublevel)
	return newRegion("MaskTexture", self, name, layer, inherits, sublevel)
end
function methods:CreateFontString(name, layer, inherits)
	return newRegion("FontString", self, name, layer, inherits, nil)
end
function methods:GetDrawLayer()
	return self._layer, self._sublevel or 0
end
function methods:SetDrawLayer(layer, sublevel)
	self._layer, self._sublevel = layer, sublevel
end
function methods:AddMaskTexture(mask)
	self._masks = self._masks or {}
	for _, m in ipairs(self._masks) do
		if m == mask then
			return
		end
	end
	self._masks[#self._masks + 1] = mask
end

-- Buttons
function methods:SetEnabled(on)
	self._enabled = on and true or false
end
function methods:IsEnabled()
	return self._enabled
end
-- A click's three scripts. secure: a real press (the mouse, a bound key: WOW.MouseClick, WOW.PressKey) or Blizzard's own
-- code; the template's own OnClick (WOW.blizzard) then runs as the game's (WOW.secure), an add-on's scripts never do.
WOW.blizzard = setmetatable({}, { __mode = "k" })
local function click(self, button, down, secure)
	if not self._enabled then
		return
	end
	local was = WOW.secure
	WOW.secure = false
	run(self, "PreClick", button, down)
	WOW.secure = secure and WOW.blizzard[self._scripts.OnClick] or false
	run(self, "OnClick", button, down)
	WOW.secure = false
	run(self, "PostClick", button, down)
	WOW.secure = was
end
function methods:Click(button, down)
	click(self, button or "LeftButton", down, WOW.secure)
end
-- fn run by the game's own code (its M key, its "!" button): its panel calls aren't refused in combat.
function WOW.Secure(fn, ...)
	local was = WOW.secure
	WOW.secure = true
	fn(...)
	WOW.secure = was
end
-- The user's own click on the button f: an error when it isn't in view.
function WOW.MouseClick(f)
	assert(f:IsVisible(), "a click on a button not in view")
	click(f, "LeftButton", false, true)
end

-- Edit boxes
-- Focus moves as the client's does: the box losing it gets OnEditFocusLost, the one gaining it OnEditFocusGained.
function methods:SetFocus()
	local old = WOW.focus
	if old == self then
		return
	end
	WOW.focus = self
	if old and old._scripts.OnEditFocusLost then
		old._scripts.OnEditFocusLost(old)
	end
	if self._scripts.OnEditFocusGained then
		self._scripts.OnEditFocusGained(self)
	end
end
function methods:ClearFocus()
	if WOW.focus == self then
		WOW.focus = nil
		if self._scripts.OnEditFocusLost then
			self._scripts.OnEditFocusLost(self)
		end
	end
end
function methods:HasFocus()
	return WOW.focus == self
end

-- Scroll frames
function methods:SetVerticalScroll(v)
	self._vscroll = v
	run(self, "OnVerticalScroll", v)
end
function methods:GetVerticalScroll()
	return self._vscroll or 0
end
function methods:GetVerticalScrollRange()
	return self._vrange or 0
end

-- Animation groups: Play records the state; WOW.FinishAnimations() runs OnFinished. SetLooping keeps the loop mode
-- ("REPEAT" or "BOUNCE" loops; "NONE" doesn't), so FinishAnimations leaves a looping group (the shimmer) playing.
function methods:SetLooping(mode)
	self._loop = mode
	self._looping = mode == "REPEAT" or mode == "BOUNCE"
end
function methods:CreateAnimationGroup()
	local g = new("AnimationGroup")
	g._parent = self
	g._anims = {}
	return g
end
function methods:CreateAnimation(kind)
	local a = new(kind or "Animation")
	a._parent = self
	self._anims[#self._anims + 1] = a
	return a
end
function methods:Play()
	self._playing = true
	self._plays = (self._plays or 0) + 1
	run(self, "OnPlay")
end
function methods:Stop()
	if self._playing then
		self._playing = false
		run(self, "OnStop")
	end
end
function methods:Finish()
	if self._playing then
		self._playing = false
		run(self, "OnFinished")
	end
end
function methods:IsPlaying()
	return self._playing or false
end
function WOW.FinishAnimations()
	for _, f in ipairs(WOW.frames) do
		if f._kind == "AnimationGroup" and f._playing and not f._looping then
			f:Finish()
		end
	end
end

----------------------------------------
-- Templates
----------------------------------------
local TEMPLATES = {}

function TEMPLATES.ButtonFrameTemplate(f)
	f.NineSlice = CreateFrame("Frame", nil, f)
	f.NineSlice.layoutType = "ButtonFrameTemplateNoPortrait"
	f.Bg = f:CreateTexture(nil, "BACKGROUND")
	f.TopTileStreaks = f:CreateTexture(nil, "BACKGROUND")
	f.TitleContainer = CreateFrame("Frame", nil, f)
	f.TitleContainer.TitleText = f.TitleContainer:CreateFontString(nil, "OVERLAY")
	f.PortraitContainer = CreateFrame("Frame", nil, f)
	f.PortraitContainer.portrait = f.PortraitContainer:CreateTexture(nil, "OVERLAY")
	f.CloseButton = CreateFrame("Button", nil, f, "UIPanelCloseButton")
	f.Inset = CreateFrame("Frame", nil, f)
	f.SetTitle = function(self, t)
		self.TitleContainer.TitleText:SetText(t)
	end
end
function TEMPLATES.DialogBorderDarkTemplate(f)
	f._useParentLevel = true
	f.Bg = f:CreateTexture(nil, "BACKGROUND")
end
function TEMPLATES.UIPanelButtonTemplate(f)
	f.Text = f:CreateFontString(nil, "OVERLAY")
	f:SetFontString(f.Text)
end
function TEMPLATES.SecureHandlerStateTemplate(f)
	f._secure = true
end
-- UIPanelCloseButton_OnClick (Blizzard_SharedXML): its parent shut through the panel manager.
local function closeParent(self)
	local parent = self:GetParent()
	if parent then
		HideUIPanel(parent)
	end
end
WOW.blizzard[closeParent] = true
function TEMPLATES.UIPanelCloseButton(f)
	f:SetScript("OnClick", closeParent)
end
-- SecureActionButton_OnClick, its "click" action: on the half ActionButtonUseKeyDown names, the button in its
-- clickbutton attribute clicked. The frame is protected.
local function secureAction(self, button, down)
	if (down and true or false) ~= (WOW.cvars.ActionButtonUseKeyDown == "1") then
		return
	end
	local other = self._attrs.type == "click" and self._attrs.clickbutton
	if other then
		other:Click(button)
	end
end
WOW.blizzard[secureAction] = true
function TEMPLATES.SecureActionButtonTemplate(f)
	f._protected = true
	f:SetScript("OnClick", secureAction)
	for _, name in ipairs({ "RegisterForClicks", "Hide", "Show", "SetPoint", "SetParent" }) do -- protected calls
		local real = f[name]
		f[name] = function(self, ...)
			if WOW.lockdown then
				error("blocked: " .. name .. " on a protected frame in combat lockdown", 2)
			end
			return real(self, ...)
		end
	end
end
-- Blizzard_HelpPlate's help-tip arrow: its two textures (the help tip's look, UI/Frame/SwapBar.lua).
function TEMPLATES.GlowBoxArrowTemplate(f)
	f.Arrow = f:CreateTexture(nil, "BORDER")
	f.Glow = f:CreateTexture(nil, "BACKGROUND")
end

-- The game's quest blob frame (CreateFrame("QuestPOIFrame")): its calls recorded for the tests.
local function questPOI(f)
	f.blobs = {}
	function f.SetMapID(self, ui)
		self.mapID = ui
	end
	function f.DrawBlob(self, id, on)
		self.blobs[#self.blobs + 1] = on and id or -id
	end
	function f.DrawNone(self)
		self.blobs = {}
	end
	function f.SetFillTexture(self, t)
		self.fill = t
	end
	function f.SetBorderTexture(self, t)
		self.border = t
	end
	function f.SetFillAlpha(self, a)
		self.fillAlpha = a
	end
	function f.SetBorderAlpha(self, a)
		self.borderAlpha = a
	end
	function f.SetBorderScalar(self, s)
		self.scalar = s
	end
end

local function newFrame(kind, name, parent, template)
	local f = new(kind or "Frame", nil, name)
	if parent then
		f:SetParent(parent)
		f._level = (parent._level or 0) + 1
	end
	if kind == "Button" or kind == "CheckButton" then
		f._fontString = f:CreateFontString(nil, "OVERLAY")
	end
	if kind == "EditBox" then
		f._text = ""
	end
	if kind == "QuestPOIFrame" then
		questPOI(f)
	end
	for t in tostring(template or ""):gmatch("[^,%s]+") do
		if TEMPLATES[t] then
			TEMPLATES[t](f)
		end
	end
	return f
end

function CreateFrame(kind, name, parent, template)
	return newFrame(kind, name, parent, template)
end

UIParent = newFrame("Frame", "UIParent")
UIParent._w, UIParent._h = 1365.33, 768
WorldFrame = newFrame("Frame", "WorldFrame")
UISpecialFrames = {}

-- Esc, as Blizzard_GameMenuEsc: the handlers by priority (the first that returns true ends the press), then
-- CloseAllWindows (AddOnPost): the shown UI panels (here the world map, a "left" panel) and UISpecialFrames.
GameMenuEscPriority = { Dialog = 1, Menu = 2, Casting = 4, FrameworkPre = 5, Framework = 6, FrameworkPost = 7, AddOn = 8,
	AddOnPost = 9, AddOnPost2 = 10, World = 11 }
WOW.escHandlers = {}
function RegisterGameMenuEscHandler(priority, handler)
	assert(type(priority) == "number" and type(handler) == "function")
	table.insert(WOW.escHandlers, { p = priority, fn = handler })
	table.sort(WOW.escHandlers, function(a, b)
		return a.p < b.p
	end)
end
function WOW.PressEscape()
	for _, h in ipairs(WOW.escHandlers) do
		if h.p < GameMenuEscPriority.AddOnPost and h.fn() then
			return true
		end
	end
	local closed = false
	local map = rawget(_G, "WorldMapFrame")
	if map and map:IsShown() then
		map:Hide()
		closed = true
	end
	for _, name in ipairs(UISpecialFrames) do
		local f = _G[name]
		if f and f:IsShown() then
			f:Hide()
			closed = true
		end
	end
	return closed
end

function WOW.Fire(event, ...)
	for _, f in ipairs(WOW.frames) do
		if f._events[event] then
			run(f, "OnEvent", event, ...)
		end
	end
end

----------------------------------------
-- Clock, timers, OnUpdate
----------------------------------------
function GetTime()
	return WOW.now
end
function debugprofilestop()
	return WOW.now * 1000
end

C_Timer = {}
function C_Timer.After(seconds, fn)
	WOW.timers[#WOW.timers + 1] = { at = WOW.now + seconds, fn = fn }
end
function C_Timer.NewTicker(seconds, fn)
	local t = { every = seconds, at = WOW.now + seconds, fn = fn }
	t.Cancel = function(self)
		self.cancelled = true
	end
	WOW.tickers[#WOW.tickers + 1] = t
	return t
end

-- Runs every timer that is due (and any they add that are due), earliest first.
function WOW.RunTimers()
	for _ = 1, 1000 do
		local best, bi
		for i, t in ipairs(WOW.timers) do
			if t.at <= WOW.now + 1e-9 and (not best or t.at < best.at) then
				best, bi = t, i
			end
		end
		if not best then
			return
		end
		table.remove(WOW.timers, bi)
		if not best.cancelled then
			best.fn(best)
		end
	end
end

local updaters = setmetatable({}, { __mode = "k" }) -- frames that ever set an OnUpdate (scan these, not every frame)
WOW.updaters = updaters
local sorted = {}
local function runUpdates(dt)
	if WOW.updDirty then
		sorted = {}
		for f in pairs(updaters) do
			sorted[#sorted + 1] = f
		end
		table.sort(sorted, function(a, b)
			return WOW.order[a] < WOW.order[b]
		end)
		WOW.updDirty = false
	end
	local list = {}
	for _, f in ipairs(sorted) do
		if f._scripts.OnUpdate and f:IsVisible() then
			list[#list + 1] = f
		end
	end
	for _, f in ipairs(list) do
		if f._scripts.OnUpdate and f:IsVisible() then
			run(f, "OnUpdate", dt)
		end
	end
end

-- Moves the clock forward in steps of at most 0.05 s, running timers, tickers and OnUpdate each step.
function WOW.Advance(seconds)
	local left = seconds
	repeat
		local dt = math.min(0.05, left)
		WOW.now = WOW.now + dt
		left = left - dt
		WOW.RunTimers()
		for _, t in ipairs(WOW.tickers) do
			while not t.cancelled and t.at <= WOW.now + 1e-9 do
				t.at = t.at + t.every
				t.fn(t)
			end
		end
		runUpdates(dt)
	until left <= 1e-9
end

-- One frame: timers due now and one OnUpdate pass with a tiny elapsed time (no ticker runs).
function WOW.NextFrame()
	WOW.now = WOW.now + 0.001
	WOW.RunTimers()
	runUpdates(0.001)
end

-- The event and the frame after it, in which the add-on takes up what it said (ns.DataChanged).
function WOW.Say(event, ...)
	WOW.Fire(event, ...)
	WOW.NextFrame()
end
-- A quest's data come (WOW.rewardData, WOW.gives say what they are): the event, and the frames till the add-on counts them as in
-- (Data/QuestData.lua) and has drawn what it shows of them.
function WOW.QuestData(id, found)
	WOW.Fire("QUEST_DATA_LOAD_RESULT", id, found ~= false)
	for _ = 1, 4 do
		WOW.NextFrame()
	end
end

----------------------------------------
-- Bindings, combat, the secure state driver
----------------------------------------
function InCombatLockdown()
	return WOW.lockdown
end
function GetBindingKey(command)
	return unpack(WOW.bindKeys[command] or {})
end
function SetOverrideBindingClick(owner, _, key, button, mouse)
	count("SetOverrideBindingClick")
	if WOW.lockdown then
		error("blocked: SetOverrideBindingClick in combat lockdown", 2)
	end
	WOW.bindings[key] = { owner = owner, button = button, mouse = mouse }
end
function ClearOverrideBindings(owner)
	count("ClearOverrideBindings")
	if WOW.lockdown then
		error("blocked: ClearOverrideBindings in combat lockdown", 2)
	end
	for key, b in pairs(WOW.bindings) do
		if b.owner == owner then
			WOW.bindings[key] = nil
		end
	end
end
function GetCVar(name)
	return WOW.cvars[name]
end
function GetCVarBool(name)
	return WOW.cvars[name] == "1"
end
function SetCVar(name, value)
	WOW.cvars[name] = value ~= nil and tostring(value) or nil
end

local drivers = {}
function RegisterStateDriver(frame, state, rule)
	count("RegisterStateDriver")
	drivers[#drivers + 1] = { frame = frame, state = state, rule = rule, value = nil }
end
-- One driver update: evaluates "[combat]a;b" rules and runs _onstate-<state> in a restricted-style environment
-- whose `self` handle can clear the owner's bindings even in lockdown (as the real restricted environment can).
function WOW.UpdateStateDrivers()
	for _, d in ipairs(drivers) do
		local a, b = d.rule:match("^%[combat%]([^;]+);(.+)$")
		local value = WOW.inCombat and a or b
		if value ~= d.value then
			d.value = value
			local body = d.frame._attrs["_onstate-" .. d.state]
			if body then
				local handle = {}
				function handle:ClearBindings()
					for key, bind in pairs(WOW.bindings) do
						if bind.owner == d.frame then
							WOW.bindings[key] = nil
						end
					end
				end
				local chunk = assert(loadstring("local self, stateid, newstate = ...\n" .. body))
				chunk(handle, d.state, value)
			end
		end
	end
end
function WOW.ResetDrivers()
	drivers = {}
end

-- Pressing a key: an override binding clicks its button (down and up halves); otherwise the game handles it.
function WOW.PressKey(key)
	local b = WOW.bindings[key]
	if not b then
		WOW.gameKeys = (WOW.gameKeys or 0) + 1
		return false
	end
	local button = _G[b.button]
	if button then
		click(button, b.mouse or "LeftButton", true, true)
		click(button, b.mouse or "LeftButton", false, true)
	end
	return true
end

-- Combat begins. order "event-first": PLAYER_REGEN_DISABLED before lockdown; "lockdown-first": the other way round.
function WOW.EnterCombat(order)
	WOW.inCombat = true
	if order == "lockdown-first" then
		WOW.lockdown = true
		WOW.Fire("PLAYER_REGEN_DISABLED")
	else
		WOW.Fire("PLAYER_REGEN_DISABLED")
		WOW.lockdown = true
	end
	WOW.UpdateStateDrivers()
end
function WOW.LeaveCombat()
	WOW.inCombat = false
	WOW.lockdown = false
	WOW.UpdateStateDrivers()
	WOW.Fire("PLAYER_REGEN_ENABLED")
end

----------------------------------------
-- Quest log
----------------------------------------
local function entries()
	local out, collapsed, header = {}, false, nil
	for _, e in ipairs(WOW.log) do
		if e.header then
			collapsed = e.collapsed
			header = e.header
			out[#out + 1] = { title = e.header, isHeader = true, isCollapsed = e.collapsed or false }
		elseif WOW.quests[e.quest] then
			if not (collapsed and WOW.collapseHides) then
				local q = WOW.quests[e.quest]
				out[#out + 1] = { title = q.title, questID = e.quest, level = q.level, isHeader = false,
					difficultyLevel = q.difficulty or q.level,
					isHidden = q.hidden or false, isTask = q.task or false, isBounty = q.bounty or false,
					header = header }
			end
		end
	end
	for i, e in ipairs(out) do
		e.questLogIndex = i
	end
	return out
end
WOW.Entries = entries

local function numQuests()
	local n = 0
	for _, e in ipairs(WOW.log) do
		if e.quest and WOW.quests[e.quest] then
			n = n + 1
		end
	end
	return n
end

C_QuestLog = {}
function C_QuestLog.GetQuestsOnMap(ui)
	local out = {}
	for _, id in ipairs(WOW.questsOnMap[ui] or {}) do
		out[#out + 1] = { questID = id, x = 0.5, y = 0.5 }
	end
	return out
end
function C_QuestLog.GetNumQuestLogEntries()
	return #entries(), numQuests()
end
function C_QuestLog.GetInfo(i)
	return entries()[i]
end
function C_QuestLog.GetQuestIDForLogIndex(i)
	local e = entries()[i]
	return e and (e.isHeader and 0 or e.questID)
end
function C_QuestLog.GetLogIndexForQuestID(id)
	for i, e in ipairs(entries()) do
		if e.questID == id then
			return i
		end
	end
	return nil
end
function C_QuestLog.IsOnQuest(id)
	for _, e in ipairs(WOW.log) do
		if e.quest == id and WOW.quests[id] then
			return true
		end
	end
	return false
end
function C_QuestLog.IsComplete(id)
	local q = WOW.quests[id]
	return q and q.complete or false
end
function C_QuestLog.IsFailed(id)
	local q = WOW.quests[id]
	return q and q.failed or false
end
-- WOW.done: { [questID] = true }, the quests you did; one in your log isn't.
function C_QuestLog.IsQuestFlaggedCompleted(id)
	return WOW.done ~= nil and WOW.done[id] == true and WOW.quests[id] == nil
end
function C_QuestLog.ReadyForTurnIn(id)
	return (C_QuestLog.IsComplete(id)) -- not a tail call, so the profiler doesn't count it as the add-on's own call
end
function C_QuestLog.GetTitleForQuestID(id)
	local q = WOW.quests[id]
	return q and q.title
end
function C_QuestLog.GetQuestTagInfo(id)
	local q = WOW.quests[id]
	if not q or not (q.tag or q.elite) then
		return nil
	end
	local ids = { Dungeon = 81, PvP = 41, Raid = 62 }
	return { tagID = ids[q.tag] or (q.elite and 1) or 0, tagName = q.tag or "Elite", isElite = q.elite or false }
end
function C_QuestLog.GetQuestObjectives(id)
	local q = WOW.quests[id]
	local out = {}
	for i, g in ipairs(q and q.objectives or {}) do
		out[i] = { text = ("%s: %d/%d"):format(g[1], g[2], g[3]), numFulfilled = g[2], numRequired = g[3],
			finished = g[2] >= g[3], type = "item" }
	end
	return out
end
function C_QuestLog.GetQuestWatchType(id)
	for _, w in ipairs(WOW.watches) do
		if w == id then
			return 0
		end
	end
	return nil
end
function C_QuestLog.AddQuestWatch(id)
	if not C_QuestLog.GetQuestWatchType(id) then
		table.insert(WOW.watches, 1, id)
	end
	return true
end
function C_QuestLog.RemoveQuestWatch(id)
	for i, w in ipairs(WOW.watches) do
		if w == id then
			table.remove(WOW.watches, i)
		end
	end
	return true
end
function C_QuestLog.GetNumQuestWatches()
	return #WOW.watches
end
function C_QuestLog.GetMaxNumQuestsCanAccept()
	return WOW.maxQuests
end
function C_QuestLog.IsPushableQuest(id)
	local q = WOW.quests[id]
	return q and q.pushable or false
end
function C_QuestLog.GetSelectedQuest()
	return WOW.selected
end
function C_QuestLog.SetSelectedQuest(id)
	if WOW.lockdown and not WOW.secure then
		error("SetSelectedQuest called in combat lockdown", 2)
	end
	WOW.selectCalls[#WOW.selectCalls + 1] = id
	WOW.selected = id
end
function C_QuestLog.SetAbandonQuest()
	if WOW.lockdown then
		error("SetAbandonQuest called in combat lockdown", 2)
	end
	WOW.staged = WOW.selected
	WOW.setAbandon[#WOW.setAbandon + 1] = WOW.selected
end
function C_QuestLog.GetAbandonQuest()
	return WOW.staged
end
function C_QuestLog.GetAbandonQuestItems()
	local q = WOW.quests[WOW.staged]
	local out = {}
	for i, id in ipairs(q and q.items or {}) do
		out[i] = id
	end
	return out
end
function C_QuestLog.CanAbandonQuest(id)
	local q = WOW.quests[id]
	return q ~= nil and q.canAbandon ~= false
end
function C_QuestLog.AbandonQuest()
	if WOW.lockdown then
		error("AbandonQuest called in combat lockdown", 2)
	end
	WOW.abandoned[#WOW.abandoned + 1] = WOW.staged
end
function C_QuestLog.RequestLoadQuestByID(id)
	WOW.loadRequests[id] = (WOW.loadRequests[id] or 0) + 1
end
function GetBuildInfo()
	return "1.16.1", WOW.build or "65000", "Dec 20 2026", 16001
end
function HaveQuestRewardData(id)
	return WOW.rewardData[id] and true or false
end

-- The legacy getters read the selected quest.
local function sel()
	return WOW.quests[WOW.selected]
end
function GetQuestLogRewardXP(id)
	local q = WOW.xpSelected and sel() or WOW.quests[id]
	return q and q.xp or 0
end
function GetQuestLogQuestText()
	local q = sel()
	if not q then
		return nil, nil
	end
	return q.desc, q.obj
end
local function itemInfo(id)
	local it = WOW.items[id]
	if not it or not it.cached then
		return nil
	end
	return it.name, "item:" .. id, it.quality or 1, 1, 1, "Armor", "Mail", 1, "INVTYPE_CHEST", it.icon or 134400
end
-- With an id any quest's, in the log or not (WOW.gives[id] = { choices, rewards }): none until its data is loaded, as in the game (28 Dec 2026).
local function giving(id)
	if id and id ~= WOW.selected then
		return WOW.rewardData[id] and (WOW.gives and WOW.gives[id] or WOW.quests[id]) or nil
	end
	return sel()
end
-- One of them: an item's number, or { its number, how many }.
local function giveInfo(q, list, i)
	local id, count = q and q[list] and q[list][i], 1
	if type(id) == "table" then
		id, count = id[1], id[2]
	end
	if not id then
		return nil
	end
	local name, _, quality, _, _, _, _, _, _, icon = itemInfo(id)
	return name, icon, count, quality, true, id
end
function GetNumQuestLogChoices(id)
	local q = giving(id)
	return q and q.choices and #q.choices or 0
end
function GetQuestLogChoiceInfo(i, quest)
	return giveInfo(giving(quest), "choices", i)
end
function GetNumQuestLogRewards(id)
	local q = giving(id)
	return q and q.rewards and #q.rewards or 0
end
function GetQuestLogRewardInfo(i, quest)
	return giveInfo(giving(quest), "rewards", i)
end
-- With an id any quest's, in the log or not (WOW.gold[id]): 0 until its data is loaded, as in the game.
function GetQuestLogRewardMoney(id)
	if id and WOW.gold[id] then
		return WOW.rewardData[id] and WOW.gold[id] or 0
	end
	local q = id and WOW.quests[id] or not id and sel()
	return q and q.money or 0
end
function QuestLogPushQuest()
	count("QuestLogPushQuest")
end
function GetQuestLogItemLink() end
QuestUtil = {}
function QuestUtil.CanRemoveQuestWatch()
	return true
end
function QuestUtil.OpenQuestDetails() end
function QuestUtil.ShareQuest(id)
	count("ShareQuest")
	WOW.shared = id
end

-- Test helpers for the log
function WOW.SetLog(spec)
	WOW.log, WOW.quests = {}, {}
	for _, zone in ipairs(spec) do
		WOW.log[#WOW.log + 1] = { header = zone.name, collapsed = zone.collapsed }
		for _, q in ipairs(zone) do
			WOW.log[#WOW.log + 1] = { quest = q.id }
			WOW.quests[q.id] = q
		end
	end
end
function WOW.Collapse(zone, on)
	for _, e in ipairs(WOW.log) do
		if e.header == zone then
			e.collapsed = on
		end
	end
end
function WOW.RemoveQuest(id, silent)
	for i, e in ipairs(WOW.log) do
		if e.quest == id then
			table.remove(WOW.log, i)
			break
		end
	end
	WOW.quests[id] = nil
	if not silent then
		WOW.Fire("QUEST_REMOVED", id)
		WOW.Fire("QUEST_LOG_UPDATE")
	end
end

----------------------------------------
-- Items
----------------------------------------
C_Item = {}
function C_Item.GetItemInfo(id)
	return itemInfo(id)
end
function C_Item.GetItemIconByID(id)
	local it = WOW.items[id]
	return it and it.icon or 134400
end
GetItemInfo = C_Item.GetItemInfo
Item = {}
function Item:CreateFromItemID(id)
	local obj = { id = id }
	function obj:ContinueOnItemLoad(cb)
		local it = WOW.items[self.id]
		if it and it.cached then
			cb()
		else
			WOW.itemCallbacks[#WOW.itemCallbacks + 1] = { id = self.id, cb = cb }
		end
	end
	return obj
end
-- An item finishes loading: its name becomes known, its callbacks run, GET_ITEM_INFO_RECEIVED fires; then the next frame.
function WOW.LoadItem(id)
	WOW.items[id] = WOW.items[id] or { name = "Item " .. id }
	WOW.items[id].cached = true
	local left = {}
	local due = {}
	for _, c in ipairs(WOW.itemCallbacks) do
		if c.id == id then
			due[#due + 1] = c.cb
		else
			left[#left + 1] = c
		end
	end
	WOW.itemCallbacks = left
	for _, cb in ipairs(due) do
		cb()
	end
	WOW.Say("GET_ITEM_INFO_RECEIVED", id, true)
end

----------------------------------------
-- Static popups (only read by the add-on)
----------------------------------------
STATICPOPUP_NUMDIALOGS = 4
for i = 1, 4 do
	local p = newFrame("Frame", "StaticPopup" .. i, UIParent)
	p:Hide()
end
function StaticPopup_Visible(which)
	for i = 1, 4 do
		local p = _G["StaticPopup" .. i]
		if p:IsShown() and p.which == which then
			return p:GetName(), p
		end
	end
	return nil
end
-- The game's own abandon flow for quest id: selects it, stages it, shows ABANDON_QUEST.
function WOW.ShowStockAbandon(id)
	WOW.selected = id
	WOW.staged = id
	StaticPopup1.which = "ABANDON_QUEST"
	StaticPopup1:Show()
end
function WOW.HideStockAbandon()
	StaticPopup1:Hide()
	StaticPopup1.which = nil
end

----------------------------------------
-- Player, group, add-ons, misc
----------------------------------------
function UnitLevel()
	return WOW.player.level
end
function UnitXP()
	return WOW.player.xp
end
function UnitXPMax()
	return WOW.player.max
end
function UnitFactionGroup()
	return WOW.player.faction
end
-- partyN: WOW.party[N] (in a group); anything else is the player.
local function member(unit)
	local n = type(unit) == "string" and tonumber(unit:match("^party(%d+)$"))
	return n and WOW.party[n]
end
function UnitName(unit)
	local m = member(unit)
	return m and m.name or "Tester"
end
function GetUnitName(unit, withRealm)
	local m = member(unit)
	return m and (withRealm and m.full or m.name) or "Tester"
end
function UnitExists(unit)
	return unit == "player" or member(unit) ~= nil
end
function UnitGUID(unit)
	local m = member(unit)
	return m and ("Player-1-" .. m.name) or "Player-1-Tester"
end
function GetNumSubgroupMembers()
	return WOW.inGroup and #WOW.party or 0
end
function C_QuestLog.IsUnitOnQuest(unit, id)
	local m = member(unit)
	return m and not m.away and m.quests and m.quests[id] or false
end
function UnitIsVisible(unit)
	local m = member(unit)
	return m ~= nil and not m.away
end
function GetInventoryItemID(_, slot)
	return WOW.worn and WOW.worn[slot]
end
function UnitRace() end -- none: tests that ask for a race say it
C_Spell = {}
function C_Spell.GetSpellName() end
function UnitClass(unit) -- none: tests that ask for a class say it
	local m = member(unit)
	if m then
		return m.class, m.file, m.classID
	end
end
RAID_CLASS_COLORS = {}
function IsInRaid()
	return false
end
C_TooltipInfo = {}
function C_TooltipInfo.GetQuestPartyProgress(id) -- WOW.progress[id]: its lines
	return WOW.progress[id] and { lines = WOW.progress[id] }
end
function GetMaxPlayerLevel()
	return WOW.player.maxLevel
end
function IsInGroup()
	return WOW.inGroup
end
function GetQuestDifficultyColor(level)
	local d = level - WOW.player.level
	if d >= 5 then
		return { r = 1, g = 0.1, b = 0.1 }
	elseif d >= 3 then
		return { r = 1, g = 0.5, b = 0.25 }
	elseif d >= -2 then
		return { r = 1, g = 0.82, b = 0 }
	elseif d >= -12 then
		return { r = 0.25, g = 0.75, b = 0.25 }
	end
	return { r = 0.5, g = 0.5, b = 0.5 }
end
C_AddOns = {}
function C_AddOns.IsAddOnLoaded(name)
	return WOW.addons[name] and true or false
end
function C_AddOns.GetAddOnMetadata(name, field)
	local m = WOW.addonMeta[name]
	return m and m[field]
end
function GetPhysicalScreenSize()
	return 2560, 1440
end
function PlaySound() end
SOUNDKIT = { IG_QUEST_LOG_ABANDON_QUEST = 1, IG_MAINMENU_OPTION_CHECKBOX_ON = 2, U_CHAT_SCROLL_BUTTON = 3,
	IG_QUEST_LOG_OPEN = 4, IG_QUEST_LOG_CLOSE = 5, IG_MAINMENU_OPTION_CHECKBOX_OFF = 6, IG_SPELLBOOK_OPEN = 7, IG_SPELLBOOK_CLOSE = 8 }
function IsShiftKeyDown()
	return false
end
function IsModifierKeyDown()
	return IsShiftKeyDown()
end
function IsModifiedClick() -- CHATLINK and QUESTWATCHTOGGLE, as bound on a new account
	return IsShiftKeyDown()
end
function HandleModifiedItemClick()
	return false
end
function IsMouseButtonDown(button)
	return WOW.held ~= nil and (not button or button == WOW.held)
end
function GetMouseFoci()
	return {}
end
-- hooksecurefunc([table,] name, hook): the hook runs after the original with the same arguments; the original's
-- results are returned. UI panels: ShowUIPanel / HideUIPanel show and hide; an add-on's HideUIPanel in combat is
-- refused, as the game's CheckProtectedFunctionsAllowed does (WOW.blockedPanels counts the refusals); the game's own
-- (WOW.secure: a real click on Blizzard's close button) isn't.
function hooksecurefunc(t, name, hook)
	count("hooksecurefunc")
	if type(t) == "string" then
		t, name, hook = _G, t, name
	end
	local old = t[name]
	if type(old) ~= "function" then
		error("hooksecurefunc(): " .. tostring(name) .. " is not a function", 2)
	end
	t[name] = function(...)
		local out = { old(...) }
		local was = WOW.secure
		WOW.secure = false -- a hook is the add-on's
		hook(...)
		WOW.secure = was
		return unpack(out)
	end
end
function ShowUIPanel(frame)
	if frame then
		frame:Show()
	end
end
function HideUIPanel(frame)
	if not frame then
		return
	end
	if not frame:IsShown() then
		return
	end
	if WOW.lockdown and not WOW.secure then
		WOW.blockedPanels = (WOW.blockedPanels or 0) + 1
		return
	end
	frame:Hide()
end
function GetUIPanel() end
-- The list in the game's quest panel, with nothing in it.
QuestScrollFrame = { GetChildren = function() end }
-- Who set a field: the game, or the add-on WOW.madeBy names for its table (WOW.madeBy[frame] = "Leatrix_Maps"; "": the game can't say which).
WOW.madeBy = {}
WOW.madeIn = {} -- where a frame was made: WOW.madeIn[frame] = "Interface/AddOns/MapUtils/mapmenu.lua:479"
function methods:GetSourceLocation()
	return WOW.madeIn[self]
end
function issecurevariable(t, k)
	local by = WOW.madeBy[t]
	if type(t) == "string" or by == nil or k == nil then
		return true, nil
	end
	return false, by
end

function issecretvalue()
	return false
end
function debugstack()
	return ""
end
function geterrorhandler()
	return function() end
end
function wipe(t)
	for k in pairs(t) do
		t[k] = nil
	end
	return t
end
SlashCmdList = {}
function date(fmt)
	return os.date(fmt, 0)
end
ACCEPT, CANCEL = "Accept", "Cancel"
ITEM_QUALITY_COLORS = {}
for i, c in pairs({ [0] = { 0.62, 0.62, 0.62 }, { 1, 1, 1 }, { 0.12, 1, 0 }, { 0, 0.44, 0.87 }, { 0.64, 0.21, 0.93 } }) do
	ITEM_QUALITY_COLORS[i] = { r = c[1], g = c[2], b = c[3] }
end
-- As this client: C_CurrencyInfo.GetCoinTextureString and GetMoneyString, no global GetCoinTextureString.
C_CurrencyInfo = {}
function C_CurrencyInfo.GetCoinTextureString(copper)
	local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
	local out = {}
	if g > 0 then
		out[#out + 1] = g .. "g"
	end
	if s > 0 then
		out[#out + 1] = s .. "s"
	end
	if c > 0 or #out == 0 then
		out[#out + 1] = c .. "c"
	end
	return table.concat(out, " ")
end
function GetCursorPosition()
	return WOW.cursorX or 0, WOW.cursorY or 0
end
function CreateColor(r, g, b, a)
	return { r = r, g = g, b = b, a = a or 1, SetRGBA = function(self, r2, g2, b2, a2)
		self.r, self.g, self.b, self.a = r2, g2, b2, a2
	end }
end
ABANDON_QUEST_CONFIRM = 'Abandon "%s"?'
ABANDON_QUEST_CONFIRM_WITH_ITEMS = 'Abandon "%s"? The following items will be destroyed: %s'
Enum = { GameRule = { WorldMapDisabled = 1 }, TooltipDataLineType = { QuestObjective = 8, QuestPlayer = 18 } }
Constants = { QuestWatchConsts = { MAX_QUEST_WATCHES = 25 } }
COMPLETE, HOME, WORLD, REPUTATION = "Complete", "Home", "World", "Reputation"
MAP_AND_QUEST_LOG, SUPER_TRACK_QUEST, STOP_SUPER_TRACK_QUEST = "Map & Quest Log", "Focus", "Stop focusing"
OBJECTIVES_WATCH_TOO_MANY = "You may only track 25 objectives at a time."
UIErrorsFrame = {}
function UIErrorsFrame:AddMessage(text, r, g, b) -- the red lines, newest last
	WOW.redLines[#WOW.redLines + 1] = { text, r, g, b }
end
C_GameRules = {}
function C_GameRules.IsGameRuleActive()
	return false
end
InputUtil = {}
function InputUtil.IsGamepadUIEnabled()
	return false
end
-- The game's controller side (tests/test_pad.lua has it do its work): there with a mouse too, with nothing in it.
GamepadMode = { FrameControlsManager = { shownFrames = {}, isUIFocused = false } }
SmartNavigation = {}
function SmartNavigation_MarkScrollFrameMaintainPreviousButtonOnScroll() end
C_RestrictedActions = {}
function C_RestrictedActions.IsAddOnRestrictionActive()
	return WOW.restricted or InCombatLockdown()
end
Enum.AddOnRestrictionType = { Combat = 0 }
Enum.AddOnRestrictionState = { Inactive = 0, Activating = 1, Active = 2 }
InputIconTextureSetUtility = {}
function InputIconTextureSetUtility.GetNormalActiveInputIconButtonTexture() end
function GameTooltip_ShowCompareItem() end
function DressUpLink(link)
	WOW.dressed = link
end
function C_Item.IsDressableItemByID()
	return true
end
MenuUtil = {}
function MenuUtil.CreateContextMenu() end -- T.FakeMenu (tests/harness.lua) keeps what it makes
C_Reputation = {}
function C_Reputation.GetFactionDataByID() end
-- What the game thinks of a quest's level: nothing till a test says it, so the level's own colour shows.
C_PlayerInfo = {}
function C_PlayerInfo.GetContentDifficultyQuestForPlayer() end
function C_PlayerInfo.CanUseItem()
	return true
end
function GetDifficultyColor(d)
	return GetQuestDifficultyColor(WOW.player.level + ({ [0] = -20, -5, 0, 3, 5 })[d])
end
-- The game's focus, its super-track.
C_SuperTrack = {}
function C_SuperTrack.GetSuperTrackedQuestID()
	return WOW.focused
end
function C_SuperTrack.SetSuperTrackedQuestID(id)
	WOW.focused = id
	WOW.Fire("SUPER_TRACKING_CHANGED")
end
function C_SuperTrack.ClearAllSuperTracked()
	C_SuperTrack.SetSuperTrackedQuestID(0)
end
-- The chat box: shut, and none opens.
ChatFrameUtil = {}
function ChatFrameUtil.GetActiveWindow() end
function ChatFrameUtil.InsertLink()
	return false
end
function ChatFrameUtil.OpenChat() end
function GetQuestLink() end

C_Texture = {}
function C_Texture.GetAtlasInfo(name)
	if noAtlas(name) then
		return nil
	end
	return { width = 64, height = 64, file = 1 }
end
QUEST_TAG_ATLAS = { COMPLETED = "QuestTurnin", FAILED = "QuestFailed", [81] = "questlog-questtypeicon-dungeon",
	[41] = "questlog-questtypeicon-pvp", [1] = "questlog-questtypeicon-group", [62] = "questlog-questtypeicon-raid" }

NineSliceUtil = {}
local layouts = {}
function NineSliceUtil.GetLayout(name)
	layouts[name] = layouts[name] or { TopLeftCorner = { atlas = "UI-Frame-TL" }, TopRightCorner = { atlas = "UI-Frame-TR" },
		BottomLeftCorner = { atlas = "UI-Frame-BL" }, BottomRightCorner = { atlas = "UI-Frame-BR" },
		TopEdge = { atlas = "_UI-Frame-T" }, BottomEdge = { atlas = "_UI-Frame-B" }, LeftEdge = { atlas = "!UI-Frame-L" },
		RightEdge = { atlas = "!UI-Frame-R" } }
	return layouts[name]
end

C_Map = {}
function C_Map.GetAreaInfo(id)
	return WOW.areaNames and WOW.areaNames[id]
end
function C_Map.GetMapInfo(id)
	return WOW.mapInfo and WOW.mapInfo[id]
end
-- The maps under `id` of type `kind`, whatever their depth: every one in WOW.mapInfo that says it is one (mapType).
function C_Map.GetMapChildrenInfo(id, kind)
	local out = {}
	for ui, m in pairs(WOW.mapInfo or {}) do
		if m.mapType == kind then
			out[#out + 1] = { mapID = ui, name = m.name, mapType = kind, parentMapID = id }
		end
	end
	return out
end
-- The map's art (UI/Map/MapPlace.lua) and the player's map.
function C_Map.GetMapArtLayers(id)
	local a = WOW.mapArt[id]
	return a and { a.layer } or {}
end
function C_Map.GetMapArtLayerTextures(id, layer)
	local a = WOW.mapArt[id]
	return a and layer == 1 and a.tiles or {}
end
function C_Map.GetBestMapForUnit()
	return WOW.playerMap
end
function C_Map.GetFallbackWorldMapID()
	return 947
end
function C_Map.MapHasArt()
	return true
end
function C_Map.GetMapArtID() end
C_MapExplorationInfo = {}
function C_MapExplorationInfo.GetExploredMapTextures(ui)
	return WOW.explored[ui]
end
-- All of map `ui` explored: one picture over the whole of its art.
function WOW.Explore(ui)
	local l = WOW.mapArt[ui].layer
	WOW.explored[ui] = { { textureWidth = l.layerWidth, textureHeight = l.layerHeight, offsetX = 0, offsetY = 0,
		isShownByMouseOver = false, fileDataIDs = { ui } } }
end
-- The player's place (UI/List/ListHere.lua): WOW.place = { sub, real, zone } (GetSubZoneText, GetRealZoneText,
-- GetZoneText); empty strings when unset, as the client between zones.
function GetSubZoneText()
	return WOW.place and WOW.place.sub or ""
end
function GetRealZoneText()
	return WOW.place and WOW.place.real or ""
end
function GetZoneText()
	return WOW.place and (WOW.place.zone or WOW.place.real) or ""
end
-- The dungeon, raid or battleground the player is in: WOW.instance = { name, kind, id }; out in the world, the continent.
function GetInstanceInfo()
	local at = WOW.instance or { name = "Kalimdor", kind = "none", id = 1 }
	return at.name, at.kind or "party", 1, "Normal", 5, 0, false, at.id
end
-- The world map: OpenWorldMap(uiMapID) shows it at that map (WOW.worldMap records the last one). App/Redirect.lua
-- hooks it by name.
function OpenWorldMap(map)
	WOW.worldMap = map
end
function C_Map.OpenWorldMap(map)
	OpenWorldMap(map)
end
function ToggleWorldMap() end
function ToggleQuestLog() end
function QuestMapFrame_OpenToQuestDetails() end

-- Tooltip
GameTooltip = newFrame("GameTooltip", "GameTooltip", UIParent)
GameTooltip:Hide()
-- As in the game, a tooltip put away belongs to no one.
function GameTooltip:Hide()
	methods.Hide(self)
	self._owner = nil
end
function GameTooltip:SetOwner(owner)
	self._owner = owner
	WOW.tooltip.lines = {}
end
function GameTooltip:ClearLines()
	WOW.tooltip.lines = {}
end
function GameTooltip:AddLine(text, r, g, b)
	WOW.tooltip.lines[#WOW.tooltip.lines + 1] = { text = text, r = r, g = g, b = b }
end
function GameTooltip:AddDoubleLine(left, right, lr, lg, lb, rr, rg, rb)
	WOW.tooltip.lines[#WOW.tooltip.lines + 1] = { text = left, right = right, r = lr, g = lg, b = lb }
end
function GameTooltip:SetText(text, r, g, b)
	WOW.tooltip.lines = { { text = text, r = r, g = g, b = b } }
end
function GameTooltip:IsOwned(f)
	return self._owner == f
end
function GameTooltip:SetQuestLogItem(kind, i)
	WOW.tooltip.lines = { { text = kind .. i } }
end
function GameTooltip:SetItemByID(id) -- nothing till the item is loaded
	local name = C_Item.GetItemInfo(id)
	WOW.tooltip.lines = name and { { text = name } } or {}
end
function GameTooltip:NumLines()
	return #WOW.tooltip.lines
end
-- Its first line's two texts: with no place, as no tooltip is ever laid out here (tests/test_theme.lua makes its own).
GameTooltipTextLeft1 = { GetLeft = function() end }
GameTooltipTextRight1 = { GetRight = function() end }
function GameTooltip_Hide()
	GameTooltip:Hide()
end

DEFAULT_CHAT_FRAME = newFrame("Frame", "DEFAULT_CHAT_FRAME", UIParent)
function DEFAULT_CHAT_FRAME:AddMessage(text)
	WOW.printed[#WOW.printed + 1] = tostring(text)
end

local fonts = {}
function CreateFont(name)
	local f = newFrame("Font", name)
	fonts[name] = f
	return f
end
GameFontNormal = CreateFont("GameFontNormal")
GameFontHighlight = CreateFont("GameFontHighlight")
GameFontNormalSmall = CreateFont("GameFontNormalSmall")
NumberFontNormalSmall = CreateFont("NumberFontNormalSmall")

WOW.Reset()
