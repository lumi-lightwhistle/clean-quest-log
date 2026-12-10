-- Clean Quest Log: the chain's rows and the expanded step's details (PLAN.md 4.8, renderDrawer 667, detailHTML 657):
-- the path pieces, a row's hover and click, the details panel and its layout. UI/Drawer/ChainRender.lua lays them
-- out through ns.DrawerKit.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local Logic = ns.Logic
local max, min = math.max, math.min
local K = ns.DrawerKit -- created in UI/Drawer/DrawerFrame.lua

local SELBAND = "Interface\\QuestFrame\\UI-QuestLogTitleHighlight"
local WHITE = "Interface\\Buttons\\WHITE8X8"
-- The mock's selband.png is the game's title highlight as the log draws it for an orange quest (cut from a
-- screenshot): the current row shows that band, so it is tinted with the orange difficulty colour.
local BAND = { 1, 0.5, 0.25 }

local U = ns.U

------------------------------------------------------------------------------------------------------------------------
-- The chain's rows and details (renderDrawer 667, detailHTML 657)
------------------------------------------------------------------------------------------------------------------------
-- A place's coordinates as the details write them (from Show on map's section, its only user is fillDetail).
local function coord(v)
	return tostring(v)
end

-- A path piece: solid green where the path is walked, else the dotted PathDot tiled down `len` units.
local function pathPiece(t, walked, len)
	if walked then
		t:SetTexture(WHITE)
		t:SetTexCoord(0, 1, 0, 1)
		t:SetVertexColor(C.pathDone[1], C.pathDone[2], C.pathDone[3], 1)
	else
		t:SetTexture(ns.MEDIA .. "PathDot", "REPEAT", "REPEAT")
		t:SetTexCoord(0, 1, 0, len / L.chain.path.dot)
		t:SetVertexColor(C.pathAhead[1], C.pathAhead[2], C.pathAhead[3], 1)
	end
end

local function rowEnter(row)
	if not row.data or row.data.state == "current" then
		return
	end
	local w = row:GetWidth()
	if ns.Idea("light") then
		-- .fx-light .cr:hover: gold 16 % -> 5 % at 70 % -> clear
		row.hoverA:SetWidth(w * 0.7)
		K.Gradient(row.hoverA, "HORIZONTAL", { 1, 209 / 255, 0, 0.16 }, { 1, 209 / 255, 0, 0.05 })
		K.Gradient(row.hoverB, "HORIZONTAL", { 1, 209 / 255, 0, 0.05 }, { 1, 209 / 255, 0, 0 })
		row.hoverB:Show()
	else
		-- .cr:hover: white 7 %
		row.hoverA:SetWidth(w)
		K.Gradient(row.hoverA, "HORIZONTAL", { 1, 1, 1, 0.07 }, { 1, 1, 1, 0.07 })
		row.hoverB:Hide()
	end
	row.hoverA:Show()
end

local function rowLeave(row)
	row.hoverA:Hide()
	row.hoverB:Hide()
end

local function rowClick(row)
	local S = ns.S
	S.step = (S.step == row.index) and -1 or row.index
	ns.RenderDrawer()
end

local function makeRow(parent)
	local R = L.chainRow
	local row = CreateFrame("Button", nil, parent)
	row:SetHeight(U(R.h))
	row:RegisterForClicks("LeftButtonUp")
	row.hoverA = row:CreateTexture(nil, "BACKGROUND", nil, 1)
	row.hoverA:SetTexture(WHITE)
	row.hoverA:SetPoint("TOPLEFT")
	row.hoverA:SetPoint("BOTTOMLEFT")
	row.hoverB = row:CreateTexture(nil, "BACKGROUND", nil, 1)
	row.hoverB:SetTexture(WHITE)
	row.hoverB:SetPoint("TOPLEFT", row.hoverA, "TOPRIGHT")
	row.hoverB:SetPoint("BOTTOMRIGHT")
	rowLeave(row)
	row.band = row:CreateTexture(nil, "BACKGROUND", nil, 2)
	row.band:SetAllPoints(row)
	row.band:SetTexture(SELBAND)
	row.band:SetBlendMode("ADD")
	row.band:SetVertexColor(BAND[1], BAND[2], BAND[3], 1)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(U(R.icon), U(R.icon))
	row.icon:SetPoint("LEFT", row, "LEFT", U(R.bleed), 0)
	row.text = ns.Text(row, R.font, C.next)
	row.text:SetPoint("LEFT", row, "LEFT", U(R.bleed + R.icon + R.gap), 0)
	local P = L.chain.path
	row.up = row:CreateTexture(nil, "ARTWORK", nil, 1)
	row.up:SetSize(U(P.w), U(P.stub))
	row.up:SetPoint("TOPLEFT", row, "TOPLEFT", U(R.bleed + P.x), 0)
	row.down = row:CreateTexture(nil, "ARTWORK", nil, 1)
	row.down:SetSize(U(P.w), U(P.stub))
	row.down:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", U(R.bleed + P.x), 0)
	row:SetScript("OnEnter", rowEnter)
	row:SetScript("OnLeave", rowLeave)
	row:SetScript("OnClick", rowClick)
	ns.LevelNew(row)
	return row
end

