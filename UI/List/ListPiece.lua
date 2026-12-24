-- Clean Quest Log: a piece of the quest list as a picture in the settings (24 Dec 2026, docs/decisions/settings.md): the list's own
-- ground, headings and rows, at their real size, with an example's quests (ListSample.lua) and the settings the picture stands for,
-- whatever is picked. Nothing in it takes the mouse.
local _, ns = ...
local L = ns.Layout
local Logic = ns.Logic
local U, px = ns.U, ns.Px
local K = ns.ListKit

----------------------------------------
-- One picture
----------------------------------------
-- On frame `pic` (cut to it): list `name`; values(): the fields it is drawn with; from(): how much of its left and its top is
-- cut off, in the settings' pixels. Returns what draws it again as things are now.
function ns.ListPiece(pic, name, values, from)
	local on = CreateFrame("Frame", nil, pic)
	local ground = ns.Surface(on, "BACKGROUND", -8, "list")
	local area = CreateFrame("Frame", nil, on)
	area:SetSize(1, 1)
	local rows, beds, list, made = {}, {}, K.SampleList(name), nil
	ns.Paint(function() -- another look: all of it afresh
		for _, row in ipairs(rows) do
			row.memo = nil
		end
		for _, b in ipairs(beds) do
			b.key = nil
		end
	end)
	local function fillRows(tops)
		for i, r in ipairs(list) do
			local row = rows[i]
			if not row then
				row = K.MakeRow(area)
				rows[i], row.idx, row.still, made = row, i, true, true
			end
			if row.sized ~= K.Sizes() then
				K.SizeRow(row)
			end
			row.heads, row.data, row.h = ns.Tex("heads", "look"), r, nil
			row:SetPoint("TOPLEFT", area, "TOPLEFT", 0, -U(tops[i]))
			K.FillRow(row, r, L.row.wScroll)
		end
	end
	-- What lies behind an open zone's quests.
	local function fillBeds(tops)
		local B = K.Bed
		local blocks = B.blocks(list, tops, 1)
		for i, z in ipairs(blocks) do
			local b = beds[i]
			if not b then
				b, made = B.new(area), true
			end
			beds[i], b.still, b.zone, b.top = b, true, z.r.zone, z.y
			B.draw(b, z.r, L.ls.w, z.h, z.last or false)
			ns.Place(b, area, 0, z.y, nil, nil)
			B.picture(b, 0)
			b:Show()
		end
		for i = #blocks + 1, #beds do
			beds[i]:Hide()
		end
	end
	return function()
		ns.WithSettings(values(), function()
			L.SetListSize(ns.ListSize())
			local x, y = from()
			local w, h = L.list.w, pic:GetHeight() / L.k + px(y)
			ns.Place(on, pic, -px(x), -px(y), w, h)
			ground.k = nil -- drawn afresh
			ns.PlaceSurface(ground, w, L.list.h, 0, w, 0, h)
			ns.Place(area, on, L.ls.x - L.list.x, L.ls.y - L.list.y, nil, nil)
			for _, r in ipairs(list) do
				r.h = r.kind == "zone" and L.zone.h or nil -- its own, should its picture be drawn again when the list is another size
			end
			local tops = Logic.RowTops(list, L.zone, L.row.h, L.listPad.top, 0, 0)
			fillRows(tops)
			fillBeds(tops)
		end)
		L.SetListSize(ns.ListSize())
		if made then
			made = nil
			ns.LevelNew(on)
			ns.Opt.Quiet(on)
		end
	end
end
