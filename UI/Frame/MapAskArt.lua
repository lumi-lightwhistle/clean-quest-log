-- Clean Quest Log: the map-icons question's card pictures (UI/Frame/MapAsk.lua; the user's plan and its prototype,
-- 17 Dec 2026, docs/decisions/app.md): each card a 1:1 crop of the zone's own map art round the picked quest, with
-- the icons that pick would show there: Questie's (read from its map frames, as UI/Frame/MapPing.lua does; nothing
-- written) or the game's quest pins (C_QuestLog.GetQuestsOnMap), or both; the map's ping rings the picked quest's
-- spot once. The game's art and Questie's own icon files, read at run time: nothing shipped.
local _, ns = ...
local L = ns.Layout
local U = ns.U

local A = {}
ns.MapAskArt = A

local EXPAND = "Interface\\Minimap\\UI-Minimap-Ping-Expand"
local DISC, MARK = "UI-QuestPoi-QuestNumber", "UI-QuestIcon-TurnIn-Normal"

----------------------------------------
-- What each pick shows: Questie's icons and the game's pins on map ui ({ x, y } in 0..1)
----------------------------------------
-- Questie's world-map icons on ui, every quest's (shown or not: Questie's switch may be off now), the picked quest's
-- first in `mine`.
function A.QuestieIcons(ui, sel)
	local out, mine = {}, nil
	local loader = rawget(_G, "QuestieLoader")
	if not (ui and type(loader) == "table" and type(loader.ImportModule) == "function") then
		return out, mine
	end
	local ok, qm = ns.CallOut("Questie", loader.ImportModule, loader, "QuestieMap")
	local byQuest = ok and type(qm) == "table" and qm.questIdFrames
	if type(byQuest) ~= "table" then
		return out, mine
	end
	local max = L.mm.ask.max
	for id, names in pairs(byQuest) do
		for _, name in pairs(type(names) == "table" and names or {}) do
			local f = type(name) == "string" and rawget(_G, name)
			local tex = type(f) == "table" and f.texture
			if tex and f.UiMapID == ui and not f.miniMapIcon and type(f.x) == "number" and type(f.y) == "number" then
				local p = { x = f.x / 100, y = f.y / 100, file = tex:GetTexture() }
				if p.file and #out < max then
					out[#out + 1] = p
				end
				if id == sel and not mine then
					mine = p
				end
			end
		end
	end
	return out, mine
end

-- The game's quest pins on ui: a turn-in mark on a quest ready, else the numbered disc; the picked quest's in `mine`.
function A.GamePins(ui, sel)
	local out, mine = {}, nil
	local ok, list = pcall(C_QuestLog.GetQuestsOnMap, ui)
	if not (ui and ok and type(list) == "table") then
		return out, mine
	end
	for _, q in ipairs(list) do
		if type(q) == "table" and q.questID and q.x and q.y and #out < L.mm.ask.max then
			local done = C_QuestLog.IsComplete and C_QuestLog.IsComplete(q.questID)
			local p = { x = q.x, y = q.y, atlas = done and MARK or DISC }
			out[#out + 1] = p
			if q.questID == sel then
				mine = p
			end
		end
	end
	return out, mine
end

----------------------------------------
-- A card's picture
----------------------------------------
local function pooled(card, key, i, layer)
	card[key] = card[key] or {}
	local t = card[key][i]
	if not t then
		t = card.art:CreateTexture(nil, layer)
		card[key][i] = t
	end
	t:Show()
	return t
end

local function hideFrom(list, n)
	for i = n, #(list or {}) do
		list[i]:Hide()
	end
end

-- The crop: a cw x ch window (units) on the map box's scale, centred on (cx, cy) and kept on the map: its corner and
-- size in 0..1.
local function crop(cx, cy, cw, ch)
	local box = L.mmBox.map
	local fw, fh = math.min(1, cw / box.w), math.min(1, ch / box.h)
	local u = math.max(0, math.min(1 - fw, cx - fw / 2))
	local v = math.max(0, math.min(1 - fh, cy - fh / 2))
	return u, v, fw, fh
end

-- The art's tiles that meet the crop, each cut to it.
local function drawArt(card, ui, u, v, fw, fh, cw, ch)
	local info, tex = ns.MapArtLayer(ui)
	local n = 1
	if info then
		local tw, th = info.tileWidth / info.layerWidth, info.tileHeight / info.layerHeight
		local cols = math.ceil(info.layerWidth / info.tileWidth)
		for i, file in ipairs(tex) do
			local x0, y0 = ((i - 1) % cols) * tw, math.floor((i - 1) / cols) * th
			local l, r = math.max(x0, u), math.min(x0 + tw, u + fw)
			local t, b = math.max(y0, v), math.min(y0 + th, v + fh)
			if l < r and t < b then
				local tx = pooled(card, "tiles", n, "BACKGROUND")
				n = n + 1
				tx:SetTexture(file)
				tx:SetTexCoord((l - x0) / tw, (r - x0) / tw, (t - y0) / th, (b - y0) / th)
				tx:ClearAllPoints()
				tx:SetPoint("TOPLEFT", card.art, "TOPLEFT", U((l - u) / fw * cw), -U((t - v) / fh * ch))
				tx:SetSize(U((r - l) / fw * cw), U((b - t) / fh * ch))
			end
		end
	end
	hideFrom(card.tiles, n)
end

local function place(t, p, size, u, v, fw, fh, cw, ch)
	t:ClearAllPoints()
	t:SetPoint("CENTER", t:GetParent(), "TOPLEFT", U((p.x - u) / fw * cw), -U((p.y - v) / fh * ch))
	t:SetSize(U(size), U(size))
end

-- Draws `card` (MapAsk's: .art, the clipped picture; .ringF, the ping) for pick `kind` on map ui, cw x ch units: `q`
-- / `g`, Questie's icons and the game's pins ({ list, mine }: mine, the picked quest's spot).
function A.Draw(card, kind, ui, cw, ch, q, g)
	local P = L.mm.ask
	local mine = (kind ~= "bz" and q.mine) or (kind ~= "questie" and g.mine) or nil
	local focus = q.mine or g.mine or { x = 0.5, y = 0.5 }
	local u, v, fw, fh = crop(focus.x, focus.y, cw, ch)
	drawArt(card, ui, u, v, fw, fh, cw, ch)
	local n = 1
	if kind ~= "questie" then
		for _, p in ipairs(g.list) do
			local t = pooled(card, "icons", n, "ARTWORK")
			n = n + 1
			ns.Atlas(t, p.atlas)
			t:SetTexCoord(0, 1, 0, 1)
			place(t, p, P.bzPin, u, v, fw, fh, cw, ch)
		end
	end
	if kind ~= "bz" then
		for _, p in ipairs(q.list) do
			local t = pooled(card, "icons", n, "ARTWORK")
			n = n + 1
			t:SetTexture(p.file)
			t:SetTexCoord(0, 1, 0, 1)
			place(t, p, P.qIcon, u, v, fw, fh, cw, ch)
		end
	end
	hideFrom(card.icons, n)
	card.ringAt = mine
	if mine then
		card.ringF:ClearAllPoints()
		card.ringF:SetPoint("CENTER", card.art, "TOPLEFT", U((mine.x - u) / fw * cw), -U((mine.y - v) / fh * ch))
	end
end

----------------------------------------
-- The ping: the map's ring (UI/Frame/MapPing.lua's timing, L.mm.ping), twice, on the picked quest's spot
----------------------------------------
function A.MakeRing(card)
	local P, T = L.mm.ask, L.mm.ping
	local f = CreateFrame("Frame", nil, card.art)
	f:SetSize(1, 1)
	local ring = f:CreateTexture(nil, "OVERLAY")
	ring:SetTexture(EXPAND)
	ring:SetBlendMode("ADD")
	ring:SetSize(U(P.ring), U(P.ring))
	ring:SetPoint("CENTER")
	ring:SetAlpha(0)
	local grow = ring:CreateAnimationGroup()
	grow:SetLooping("REPEAT")
	local sc = grow:CreateAnimation("Scale")
	sc:SetScaleFrom(T.from, T.from)
	sc:SetScaleTo(T.to, T.to)
	sc:SetDuration(T.grow * T.pace)
	local blink = ring:CreateAnimationGroup()
	for i, at in ipairs(T.blink.at) do
		local a = blink:CreateAnimation("Alpha")
		local up = i % 2 == 1
		a:SetFromAlpha(up and 0 or 1)
		a:SetToAlpha(up and 1 or 0)
		a:SetStartDelay(at * T.pace)
		a:SetDuration(T.blink.dur * T.pace)
	end
	blink:SetScript("OnFinished", function()
		card.loops = (card.loops or 1) - 1
		grow:Stop()
		if card.loops > 0 then
			grow:Play()
			blink:Play()
		else
			ring:SetAlpha(0)
		end
	end)
	card.ringF, card.ring, card.grow, card.blink = f, ring, grow, blink
end

-- Plays the ring on a card with the picked quest's spot (L.mm.ping.loops times).
function A.Ping(card)
	card.grow:Stop()
	card.blink:Stop()
	card.ring:SetAlpha(0)
	if card.ringAt then
		card.loops = L.mm.ping.loops
		card.grow:Play()
		card.blink:Play()
	end
end
