-- Clean Quest Log: what a quest of the chain asks of you (the user, 27 Dec 2026, docs/decisions/chain.md), under it in the chain and on
-- its page: "Needs level 57", what you haven't got; in green "and Engineering 250", what you have. Whether you have it is Questie's word
-- (QuestieDB.IsDoableVerbose); from an older Questie only the level is known.
local _, ns = ...
local Logic, Q = ns.Logic, ns.Questie

----------------------------------------
-- The words
----------------------------------------
-- The first reputation of each standing Questie's numbers name, from the highest.
local FROM = { { 42000, 8 }, { 21000, 7 }, { 9000, 6 }, { 3000, 5 }, { 0, 4 }, { -3000, 3 }, { -6000, 2 } }

-- "Honored", or "Friendly +1,500" for a number between two; the lowest there is: "Hated".
local function standing(n)
	for _, s in ipairs(FROM) do
		if n >= s[1] then
			return Logic.STANDING[s[2]] .. (n > s[1] and " +" .. Logic.Fmt(n - s[1]) or "")
		end
	end
	return Logic.STANDING[1]
end

-- What says it, by Questie's field: a need ("level 57"); or, second, the whole line for what no longer lets you have it; or, third, for what
-- you have already. say: { skill(id), spec(id), spell(id), faction(id) } -> its name, or nil: then nothing is said. Then whether it is said
-- once you have it: not of what nearly everyone has.
local function always()
	return true
end
local SAYS = {
	{ "requiredLevel", function(v)
		return "level " .. v
	end },
	{ "requiredSkill", function(v, say)
		local name = say.skill(v[1])
		return name and name .. ((v[2] or 0) > 1 and " " .. v[2] or "")
	end, always },
	{ "requiredSpecialization", function(v, say)
		return say.spec(v)
	end, always },
	{ "requiredSpell", function(v, say)
		if v < 0 then
			return nil, nil, "Already learned"
		end
		return say.spell(v)
	end, always },
	{ "requiredMinRep", function(v, say)
		local name = say.faction(v[1])
		return name and standing(v[2]) .. " with " .. name
	end, function(v)
		return v[2] > 0
	end },
	{ "requiredMaxRep", function(v, say)
		local name = say.faction(v[1])
		return nil, name and "Only below " .. standing(v[2] % 1000 == 999 and v[2] + 1 or v[2]) .. " with " .. name
	end },
	{ "requiredMaxLevel", function(v)
		return nil, "Only up to level " .. v
	end },
}

-- The line for what isn't met, and after it the one for what is, each nil with nothing to say. missing, met: { [Questie's field] = its
-- value }; also: the names of quests to do besides, or nil.
function Logic.NeedLine(missing, met, also, say)
	local needs, have, never, had = {}, {}, nil, nil
	for _, s in ipairs(SAYS) do
		local v, got = missing[s[1]], met[s[1]]
		if v then
			local need, line, already = s[2](v, say)
			needs[#needs + 1], never, had = need, never or line, had or already
		elseif got and s[3] and s[3](got) then
			have[#have + 1] = s[2](got, say)
		end
	end
	if also and also[1] then
		needs[#needs + 1] = also[2] and #also .. " other quests" or also[1]
	end
	if never or had then
		return never, not never and had or nil
	end
	local all = have[1] and table.concat(have, " and ")
	return needs[1] and "Needs " .. table.concat(needs, " and ") or nil, all and (needs[1] and "and " or "Needs ") .. all or nil
end

-- What row r says of it: what you haven't got, then what you have in the colour code `good`; nil with neither.
function Logic.NeedText(r, good)
	local have = r.have and good .. r.have .. "|r"
	return r.need and have and r.need .. " " .. have or r.need or have
end

----------------------------------------
-- What Questie says
----------------------------------------
local function named(module, method, id)
	local m = Q.Module(module)
	if m and type(m[method]) == "function" then
		local ok, name = ns.CallOut("Questie", m[method], m, id)
		return ok and type(name) == "string" and name or nil
	end
end
local SAY = {
	skill = function(id)
		return named("QuestieProfessions", "GetProfessionName", id)
	end,
	spec = function(id)
		return named("QuestieProfessions", "GetSpecializationName", id)
	end,
	spell = function(id)
		local ok, name = pcall(C_Spell.GetSpellName, id)
		return ok and type(name) == "string" and name or nil
	end,
	faction = function(id)
		return (ns.Faction(id))
	end,
}

-- { [field] = value } of what row r's quest asks and you haven't got, and of what you have; you: your level.
local function asked(r, you)
	local out, met, db = {}, {}, Q.Module("QuestieDB")
	if db and type(db.IsDoableVerbose) == "function" then
		local ok, _, _, _, all = ns.CallOut("Questie", db.IsDoableVerbose, r.id, false, false, true)
		if ok and type(all) == "table" then
			for _, a in ipairs(all) do
				if a.field then
					(a.isMet == false and out or met)[a.field] = a.value
				end
			end
			return out, met
		end
	end
	out.requiredLevel = type(r.req) == "number" and r.req > you and r.req or nil
	return out, met
end
local function lines(r, you)
	local out, met = asked(r, you)
	return Logic.NeedLine(out, met, r.also, SAY)
end

-- need, have: the lines for each quest still to come of chain (or none), as things are now. Returns whether any was another one before.
function Q.AddNeeds(chain)
	local other, you = false, chain and UnitLevel("player")
	for _, r in ipairs(chain and chain.rows or {}) do
		if r.state == "next" or r.state == "future" then
			local ok, need, have = ns.Try("chain needs", lines, r, you)
			if ok then
				other, r.need, r.have = other or need ~= r.need or have ~= r.have, need, have
			end
		end
	end
	return other
end
