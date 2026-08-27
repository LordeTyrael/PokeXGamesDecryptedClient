-- chunkname: @/assets/modules/game_join_dungeon/dungeon_infos.klua

DungeonInfos = {}

local p_currentDungeonInfo
local s_favorites = {}
local p_currentDifficulty = 1
local p_difficulties = {}
local p_dungeonsByCategory = {}

function DungeonInfos.init()
	e_infosStyler = g_styler:fork("dungeon_infos")
	e_infosMainWindow = e_infosStyler:createWidget("DungeonInfosMainWindow", g_gameRootPanel)
	e_infosGuarder = guarder.new(e_infosMainWindow)

	e_infosGuarder:connect(e_dungeonsList, "onChildFocusChange", DungeonInfos.onDungeonSelectChanged)
	e_infosGuarder:connect(g_game, "onGameStart", DungeonInfos.online)
	e_infosGuarder:connect(g_game, "onGameEnd", DungeonInfos.offline)

	p_categoriesRadioGroup = UIRadioGroup.create()

	for _, categoryConfig in ipairs(InfosCategories) do
		local button = e_infosStyler:createWidget("CategoryButton", e_categoriesPanel, "categoryButton" .. categoryConfig.id)

		button:setIconColor(categoryConfig.color)

		button.category = categoryConfig.id
		button.name = categoryConfig.name

		p_categoriesRadioGroup:addWidget(button)
	end

	e_infosGuarder:connect(p_categoriesRadioGroup, "onSelectionChange", DungeonInfos.onCategoryChange)
end

function DungeonInfos.terminate()
	e_infosGuarder:destroy()
end

function DungeonInfos.online()
	s_favorites = g_settings.getTable("dungeon-infos-favorites-" .. g_account:getSettingsHash()) or {}
end

function DungeonInfos.offline()
	g_settings.set("dungeon-infos-favorites-" .. g_account:getSettingsHash(), s_favorites)
	DungeonInfos.onEscape()
end

function DungeonInfos.show()
	if e_infosMainWindow:isVisible() then
		DungeonInfos.onEscape()

		return
	end

	g_game.sendExtended(Opcode, "request-dungeon-menu")
end

function DungeonInfos.onEscape()
	e_infosMainWindow:hide()
	e_searchText:clearText()

	p_currentDungeonInfo = nil

	DungeonInfos.getTopMenuButton():setOn(false)
end

function DungeonInfos.showInterface(params)
	p_dungeonsByCategory = {}

	p_categoriesRadioGroup:selectWidget()

	local dungeons = params.dungeons

	for _, dungeon in ipairs(dungeons) do
		if not p_dungeonsByCategory[dungeon.category] then
			p_dungeonsByCategory[dungeon.category] = {}
		end

		table.insert(p_dungeonsByCategory[dungeon.category], dungeon)
	end

	p_categoriesRadioGroup:selectFirstWidget()
	e_searchText:unfocus()
	e_infosMainWindow:raiseActivate()
	DungeonInfos.getTopMenuButton():setOn(true)
end

