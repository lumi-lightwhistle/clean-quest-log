-- Clean Quest Log: the pinned rewards' ground (the dividers round, 15 Dec 2026: the user picked "Plate", the mock at
-- ../CQL-session-prompts/38-dividers, dv.js's bed() "plate"; their words: it "fills up the left and right" and the
-- bottom, "on top of the parchment", under "our corner glyphs", and the animations as they are). The frame plate the
-- map side uses (Media/SectionPlate at its own scale, unshaded as in the mock) across the page's whole width from the
-- block's top to the page's foot, a gold edge along its top, the shadow it casts up on the page and a soft one under
-- that edge; the choices on it in a gold-edged well. The plate is drawn on the page itself (over the parchment and its
-- burn, under the inner line and the corner guards), so it keeps still with the parchment while Swap's list goes over
-- it, the press sinks the writing and the block slides (SwapMotion.lua, SwapPress.lua, ns.ShiftPin); its edge and cast
-- shadow lie in a strip over the text's fade (F.pageFadeFrame), faded with the page under Swap's list as the press's
-- wash is. The writing on it is light (K.Ink, PageInk.lua; the pin's ctx.lite).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local K = ns.PageKit
local U = ns.U

local PL, WL = L.rw.pin.plate, L.rw.pin.well

local function tex(parent, layer, sub)
	local t = parent:CreateTexture(nil, layer, nil, sub)
	t:SetColorTexture(1, 1, 1, 1)
	return t
end

----------------------------------------
-- The plate
----------------------------------------
-- Its parts, made once on the pinned frame f: f.plate and f.inner on the page, f.edge the strip over the text's fade.
local function build(f)
	local pg = F.page
	f.plate = pg:CreateTexture(nil, "BORDER")
	ns.Media(f.plate, "SectionPlate")
	f.inner = tex(pg, "BORDER", 1) -- dark under the edge, clear `inner` down
	K.Grad(f.inner, "VERTICAL", C.rwPlateInner, 0, C.rwPlateInner, C.rwPlateInner[4])
	local e = CreateFrame("Frame", nil, pg)
	e.raise = 5 -- over the text's fade (the page + 4), kept by ns.SetTreeLevel; under the press's wash
	e:SetFrameLevel(pg:GetFrameLevel() + e.raise)
	e.cast = tex(e, "BACKGROUND") -- on the page over the edge: clear at its top, darkest at the edge
	K.Grad(e.cast, "VERTICAL", C.rwPlateCast, C.rwPlateCast[4], C.rwPlateCast, 0)
	e.gold = {}
	local A, B = C.rwPlateEdge, C.rwPlateEdgeMid -- clear, the ends' gold at 15 %, the lighter gold at the middle, back
	for i, g in ipairs({ { A, 0, A, 1 }, { A, 1, B, 1 }, { B, 1, A, 1 }, { A, 1, A, 0 } }) do
		e.gold[i] = tex(e, "ARTWORK")
		K.Grad(e.gold[i], "HORIZONTAL", g[1], g[2], g[3], g[4])
	end
	f.edge = e
end

-- The plate under the pinned block f, h units high at the page's foot, the page's whole width.
function K.ShowPlate(f, h)
	if not f.plate then
		build(f)
	end
	local pg, W, top = F.page, L.page.w, L.page.h - h
	f.plate:ClearAllPoints()
	f.plate:SetPoint("BOTTOMLEFT", pg, "BOTTOMLEFT", 0, 0)
	f.plate:SetSize(U(W), U(h))
	f.plate:SetTexCoord(L.PlateCoords(W, h))
	f.inner:ClearAllPoints()
	f.inner:SetPoint("TOPLEFT", pg, "TOPLEFT", 0, -U(top))
	f.inner:SetSize(U(W), U(PL.inner))
	local e = f.edge -- from `cast` over the plate's top to the gold line's foot
	e:ClearAllPoints()
	e:SetPoint("TOPLEFT", pg, "TOPLEFT", 0, -U(top - PL.cast))
	e:SetSize(U(W), U(PL.cast - PL.up + PL.edge))
	e.cast:SetPoint("TOPLEFT", e, "TOPLEFT", 0, 0)
	e.cast:SetSize(U(W), U(PL.cast))
	local x = 0
	for i, share in ipairs({ 0.15, 0.35, 0.35, 0.15 }) do
		e.gold[i]:SetPoint("TOPLEFT", e, "TOPLEFT", U(x), -U(PL.cast - PL.up))
		e.gold[i]:SetSize(U(W * share), U(PL.edge))
		x = x + W * share
	end
	f.plate:Show()
	f.inner:Show()
	e:Show()
end

function K.HidePlate(f)
	if f.plate then
		f.plate:Hide()
		f.inner:Hide()
		f.edge:Hide()
	end
end

----------------------------------------
-- The well: the choices' box on the plate (the soft hollow doesn't read on it)
----------------------------------------
-- Nine pieces of Media/RewardWell (tools/make_art.py's reward_well: a faint light fill, a shade under its top and along
-- its sides, a thin gold edge inside its border, its corners rounded 4: the user's pick, 17 Dec 2026), 12 px corners of 32.
function K.MAKE.wells(content)
	local w = CreateFrame("Frame", nil, content)
	w.parts = {}
	local cut = { 0, 12 / 32, 20 / 32, 1 }
	for row = 1, 3 do
		for col = 1, 3 do
			local t = w:CreateTexture(nil, "BACKGROUND")
			ns.Media(t, "RewardWell")
			t:SetTexCoord(cut[col], cut[col + 1], cut[row], cut[row + 1])
			w.parts[#w.parts + 1] = t
		end
	end
	return w
end

-- Lays the well's nine pieces over x, top, w, h (units, its own edge: nothing spills past it).
function K.PlaceWell(ctx, well, x, top, w, h)
	local c = WL.corner
	local xs, ws = { 0, c, w - c }, { c, w - 2 * c, c }
	local ys, hs = { 0, c, h - c }, { c, h - 2 * c, c }
	well:ClearAllPoints()
	well:SetPoint("TOPLEFT", ctx.content, "TOPLEFT", U(x), -U(top))
	well:SetSize(U(w), U(h))
	for row = 1, 3 do
		for col = 1, 3 do
			local t = well.parts[(row - 1) * 3 + col]
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", well, "TOPLEFT", U(xs[col]), -U(ys[row]))
			t:SetSize(U(ws[col]), U(hs[row]))
		end
	end
	well:Show()
end
