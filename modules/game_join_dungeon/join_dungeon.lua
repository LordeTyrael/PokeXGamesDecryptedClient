-- chunkname: @/assets/modules/game_join_dungeon/join_dungeon.klua

e_mainWindow = nil

local p_rankingRewards, p_currentDungeonId
local p_currentDifficulty = 1

s_difficultyByDungeonId = {}
s_difficultyByCharacterDungeonId = {}
s_activeCameraInDungeon = false
p_rankings = {}
p_currentDifficultiesPanel = {}

function init()
	e_styler = g_styler:fork("join_dungeon")

	g_game.handleExtended(Opcode, onReceiveOpCode)

	e_mainWindow = e_styler:createWidget("JoinDungeonMainWindow", g_gameRootPanel)

	e_styler:import("ranking")

	e_rankingWindow = e_styler:createWidget("RankingMainWindow", g_gameRootPanel)

	e_styler:import("generic_join_dungeon")

	e_genericWindow = e_styler:createWidget("GenericJoinDungeonWindow", g_gameRootPanel)
	e_rankingRewardsWindow = e_styler:createWidget("RankingRewardsMainWindow", g_gameRootPanel)
	e_difficultiesRadioGroup = UIRadioGroup.create()
	e_mouseTrackerGuarder = guarder.new()
	e_guarder = guarder.new(e_mainWindow, e_rankingWindow, e_difficultiesRadioGroup, e_rankingRewardsWindow)

	e_guarder:connect(LocalPlayer, "onPositionChange", onEscape)
	e_guarder:connect(LocalPlayer, "onEnergiesChange", onEnergiesChange)
	e_guarder:connect(g_game, "onGameEnd", clearInterface)
	e_guarder:connect(e_difficultiesRadioGroup, "onSelectionChange", onChangeGenericDifficulty)
	connect(e_dungeonTabBar, "onSelectionChange", onChangeDifficulty)
	connect(e_rankingTabBar, "onSelectionChange", onChangeRanking)
	e_mainWindow:bindKeyDown("Ctrl+Tab", function()
		e_dungeonTabBar:selectNextTab(true)
	end)
	e_mainWindow:bindKeyDown("Ctrl+Shift+Tab", function()
		e_dungeonTabBar:selectPrevTab(true)
	end)
	e_dungeonTabBar:setNavigation(e_previousDifficultyButton, e_nextDifficultyButton)
	e_rankingWindow:bindKeyDown("Ctrl+Tab", function()
		e_rankingTabBar:selectNextTab(true)
	end)
	e_rankingWindow:bindKeyDown("Ctrl+Shift+Tab", function()
		e_rankingTabBar:selectPrevTab(true)
	end)

	s_difficultyByDungeonId = g_settings.getTable("dungeon-difficulty-selected") or {}
	s_difficultyByCharacterDungeonId = g_settings.getTable("dungeon-character-difficulty-selected") or {}
	s_activeCameraInDungeon = g_settings.getBoolean("dungeon-open-camera") or false

	loadRankingInterface()
	DuelInterface.init()
	DungeonInfos.init()
end

function terminate()
	g_game.unhandleExtended(Opcode, onReceiveOpCode)
	e_guarder:destroy()
	e_mouseTrackerGuarder:destroy()
	g_settings.set("dungeon-difficulty-selected", s_difficultyByDungeonId)
	g_settings.set("dungeon-character-difficulty-selected", s_difficultyByCharacterDungeonId)
	g_settings.set("dungeon-open-camera", s_activeCameraInDungeon)
	DuelInterface.terminate()
	DungeonInfos.terminate()
end

function clearInterface()
	onEscape()

	p_rankings = {}
end

function onEscape()
	close()
	DuelInterface.onEscape()
end

function open(generic)
	if generic then
		e_genericWindow:raiseActivate()
	else
		e_mainWindow:raiseActivate()
	end
end

function closeRankingWindow()
	e_rankingWindow:hide()
	e_mouseTrackerGuarder:releaseAll()
	e_rankingRewardsWindow:hide()

	p_rankingRewards = nil
end

function closeMainWindow()
	if p_currentDungeonId and p_currentDifficulty then
		s_difficultyByDungeonId[p_currentDungeonId] = p_currentDifficulty

		local currentCharacter = g_game.getCharacterName()

		if not s_difficultyByCharacterDungeonId[currentCharacter] then
			s_difficultyByCharacterDungeonId[currentCharacter] = {}
		end

		s_difficultyByCharacterDungeonId[currentCharacter][p_currentDungeonId] = p_currentDifficulty
	end

	e_mainWindow:hide()
	e_genericWindow:hide()
	e_mouseTrackerGuarder:releaseAll()
end

function close()
	closeMainWindow()
	closeRankingWindow()

	p_currentDungeonId = nil
	p_currentDifficulty = nil
end

function onEnter()
	onClickJoin()
end

function onChangeDifficulty(tabBar, focused)
	p_currentDifficulty = focused and focused.difficultyId

	if not p_currentDifficulty then
		p_currentDifficulty = tabBar:getCurrentTab() and tabBar:getCurrentTab():getId() or 1
	end
end

function onClickJoin()
	local difficulty = p_currentDifficulty
	local openCamera = e_openCameraSwitch:isVisible() and e_openCameraSwitch:isOn()

	g_game.sendExtended(Opcode, "start-dungeon", {
		dungeonId = p_currentDungeonId,
		difficulty = tonumber(difficulty),
		openCamera = openCamera
	})
	close()
