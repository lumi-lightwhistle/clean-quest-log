-- Clean Quest Log: rendering the chain drawer (PLAN.md 4.8, renderDrawer 667): the chain's layout (heading, XP sum,
-- rule, rows, details, path), its scrolling, and the tab's label and seal.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
local min = math.min
local K = ns.DrawerKit -- created in UI/Drawer/DrawerFrame.lua

-- Row icons (Kerzo's own uses, PLAN.md 4.8); future rows get the PathRing with the path idea.
local ICONS = { done = "Interface\\RaidFrame\\ReadyCheck-Ready", current = "Interface\\ChatFrame\\ChatFrameExpandArrow",
	next = "Interface\\GossipFrame\\AvailableQuestIcon" }
local ROW_TEXT = { done = "done", current = "white", next = "next", future = "future" }

local U = ns.U

------------------------------------------------------------------------------------------------------------------------
-- The chain's layout, scrolling and rendering (renderDrawer 667)
------------------------------------------------------------------------------------------------------------------------
-- Lays the whole chain out at content width w; returns the content's height (padding included) and the row
-- frames and detail position used.
local function layoutChain(chain, w)
	local CH, R, P = L.chain, L.chainRow, L.chain.path
	local inner = L.drawer.inner
	local content = F.drawerContent
	local head = F.chainHead
	local x0 = inner.l
	local y = inner.t
	head.title:ClearAllPoints()
	head.title:SetPoint("TOPLEFT", content, "TOPLEFT", U(x0), -U(y + (CH.head.lh - CH.head.font) / 2))
	head.title:Show()
	head.step:SetText(("Step %d of %d"):format(chain.current, chain.total))
	head.step:ClearAllPoints()
	head.step:SetPoint("TOPRIGHT", content, "TOPLEFT", U(x0 + w),
		-U(y + CH.step.dy + (CH.step.lh - CH.step.font) / 2))
	head.step:Show()
	y = y + CH.head.lh + CH.sum.mt
	head.sum:SetText(("%s XP across %d steps"):format(Logic.Fmt(Logic.ChainXP(chain)), chain.total))
	head.sum:ClearAllPoints()
	head.sum:SetPoint("TOPLEFT", content, "TOPLEFT", U(x0), -U(y + (CH.sum.lh - CH.sum.font) / 2))
	head.sum:Show()
	y = y + CH.sum.lh + CH.sum.mb
	head.rule:ClearAllPoints()
	head.rule:SetPoint("TOPLEFT", content, "TOPLEFT", U(x0), -U(y))
	head.rule:SetSize(U(w), U(CH.rule.h))
	head.rule:Show()
	y = y + CH.rule.h + CH.rule.mb

	local S = ns.S
	local pathOn = ns.Idea("path")
	local rows = chain.rows
	local d = F.chainDetail
	local detailRow
	for i, r in ipairs(rows) do
		local row = F.chainRows[i]
		if not row then
			row = K.MakeRow(content)
			F.chainRows[i] = row
		end
		row.index, row.data = i, r
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", content, "TOPLEFT", U(x0 - R.bleed), -U(y))
		row:SetWidth(U(w + 2 * R.bleed))
		local lv = r.level or "?"
		if r.levelHi and r.levelHi ~= r.level then
			lv = lv .. "-" .. r.levelHi
		end
		local text = ("%s. [%s] %s"):format(r.range, tostring(lv), r.title or "?")
		row.text:SetText(text)
		local nat = (row.text.GetUnboundedStringWidth and row.text:GetUnboundedStringWidth()
			or row.text:GetStringWidth()) / L.k
		row.text:SetWidth(U(min(nat, w - R.icon - R.gap)))
		local col = C[ROW_TEXT[r.state] or "future"]
		row.text:SetTextColor(col[1], col[2], col[3])
		row.band:SetShown(r.state == "current")
		local icon = ICONS[r.state] or (pathOn and (ns.MEDIA .. "PathRing")) or nil
		row.icon:SetTexture(icon)
		row.icon:SetShown(icon ~= nil)
		row:Show()
		y = y + R.h
		if i == S.step then
			detailRow = r
			d:ClearAllPoints()
			d:SetPoint("TOPLEFT", content, "TOPLEFT", U(x0), -U(y))
			d:SetWidth(U(w))
			local h = K.FillDetail(d, r, w)
			d:SetHeight(U(h))
			d:Show()
			d.top, d.h = y, h
			y = y + h
		end
	end
	for i = #rows + 1, #F.chainRows do
		F.chainRows[i]:Hide()
		F.chainRows[i].data = nil
	end
	if not detailRow then
		d:Hide()
	end

	-- Path pieces (.fx-path): stubs above / below each icon, down the open detail. Green where walked: both stubs of a
	-- done row, the stub above the current row, and a done row's detail; dotted ahead. Hidden: above the first row,
	-- below the last row, and below the last row and down its detail when that detail ends the list.
	for i, r in ipairs(rows) do
		local row = F.chainRows[i]
		local last = i == #rows
		local open = i == S.step
		K.PathPiece(row.up, r.state == "done" or r.state == "current", P.stub)
		K.PathPiece(row.down, r.state == "done", P.stub)
		row.up:SetShown(pathOn and i > 1)
		row.down:SetShown(pathOn and not last)
		if open then
			K.PathPiece(d.path, r.state == "done", d.h)
			d.path:SetShown(pathOn and not last)
		end
	end
	return y + inner.b
end

-- The drawer's slim scroll (ns.SlimScroll): the inner panel up to innerMax tall, the thumb with no track.
local function drawScroll(total)
	local S = ns.S
	local H = min(total, L.drawer.innerMax)
	S.drawerOff = ns.SlimScroll(F.drawerContent, F.drawerArea, F.drawerThumb, nil, S.drawerOff, total, H)
end

function ns.ScrollDrawer(d)
	ns.S.drawerOff = (ns.S.drawerOff or 0) + d
	drawScroll(F.drawerTotal or 0)
end

-- The drawer's content for the selected quest's chain, and the box's height: the inner panel holds the content
-- (padding included) up to 404, then scrolls with the content 8.67 narrower for the thumb.
local function renderChain(chain)
	local S = ns.S
	if F.drawerFor ~= S.sel then
		F.drawerFor = S.sel
		S.drawerOff = 0
	end
	local inner = L.drawer.inner
	local total
	if chain then
		if S.step == nil then
			S.step = Logic.DefaultStep(chain) or -1
		end
		local w = L.drawer.w - L.drawer.pad.l - L.drawer.pad.r - inner.l - inner.r
		total = layoutChain(chain, w)
		if total > L.drawer.innerMax then
			total = layoutChain(chain, w - L.thumb.w)
		end
	else
		for _, fs in pairs(F.chainHead) do
			fs:Hide()
		end
		for _, row in ipairs(F.chainRows) do
			row:Hide()
			row.data = nil
		end
		F.chainDetail:Hide()
		total = inner.t + inner.b
	end
	F.drawerTotal = total
	local pad = L.drawer.pad
	F.drawer:SetHeight(U(pad.t + min(total, L.drawer.innerMax) + pad.b))
	F.drawerContent:SetHeight(U(total))
	drawScroll(total)
end

function ns.RenderDrawer()
	local chain = ns.SelectedChain()
	local tab = F.tab
	tab:SetAlpha(chain and 1 or 0.5)
	if chain then
		tab.text:SetText("Quest Chain  " .. C.code.tabCount .. chain.current .. "/" .. chain.total .. "|r")
	else
		tab.text:SetText("Quest Chain")
	end
	ns.PlaceTabParts()
	tab.seal:SetShown(ns.Idea("seal"))
	tab.seal:SetDesaturated(not chain)
	local v = chain and 1 or 0.8
	tab.seal:SetVertexColor(v, v, v, 1)
	renderChain(chain)
	ns.SyncDrawer()
end
