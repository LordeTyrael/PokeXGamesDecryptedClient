-- chunkname: @/assets/modules/game_battle/battle.klua

e_battlePanel = nil
e_lastBattleButtonSwitched = nil
e_battleButtonsByCreaturesList = {}
e_groupsCooldownButtonsByCreaturesList = {}
e_mouseWidget = nil
s_hidePlayers = false
s_hideNPCs = false
s_hideEnemies = false
s_hidePartyPokemon = false

local s_ignorePokemonOrder = false

function init()
	e_styler = g_styler:fork("battle"):import("battlebutton")
	e_battleWindow = e_styler:createWidget("BattleWindow")

	e_battleWindow:setup(g_gameRootPanel:getChildById("gameRightPanel"))

	e_options = e_battleWindow:rchild("options")

	e_options:show()

	local scrollbar = e_battleWindow:getChildById("contentsScrollBar")

	scrollbar:mergeStyle(OTMLNode.fromValue({
		["$on"] = {
			width = "0"
		}
	}))

	e_battlePanel = e_battleWindow:recursiveGetChildById("battlePanel")
	e_battleOptions = e_battleWindow:rchild("battleOptions")
	e_hidePlayersButton = e_battleWindow:recursiveGetChildById("hidePlayers")
	e_hideNPCsButton = e_battleWindow:recursiveGetChildById("hideNPCs")
	e_hideEnemiesButton = e_battleWindow:recursiveGetChildById("hideEnemies")
	e_hidePartyPokemonButton = e_battleWindow:recursiveGetChildById("hidePartyPokemon")
	e_hideSkullsButton = e_battleWindow:recursiveGetChildById("hideSkulls")
	e_hidePartyButton = e_battleWindow:recursiveGetChildById("hideParty")
	e_mouseWidget = e_styler:createWidget("UIButton")

	e_mouseWidget:setVisible(false)
	e_mouseWidget:setFocusable(false)

	e_mouseWidget.cancelNextRelease = false
	e_guarder = guarder.new(e_battleWindow, e_mouseWidget)

	e_guarder:connect(e_options, "onClick", toggleBattleOptions)
	e_guarder:connect(Creature, "onSkullChange", updateCreatureSkull)
	e_guarder:connect(Creature, "onEmblemChange", updateCreatureEmblem)
	e_guarder:connect(Creature, "onOutfitChange", onCreatureOutfitChange)
	e_guarder:connect(Creature, "onHealthPercentChange", onCreatureHealthPercentChange)
	e_guarder:connect(Creature, "onPositionChange", onCreaturePositionChange)
	e_guarder:connect(Creature, "onAppear", onCreatureAppear)
	e_guarder:connect(Creature, "onDisappear", onCreatureDisappear)
	e_guarder:connect(g_game, "onAttackingCreatureChange", onAttack)
	e_guarder:connect(g_game, "onFollowingCreatureChange", onFollow)
	e_guarder:connect(g_game, "onGameOwnSummon", onGameOwnSummon)
	e_guarder:connect(g_game, "onGameEnd", offline)
	e_guarder:connect(g_game, "onWatchEnd", onWatchEnd)
	e_guarder:connect(g_game, "onFriendlyCreatureChange", _onFriendlyCreatureChange)
	e_guarder:connect(LocalPlayer, "onPositionChange", function(self, pos, oldpos)
		if getSortMode() == SortMode.Distance or getSortMode() == SortMode.PokemonDistance and not hasOwnSummon() then
			resort(true, true)
		end
	end)
	e_guarder:connect(e_battleWindow, "onOpen", function()
		getTopMenuButton():setOn(true)
	end)
	e_guarder:connect(e_battleWindow, "onClose", function()
		getTopMenuButton():setOn(false)
	end)
	getTopMenuButton():setOn(e_battleWindow:isOpen())

	s_hidePlayers = g_settings.getBoolean("battlelist-hide-players", false)
	s_hideNPCs = g_settings.getBoolean("battlelist-hide-npcs", false)
	s_hideEnemies = g_settings.getBoolean("battlelist-hide-enemies", false)
	s_hidePartyPokemon = g_settings.getBoolean("battlelist-hide-party-pokemon", false)

	hidePlayers(isHidingPlayers())
	hideNPCs(isHidingNPCs())
	hideEnemies(isHidingEnemies())
	hidePartyPokemon(isHidingPartyPokemon())
	checkCreatures()
	setSortOrder(getSortOrder())
	setSortMode(getSortMode())
	e_battleOptions:setVisible(g_settings.getBoolean("battlelist-options-visible", true))

	s_ignorePokemonOrder = g_settings.getBoolean("battlelist-ignore-pokemon-order", false)