end

function onReceiveOpCode(params)
	if params.action == "interface" then
		if params.dungeonImage then
			_showInterface(params)
		else
			_showGenericInterface(params)
		end
	elseif params.action == "ranking-rewards" then
		_onReceiveRankingRewards(params.rankingRewards, params.finalTime, params.availableRankings)
	elseif params.action == "ranking" then
		local dungeonId = params.dungeonId
		local difficulty = params.difficulty
		local difficultyName = params.difficultyName:ucnonspaces()
		local completedTimeRankingInfo = params.completedTimeRanking
		local weeklyTimeRankingInfo = params.weeklyTimeRanking
		local pokemonRankingInfo = params.pokemonRanking

		if not p_rankings[dungeonId] then
			p_rankings[dungeonId] = {}
		end

		if not p_rankings[dungeonId][difficulty] then
			p_rankings[dungeonId][difficulty] = {
				name = difficultyName,
				ranking = {}
			}
		end

		if completedTimeRankingInfo then
			p_rankings[dungeonId][difficulty].ranking.completedTimeRanking = completedTimeRankingInfo
		end

		if weeklyTimeRankingInfo then
			p_rankings[dungeonId][difficulty].ranking.weeklyTimeRanking = weeklyTimeRankingInfo
		end

		if pokemonRankingInfo then
			p_rankings[dungeonId][difficulty].ranking.pokemonRanking = pokemonRankingInfo
		end

		if params.finishSend then
			onFinishReceiveRanking(dungeonId)
		end
	elseif params.action == "npc-duel-interface" then
		DuelInterface.showInterface(params)
	elseif params.action == "dungeon-infos-interface" then
		DungeonInfos.showInterface(params)
	elseif params.action == "dungeon-infos" then
		DungeonInfos.parseDungeonInformation(params)
	end
end

function _showInterface(params)
	if e_mainWindow:isVisible() or e_rankingWindow:isVisible() then
		return
	end

	local image = params.dungeonImage or "default"
	local dungeonButton = params.dungeonButton or "default"

	p_currentDungeonId = params.dungeonId

	e_dungeonImage:setImageSource("images/" .. image)
	e_dungeonName:setText(params.dungeonName)

	local staticPath = string.format("images/buttons/%s-static", dungeonButton)

	e_dungeonButton:setImageSource(staticPath)

	local glowPath = string.format("images/buttons/%s-glow", dungeonButton)

	e_dungeonButtonGlow:setImageSource(glowPath)
	e_dungeonName:setText(params.dungeonName)

	local previousSelectedDifficulty = s_difficultyByDungeonId[p_currentDungeonId]
	local characterDifficulties = s_difficultyByCharacterDungeonId[g_game.getCharacterName()]

	if characterDifficulties and characterDifficulties[p_currentDungeonId] then
		previousSelectedDifficulty = characterDifficulties[p_currentDungeonId]
	end

	local playerLevel = params.playerLevel
	local minPlayers, maxPlayers = params.minPlayersAmount, params.maxPlayersAmount
	local playersAmount = params.playersAmount
	local canClaimReward = params.canClaimReward
	local energies = params.energies
	local limitedBonusRewardType = params.limitedBonusRewardType
	local availableLimitedBonusRewardAmount = params.availableLimitedBonusRewardAmount
	local completeType = params.completeType

	e_dungeonTabBar:destroyTabs()

	p_currentDifficultiesPanel = {}

	for i, difficulty in ipairs(params.difficulties) do
		local name = difficulty.name
		local difficultyWidget = e_dungeonTabBar:addTab(name, nil, nil, difficulty.id)

		difficultyWidget.difficultyId = difficulty.id

		local playersAmountToRemoveEntranceItem = params.playersAmountToRemoveEntranceItem
		local panel = e_dungeonTabBar:getTabPanel(difficultyWidget)

		table.insert(p_currentDifficultiesPanel, panel)
		_parseRewards(panel, difficulty.rewards, canClaimReward, difficulty.limitedBonusRewards, limitedBonusRewardType, availableLimitedBonusRewardAmount, completeType)
		setEntranceItem(panel, difficulty.entranceItem, playersAmountToRemoveEntranceItem)
		_setDungeonZoneInfos(panel, params.dungeonInformation, difficulty.heldsEnhanced, difficulty.difficultyInfos)
		setPlayersAmount(panel, playersAmount, minPlayers, maxPlayers)
		_populateLevelBar(panel, playerLevel, difficulty.levelRange, difficulty.levelCap)

		if difficulty.energyEntrance then
			panel.energyEntrance = difficulty.energyEntrance

			setEnergy(panel)
		end

		panel:child("graphButton"):setVisible(difficulty.showRankingButton)
	end

	if previousSelectedDifficulty then
		e_dungeonTabBar:selectTab(tostring(previousSelectedDifficulty))
	end

	e_openCameraSwitch:setVisible(not params.hideCamera)
	e_openCameraSwitch:setOn(s_activeCameraInDungeon)
	open()
end

