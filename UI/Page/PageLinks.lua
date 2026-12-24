-- Clean Quest Log: the page's links to a person on the docked map (moved from PageBlocks.lua in the turn-in click round,
-- 14 Dec 2026): the turn-in in the objective's words, and who gives a chain step shown on the page (PageStep.lua). The
-- pointer lights them up on the map, a click goes there (round 44 part 5, docs/decisions/map-light.md). Placed over the
-- render's context (PageRender.lua adds the blocks in order).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local P = ns.PageText
local K = ns.PageKit

local U = ns.U

----------------------------------------
-- A link: its words, underline and map icon
----------------------------------------
-- The turn-in in the words (round 42, the user's pick "In the words", 21 Dec 2026; docs/decisions/page-links.md): where the
-- objective names the turn-in (Logic.TurninWords) the name is the link, in blue (C.turnin), underlined faintly, the map
-- icon after it; else "Turn in to <name>." has a line of its own under the objective (B.turnin; round 65, the user's pick),
-- or is the objective when the quest has none. Laid line by line (K.LinkWords, PageInk.lua) so its place is known: a
-- button (B.metaBtn) over the name and icon, its `line` under the name, its `icon` in the room the spaces after the name
-- keep for it. Under the pointer the name turns
-- C.turninHot, its underline full, the icon lit (`lit`, its copy added on top), and the person lights up on the docked
-- map, or shows on the small one (ns.MapLight.Peek, UI/Frame/MapLight.lua); with neither, the tooltip says the NPC, where
-- (zone and coordinates) and what a click does. A click takes the map there (ns.PickTurnin); while they are lit on it
-- the name keeps a light behind it (PageLamp.lua). L.meta: the icon `icon` square, at least `gap` clear each side, on the
-- capitals' middle, its lit copy at `lit`; the underline `line` thick, `under` below the baseline, at `a` (1 when hot).
-- Not an icon inside the text (|T): the game drew that with its middle at the capitals' top and its offsets moved the
-- art but not the words after it (seen in game, 21 Dec 2026: "not vertically aligned correctly, and there's not any
-- spacing"). A chain step's giver (B.giverBtn) is the same link.
local function dye(c)
	return ("|cff%02x%02x%02x"):format(math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5),
		math.floor(c[3] * 255 + 0.5))
end

-- A link paragraph's text with the link's colour in place of its "\1": C.turnin, or C.turninHot under the pointer.
function K.LinkText(raw, hot)
	return (raw:gsub("\1", dye(hot and C.turninHot or C.turnin)))
end

local function tint(btn, hot)
	if not btn.kind then
		return -- taken off the page (hideLink): nothing of it shows
	end
	btn.fs:SetText(K.LinkText(btn.raw, hot))
	local c = hot and C.turninHot or C.turnin
	btn.line:SetColorTexture(c[1], c[2], c[3], hot and 1 or L.meta.a)
	btn.lit:SetShown(hot)
end

-- Whether your quest q can be handed in, in words, and their kind (Logic.TurninNote); also the map's (MapLight.lua).
function ns.TurninNote(q)
	return ns.Logic.TurninNote(q, (ns.Snapshot.Details.Get(q.id) or {}).obj)
end

-- The tooltip: what they do for the quest (btn.verb), where (zone and coordinates), for your quest whether it can be
-- handed in, what a click does.
local function linkTip(btn)
	local t = btn.turnin
	local at = t.zone and t.zone ~= "" and t.zone or nil
	if btn.at then
		at = (at and (at .. " \194\183 ") or "") .. btn.at
	end
	local lines = {}
	if at then
		lines[1] = { key = at, dim = true }
	end
	local q = not btn.step and ns.M and ns.M.byId[ns.S.sel]
	if q then
		local note, kind = ns.TurninNote(q)
		lines[#lines + 1] = { key = note, color = C.note[kind] }
	end
	if ns.ZoneMap(t.zoneID) then
		lines[#lines + 1] = { key = "Click to show " .. (t.name or "them") .. " on the map" }
	end
	ns.Tip(btn, btn.verb .. " " .. (t.name or "?"), lines)
end

local function enter(btn)
	btn.over = true
	tint(btn, true)
	if ns.MapLight.Peek(btn, btn.kind) then
		GameTooltip_Hide() -- a map says it all
	else
		linkTip(btn)
	end
end

local function leave(btn)
	btn.over = nil
	tint(btn, false)
	ns.MapLight.Unpeek(btn)
	GameTooltip_Hide()
end

local function makeLink(content, path, verb)
	local btn = CreateFrame("Button", nil, content)
	btn.verb = verb
	btn.line = content:CreateTexture(nil, "OVERLAY")
	btn.icon = content:CreateTexture(nil, "OVERLAY")
	btn.lit = content:CreateTexture(nil, "OVERLAY", nil, 1)
	btn.lit:SetBlendMode("ADD")
	btn.lit:SetAlpha(L.meta.lit)
	for _, t in ipairs({ btn.icon, btn.lit }) do
		t:SetTexture(path)
		t:SetSize(U(L.meta.icon), U(L.meta.icon))
	end
	btn:SetScript("OnEnter", enter)
	btn:SetScript("OnLeave", leave)
	btn:SetScript("OnHide", function(self)
		if self.over and self.kind then -- (taken off by a draw of the page: K.EndLinks)
			leave(self)
		end
	end)
	btn:SetScript("OnClick", function(self)
		if self.step then
			ns.PickStepPlace(self.kind, self) -- a chain step's person: the step stays
		else
			ns.PickTurnin(self)
		end
	end)
	ns.ArmRightBack(btn) -- a right-click goes Back, as anywhere on the page (UI/Frame/Swap.lua)
	return btn
end

local function hideLink(btn)
	btn.line:Hide()
	btn.icon:Hide()
	btn.lit:Hide()
	btn.kind = nil
	btn:Hide()
end

function K.HideLinks(B)
	hideLink(B.metaBtn)
	hideLink(B.giverBtn)
	B.turnin:Hide()
end

-- The page drawn: the link the pointer was on, still there, drawn afresh with its place on the map; else left. A clicked
-- line's light in its new place (PageLamp.lua).
function K.EndLinks(B)
	for _, btn in ipairs({ B.metaBtn, B.giverBtn }) do
		if btn.over then
			local on = btn.kind and btn:IsMouseOver()
			local settle = on and enter or leave
			settle(btn)
		end
	end
	K.PlaceLamp()
end

function K.BuildTurnin(B, content)
	local questie = C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Questie")
	B.metaIconPath = questie and K.MAP_ICON or (ns.MEDIA .. "ChainLink")
	B.metaBtn = makeLink(content, B.metaIconPath, "Turn in to")
	B.metaLine, B.metaIcon, B.metaLit = B.metaBtn.line, B.metaBtn.icon, B.metaBtn.lit
	B.turnin = K.Para(content, P.body, C.ink)
	B.giver = K.Para(content, P.body, C.ink)
	B.giverBtn = makeLink(content, B.metaIconPath, "Given by")
	K.HideLinks(B)
	ns.LinkNames(F.page, function() -- the title, into chat: your quest's, or the chain step's in its place
		return B.title:IsMouseOver() and (F.pageStep or not ns.ExampleQuest() and ns.S.sel) or nil
	end)
end

----------------------------------------
-- Placing
----------------------------------------
-- The room after a name for its icon: that many spaces, and their width.
local function iconRoom()
	local sp = K.Space()
	local n = math.max(1, math.ceil((L.meta.icon + 2 * L.meta.gap) / sp))
	return (" "):rep(n), n * sp
end

-- The link's parts over its name where the paragraph laid it (at: K.PlaceLinkPara's); t: who it shows.
local function placeLink(ctx, btn, t, name, at, room)
	local spec, DF, M = P.body, L.dropcap.friz, L.meta
	btn.turnin, btn.fs, btn.raw, btn.step = t, at.fs, at.raw, ctx.step
	btn.kind = not ctx.step and "end" or btn == ctx.B.giverBtn and "from" or "to"
	btn.at = t.x and t.y and (tostring(t.x) .. ", " .. tostring(t.y)) or nil
	local nw = K.Measure(name)
	local base = at.y + (spec.lh - spec.size) / 2 + (DF.top + DF.cap) * spec.size -- the name's baseline
	btn.line:ClearAllPoints()
	btn.line:SetPoint("TOPLEFT", ctx.content, "TOPLEFT", U(at.x), -U(base + M.under))
	btn.line:SetSize(U(nw), U(M.line))
	btn.line:Show()
	for _, tex in ipairs({ btn.icon, btn.lit }) do -- in the middle of its room, on the capitals' middle
		tex:ClearAllPoints()
		tex:SetPoint("CENTER", ctx.content, "TOPLEFT", U(at.x + nw + room / 2), -U(base - DF.cap * spec.size / 2))
	end
	btn.icon:Show()
	local N = M.lamp -- where a click lights it
	btn.box = { x = at.x - N.side, y = base - DF.cap * spec.size / 2 - N.h / 2, w = nw + room + N.side, h = N.h }
	btn:ClearAllPoints()
	btn:SetPoint("TOPLEFT", ctx.content, "TOPLEFT", U(at.x), -U(at.y))
	btn:SetSize(U(nw + room), U(spec.lh))
	btn:Show()
	tint(btn, false)
end

-- The objective holding the turn-in (ctx.turnin) in `fs` at `top`, with the drop cap when it is free; its height. A
-- sentence of ours goes under it, as far as the story's paragraphs are apart.
function K.PlaceTurninPara(ctx, fs, top)
	local x0, W, t = ctx.x0, ctx.W, ctx.turnin
	local before, name, after, above = ns.Logic.TurninWords(ctx.e.obj, t.name or "?")
	local tail, room = iconRoom()
	local link = K.LinkWords(before, name, after, tail) -- the icon's room, kept by the words
	local over, h, at = 0, nil, nil
	if above then
		over = K.FirstPara(ctx, fs, top, above) + L.block.para.mb
		fs = ctx.B.turnin
	elseif ctx.capFree then
		ctx.capFree = false
		h, at = K.PlaceDropCap(P.body, x0, top, W, nil, link)
		if h then
			fs:Hide()
		end
	end
	if not h then
		h, at = K.PlaceLinkPara(fs, P.body, x0, top + over, W, link)
	end
	placeLink(ctx, ctx.B.metaBtn, t, name, at, room)
	return over + h
end

-- Who gives a chain step: their name the link, then where ("Tinkee Steamboil, Burning Steppes").
function K.PlaceGiver(ctx, top, t)
	local tail, room = iconRoom()
	local zone = t.zone and t.zone ~= "" and (", " .. t.zone) or ""
	local h, at = K.PlaceLinkPara(ctx.B.giver, P.body, ctx.x0, top, ctx.W, K.LinkWords("", t.name or "?", zone, tail))
	placeLink(ctx, ctx.B.giverBtn, t, t.name or "?", at, room)
	return h
end
