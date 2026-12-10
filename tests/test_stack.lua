-- stack: CSS margin collapsing (Logic.Stack) reproduces the mock's page block tops in all four measured states.
local B = dofile(CQL_ROOT .. "/tests/fixtures/boxes.lua")

-- The mock's margins (index.html 81-94): class -> { mt, mb }. .chl is inline-block, so it sits in an anonymous
-- line box whose own margins are 0: modelled as a block of its outer height drawn 1 unit down.
local MARGINS = { ph = { 0, 0 }, stt = { 5, 8 }, p = { 0, 8 }, goals = { -2, 8 }, meta = { 0, 4 }, h3 = { 12, 5 },
	lbl = { 0, 5 }, rw = { 0, 8 }, xpt = { 0, 0 }, spacer = { 0, 0 }, chl = { 0, 0 } }

local function blocks(state)
	local list = {}
	for key, box in pairs(B.states[state].boxes) do
		local tail = key:match("^div#ps>([^>]+)$")
		if tail then
			local cls = tail:match("^div%.([%w]+)") or tail:match("^ul%.(goals)") or tail:match("^(h3)") or
				tail:match("^(p)[:%s]*") or tail:match("^(p)$")
			if tail:match("^div:%d+$") then
				cls = "spacer"
			end
			list[#list + 1] = { cls = cls, y = box.y, h = box.h, key = key }
		end
	end
	table.sort(list, function(a, b)
		return a.y < b.y
	end)
	return list
end

local function check(state)
	local list = blocks(state)
	local stack = {}
	for i, b in ipairs(list) do
		local m = MARGINS[b.cls]
		T.ok(m, "known class for " .. b.key)
		if b.cls == "chl" then
			stack[i] = { h = b.h + 3, mt = 0, mb = 0 }
		else
			stack[i] = { h = b.h, mt = m[1], mb = m[2] }
		end
	end
	local tops = T.ns.Logic.Stack(stack, 13, 16)
	for i, b in ipairs(list) do
		local want = b.y - 66 + (b.cls == "chl" and -1 or 0)
		T.near(tops[i], want, 0.02, state .. " " .. b.key)
	end
	return #list
end

T.test("default page (6184)", function()
	T.Load()
	T.ok(check("default") >= 12)
end)
T.test("progress page with goals and rewards (92069)", function()
	T.Load()
	T.ok(check("progress") >= 12)
end)
T.test("no chain, no text (2741)", function()
	T.Load()
	check("nochain")
end)
T.test("long chain, spacer for no chips (3509)", function()
	T.Load()
	check("longchain")
end)
T.test("collapse rules", function()
	local C = T.Load().Logic.Collapse
	T.eq(C(8, 12), 12)
	T.eq(C(-2, 8), 6)
	T.eq(C(-2, -5), -5)
	local tops, h = T.ns.Logic.Stack({ { h = 10, mt = 5, mb = 8 }, { h = 10, mt = 12, mb = 5 } }, 13, 16)
	T.eq(tops[1], 18)
	T.eq(tops[2], 40)
	T.eq(h, 71, "the last margin stays inside the bottom padding")
end)