-- The expanded step's details (.cd): place line, Starts / Ends with their places, Reward, the objective clamped to
-- two lines, Show on map; and the path piece down its left.
function ns.MakeChainDetail(parent)
	local D = L.chain.detail
	local d = CreateFrame("Frame", nil, parent)
	d:Hide()
	local function text(color)
		local fs = ns.Text(d, D.font, color)
		fs:SetJustifyV("TOP")
		return fs
	end
	d.loc = text(C.detail)
	d.startK, d.startV, d.startLoc = text(C.detailKey), text(C.detailVal), text(C.detail)
	d.endK, d.endV, d.endLoc = text(C.detailKey), text(C.detailVal), text(C.detail)
	d.rewardK, d.rewardV = text(C.detailKey), text(C.detailVal)
	d.startK:SetText("Starts")
	d.endK:SetText("Ends")
	d.rewardK:SetText("Reward")
	d.ob = text(C.detail)
	-- The place lines and the objective wrap in CSS line boxes (spacing = line height - font size).
	for _, fs in ipairs({ d.loc, d.startLoc, d.endLoc, d.ob }) do
		fs:SetWordWrap(true)
		fs:SetSpacing(U(D.lh - D.font))
	end
	if d.ob.SetMaxLines then
		d.ob:SetMaxLines(D.obLines)
	end
	local M = L.chain.map
	d.map = ns.RedButton(d, 80, M.h, "Show on map", M.font)
	d.map:SetScript("OnClick", function(self)
		if self.place then
			ns.ShowOnMap(self.place)
		end
	end)
	d.path = d:CreateTexture(nil, "ARTWORK", nil, 1)
	d.path:SetWidth(U(L.chain.path.w))
	d.path:SetPoint("TOPLEFT", d, "TOPLEFT", U(L.chain.path.x), 0)
	d.path:SetPoint("BOTTOMLEFT", d, "BOTTOMLEFT", U(L.chain.path.x), 0)
	return d
end

local function lines(fs)
	local n = fs.GetNumLines and fs:GetNumLines() or 1
	return (n and n >= 1) and n or 1
end

-- Lays the details out for row `r` at width w (the content width); returns the detail's height.
local function fillDetail(d, r, w)
	local D = L.chain.detail
	local lh, x, tw = D.lh, D.padL, w - D.padL
	local all = { d.loc, d.startK, d.startV, d.startLoc, d.endK, d.endV, d.endLoc, d.rewardK, d.rewardV, d.ob }
	for _, fs in ipairs(all) do
		fs:Hide()
	end
	d.map:Hide()
	local y, prev = D.padT, nil
	local function block(mt, mb, place)
		y = y + (prev and Logic.Collapse(prev, mt) or mt)
		y = y + place(y)
		prev = mb
	end
	-- One wrapping line of text (a .loc or plain div): height in line boxes.
	local function line(fs, text)
		return function(top)
			fs:SetWidth(U(tw))
			fs:SetText(text)
			fs:ClearAllPoints()
			fs:SetPoint("TOPLEFT", d, "TOPLEFT", U(x), -U(top + (lh - D.font) / 2))
			fs:Show()
			return lines(fs) * lh
		end
	end
	-- "Key value" on one line: the key, 5 units, then the value (ellipsised to the width left).
	local function pair(k, v, text)
		return function(top)
			local ty = -U(top + (lh - D.font) / 2)
			k:ClearAllPoints()
			k:SetPoint("TOPLEFT", d, "TOPLEFT", U(x), ty)
			k:Show()
			local kw = k:GetStringWidth() / L.k
			v:SetText(text)
			local nat = (v.GetUnboundedStringWidth and v:GetUnboundedStringWidth() or v:GetStringWidth()) / L.k
			v:SetWidth(U(max(0, min(nat, tw - kw - D.keyGap))))
			v:ClearAllPoints()
			v:SetPoint("TOPLEFT", d, "TOPLEFT", U(x + kw + D.keyGap), ty)
			v:Show()
			return lh
		end
	end
	local function place(p)
		return (p.zone or "") .. (p.x and (" " .. coord(p.x) .. ", " .. coord(p.y)) or "")
	end
	block(0, D.locMB, line(d.loc, (r.zone and (r.zone .. " \194\183 ") or "") .. "Level " .. tostring(r.level or "?")))
	local s, e = r.start, r["end"]
	if s then
		block(0, 0, pair(d.startK, d.startV, s.name or "?"))
		block(0, D.locMB, line(d.startLoc, place(s)))
	end
	if e and (not s or e.name ~= s.name) then
		block(0, 0, pair(d.endK, d.endV, e.name or "?"))
		block(0, D.locMB, line(d.endLoc, place(e)))
	end
	if r.xp then
		block(0, 0, pair(d.rewardK, d.rewardV, Logic.Fmt(r.xp) .. " XP"))
	end
	if r.obj then
		block(D.obMT, D.obMB, function(top)
			local ob = d.ob
			ob:SetWidth(U(tw))
			ob:SetText(r.obj)
			local n = min(D.obLines, lines(ob))
			ob:SetHeight(U(n * lh))
			ob:ClearAllPoints()
			ob:SetPoint("TOPLEFT", d, "TOPLEFT", U(x), -U(top + (lh - D.font) / 2))
			ob:Show()
			return n * lh
		end)
	end
	if s and s.x then
		local M = L.chain.map
		block(0, 0, function(top)
			local b = d.map
			b.place = s
			local cap = ns.RedCap and ns.RedCap(M.h) or 0
			b:SetWidth(U(b.label:GetStringWidth() / L.k + 2 * M.pad + 2 * cap))
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", d, "TOPLEFT", U(x), -U(top + M.line - M.h))
			b:Show()
			return M.line
		end)
	end
	return y + (prev or 0) + D.padB
end
K.PathPiece, K.MakeRow, K.FillDetail = pathPiece, makeRow, fillDetail
