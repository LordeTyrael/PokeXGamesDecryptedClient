-- chunkname: @/assets/modules/game_actionbar/conditions.klua

ActionbarConditions = {}

local p_opcode = AdditionalExtendedIds.ConditionIcons
local p_canShowFoodCondition = true

function ActionbarConditions.init()
	e_guarder:connect(LocalPlayer, "onConditionStart", onConditionStart)
	e_guarder:connect(LocalPlayer, "onConditionEnd", onConditionEnd)
	e_guarder:connect(LocalPlayer, "onConditionAdd", onConditionAdd)
	e_guarder:connect(LocalPlayer, "onConditionUpdate", onConditionUpdate)
	e_guarder:connect(LocalPlayer, "onConditionRemove", onConditionRemove)
	e_guarder:connect(g_game, "onDistinctItemsCount", onDistinctItemsCount)
	g_game.handleExtended(p_opcode, onReceiveOpCode)
end

function ActionbarConditions.terminate()
	g_game.unhandleExtended(p_opcode, onReceiveOpCode)
end

function ActionbarConditions.refresh()
	p_canShowFoodCondition = not g_game.isTgServer()

	addFoodIcon(true)
	addHeavyIcons()
	_updateIcon(true, "heavy", false)
	_updateIcon(true, "heavy-full", false)
end

function ActionbarConditions.onGameEnd()
	e_conditionBar:destroyChildren()
end

function onReceiveOpCode(params)
	local action = params.action

	if action == "add-icon" then
		local conditionInfo = ConditionInfo[params.type]

		if not conditionInfo then
			lError("condition not registered: " .. params.type .. ", it will be registered using default template")

			conditionInfo = table.copy(TEMPLATE_CONDITION_INFO)
			conditionInfo.tooltip = conditionInfo.tooltip:format(params.type)
			ConditionInfo[params.type] = conditionInfo
		elseif conditionInfo.ignore then
			return
		end

		local creature = g_map.getCreatureById(params.creatureId)

		if creature then
			creature:addCondition(params.id, params.type, params.time, params.tooltip or conditionInfo.tooltip, params.itemId)
		end
	elseif action == "update-icon" then
		local creature = g_map.getCreatureById(params.creatureId)

		if creature then
			creature:updateCondition(params.id, params.time)
		end
	elseif action == "remove-icon" then
		local creature = g_map.getCreatureById(params.creatureId)

		if creature then
			creature:removeCondition(params.id)
		end
	else
		lWarning("unhandled opcode " .. action)
	end
end

function onConditionStart(self, id, type, time)
	if type == 19 then
		_updateIcon(self == g_localPlayer, "food", false)
	end
end

function onConditionEnd(self, id, type)
	if type == 19 then
		_updateIcon(self == g_localPlayer, "food", p_canShowFoodCondition and g_localPlayer:getLevel() >= FOOD_MIN_LEVEL)
	end
end

function onConditionAdd(self, id, type, time, tooltip, itemId)
	if type == 19 then
		return
	end

	local isPlayer = self == g_localPlayer
	local iconId = string.format("%s-%s", self:getId(), id)
	local conditionInfo = ConditionInfo[type]

	if isPlayer and conditionInfo.showInQuestTracker then
		local trackerId = _getConditionTrackerId(id)

		modules.game_questlog.addQuestToTrackerPanel(trackerId, {
			title = tooltip,
			goals = {},
			timeout = time / 1000
		})
	elseif conditionInfo.isStatic or time <= 0 or time + 1 >= 4294967296 then
		_loadIcon(isPlayer, false, iconId, tooltip or conditionInfo.tooltip, type, itemId)
	else
		local oldIndex

		if not conditionInfo.stackById or conditionInfo.keepLongestDuration then
			local icon = _getIconByType(self, type)

			if icon then
				if conditionInfo.keepLongestDuration then
					local progressRect = icon:child("progressRect")

					if progressRect and progressRect.transitionEnd and time < progressRect.transitionEnd - g_clock.millis() then
						return
					end
				end

				oldIndex = icon:getIndex()

				icon:destroy()
			end
		end

		local icon = _addTempIcon(isPlayer, iconId, time, tooltip or conditionInfo.tooltip, type, itemId, id)

		if icon and oldIndex then
			local conditionBar = icon:getParent()

			oldIndex = math.min(oldIndex, conditionBar:getChildCount())

			conditionBar:moveChildToIndex(icon, oldIndex)
		end
	end
end

function onConditionUpdate(self, id, type, time, itemId)
	local isPlayer = self == g_localPlayer
	local conditionInfo = ConditionInfo[type]

	if isPlayer and conditionInfo.showInQuestTracker then
		local trackerId = _getConditionTrackerId(id)

		modules.game_questlog.addQuestToTrackerPanel(trackerId, {
			title = tooltip,
			goals = {},
			timeout = time / 1000
		})
	elseif isPlayer and itemId and type == CONDITION_ITEM_CD then
		local actions = getActionSlotsByItem(itemId)

		if actions then
			for action in ivalues(actions) do
				_animateCooldown(action, time * 1000, id)
			end
		end
	end

	if type == 19 then
		_updateIcon(isPlayer, "food", false)
	else
		_updateTempIcon(isPlayer, string.format("%s-%s", self:getId(), id), time, type)
	end
end

