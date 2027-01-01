-- Clean Quest Log: every name of the game's that the add-on reads, for /cql check (App/Check.lua). Written by tools/gamenames.py from the
-- compiled code: prereview fails while it isn't as the code has it.
local _, ns = ...

----------------------------------------
-- The globals first, then each table's
----------------------------------------
ns.GameNames = [[
ABANDON_QUEST_CONFIRM ABANDON_QUEST_CONFIRM_WITH_ITEMS ACCEPT CANCEL COMPLETE ClearOverrideBindings CreateColor CreateFrame
  DEFAULT_CHAT_FRAME DressUpLink GameTooltipTextLeft1 GameTooltipTextRight1 GameTooltip_Hide GameTooltip_ShowCompareItem
  GetBindingKey GetBuildInfo GetCVar GetCVarBool GetCursorPosition GetDifficultyColor GetInstanceInfo GetInventoryItemID
  GetMaxPlayerLevel GetMouseFoci GetNumQuestLogChoices GetNumQuestLogRewards GetNumSubgroupMembers GetPhysicalScreenSize
  GetQuestDifficultyColor GetQuestLink GetQuestLogChoiceInfo GetQuestLogItemLink GetQuestLogQuestText GetQuestLogRewardInfo
  GetQuestLogRewardMoney GetQuestLogRewardXP GetRealZoneText GetSubZoneText GetTime GetUIPanel GetUnitName GetZoneText HOME
  HandleModifiedItemClick HaveQuestRewardData HideUIPanel ITEM_QUALITY_COLORS InCombatLockdown IsInGroup IsInRaid IsModifiedClick
  IsModifierKeyDown IsMouseButtonDown IsShiftKeyDown MAP_AND_QUEST_LOG OBJECTIVES_WATCH_TOO_MANY PlaySound QuestScrollFrame
  RAID_CLASS_COLORS REPUTATION RegisterStateDriver SOUNDKIT STOP_SUPER_TRACK_QUEST SUPER_TRACK_QUEST SetCVar
  SetOverrideBindingClick SlashCmdList SmartNavigation SmartNavigation_MarkScrollFrameMaintainPreviousButtonOnScroll
  StaticPopup_Visible UIErrorsFrame UIParent UISpecialFrames UnitClass UnitExists UnitFactionGroup UnitGUID UnitIsVisible
  UnitLevel UnitName UnitRace UnitXP UnitXPMax WORLD WorldFrame date debugprofilestop debugstack geterrorhandler getmetatable
  hooksecurefunc issecretvalue issecurevariable
C_AddOns: GetAddOnMetadata IsAddOnLoaded
C_CurrencyInfo: GetCoinTextureString
C_GameRules: IsGameRuleActive
C_Item: GetItemIconByID GetItemInfo IsDressableItemByID
C_Map: GetAreaInfo GetBestMapForUnit GetFallbackWorldMapID GetMapArtID GetMapArtLayerTextures GetMapArtLayers GetMapChildrenInfo
  GetMapInfo MapHasArt OpenWorldMap
C_MapExplorationInfo: GetExploredMapTextures
C_PlayerInfo: CanUseItem GetContentDifficultyQuestForPlayer
C_QuestLog: AbandonQuest AddQuestWatch CanAbandonQuest GetAbandonQuest GetAbandonQuestItems GetInfo GetLogIndexForQuestID
  GetMaxNumQuestsCanAccept GetNumQuestLogEntries GetNumQuestWatches GetQuestIDForLogIndex GetQuestObjectives GetQuestTagInfo
  GetQuestWatchType GetQuestsOnMap GetSelectedQuest GetTitleForQuestID IsComplete IsFailed IsOnQuest IsPushableQuest
  IsQuestFlaggedCompleted IsUnitOnQuest ReadyForTurnIn RemoveQuestWatch RequestLoadQuestByID SetAbandonQuest SetSelectedQuest
C_Reputation: GetFactionDataByID
C_RestrictedActions: IsAddOnRestrictionActive
C_Spell: GetSpellName
C_SuperTrack: ClearAllSuperTracked GetSuperTrackedQuestID SetSuperTrackedQuestID
C_Texture: GetAtlasInfo
C_Timer: After NewTicker
C_TooltipInfo: GetQuestPartyProgress
ChatFrameUtil: GetActiveWindow InsertLink OpenChat
Constants.QuestWatchConsts: MAX_QUEST_WATCHES
Enum.AddOnRestrictionState: Activating Inactive
Enum.AddOnRestrictionType: Combat
Enum.GameRule: WorldMapDisabled
Enum.TooltipDataLineType: QuestObjective QuestPlayer
GameTooltip: SetItemByID SetQuestLogItem
GamepadMode.FrameControlsManager: shownFrames
InputIconTextureSetUtility: GetNormalActiveInputIconButtonTexture
InputUtil: IsGamepadUIEnabled
Item: CreateFromItemID
MenuUtil: CreateContextMenu
QuestUtil: CanRemoveQuestWatch ShareQuest
]]