function DungeonInfos.populateDungeonsPanel(name, dungeons)
	e_categoryNameLabel:setText(name)
	e_dungeonsList:destroyChildren()

	local layout = e_dungeonsList:getLayout()

	layout:disableUpdates()

	for i, dungeon in ipairs(dungeons) do
		local widget = e_infosStyler:createWidget("DungeonListWidget", e_dungeonsList)

		widget.id = dungeon.dungeonId or "none"
		widget.level = dungeon.level or 1
		widget.canSeeInfo = dungeon.canSeeInfo

		local title = dungeon.title or "???"

		widget.title = title

		local image = dungeon.dungeonImage and "images/" .. dungeon.dungeonImage or gameutil.getPokeImage(dungeon.pokedexId, dungeon.shinyId)
		local imageWidget = widget:getChildById("image")

		imageWidget:setImageSource(image)
		imageWidget:setOn(not dungeon.canSeeInfo)
		widget:getChildById("title"):setText(title)

		local teleport = widget:getChildById("teleport")

		teleport:setVisible(dungeon.hasTeleport)
		teleport:setEnabled(dungeon.canTeleport)

		teleport.teleportId = dungeon.teleportId
		teleport.canTeleport = dungeon.canTeleport

		local favoriteIcon = widget:child("favorite")

		favoriteIcon:setEnabled(dungeon.canSeeInfo)

		local favorited = _.contains(s_favorites, dungeon.dungeonId)

		favoriteIcon:setChecked(favorited)

		widget.favorited = favorited
		widget.priority = DungeonInfos.getWidgetPriority(widget)

		local region = dungeon.region or "???"

		widget:child("region"):setText(region:ucwords())

		widget.searchText = string.format("%s-%s", title:utf8lower(), region:utf8lower())
	end

	DungeonInfos.sortDungeons()
	e_dungeonsList:getChildren()[1]:focus()
	layout:enableUpdates()
	layout:updateLater()
end

function DungeonInfos:onDungeonSelectChanged(focusedChild, unfocusedChild)
	if not focusedChild or not focusedChild.id then
		return
	end

	if focusedChild.id == p_currentDungeonInfo then
		return
	end

	if not focusedChild.canSeeInfo then
		displayFadeMessage(tr("You do not have the necessary requirements to view this information."), g_mouse.getCursorPosition())

		if unfocusedChild and unfocusedChild.canSeeInfo then
			unfocusedChild:focus()
		end

		return
	end

	p_currentDungeonInfo = focusedChild.id

	DungeonInfos.toggleLoading(true)
	g_game.sendExtended(Opcode, "request-dungeon-info", {
		dungeonId = p_currentDungeonInfo
	})
end

function DungeonInfos.parseDungeonInformation(info)
	e_infosPanel:show()

	local image = info.dungeonImage and "images/" .. info.dungeonImage or gameutil.getPokeImage(info.pokedexId, info.shinyId)
	local imageWidget = e_infosPanel:getChildById("dungeonImage")

	imageWidget:setImageSource(image)

	local canEnterDungeon = info.canEnterDungeon

	e_weekDoneIcon:setVisible(not canEnterDungeon)
	e_infosPanel:getChildById("scrollArea"):setText(info.description)
	e_infosPanel:getChildById("dungeonNameLabel"):setText(info.dungeonName)

	local minPlayers, maxPlayers = info.minPlayersAmount, info.maxPlayersAmount
	local playersAmount = info.playersAmount

	p_difficulties = {}

	for i, difficulty in ipairs(info.difficulties) do
		local minLevel = difficulty.levelRange and difficulty.levelRange.min
		local name = difficulty.name

		if minLevel then
			name = string.format("%s (%s+)", name, minLevel)
		end

		table.insert(p_difficulties, {
			name = name,
			originalName = difficulty.originalName:lower(),
			rewards = difficulty.rewards,
			limitedBonusRewards = difficulty.limitedBonusRewards,
			setLimitedBonusRewardsType = info.limitedBonusRewardType,
			availableLimitedBonusRewardAmount = info.availableLimitedBonusRewardAmount,
			entranceItem = difficulty.entranceItem,
			energyEntrance = difficulty.energyEntrance
		})
	end

	p_currentDifficulty = 1

	DungeonInfos.setPlayersAmount(e_infosPanel:child("playersAmountLabel"), playersAmount, minPlayers, maxPlayers)
	DungeonInfos.setDifficultyInformation(p_currentDifficulty)
	DungeonInfos.toggleLoading(false)
end

