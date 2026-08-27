-- chunkname: @/assets/modules/game_actionbar/actionbar.klua

local p_actionsHotkeys = {}
local p_actionsQueue = {}
local p_displayItemsQueue = {}
local p_itemsCount = {}
local p_interfacePhantom = false
local p_isMerged
local p_lastActionsCount = 0
local p_lastClickUseTime = 0
local p_lastScheduledQuickUse = 0
local p_legacy = false
local p_pagesLoaded, p_playerHealth
local p_fishing = false
local s_gameActionSlotsInfo = {}
local s_fishingDisplay, s_healthDisplay, s_staminaDisplay
local s_nightmareDisplay = false
local s_legacyMergedWithConsole = true

s_actionsCount = ACTION_SLOTS_DEFAULT
s_activePage = {}
s_lastActionsNeeded = {}

function init()
	e_styler = g_styler:fork("actionbar"):fork("profiles")
	e_actionBarWindow = e_styler:createWidget("ActionBarWindow", g_gameRootPanel)

	e_actionBarWindow:show()

	e_conditionBar = e_styler:createWidget("ConditionPanel", g_gameRootPanel)

	e_conditionBar:addAnchor(AnchorEdge.Bottom, e_actionBarWindow:getId(), AnchorEdge.Top)
	e_conditionBar:addAnchor(AnchorEdge.Left, e_actionBarWindow:getId(), AnchorEdge.Left)
	e_conditionBar:addAnchor(AnchorEdge.Right, e_actionBarWindow:getId(), AnchorEdge.Right)

	e_showWindowButton = e_styler:createWidget("ShowWindowButton", g_gameRootPanel)
	e_guarderEvents = guarder.new()
	e_guarder = guarder.new(e_guarderEvents, e_actionBarWindow, e_conditionBar, e_showWindowButton)

	e_guarder:connect(Creature, "onInfoUpdate", _onInfoUpdate)
	e_guarder:connect(LocalPlayer, "onHealthChange", _onHealthChange)
	e_guarder:connect(LocalPlayer, "onLevelChange", _onLevelChange)
	e_guarder:connect(LocalPlayer, "onOutfitChange", _onOutfitChange)
	e_guarder:connect(LocalPlayer, "onSkillChange", _onSkillChange)
	e_guarder:connect(LocalPlayer, "onStaminaChange", _onStaminaChange)
	e_guarder:connect(LocalPlayer, "onProfileInfo", _onProfileInfo)
	e_guarder:connect(LocalPlayer, "onExperienceSpeed", _onExperienceSpeed)
	e_guarder:connect(LocalPlayer, "onNightmareExperienceChange", onNightmareExperienceChange)
	e_guarder:connect(LocalPlayer, "onRegionChange", _onRegionChange)
	e_guarder:connect(LocalPlayer, "onEnergiesChange", onEnergiesChange)
	e_guarder:connect(g_game, "onGameStart", online)
	e_guarder:connect(g_game, "onGameEnd", offline)
	e_guarder:connect(g_game, "onClickUseThing", onClickUseThing)
	e_guarder:connect(g_game, "onItemsCount", onItemsCount)
	e_guarder:connect(g_game, "onItemCount", onItemCount)
	e_guarder:connect(g_game, "onLegacyInterfaceChange", updateLegacyStatus)
	e_guarder:connect(g_mouse, "onMouseMove", onWindowMouseMove)
	e_guarder:connect(g_window, "onResize", function(size)
		e_guarder:readdEvent("update-maximum-actions", function()
			updateMaximumActionsCount(size.width)
		end)
	end)
	ActionbarConditions.init()
	ActionbarProfiles.init()

	if not g_app.isMobile() then
		modules.menu_options.registerOptions(tr("Action Bar"), tr("Interface"), e_settings)

		e_actionCountSlider = modules.menu_options.getOptionWidget("actions-visible", true)
		e_nwOptionWidget = modules.menu_options.getOptionWidget("actions-nw-display")

		e_nwOptionWidget:hide()
		e_guarder:connect(g_settings, "onChange(sidePanelsPosition)", function()
			e_guarder:readdEvent("update-maximum-actions", updateMaximumActionsCount)
		end)
	end

	s_legacyMergedWithConsole = g_settings.getBoolean("actions-legacy-merged-with-console", true)

	updateLegacyStatus(modules.menu_game.isLegacyInterface())

	local lastActionsVisible = g_settings.getInteger("actions-visible", ACTION_SLOTS_DEFAULT)

	if not g_app.isMobile() then
		s_actionsCount = math.clamp(lastActionsVisible, e_actionCountSlider:getMinimum(), e_actionCountSlider:getMaximum())
	else
		s_actionsCount = 18
	end

	loadSettings()

	if g_game.isOnline() then
		refresh()
	end
end

function terminate()
	if g_game.isOnline() then
		offline()
	end

	ActionbarConditions.terminate()
	ActionbarProfiles.terminate()
	saveSettings()

	e_actionCountSlider = nil
	e_nwOptionWidget = nil

	if not g_app.isMobile() then
		modules.menu_options.unregisterOptions(tr("Action Bar"), tr("Interface"), e_settings)
	end

	p_displayItemsQueue = {}

	e_guarder:destroy()
end

function refresh()
	ActionbarConditions.refresh()
	ActionbarProfiles.refresh()
	e_healthValue:setMinimumWidth(0)
	_onHealthChange(g_localPlayer, g_localPlayer:getHealth(), g_localPlayer:getMaxHealth())
	e_healthPanel:recursiveForwardTransitions()
	_onLevelChange(g_localPlayer, g_localPlayer:getLevel(), g_localPlayer:getLevelPercent(), nil, true)
	_onOutfitChange(g_localPlayer, g_localPlayer:getOutfit())
	_onSkillChange(g_localPlayer, FISHING_SKILL_ID, g_localPlayer:getSkillLevel(FISHING_SKILL_ID), g_localPlayer:getSkillLevelPercent(FISHING_SKILL_ID), nil, nil, true)
	_onStaminaChange(g_localPlayer, g_localPlayer:getStamina())
	_onProfileInfo(g_localPlayer)
	_onRegionChange(g_localPlayer)
	updateItemsCount(g_game.getItemsCount())
	updateStatusMargin()

	local energies = g_localPlayer:getEnergies()

	if energies then
		onEnergiesChange(g_localPlayer, energies)
	end
end

function online()
	refresh()

	if e_guarder:isAcquired("hide-fishing-panel") then
		e_guarder:release("hide-fishing-panel")
		_hideFishingPanel()
	end
end

function offline()
	ActionbarConditions.onGameEnd()
	ActionbarProfiles.onGameEnd()

	p_actionsQueue = {}

	e_guarderEvents:releaseAll()

	if e_nwOptionWidget then
		e_nwOptionWidget:hide()
	end

	e_nightmarePanel:hide()
	showMobilityButton(false)
end

function show(unhidden)
	e_actionBarWindow:show()
	e_conditionBar:show()

	if unhidden then
		e_actionBarWindow:setCustomState("actionsHidden", false)
		e_actionBarWindow:setChanged(false)
		updateStatusMargin(true)
	end
end

function hide()
	e_actionBarWindow:hide()
	e_conditionBar:hide()
end

function toggleActions(hidden, force)
	if not force and (isMergedWithConsole() or e_guarderEvents:isAcquired("toggle-actions-cooldown")) then
		return
	end

	if hidden == nil then
		hidden = not e_actionBarWindow:hasCustomState("actionsHidden")
	end

	e_actionBarWindow:setCustomState("actionsHidden", hidden)
	updateStatusMargin(true)
	e_guarderEvents:hold("toggle-actions-cooldown", 201)
end

function onFishingDisplayChange(display)
	s_fishingDisplay = display

	if display == FishingDisplay.WhileFishing then
		if e_guarder:isAcquired("hide-fishing-panel") then
			e_fishingPanel:show()
		elseif not isFishing() then
			e_fishingPanel:hide()
		end
	elseif display == FishingDisplay.Disabled then
		e_fishingPanel:hide()
	elseif display == FishingDisplay.Always then
		e_fishingPanel:show()
	end
