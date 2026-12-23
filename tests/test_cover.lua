-- cover: every pair of values of every setting (the picks and sliders of Settings/, each idea on or off,
-- Questie there or not) in a few rows that tools/make_cover.py writes below; each row goes through one session as a
-- user would: open, another quest, the game's events, the wheel, a search, a chain step picked, the chain shut and
-- opened, a pick and Back, OpenQuest, a select in combat, the settings window, Esc, open again and /cql check. A Lua
-- error anywhere fails the row, and so does a FAIL from /cql check or a setting that doesn't read back as the row set it.
-- The last test fails when a setting or an idea is in no row (the rows need writing again).
local TRAY = { extra = { [6182] = { reputationReward = { { 72, 50 } } }, [6187] = { reputationReward = { { 72, 25 },
	{ 47, 100 } } } }, items = { [5001] = { questRewards = { 6187 } }, [5002] = { questRewards = { 6187 } } } }

-- rows: written by tools/make_cover.py (83 rows: every pair of values of 53 settings); don't edit by hand
local ROWS = {
	{},
	{ chainRows = "all", chainBeads = "num", chainXP = true, mapSide = "left", mapChain = "far",
		swapMotion = "fade", swapSound = false, mapAreas = "both", xpDividers = "posts", xpShow = false,
		soundWindow = false, soundFocus = false, showSections = false, repMedal = true, autoChain = true,
		dimOthers = false, zoneFirst = false, zoneHold = false, texList = "coll", texChain = "book",
		texPlate = "book", texHeads = "line", texTitle = "coll", texPath = "coll", footList = "carve",
		footListFinish = "flat", footListShade = "dark", footListWebFinish = "raised", footListWebShade = "dark",
		footChain = "carve", footChainFinish = "flat", footChainShade = "dark", footChainWebFinish = "raised",
		footChainWebShade = "dark", scale = 80, listGap = 6, texListStrong = 10, texListDark = 0,
		texChainStrong = 10, texChainDark = 0, texPlateStrong = 10, texPlateDark = 0, texHeadsStrong = 10,
		texTitleStrong = 10, texTitleDark = 0, texPathStrong = 10, texPathDark = 0, footListStrong = 10,
		footChainStrong = 10, chooseStrong = 0, noQuestie = true, ideasOff = { "dropcap" } },
	{ chainLine = "where", chainRows = "open", chainBeads = "num", mapChain = "tab", swapMotion = "instant",
		mapAreas = "bz", xpDividers = "posts", xpShow = false, soundFocus = false, showSections = false,
		zoneHold = false, texList = "smooth", texChain = "smooth", texPlate = "smooth", texHeads = "line",
		texTitle = "now", footList = "curl", footListFinish = "raised", footListShade = "gold",
		footListWebFinish = "sunk", footListWebShade = "gold", footChain = "curl", footChainFinish = "raised",
		footChainShade = "gold", footChainWebFinish = "sunk", footChainWebShade = "gold", scale = 120, listGap = 6,
		texListDark = 60, texChainDark = 60, texPlateDark = 60, texHeadsStrong = 100, texTitleStrong = 10,
		texTitleDark = 60, texPathStrong = 10, texPathDark = 60, footListStrong = 100, chooseStrong = 300,
		noQuestie = true, ideasOff = { "dropcap" } },
	{ chainLine = "where", chainRows = "open", chainXP = true, mapSide = "left", mapChain = "tab",
		swapMotion = "instant", swapSound = false, mapAreas = "bz", soundWindow = false, repMedal = true,
		autoChain = true, dimOthers = false, zoneFirst = false, texList = "smooth", texChain = "smooth",
		texPlate = "book", texPath = "coll", footList = "fine", footListFinish = "flat", footListShade = "pale",
		footListWebShade = "nat", footChain = "fine", footChainFinish = "raised", footChainShade = "pale",
		footChainWebFinish = "sunk", footChainWebShade = "nat", scale = 120, texListStrong = 10,
		texChainStrong = 10, texChainDark = 60, texPlateStrong = 10, texPlateDark = 60, texHeadsStrong = 100,
		texTitleDark = 60, texPathDark = 0, footListStrong = 100, footChainStrong = 10 },
	{ chainLine = "where", chainBeads = "num", chainXP = true, mapSide = "left", swapSound = false,
		xpDividers = "posts", xpShow = false, soundWindow = false, soundFocus = false, showSections = false,
		repMedal = true, autoChain = true, dimOthers = false, zoneFirst = false, texPlate = "smooth",
		texHeads = "line", texTitle = "now", texPath = "coll", footList = "leaf", footListShade = "pale",
		footListWebFinish = "sunk", footListWebShade = "nat", footChain = "leaf", listGap = 6, texListStrong = 10,
		texListDark = 60, texChainStrong = 10, texPlateStrong = 10, texTitleStrong = 10, texPathStrong = 10,
		texPathDark = 60, footChainStrong = 10, chooseStrong = 300, noQuestie = true },
	{ chainLine = "where", chainRows = "all", mapChain = "far", swapMotion = "fade", mapAreas = "both",
		texList = "coll", texChain = "book", texPlate = "smooth", texTitle = "coll", footList = "none",
		footListFinish = "raised", footListShade = "pale", footListWebFinish = "raised", footListWebShade = "gold",
		footChain = "roll", footChainFinish = "flat", footChainShade = "pale", footChainWebFinish = "raised",
		footChainWebShade = "nat", scale = 80, texListDark = 0, texChainDark = 0, texPlateDark = 0,
		texHeadsStrong = 10, texTitleDark = 0, texPathDark = 60, footListStrong = 10, chooseStrong = 0 },
	{ chainRows = "all", chainBeads = "num", chainXP = true, mapSide = "left", mapChain = "tab",
		swapMotion = "instant", swapSound = false, mapAreas = "both", xpShow = false, soundWindow = false,
		showSections = false, autoChain = true, dimOthers = false, zoneFirst = false, zoneHold = false,
		texChain = "book", texHeads = "line", texPath = "coll", footList = "scroll", footListFinish = "raised",
		footChain = "scroll", footChainShade = "gold", footChainWebFinish = "raised", footChainWebShade = "gold",
		listGap = 6, texChainStrong = 10, texChainDark = 0, texPlateStrong = 10, texPlateDark = 0,
		texHeadsStrong = 10, texTitleDark = 0, texPathStrong = 10, footListStrong = 100, noQuestie = true,
		ideasOff = { "dropcap" } },
	{ chainRows = "open", mapAreas = "bz", xpDividers = "posts", soundWindow = false, repMedal = true,
		zoneHold = false, texPlate = "book", texTitle = "now", footList = "web", footListFinish = "flat",
		footListShade = "dark", footListWebFinish = "sunk", footListWebShade = "dark", footChain = "web",
		footChainFinish = "flat", footChainShade = "dark", footChainWebShade = "dark", scale = 80,
		texListStrong = 10, texListDark = 60, texChainDark = 60, texTitleDark = 60, texPathDark = 0,
		chooseStrong = 300, ideasOff = { "dropcap" } },
	{ mapChain = "far", swapSound = false, xpDividers = "posts", soundFocus = false, repMedal = true,
		dimOthers = false, zoneHold = false, texList = "coll", texChain = "smooth", texTitle = "coll",
		footList = "scroll", footListShade = "gold", footListWebFinish = "raised", footListWebShade = "nat",
		footChain = "scroll", footChainFinish = "raised", footChainShade = "gold", footChainWebFinish = "sunk",
		footChainWebShade = "gold", scale = 120, listGap = 6, texListStrong = 10, texListDark = 0,
		texChainStrong = 10, texHeadsStrong = 100, texTitleStrong = 10, texTitleDark = 0, footListStrong = 10,
		footChainStrong = 10, chooseStrong = 0 },
	{ chainLine = "where", chainBeads = "num", chainXP = true, mapSide = "left", mapChain = "tab",
		swapMotion = "fade", xpShow = false, soundFocus = false, autoChain = true, texList = "smooth",
		texPlate = "book", texHeads = "line", texPath = "coll", footList = "curl", footListShade = "gold",
		footListWebShade = "dark", footChain = "web", footChainFinish = "flat", footChainShade = "dark",
		footChainWebFinish = "raised", footChainWebShade = "dark", scale = 80, texPlateStrong = 10,
		texPlateDark = 60, texHeadsStrong = 10, texTitleStrong = 10, footListStrong = 100, footChainStrong = 10 },
	{ chainRows = "open", chainXP = true, mapChain = "far", swapMotion = "fade", mapAreas = "bz", zoneFirst = false,
		zoneHold = false, texList = "smooth", texChain = "smooth", texTitle = "coll", footList = "leaf",
		footListFinish = "flat", footListWebFinish = "raised", footChain = "leaf", texListDark = 0,
		texChainDark = 60, texPlateDark = 60, texTitleStrong = 10, texTitleDark = 0, texPathStrong = 10,
		texPathDark = 0, footListStrong = 10, chooseStrong = 0, ideasOff = { "dropcap" } },
	{ chainRows = "all", chainBeads = "num", mapAreas = "both", soundFocus = false, showSections = false,
		autoChain = true, dimOthers = false, texList = "smooth", texChain = "book", texHeads = "line",
		texTitle = "now", footList = "fine", footListShade = "dark", footListWebFinish = "sunk",
		footListWebShade = "gold", footChain = "fine", footChainFinish = "raised", footChainShade = "pale",
		footChainWebFinish = "raised", footChainWebShade = "nat", scale = 120, listGap = 6, texListDark = 60,
		texChainDark = 0, texPlateStrong = 10, texTitleStrong = 10, texPathStrong = 10, chooseStrong = 300,
		noQuestie = true, ideasOff = { "dropcap" } },
	{ chainBeads = "num", mapSide = "left", swapMotion = "instant", swapSound = false, xpDividers = "posts",
		xpShow = false, soundWindow = false, soundFocus = false, showSections = false, repMedal = true,
		autoChain = true, dimOthers = false, zoneFirst = false, zoneHold = false, texList = "coll",
		texPlate = "book", texPath = "coll", footList = "none", footListFinish = "raised",
		footListWebFinish = "sunk", footListWebShade = "gold", footChain = "roll", footChainFinish = "raised",
		footChainShade = "dark", footChainWebFinish = "sunk", listGap = 6, texListStrong = 10, texListDark = 0,
		texChainStrong = 10, texChainDark = 60, texPlateDark = 0, texHeadsStrong = 100, texTitleDark = 60,
		texPathStrong = 10, footChainStrong = 10, noQuestie = true, ideasOff = { "dropcap" } },
	{ chainLine = "where", chainRows = "all", chainXP = true, mapSide = "left", mapChain = "far",
		swapMotion = "fade", swapSound = false, mapAreas = "both", xpDividers = "posts", xpShow = false,
		soundWindow = false, soundFocus = false, showSections = false, repMedal = true, zoneFirst = false,
		zoneHold = false, texChain = "book", texPlate = "smooth", texHeads = "line", texTitle = "now",
		texPath = "coll", footListFinish = "flat", footListShade = "gold", footListWebFinish = "raised",
		footChainFinish = "flat", footChainWebFinish = "sunk", footChainWebShade = "dark", scale = 120, listGap = 6,
		texListStrong = 10, texListDark = 60, texChainStrong = 10, texPlateStrong = 10, texPlateDark = 0,
		texHeadsStrong = 100, texTitleDark = 60, texPathStrong = 10, texPathDark = 0, footListStrong = 10,
		footChainStrong = 10, chooseStrong = 300, noQuestie = true, ideasOff = { "dropcap" } },
	{ chainLine = "where", chainRows = "open", mapChain = "tab", swapMotion = "instant", mapAreas = "bz",
		texList = "coll", texPlate = "smooth", texTitle = "now", footList = "carve", footListFinish = "raised",
		footListShade = "dark", footListWebShade = "nat", footChain = "carve", footChainWebShade = "gold",
		scale = 120, footListStrong = 100, chooseStrong = 0, noQuestie = true },
	{ chainXP = true, mapSide = "left", mapChain = "far", swapMotion = "instant", swapSound = false, xpShow = false,
		soundWindow = false, showSections = false, repMedal = true, autoChain = true, dimOthers = false,
		zoneFirst = false, zoneHold = false, texTitle = "coll", texPath = "coll", footList = "web",
		footListShade = "dark", footListWebFinish = "raised", footListWebShade = "dark", footChain = "curl",
		footChainShade = "pale", footChainWebShade = "nat", texChainStrong = 10, texChainDark = 0,
		texPlateStrong = 10, texPlateDark = 0, texHeadsStrong = 100, texPathDark = 0, footListStrong = 10,
		footChainStrong = 10 },
	{ chainRows = "all", mapSide = "left", swapMotion = "fade", swapSound = false, mapAreas = "both",
		xpDividers = "posts", soundWindow = false, dimOthers = false, zoneFirst = false, texList = "coll",
		texChain = "book", texTitle = "coll", footList = "curl", footListFinish = "flat", footListWebShade = "nat",
		footChain = "curl", footChainFinish = "flat", footChainShade = "gold", scale = 80, texListStrong = 10,
		texListDark = 60, texChainDark = 0, texHeadsStrong = 10, texTitleDark = 0, texPathDark = 60,
		chooseStrong = 300, ideasOff = { "dropcap" } },
	{ chainRows = "open", chainBeads = "num", mapAreas = "bz", autoChain = true, dimOthers = false,
		texChain = "smooth", texPlate = "book", texTitle = "coll", texPath = "coll", footListShade = "dark",
		footListWebFinish = "sunk", footListWebShade = "dark", footChainWebFinish = "sunk",
		footChainWebShade = "gold", scale = 80, texListDark = 0, texChainDark = 0, texPlateDark = 60,
		texHeadsStrong = 10, texTitleStrong = 10, texTitleDark = 60, texPathDark = 60, footListStrong = 100,
		chooseStrong = 0 },
	{ chainLine = "where", chainRows = "all", chainBeads = "num", mapChain = "tab", swapMotion = "fade",
		mapAreas = "both", soundFocus = false, texList = "coll", texChain = "smooth", texPlate = "smooth",
		texHeads = "line", texTitle = "now", footList = "web", footListWebShade = "dark", footChain = "scroll",
		footChainFinish = "raised", footChainWebFinish = "raised", scale = 120, listGap = 6, texListDark = 0,
		texChainDark = 60, texPlateDark = 60, texHeadsStrong = 10, texTitleStrong = 10, texPathStrong = 10,
		texPathDark = 60, noQuestie = true },
	{ chainXP = true, mapChain = "tab", mapAreas = "bz", xpDividers = "posts", texChain = "smooth",
		texHeads = "line", texTitle = "now", footList = "none", footListFinish = "flat", footListShade = "gold",
		footListWebShade = "gold", footChain = "roll", footChainShade = "gold", footChainWebShade = "dark",
		texChainStrong = 10, texPlateStrong = 10, texPlateDark = 0, texTitleStrong = 10, texPathDark = 0,
		footListStrong = 100, chooseStrong = 300 },
	{ mapChain = "far", swapMotion = "fade", xpDividers = "posts", xpShow = false, zoneHold = false,
		texPlate = "smooth", footList = "fine", footListFinish = "raised", footListShade = "pale",
		footListWebFinish = "sunk", footChain = "fine", footChainFinish = "flat", footChainShade = "dark",
		footChainWebShade = "gold", texPlateDark = 0, texHeadsStrong = 10, texTitleDark = 0, texPathDark = 60,
		chooseStrong = 0, ideasOff = { "dropcap" } },
	{ chainRows = "open", mapChain = "far", swapMotion = "instant", mapAreas = "both", texList = "coll",
		texChain = "book", texPlate = "book", footList = "leaf", footListFinish = "raised", footListShade = "dark",
		footListWebShade = "dark", footChain = "leaf", footChainFinish = "flat", footChainShade = "gold",
		footChainWebFinish = "raised", footChainWebShade = "dark", scale = 80, texChainDark = 0, texPlateDark = 0,
		texHeadsStrong = 100, texTitleDark = 60, footListStrong = 100 },
	{ chainLine = "where", xpDividers = "posts", texChain = "smooth", footList = "carve", footListShade = "gold",
		footListWebFinish = "raised", footChain = "carve", footChainFinish = "raised", footChainShade = "pale",
		footChainWebFinish = "sunk", footChainWebShade = "nat", texListDark = 60, texPlateDark = 60,
		texHeadsStrong = 100, texTitleDark = 60, texPathDark = 60 },
	{ chainLine = "where", chainRows = "all", swapMotion = "fade", mapAreas = "bz", texList = "smooth",
		texPlate = "book", footList = "scroll", footListFinish = "flat", footListShade = "dark",
		footListWebFinish = "sunk", footChain = "scroll", footChainFinish = "raised", footChainShade = "dark",
		footChainWebShade = "dark", scale = 80, texListDark = 0, texChainDark = 60, texPlateDark = 60,
		texTitleDark = 60, texPathDark = 0, footListStrong = 10, chooseStrong = 300 },
	{ chainRows = "all", mapChain = "far", swapSound = false, showSections = false, dimOthers = false,
		zoneFirst = false, texList = "coll", texChain = "book", texTitle = "coll", footList = "curl",
		footListFinish = "raised", footListShade = "pale", footChain = "web", footChainShade = "pale",
		footChainWebFinish = "sunk", footChainWebShade = "dark", listGap = 6, texListDark = 0, texChainStrong = 10,
		texChainDark = 0, texPlateDark = 0, texPathStrong = 10, texPathDark = 60, footListStrong = 10,
		chooseStrong = 0, noQuestie = true },
	{ mapChain = "tab", swapMotion = "instant", mapAreas = "bz", texList = "coll", texChain = "book",
		texTitle = "now", footListFinish = "raised", footListShade = "pale", footListWebFinish = "raised",
		footListWebShade = "nat", footChainFinish = "raised", footChainShade = "dark",
		footChainWebFinish = "raised", footChainWebShade = "nat", scale = 120, texChainDark = 60,
		texTitleDark = 0 },
	{ mapChain = "tab", mapAreas = "both", texList = "coll", texTitle = "coll", footList = "fine",
		footListFinish = "flat", footListShade = "gold", footListWebFinish = "raised", footListWebShade = "dark",
		footChain = "fine", scale = 80, texListDark = 0, texChainDark = 0, footListStrong = 10 },
	{ chainRows = "open", texList = "smooth", texChain = "book", footList = "web", footListFinish = "flat",
		footListShade = "gold", footListWebFinish = "raised", footChain = "curl", footChainShade = "dark",
		footChainWebFinish = "raised", footChainWebShade = "gold", texListDark = 0, texPlateDark = 0,
		texTitleDark = 0, footListStrong = 100, chooseStrong = 0 },
	{ chainRows = "open", texChain = "smooth", texPlate = "smooth", texTitle = "now", footList = "scroll",
		footListShade = "pale", footListWebShade = "dark", footChain = "roll", footChainFinish = "flat",
		footChainWebShade = "nat", scale = 120, texListDark = 60, texPathDark = 60, chooseStrong = 0 },
	{ chainRows = "all", mapChain = "tab", footList = "leaf", footListFinish = "raised", footListWebShade = "gold",
		footChain = "leaf", footChainFinish = "raised", footChainShade = "pale", footChainWebFinish = "sunk",
		footChainWebShade = "gold", scale = 120, texHeadsStrong = 10, texPathDark = 0 },
	{ swapMotion = "instant", mapAreas = "both", texList = "smooth", texChain = "smooth", texPlate = "smooth",
		footList = "carve", footListWebFinish = "raised", footListWebShade = "gold", footChain = "web",
		footChainFinish = "raised", footChainShade = "gold", scale = 120, texChainDark = 60, texHeadsStrong = 100,
		texTitleDark = 0, chooseStrong = 300 },
	{ chainRows = "open", texList = "smooth", footList = "none", footListShade = "dark", footListWebFinish = "sunk",
		footChain = "carve", footChainShade = "gold", scale = 120, texListDark = 60, texChainDark = 60,
		footListStrong = 100, chooseStrong = 300 },
	{ chainRows = "open", repMedal = true, footList = "curl", footListWebFinish = "raised",
		footListWebShade = "gold", footChain = "scroll", footChainFinish = "flat", footChainWebShade = "nat",
		texListDark = 60, texPathDark = 0 },
	{ texList = "smooth", footList = "web", footListFinish = "raised", footListShade = "pale",
		footListWebShade = "gold", footChainShade = "gold", footChainWebFinish = "sunk",
		footChainWebShade = "nat" },
	{ texList = "smooth", texChain = "book", footList = "fine", footChain = "roll", footChainShade = "gold",
		footChainWebShade = "dark", texPlateDark = 60 },
	{ texPlate = "book", footList = "none", footListShade = "pale", footListWebShade = "nat", footChain = "curl",
		footChainWebShade = "dark", texPlateDark = 0 },
	{ footList = "scroll", footListWebShade = "gold", footChain = "carve", footChainShade = "pale" },
	{ texChain = "smooth", footList = "leaf", footListShade = "gold", footChain = "leaf", footChainShade = "dark",
		footChainWebShade = "nat" },
	{ texList = "smooth", footListWebShade = "gold", footChain = "fine", footChainShade = "gold",
		footChainWebShade = "dark" },
	{ footList = "none", footListWebShade = "dark", footChain = "web", footChainWebShade = "gold",
		texPlateDark = 60 },
	{ footList = "carve", footListShade = "dark", footListWebFinish = "sunk", footListWebShade = "nat",
		footChain = "roll", footChainWebShade = "gold" },
	{ footListShade = "pale", footChain = "scroll", footChainShade = "pale" },
	{ footListWebShade = "nat", footChain = "web", footChainWebShade = "nat" },
	{ footList = "web", footListShade = "pale", footListWebShade = "nat", footChain = "carve" },
	{ footList = "curl", footListShade = "dark", footChainShade = "pale" },
	{ footList = "carve", footListShade = "pale", footChain = "fine" },
	{ footChain = "carve" },
	{ footChain = "curl" },
	{ footChain = "leaf" },
	{ footChain = "roll" },
	{ footList = "carve" },
	{ footList = "carve", footChain = "curl" },
	{ footList = "carve", footChain = "leaf" },
	{ footList = "carve", footChain = "scroll" },
	{ footList = "curl", footChain = "carve" },
	{ footList = "curl", footChain = "fine" },
	{ footList = "curl", footChain = "leaf" },
	{ footList = "curl", footChain = "roll" },
	{ footList = "fine" },
	{ footList = "fine", footChain = "carve" },
	{ footList = "fine", footChain = "curl" },
	{ footList = "fine", footChain = "leaf" },
	{ footList = "fine", footChain = "scroll" },
	{ footList = "fine", footChain = "web" },
	{ footList = "leaf" },
	{ footList = "leaf", footChain = "carve" },
	{ footList = "leaf", footChain = "curl" },
	{ footList = "leaf", footChain = "fine" },
	{ footList = "leaf", footChain = "roll" },
	{ footList = "leaf", footChain = "scroll" },
	{ footList = "leaf", footChain = "web" },
	{ footList = "none" },
	{ footList = "none", footChain = "fine" },
	{ footList = "none", footChain = "leaf" },
	{ footList = "none", footChain = "scroll" },
	{ footList = "scroll" },
	{ footList = "scroll", footChain = "curl" },
	{ footList = "scroll", footChain = "fine" },
	{ footList = "scroll", footChain = "leaf" },
	{ footList = "scroll", footChain = "web" },
	{ footList = "web", footChain = "fine" },
	{ footList = "web", footChain = "leaf" },
	{ footList = "web", footChain = "roll" },
}
-- end of rows

