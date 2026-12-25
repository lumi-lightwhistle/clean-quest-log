-- Clean Quest Log: the little pictures of the quest list on the settings' pages (rounds 66 and 82, docs/decisions/settings.md): each choice is a
-- piece of the real list wearing it, in the look worn: all of its ground, small (UI/Frame/Surface.lua), or a zone's bar and its quests at
-- their real size (UI/List/ListPiece.lua). Drawn again with the page.
local _, ns = ...
local L = ns.Layout
local Logic = ns.Logic
local px = ns.Px
local K = ns.Opt
local P = K.P
local T = L.opt.list

local LIGHT = Logic.ListLight(T.dark) -- how light a ground's picture is, whatever the list's own is

----------------------------------------
-- The three
----------------------------------------
-- The list's ground, all of it as wide as tile b, the middle of it on show. look(): which.
function K.GroundTile(b, look)
	local p = CreateFrame("Frame", nil, b.pic)
	local k = px(T.w) / L.list.w
	p:SetSize(1, 1)
	p:SetScale(k)
	local s = ns.Surface(p, "BACKGROUND", -8, "list")
	s.still = true
	s.pick = { strong = 100 }
	function b.Draw()
		local v = look()
		local emblem = v:find("^lion") or v:find("^sign")
		p:SetPoint("TOPLEFT", 0, P(emblem and T.sign or T.up) / k)
		s.pick.look, s.pick.light = v, v == "smooth" and T.smooth or LIGHT * T.lift
		s.k = nil -- drawn afresh, in the look worn
		ns.PlaceSurface(s, L.list.w, L.list.h)
	end
end

-- A zone's bar with `name` on it, in place of a zone's, as look `v` has it.
function K.BarTile(b, v, name)
	local with = { texHeads = v }
	for field, n in pairs(ns.LIST_SIZES.standard) do
		with[field] = n
	end
	b.Draw = ns.ListPiece(b.pic, "bar", function()
		return with
	end, 0, function(row)
		row.name:ClearAllPoints()
		row.name:SetPoint("LEFT", b.pic, "LEFT", P(T.bars.x), P(1))
		row.name:SetText(name)
		for _, part in ipairs({ row.count, row.fold, row.foldShade }) do
			part:Hide()
		end
	end)
end

-- An open zone with its quests, in the sizes named `size` (ns.LIST_SIZES).
function K.SizeTile(b, size)
	local with = ns.LIST_SIZES[size]
	b.Draw = ns.ListPiece(b.pic, "sizes", function()
		return with
	end, T.sizes.from + with.questIndent / px(1), function(row)
		row.name:SetText("Forest")
		row.count:Hide()
	end)
end