function _parseRewards(panel, rewards, canClaimReward, limitedBonusRewards, limitedBonusRewardType, availableLimitedBonusRewardAmount, completeType)
	local rewardAmount = panel:child("rewardAmount")

	rewardAmount:setVisible(completeType)

	if completeType then
		local texts = RewardTextsByType[completeType.type]

		if texts then
			rewardAmount:setText(string.format(rewardAmount.baseText, completeType.rewardTimes, texts.text))
			rewardAmount:setTooltip(string.format(texts.tooltip, completeType.rewardTimes))
		end
	end

	if not rewards then
		return
	end

	local claimedReward = panel:rchild("claimedReward")

	claimedReward:setVisible(not canClaimReward)
	setRewards(panel:child("rewardsItemPanel"), rewards)

	if limitedBonusRewards then
		setRewards(panel:child("rewardsItemPanel"), limitedBonusRewards, limitedBonusRewardType, availableLimitedBonusRewardAmount)
	end
end

function setRewards(panel, rewards, limitedBonusRewardType, availableLimitedBonusRewardAmount)
	if rewards.exp then
		local itemImage = panel:child("reward-exp")

		if itemImage then
			if availableLimitedBonusRewardAmount and availableLimitedBonusRewardAmount > 0 then
				itemImage.exp = (itemImage.exp or 0) + rewards.exp
			end
		else
			itemImage = e_styler:createWidget("ItemWidget", panel, "reward-exp")

			itemImage:setImageSource("/assets/images_ui/game/exp")

			itemImage.exp = rewards.exp
		end

		local tooltip = tr(itemImage.exp) .. " XP"

		_setItemTooltipAndLimitedRewards(itemImage, tooltip, limitedBonusRewardType, availableLimitedBonusRewardAmount)
	end

	if rewards.overMaxLevelExp then
		local itemImage = panel:child("reward-improvedexp")

		if itemImage then
			if availableLimitedBonusRewardAmount and availableLimitedBonusRewardAmount > 0 then
				itemImage.overMaxLevelExp = (itemImage.overMaxLevelExp or 0) + rewards.overMaxLevelExp
			end
		else
			itemImage = e_styler:createWidget("ItemWidget", panel, "reward-improvedexp")

			itemImage:setImageSource("/assets/images_ui/game/expimproved")

			itemImage.overMaxLevelExp = rewards.overMaxLevelExp
		end

		local tooltip = string.format("%s %s\n%s", tr(itemImage.overMaxLevelExp), "Improved XP", tr("Available for players above level %s who have extra maximum level unlocked. (Lower levels receive the standard XP.)", MAX_DEFAULT_LEVEL))

		_setItemTooltipAndLimitedRewards(itemImage, tooltip, limitedBonusRewardType, availableLimitedBonusRewardAmount)
	end

	if rewards.NWExp then
		local itemImage = panel:child("reward-nwexp")

		if itemImage then
			if availableLimitedBonusRewardAmount and availableLimitedBonusRewardAmount > 0 then
				itemImage.NWExp = (itemImage.NWExp or 0) + rewards.NWExp
			end
		else
			itemImage = e_styler:createWidget("ItemWidget", panel, "reward-nwexp")

			itemImage:setImageSource("/assets/images_ui/game/expnw")

			itemImage.NWExp = rewards.NWExp
		end

		local tooltip = tr(itemImage.NWExp) .. " NW XP"

		_setItemTooltipAndLimitedRewards(itemImage, tooltip, limitedBonusRewardType, availableLimitedBonusRewardAmount)
	end

	if rewards.items then
		table.bubblesort(rewards.items, function(a, b)
			if a.rarity and b.rarity then
				return a.rarity > b.rarity
			else
				return a.rarity and not b.rarity
			end
		end)

		for item in values(rewards.items) do
			local rarity = 0

			if item.rarity then
				rarity = math.clamp(item.rarity, 1, 3)
			end

			local itemImage = panel:child("reward-" .. item.itemId)

			if not itemImage then
				itemImage = e_styler:createWidget("ItemWidget", panel, "reward-" .. item.itemId)

				itemImage:setItemId(item.itemId)

				local amount = item.amount
				local realItem = itemImage:getItem()

				if realItem:isStackable() and amount > 1 then
					itemImage:setItemCount(amount)
				elseif amount > 1 then
					itemImage:setOwnCount(amount)
				end

				if rarity > 0 then
					local particlesWidget = e_styler:createWidget("RewardItemParticles", itemImage)

					particlesWidget:applyStyle(OTMLNode.fromTable({
						effect = string.format("sparkles_%s_effect", RarityParticles[rarity])
					}))
				end

				itemImage:setChanged(rarity == 3)
			end

			local nameOnInterface = item.nameOnInterface or gameutil.formatItemName(item.itemName)
			local tooltip = string.format(itemImage.baseTooltip, nameOnInterface, RewardRarityNames[rarity + 1])

			_setItemTooltipAndLimitedRewards(itemImage, tooltip, limitedBonusRewardType, availableLimitedBonusRewardAmount)
		end
	end
end

function _setItemTooltipAndLimitedRewards(widget, tooltip, limitedBonusRewardType, availableLimitedBonusRewardAmount)
	if limitedBonusRewardType then
		local available = availableLimitedBonusRewardAmount > 0
		local limitedText = available and string.format(LimitedRewardTypeTexts[limitedBonusRewardType], availableLimitedBonusRewardAmount) or LimitedRewardTypeTextsDone[limitedBonusRewardType]

		tooltip = string.format(widget.limitedRewardBaseTooltip, tooltip, limitedText)

		widget:on()
		widget:setChecked(not available)
	end

	widget:setTooltip(tooltip)
end