function onConditionRemove(self, id, type, itemId, force)
	if type == 19 then
		return
	end

	local isPlayer = self == g_localPlayer
	local conditionInfo = ConditionInfo[type]

	if isPlayer and conditionInfo.showInQuestTracker then
		local trackerId = _getConditionTrackerId(id)

		modules.game_questlog.removeQuestFromTrackerPanel(trackerId)
	elseif isPlayer and itemId and type == CONDITION_ITEM_CD then
		local actions = getActionSlotsByItem(itemId)

		if actions then
			for action in ivalues(actions) do
				_removeCooldown(action)
			end
		end
	end

	_removeTempIcon(isPlayer, string.format("%s-%s", self:getId(), id), force)
end

function onDistinctItemsCount(itemsCount)
	_updateIcon(true, "heavy", itemsCount >= 950 and itemsCount < 1000)
	_updateIcon(true, "heavy-full", itemsCount >= 1000)
end

function addFoodIcon(isPlayer)
	_loadIcon(isPlayer, false, "food", ConditionInfo[19].tooltip, 19)
	_updateIcon(isPlayer, "food", p_canShowFoodCondition and g_localPlayer:getLevel() >= FOOD_MIN_LEVEL)
end

function _updateFoodConditionVisibility(level)
	local creatures = {
		g_localPlayer,
		g_map.getCreatureById(g_localSummonId)
	}

	for creature in ivalues(creatures) do
		local visible = p_canShowFoodCondition and level >= FOOD_MIN_LEVEL and not creature:getConditionByType(CONDITION_FOOD)

		_updateIcon(creature == g_localPlayer, "food", visible)
	end
end

function addHeavyIcons(isPlayer)
	_loadIcon(true, false, "heavy", tr("You are carrying too many items.\nYour inventory will reach its maximum capacity soon."), CONDITION_ITEM_CD, 2853)
	_loadIcon(true, false, "heavy-full", tr("You are carrying too many items.\nYour inventory has reached its maximum capacity."), CONDITION_ITEM_DEBUFF, 2853)
end

function refreshItemsConditions()
	e_guarderEvents:addEvent(function()
		g_localPlayer:checkConditionAdd(onConditionAdd, true, function(condition, conditionId)
			if condition.itemId and condition.itemId > 0 then
				onConditionRemove(g_localPlayer, conditionId, condition.type, condition.itemId, true)

				return condition.time > 1
			end

			return false
		end)
	end)
end

function _loadIcon(isPlayer, isTemp, id, tooltip, type, itemId)
	local conditionBar = _getConditionBar(isPlayer)

	if not conditionBar then
		return false
	end

	local icon = conditionBar:child(id)

	if not icon then
		icon = e_styler:createWidget("ConditionSquare", conditionBar)

		icon:setId(id)
	end

	icon.conditionType = type
	icon.sortPriority = isTemp and 1 or 2

	local iconPath = CONDITION_PATH_PREFIX .. ConditionInfo[type].path
	local progressRect = icon:child("progressRect")

	progressRect:setIconSource(iconPath)
	progressRect:setTooltip(tooltip)

	if itemId and itemId > 0 then
		local item = icon:child("item")

		item:setItemId(itemId)
		item:show()
	end

	return icon
end

function _applyIconTransition(icon, time, type)
	if ConditionInfo[type].parseInSeconds then
		time = time * 1000
	end

	if icon.transition then
		icon.transition:cancel()

		icon.transition = nil
	end

	icon:child("progressRect").transitionEnd = g_clock.millis() + time

	icon:animateCooldown(time, function(self)
		_onIconTransitionEnd(self:getParent())
	end)
end

function _addTempIcon(isPlayer, id, time, tooltip, type, itemId, conditionId)
	if isPlayer and itemId and type == CONDITION_ITEM_CD then
		local actions = getActionSlotsByItem(itemId)

		if actions then
			for action in ivalues(actions) do
				_animateCooldown(action, time * 1000, conditionId)
			end

			return false
		end
	end

	local icon = _loadIcon(isPlayer, true, id, tooltip, type, itemId)

	if icon then
		_applyIconTransition(icon, time, type)
	end

	return icon
end

function _updateTempIcon(isPlayer, id, time, type)
	local conditionBar = _getConditionBar(isPlayer)

	if not conditionBar then
		return
	end

	local icon = conditionBar:child(id)

	if icon and not ConditionInfo[type].isStatic and time > 0 and time + 1 < 4294967296 then
		_applyIconTransition(icon, time, type)
	end
end

function _updateIcon(isPlayer, iconName, show)
	local conditionBar = _getConditionBar(isPlayer)

	if not conditionBar then
		return
	end

	local icon = conditionBar:child(iconName)

	if icon then
		icon:setChecked(show)
	end
end

function _removeTempIcon(isPlayer, id, force)
	local conditionBar = _getConditionBar(isPlayer)

	if not conditionBar then
		return
	end

	local icon = conditionBar:child(id)

	if icon then
		local transitionEnd = icon:child("progressRect").transitionEnd

		if force or not transitionEnd or transitionEnd - g_clock.millis() > 500 then
			icon:destroy()
		end
	end
end

function _getIconByType(self, type)
	local conditionBar = _getConditionBar(self == g_localPlayer)

	if not conditionBar then
		return
	end

	for icon in ivalues(conditionBar:getChildren()) do
		if icon.conditionType == type then
			return icon
		end
	end
end

function _getConditionBar(isPlayer)
	return isPlayer and e_conditionBar or modules.game_pokemoves and modules.game_pokemoves.getConditionBar()
end

function _getConditionTrackerId(id)
	return string.format("condition-tracker-%s", id)
end

function _onIconTransitionEnd(self)
	local info = self:getId():split("-")
	local creatureId, conditionId = info[1], info[2]

	if creatureId and conditionId then
		local creature = g_map.getCreatureById(creatureId)

		if creature then
			creature:removeCondition(conditionId)
		end
	end

	self:destroy()
end
