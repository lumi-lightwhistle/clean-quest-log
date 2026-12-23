-- cover: every pair of values of every setting (the picks and sliders of Settings/, each idea on or off,
-- Questie there or not) in a few rows that tools/make_cover.py writes below; each row goes through one session as a
-- user would: open, another quest, the game's events, the wheel, a search, a chain step picked, the chain shut and
-- opened, a pick and Back, OpenQuest, a select in combat, the settings window, Esc, open again and /cql check. A Lua
-- error anywhere fails the row, and so does a FAIL from /cql check or a setting that doesn't read back as the row set it.
-- The last test fails when a setting or an idea is in no row (the rows need writing again).
local TRAY = { extra = { [6182] = { reputationReward = { { 72, 50 } } }, [6187] = { reputationReward = { { 72, 25 },
	{ 47, 100 } } } }, items = { [5001] = { questRewards = { 6187 } }, [5002] = { questRewards = { 6187 } } } }

-- rows: written by tools/make_cover.py (81 rows: every pair of values of 56 settings); don't edit by hand
local ROWS = {
	{},
	{ chainRows = "all", chainBeads = "num", chainXP = true, mapSide = "left", mapChain = "far",
		swapMotion = "fade", swapSound = false, mapAreas = "both", xpDividers = "posts", xpShow = false,
		soundWindow = false, soundFocus = false, showSections = false, repMedal = true, autoChain = true,
		dimOthers = false, zoneFirst = false, zoneHold = false, texList = "coll", texChain = "book",
		texPlate = "book", texHeads = "line", texTitle = "coll", texPath = "coll", footList = "carve",
		footListFinish = "flat", footListShade = "dark", footListWebFinish = "raised", footListWebShade = "dark",
		footChain = "carve", footChainFinish = "flat", footChainShade = "dark", footChainWebFinish = "raised",
		footChainWebShade = "dark", sortGroups = "mine", sortQuests = "hard", sortReady = "bottom", scale = 80,
		listGap = 6, texListStrong = 10, texListDark = 0, texChainStrong = 10, texChainDark = 0,
		texPlateStrong = 10, texPlateDark = 0, texHeadsStrong = 10, texTitleStrong = 10, texTitleDark = 0,
		texPathStrong = 10, texPathDark = 0, footListStrong = 10, footChainStrong = 10, chooseStrong = 0,
		noQuestie = true, ideasOff = { "dropcap" } },
	{ chainLine = "where", chainRows = "open", mapSide = "left", mapChain = "tab", swapMotion = "instant",
		swapSound = false, mapAreas = "bz", soundWindow = false, soundFocus = false, showSections = false,
		dimOthers = false, zoneFirst = false, zoneHold = false, texList = "smooth", texChain = "smooth",
		texPlate = "smooth", texHeads = "line", texTitle = "now", footList = "curl", footListFinish = "raised",
		footListShade = "gold", footListWebFinish = "sunk", footListWebShade = "gold", footChain = "curl",
		footChainFinish = "raised", footChainShade = "gold", footChainWebFinish = "sunk",
		footChainWebShade = "gold", sortQuests = "hard", sortReady = "top", scale = 120, listGap = 6,
		texListStrong = 10, texListDark = 60, texChainDark = 60, texPlateDark = 60, texHeadsStrong = 100,
		texTitleDark = 60, texPathDark = 60, footListStrong = 100, chooseStrong = 300, ideasOff = { "dropcap" } },
	{ chainLine = "where", chainBeads = "num", chainXP = true, mapChain = "tab", swapMotion = "instant",
		mapAreas = "bz", xpDividers = "posts", xpShow = false, repMedal = true, autoChain = true, texChain = "book",
		texPlate = "smooth", texTitle = "now", texPath = "coll", footList = "fine", footListFinish = "flat",
		footListShade = "pale", footListWebFinish = "sunk", footListWebShade = "nat", footChain = "fine",
		footChainShade = "pale", footChainWebShade = "nat", sortGroups = "mine", sortReady = "top", scale = 120,
		texListDark = 60, texChainStrong = 10, texChainDark = 60, texPlateStrong = 10, texPlateDark = 60,
		texHeadsStrong = 100, texTitleStrong = 10, texTitleDark = 60, texPathStrong = 10, texPathDark = 0,
		footListStrong = 100, footChainStrong = 10, chooseStrong = 300, noQuestie = true },
	{ chainLine = "where", chainRows = "open", chainBeads = "num", chainXP = true, mapSide = "left",
		swapSound = false, xpDividers = "posts", xpShow = false, soundWindow = false, soundFocus = false,
		repMedal = true, autoChain = true, dimOthers = false, zoneFirst = false, zoneHold = false,
		texList = "smooth", texPath = "coll", footList = "leaf", footListFinish = "raised", footListShade = "pale",
		footListWebShade = "gold", footChain = "leaf", footChainFinish = "raised", footChainShade = "pale",
		footChainWebFinish = "sunk", footChainWebShade = "nat", sortGroups = "mine", sortQuests = "hard",
		listGap = 6, texListStrong = 10, texChainStrong = 10, texPlateStrong = 10, texTitleStrong = 10,
		texPathStrong = 10, texPathDark = 60, footChainStrong = 10, noQuestie = true, ideasOff = { "dropcap" } },
	{ chainLine = "where", chainRows = "open", chainXP = true, mapChain = "far", swapMotion = "fade",
		mapAreas = "both", texList = "coll", texChain = "smooth", texPlate = "book", texTitle = "coll",
		footList = "none", footListFinish = "raised", footListShade = "gold", footListWebFinish = "raised",
		footListWebShade = "nat", footChain = "roll", footChainFinish = "flat", footChainShade = "dark",
		footChainWebFinish = "raised", footChainWebShade = "dark", sortReady = "bottom", scale = 80,
		texListDark = 0, texChainDark = 0, texPlateDark = 0, texHeadsStrong = 10, texTitleDark = 0,
		texPathDark = 60, footListStrong = 10, chooseStrong = 0 },
	{ chainRows = "all", swapSound = false, mapAreas = "both", xpDividers = "posts", xpShow = false,
		showSections = false, repMedal = true, zoneHold = false, texList = "smooth", texChain = "book",
		texPlate = "book", texHeads = "line", texTitle = "coll", texPath = "coll", footList = "scroll",
		footListWebFinish = "sunk", footChain = "scroll", footChainFinish = "raised", footChainShade = "gold",
		footChainWebFinish = "sunk", footChainWebShade = "gold", scale = 80, texListStrong = 10, texListDark = 0,
		texChainStrong = 10, texChainDark = 0, texPlateStrong = 10, texHeadsStrong = 100, texTitleStrong = 10,
		texTitleDark = 60, texPathStrong = 10, footListStrong = 10, footChainStrong = 10, chooseStrong = 0 },
	{ chainRows = "all", chainBeads = "num", mapSide = "left", mapChain = "tab", swapMotion = "instant",
		mapAreas = "bz", xpDividers = "posts", soundFocus = false, showSections = false, autoChain = true,
		dimOthers = false, zoneFirst = false, texChain = "smooth", texHeads = "line", texTitle = "now",
		texPath = "coll", footList = "web", footListShade = "dark", footListWebFinish = "raised",
		footListWebShade = "dark", footChain = "web", sortGroups = "mine", sortQuests = "hard", sortReady = "top",
		scale = 80, listGap = 6, texPlateDark = 0, texHeadsStrong = 10, texTitleDark = 0, footListStrong = 100,
		noQuestie = true, ideasOff = { "dropcap" } },
	{ chainRows = "all", mapSide = "left", swapMotion = "fade", soundWindow = false, showSections = false,
		texList = "coll", texPlate = "smooth", texHeads = "line", footList = "leaf", footListFinish = "flat",
		footListShade = "dark", footListWebFinish = "raised", footListWebShade = "dark", footChain = "leaf",
		footChainFinish = "flat", footChainShade = "pale", footChainWebFinish = "raised", footChainWebShade = "nat",
		sortReady = "bottom", scale = 120, texListDark = 60, texChainDark = 60, texPlateStrong = 10,
		texPathDark = 0, footChainStrong = 10, chooseStrong = 300 },
	{ chainLine = "where", chainBeads = "num", chainXP = true, mapChain = "far", swapMotion = "fade",
		mapAreas = "bz", xpShow = false, soundWindow = false, soundFocus = false, repMedal = true, autoChain = true,
		dimOthers = false, zoneFirst = false, texList = "coll", texChain = "smooth", texPlate = "smooth",
		footList = "scroll", footListShade = "gold", footChain = "scroll", footChainFinish = "flat",
		footChainShade = "gold", footChainWebFinish = "raised", footChainWebShade = "gold", sortGroups = "mine",
		sortQuests = "hard", sortReady = "bottom", texChainStrong = 10, texPlateDark = 60, texHeadsStrong = 10,
		texTitleDark = 0, texPathStrong = 10, texPathDark = 0, noQuestie = true, ideasOff = { "dropcap" } },
	{ chainRows = "open", chainBeads = "num", mapSide = "left", mapChain = "far", swapMotion = "fade",
		swapSound = false, mapAreas = "both", soundWindow = false, showSections = false, dimOthers = false,
		zoneHold = false, texPlate = "book", texHeads = "line", texTitle = "coll", footList = "fine",
		footListFinish = "flat", footListShade = "pale", footListWebShade = "gold", footChain = "fine",
		sortReady = "top", listGap = 6, texListStrong = 10, texListDark = 0, texChainStrong = 10, texChainDark = 0,
		texPlateDark = 60, texTitleStrong = 10, footListStrong = 100, chooseStrong = 0, ideasOff = { "dropcap" } },
	{ chainLine = "where", chainBeads = "num", chainXP = true, mapSide = "left", mapChain = "far",
		swapSound = false, xpDividers = "posts", xpShow = false, soundWindow = false, soundFocus = false,
		showSections = false, autoChain = true, dimOthers = false, zoneFirst = false, zoneHold = false,
		texList = "coll", texChain = "book", texHeads = "line", texTitle = "now", footListWebShade = "nat",
		footChain = "roll", footChainFinish = "flat", footChainWebFinish = "sunk", footChainWebShade = "dark",
		sortGroups = "mine", sortQuests = "hard", scale = 120, listGap = 6, texListStrong = 10, texListDark = 60,
		texChainStrong = 10, texChainDark = 60, texPlateStrong = 10, texPlateDark = 0, texHeadsStrong = 100,
		texTitleStrong = 10, texTitleDark = 0, texPathStrong = 10, footListStrong = 10, footChainStrong = 10,
		chooseStrong = 300, noQuestie = true, ideasOff = { "dropcap" } },
	{ chainLine = "where", chainXP = true, mapChain = "tab", swapMotion = "instant", swapSound = false,
		xpShow = false, soundWindow = false, soundFocus = false, repMedal = true, texList = "smooth",
		texChain = "book", footList = "web", footListFinish = "raised", footListShade = "dark",
		footListWebFinish = "sunk", footListWebShade = "gold", footChain = "web", footChainFinish = "flat",
		footChainShade = "dark", footChainWebFinish = "raised", sortGroups = "mine", sortReady = "bottom",
		texListDark = 0, texChainDark = 0, texPlateDark = 0, texHeadsStrong = 100, texTitleStrong = 10,
		texTitleDark = 60, texPathDark = 0, footChainStrong = 10, chooseStrong = 0 },
	{ chainBeads = "num", xpDividers = "posts", repMedal = true, autoChain = true, texChain = "book",
		texPlate = "book", texTitle = "coll", texPath = "coll", footList = "curl", footListFinish = "flat",
		footListShade = "gold", footListWebFinish = "raised", footListWebShade = "dark", footChain = "curl",
		footChainFinish = "raised", footChainShade = "dark", footChainWebShade = "dark", sortGroups = "mine",
		sortQuests = "hard", scale = 80, listGap = 6, texPlateStrong = 10, texPlateDark = 60, texHeadsStrong = 10,
		texTitleStrong = 10, texPathStrong = 10, texPathDark = 60, footListStrong = 10, footChainStrong = 10,
		chooseStrong = 300, noQuestie = true },
	{ chainLine = "where", chainRows = "open", swapMotion = "instant", mapAreas = "bz", autoChain = true,
		zoneFirst = false, texList = "coll", texPlate = "book", texTitle = "now", footList = "carve",
		footListShade = "pale", footListWebFinish = "sunk", footChain = "carve", footChainShade = "dark",
		footChainWebFinish = "sunk", footChainWebShade = "dark", sortReady = "top", texListDark = 60,
		texChainDark = 60, texTitleDark = 60, texPathDark = 60, footListStrong = 10 },
	{ chainBeads = "num", mapSide = "left", mapChain = "tab", swapMotion = "fade", mapAreas = "both",
		xpDividers = "posts", xpShow = false, soundWindow = false, soundFocus = false, showSections = false,
		repMedal = true, autoChain = true, dimOthers = false, zoneFirst = false, zoneHold = false,
		texList = "smooth", texPlate = "smooth", texHeads = "line", texTitle = "now", texPath = "coll",
		footList = "none", footListFinish = "raised", footListWebFinish = "raised", footChainShade = "pale",
		footChainWebFinish = "raised", footChainWebShade = "nat", sortGroups = "mine", sortQuests = "hard",
		sortReady = "bottom", scale = 120, listGap = 6, texListStrong = 10, texListDark = 0, texChainStrong = 10,
		texChainDark = 60, texPlateStrong = 10, texPlateDark = 60, texHeadsStrong = 10, texTitleStrong = 10,
		texTitleDark = 60, texPathStrong = 10, footListStrong = 100, footChainStrong = 10, chooseStrong = 300,
		noQuestie = true, ideasOff = { "dropcap" } },
	{ chainLine = "where", chainRows = "all", soundFocus = false, dimOthers = false, zoneFirst = false,
		texList = "smooth", texChain = "smooth", texPath = "coll", footList = "fine", footListFinish = "flat",
		footListShade = "dark", footListWebFinish = "raised", footListWebShade = "nat", footChain = "fine",
		footChainFinish = "raised", footChainShade = "gold", footChainWebFinish = "raised",
		footChainWebShade = "dark", sortQuests = "hard", scale = 80, texListStrong = 10, texPlateStrong = 10,
		texTitleDark = 0, texPathDark = 60, footListStrong = 100, footChainStrong = 10, noQuestie = true },
	{ chainRows = "open", mapChain = "tab", swapMotion = "instant", mapAreas = "both", zoneHold = false,
		texList = "coll", texPlate = "smooth", texHeads = "line", texTitle = "coll", footList = "web",
		footListFinish = "flat", footListWebShade = "nat", footChain = "web", footChainFinish = "raised",
		footChainShade = "dark", footChainWebFinish = "sunk", footChainWebShade = "gold", scale = 120,
		texListStrong = 10, texListDark = 60, texChainStrong = 10, texPlateStrong = 10, texPlateDark = 0,
		texPathStrong = 10, texPathDark = 0, footListStrong = 10, chooseStrong = 0 },
	{ chainRows = "all", chainXP = true, mapChain = "far", swapMotion = "fade", mapAreas = "both", xpShow = false,
		texTitle = "coll", footList = "curl", footListShade = "pale", footListWebShade = "gold", footChain = "curl",
		footChainFinish = "flat", footChainShade = "pale", footChainWebFinish = "raised", footChainWebShade = "nat",
		sortReady = "bottom", scale = 80, texListDark = 60, texChainStrong = 10, texChainDark = 0,
		texHeadsStrong = 10, texTitleDark = 0 },
	{ chainLine = "where", chainRows = "all", mapChain = "tab", mapAreas = "bz", showSections = false,
		repMedal = true, texList = "smooth", texChain = "smooth", texPlate = "smooth", texTitle = "now",
		footListFinish = "raised", footListShade = "gold", footListWebFinish = "sunk", footListWebShade = "dark",
		footChain = "carve", footChainFinish = "raised", sortReady = "bottom", scale = 120, texChainDark = 0,
		texPlateStrong = 10, texHeadsStrong = 100, texTitleStrong = 10, texPathStrong = 10, texPathDark = 0,
		chooseStrong = 0 },
	{ mapChain = "far", swapMotion = "instant", mapAreas = "bz", zoneHold = false, texChain = "book",
		texPlate = "book", texTitle = "coll", footList = "leaf", footListWebFinish = "sunk", footChain = "leaf",
		footChainShade = "gold", footChainWebShade = "gold", sortReady = "top", scale = 80, texListDark = 0,
		texChainDark = 60, texPlateDark = 0, texHeadsStrong = 10, texTitleDark = 0, chooseStrong = 0,
		ideasOff = { "dropcap" } },
	{ chainRows = "open", mapSide = "left", mapChain = "tab", swapMotion = "instant", texTitle = "now",
		footList = "scroll", footListFinish = "flat", footListShade = "pale", footListWebFinish = "raised",
		footListWebShade = "dark", footChain = "scroll", footChainFinish = "flat", footChainShade = "gold",
		sortReady = "top", scale = 120, listGap = 6, texListDark = 60, texChainDark = 60, texPlateDark = 0,
		texPathDark = 60, footListStrong = 100, chooseStrong = 300 },
	{ chainRows = "all", swapMotion = "fade", swapSound = false, mapAreas = "bz", repMedal = true,
		footList = "none", footListFinish = "flat", footListShade = "dark", footListWebFinish = "sunk",
		footListWebShade = "dark", footChain = "roll", footChainFinish = "raised", footChainShade = "gold",
		footChainWebFinish = "sunk", footChainWebShade = "gold", texHeadsStrong = 100, texTitleDark = 60,
		texPathDark = 0 },
	{ chainLine = "where", chainRows = "open", chainXP = true, mapChain = "far", swapSound = false, mapAreas = "bz",
		texList = "coll", texChain = "smooth", texPlate = "book", footList = "carve", footListFinish = "flat",
		footListShade = "dark", footChainFinish = "raised", footChainShade = "pale", footChainWebFinish = "raised",
		footChainWebShade = "nat", sortReady = "top", scale = 80, texListDark = 60, texChainDark = 0,
		texPlateDark = 0, texHeadsStrong = 100, texTitleDark = 60, texPathDark = 0, footListStrong = 10,
		chooseStrong = 0 },
	{ mapChain = "tab", footList = "carve", footListFinish = "raised", footListShade = "gold",
		footListWebFinish = "raised", footListWebShade = "gold", footChain = "carve", footChainWebShade = "gold",
		scale = 120, texPlateDark = 60, footListStrong = 100, chooseStrong = 300 },
	{ mapAreas = "both", texList = "coll", texChain = "book", footList = "curl", footListWebFinish = "raised",
		footListWebShade = "nat", footChain = "curl", footChainWebFinish = "sunk", texListDark = 0,
		texPlateDark = 0, texTitleDark = 60, texPathDark = 0, chooseStrong = 0 },
	{ chainRows = "open", mapChain = "tab", swapMotion = "fade", mapAreas = "both", texChain = "book",
		texPlate = "book", texTitle = "coll", texPath = "coll", footListFinish = "flat", footListShade = "dark",
		footListWebFinish = "raised", footListWebShade = "gold", footChain = "leaf", footChainWebFinish = "raised",
		footChainWebShade = "nat", sortReady = "top", scale = 80, texListDark = 0, texChainDark = 0,
		texPlateDark = 60, texHeadsStrong = 100, texTitleDark = 60, texPathDark = 60, footListStrong = 100 },
	{ mapChain = "tab", swapMotion = "instant", texList = "smooth", texChain = "book", texPlate = "smooth",
		texPath = "coll", footList = "none", footListShade = "pale", footListWebShade = "gold", footChain = "roll",
		footChainShade = "dark", footChainWebShade = "dark", sortReady = "top", scale = 80, texListDark = 60,
		texPlateDark = 60, footListStrong = 100 },
	{ chainRows = "all", swapMotion = "instant", mapAreas = "both", texList = "coll", texChain = "book",
		texTitle = "coll", footList = "fine", footListWebShade = "dark", footChainFinish = "flat",
		footChainShade = "dark", footChainWebFinish = "sunk", footChainWebShade = "dark", sortReady = "bottom",
		scale = 120, texChainDark = 60, texHeadsStrong = 10, texTitleDark = 0, texPathDark = 60 },
	{ chainRows = "all", texList = "coll", texPlate = "book", footList = "web", footListShade = "gold",
		footChain = "web", footChainShade = "pale", footChainWebShade = "dark", texChainDark = 60,
		texPlateDark = 60, texPathDark = 60, chooseStrong = 300 },
	{ mapChain = "tab", mapAreas = "both", texList = "coll", texChain = "smooth", texTitle = "now",
		footList = "leaf", footListShade = "gold", footChain = "fine", footChainFinish = "flat",
		footChainShade = "dark", footChainWebFinish = "sunk", sortReady = "bottom", texChainDark = 0,
		texPlateDark = 0, texHeadsStrong = 10, texTitleDark = 60, footListStrong = 10 },
	{ mapChain = "far", swapMotion = "fade", texList = "coll", texChain = "smooth", footList = "web",
		footListWebShade = "gold", footChain = "carve", footChainShade = "gold", footChainWebShade = "nat" },
	{ mapChain = "far", swapMotion = "fade", texList = "smooth", footList = "scroll", footListFinish = "raised",
		footListShade = "dark", footListWebShade = "gold", footChain = "web", footChainShade = "dark",
		footChainWebShade = "nat", footListStrong = 10 },
	{ texList = "coll", footList = "leaf", footListFinish = "raised", footListShade = "dark",
		footListWebShade = "nat", footChain = "scroll", footChainWebShade = "dark", texPlateDark = 60,
		texHeadsStrong = 100, footListStrong = 100 },
	{ texList = "smooth", texChain = "smooth", texPlate = "smooth", texTitle = "now", footList = "carve",
		footListWebShade = "nat", footChain = "leaf", footChainShade = "dark" },
	{ swapMotion = "instant", footListFinish = "raised", footListWebShade = "dark", footChain = "fine",
		footChainShade = "pale", footChainWebShade = "gold", texHeadsStrong = 10 },
	{ footList = "fine", footListFinish = "raised", footListShade = "gold", footListWebFinish = "sunk",
		footChainShade = "gold", footChainWebShade = "gold", texPlateDark = 0, footListStrong = 10 },
	{ footList = "curl", footListShade = "dark", footChain = "roll", footChainShade = "pale" },
	{ texChain = "smooth", footListShade = "pale", footChain = "web", footChainShade = "gold",
		footChainWebShade = "gold" },
	{ footList = "scroll", footListShade = "gold", footListWebShade = "nat", footChain = "leaf",
		footChainWebShade = "dark", footListStrong = 10 },
	{ footList = "none", footListShade = "dark", footChain = "curl", texChainDark = 0, chooseStrong = 300 },
	{ footList = "web", footListShade = "gold", footListWebShade = "gold", footChain = "scroll",
		footChainShade = "dark", footChainWebShade = "nat" },
	{ footList = "web", footListShade = "pale", footListWebShade = "gold" },
	{ footList = "scroll", footListWebShade = "nat", footChain = "carve", footChainShade = "pale" },
	{ texPlate = "book", footList = "curl", footListWebShade = "nat", scale = 120 },
	{ footList = "carve", footChain = "roll", footChainShade = "gold", footChainWebShade = "nat" },
	{ footChain = "curl", footChainShade = "dark" },
	{ footChain = "scroll", footChainShade = "pale" },
	{ footList = "carve", footChain = "curl" },
	{ footList = "carve", footChain = "fine" },
	{ footList = "carve", footChain = "scroll" },
	{ footList = "carve", footChain = "web" },
	{ footList = "curl", footChain = "carve" },
	{ footList = "curl", footChain = "fine" },
	{ footList = "curl", footChain = "leaf" },
	{ footList = "curl", footChain = "scroll" },
	{ footList = "curl", footChain = "web" },
	{ footList = "fine", footChain = "carve" },
	{ footList = "fine", footChain = "curl" },
	{ footList = "fine", footChain = "leaf" },
	{ footList = "fine", footChain = "roll" },
	{ footList = "fine", footChain = "scroll" },
	{ footList = "fine", footChain = "web" },
	{ footList = "leaf" },
	{ footList = "leaf", footChain = "carve" },
	{ footList = "leaf", footChain = "curl" },
	{ footList = "leaf", footChain = "roll" },
	{ footList = "leaf", footChain = "web" },
	{ footList = "none", footChain = "carve" },
	{ footList = "none", footChain = "fine" },
	{ footList = "none", footChain = "leaf" },
	{ footList = "none", footChain = "scroll" },
	{ footList = "none", footChain = "web" },
	{ footList = "scroll" },
	{ footList = "scroll", footChain = "curl" },
	{ footList = "scroll", footChain = "fine" },
	{ footList = "scroll", footChain = "roll" },
	{ footList = "web", footChain = "curl" },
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
-- look by tests/test_colours.lua; the groups' own order is a list (tests/test_sort.lua).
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
		if fields[i] == "look" or fields[i] == "lookMix" or fields[i] == "sortMine" then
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