function setEntranceItem(panel, entranceItem, playersAmountToRemoveEntranceItem, energyEntrance)
	local costItemLabel = panel:child("costTitle")
	local costItem = panel:child("costItem")
	local costInfo = panel:child("costInfo")

	costInfo:setVisible(playersAmountToRemoveEntranceItem)

	if playersAmountToRemoveEntranceItem then
		if playersAmountToRemoveEntranceItem > 1 then
			costInfo:setTooltip(tr("Entry cost will only be charged to %s players in the group.", playersAmountToRemoveEntranceItem))
		else
			costInfo:setTooltip(tr("Entry cost will only be charged to %s player in the group.", playersAmountToRemoveEntranceItem))
		end
	end

	local entranceItems = {}

	if entranceItem then
		table.insert(entranceItems, entranceItem)
	end

	if energyEntrance then
		table.insert(entranceItems, {
			itemId = EnergyItemIdByIdentifier[energyEntrance.energyIdentifier],
			itemName = tr("Energy"),
			amount = energyEntrance.energyRequired
		})
	end

	costItem:setVisible(not table.empty(entranceItems))
	costItemLabel:setVisible(not table.empty(entranceItems))

	for _, item in ipairs(entranceItems) do
		local itemImage = e_styler:createWidget("ItemWidget", costItem)

		itemImage:setTooltip(gameutil.formatItemName(item.itemName))
		itemImage:setItemId(item.itemId)
		itemImage:setItemCount(item.amount)
	end
end

function _setDungeonZoneInfos(panel, dungeonInformation, heldsEnhanced, difficultyInfos)
	local scrollPanel = panel:child("scrollPanelInfos")

	panel:child("dungeonInformation"):setVisible(not table.empty(dungeonInformation))

	local allInformation = {}

	if heldsEnhanced then
		for _, held in ipairs(heldsEnhanced) do
			table.insert(allInformation, {
				isBlocked = false,
				itemId = held.itemId,
				tooltipText = held.tooltip
			})
		end
	end

	if difficultyInfos then
		for _, info in ipairs(difficultyInfos) do
			table.insert(allInformation, info)
		end
	end

	for _, config in ipairs(dungeonInformation) do
		table.insert(allInformation, config)
	end

	for _, config in ipairs(allInformation) do
		local itemImage = e_styler:createWidget("DungeonInfoWidget", scrollPanel)

		if not config.isBlocked then
			itemImage:child("blockedIcon"):setChanged(true)
		end

		itemImage:child("itemImage"):setItemId(config.itemId)

		local tooltipText = config.tooltipText

		itemImage:child("itemImage"):setTooltip(tooltipText)
	end
end

function onEnergiesChange(localPlayer, energies)
	DungeonInfos.onEnergiesChange(localPlayer, energies)
	DuelInterface.onEnergiesChange(localPlayer, energies)

	if not e_mainWindow:isVisible() then
		return
	end

	for _, panel in ipairs(p_currentDifficultiesPanel) do
		local energyEntrance = panel.energyEntrance

		setEnergy(panel, true)
	end
end

function setEnergy(panel, isUpdate)
	local energyEntrance = panel.energyEntrance
	local energyPanel = panel:child("energyPanel")
	local energyLabel = panel:child("energyInfoLabel")

	if not isUpdate then
		energyPanel:destroyChildren()

		if energyEntrance then
			setEntranceItem(panel, nil, nil, energyEntrance)
		end

		energyLabel:setVisible(energyEntrance ~= nil)
	end

	if not energyEntrance then
		return
	end

	local energyConfig = g_localPlayer:getEnergy(energyEntrance.energyIdentifier)
	local playerEnergy = energyConfig.playerEnergy
	local maxEnergy = energyConfig.maxEnergy
	local bars = math.floor(playerEnergy / maxEnergy * 10)

	if not isUpdate then
		for energyCount = 1, 10 do
			local energyWidget = e_styler:createWidget("EnergyWidget", energyPanel)

			energyWidget:setIconColor(energyConfig.energyColor)
		end
	end

	_.each(energyPanel:getChildren(), function(i, row)
		row:setChecked(i > bars)
	end)

	local tooltip = getEnergyTooltip(energyConfig)

	energyPanel:setTooltip(tooltip)
	animateEnergy(panel:rchild("progressRect"), energyConfig, panel, playerEnergy == maxEnergy)
end

function getEnergyTooltip(energyConfig)
	local playerEnergy = energyConfig.playerEnergy
	local maxEnergy = energyConfig.maxEnergy
	local regenTime = energyConfig.regenTime
	local tooltip = tr("Energy: %d/%d", playerEnergy, maxEnergy)

	if playerEnergy < maxEnergy then
		local timeLeftToRegen = energyConfig.timeNextRegen and math.floor((energyConfig.timeNextRegen - g_clock.millis()) / 1000) or 0
		local formatTime = _formatTime(timeLeftToRegen)

		tooltip = tooltip .. string.format("\n\n%s", tr("Next energy regenerates in: %s", formatTime))

		local timeToMaxEnergy = timeLeftToRegen + regenTime * (maxEnergy - (playerEnergy + 1))
		local formatTimeMax = _formatTime(timeToMaxEnergy)

		tooltip = tooltip .. string.format("\n%s", tr("Time to max energy: %s", formatTimeMax))
	else
		tooltip = tooltip .. "\n"
	end

	tooltip = tooltip .. string.format("\n%s", tr("Energy regenerates every: %s", _formatTime(regenTime)))

	return tooltip