end

function terminate()
	g_settings.set("battlelist-hide-players", s_hidePlayers)
	g_settings.set("battlelist-hide-npcs", s_hideNPCs)
	g_settings.set("battlelist-hide-enemies", s_hideEnemies)
	g_settings.set("battlelist-hide-party-pokemon", s_hidePartyPokemon)
	e_guarder:destroy()

	e_battleButtonsByCreaturesList = {}
end

function offline()
	e_battleWindow:saveSettings()
	removeAllCreatures()
	g_game.getMapPanel():showOverlayColor("alpha", 0)
end

function onWatchEnd()
	removeAllCreatures()
end

function toggle()
	local isOpen = e_battleWindow:isOpen()

	if isOpen then
		e_battleWindow:close()
	else
		e_battleWindow:open()
	end
end

function getBattleWindow()
	return e_battleWindow
end

function getTopMenuButton()
	return modules.game_topmenu.getButton("battleButton")
end

function hidePlayers(state)
	s_hidePlayers = state

	e_hidePlayersButton:setOn(state)
	checkCreatures()
end

function hideNPCs(state)
	s_hideNPCs = state

	e_hideNPCsButton:setOn(state)
	checkCreatures()
end

function hideEnemies(state)
	s_hideEnemies = state

	e_hideEnemiesButton:setOn(state)
	checkCreatures()
end

function hidePartyPokemon(state)
	s_hidePartyPokemon = state

	e_hidePartyPokemonButton:setOn(state)
	checkCreatures()
end

function isHidingPlayers()
	return s_hidePlayers
end

function isHidingNPCs()
	return s_hideNPCs
end

function isHidingEnemies()
	return s_hideEnemies
end

function isHidingPartyPokemon()
	return s_hidePartyPokemon
end

function checkCreatures()
	removeAllCreatures()

	local spectators = {}

	if g_game.isOnline() then
		creatures = g_map.getSpectators(g_localPlayer:getPosition(), false)

		for i, creature in ipairs(creatures) do
			if creature ~= g_localPlayer and doCreatureFitFilters(creature) then
				table.insert(spectators, creature)
			end
		end
	end

	for i, v in pairs(spectators) do
		addCreature(v)
	end
end

function fitCustomFilters(creature)
	local isFriendly = modules.game_groupcooldown and modules.game_groupcooldown.isFriendlyCreature(creature:getId())

	if isHidingPlayers() and creature:isPlayer() then
		return false
	elseif isHidingNPCs() and creature:isNpc() then
		return false
	elseif isHidingEnemies() and creature:isMonster() and creature:getId() ~= ownSummonId and not isFriendly then
		return false
	elseif isHidingPartyPokemon() and isFriendly then
		return false
	end

	return true
end

function doCreatureFitFilters(creature)
	if not g_game.isOnline() then
		return false
	end

	if creature == g_localPlayer then
		return false
	end

	if not creature:isTargetable() then
		return false
	end

	if creature:getName() == "Dummy" or creature:getName() == " " then
		return false
	end

	local pos = creature:getPosition()

	if not pos then
		return false
	end

	if pos.z ~= g_localPlayer:getPosition().z or not creature:canBeSeen() then
		return false
	end

	return true
end