end

function onNightmareDisplayChange(display)
	s_nightmareDisplay = display

	if modules.game_nightmare and modules.game_nightmare.isInNightmareWorld() then
		e_nightmarePanel:setVisible(display)
	end
end

function onHealthDisplayChange(display)
	s_healthDisplay = display

	if display == HealthDisplay.Disabled then
		e_healthPanel:hide()

		return
	end

	if display == HealthDisplay.Bar then
		e_healthBarOverlay.transitionColor = nil
	end

	_updateHealthProgress()
	e_healthPanel:setChecked(display == HealthDisplay.Icon)
	e_healthPanel:recursiveForwardTransitions()
	e_healthPanel:show()
end

function onStaminaDisplayChange(display)
	s_staminaDisplay = display

	if display == StaminaDisplay.Disabled then
		e_staminaPanel:hide()

		return
	else
		if display == StaminaDisplay.Bar then
			e_staminaBar:show()
		else
			e_staminaBar:hide()
		end

		e_staminaPanel:show()
	end
end

function onBlueEnergyDisplayChange(display)
	e_blueEnergyPanel:setVisible(display ~= EnergyDisplay.Disabled)
	e_blueEnergyPanel:rchild("bar"):setVisible(display == EnergyDisplay.Bar)
end

function onRedEnergyDisplayChange(display)
	e_redEnergyPanel:setVisible(display ~= EnergyDisplay.Disabled)
	e_redEnergyPanel:rchild("bar"):setVisible(display == EnergyDisplay.Bar)
end

function onToggleShowBarsMinimized(v)
	e_guarder:addEvent(function()
		if modules.game_pokemoves then
			modules.game_pokemoves.onToggleActionsBarsMinimized(v)
		end
	end)
	e_showWindowButton:setChecked(not v)
	e_actionBarWindow:setChecked(not v)
	updateStatusMargin(true)
end

function onItemsCount(itemsCount)
	updateItemsCount(itemsCount)
end

function onItemCount(itemId, count)
	setItemCount(itemId, count)
end

function onWindowMouseMove(mousePos)
	if p_legacy then
		local btnHeight = e_showWindowButton:getHeight()
		local startY = e_showWindowButton:getParent():getHeight() - btnHeight
		local endY = startY + btnHeight

		e_showWindowButton:setOn(startY <= mousePos.y and endY >= mousePos.y)
	else
		e_showWindowButton:setOn(mousePos.y >= g_window.getHeight() - e_showWindowButton:getHeight())
	end
end

function saveSettings()
	g_settings.set("actions-is-hidden", e_actionBarWindow:hasCustomState("actionsHidden"))
	g_settings.set("actions-game-is-hidden", e_actionBarWindow:isChanged())
	g_settings.set("actions-game-slots-info", s_gameActionSlotsInfo)
	g_settings.set("actions-active-page", s_activePage)
	g_settings.set("actions-last-count", s_lastActionsNeeded)
	g_settings.set("actions-legacy-merged-with-console", s_legacyMergedWithConsole)
end

function loadSettings()
	local pages = g_settings.getTable("actions-pages")

	if pages then
		for i, lastPage in ipairs(pages) do
			s_lastActionsNeeded[i] = math.max(s_actionsCount, lastPage * 18)
		end

		g_settings.remove("actions-pages")
		g_settings.set("actions-last-count", s_lastActionsNeeded)
		g_settings.save()
	else
		s_lastActionsNeeded = g_settings.getTable("actions-last-count") or {}
	end

	s_activePage = g_settings.getTable("actions-active-page") or {}

	for i = 1, getMaxActionsNeeded() do
		_createAction(i)
	end

	s_gameActionSlotsInfo = g_settings.getTable("actions-game-slots-info") or {}

	for index, slotInfo in pairs(s_gameActionSlotsInfo) do
		local actionSlot = e_gameActions:getChildByIndex(index)

		if actionSlot and slotInfo then
			setActionUseType(actionSlot, slotInfo.useType or ActionUseType.Default)
		end
	end

	e_actionBarWindow:setChanged(g_settings.getBoolean("actions-game-is-hidden", false))

	if not isMergedWithConsole() then
		local actionsHidden = g_settings.getBoolean("actions-is-hidden", true)

		e_actionBarWindow:setCustomState("actionsHidden", actionsHidden)
		_onActionBarCustomStateChange(e_actionBarWindow, "actionsHidden", actionsHidden)
	end

	e_actionBarWindow:forwardTransitions()
end

function saveActionItem(actionSlot, itemId)
	local slotIndex = tostring(actionSlot:getIndex())
	local slotInfo = ActiveProfileActions[slotIndex] or {}

	if itemId > 0 then
		slotInfo.itemId = itemId
		ActiveProfileActions[slotIndex] = slotInfo
	else
		ActiveProfileActions[slotIndex] = nil
	end
end

function setActionsVisibleCount(count, now)
	if not now then
		if not e_guarder:isAcquired("ignore-actions-change") then
			p_lastActionsCount = count
		end

		e_guarder:readdEvent("update-actions-visible-count", function()
			setActionsVisibleCount(count, true)
		end)

		return
	end

	local bars = {
		e_healthBar,
		e_nightmareBar,
		e_fishingBar,
		e_staminaBar
	}

	for bar in ivalues(bars) do
		bar:mergeStyle(OTMLNode.fromValue({
			width = string.format("%dsp", math.round(count * 3.55))
		}))
	end

	if s_actionsCount == count then
		return
	end

	s_actionsCount = count

	local layout = e_actionBar:getLayout()

	layout:setFitChildren(false)
	e_actionBar:setWidth(0)

	p_pagesLoaded = false

	refreshPages(true)
	layout:setFitChildren(true)
end

function setupActions(pages)
	local lastAction = s_actionsCount * pages

	for i = 1, lastAction do
		_createAction(i)
	end

	for i = lastAction + 1, e_actionBar:getChildCount() do
		local actionSlot = e_actionBar:getChildByIndex(i)

		if not actionSlot then
			return
		end

		saveActionItem(actionSlot, 0)
		actionSlot:forwardTransitions()
		e_guarder:readdEvent("action-destroy-" .. i, function()
			if not actionSlot:isDestroyed() then
				actionSlot:destroy()
			end
		end)
	end
end

function canAddItem(item)
	return item:isStackable() or item:isMultiUse() or item:isHotkeyUse() or not item:isAskMove() and not item:isContainer()
end

function setActionItem(actionSlot, itemId, isSwitch, useType, cooldownTimeEnd, conditionId)
	if not isSwitch then
		e_guarder:readdEvent("refresh-pages", refreshPages)
	end

	local itemId = itemId and tonumber(itemId) or 0

	if itemId > 0 then
		actionSlot:setItemId(itemId)

		local count = p_itemsCount[itemId] or 0
		local actionSlotItem = actionSlot:getItem()

		if actionSlotItem and actionSlotItem:isStackable() then
			actionSlot:setOwnCount(0)
			actionSlot:setItemCount(count)
		else
			actionSlot:setOwnCount(count)
		end

		actionSlot:setOn(count > 0)
	else
		removeActionItem(actionSlot)
	end

	if useType then
		setActionUseType(actionSlot, useType)
	end

	local timeNow = g_clock.millis()

	if cooldownTimeEnd and timeNow < cooldownTimeEnd then
		_animateCooldown(actionSlot, cooldownTimeEnd - timeNow, conditionId)
	else
		actionSlot:forwardTransitions()
	end

	saveActionItem(actionSlot, itemId)
end

function removeActionItem(actionSlot)
	actionSlot:clearItem()
	actionSlot:setOn(true)
	actionSlot:forwardTransitions()
	e_guarder:readdEvent("refresh-pages", refreshPages)
end

function resetActions()
	for child in ivalues(e_actionBar:getChildren()) do
		removeActionItem(child)
		setActionUseType(child, ActionUseType.Default, true)
	end
end

