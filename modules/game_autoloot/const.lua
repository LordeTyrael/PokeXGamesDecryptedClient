-- chunkname: @/assets/modules/game_autoloot/const.klua

e_settings = {
	{
		default = true,
		key = "autoLoot",
		type = "checkbox",
		text = tr("Enable quick looting"),
		tooltip = tr("Loot will be retrieved from corpses upon trying to open them"),
		callback = function(v)
			if g_game.isOnline() then
				g_game.changeAutoLoot(v)
			end
		end
	}
}
ItemPreviewTimes = {
	fade = 500,
	fadeDuration = 2,
	timeToSendFirstFadePositionItem = 300,
	differenceBetweenFades = 800,
	display = 2000
}
SpecialLootState = {
	Waiting = 2,
	Opening = 1,
	None = 0,
	Closing = 3
}
SPECIAL_LOOT_POINT_SIZE = math.round(dpunittopixels("128sp"))
SPECIAL_LOOT_POKEBALL_SIZE = math.round(dpunittopixels("512sp"))
SPECIAL_LOOT_BACKGROUND_ITEM_WIDTH = math.round(dpunittopixels("86sp"))
SPECIAL_LOOT_BACKGROUND_ITEM_HEIGHT = math.round(dpunittopixels("99sp"))
SPECIAL_LOOT_DELAY_TO_NEXT_ITEMS = 0
SPECIAL_LOOT_MAX_PANEL_REWARDS = 6