function onCreatureHealthPercentChange(creature, health)
	local battleButton = e_battleButtonsByCreaturesList[creature:getId()]
	local groupsCooldownButton = e_groupsCooldownButtonsByCreaturesList[creature:getId()]

	if battleButton then
		battleButton:setLifeBarPercent(creature:getHealthPercent())
		_updateBattleButtonVisibility(battleButton, true)

		if getSortMode() == SortMode.Health and battleButton:isExplicitlyVisible() then
			_updateBattleButtonSortValue(battleButton)
			resort()
		end
	end

	if groupsCooldownButton then
		groupsCooldownButton:setLifeBarPercent(creature:getHealthPercent())
	end
end

function onCreaturePositionChange(creature, newPos, oldPos)
	if creature:isLocalPlayer() or creature == g_game.getControllingCreature() then
		if oldPos and newPos and newPos.z ~= oldPos.z then
			e_guarder:readdEvent("check-creatures", checkCreatures)
		else
			for id, creatureButton in pairs(e_battleButtonsByCreaturesList) do
				addCreature(creatureButton.creature)
			end
		end
	else
		local has = hasCreature(creature)
		local fit = doCreatureFitFilters(creature)

		if has and not fit then
			removeCreature(creature)
		elseif fit then
			addCreature(creature)
		end
	end

	local creatureButton = e_battleButtonsByCreaturesList[creature:getId()]
	local currentSortMode = getSortMode()

	if (currentSortMode == SortMode.Distance or currentSortMode == SortMode.PokemonDistance) and creatureButton and creatureButton:isExplicitlyVisible() then
		if currentSortMode == SortMode.PokemonDistance and hasOwnSummon() and creature == g_map.getCreatureById(ownSummonId) then
			resort(true, true)
		else
			_updateBattleButtonSortValue(creatureButton)
			resort()
		end
	end
end

function onCreatureOutfitChange(creature, outfit, oldOutfit)
	if doCreatureFitFilters(creature) then
		addCreature(creature)
	else
		removeCreature(creature)
	end
end

function onCreatureAppear(creature)
	if doCreatureFitFilters(creature) then
		addCreature(creature)
	end
end

function toggleBattleOptions()
	e_battleOptions:setVisible(not e_battleOptions:isVisible())
	g_settings.set("battlelist-options-visible", e_battleOptions:isVisible())
end

function onCreatureDisappear(creature)
	removeCreature(creature)
end

function hasCreature(creature)
	return e_battleButtonsByCreaturesList[creature:getId()] ~= nil
end

function addCreature(creature)
	if not creature then
		return
	end

	local creatureId = creature:getId()
	local battleButton = e_battleButtonsByCreaturesList[creatureId]
	local needResort

	if not battleButton then
		battleButton = e_styler:createWidget("BattleButton")
		battleButton.genId = battleButton:getId()

		battleButton:setup(creature)
		e_battlePanel:addChild(battleButton)

		needResort = getSortMode() ~= SortMode.None

		connect(battleButton, "onHoverChange", onBattleButtonHoverChange)
		connect(battleButton, "onClick", onBattleButtonMouseUp)

		e_battleButtonsByCreaturesList[creatureId] = battleButton

		if creature == g_game.getAttackingCreature() then
			onAttack(creature)
		end

		if creature == g_game.getFollowingCreature() then
			onFollow(creature)
		end
	else
		battleButton:setLifeBarPercent(creature:getHealthPercent())
		battleButton:updateOutfit()
	end

	_createGroupsCooldownButton(creature, creatureId)

	if creatureId == ownSummonId then
		battleButton:lower()
		battleButton:setOn(true)
	end

	local oldSortValue = battleButton.sortValue

	if not _updateBattleButtonVisibility(battleButton) then
		_updateBattleButtonSortValue(battleButton)
	end

	if battleButton.sortValue ~= oldSortValue then
		needResort = true
	end

	if needResort then
		resort()
	end
end

function removeAllCreatures()
	for i, v in pairs(e_battleButtonsByCreaturesList) do
		removeCreature(v.creature)
	end
end