function switchActions(actionOne, actionTwo)
	local oldId = actionOne:getItemId()
	local useTypes = {
		actionOne.useType,
		actionTwo.useType
	}
	local cooldowns = {
		actionOne.cooldownTimeEnd,
		actionTwo.cooldownTimeEnd
	}
	local conditions = {
		actionOne.conditionId,
		actionTwo.conditionId
	}

	setActionItem(actionOne, actionTwo:getItemId(), true, useTypes[2], cooldowns[2], conditions[2])
	setActionItem(actionTwo, oldId, true, useTypes[1], cooldowns[1], conditions[1])
end

function useAction(actionIndex, isClick)
	local action = e_actionBar:getChildByIndex(actionIndex)

	if not action then
		return
	end

	local itemId, itemCount
	local actionItem = action:getItem()

	if actionItem then
		itemId = action:getItemId()
		itemCount = p_itemsCount[itemId] or 0

		local isCountLow = actionItem:isStackable() and itemCount <= ACTION_ITEM_COUNT_LOW

		if itemCount > 0 then
			if not actionItem:isMultiUse() then
				local function func()
					useActionItem(action, actionItem, isCountLow)
				end

				if actionItem:isAskUse() then
					_animateSlot(action)
					g_game.displayYesNoBox(tr("You are going to use a special item, are you sure?"), func, nil, true)
				else
					func()
				end
			elseif action.useType == ActionUseType.Quick and not isClick then
				local atThing = g_gameActions.getThingByMousePosition(g_mouse.getCursorPosition())

				if not atThing then
					return
				end

				emit(g_game, "onExecuteActionBarHotkey", action, itemId, atThing)
				useActionItemWith(action, itemId, atThing, isCountLow)
			elseif action.useType == ActionUseType.Self then
				emit(g_game, "onExecuteActionBarHotkey", action, itemId, g_localPlayer)
				useActionItemWith(action, itemId, g_localPlayer, isCountLow)
			elseif action.useType == ActionUseType.Pokemon then
				local function errorCb()
					_animateSlot(action)
					modules.game_textmessage.displayFailureMessage(tr("You need to call your Pokémon first."))
				end

				if not g_localSummonId then
					return errorCb()
				end

				local summon = g_map.getCreatureById(g_localSummonId)

				if not summon then
					return errorCb()
				end

				emit(g_game, "onExecuteActionBarHotkey", action, itemId, summon)
				useActionItemWith(action, itemId, summon, isCountLow)
			else
				useActionWithCrosshairs(action, itemId, isCountLow)
			end
		end
	end

	if itemId and (not action:isVisible() or e_actionBarWindow:hasCustomState("actionsHidden")) and (itemCount ~= 1 or actionItem:isStackable()) then
		_displayHiddenItem(itemId, itemCount or 0)
	elseif (not itemCount or itemCount <= 0) and not e_actionBarWindow:hasCustomState("actionsHidden") then
		_shakeSlot(action)
	end
end

function useActionItem(action, item, isCountLow)
	unqueueAction(g_localPlayer:getInventoryItem(Slots.Order))
	queueAction(item)
	_animateSlot(action, isCountLow)
end

function useActionItemWith(action, itemId, thing, isCountLow, crosshairs)
	unqueueAction(g_localPlayer:getInventoryItem(Slots.Order))
	queueAction(itemId, thing, crosshairs)
	_animateSlot(action, isCountLow)
end

function useActionWithCrosshairs(action, itemId, isCountLow)
	g_gameActions.startsSelectThing(function(atThing)
		useActionItemWith(action, itemId, atThing, isCountLow, true)
	end)
end

function queueAction(item, thing, crosshairs, singleUse)
	if #p_actionsQueue >= ACTION_USE_QUEUE_MAX then
		return
	end

	local actionInfo = {
		thing = thing,
		item = item,
		itemId = type(item) == "userdata" and item:getId() or item
	}
	local actionDupe = _.findWhere(p_actionsQueue, singleUse and {
		itemId = actionInfo.itemId
	} or actionInfo)

	if actionDupe then
		_.pull(p_actionsQueue, actionDupe)
	end

	_.push(p_actionsQueue, actionInfo)

	if #p_actionsQueue == 1 and not e_guarderEvents:isAcquired("poll-actions") then
		local timeNow = math.millis()
		local delay = ACTION_USE_EXHAUST - (timeNow - p_lastClickUseTime)

		if not crosshairs and delay > 0 then
			delay = math.ceil(delay)

			e_guarderEvents:rescheduleEvent("poll-actions", pollActions, delay)

			p_lastScheduledQuickUse = timeNow + delay
		else
			pollActions()
		end
	end
end

function unqueueAction(item)
	if type(item) == "userdata" then
		item = item:getId()
	end

	local action = _.findWhere(p_actionsQueue, {
		itemId = item
	})

	if action then
		_.pull(p_actionsQueue, action)
	end
end

function pollActions()
	if #p_actionsQueue == 0 then
		return
	end

	local actionInfo = p_actionsQueue[1]

	if type(actionInfo.item) == "userdata" then
		if canUseThing(actionInfo.thing) then
			g_gameActions.useWith(actionInfo.item, actionInfo.thing)
		else
			g_game.use(actionInfo.item)
		end
	elseif canUseThing(actionInfo.thing, true) then
		g_gameActions.useInventoryItemWith(actionInfo.item, actionInfo.thing)
	end

	_.pull(p_actionsQueue, actionInfo)
	e_guarderEvents:rescheduleEvent("poll-actions", pollActions, ACTION_USE_EXHAUST - 10)
end

function canUseThing(thing, fromInventory)
	if not thing then
		return false
	end

	local thingPos, playerPos = thing:getPosition(), g_localPlayer:getPosition()

	if not thingPos or thing:isInInterface() or not playerPos or playerPos.z ~= thingPos.z then
		return true
	end

	if fromInventory and g_localSummonId and thing:isCreature() then
		local summon = g_map.getCreatureById(g_localSummonId)

		if summon and summon == thing then
			return true
		end
	end

	return g_localPlayer:hasSight(thingPos, true)
end

function setItemCount(itemId, count)
	p_itemsCount[itemId] = count

	local actionSlots = getActionSlotsByItem(itemId)

	if not actionSlots then
		return
	end

	for actionSlot in ivalues(actionSlots) do
		actionSlot:setOn(count > 0)

		local actionSlotItem = actionSlot:getItem()

		if actionSlotItem and actionSlotItem:isStackable() then
			actionSlot:setOwnCount(0)
			actionSlot:setItemCount(count)
		else
			actionSlot:setOwnCount(count)
		end
	end
end

function updateItemsCount(itemList)
	p_itemsCount = {}

	if not itemList or table.empty(itemList) then
		for action in ivalues(e_actionBar:getChildren()) do
			if action:getItemId() > 0 then
				local actionItem = action:getItem()

				if actionItem and actionItem:isStackable() then
					action:setOwnCount(0)
					action:setItemCount(count)
				else
					action:setOwnCount(count)
				end

				action:off()
			end
		end

		return
	end

	for id, count in pairs(itemList) do
		setItemCount(id, count)
	end
end

function setExperienceBarPercent(percent, skipTransition)
	if skipTransition then
		e_experienceBar:setPercent(percent)
	else
		e_experienceBar:applyTransition("percent", percent, "500ms cubic")
	end

	local markPercent = 100 / (e_experienceMarks:getChildCount() + 1)

	for i, child in ipairs(e_experienceMarks:getChildren()) do
		child:setChecked(percent >= i * markPercent)
	end
end

function setActionUseType(action, useType, reset, isGameAction)
	action.useType = useType

	action:mergeStyle(OTMLNode.fromTable({
		["border-color"] = ActionBorderByType[useType]
	}))

	if not reset then
		local settingsTable = isGameAction and s_gameActionSlotsInfo or ActiveProfileActions
		local slotIndex = tostring(action:getIndex())
		local slotInfo = settingsTable[slotIndex] or {}

		slotInfo.useType = useType
		settingsTable[slotIndex] = slotInfo
	end
end

function setIsMerged(merged)
	p_isMerged = merged

	_updateConditionBar()
	updateStatusMargin()
	updateMinimumActionsCount()
	e_showWindowButton:setVisible(not merged or not modules.game_pokemoves or not modules.game_pokemoves.isPokemovesOn())