-- The getter of a saved field: its name capitalised, but for these two.
local GETTER = { xpDividers = "XPDividers", xpShow = "XPShow" }

local function wheel(root)
	for _, f in ipairs(WOW.frames) do
		if f._scripts and f._scripts.OnMouseWheel and f:IsVisible() then
			local p = f
			while p do
				if p == root then
					return f
				end
				p = p._parent
			end
		end
	end
end

-- What a setting reads as: through its own getter, or (Settings > Textures) as the part's pick it is.
local function reads(ns, k)
	for part, fields in pairs(ns.Logic.TEX_FIELDS) do
		for what, field in pairs(fields) do
			if field == k then
				local web = what:match("^web(%u.*)")
				return ns.Tex(part, web and web:lower() or what, web and "web" or fields.finish and "scroll" or nil)
			end
		end
	end
	return ns[GETTER[k] or (k:sub(1, 1):upper() .. k:sub(2))]()
end

-- One session with a row's settings; returns /cql check's FAIL lines (none: "").
local function session(row)
	local db = { ideas = {} }
	for k, v in pairs(row) do
		if k ~= "noQuestie" and k ~= "ideasOff" then
			db[k] = v
		end
	end
	for _, key in ipairs(row.ideasOff or {}) do
		db.ideas[key] = false
	end
	T.MockLog()
	if not row.noQuestie then
		T.FakeQuestie(TRAY)
	end
	WOW.items[5001] = { name = "Shadowmore's Ring", cached = true, icon = 134400, quality = 3 }
	WOW.mapInfo = { [28] = { name = "Western Plaguelands" }, [16] = { name = "Azshara" } }
	local w = T.FakeMap()
	local ns = T.Load({ db = db, cdb = { selected = 6184, drawerWant = true } })
	local F = ns.F
	for k, v in pairs(row) do
		if k ~= "noQuestie" and k ~= "ideasOff" then
			local want = (k == "mapAreas" and row.noQuestie) and "bz" or v -- the game's areas without Questie
			T.eq(reads(ns, k), want, k .. " reads back as set")
		end
	end
	for _, key in ipairs(row.ideasOff or {}) do
		T.eq(ns.Idea(key), false, key .. " off")
	end
	WOW.Advance(1.05) -- the warm-up, shut
	ns.Show()
	w.deliver()
	w.deliver()
	WOW.Advance(0.4)
	ns.SelectQuest(2741, true)
	WOW.Advance(0.4)
	if ns.SwapOpen() then
		ns.SwapBack()
		WOW.Advance(0.4)
	end
	ns.SelectQuest(6184, true)
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.Advance(0.55)
	WOW.Fire("PLAYER_XP_UPDATE", "player")
	WOW.Fire("GET_ITEM_INFO_RECEIVED", 5002, true)
	WOW.Fire("UI_SCALE_CHANGED")
	WOW.NextFrame()
	for _, root in ipairs({ F.list, F.page }) do
		local f = wheel(root)
		if f then
			WOW.RunScript(f, "OnMouseWheel", -1)
		end
	end
	WOW.Advance(0.3)
	if F.search and F.search:IsVisible() then
		F.search._userInput = true
		F.search:SetText("the")
		F.search:SetText("")
		F.search._userInput = false
	end
	WOW.NextFrame()
	if F.chainRows[4] and F.chainRows[4]:IsVisible() then
		F.chainRows[4]:Click()
		WOW.Advance(0.4)
		if F.chainHeads[2] and F.chainHeads[2]:IsVisible() then
			F.chainHeads[2]:Click()
		end
		ns.SetChainView("rewards")
		WOW.Advance(0.4)
		ns.SetChainView("steps")
	end
	if ns.HasChain() then
		ns.HideChain()
		WOW.Advance(0.4)
		ns.ShowChain()
		WOW.Advance(0.4)
	end
	ns.PickQuest(6184) -- its page in the list's place, then Back
	WOW.Advance(0.4)
	ns.SwapBack()
	WOW.Advance(0.4)
	ns.OpenQuest(2741)
	WOW.Advance(0.4)
	WOW.EnterCombat()
	ns.SelectQuest(6184, true)
	WOW.Advance(0.2)
	WOW.LeaveCombat()
	WOW.Advance(0.2)
	ns.ToggleOptions()
	WOW.Advance(0.2)
	WOW.PressEscape()
	WOW.Advance(0.2)
	T.eq(ns.frame:IsShown(), false, "Esc shut the window")
	ns.Show()
	w.deliver()
	WOW.Advance(0.4)
	T.eq(ns.S.sel, 6184, "open again on the quest selected in combat")
	T.eq(ns.lastError, nil, "no error inside the game's selection")
	local out, count = ns.CheckLines(6184)
	local fails = {}
	for _, l in ipairs(out) do
		l = l:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
		if l:find("FAIL", 1, true) then -- every FAIL, at every Scale: the pixel line allows for it (App/Check.lua)
			fails[#fails + 1] = l
		end
	end
	WOW.PressEscape()
	WOW.Advance(0.2)
	return table.concat(fails, " / "), count
end

for i, row in ipairs(ROWS) do
	local set = {}
	for k, v in pairs(row) do
		set[#set + 1] = k == "ideasOff" and ("ideas off: " .. table.concat(v, " ")) or (k .. " " .. tostring(v))
	end
	table.sort(set)
	T.test(("settings cover, row %d of %d: a whole session with no error, /cql check passing"):format(i, #ROWS),
		function()
		local ok, err, count = pcall(session, row)
		if not ok then
			error(tostring(err) .. " (the row: " .. (i == 1 and "the defaults" or table.concat(set, ", ")) .. ")", 0)
		end
		local with = i == 1 and "the defaults" or table.concat(set, ", ")
		T.eq(count, 0, "/cql check's fail count, with " .. with .. " (" .. err .. ")")
		T.eq(err, "", "/cql check, with " .. with)
	end)
end

-- A setting added after the rows were written is in none of them: the rows need writing again. The settings: the
-- fields Reset to defaults clears (ns.ResetSettings), and each idea; the look and the mix are colours alone, drawn in every
-- look by tests/test_colours.lua.
T.test("the cover's rows hold every setting and every idea (else run python tools/make_cover.py)", function()
	local ns = T.Load()
	local db, fields = ns.db, {}
	ns.db = setmetatable({ ideas = db.ideas }, { __index = db, __newindex = function(_, k, v)
		if v == nil then
			fields[#fields + 1] = k
		end
		db[k] = v
	end })
	ns.ResetSettings()
	ns.db = db
	for i = #fields, 1, -1 do
		if fields[i] == "look" or fields[i] == "lookMix" then
			table.remove(fields, i)
		end
	end
	table.sort(fields)
	T.ok(#fields > 15, "fixture: the settings found")
	local missing = {}
	for _, name in ipairs(fields) do
		local found = false
		for _, row in ipairs(ROWS) do
			found = found or row[name] ~= nil
		end
		if not found then
			missing[#missing + 1] = name
		end
	end
	for _, idea in ipairs(ns.IDEAS) do
		local found = false
		for _, row in ipairs(ROWS) do
			for _, off in ipairs(row.ideasOff or {}) do
				found = found or off == idea.key
			end
		end
		if not found then
			missing[#missing + 1] = "idea " .. idea.key
		end
	end
	T.eq(table.concat(missing, ", "), "", "in no row")
end)