end

function animateEnergy(progressRect, energyConfig, panel, cancelTransitions)
	local timeLeftRegen = energyConfig.timeLeftRegen
	local playerEnergy = energyConfig.playerEnergy
	local maxEnergy = energyConfig.maxEnergy
	local totalDuration = energyConfig.regenTime

	progressRect:cancelTransitions()
	progressRect:uncheck()
	progressRect:setVisible(false)

	if cancelTransitions then
		return
	end

	progressRect:setPercent(0)

	if totalDuration then
		local percent = timeLeftRegen / totalDuration * 100

		percent = 100 - percent

		if percent > 0 then
			progressRect:setPercent(percent)
		end
	end

	local energyPanel = panel:child("energyPanel")
	local transition = progressRect:applyTransition("percent", 100, timeLeftRegen .. "s")

	transition:setValueCallback(function(progress, value)
		if not e_mainWindow:isVisible() and not e_rankingWindow:isVisible() and not e_duelMainWindow:isVisible() and not e_infosMainWindow:isVisible() then
			progressRect:cancelTransitions()

			return
		end

		value = math.floor(value)

		if value >= 100 then
			progress:setPercent(100)

			return
		end

		local tooltip = getEnergyTooltip(energyConfig)

		energyPanel:setTooltip(tooltip)
		progress:setPercent(value)
	end)
end

function setPlayersAmount(panel, playersAmount, minPlayers, maxPlayers)
	local playersAmountWidget = panel:child("playersAmount")

	if minPlayers or maxPlayers then
		playersAmountWidget:setText(tr("%s-%s Players", minPlayers or 1, maxPlayers or 12))
		playersAmountWidget:setChanged(true)
		playersAmountWidget:setChecked(true)
	elseif playersAmount > 1 then
		playersAmountWidget:setText(tr("%s Players", playersAmount))
		playersAmountWidget:setChanged(true)
		playersAmountWidget:setChecked(false)
	else
		playersAmountWidget:setText(tr("%s Player", playersAmount))
		playersAmountWidget:setChanged(false)
		playersAmountWidget:setChecked(false)
	end
end

function getHealthColorByPercent(percent)
	for healthStage in ivalues(HealthColorByPercent) do
		if not healthStage.percent or percent >= healthStage.percent then
			return healthStage.color
		end
	end
end

function getPercentByPlayerLevel(playerLevel, minLevel, levelCap)
	if playerLevel <= minLevel then
		return 100
	elseif levelCap <= playerLevel then
		return MinDifficultyPercent
	end

	local totalBar = levelCap - minLevel
	local playerBar = levelCap - playerLevel
	local percent = playerBar / totalBar
	local diff = 100 - MinDifficultyPercent

	return MinDifficultyPercent + percent * diff
end

function _populateLevelBar(panel, playerLevel, levelRange, levelCap)
	local levelBar = panel:child("levelBar")

	levelBar:setVisible(levelRange)
	panel:child("textBar"):setVisible(levelRange)

	if not levelRange then
		return
	end

	panel:child("minLevel"):setText(tr("Min. Level: %s", levelRange.min))

	local showRecommended = levelRange.rec and levelRange.rec > levelRange.min
	local recommendedLevel = panel:child("recommendedLevel")

	recommendedLevel:setVisible(showRecommended)
	recommendedLevel:setText(tr("Recommended: %s", levelRange.rec))

	local capLevel = panel:child("capLevel")

	capLevel:setText(tr("Cap: %s", levelCap))
	capLevel:setChanged(not showRecommended)
	capLevel:setVisible(levelCap ~= MAX_LEVEL)

	local percent = getPercentByPlayerLevel(playerLevel, levelRange.min, levelCap)
	local color = getHealthColorByPercent(percent)

	levelBar:child("overlay"):applyTransition("image-color", color, "0.2s cubic")
	levelBar:recursiveForwardTransitions()
	levelBar:setPercent(percent)
end

function onChangeCameraSwitch(self)
	local checked = not s_activeCameraInDungeon and true or false

	s_activeCameraInDungeon = checked

	e_openCameraSwitch:setOn(checked)
end

function loadRankingInterface()
	e_roleComboBox:addOption(tr("All Roles"), "all")

	for pokeRole, role in pairs(PokemonRoles) do
		e_roleComboBox:addOption(role.tooltip:ucnonspaces(), pokeRole)
	end

	updateRankingWorlds()
end

function updateRankingWorlds()
	e_serverComboBox:clearOptions()
	e_serverComboBox:addOption(tr("Global"), "all")

	for world in values(WORLDS) do
		e_serverComboBox:addOption(world:capitalize(), world)
	end
end

function onChangeRanking(self, focused)
	local isPokemonRanking = focused and focused.isPokemonRanking

	e_roleComboBox:setVisible(isPokemonRanking)
	e_serverComboBox:setVisible(not isPokemonRanking)

	local currentText = e_searchEditRanking:getText()

	onSearchInRanking(currentText)
end

function onClickGraph()
	requestRanking(nil, true)
	closeMainWindow()
end

function requestRanking(dungeonId, requestRankingRewards)
	g_game.sendExtended(Opcode, "request-ranking", {
		dungeonId = dungeonId or p_currentDungeonId,
		requestRewards = requestRankingRewards
	})
end

function onClickToReturnInterface()
	closeRankingWindow()
	open()
end