end

function updateLegacyStatus(legacy)
	local parent

	if legacy and s_legacyMergedWithConsole then
		parent = g_gameRootPanel:child("gameBottomPanel")

		e_conditionBar:breakAnchors()
		e_conditionBar:addAnchor(AnchorEdge.Top, "prev", AnchorEdge.Top)
		e_conditionBar:addAnchor(AnchorEdge.Bottom, "prev", AnchorEdge.Bottom)
		e_conditionBar:addAnchor(AnchorEdge.Left, "parent", AnchorEdge.Left)
		e_conditionBar:addAnchor(AnchorEdge.Right, "prev", AnchorEdge.Left)
		e_conditionBar:setSortInverted(true)

		local layout = e_conditionBar:getLayout()

		layout:setAlign(AlignmentFlag.RightCenter)

		local rect = e_conditionBar:getRect()

		connect(e_conditionBar, "onGeometryChange", onConditionBarGeometryChange)
		onConditionBarGeometryChange(e_conditionBar, rect, rect)

		if e_actionBarWindow:hasCustomState("actionsHidden") then
			toggleActions(false, true)
		end
	else
		parent = legacy and g_gameMapPanel or g_gameRootPanel

		disconnect(e_conditionBar, "onGeometryChange")

		e_conditionBar.ignoreGeometryChange = true

		e_conditionBar:show()
		e_conditionBar:setVisibleIndex()
	end

	p_legacy = legacy

	local mergedWithConsole = isMergedWithConsole()

	e_actionBarWindow:setParent(parent, true)
	e_actionBarWindow:setCustomState("legacy", mergedWithConsole)
	e_conditionBar:setParent(parent, true)
	e_conditionBar:setCustomState("legacy", mergedWithConsole)
	e_conditionBar:uncheck()
	e_showWindowButton:setParent(parent, true)
	_updateConditionBar()
	updateStatusMargin()
	updateMinimumActionsCount()
	updateMaximumActionsCount()

	e_conditionBar.ignoreGeometryChange = nil
end

function updateStatusMargin(doTransition)
	if not modules.game_textmessage then
		return
	end

	local isPokemovesOn = modules.game_pokemoves and modules.game_pokemoves.isPokemovesOn()
	local isMerged = p_isMerged and isPokemovesOn
	local acbarHeight, pokemovesHeight = 0, 0

	if not isMergedWithConsole() then
		if isMerged then
			pokemovesHeight = modules.game_pokemoves.getMovesWindow():getMinimumSize().height
		end

		acbarHeight = e_actionBarWindow:getHeight()

		if e_actionBarWindow:hasCustomState("actionsHidden") then
			if g_settings.getBoolean("actions-show-bars-minimized", true) then
				local marginBottom = -ACTION_SLOT_SIZE - math.round(dpunittopixels("9sp"))

				acbarHeight = acbarHeight + marginBottom
			else
				acbarHeight = pokemovesHeight == 0 and 2 or 0
			end
		end
	elseif isPokemovesOn and modules.game_pokemoves.isMerged() then
		pokemovesHeight = modules.game_pokemoves.getMovesWindow():getMinimumSize().height
	end

	local margin = acbarHeight + pokemovesHeight - math.round(dpunittopixels("10sp")) + 1

	modules.game_textmessage.setStatusMarginBottom(margin, not doTransition or isMergedWithConsole())
end

function updateMinimumActionsCount()
	if not e_actionCountSlider then
		return
	end

	local isMerged = p_isMerged

	if isMerged == nil then
		isMerged = g_settings.get("moves-merged-with") ~= nil
	end

	local min = ACTION_SLOTS_MIN

	if not isMergedWithConsole() and isMerged then
		min = 18
	end

	e_guarder:hold("ignore-actions-change", 1)
	e_actionCountSlider:setMinimum(min)
	emit(e_actionCountSlider, "onValueChange", e_actionCountSlider:getValue())

	if p_lastActionsCount > 0 then
		e_actionCountSlider:setValue(p_lastActionsCount)
	end
end

function updateMaximumActionsCount(width)
	if not e_actionCountSlider then
		return
	end

	width = width or g_window.getWidth()

	local panels = 0
	local gameLeftPanel = g_gameRootPanel:child("gameLeftPanel")
	local gameRightPanel = g_gameRootPanel:child("gameRightPanel")

	for panel in ivalues({
		gameLeftPanel,
		gameRightPanel
	}) do
		if panel:isExplicitlyVisible() then
			panels = panels + 1
		end
	end

	local max
	local slotSize = ACTION_SLOT_SIZE + ACTION_SLOT_SPACING

	if isMergedWithConsole() then
		width = width - dpunittopixels("200sp") * panels

		local multiplier = 0.2 + slotSize / width
		local extraSpacing = dpunittopixels("140sp") + slotSize

		max = math.max(ACTION_SLOTS_MIN, (width - math.max(width * multiplier, extraSpacing)) / slotSize)
	else
		max = math.max(ACTION_SLOTS_DEFAULT, (width - dpunittopixels("620sp")) / slotSize)
	end

	e_guarder:hold("ignore-actions-change", 1)
	e_actionCountSlider:setMaximum(max)
	emit(e_actionCountSlider, "onValueChange", e_actionCountSlider:getValue())

	if p_lastActionsCount > 0 then
		e_actionCountSlider:setValue(p_lastActionsCount)
	end
end

function refreshPages(setup, addPage)
	local usedActions, lastAction = 0, 0

	for i, child in ipairs(e_actionBar:getChildren()) do
		if child:getItemId() > 0 then
			usedActions = usedActions + 1
			lastAction = i
		end
	end

	local pagesNeeded

	if addPage then
		pagesNeeded = getPages() + 1
	else
		pagesNeeded = math.clamp(1 + math.floor(usedActions / s_actionsCount), 1, ACTION_PAGES_LIMIT)
	end

	if lastAction > pagesNeeded * s_actionsCount then
		pagesNeeded = 1 + math.floor((lastAction - 1) / s_actionsCount)
	end

	local actionsCount = e_actionBar:getChildCount()
	local actionsNeeded = pagesNeeded * s_actionsCount

	if p_pagesLoaded and actionsCount == actionsNeeded then
		s_lastActionsNeeded[s_activeProfile] = actionsNeeded

		return
	else
		p_pagesLoaded = true
	end

	if pagesNeeded < 2 then
		hidePages()
	else
		showPages()
	end

	if setup or actionsNeeded ~= actionsCount then
		setupActions(pagesNeeded)
	end

	local activePage = math.min(getActivePage(), pagesNeeded)

	s_activePage[s_activeProfile] = activePage
	s_lastActionsNeeded[s_activeProfile] = actionsNeeded

	changePage(activePage)
end

function showPages()
	e_toggleActionsBtn:check()
	e_pageControls:enable()
end

function hidePages()
	e_toggleActionsBtn:uncheck()
	e_pageControls:disable()
end

function nextPage()
	local pages = getPages()

	if pages <= 1 then
		return
	end

	local page = getActivePage() + 1

	if pages < page then
		page = 1
	end

	changePage(page)
end

function prevPage()
	local pages = getPages()

	if pages <= 1 then
		return
	end

	local page = getActivePage() - 1

	if page < 1 then
		page = pages
	end

	changePage(page)
end

function changePage(page)
	local pageLabel = e_pageControls:child("page")

	pageLabel:setText(string.format("%.2d", page))
	e_pageControls:child("page"):setTooltip(tr("Page: %d / %d", page, getPages()))

	s_activePage[s_activeProfile] = page

	_togglePageVisiblity(page)
end

function getActivePage()
	return s_activePage[s_activeProfile] and math.min(getPages(), s_activePage[s_activeProfile]) or 1
end

function getPages()
	return math.ceil((s_lastActionsNeeded[s_activeProfile] or s_actionsCount) / s_actionsCount)
end

