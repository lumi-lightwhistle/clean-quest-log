-- Clean Quest Log: /cql check [questID], the in-game self-check: what the add-on asks of the game, the window's boxes in pixels
-- against the mock, the snapshot's report for a quest and the errors kept (ns.errors, Core/Core.lua).
local _, ns = ...
local L = ns.Layout
local F = ns.F
local Snap = ns.Snapshot

----------------------------------------
-- /cql check [questID]: the in-game self-check
----------------------------------------
local function fmt(v)
	return ("%.1f"):format(v)
end

local function box(region)
	local f = ns.frame
	local l, t, r, b = region:GetLeft(), region:GetTop(), region:GetRight(), region:GetBottom()
	if not (l and t and r and b) then
		return nil
	end
	local s = region:GetEffectiveScale() / f:GetEffectiveScale()
	local k = L.k
	return (l * s - f:GetLeft()) / k, (f:GetTop() - t * s) / k, (r - l) * s / k, (t - b) * s / k
end

local function union(list)
	local x0, y0, x1, y1
	for _, region in ipairs(list) do
		local x, y, w, h = box(region)
		if x then
			x0, y0 = math.min(x0 or x, x), math.min(y0 or y, y)
			x1, y1 = math.max(x1 or x + w, x + w), math.max(y1 or y + h, y + h)
		end
	end
	if not x0 then
		return nil
	end
	return x0, y0, x1 - x0, y1 - y0
end