function _onReceiveRankingRewards(rankingRewards, finalTime, availableRankings)
	p_rankingRewards = rankingRewards

	e_lastUpdate:setVisible(finalTime)

	if finalTime then
		local newEndTime = tr("Season ends in %s.", gameutil.convertTime(finalTime))

		e_lastUpdate:setTooltip(newEndTime)

		local timerEvent

		timerEvent = e_guarder:cycleEvent(function()
			if not e_mainWindow:isVisible() and not e_rankingWindow:isVisible() then
				e_guarder:release(timerEvent)

				timerEvent = nil

				return
			end

			finalTime = finalTime - 30

			local newEndTime = tr("Season ends in %s.", gameutil.convertTime(finalTime))

			e_lastUpdate:setTooltip(newEndTime)
		end, 30000)
	end

	local currentDungeonName

	table.sort(availableRankings, function(a, b)
		return a.dungeonName < b.dungeonName
	end)
	e_nameComboBox:clearOptions()

	for i, rankingConfig in ipairs(availableRankings) do
		local dungeonId, dungeonImage = rankingConfig.dungeonId, rankingConfig.dungeonImage

		e_nameComboBox:addOption(rankingConfig.dungeonName, {
			dungeonId = dungeonId,
			dungeonImage = dungeonImage
		})

		if rankingConfig.dungeonId == p_currentDungeonId then
			currentDungeonName = rankingConfig.dungeonName

			if dungeonImage then
				e_nameComboBox:setIconSource("/assets/images/portrait_images/" .. dungeonImage)
			end
		end
	end

	if currentDungeonName then
		e_nameComboBox:setCurrentOption(currentDungeonName)
	end
end

function onFinishReceiveRanking(dungeonId)
	local currentOption = e_difficultyComboBox:getCurrentOption()
	local currentDifficultyName = currentOption and currentOption.text
	local currentDifficulty = currentOption and currentOption.data or p_currentDifficulty
	local hasSameNameDifficulty = false

	e_difficultyComboBox:clearOptions()

	for difficulty, config in pairs(p_rankings[dungeonId]) do
		e_difficultyComboBox:addOption(config.name, difficulty)

		if config.name == currentDifficultyName then
			hasSameNameDifficulty = true
		end
	end

	if hasSameNameDifficulty then
		e_difficultyComboBox:setCurrentOption(currentDifficultyName, true)
	else
		e_difficultyComboBox:setCurrentOptionByData(currentDifficulty)
	end

	e_roleComboBox:setCurrentOptionByData("all")
	e_serverComboBox:setCurrentOptionByData("all")
	e_searchEditRanking:clearText()
	populateRankingWindow(dungeonId, e_difficultyComboBox:getCurrentOption().data)
	e_rankingWindow:raiseActivate()
end

function populateRankingWindow(dungeonId, difficulty)
	local config = p_rankings[dungeonId][difficulty]
	local ranking = config and config.ranking
	local completedTimeRanking = ranking and ranking.completedTimeRanking or {}

	populateTimeRanking(e_playerPanel, completedTimeRanking)

	local weeklyTimeRanking = ranking and ranking.weeklyTimeRanking or {}

	populateTimeRanking(e_playerWeeklyPanel, weeklyTimeRanking)

	local pokemonRanking = ranking and ranking.pokemonRanking or {}

	populatePokemonRanking(pokemonRanking)

	local currentText = e_searchEditRanking:getText()

	onSearchInRanking(currentText)
end

function populateTimeRanking(panel, rankings)
	local rankingList = panel:child("rankingList")

	for index, timeRanking in ipairs(rankings) do
		local rankingData = rankingList:getChildByIndex(index) or e_styler:createWidget("RankingData", rankingList)

		rankingData:child("position"):setText("#" .. index)

		local height = table.size(timeRanking.players) * BASE_HEIGHT_PLAYER

		rankingData:setHeight(height)

		local playersPanel = rankingData:child("players")

		playersPanel:destroyChildren()

		local searchText = ""

		for _, player in ipairs(timeRanking.players) do
			searchText = searchText .. player.name:lower() .. " "

			local playerWidget = e_styler:createWidget("PlayerWidget", playersPanel)

			playerWidget:child("playerName"):setText(string.format("%s (%s)", player.name:ucnonspaces(), player.level))
			playerWidget:child("playerVocation"):setImageSource(gameutil.getClanImage(player.vocation))
		end

		rankingData:child("serverName"):setText(timeRanking.server)
		rankingData:child("completedTime"):setText(_formatTime(timeRanking.completedTime))

		rankingData.searchText = searchText
		rankingData.server = timeRanking.server:lower()

		rankingData:setVisible(true)
	end

	local lastIndex = table.size(rankings)

	for _, rankingData in ipairs(rankingList:getChildren()) do
		if lastIndex < rankingData:getIndex() then
			rankingData.searchText = nil
			rankingData.server = nil

			rankingData:setVisible(false)
		end
	end
end