function getMaxActionsNeeded()
	local actionsNeeded = s_actionsCount

	for i = 1, getProfileCount() do
		actionsNeeded = math.max(actionsNeeded, s_lastActionsNeeded[i] or 1)
	end

	if actionsNeeded > s_actionsCount then
		actionsNeeded = s_actionsCount * math.ceil(actionsNeeded / s_actionsCount)
	end

	return actionsNeeded
end

function getActionBarWindow()
	return e_actionBarWindow
end

function getConditionBar()
	return e_conditionBar
end

function getActionSlotsByItem(itemId)
	local slots = {}

	for child in ivalues(e_actionBar:getChildren()) do
		if child:getItemId() == itemId then
			_.push(slots, child)
		end
	end

	return not table.empty(slots) and slots
end

function getLastScheduledQuickUse()
	return p_lastScheduledQuickUse
end

function isMergedWithConsole()
	return toboolean(p_legacy and s_legacyMergedWithConsole)
end

function onAssignKey(actionIndex, combo, index)
	local text = gameutil.formatHotkey(combo)

	p_actionsHotkeys[actionIndex] = text

	local action = e_actionBar:getChildByIndex(actionIndex)

	if action then
		action:child("actionKey"):setText(text)

		action.comboIndex = index
	end
end

function onToggleActionsAssignKey(combo)
	local comboStr = combo and string.format(" (%s)", combo) or ""
	local style = {
		tooltip = string.format("%s%s", e_toggleActionsBtn.baseTooltip, comboStr),
		["$actionsHidden !legacy"] = {
			tooltip = string.format("%s%s", e_toggleActionsBtn.baseTooltipHidden, comboStr)
		}
	}

	e_toggleActionsBtn:mergeStyle(OTMLNode.fromTable(style))
	e_showWindowButton:setTooltip(string.format("%s%s", e_showWindowButton.baseTooltip, comboStr))
end

function onClickUseThing(thing)
	if thing:isAskMove() then
		p_lastClickUseTime = math.millis()
	end
end

function onPageNavAssignKey(action, key)
	local text = gameutil.formatHotkey(key)

	if text ~= "" then
		text = "\n(" .. text .. ")"
	end

	local button = e_pageControls:child(action)
	local tooltip = string.format(button.baseTooltip, text)

	button:setTooltip(tooltip)
end

function onPokemovesVisibilityChange(visible)
	updateStatusMargin()

	if not p_isMerged then
		return
	end

	e_showWindowButton:setVisible(not visible)
	_updateConditionBar()
end

function onProfileChange()
	setupActions(getPages())

	p_pagesLoaded = false

	refreshItemsConditions()
end

function onConditionBarChildRemove(self)
	if not isMergedWithConsole() then
		return
	end

	self:updateHiddenChildren()
end

function onConditionBarGeometryChange(self, oldRect, newRect)
	if not isMergedWithConsole() or self.ignoreGeometryChange then
		return
	end

	local stateWidth = dpunittopixels("25sp")

	if stateWidth >= newRect.width then
		self:setVisibleIndex(0)
		self:hide()
	else
		self:setVisibleIndex(math.floor((newRect.width - 1) / stateWidth) * 2)
		self:show()
	end
end

function onToggleInterfacePhantom(phantom)
	e_actionBarWindow:setPhantom(phantom)
	e_actionBarWindow:setPhantomChildren(phantom)
	e_actionBarWindow:setPropagateMouseEvent(not phantom)

	p_interfacePhantom = phantom
end

function _createAction(index)
	e_guarder:release("action-destroy-" .. index)

	if e_actionBar:getChildByIndex(index) then
		return
	end

	_addActionHotkey(index)

	local actionSlot = e_styler:createWidget("ActionSlot", e_actionBar)

	actionSlot:setId("action" .. index)
	actionSlot:setVisible(false)

	actionSlot.onDrop = _onDrop

	setActionUseType(actionSlot, ActionUseType.Default, true)

	if p_actionsHotkeys[index] then
		actionSlot:child("actionKey"):setText(p_actionsHotkeys[index])
	end
end

function _addActionHotkey(index)
	local function bindFunc()
		useAction(index)

		return true
	end

	local function assigncb(key)
		onAssignKey(index, key)

		return true
	end

	local hotkey = {
		press = true,
		action = string.format("action%.2d", index),
		text = tr("Use slot %d", index)
	}

	e_guarder:addEvent(function()
		modules.game_hotkeys.addHotkeyToCategory(hotkey, "actionbar", bindFunc, assigncb)
	end)
end

function getActionItemId(index)
	local action = e_actionBar:getChildByIndex(index)

	if action and action:getItem() then
		return action:getItemId()
	end
end

function _updateConditionBar()
	if isMergedWithConsole() then
		return
	end

	local isPokemovesOn = modules.game_pokemoves and modules.game_pokemoves.isPokemovesOn()
	local merged = p_isMerged and isPokemovesOn

	e_conditionBar:breakAnchors()
	e_conditionBar:addAnchor(AnchorEdge.Left, "actionBarWindow", AnchorEdge.Left)
	e_conditionBar:addAnchor(AnchorEdge.Bottom, "actionBarWindow", AnchorEdge.Top)

	if merged then
		e_conditionBar:addAnchor(AnchorEdge.Right, "movesWindow", AnchorEdge.Left)
	else
		e_conditionBar:addAnchor(AnchorEdge.Right, "actionBarWindow", AnchorEdge.Right)
	end

	local layout = e_conditionBar:getLayout()

	layout:setAlign(merged and AlignmentFlag.Right or AlignmentFlag.Left)
	e_conditionBar:setChecked(merged)
	e_conditionBar:setVisibleIndex()
	e_conditionBar:setSortInverted(merged)
	e_conditionBar:setHeight(dpunittopixels("32sp"))
end

function _startAddItem(action)
	g_gameActions.startsSelectThing(function(thing, mousePosition)
		local clickedWidget = g_gameRootPanel:recursiveGetChildByPos(mousePosition, false)

		if clickedWidget then
			_onAddItem(action, clickedWidget, thing)
		end
	end)
end

function _displayHiddenItem(itemId, count)
	if not _.include(p_displayItemsQueue, function(value)
		return value.itemId == itemId and value.count == count
	end) then
		local displayedItem, shouldQueue = _.findWhere(p_displayItemsQueue, {
			itemId = itemId
		})

		if displayedItem then
			local displayedWidget = displayedItem.widget

			if displayedWidget then
				if displayedWidget.fadeOutTransition then
					if not (displayedWidget:getOpacity() < 1) then
						displayedWidget.fadeOutTransition:cancel()

						local timeElapsed = g_clock.millis() - displayedWidget.startTime
						local delay = #p_displayItemsQueue == 1 and ActionPreviewTimes.display or math.clamp(ActionPreviewTimes.maxDisplay - timeElapsed, ActionPreviewTimes.fade, ActionPreviewTimes.display)

						_applyPreviewFadeOut(displayedWidget, delay, ActionPreviewTimes.fade)
					else
						shouldQueue = true
					end
				end

				if not shouldQueue then
					displayedItem.count = count

					local displayedWidgetItem = displayedWidget:getItem()

					if displayedWidgetItem and displayedWidgetItem:isStackable() then
						displayedWidget:setOwnCount(0)
						displayedWidget:setItemCount(count)
					else
						displayedWidget:setOwnCount(count)
					end

					displayedWidget:child("count"):setText(count > 0 and count or "")

					return
				end
			else
				displayedItem.count = count

				return
			end
		end

		_.push(p_displayItemsQueue, {
			itemId = itemId,
			count = count
		})

		if #p_displayItemsQueue == 1 then
			_pollHiddenItems()
		end
	end
end

