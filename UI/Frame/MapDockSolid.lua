-- Clean Quest Log: the docked map solid while the player moves (the user, 17 Dec 2026: "solid always" while this window
-- has it; Blizzard's own fade otherwise, by the player's mapFade setting, which is never written here).
-- The fade is the game's: the map's OnShow joins PlayerMovementFrameFader (Blizzard_WorldMap.lua, forever branch), whose
-- own OnUpdate lerps WorldMapFrame's alpha to 50% while the player moves; its OnHide leaves it. WorldMapFrame draws as a
-- frame buffer (frameBuffer="true"): its children drawn into one image, shown at its alpha. While docked, the buffer is
-- off and each of the map's own frames ignores its alpha, so the fader goes on unseen (both seen in game, 17 Dec 2026:
-- children ignoring alone still fade, inside the buffer; with the buffer off too, solid, and the map looks the same).
-- Untouched on purpose: the fader's tables and the map's alpha. Calling the fader's RemoveFrame from here would write
-- its tables tainted, and the map's own OnHide reads them (the rest of that OnHide, OnUIClose and the micro buttons,
-- would then run tainted); a hook on SetAlpha is a hook on Blizzard's frame. Only frame settings are changed, as the
-- dock's scale and strata are (no Lua value of the game's is written), once on the take and once on the release
-- (D.Dock, D.Release: never in combat on a locked map, UI/Frame/MapDock.lua), nothing each frame.
local _, ns = ...
local D = ns.MapDock

----------------------------------------
-- Solid while docked, then as it was
----------------------------------------
-- The map solid: its buffer off and its frames ignoring its alpha. Returns what each had, for D.Unsolid.
function D.Solid(w)
	if not (w.SetIsFrameBuffer and w.IsFrameBuffer) then
		return nil
	end
	local was = { buffer = w:IsFrameBuffer(), kids = {} }
	for _, c in ipairs({ w:GetChildren() }) do
		if c.SetIgnoreParentAlpha and c.IsIgnoringParentAlpha then
			was.kids[c] = c:IsIgnoringParentAlpha() and true or false
			c:SetIgnoreParentAlpha(true)
		end
	end
	w:SetIsFrameBuffer(false)
	return was
end

-- The map as it was (was: D.Solid's): the fader's alpha seen again at once, as the game's own map shows it.
function D.Unsolid(w, was)
	if not was then
		return
	end
	for c, ignored in pairs(was.kids) do
		c:SetIgnoreParentAlpha(ignored)
	end
	w:SetIsFrameBuffer(was.buffer)
end