function populatePokemonRanking(rankings)
	local pokemonList = e_pokemonPanel:child("rankingList")

	pokemonList:destroyChildren()

	for index, pokeRanking in ipairs(rankings) do
		local rankingData = e_styler:createWidget("PokemonRankingData", pokemonList)

		rankingData:child("position"):setText("#" .. index)
		rankingData:child("pokemonImage"):setImageSource(gameutil.getPokeImage(pokeRanking.pokedexId, pokeRanking.shinyId))
		rankingData:child("pokemonName"):setText(pokeRanking.pokemonName:ucnonspaces())

		local heldXPanel = rankingData:child("heldXPanel")

		_populateHelds(heldXPanel, pokeRanking.heldsX)

		local heldYPanel = rankingData:child("heldYPanel")

		_populateHelds(heldYPanel, pokeRanking.heldsY)

		local devicePanel = rankingData:child("devicePanel")

		_populateHelds(devicePanel, pokeRanking.heldsDevice)

		local rolesPanel = rankingData:child("rolesPanel")

		_populateRoles(rolesPanel, pokeRanking.roles)

		rankingData.searchText = pokeRanking.pokemonName
		rankingData.roles = pokeRanking.roles or {}
	end
end

function _formatTime(secs)
	local hours = math.floor(secs / 3600)

	secs = secs - hours * 3600

	local minutes = math.floor(secs / 60)

	secs = secs - minutes * 60

	return string.format("%01d:%02d:%02d", hours, minutes, secs)
end

function _populateHelds(panel, helds)
	if not helds then
		return
	end

	for _, held in ipairs(helds) do
		local heldWidget = e_styler:createWidget("RankingItemWidget", panel)

		heldWidget:setItemId(held.heldId)
	end
end

function _populateRoles(panel, roles)
	if roles then
		for role in pairs(roles) do
			local config = PokemonRoles[role]
			local roleIcon = e_styler:createWidget("RankingItemWidget", panel)

			roleIcon:setIconSource(config.PvE)
			roleIcon:setTooltip(config.tooltip .. " - " .. "PvE")
		end
	else
		local roleIcon = e_styler:createWidget("RankingItemWidget", panel)
		local config = PokemonRoles.none

		roleIcon:setIconSource(config.PvE)
		roleIcon:setTooltip(config.tooltip)
	end
end

function onChangeRankingName()
	local data = e_nameComboBox:getCurrentOption().data
	local dungeonId, dungeonImage = data.dungeonId, data.dungeonImage

	if dungeonImage then
		e_nameComboBox:setIconSource("/assets/images/portrait_images/" .. dungeonImage)
	end

	p_currentDungeonId = dungeonId

	if not p_rankings[dungeonId] then
		requestRanking(dungeonId)

		return
	end

	local currentOption = e_difficultyComboBox:getCurrentOption()
	local currentDifficultyName = currentOption and currentOption.text
	local currentDifficulty = currentOption and currentOption.data or p_currentDifficulty
	local hasSameNameDifficulty = false

	e_difficultyComboBox:clearOptions()

	for difficulty, config in pairs(p_rankings[p_currentDungeonId]) do
		e_difficultyComboBox:addOption(config.name, difficulty)

		if config.name == currentDifficultyName then
			hasSameNameDifficulty = true
		end
	end

	if hasSameNameDifficulty then
		e_difficultyComboBox:setCurrentOption(currentDifficultyName, true)
	else
		e_difficultyComboBox:setCurrentOptionByData(currentDifficulty)
	end

	populateRankingWindow(dungeonId, e_difficultyComboBox:getCurrentOption().data)
end

function onChangeRankingDifficulty()
	populateRankingWindow(p_currentDungeonId, e_difficultyComboBox:getCurrentOption().data)
end

function onSearchInRanking(text)
	local searchFilter = text:utf8lower()
	local contentWidget = e_rankingTabBar:getContentWidget()
	local currentTabId = e_rankingTabBar:getCurrentTab():getId()
	local rankingList = contentWidget:child(currentTabId):rchild("rankingList")
	local role = e_roleComboBox:getCurrentOption().data
	local server = e_serverComboBox:getCurrentOption().data

	_.each(rankingList:getChildren(), function(i, row)
		if row.searchText then
			local searchCondition = searchFilter == "" or string.find(row.searchText, searchFilter, 1, true)
			local searchCondition2 = not role or role == "all" or not row.roles or row.roles[role] or role == "none" and table.empty(row.roles)
			local searchCondition3 = not server or server == "all" or not row.server or row.server == server

			row:setVisible(searchCondition and searchCondition2 and searchCondition3)
		else
			row:setVisible(false)
		end
	end)
end

function filterByRole()
	local role = e_roleComboBox:getCurrentOption().data
	local pokemonList = e_pokemonPanel:child("rankingList")

	_.each(pokemonList:getChildren(), function(i, row)
		local searchCondition = role == "all" or row.roles[role] or role == "none" and table.empty(row.roles)

		row:setVisible(searchCondition)
	end)
end

function filterByServer()
	local server = e_serverComboBox:getCurrentOption().data
	local rankingList = e_playerPanel:child("rankingList")

	_.each(rankingList:getChildren(), function(i, row)
		if row.searchText then
			local searchCondition = server == "all" or row.server and row.server == server

			row:setVisible(searchCondition)
		else
			row:setVisible(false)
		end
	end)

	local weeklyList = e_playerWeeklyPanel:child("rankingList")

	_.each(weeklyList:getChildren(), function(i, row)
		if row.searchText then
			local searchCondition = server == "all" or row.server and row.server == server

			row:setVisible(searchCondition)
		else
			row:setVisible(false)
		end
	end)
end