function _pollHiddenItems()
	local displayCount = #p_displayItemsQueue

	if displayCount == 0 then
		return
	end

	local itemToDisplay = p_displayItemsQueue[1]
	local actionPreview = e_styler:createWidget("ActionPreviewItem", e_actionBarWindow:getParent())

	actionPreview:setChanged(isMergedWithConsole())
	actionPreview:setItemId(itemToDisplay.itemId)

	local actionPreviewItem = actionPreview:getItem()

	if actionPreviewItem and actionPreviewItem:isStackable() then
		actionPreview:setOwnCount(0)
		actionPreview:setItemCount(itemToDisplay.count)
	else
		actionPreview:setOwnCount(itemToDisplay.count)
	end

	actionPreview:setEnabled(itemToDisplay.count ~= 0)
	actionPreview:child("count"):setText(itemToDisplay.count > 0 and itemToDisplay.count or "")

	itemToDisplay.widget = actionPreview
	actionPreview.itemTable = itemToDisplay

	local displayTime = ActionPreviewTimes.display / displayCount
	local fadeTime = ActionPreviewTimes.fade / displayCount
	local fadeInTransition = actionPreview:applyTransition("opacity", 1, fadeTime .. "ms cubic")

	fadeInTransition:setFinishedCallback(function(self)
		self.startTime = g_clock.millis()

		_applyPreviewFadeOut(self, displayTime, fadeTime)
	end)
end

function _applyPreviewFadeOut(widget, delay, fade)
	widget.fadeOutTransition = widget:applyTransition("opacity", 0, delay .. "ms," .. fade .. "ms cubic")

	widget.fadeOutTransition:setFinishedCallback(function(self)
		_.pull(p_displayItemsQueue, self.itemTable)
		self:destroy()
		_pollHiddenItems()
	end)
end

function _shakeSlot(action)
	if action:isChecked() then
		return
	end

	local padding = dpunittopixels("1sp")

	action:check()
	e_guarder:scheduleEvent(function()
		action:setPaddingTop(padding)
		action:setPaddingBottom(padding)
		action:uncheck()
	end, 1000)

	local paddingsTop = {
		padding,
		padding * 2,
		padding,
		0
	}
	local paddingsBottom = {
		padding,
		0,
		padding,
		padding * 2
	}

	TransitionEffectFloat.spawn(action, function(action, value)
		if not action:isChecked() then
			return
		end

		local v = math.round(value) % 4 + 1

		action:setPaddingTop(paddingsTop[v])
		action:setPaddingBottom(paddingsBottom[v])
	end, 1, 20, 1)
end

function _animateSlot(action, isCountLow)
	local progressRect = action:child("progressRect")

	if action:isOn() and progressRect:getPercent() == 100 then
		progressRect:setChecked(isCountLow)
		progressRect:setPercent(0)
		progressRect:forwardTransitions()
		progressRect:applyTransition("percent", 100, "500ms cubic")
	end
end

function _animateCooldown(action, duration, conditionId)
	action:off()

	action.conditionId = conditionId

	action:forwardTransitions()

	local progressRect = action:child("progressRect")

	progressRect:cancelTransitions()
	progressRect:uncheck()

	local timeEnd = g_clock.millis() + duration

	action.cooldownTimeEnd = timeEnd

	local mte = TransitionEffectFloat.spawn(action, function(action, value)
		local timeNow = g_clock.millis()

		if value == 1 or timeNow > timeEnd then
			_onCooldownEnd(action, progressRect)
		else
			progressRect:setPercent(value * 100)
			progressRect:setText(gameutil.convertTimeMillis(timeEnd - timeNow, 10))
		end
	end, 0, 1, duration / 1000, EaseEquation.Linear, EaseFunction.InOut)

	mte:getFirstTransitionEffect():setFinishedCallback(function(self, skipped)
		if self.conditionId then
			if not skipped then
				e_guarder:acquire("ignore-remove-cooldown")
				g_localPlayer:removeCondition(self.conditionId)
				e_guarder:remove("ignore-remove-cooldown")
			end

			self.conditionId = nil
		end
	end)
end

function _removeCooldown(action)
	if e_guarder:isAcquired("ignore-remove-cooldown") then
		return
	end

	action:cancelTransitions()

	local progressRect = action:child("progressRect")

	progressRect:cancelTransitions()
	_onCooldownEnd(action, progressRect)
end

function _onCooldownEnd(action, progressRect)
	action:setOn(action:getItemCount() > 0)

	action.cooldownTimeEnd = nil

	progressRect:setPercent(100)
	progressRect:clearText()
end

function _toggleActionsVisibility(fromIndex, toIndex)
	for i, action in ipairs(e_actionBar:getChildren()) do
		if not action then
			if i > s_actionsCount then
				changePage(1)
			end

			e_guarder:readdEvent("log-error", function()
				lError("action %d not found (from %d to %d, pages: %d)", i, fromIndex, toIndex, getPages())
			end)

			return
		end

		action:setVisible(fromIndex <= i and i <= toIndex)
	end
end

function _togglePageVisiblity(page)
	_toggleActionsVisibility((page - 1) * s_actionsCount + 1, page * s_actionsCount)
end

function _updateHealthProgress(health, maxHealth)
	local skipTransition

	if not health then
		if not p_playerHealth then
			return
		end

		health, maxHealth = unpack(p_playerHealth)
		skipTransition = true
	end

	local percent = health < maxHealth and math.min(math.ceil(health / maxHealth * 100), 99) or 100
	local healthColor = _getHealthColorByPercent(percent)

	if s_healthDisplay == HealthDisplay.Bar then
		e_healthBar:applyTransition("percent", percent, "0.2s cubic")

		if not e_healthBarOverlay.transitionColor or e_healthBarOverlay.transitionColor ~= healthColor then
			e_healthValue:applyTransition("icon-color", healthColor, "0.2s cubic")
			e_healthBarOverlay:applyTransition("image-color", healthColor, "0.2s cubic")

			e_healthBarOverlay.transitionColor = healthColor
		end
	elseif percent == 0 then
		e_healthIconOverlay:hide()
	else
		local baseHeight = e_healthIcon:getHeight()
		local height = math.floor(baseHeight * (percent / 100))

		e_healthIconOverlay:setHeight(math.clamp(height, 2, baseHeight))
		e_healthIconOverlay:setIconColor(healthColor)
		e_healthIconOverlay:show()
	end
end

function _getHealthColorByPercent(percent)
	for healthStage in ivalues(HealthColorByPercent) do
		if not healthStage.percent or percent >= healthStage.percent then
			return healthStage.color
		end
	end
end

function _onHealthChange(localPlayer, health, maxHealth)
	e_healthValue:setText(health)
	e_healthValue:setMinimumWidth(e_healthValue:getWidth())
	e_healthPanel:setTooltip(string.format("%d/%d", health, maxHealth))

	p_playerHealth = {
		health,
		maxHealth
	}

	if s_healthDisplay ~= HealthDisplay.Disabled then
		_updateHealthProgress(health, maxHealth)
	end
end

function _onLevelChange(localPlayer, value, percent, oldLevel, skipTransition)
	local text = tr("%s of experience left (%s%%)", tr(gameutil.getExpToAdvance(value, localPlayer:getExperience())), 100 - percent)

	if localPlayer.expSpeed ~= nil then
		local expPerHour = math.floor(localPlayer.expSpeed * 3600)

		if expPerHour > 0 then
			local nextLevelExp = gameutil.getExpForLevel(value + 1)
			local hoursLeft = (nextLevelExp - localPlayer:getExperience()) / expPerHour
			local minutesLeft = math.floor((hoursLeft - math.floor(hoursLeft)) * 60)

			hoursLeft = math.floor(hoursLeft)
			text = text .. "\n" .. tr("%s of experience per hour", tr(expPerHour))
			text = text .. "\n" .. tr("Next level in %d hours and %d minutes", hoursLeft, minutesLeft)
		end
	end

	e_level:setText(value)
	e_experienceBar:setTooltip(text)
	e_experienceBar:setText(string.format("%2d%%", percent))
	setExperienceBarPercent(percent, skipTransition)
	ActionbarProfiles.onLevelChange(value)

	if oldLevel and oldLevel < FOOD_MIN_LEVEL and value >= FOOD_MIN_LEVEL then
		_updateFoodConditionVisibility(value)
	end
end

function _onExperienceSpeed(localPlayer, expSpeed)
	_onLevelChange(localPlayer, localPlayer:getLevel(), localPlayer:getLevelPercent())
end