-- The names of the game's the add-on reads (App/GameNames.lua) that aren't there, and how many it reads.
local function lacking()
	local list, n, of, group = {}, 0, _G, ""
	for word in ns.GameNames:gmatch("%S+") do
		local path = word:match("^(.+):$")
		if path then
			of, group = _G, path .. "."
			for part in path:gmatch("[^%.]+") do
				of = type(of) == "table" and of[part] or nil
			end
		else
			n = n + 1
			if type(of) ~= "table" or of[word] == nil then
				list[#list + 1] = group .. word
			end
		end
	end
	return list, n
end

-- The calls into other add-ons that failed (ns.CallOut), by add-on: "none" or "Questie 3, Spoken 1".
local function outsideFails()
	local list = {}
	for dep, n in pairs(ns.outsideFails) do
		list[#list + 1] = dep .. " " .. n
	end
	table.sort(list)
	return #list > 0 and table.concat(list, ", ") or "none"
end

-- Where an error happened: the first 3 lines of its stack that name a file, as file:line, innermost first; past the
-- first, Core.lua's (ns.Try and its kin, the call into the code that failed) left out.
local function where(stack)
	local at = {}
	for l in stack:gmatch("[^\n]+") do
		local file, n = l:match('([%w_]+%.lua)"?%]?:(%d+)')
		if file and not (#at > 0 and file == "Core.lua") then
			at[#at + 1] = file .. ":" .. n
			if #at == 3 then
				break
			end
		end
	end
	return table.concat(at, " < ")
end

-- The errors kept (ns.Record), newest first: area, how many times, the message, where.
local function checkErrors(line)
	local list = ns.errors
	if #list == 0 then
		line(nil, "errors: none")
		return
	end
	line(nil, ("errors: %d kept, newest first"):format(#list))
	for _, e in ipairs(list) do
		local msg = e.msg:gsub("|", "||") -- shown as written: a | in it starts no colour or link in chat
		line(nil, ("  %s%s: %s"):format(e.area, e.count > 1 and (" x" .. e.count) or "", msg))
		local at = e.stack and where(e.stack) or ""
		if at ~= "" then
			line(nil, "    at " .. at)
		end
	end
end

-- What we ask of the game: its names, what is asked for by a name in a text (ns.refused), fonts; and the add-ons we read.
local function checkClient(line, f)
	local lacks, n = lacking()
	line(#lacks == 0, ("the game's names %d/%d%s"):format(n - #lacks, n,
		#lacks > 0 and (": missing " .. table.concat(lacks, ", ")) or ""))
	line(#ns.refused == 0, "events, art, sounds, hooks: " .. (#ns.refused == 0 and "all known to the game"
		or "the game doesn't have " .. table.concat(ns.refused, ", ")))

	local probe = f:CreateFontString(nil, "OVERLAY")
	local friz = probe:SetFont(ns.FRIZ, 12, "")
	local morpheus = probe:SetFont(ns.MORPHEUS, 12, "")
	line(friz ~= false and morpheus ~= false, ("fonts: Friz %s, Morpheus %s"):format(tostring(friz ~= false),
		tostring(morpheus ~= false)))
	probe:Hide()

	local Q = ns.Questie
	line(nil, ("Questie %s (ready %s, data from %s, contract %d, reward items %s, quest links %s), Spoken %s; failed calls %s"):format(
		tostring(Q.Loaded()), tostring(Q.Ready()),
		Q.Source() == "public" and "QuestieDB's API" or tostring(Q.Source() or "nothing"), Q.CONTRACT, Q.ItemsState() or "not asked for", Q.LinksState() or "not asked for",
		tostring(rawget(_G, "Spoken") ~= nil or rawget(_G, "VoiceOver") ~= nil), outsideFails()))
	if Q.refusal then
		line(false, "QuestieDB: " .. Q.refusal)
	end
	line(nil, ("map: %s, showing %s"):format(ns.MapDock.Stands(), tostring(ns.MapDock.Showing() or "none of ours")))
end

local NINE_TOP = { "TopLeftCorner", "TopEdge", "TopRightCorner" }
local NINE_BOTTOM = { "BottomLeftCorner", "BottomEdge", "BottomRightCorner" }
local NINE_ALL = { "TopLeftCorner", "TopEdge", "TopRightCorner", "LeftEdge", "RightEdge",
	"BottomLeftCorner", "BottomEdge", "BottomRightCorner" }

local function pieces(nine, keys)
	local list = {}
	for _, key in ipairs(keys) do
		list[#list + 1] = nine[key]
	end
	return list
end

-- The NineSlice frame art: top and bottom unions, then each piece.
local function checkFrameArt(line, nine)
	local tx, ty, tw, th = union(pieces(nine, NINE_TOP))
	local bx, by, bw, bh = union(pieces(nine, NINE_BOTTOM))
	-- Texture quads, padding included, so they don't measure k against the mock's visible art.
	if tx then
		line(nil, ("frame top art (%s, %s) %s x %s, top drop %s"):format(fmt(tx), fmt(ty), fmt(tw), fmt(th),
			fmt(L.topDrop or 0)))
	end
	if bx then
		line(nil, ("frame bottom art (%s, %s) %s x %s, layout %s"):format(fmt(bx), fmt(by), fmt(bw), fmt(bh),
			tostring(nine.layoutType)))
	end
	for _, key in ipairs(NINE_ALL) do
		local piece = nine[key]
		if piece then
			local px, py, pw, ph = box(piece)
			if px then
				line(nil, ("  %s %s (%s, %s) %s x %s"):format(key, tostring(piece.GetAtlas and piece:GetAtlas()),
					fmt(px), fmt(py), fmt(pw), fmt(ph)))
			end
		end
	end
end

-- The window's size, the close box and the title, against Layout (units).
local function checkChrome(line, f, winW)
	local _, _, w, h = box(f)
	line(math.abs(w - winW) < 0.6 and math.abs(h - L.win.h) < 0.6,
		("window %s x %s units (layout %s x %s), k %s, scale %s"):format(fmt(w), fmt(h), fmt(winW), tostring(L.win.h),
			tostring(L.k), fmt(f:GetScale())))
	if f.NineSlice then
		checkFrameArt(line, f.NineSlice)
	end
	if F.close then
		local cx, cy, cw, ch = box(F.close)
		line(math.abs(cx - L.close.x) < 0.6 and math.abs(cy - L.close.y) < 0.6 and math.abs(cw - L.close.w) < 0.6,
			("close box (%s, %s) %s x %s (layout %s, %s, %s square)"):format(fmt(cx), fmt(cy), fmt(cw), fmt(ch),
				fmt(L.close.x), fmt(L.close.y), fmt(L.close.w)))
	end
	local title = f.TitleContainer and f.TitleContainer.TitleText
	if title then
		local tx, ty, tw = box(title)
		if tx then
			local mid = tx + tw / 2
			line(math.abs(mid - winW / 2) < 1 and math.abs(ty - L.title.y) < 1,
				("title centre %s, top %s (layout %s, %s)"):format(fmt(mid), fmt(ty), fmt(winW / 2), fmt(L.title.y)))
		end
	end
end

-- Each section's box against its Layout box (units, 0.6 tolerance; w/h only when the box has them). A pane Swap hides
-- (the list or the page, UI/Frame/Swap.lua) is named, not measured.
local function checkSections(line)
	local function check(name, region, b)
		local rx, ry, rw, rh = box(region)
		if not rx then
			return
		end
		local ok = math.abs(rx - b.x) < 0.6 and math.abs(ry - b.y) < 0.6 and (not b.w or math.abs(rw - b.w) < 0.6)
			and (not b.h or math.abs(rh - b.h) < 0.6)
		line(ok, ("%s (%s, %s) %s x %s"):format(name, fmt(rx), fmt(ry), fmt(rw), fmt(rh)))
	end
	for _, p in ipairs({ { "list", F.list, L.list }, { "page", F.page, L.page } }) do
		if p[2]:IsShown() then
			check(p[1], p[2], p[3])
		else
			line(nil, p[1] .. " hidden (Swap)")
		end
	end
	local H = L.head
	check("list header", F.listHead, { x = L.listHead.x, y = H.y, w = L.listHead.w, h = H.cap + H.line })
	check("cog", F.cog, { x = L.cog.x, y = L.cog.y, w = L.cog.w, h = L.cog.h })
	if F.xpf and L.foot.on then
		local P = L.foot
		check("xp channel", F.xpf.channel, { x = P.x - L.xpf.tuck, y = P.y, w = P.w + 2 * L.xpf.tuck, h = P.h })
	end
	check("abandon", F.abandon, L.buttons.abandon)
	check("button strip", F.pageStrip, L.strip)
	check("footer", F.footer, L.foot)
	if ns.DrawerIsOpen() then
		check("chain pane", F.drawer, L.wing)
		if F.trayLift > 0 then
			check("final reward", F.tray, { x = L.wing.x, y = L.wing.y + L.wing.h - F.trayLift, w = L.wing.w, h = F.trayLift })
		end
	else
		line(nil, "chain shut (open it for its boxes)")
	end
end

-- Absolute size: p = physical height / UIParent height.
local function checkPixels(line, f, winW)
	local pw, ph = GetPhysicalScreenSize()
	local uh = UIParent:GetHeight()
	local p = ph / uh
	local px1 = ph / (uh * UIParent:GetEffectiveScale())
	local es = f:GetEffectiveScale()
	local sh = uh * UIParent:GetEffectiveScale()
	local x0 = f:GetLeft() * es * px1
	local y0 = (sh - f:GetTop() * es) * px1
	local wpx, hpx = f:GetWidth() * es * px1, f:GetHeight() * es * px1
	line(nil, ("screen %d x %d px, UIParent %s x %s units, p = %.4f px per unit"):format(pw, ph,
		fmt(UIParent:GetWidth()), fmt(uh), p))
	local q = p * ns.Setting("scale") / 100 -- pixels per layout unit at the Scale setting (p at 100 %): a window drawn at
	-- another scale than its setting fails
	line(math.abs(wpx - winW * q) < p and math.abs(hpx - L.win.h * q) < p,
		("window in pixels: origin (%.1f, %.1f), size %.1f x %.1f (expected %.1f x %.1f)"):format(x0, y0, wpx, hpx,
			winW * q, L.win.h * q))
	line(nil, ("anchors in pixels: list left %.1f, list top %.1f, page right %.1f, buttons %.1f-%.1f"):format(
		x0 + L.list.x * q, y0 + L.list.y * q, x0 + (L.page.x + L.page.w) * q, y0 + L.strip.y * q, y0 + (L.strip.y + L.strip.h) * q))
	line(nil, "now take the screenshot without moving the window")
end

-- The /cql check lines and the fail count; line(ok, text): true = ok, false = FAIL, nil = plain.
function ns.CheckLines(questID)
	local out, fails = {}, 0
	local function line(ok, text)
		if ok == false then
			fails = fails + 1
			out[#out + 1] = ns.C.code.fail .. "FAIL|r " .. text
		elseif ok == true then
			out[#out + 1] = ns.C.code.pass .. "ok|r " .. text
		else
			out[#out + 1] = text
		end
	end
	local f = ns.frame
	if not f then
		line(false, "window not built (PLAYER_LOGIN not seen)")
		checkErrors(line) -- a build that failed: its error
		return out, fails
	end
	checkClient(line, f)
	-- Boxes: the window must be shown for rects.
	if not f:IsShown() then
		line(nil, "open the window (/cql) and run /cql check again for the measurements")
	else
		local winW = L.win.w
		checkChrome(line, f, winW)
		checkSections(line)
		checkPixels(line, f, winW)
	end
	-- The snapshot's membership report
	for _, l in ipairs(Snap.Report(questID)) do
		line(nil, l)
	end
	if questID then
		line(nil, ns.GivesReport(questID))
	end
	checkErrors(line)
	return out, fails
end

function ns.Check(questID)
	local out, fails = ns.CheckLines(questID)
	for _, l in ipairs(out) do
		ns.Print(l)
	end
	local summary = fails == 0 and "check: all pass" or ("check: %d failed"):format(fails)
	ns.Print(fails == 0 and (ns.C.code.pass .. summary .. "|r") or (ns.C.code.fail .. summary .. "|r"))
	local plain = {}
	for i, l in ipairs(out) do
		plain[i] = (l:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
	end
	plain[#plain + 1] = summary
	ns.SaveChecks({ quest = questID, time = date("%Y-%m-%d %H:%M:%S"), lines = plain })
end
