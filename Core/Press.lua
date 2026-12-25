-- Clean Quest Log: the pointer on a button of ours, one way for them all: over it, and held down on it (ns.Press). How that looks is
-- the button's own. Presses with a job of their own: a quest's row (UI/List/RowInput.lua), the right button on the page
-- (UI/Frame/SwapPress.lua), a drag (Core/Scroll.lua, UI/List/SortPanel.lua), the settings' controls (UI/Options/OptionsHand.lua).
local _, ns = ...

----------------------------------------
-- Over and down
----------------------------------------
-- look(b) draws b as b.over and b.down (true or nil) have it, whenever one of them changes; tip(b), or a b.tip set later, is its
-- tooltip. Down by the mouse button that clicks it: the left one, the right one too where b.right says so. Off the screen it is
-- neither over nor down, whatever took it there: a window shut by a key sends no release. It hooks, so what b does already with
-- these events stays; what comes after must hook too.
function ns.Press(b, look, tip)
	b.tip = tip
	-- Held down, or let go: by the pointer, or by a press elsewhere that is b's too (Back's, by the right button on the page).
	function b.Hold(on)
		on = on or nil
		if b.down ~= on then
			b.down = on
			look(b)
		end
	end
	-- Neither over nor down from now on: left, out of sight, or greyed (ns.SetActive: the game tells a disabled button of no leaving).
	function b.Rest()
		if b.over or b.down then
			b.over, b.down = nil, nil
			look(b)
			if b.tip then
				GameTooltip:Hide()
			end
		end
	end
	b:HookScript("OnEnter", function()
		b.over = true
		look(b)
		if b.tip then
			b.tip(b)
		end
	end)
	b:HookScript("OnLeave", b.Rest)
	b:HookScript("OnHide", b.Rest)
	b:HookScript("OnMouseDown", function(_, which)
		if which == "LeftButton" or which == "RightButton" and b.right then
			b.Hold(true)
		end
	end)
	b:HookScript("OnMouseUp", function()
		b.Hold(false)
	end)
end