function _onRegionChange(localPlayer, region)
	local regionConfig = RegionConfig[region]

	if not regionConfig then
		e_level:setChecked(false)
		e_levelRegion:setVisible(false)

		return
	end

	e_level:setChecked(true)
	e_levelRegion:setVisible(true)
	e_levelRegion:setTooltip(tr("%s Region", regionConfig.region))
	e_levelRegion:setImageSource(regionConfig.icon)
end

function updateNightmareExtraLevel(level, factorLevel)
	e_nightmareLevel:setText(level)

	if factorLevel < 1 then
		hideNightmareExtraLevel()

		return
	end

	e_nightmareBonus:setText("(+" .. tostring(factorLevel) .. ")")
	e_nightmareBonus:show()
end

function hideNightmareExtraLevel()
	e_nightmareBonus:setText("")
	e_nightmareBonus:hide()
end

function _addMenuActionBarOptions(self, menu)
	local actionsHidden = not isMergedWithConsole() and self:hasCustomState("actionsHidden")

	if not isMergedWithConsole() then
		menu:addOption(actionsHidden and tr("Maximize") or tr("Minimize"), toggleActions)
	end

	if not actionsHidden then
		menu:addOption(self:isChanged() and tr("Show game actions") or tr("Hide game actions"), _toggleGameActions)
	end

	if p_legacy then
		menu:addOption(s_legacyMergedWithConsole and tr("Move to game screen") or tr("Remove from game screen"), function()
			if not modules.menu_game.isLegacyInterface() then
				return
			end

			s_legacyMergedWithConsole = not s_legacyMergedWithConsole

			modules.game_pokemoves.unmerge()
			updateLegacyStatus(true)
			modules.game_console.updateLegacyStatus(true)
		end)
		menu:addSeparator()
	end

	if getPages() + 10 < ACTION_PAGES_LIMIT then
		menu:addOption(tr("Add new page"), function()
			refreshPages(nil, true)
			changePage(getPages())
		end)
	end

	menu:addOption(tr("Edit profiles"), showProfiles)
	menu:addOption(tr("More options..."), function()
		modules.menu_options.showIn(tr("Interface"), tr("Action Bar"))
	end)
end

function _onAddItem(action, itemWidget, item)
	if itemWidget.isAction then
		switchActions(action, itemWidget)

		return true
	end

	local failed, showMessage = false, false

	if not item or not item:isItem() or itemWidget:getClassName() ~= "UIItem" or itemWidget:isVirtual() or item:getId() == action:getItemId() then
		failed = true
	elseif not canAddItem(item) then
		failed = true
		showMessage = true
	end

	if failed then
		if showMessage and modules.game_textmessage then
			modules.game_textmessage.displayFailureMessage(tr("You can't add this item."))
		end

		return showMessage
	end

	setActionItem(action, item:getId())
	refreshItemsConditions()

	return true
end

function _onDrop(self, draggedWidget)
	return _onAddItem(self, draggedWidget, draggedWidget.currentDragThing)
end

function _onActionKeyChange(actionIndex, newKey)
	e_actionBar:getChildByIndex(actionIndex):child("actionKey"):setText(newKey)
end

function _onActionSlotClick(action)
	if p_lastSlotClickButton == MouseButton.Left then
		useAction(action:getIndex(), true)
	end

	return true
end

function _onActionSlotMouseDown(action, mousePos, mouseButton)
	p_lastSlotClickButton = mouseButton

	if mouseButton ~= MouseButton.Right then
		return
	end

	local menu = e_styler:createWidget("PopupMenu", g_gameRootPanel)

	if action:getItemId() ~= 0 then
		menu:addOption(tr("Remove item"), function()
			setActionItem(action, 0)
			refreshItemsConditions()
		end)
	else
		menu:addOption(tr("Add item"), function()
			_startAddItem(action)
		end)
	end

	menu:addOption(tr("Change hotkey"), function()
		modules.game_hotkeys.beginReassignByAction(string.format("action%.2d", action:getIndex()), action.comboIndex or 1)
	end)
	menu:addSeparator()

	if action.useType == ActionUseType.Quick then
		menu:addOption(tr("Set to use with crosshair"), function()
			setActionUseType(action, ActionUseType.UseWith)
		end)
		menu:addOption(tr("Set to use on yourself"), function()
			setActionUseType(action, ActionUseType.Self)
		end)
		menu:addOption(tr("Set to use on your Pokémon"), function()
			setActionUseType(action, ActionUseType.Pokemon)
		end)
	elseif action.useType == ActionUseType.UseWith then
		menu:addOption(tr("Set to use with quick cast"), function()
			setActionUseType(action, ActionUseType.Quick)
		end)
		menu:addOption(tr("Set to use on yourself"), function()
			setActionUseType(action, ActionUseType.Self)
		end)
		menu:addOption(tr("Set to use on your Pokémon"), function()
			setActionUseType(action, ActionUseType.Pokemon)
		end)
	elseif action.useType == ActionUseType.Self then
		menu:addOption(tr("Set to use with quick cast"), function()
			setActionUseType(action, ActionUseType.Quick)
		end)
		menu:addOption(tr("Set to use with crosshair"), function()
			setActionUseType(action, ActionUseType.UseWith)
		end)
		menu:addOption(tr("Set to use on your Pokémon"), function()
			setActionUseType(action, ActionUseType.Pokemon)
		end)
	else
		menu:addOption(tr("Set to use with quick cast"), function()
			setActionUseType(action, ActionUseType.Quick)
		end)
		menu:addOption(tr("Set to use with crosshair"), function()
			setActionUseType(action, ActionUseType.UseWith)
		end)
		menu:addOption(tr("Set to use on yourself"), function()
			setActionUseType(action, ActionUseType.Self)
		end)
	end

	menu:addSeparator()
	_addMenuActionBarOptions(e_actionBarWindow, menu)
	menu:display(mousePos)

	return true
end

function _onActionBarCustomStateChange(self, state, on)
	if state ~= "actionsHidden" then
		return
	end

	e_guarder:addEvent(function()
		if modules.game_pokemoves then
			modules.game_pokemoves.onToggleActionBar(on)
		end
	end)
	e_showWindowButton:setChanged(on)
end

function _onActionBarGeometryChange(self, oldRect, newRect)
	if oldRect.height ~= newRect.height then
		updateStatusMargin()
	end
end

function _onActionBarMouseDown(self, mousePos, mouseButton)
	if p_interfacePhantom then
		return false
	end

	if mouseButton ~= MouseButton.Right then
		return true
	end

	local menu = e_styler:createWidget("PopupMenu", g_gameRootPanel)

	_addMenuActionBarOptions(self, menu)
	menu:display(mousePos)

	return true
end

function _onProfileInfo(localPlayer)
	local clan = Clans[localPlayer.clan or 11]
	local clanImage, isDefault = gameutil.getClanImage(clan)

	if not isDefault then
		e_clan:setImageSource(clanImage)
	else
		e_clan:setImageSource(e_clan.baseImage)
	end

	e_clan:setChecked(not isDefault)

	if not isDefault and ExperienceBarMargins[clan] then
		e_clan:setMarginLeft(ExperienceBarMargins[clan].clan)
		e_experienceBar:setMarginLeft(ExperienceBarMargins[clan].bar)
	else
		e_clan:setMarginLeft(e_clan.baseMarginLeft)
		e_experienceBar:setMarginLeft(e_experienceBar.baseMarginLeft)
	end

	_onInfoUpdate(localPlayer, localPlayer.bless or {})
end