function removeCreature(creature)
	if hasCreature(creature) then
		local creatureId = creature:getId()

		if e_lastBattleButtonSwitched == e_battleButtonsByCreaturesList[creatureId] then
			e_lastBattleButtonSwitched = nil
		end

		e_battleButtonsByCreaturesList[creatureId].creature:hideStaticSquare()
		e_battleButtonsByCreaturesList[creatureId]:destroy()

		e_battleButtonsByCreaturesList[creatureId] = nil

		_removeGroupsCooldownButton(creatureId)
	end
end

function onBattleButtonMouseUp(self, mousePosition, mouseButton)
	if e_mouseWidget.cancelNextRelease then
		e_mouseWidget.cancelNextRelease = false

		return false
	end

	if g_mouse.isPressed(MouseButton.Left) and mouseButton == MouseButton.Right or g_mouse.isPressed(MouseButton.Right) and mouseButton == MouseButton.Left then
		e_mouseWidget.cancelNextRelease = true

		g_game.look(self.creature)

		return true
	elseif mouseButton == MouseButton.Left and g_keyboard.isShiftPressed() and g_keyboard.isCtrlPressed() and gameutil.isDevServer() then
		g_game.inspect(self.creature)

		return true
	elseif mouseButton == MouseButton.Left and g_keyboard.isShiftPressed() then
		g_game.look(self.creature)

		return true
	elseif mouseButton == MouseButton.Right and not g_mouse.isPressed(MouseButton.Left) then
		if not g_game.isWatching() then
			g_gameActions.createThingMenu(mousePosition, nil, nil, self.creature)
		else
			g_gameActions.createWatchThingMenu(mousePosition, nil, self.creature)
		end

		return true
	elseif mouseButton == MouseButton.Left and not g_mouse.isPressed(MouseButton.Right) then
		if self.isTarget then
			g_game.cancelAttack()
		elseif not g_game.isWatching() then
			g_game.attack(self.creature)
		end

		return true
	end

	return false
end

function onGameOwnSummon(creatureid)
	ownSummonId = creatureid

	local battleButton = e_battleButtonsByCreaturesList[ownSummonId]

	if battleButton then
		battleButton:lower()
		battleButton:setOn(true)

		if not _updateBattleButtonVisibility(battleButton) then
			_updateBattleButtonSortValue(battleButton)
		end
	end
end

function onBattleButtonHoverChange(widget, hovered)
	widget.isHovered = hovered

	widget:update()
end

function onAttack(creature)
	if e_lastBattleButtonSwitched then
		e_lastBattleButtonSwitched.isTarget = false

		e_lastBattleButtonSwitched:update()
	end

	local battleButton

	if creature then
		battleButton = e_battleButtonsByCreaturesList[creature:getId()]

		if battleButton then
			battleButton.isTarget = true

			battleButton:update()
		end
	end

	e_lastBattleButtonSwitched = battleButton
end

function onFollow(creature)
	if e_lastBattleButtonSwitched then
		e_lastBattleButtonSwitched.isFollowed = false

		e_lastBattleButtonSwitched:update()
	end

	local battleButton

	if creature then
		battleButton = e_battleButtonsByCreaturesList[creature:getId()]

		if battleButton then
			battleButton.isFollowed = true

			battleButton:update()
		end
	end

	e_lastBattleButtonSwitched = battleButton
end

function updateCreatureSkull(creature, skullId)
	local battleButton = e_battleButtonsByCreaturesList[creature:getId()]

	if battleButton then
		battleButton:updateSkull(skullId)
	end
end

function updateCreatureEmblem(creature, emblemId)
	local battleButton = e_battleButtonsByCreaturesList[creature:getId()]

	if battleButton then
		battleButton:updateSkull(emblemId)
	end
end

