-- Clean Quest Log: Settings > Theme (round 82, 25 Dec 2026, docs/decisions/settings.md): ten pieces of the window's title bar, each in its theme
-- (ThemeTile.lua). Pointing at one shows it on the whole log, a click wears it. What the player changed in a theme (PageColours.lua) is
-- kept with it, and its picture has it.
local _, ns = ...
local Logic = ns.Logic
local O = ns.Layout.opt
local K = ns.Opt

----------------------------------------
-- A picture in a look: built the first time, then painted again when its picks change
----------------------------------------
-- b.pic in the look of `picks`; build(): makes what is in it.
local function drawIn(b, picks, build)
	if b.picks and Logic.SameLook(b.picks, picks) then
		return
	end
	local first = not b.picks
	b.picks, b.kept = picks, b.kept or {}
	ns.InLook(picks, b.kept, first and build or ns.PaintAll)
	if first then
		ns.LevelNew(b.pic)
	end
end

----------------------------------------
-- The page
----------------------------------------
function K.ThemePage(p)
	local T = O.theme
	K.Title(p, "Theme", "The colours of the whole window.\nQuest names keep their own colours, whatever you pick.")
	local spec, list = { label = "Theme", get = ns.Look, set = ns.SetLook, try = function(key)
		return { look = key }
	end }, {}
	for i, l in ipairs(Logic.LOOKS) do
		local x, y = (i - 1) % 2 * (T.w + T.gap[1]), math.floor((i - 1) / 2) * (T.h + T.gap[2])
		local b = K.Tile(p, spec, l[1], x, p.y + y, T.w, T.h)
		function b.Draw()
			drawIn(b, ns.LookWorn(l[1]), function()
				K.ThemeTile(b.pic, l[2])
			end)
		end
		list[i] = b
	end
	K.Tiles(p, spec, list, 2)
end