function _onInfoUpdate(creature, params)
	local player = g_localPlayer

	if not player or player ~= creature then
		return
	end

	if params.info == "bless" then
		local blessType = params.value

		player.bless = params

		local color, tooltip, blessIcon

		if blessType == "normal" then
			color = "#7cecff"
			tooltip = tr("You are blessed.")
		elseif blessType == "plus" then
			color = "#36ecff"
			tooltip = tr("You are blessed plus.")

			e_blessIcon:setIconSource("@FontAwesome-normal-0.4em-xf067")

			blessIcon = true
		elseif blessType == "ultra" then
			color = "#00ffff"
			tooltip = tr("You are blessed ultra.")

			e_blessIcon:setIconSource("@FontAwesome-normal-0.4em-x55")

			blessIcon = true
		elseif blessType == "max" then
			color = "#00ffe5"
			tooltip = tr("You are blessed max.")

			e_blessIcon:setIconSource("@FontAwesome-normal-0.4em-x4d")

			blessIcon = true
		else
			color = "white"
			tooltip = player:getLevel() >= UNBLESSED_TOOLTIP_MIN_LEVEL and tr("You are not blessed.") or ""
		end

		e_level:setColor(color)
		e_level:setTooltip(tooltip)

		if blessIcon then
			e_blessIcon:setIconColor(color)
			e_blessIcon:show()
		else
			e_blessIcon:hide()
		end
	end
end

function useGameAction(actionIndex, isClick)
	local action = e_gameActions:getChildByIndex(actionIndex)

	if not action then
		return
	end

	if action.inventorySlot then
		local item = g_localPlayer:getInventoryItem(action.inventorySlot)

		if item:isMultiUse() then
			local useWith = true

			if action.useType == ActionUseType.Quick then
				local atThing = g_gameActions.getThingByMousePosition(g_mouse.getCursorPosition())

				if not atThing then
					if not isClick then
						return
					end
				else
					g_gameActions.useInventoryItemWith(item:getId(), atThing)

					useWith = false
				end
			end

			if useWith then
				g_gameActions.startUseWith(item)
			end
		else
			g_game.use(item)
		end
	elseif action.onUseCallback then
		action.onUseCallback()
	end

	_animateSlot(action, false)
end

function isFishing()
	return p_fishing
end

function getFishingRod()
	return e_fishingButton
end

function getPokedex()
	return e_pokedexButton
end

function onGameActionAssignKey(action, combo, index)
	local actionButton

	if action == "fishing" then
		actionButton = e_fishingButton
	elseif action == "pokedex" then
		actionButton = e_pokedexButton
	elseif action == "mobility" then
		actionButton = e_mobilityButton
	end

	if actionButton then
		actionButton:child("actionKey"):setText(gameutil.formatHotkey(combo))

		actionButton.comboIndex = index
	end
end

function _hideFishingPanel()
	if s_fishingDisplay ~= FishingDisplay.Always then
		e_fishingPanel:hide()
	end

	p_fishing = false
end

function _toggleGameActions()
	e_actionBarWindow:setChanged(not e_actionBarWindow:isChanged())
end

function _onGameActionSlotClick(action, mousePos, mouseButton)
	if mouseButton ~= MouseButton.Left then
		return
	end

	return useGameAction(action:getIndex(), true)
end

function _onGameActionSlotMouseDown(action, mousePos, mouseButton)
	if mouseButton ~= MouseButton.Right then
		return
	end

	local menu = e_styler:createWidget("PopupMenu", g_gameRootPanel)
	local actionByButton = {
		fishingButton = "startfishing",
		mobilityButton = "usemobility",
		pokedexButton = "usepokedex"
	}

	menu:addOption(tr("Change hotkey"), function()
		modules.game_hotkeys.beginReassignByAction(actionByButton[action:getId()], action.comboIndex or 1)
	end)

	if action.useType == ActionUseType.Quick then
		menu:addOption(tr("Set to use with crosshair"), function()
			setActionUseType(action, ActionUseType.UseWith, false, true)
		end)
	else
		menu:addOption(tr("Set to use with quick cast"), function()
			setActionUseType(action, ActionUseType.Quick, false, true)
		end)
	end

	menu:addSeparator()
	menu:addOption(tr("Hide game actions"), function()
		e_actionBarWindow:change()
	end)
	menu:display(mousePos)

	return true
end

function _onOutfitChange(creature, outfit)
	local function func()
		if creature ~= g_localPlayer or modules.game_tv.isWatching() then
			return
		end

		if table.find(FishingOutfits, outfit.type) then
			if s_fishingDisplay ~= FishingDisplay.Disabled then
				e_fishingPanel:show()
			end

			e_fishingButton:change()
			e_guarder:release("hide-fishing-panel")

			p_fishing = true
		elseif e_fishingButton:isChanged() then
			e_fishingButton:unchange()
			e_guarder:rescheduleEvent("hide-fishing-panel", function()
				_hideFishingPanel()
			end, FISHING_BAR_DISPLAY_TIME)
		end
	end

	e_guarder:addEvent(func)
end

function _onSkillChange(localPlayer, id, level, percent, oldLevel, oldPercent, skipTransition)
	if id == FISHING_SKILL_ID then
		e_fishingLevel:setText(level)
		e_fishingBar:setTooltip(tr("%s%% of experience left", 100 - percent))

		if skipTransition then
			e_fishingBar:setPercent(percent)
		else
			e_fishingBar:applyTransition("percent", percent, "500ms cubic")
		end
	end
end

function _onStaminaChange(localPlayer, stamina)
	local hours = math.floor(stamina / 60)
	local minutes = stamina % 60

	if minutes < 10 then
		minutes = "0" .. minutes
	end

	local percent = math.floor(100 * stamina / 3360)

	e_staminaBar:setTooltip(tr("You have %s percent", percent))
	e_staminaBar:setPercent(percent)
	e_stamina:setText(hours .. ":" .. minutes)
end

function _changeExperienceBar(nightmare)
	if nightmare and modules.game_nightmare and not s_nightmareDisplay then
		e_experienceBar:on()
		setExperienceBarPercent(e_nightmareBar:getPercent(), false)
	else
		e_experienceBar:off()
		_onLevelChange(g_localPlayer, g_localPlayer:getLevel(), g_localPlayer:getLevelPercent())
	end
end

function onNightmareEnter()
	activeNWProfile()

	if e_nwOptionWidget then
		e_nwOptionWidget:show()
	end

	e_nightmarePanel:setVisible(s_nightmareDisplay)
end

function onNightmareLeave()
	deactiveNWProfile()
	hideNightmareExtraLevel()

	if e_nwOptionWidget then
		e_nwOptionWidget:hide()
	end

	e_nightmarePanel:hide()
end

function onNightmareExperienceChange(exp, expToAdvance, percent)
	expToAdvance = tr(math.floor(expToAdvance))

	local formattedPercent = percent == 100 and 0 or math.max(1, math.floor(100 - percent))
	local tooltip = tr("%s of experience left (%s%%)", expToAdvance, formattedPercent)

	e_nightmareBar:setPercent(math.floor(percent))
	e_nightmareBar:setTooltip(tooltip)
end

function showMobilityButton(show)
	e_mobilityButton:setVisible(show)
	e_gameActions:setChecked(show)
end

function updateEnergy(identifier, energyConfig)
	local panel = getEnergyPanel(identifier)

	if not panel then
		return
	end

	local currentEnergy = energyConfig.playerEnergy
	local maxEnergy = energyConfig.maxEnergy
	local percent = maxEnergy > 0 and math.clamp(currentEnergy / maxEnergy * 100, 0, 100) or 0

	panel:rchild("bar"):applyTransition("percent", percent, "500ms cubic")
	panel:rchild("value"):setText(currentEnergy)
	setupEnergyTooltip(panel, energyConfig)
end

function getEnergyPanel(identifier)
	if identifier == "energy_blue" then
		return e_blueEnergyPanel
	elseif identifier == "energy_red" then
		return e_redEnergyPanel
	end
end

function onEnergiesChange(localPlayer, energies)
	if not energies then
		return
	end

	for identifier, energy in pairs(energies) do
		updateEnergy(identifier, energy)
	end
end

function onHoverEnergyBar(self, hovered)
	e_guarderEvents:release("energy-tooltip")

	local energies = g_localPlayer:getEnergies()
	local energyConfig = energies and energies[self.identifier]

	if not energyConfig or not hovered then
		return
	end

	e_guarderEvents:recycleEvent("energy-tooltip", function()
		setupEnergyTooltip(self, energyConfig)
	end, 500, true)
end

function setupEnergyTooltip(panel, energyConfig)
	local tooltip = modules.game_join_dungeon.getEnergyTooltip(energyConfig)

	panel:setTooltip(tooltip)
end