function _showGenericInterface(params)
	local outWidget = e_genericWindow:rchild("outfitTheme")
	local pokeTheme = params.pokemonTheme
	local image

	if pokeTheme then
		image = gameutil.getPokeImage(pokeTheme.id, pokeTheme.shinyId)
	elseif params.customTheme then
		image = "/assets/images/" .. params.customTheme
	elseif params.outfitTheme then
		outWidget:setOutfit(params.outfitTheme)
		outWidget:show()
	end

	if image then
		e_theme:show()
		e_theme:setImageSource(image)
		outWidget:hide()
	else
		e_theme:hide()
		e_theme:setImageSource("")
	end

	e_genericDungeonName:setText(params.dungeonName)

	p_currentDungeonId = params.dungeonId

	e_difficultiesRadioGroup:removeWidgets()
	e_difficultiesPanel:destroyChildren()
	e_theme:setChecked(table.empty(params.difficulties))

	local savedDifficulty = s_difficultyByDungeonId[p_currentDungeonId]
	local characterDifficulties = s_difficultyByCharacterDungeonId[g_game.getCharacterName()]

	if characterDifficulties and characterDifficulties[p_currentDungeonId] then
		savedDifficulty = characterDifficulties[p_currentDungeonId]
	end

	local hasSelected = false

	for i, difficulty in ipairs(params.difficulties) do
		local radio = e_styler:createWidget("DifficultyButton", e_difficultiesPanel)
		local name = difficulty.name
		local radioText
		local levelRange = difficulty.levelRange

		if levelRange then
			local text

			if not levelRange.max then
				text = string.format("%d+", levelRange.min)
			elseif not levelRange.min then
				text = string.format("%d-", levelRange.max)
			else
				text = string.format("%d-%d", levelRange.min, levelRange.max)
			end

			radio:setTooltip(tr("Recommended Level: %s", text))

			radioText = text .. "\n" .. name
		end

		radio:setText(radioText or name)

		radio.difficultyId = difficulty.id

		e_difficultiesRadioGroup:addWidget(radio)

		if savedDifficulty and difficulty.id == savedDifficulty then
			hasSelected = radio
		end
	end

	if hasSelected then
		e_difficultiesRadioGroup:selectWidget(hasSelected)
	else
		e_difficultiesRadioGroup:selectFirstWidget()
	end

	open(true)
end

function onChangeGenericDifficulty(radioGroup, widget)
	if widget then
		widget:focus()

		p_currentDifficulty = widget.difficultyId or 1
	else
		p_currentDifficulty = 1
	end
end

function _showRewardsPanel(hovered)
	local dungeonId = p_currentDungeonId
	local difficultyComboBoxOption = e_difficultyComboBox:getCurrentOption()
	local tabBarFocusedChild = e_rankingTabBar:getFocusedChild()

	if not difficultyComboBoxOption or not tabBarFocusedChild then
		return
	end

	local difficulty = difficultyComboBoxOption.data
	local type = tabBarFocusedChild.type

	if not e_rankingRewardsWindow:isVisible() then
		e_mouseTrackerGuarder:connect(g_mouse, "onMouseMove", _onMouseMove)
	end

	if not hovered and not isInspecting() or not type or not p_rankingRewards or table.empty(p_rankingRewards) or not p_rankingRewards[type] or not p_rankingRewards[type][dungeonId] or not p_rankingRewards[type][dungeonId][difficulty] or table.empty(p_rankingRewards[type][dungeonId][difficulty]) then
		e_rankingRewardsWindow:hide()
		e_rewardsIcon:on()
		e_mouseTrackerGuarder:releaseAll()
	else
		_populateRewardsPanel(p_rankingRewards[type][dungeonId][difficulty])
		_updatePosition(e_rankingRewardsWindow)
		e_rewardsIcon:off()
		e_rankingRewardsWindow:show()
		e_rankingRewardsWindow:raise()
	end
end

function _populateRewardsPanel(rewards)
	local rewardsPanel = e_rankingRewardsWindow:rchild("rewardsPanel")

	rewardsPanel:destroyChildren()

	for index, items in ipairs(rewards) do
		local widget = e_styler:createWidget("ItemRewardPanel", rewardsPanel)
		local label = widget:rchild("rankingRewardsItemsLabel")
		local itemsPanel = widget:rchild("rankingRewardsItemsPanel")
		local rankingName = RankingsNameByPlace[index]

		if rankingName then
			label:setText(rankingName)
		else
			lError("No ranking name registered for index %s", index)
		end

		for _, item in ipairs(items) do
			local itemWidget = e_styler:createWidget("RewardItem", itemsPanel)

			itemWidget:setItemId(item.itemId)
			itemWidget:setTooltip(item.itemName)

			local realItem = itemWidget:getItem()

			if realItem:isStackable() then
				itemWidget:setItemCount(item.amount)
			elseif item.amount > 0 then
				itemWidget:setOwnCount(item.amount)
			end
		end
	end
end

function _onMouseMove()
	local rewardsPanel = e_rankingRewardsWindow

	if not rewardsPanel or rewardsPanel:isDestroyed() or not rewardsPanel:isVisible() then
		e_mouseTrackerGuarder:releaseAll()

		return
	end

	if not isInspecting() then
		emit(e_rewardsIcon, "onHoverChange", e_rewardsIcon:isHovered())
	end
end

function isInspecting()
	return g_keyboard.isShiftPressed()
end

function _updatePosition(panel)
	if panel:isVisible() and isInspecting() then
		return
	end

	local mousePos = g_mouse.getCursorPosition()
	local x = mousePos.x - panel:getWidth() - 2
	local y = mousePos.y - 2

	panel:move(x, y)
end
