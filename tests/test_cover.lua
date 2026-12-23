-- cover: every pair of values of every setting (the picks and sliders of Settings/, each idea on or off,
-- Questie there or not) in a few rows that tools/make_cover.py writes below; each row goes through one session as a
-- user would: open, another quest, the game's events, the wheel, a search, a chain step picked, the chain shut and
-- opened, a pick and Back, OpenQuest, a select in combat, the settings window, Esc, open again and /cql check. A Lua
-- error anywhere fails the row, and so does a FAIL from /cql check or a setting that doesn't read back as the row set it.
-- The last test fails when a setting or an idea is in no row (the rows need writing again).
local TRAY = { extra = { [6182] = { reputationReward = { { 72, 50 } } }, [6187] = { reputationReward = { { 72, 25 },
	{ 47, 100 } } } }, items = { [5001] = { questRewards = { 6187 } }, [5002] = { questRewards = { 6187 } } } }

-- rows: written by tools/make_cover.py (84 rows: every pair of values of 54 settings); don't edit by hand
local ROWS = {
	{},
	{ chainRows = "all", chainBeads = "num", chainXP = false, mapSide = "left", mapChain = "far",
		swapMotion = "fade", swapSound = false, mapAreas = "both", mapHover = "off", xpDividers = "lines",
		xpShow = false, soundWindow = false, soundFocus = false, showSections = false, repMedal = true,
		autoChain = true, dimOthers = false, zoneFirst = true, zoneHold = true, texList = "book", texChain = "book",
		texPlate = "book", texHeads = "line", texTitle = "coll", texPath = "coll", footList = "carve",
		footListFinish = "flat", footListShade = "dark", footListWebFinish = "raised", footListWebShade = "dark",
		footChain = "carve", footChainFinish = "flat", footChainShade = "dark", footChainWebFinish = "raised",
		footChainWebShade = "dark", scale = 80, listGap = 6, texListStrong = 10, texListDark = 0,
		texChainStrong = 10, texChainDark = 0, texPlateStrong = 10, texPlateDark = 0, texHeadsStrong = 10,
		texTitleStrong = 10, texTitleDark = 0, texPathStrong = 10, texPathDark = 0, footListStrong = 10,
		footChainStrong = 10, chooseStrong = 0, noQuestie = true, ideasOff = { "dropcap" } },
	{ chainLine = "where", chainRows = "open", chainBeads = "num", mapChain = "tab", swapMotion = "instant",
		swapSound = false, mapAreas = "bz", mapHover = "off", xpDividers = "lines", xpShow = false,
		soundWindow = false, showSections = false, zoneFirst = true, texList = "smooth", texChain = "smooth",
		texPlate = "smooth", texHeads = "line", texTitle = "now", texPath = "coll", footList = "curl",
		footListFinish = "raised", footListShade = "gold", footListWebFinish = "sunk", footListWebShade = "gold",
		footChain = "curl", footChainFinish = "raised", footChainShade = "gold", footChainWebFinish = "sunk",
		footChainWebShade = "gold", scale = 120, listGap = 6, texListStrong = 10, texListDark = 60,
		texChainStrong = 10, texChainDark = 60, texPlateDark = 60, texHeadsStrong = 100, texTitleDark = 60,
		texPathDark = 60, chooseStrong = 300 },
	{ chainLine = "where", chainRows = "open", chainXP = false, mapSide = "left", mapChain = "tab",
		swapMotion = "instant", mapAreas = "bz", soundFocus = false, repMedal = true, autoChain = true,
		dimOthers = false, zoneHold = true, texList = "smooth", texChain = "smooth", texPlate = "smooth",
		texTitle = "now", footList = "fine", footListShade = "pale", footListWebFinish = "sunk",
		footListWebShade = "nat", footChain = "fine", footChainFinish = "flat", footChainShade = "pale",
		footChainWebFinish = "sunk", footChainWebShade = "nat", scale = 120, texListDark = 60, texChainDark = 60,
		texPlateStrong = 10, texPlateDark = 60, texTitleStrong = 10, texPathStrong = 10, texPathDark = 0,
		footListStrong = 10, footChainStrong = 10, chooseStrong = 0, noQuestie = true, ideasOff = { "dropcap" } },
	{ chainLine = "where", chainBeads = "num", chainXP = false, mapSide = "left", swapSound = false,
		mapHover = "off", xpDividers = "lines", xpShow = false, soundWindow = false, soundFocus = false,
		showSections = false, repMedal = true, autoChain = true, dimOthers = false, zoneFirst = true,
		zoneHold = true, footList = "leaf", footListFinish = "raised", footListWebShade = "nat", footChain = "leaf",
		footChainFinish = "raised", footChainShade = "pale", footChainWebShade = "gold", listGap = 6,
		texListStrong = 10, texChainStrong = 10, texPlateStrong = 10, texHeadsStrong = 100, texTitleStrong = 10,
		texTitleDark = 60, texPathStrong = 10, texPathDark = 60, footListStrong = 10, footChainStrong = 10,
		chooseStrong = 300, noQuestie = true, ideasOff = { "dropcap" } },
	{ chainLine = "where", chainRows = "all", mapChain = "far", swapMotion = "fade", mapAreas = "both",
		texList = "book", texChain = "book", texPlate = "book", texTitle = "coll", footList = "none",
		footListFinish = "flat", footListShade = "gold", footListWebFinish = "raised", footListWebShade = "gold",
		footChain = "roll", footChainFinish = "raised", footChainShade = "gold", footChainWebFinish = "raised",
		footChainWebShade = "nat", scale = 80, texListDark = 0, texChainDark = 0, texPlateDark = 0,
		texHeadsStrong = 10, texTitleDark = 0, texPathStrong = 10, texPathDark = 60, chooseStrong = 300 },
	{ chainRows = "open", chainBeads = "num", chainXP = false, mapSide = "left", mapChain = "tab",
		swapMotion = "instant", mapAreas = "both", mapHover = "off", xpDividers = "lines", soundWindow = false,
		soundFocus = false, autoChain = true, zoneFirst = true, texChain = "smooth", texPlate = "book",
		texHeads = "line", texTitle = "coll", texPath = "coll", footList = "roll", footListFinish = "raised",
		footListShade = "pale", footListWebFinish = "raised", footChain = "scroll", footChainWebFinish = "raised",
		scale = 80, texListDark = 0, texChainStrong = 10, texChainDark = 0, texPlateStrong = 10, texPlateDark = 0,
		texHeadsStrong = 100, texTitleDark = 60, footListStrong = 10, footChainStrong = 10, noQuestie = true,
		ideasOff = { "dropcap" } },
	{ chainLine = "where", mapChain = "far", swapSound = false, mapAreas = "bz", xpShow = false,
		showSections = false, repMedal = true, dimOthers = false, zoneHold = true, texPlate = "smooth",
		texHeads = "line", texPath = "coll", footList = "web", footListFinish = "flat", footListShade = "dark",
		footListWebShade = "dark", footChain = "web", footChainShade = "dark", footChainWebFinish = "sunk",
		footChainWebShade = "dark", scale = 120, texListStrong = 10, texListDark = 60, texPlateDark = 60,
		texHeadsStrong = 10, texTitleStrong = 10, texTitleDark = 0 },
	{ chainRows = "all", chainBeads = "num", swapMotion = "fade", soundFocus = false, zoneFirst = true,
		texList = "book", texChain = "book", texHeads = "line", texTitle = "now", texPath = "coll",
		footList = "roll", footListFinish = "raised", footListShade = "dark", footListWebFinish = "sunk",
		footListWebShade = "dark", footChain = "leaf", footChainFinish = "flat", footChainShade = "dark",
		footChainWebShade = "gold", listGap = 6, texListStrong = 10, texChainDark = 60, texPlateStrong = 10,
		texPathDark = 0, chooseStrong = 0 },
	{ chainXP = false, mapSide = "left", swapSound = false, mapAreas = "both", mapHover = "off",
		xpDividers = "lines", soundWindow = false, showSections = false, autoChain = true, dimOthers = false,
		zoneFirst = true, texList = "smooth", texPlate = "book", texTitle = "coll", footList = "web",
		footListShade = "gold", footListWebShade = "gold", footChain = "web", footChainFinish = "flat",
		footChainShade = "gold", footChainWebShade = "dark", scale = 80, listGap = 6, texListDark = 0,
		texChainStrong = 10, texChainDark = 60, texPlateDark = 0, texTitleStrong = 10, texPathStrong = 10,
		texPathDark = 0, footListStrong = 10, footChainStrong = 10, chooseStrong = 0, noQuestie = true,
		ideasOff = { "dropcap" } },
	{ chainRows = "open", chainBeads = "num", mapChain = "far", swapMotion = "fade", swapSound = false,
		xpDividers = "lines", xpShow = false, soundWindow = false, showSections = false, zoneFirst = true,
		texList = "smooth", texChain = "smooth", texHeads = "line", texPath = "coll", footList = "fine",
		footListWebFinish = "raised", footListWebShade = "nat", footChain = "fine", footChainShade = "pale",
		footChainWebFinish = "raised", footChainWebShade = "nat", listGap = 6, texListStrong = 10,
		texChainStrong = 10, texChainDark = 0, texHeadsStrong = 10, texTitleDark = 0, noQuestie = true },
	{ chainRows = "all", chainXP = false, swapMotion = "fade", swapSound = false, mapAreas = "bz", mapHover = "off",
		xpDividers = "lines", xpShow = false, showSections = false, repMedal = true, autoChain = true,
		dimOthers = false, zoneHold = true, texList = "book", texChain = "book", texPlate = "smooth",
		texPath = "coll", footListFinish = "flat", footListShade = "pale", footListWebFinish = "sunk",
		footChain = "scroll", footChainFinish = "flat", footChainWebFinish = "sunk", listGap = 6,
		texListStrong = 10, texListDark = 60, texPlateDark = 60, texHeadsStrong = 100, texTitleStrong = 10,
		texTitleDark = 60, texPathStrong = 10, texPathDark = 0, chooseStrong = 0, ideasOff = { "dropcap" } },
	{ chainRows = "all", mapSide = "left", mapChain = "tab", xpShow = false, soundFocus = false, repMedal = true,
		autoChain = true, zoneHold = true, texList = "book", texChain = "book", texPlate = "book", texTitle = "now",
		footList = "curl", footListFinish = "flat", footListWebFinish = "sunk", footListWebShade = "nat",
		footChain = "curl", footChainShade = "gold", footChainWebShade = "dark", scale = 120, texListDark = 0,
		texPlateStrong = 10, texHeadsStrong = 10, texTitleStrong = 10, texTitleDark = 0, texPathStrong = 10,
		footListStrong = 10, footChainStrong = 10 },
	{ chainLine = "where", mapSide = "left", mapChain = "tab", swapMotion = "instant", texList = "book",
		texTitle = "now", footList = "carve", footListShade = "pale", footListWebShade = "dark",
		footChain = "carve", footChainFinish = "raised", footChainWebFinish = "raised", footChainWebShade = "gold",
		scale = 120, texChainDark = 0, texPlateDark = 60, texPathDark = 60, chooseStrong = 300 },
	{ chainRows = "open", chainXP = false, swapMotion = "instant", swapSound = false, mapHover = "off",
		xpShow = false, soundWindow = false, soundFocus = false, repMedal = true, dimOthers = false,
		zoneHold = true, texChain = "smooth", texPlate = "smooth", texHeads = "line", texTitle = "coll",
		footList = "none", footListShade = "dark", footListWebShade = "gold", footChain = "roll",
		footChainFinish = "flat", footChainShade = "dark", footChainWebShade = "nat", listGap = 6, texListDark = 60,
		texChainStrong = 10, texPlateStrong = 10, texHeadsStrong = 100, texTitleDark = 60, footListStrong = 10,
		footChainStrong = 10, noQuestie = true, ideasOff = { "dropcap" } },
	{ chainLine = "where", chainRows = "all", chainBeads = "num", mapSide = "left", mapChain = "far",
		swapMotion = "instant", mapAreas = "both", xpDividers = "lines", xpShow = false, soundWindow = false,
		soundFocus = false, showSections = false, repMedal = true, autoChain = true, dimOthers = false,
		zoneFirst = true, texList = "smooth", texChain = "smooth", texPlate = "smooth", texHeads = "line",
		texTitle = "now", texPath = "coll", footListFinish = "raised", footListWebFinish = "raised",
		footChainFinish = "raised", footChainShade = "dark", footChainWebFinish = "raised", scale = 120,
		listGap = 6, texListStrong = 10, texListDark = 60, texChainStrong = 10, texChainDark = 60,
		texPlateStrong = 10, texPlateDark = 0, texHeadsStrong = 10, texTitleStrong = 10, texTitleDark = 0,
		texPathStrong = 10, texPathDark = 60, footListStrong = 10, footChainStrong = 10, chooseStrong = 300,
		noQuestie = true, ideasOff = { "dropcap" } },
	{ chainRows = "open", mapChain = "far", swapMotion = "instant", mapAreas = "both", zoneHold = true,
		texList = "smooth", texChain = "book", texHeads = "line", texTitle = "coll", texPath = "coll",
		footList = "leaf", footListFinish = "flat", footListShade = "gold", footListWebFinish = "raised",
		footListWebShade = "nat", footChain = "leaf", footChainWebFinish = "sunk", footChainWebShade = "gold",
		scale = 80, texPlateStrong = 10, texPlateDark = 0, texTitleDark = 0 },
	{ chainRows = "open", chainBeads = "num", mapChain = "tab", soundWindow = false, soundFocus = false,
		texList = "book", texChain = "smooth", texTitle = "now", footList = "web", footListFinish = "raised",
		footListShade = "dark", footListWebFinish = "sunk", footChain = "web", footChainFinish = "raised",
		footChainShade = "pale", footChainWebFinish = "raised", footChainWebShade = "dark", texChainDark = 0,
		texPlateStrong = 10, texPlateDark = 0, texHeadsStrong = 100, texTitleDark = 60, texPathDark = 60,
		footListStrong = 10 },
	{ chainBeads = "num", mapSide = "left", mapChain = "tab", swapMotion = "fade", mapAreas = "bz",
		xpDividers = "lines", showSections = false, autoChain = true, zoneFirst = true, texPath = "coll",
		footList = "none", footListFinish = "raised", footListWebFinish = "sunk", footListWebShade = "gold",
		footChain = "roll", footChainWebFinish = "sunk", footChainWebShade = "nat", scale = 80, texListStrong = 10,
		texChainStrong = 10, texChainDark = 60, texPlateDark = 60, texTitleStrong = 10, texPathDark = 0,
		chooseStrong = 0 },
	{ chainLine = "where", chainRows = "all", swapSound = false, mapAreas = "both", xpShow = false,
		soundFocus = false, showSections = false, repMedal = true, dimOthers = false, zoneHold = true,
		texList = "smooth", texPlate = "book", footList = "roll", footListShade = "gold",
		footListWebFinish = "raised", footListWebShade = "dark", footChain = "scroll", footChainShade = "pale",
		footChainWebShade = "gold", texListDark = 0, texChainDark = 0, texPlateDark = 60, texHeadsStrong = 10,
		texTitleStrong = 10, texPathStrong = 10, texPathDark = 60, footChainStrong = 10, chooseStrong = 300 },
	{ chainXP = false, swapMotion = "fade", mapAreas = "bz", dimOthers = false, texChain = "book",
		texPlate = "smooth", footList = "curl", footListShade = "dark", footChain = "curl",
		footChainFinish = "flat", footChainShade = "gold", footChainWebFinish = "raised", texChainDark = 0,
		texPlateDark = 0, texPathDark = 0, chooseStrong = 300, noQuestie = true, ideasOff = { "dropcap" } },
	{ chainRows = "all", chainXP = false, mapChain = "far", swapSound = false, mapAreas = "bz", mapHover = "off",
		zoneHold = true, texChain = "book", texPlate = "book", texTitle = "coll", footList = "fine",
		footListFinish = "flat", footListShade = "gold", footListWebFinish = "sunk", footChainFinish = "flat",
		footChainShade = "pale", footChainWebFinish = "sunk", scale = 80, texListDark = 0, texChainDark = 0,
		texHeadsStrong = 100, texPathDark = 60, chooseStrong = 0 },
	{ chainRows = "open", mapChain = "far", mapAreas = "bz", footList = "carve", footListFinish = "raised",
		footListShade = "pale", footListWebFinish = "sunk", footListWebShade = "dark", footChain = "carve",
		footChainShade = "gold", footChainWebShade = "nat", texListDark = 60, texChainDark = 60,
		texHeadsStrong = 100, texTitleDark = 60 },
	{ mapChain = "tab", swapMotion = "fade", mapAreas = "bz", texList = "book", texChain = "smooth",
		texPlate = "book", texTitle = "coll", footList = "leaf", footListShade = "pale",
		footListWebFinish = "raised", footListWebShade = "gold", footChain = "leaf", footChainFinish = "flat",
		footChainShade = "dark", footChainWebFinish = "raised", scale = 120, texListDark = 60, texChainDark = 0,
		texPlateDark = 60, texHeadsStrong = 10, chooseStrong = 0 },
	{ swapMotion = "instant", mapAreas = "both", texList = "book", footList = "fine", footListFinish = "raised",
		footListShade = "dark", footListWebShade = "dark", footChain = "fine", footChainFinish = "raised",
		footChainWebShade = "dark", texListDark = 0, texPlateDark = 0, texHeadsStrong = 10, texTitleDark = 60,
		chooseStrong = 300 },
	{ mapChain = "far", xpShow = false, texTitle = "now", footList = "roll", footListFinish = "flat",
		footListWebShade = "nat", footChain = "scroll", footChainFinish = "raised", footChainShade = "dark",
		footChainWebFinish = "raised", footChainWebShade = "dark", scale = 120, texTitleDark = 0, texPathDark = 0 },
	{ chainRows = "all", mapChain = "tab", mapHover = "off", texChain = "book", texPlate = "book",
		texTitle = "coll", footListFinish = "flat", footListShade = "gold", footListWebShade = "gold",
		footChain = "fine", footChainShade = "gold", footChainWebFinish = "sunk", footChainWebShade = "gold",
		scale = 80, texListDark = 0, texChainDark = 0, texHeadsStrong = 100, texPathDark = 60 },
	{ mapAreas = "both", texList = "smooth", texChain = "smooth", texPlate = "smooth", texTitle = "coll",
		footList = "carve", footListFinish = "flat", footListWebShade = "nat", footChain = "carve",
		footChainFinish = "flat", footChainShade = "pale", footChainWebFinish = "sunk", scale = 80, texListDark = 0,
		texTitleDark = 0 },
	{ mapChain = "far", mapAreas = "both", texTitle = "coll", footList = "curl", footListShade = "pale",
		footListWebFinish = "raised", footChain = "curl", footChainFinish = "raised", footChainWebShade = "nat",
		scale = 80, texListDark = 60, texHeadsStrong = 100, texTitleDark = 0, chooseStrong = 0 },
	{ chainRows = "all", swapMotion = "fade", texChain = "book", texPlate = "smooth", texTitle = "now",
		footList = "leaf", footListFinish = "flat", footListWebFinish = "raised", footListWebShade = "dark",
		footChain = "web", footChainWebShade = "nat", texListDark = 0, texChainDark = 60, texTitleDark = 60,
		texPathDark = 0, chooseStrong = 300 },
	{ texList = "smooth", texChain = "smooth", texPlate = "book", texTitle = "now", footList = "none",
		footListShade = "pale", footListWebShade = "dark", footChain = "roll", footChainShade = "pale",
		scale = 120 },
	{ chainRows = "all", mapChain = "tab", swapMotion = "fade", texList = "book", texChain = "book",
		footList = "web", footListShade = "dark", footListWebFinish = "raised", footListWebShade = "nat",
		footChainWebShade = "gold", texTitleDark = 60, texPathDark = 0, chooseStrong = 300 },
	{ chainRows = "open", mapAreas = "bz", texPlate = "smooth", footList = "roll", footListWebShade = "gold",
		footChainShade = "gold", footChainWebFinish = "sunk", footChainWebShade = "nat", texListDark = 60 },
	{ mapAreas = "both", texPlate = "smooth", footList = "leaf", footListWebFinish = "sunk", footChain = "leaf",
		footChainShade = "gold", footChainWebShade = "dark", texListDark = 0 },
	{ chainRows = "open", texTitle = "now", footListShade = "dark", footListWebShade = "dark", footChain = "curl",
		footChainShade = "pale", footChainWebShade = "dark", scale = 80 },
	{ texList = "smooth", footList = "fine", footListShade = "dark", footListWebShade = "gold",
		footChain = "scroll", footChainShade = "gold", footChainWebShade = "gold", texChainDark = 60 },
	{ footList = "curl", footListShade = "pale", footListWebShade = "dark", footChainShade = "dark",
		footChainWebShade = "dark", texPlateDark = 60 },
	{ footList = "carve", footListShade = "gold", footChain = "fine", footChainShade = "dark" },
	{ swapMotion = "instant", footList = "web", footListShade = "pale", footListWebShade = "nat",
		footChain = "web" },
	{ footList = "none", footListShade = "gold", footChain = "carve", footChainWebShade = "gold" },
	{ footListWebShade = "nat", footChain = "roll", footChainWebShade = "dark" },
	{ footListWebShade = "gold", footChain = "carve", footChainShade = "pale", footChainWebShade = "nat" },
	{ footList = "web", footChain = "leaf", footChainWebShade = "nat" },
	{ footList = "none", footListWebShade = "nat", footChain = "curl", footChainShade = "dark",
		footChainWebShade = "dark" },
	{ footList = "fine", footChain = "roll", footChainShade = "dark", footChainWebShade = "gold" },
	{ footList = "curl", footChain = "scroll", footChainShade = "pale", footChainWebShade = "nat" },
	{ footList = "carve", footListWebShade = "gold", footChain = "web", footChainWebShade = "gold" },
	{ footList = "leaf", footListShade = "dark", footChain = "curl" },
	{ footChain = "leaf" },
	{ footChain = "web" },
	{ footList = "carve" },
	{ footList = "carve", footChain = "curl" },
	{ footList = "carve", footChain = "leaf" },
	{ footList = "carve", footChain = "roll" },
	{ footList = "carve", footChain = "scroll" },
	{ footList = "curl", footChain = "carve" },
	{ footList = "curl", footChain = "fine" },
	{ footList = "curl", footChain = "leaf" },
	{ footList = "curl", footChain = "roll" },
	{ footList = "curl", footChain = "web" },
	{ footList = "fine", footChain = "carve" },
	{ footList = "fine", footChain = "curl" },
	{ footList = "fine", footChain = "leaf" },
	{ footList = "fine", footChain = "web" },
	{ footList = "leaf" },
	{ footList = "leaf", footChain = "carve" },
	{ footList = "leaf", footChain = "fine" },
	{ footList = "leaf", footChain = "roll" },
	{ footList = "leaf", footChain = "scroll" },
	{ footList = "none" },
	{ footList = "none", footChain = "fine" },
	{ footList = "none", footChain = "leaf" },
	{ footList = "none", footChain = "scroll" },
	{ footList = "none", footChain = "web" },
	{ footList = "roll", footChain = "carve" },
	{ footList = "roll", footChain = "curl" },
	{ footList = "roll", footChain = "fine" },
	{ footList = "roll", footChain = "roll" },
	{ footList = "roll", footChain = "web" },
	{ footList = "web", footChain = "carve" },
	{ footList = "web", footChain = "curl" },
	{ footList = "web", footChain = "fine" },
	{ footList = "web", footChain = "roll" },
	{ footList = "web", footChain = "scroll" },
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
