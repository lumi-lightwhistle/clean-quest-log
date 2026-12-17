-- Clean Quest Log: the settings window's map-icons row (Options > Map; the user's plan, 17 Dec 2026,
-- docs/decisions/app.md "Map icons: the first-open question"): the account's pick, a quiet note when this character's
-- Quest Objectives differ from it, and "Choose again", which shows the question's three cards over the map
-- (UI/Frame/MapAsk.lua). A row kind of its own (K.BUILD.icons), drawn with OptionsKit's row and OptionsBars' button.
local _, ns = ...
local L, C = ns.Layout, ns.C
local O, OC, A = L.opt, C.opt, C.optA
local U = ns.U
local K = ns.Opt

----------------------------------------
-- The row: the label and note, the pick and its note, Choose again
----------------------------------------
-- The pick's name as the cards say it.
local NAMES = { questie = "Questie only", bz = "Blizzard only", both = "Both" }

local DIFFERS = "You set Quest Objectives yourself on this character, so Clean Quest Log leaves it as it is. "
	.. "Choose again to set it here too."

local function icons(page, spec)
	local r = K.Row(page, spec, K.RowH(spec))
	K.Labels(page, r, spec, O.row.label)
	local b = K.Button(r, "Choose again", false, function()
		ns.ShowMapAsk("again")
	end)
	b:SetPoint("RIGHT", -U(O.row.padX), 0)
	K.PassHover(r, b)
	r.btn = b
	local now = K.Text(r, O.font.seg, A.insetText)
	now:SetJustifyH("RIGHT")
	now:SetPoint("BOTTOMRIGHT", b, "LEFT", -U(O.row.padX), 0)
	local note = K.Text(r, O.font.small, 1, OC.accent)
	note:SetJustifyH("RIGHT")
	note:SetPoint("TOPRIGHT", b, "LEFT", -U(O.row.padX), -U(O.row.noteGap))
	note:SetText("Not on this character")
	r.now, r.note = now, note
	-- the note's reason, on hover
	local hit = CreateFrame("Frame", nil, r)
	hit:SetAllPoints(note)
	hit:SetScript("OnEnter", function(self)
		r.Enter()
		K.Tip(self, DIFFERS)
	end)
	hit:SetScript("OnLeave", function()
		r.Leave()
		GameTooltip_Hide()
	end)
	r.noteHit = hit
	function r:Refresh()
		local c = ns.MapChoice()
		now:SetText(c and NAMES[c] or "Not chosen")
		local differs = ns.MapIcons.CharDiffers()
		now:ClearAllPoints()
		if differs then
			now:SetPoint("BOTTOMRIGHT", b, "LEFT", -U(O.row.padX), 0)
		else
			now:SetPoint("RIGHT", b, "LEFT", -U(O.row.padX), 0)
		end
		note:SetShown(differs)
		hit:SetShown(differs)
	end
	return r
end

K.BUILD.icons = icons