function showSortMenu()
	local menu = e_styler:createWidget("TogglePopupMenu")

	if getSortOrder() == SortOrder.Ascending then
		menu:addOption(tr("Sort descending"), function()
			setSortOrder(SortOrder.Descending)
		end)
	else
		menu:addOption(tr("Sort ascending"), function()
			setSortOrder(SortOrder.Ascending)
		end)
	end

	menu:addSeparator()

	local sortMode = getSortMode()

	if sortMode ~= SortMode.None then
		menu:addOption(tr("Do not order"), function()
			setSortMode(SortMode.None)
		end)
	end

	if sortMode ~= SortMode.Health then
		menu:addOption(tr("Order by health"), function()
			setSortMode(SortMode.Health)
		end)
	end

	if sortMode ~= SortMode.Distance then
		menu:addOption(tr("Order by distance"), function()
			setSortMode(SortMode.Distance)
		end)
	end

	if sortMode ~= SortMode.PokemonDistance then
		menu:addOption(tr("Order by distance from your Pokémon"), function()
			setSortMode(SortMode.PokemonDistance)
		end)
	end

	if sortMode ~= SortMode.Name then
		menu:addOption(tr("Order by name"), function()
			setSortMode(SortMode.Name)
		end)
	end

	menu:addSeparator()

	if s_ignorePokemonOrder then
		menu:addOption(tr("Prioritize creatures when ordering Pokémon"), toggleIgnorePokemonOrder)
	else
		menu:addOption(tr("Ignore creatures when ordering Pokémon"), toggleIgnorePokemonOrder)
	end

	local pos = e_battleOptions:child("sort"):getPosition()

	pos.y = pos.y + e_battleOptions:child("sort"):getHeight()

	menu:display(pos)
end

function setSortOrder(order)
	g_settings.set("battlelist-sort-order", order)
	resort(true, true)
end

function setSortMode(mode)
	g_settings.set("battlelist-sort-mode", mode)
	resort(true, true)
end

function toggleIgnorePokemonOrder()
	s_ignorePokemonOrder = not s_ignorePokemonOrder

	g_settings.set("battlelist-ignore-pokemon-order", s_ignorePokemonOrder)
end

function isIgnoringPokemonOrder()
	return s_ignorePokemonOrder
end

function getSortOrder()
	return g_settings.getInteger("battlelist-sort-order", SortOrder.Ascending)
end

function getSortMode()
	return g_settings.getInteger("battlelist-sort-mode", SortMode.None)
end

function getSortValueFunction()
	local function func()
		return 0
	end

	local sortMode = getSortMode()

	if sortMode == SortMode.Health then
		function func(child)
			return child.creature:getHealthPercent()
		end
	elseif sortMode == SortMode.Distance or sortMode == SortMode.PokemonDistance then
		local fromCreature = g_localPlayer

		if sortMode == SortMode.PokemonDistance and hasOwnSummon() then
			fromCreature = g_map.getCreatureById(ownSummonId)
		end

		function func(child)
			return fromCreature:getDistance(child.creature:getPosition())
		end
	elseif sortMode == SortMode.Name then
		function func(child)
			return child.creature:getName()
		end
	end

	return func
end

function setupSortValues()
	local func = getSortValueFunction()
	local sortOrder = getSortOrder()

	for child in ivalues(e_battlePanel:getChildren()) do
		child.sortPriority = child.creature:isLocalPlayerSummon() and (sortOrder == SortOrder.Ascending and 0 or 1)
		child.sortValue = func(child)
	end
end

function sort(a, b)
	if a.sortPriority and not b.sortPriority then
		return a.sortPriority == 0
	elseif b.sortPriority and not a.sortPriority then
		return b.sortPriority == 1
	end

	if a.sortValue == b.sortValue then
		return a.genId < b.genId
	end

	if not a.sortValue or not b.sortValue then
		if not e_guarder:isAcquired("report-cooldown") then
			lError("trying to sort without sortValue (creatures %s and %s)", a.creature:getName(), b.creature:getName())
			e_guarder:hold("report-cooldown", 60000)
		end

		return false
	end

	return a.sortValue < b.sortValue
end

function resort(now, setup)
	if not now and e_guarder:isAcquired("resort") then
		return
	end

	local function func()
		if not g_game.isOnline() then
			return
		end

		if setup then
			setupSortValues()
		end

		e_battlePanel:sort(getSortOrder(), sort)
	end

	if now then
		func()
		e_guarder:release("resort")
	else
		e_guarder:rescheduleEvent("resort", func, SORT_DELAY)
	end
end