function DungeonInfos.setRewards(panel, difficultyId, rewards, limitedBonusRewards, limitedBonusRewardType, availableLimitedBonusRewardAmount)
	panel:getChildById("rewardsLabel"):setVisible(rewards)

	local rewardsPanel = panel:child("rewardsPanel")

	rewardsPanel:destroyChildren()

	if not rewards then
		return
	end

	if rewards.items then
		table.bubblesort(rewards.items, function(a, b)
			if a.rarity and b.rarity then
				return a.rarity > b.rarity
			else
				return a.rarity and not b.rarity
			end
		end)
	end

	local rewards = {
		items = rewards.items,
		exp = rewards.exp,
		overMaxLevelExp = rewards.overMaxLevelExp,
		NWExp = rewards.NWExp
	}
	local layout = rewardsPanel:getLayout()
	local rewardsAmount = (rewards.items and #rewards.items or 0) + (limitedBonusRewards and #limitedBonusRewards or 0)

	if rewardsAmount > MaxInfosRewards then
		layout:setAlign(AlignmentFlag.TopCenter)
	else
		layout:setAlign(AlignmentFlag.Center)
	end

	setRewards(rewardsPanel, rewards)

	if limitedBonusRewards then
		setRewards(rewardsPanel, limitedBonusRewards, limitedBonusRewardType, availableLimitedBonusRewardAmount)
	end
end

function DungeonInfos.setPlayersAmount(widget, players, min, max)
	if min or max then
		widget:setText(tr("%s-%s", min or 1, max or 12))
	else
		widget:setText(players)
	end
end

function DungeonInfos.setEntranceItem(panel, entranceItem, energyEntrance)
	local costItemLabel = panel:child("entranceCostLabel")
	local energyCostLabel = panel:child("energyCostLabel")
	local costPanel = panel:child("costItemPanel")

	if not entranceItem and not energyEntrance then
		costItemLabel:hide()
		energyCostLabel:hide()

		return
	end

	costItemLabel:setChanged(energyEntrance)
	costPanel:setVisible(not energyEntrance)

	if entranceItem then
		local itemImage = e_infosStyler:createWidget("ItemWidget", costPanel)

		itemImage:setTooltip(gameutil.formatItemName(entranceItem.itemName))
		itemImage:setItemId(entranceItem.itemId)
		itemImage:setItemCount(entranceItem.amount)
	end

	if energyEntrance then
		DungeonInfos.setEnergy(panel, energyEntrance)
	end
end

function DungeonInfos.setEnergy(panel, energyEntrance, isUpdate)
	local energyConfig = g_localPlayer:getEnergy(energyEntrance.energyIdentifier)
	local energyPanel = panel:child("energyPanel")
	local energyCostLabel = panel:child("energyCostLabel")

	if not isUpdate then
		for i = 1, EnergyAmount do
			local energyWidget = e_infosStyler:createWidget("EnergyWidget", energyPanel)

			energyWidget:setIconColor(energyConfig.energyColor)
		end

		energyCostLabel:setText(string.format("%sx %s", energyEntrance.energyRequired, energyConfig.energyName))
		energyPanel:show()
		energyCostLabel:show()
	end

	local playerEnergy = energyConfig.playerEnergy
	local maxEnergy = energyConfig.maxEnergy
	local bars = math.floor(playerEnergy / maxEnergy * 5)

	_.each(energyPanel:getChildren(), function(i, row)
		row:setChecked(i > bars)
	end)

	local tooltip = getEnergyTooltip(energyConfig)

	energyPanel:setTooltip(tooltip)
	animateEnergy(panel:child("progressRect"), energyConfig, panel, playerEnergy == maxEnergy)
end

function DungeonInfos.onEnergiesChange(player, energies)
	if not e_infosMainWindow:isVisible() then
		return
	end

	local difficulty = p_difficulties[p_currentDifficulty]
	local energyEntrance = difficulty and p_difficulties[p_currentDifficulty].energyEntrance
	local energy = energies[energyEntrance.energyIdentifier]

	if not energy then
		return
	end

	DungeonInfos.setEnergy(e_infosPanel, energyEntrance, true)
end

function DungeonInfos:toggleFavorite()
	local favorited = not self:isChecked()
	local widget = self:getParent()
	local func = favorited and _.addTop or _.pull

	s_favorites = func(s_favorites, widget.id)

	self:setChecked(favorited)

	widget.favorited = favorited
	widget.priority = DungeonInfos.getWidgetPriority(widget)

	DungeonInfos.sortDungeons()
end

function DungeonInfos.getWidgetPriority(widget)
	if widget.favorited then
		return 3
	elseif widget.canSeeInfo then
		return 2
	else
		return 1
	end
end

function DungeonInfos.sortDungeons()
	e_dungeonsList:sort(SortOrder.Ascending, function(a, b)
		if a.priority ~= b.priority then
			return a.priority > b.priority
		end

		return a.level == b.level and a.title < b.title or a.level < b.level
	end)
end

function DungeonInfos.onSearchTextChange(text)
	text = text:utf8lower()

	_.each(e_dungeonsList:getChildren(), function(i, child)
		local searchCondition = text == "" or string.find(child.searchText, text, 1, true)

		child:setVisible(searchCondition)
	end)

	local focused = e_dungeonsList:getFocusedChild()

	if not focused or not focused:isVisible() then
		for _, child in ipairs(e_dungeonsList:getChildren()) do
			if child:isVisible() and child.canSeeInfo then
				child:focus()

				break
			end
		end
	end

	DungeonInfos.sortDungeons()
end

function DungeonInfos.onCategoryChange(radioGroup, focusedCategory, previousCategory)
	if not focusedCategory then
		return
	end

	DungeonInfos.populateDungeonsPanel(focusedCategory.name, p_dungeonsByCategory[focusedCategory.category])
end

function DungeonInfos.setDifficultyInformation(difficultyId)
	local difficulty = p_difficulties[difficultyId]
	local costPanel = e_infosPanel:child("costItemPanel")
	local energyPanel = e_infosPanel:child("energyPanel")

	costPanel:destroyChildren()
	energyPanel:destroyChildren()
	DungeonInfos.setRewards(e_infosPanel, difficultyId, difficulty.rewards, difficulty.limitedBonusRewards, difficulty.setLimitedBonusRewardsType, difficulty.availableLimitedBonusRewardAmount)
	DungeonInfos.setEntranceItem(e_infosPanel, difficulty.entranceItem, difficulty.energyEntrance)

	local difficultyIcon = DifficultyIcons[difficulty.originalName] or DifficultyIcons.default

	e_currentDifficultyName:setText(difficulty.name)
	e_currentDifficultyName:setIconSource(difficultyIcon)
end

function DungeonInfos.changeDifficulty(value)
	p_currentDifficulty = (p_currentDifficulty + value - 1) % #p_difficulties + 1

	DungeonInfos.setDifficultyInformation(p_currentDifficulty)
end

function DungeonInfos:onClickTeleport()
	if not self.canTeleport then
		return
	end

	if modules.game_pokemon.canUseTeleport() then
		local location = self.teleportId

		local function yesFunc()
			g_game.sendExtended(Opcode, "teleport-dungeon", {
				teleportId = location
			})
			DungeonInfos.onEscape()
		end

		local locationName = self:getParent():child("title"):getText()

		g_game.displayYesNoBox(tr("Are you sure you want to teleport to %s?", locationName), yesFunc, nil, true)
	elseif modules.game_pokemon.hasPokemonWithTeleport() then
		g_game.displayErrorBox(tr("Call your Pokémon that has the teleport ability first."), true)
	else
		g_game.displayErrorBox(tr("You need a Pokémon that has the teleport ability."), true)
	end
end

function DungeonInfos.getTopMenuButton()
	return modules.game_topmenu.getButton("dungeonButton")
end

function DungeonInfos.toggleLoading(loading)
	e_loadingImage:setVisible(loading)
	e_infosPanel:setVisible(not loading)
end