function changeTarget(step)
	local validTargets = {}

	for _, child in ipairs(e_battlePanel:getChildren()) do
		local creature = child.creature

		if child:isExplicitlyVisible() and creature:getId() ~= g_localSummonId then
			table.insert(validTargets, creature:getId())
		end
	end

	if table.empty(validTargets) then
		modules.game_textmessage.displayFailureMessage(tr("No enemy found to attack."))

		return
	end

	if step < 0 then
		validTargets = _.reverse(validTargets)
	end

	local currentTarget = g_game.getAttackingCreature()
	local attackList = validTargets

	if currentTarget then
		attackList = {}

		local currentIndex = table.find(validTargets, currentTarget:getId()) or 0

		for i = 1, #validTargets do
			table.insert(attackList, validTargets[(i + currentIndex - 1) % #validTargets + 1])
		end
	end

	g_game.attackFirst(attackList)
end

function hasOwnSummon()
	if not ownSummonId then
		return false
	end

	local ownSummon = g_map.getCreatureById(ownSummonId)

	return ownSummon and (g_game.isWatching() and g_gameWatchMapPanel:hasSight(ownSummon:getPosition()) or g_gameMapPanel:hasSight(ownSummon:getPosition())) and ownSummon:canBeSeen() and ownSummon:getHealthPercent() > 0
end

function _onFriendlyCreatureChange(id, friendly)
	local battleButton = e_battleButtonsByCreaturesList[id]

	if not battleButton then
		return
	end

	_updateBattleButtonVisibility(battleButton)

	if friendly then
		_createGroupsCooldownButton(battleButton.creature, id, true)
	else
		_removeGroupsCooldownButton(id)
	end
end

function _createGroupsCooldownButton(creature, creatureId, dontSendButton)
	local groupsCooldownButton = e_groupsCooldownButtonsByCreaturesList[creatureId]

	if not groupsCooldownButton and modules.game_groupcooldown.isFriendlyCreature(creatureId) then
		groupsCooldownButton = e_styler:createWidget("BattleButton")

		groupsCooldownButton:setPhantom(true)
		groupsCooldownButton:setup(creature)

		e_groupsCooldownButtonsByCreaturesList[creatureId] = groupsCooldownButton

		if not dontSendButton then
			modules.game_groupcooldown.addPokemonHealthBar(groupsCooldownButton, creatureId)
		end
	elseif groupsCooldownButton then
		groupsCooldownButton:setLifeBarPercent(creature:getHealthPercent())
		groupsCooldownButton:updateOutfit()
	end
end

function getGroupsCooldownButton(id)
	return e_groupsCooldownButtonsByCreaturesList[id]
end

function _removeGroupsCooldownButton(creatureId)
	local groupsCooldownButton = e_groupsCooldownButtonsByCreaturesList[creatureId]

	if not groupsCooldownButton then
		return
	end

	if groupsCooldownButton:isDestroyed() then
		e_groupsCooldownButtonsByCreaturesList[creatureId] = nil
	else
		e_groupsCooldownButtonsByCreaturesList[creatureId].creature:hideStaticSquare()
		e_groupsCooldownButtonsByCreaturesList[creatureId]:destroy()

		e_groupsCooldownButtonsByCreaturesList[creatureId] = nil
	end
end

function _updateBattleButtonSortValue(button)
	local func = getSortValueFunction()
	local sortOrder = getSortOrder()

	button.sortValue = func(button)
	button.sortPriority = button.creature:isLocalPlayerSummon() and (sortOrder == SortOrder.Ascending and 0 or 1)
end

function _updateBattleButtonVisibility(button, dontSort)
	local wasVisible = button:isExplicitlyVisible()
	local creature = button.creature
	local visible = false

	if fitCustomFilters(creature) then
		visible = (g_game.isWatching() and g_gameWatchMapPanel:hasSight(creature:getPosition()) or g_gameMapPanel:hasSight(creature:getPosition())) and creature:canBeSeen() and creature:getHealthPercent() > 0
	end

	button:setVisible(visible)

	if not dontSort and visible and not wasVisible then
		_updateBattleButtonSortValue(button)

		return true
	end

	return false
end
