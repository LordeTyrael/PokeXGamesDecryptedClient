-- chunkname: @/assets/modules/game_questlog/tracker.klua

local p_trackEffects = {
	sameFloor = {
		1595,
		1596,
		1597,
		1598,
		1599,
		1600,
		1601,
		1602,
		1603,
		1604,
		1605,
		1606,
		1607,
		1608,
		1609,
		1610
	},
	down = {
		1611,
		1612,
		1613,
		1614,
		1615,
		1616,
		1617,
		1618,
		1619,
		1620,
		1621,
		1622,
		1623,
		1624,
		1625,
		1626
	},
	up = {
		1627,
		1628,
		1629,
		1630,
		1631,
		1632,
		1633,
		1634,
		1635,
		1636,
		1637,
		1638,
		1639,
		1640,
		1641,
		1642
	}
}
local p_topMenu = modules.game_topmenu.getTopMenu()
local p_rightPanel = g_gameRootPanel:rchild("gameRightPanel")
local p_pokemonPanel = modules.game_pokemon.getPokemonPanel()
local p_rightAnchor
local p_npcTrackEffect = 1555
local p_trackedNpcCids = {}
local p_attachedNpcCid, p_trackerExactPositionEffect
local p_exactPositionEffectShown = false
local p_yellowFill = 1426128895
local p_blackBorder = 2852126720
local p_blackCenter = 3422552064
local p_customTrackerData = {}

function initTracker()
	e_questTrackerPanel = e_styler:createWidget("QuestTrackerPanel", g_gameRootPanel)

	e_guarder:acquire(e_questTrackerPanel)
	e_guarder:connect(g_game, "onItemCount", _onItemCount)
	e_guarder:connect(g_game, "onChangePokemonInterfacePosition", _updateTrackerRightAnchor)
	e_guarder:connect(g_game, "onStartWatchingTv", onStartWatchingTv)
	e_guarder:connect(g_game, "onStopWatchingTv", onStopWatchingTv)
	e_guarder:connect(g_game, "onAddPokemon", onAddPokemon)
	e_guarder:connect(g_game, "onRemovePokemon", onRemovePokemon)
	e_guarder:connect(g_gameRootPanel, "onGeometryChange", _adjustPosition)
	e_guarder:connect(p_topMenu, "onGeometryChange", _adjustPosition)
	e_guarder:connect(LocalPlayer, "onPositionChange", onPositionChange)
	e_guarder:connect(Creature, "onAppear", onAppear)
	e_guarder:connect(Creature, "onDisappear", onDisappear)

	p_trackerExactPositionEffect = Effect.create()

	p_trackerExactPositionEffect:setId(1541)
	p_trackerExactPositionEffect:setFixed(true)
	_updateTrackerRightAnchor(modules.game_pokemon.getInterfacePositionText())
end

function terminateTracker()
	local data = getTrackerData()

	for areas in values(data.areas) do
		for area in ivalues(areas) do
			local npc = getAreaNpc(area)

			removeNpcMovementTracker(npc)
		end
	end

	removeExactPositionTracker()
	removeNpcTrack()
end

function getQuestlogTrackerPanel()
	return e_questTrackerPanel
end

function onPositionChange(player, newPos, oldPos)
	if not oldPos then
		return
	end

	checkEnterAreas(player, newPos, oldPos)
	updateTrackerEffect()
end

function onNpcPositionChange(npc, newPos, oldPos)
	updateTrackerEffect()
end

function onAppear(creature)
	local data = getTrackerData()

	for areas in values(data.areas) do
		for area in ivalues(areas) do
			if area.npcCid == creature:getId() then
				addNpcMovementTracker(creature)

				return
			end
		end
	end
end

function onDisappear(creature)
	local data = getTrackerData()

	for areas in values(data.areas) do
		for area in ivalues(areas) do
			if area.npcCid == creature:getId() then
				removeNpcMovementTracker(creature)

				return
			end
		end
	end
end

function checkEnterAreas(player, newPos, oldPos)
	local data = getTrackerData()

	for questId, areas in pairs(data.areas) do
		for index, area in ipairs(areas) do
			if gameutil.isInRange(newPos, area.pos, area.radius) then
				if not gameutil.isInRange(oldPos, area.pos, area.radius) and area.notifyEnter then
					sendEnterArea(questId, area.pos, area.radius)
				end
			elseif gameutil.isInRange(oldPos, area.pos, area.radius) and area.notifyLeave then
				sendLeaveArea(questId, area.pos, area.radius)
			end
		end
	end
end

function updateTrackerEffect()
	local data = getTrackerData()

	if modules.game_tv.isWatching() or not data.currentTrackedId then
		return
	end

	local area = chooseNearestArea(data.currentTrackedId)

	if not area then
		return
	end

	local player = g_game.getLocalPlayer()
	local fromPos = player:getPosition()
	local center = area.pos
	local npc = getAreaNpc(area)

	if npc and npc:getPosition() then
		if gameutil.isInRange(fromPos, npc:getPosition(), 3) then
			removeArrowTracker(player)
			removeExactPositionTracker()
			addNpcTrack(npc)

			return
		else
			removeNpcTrack()

			center = npc:getPosition()
		end
	else
		removeNpcTrack()
	end

	if area.exactPositionRadius and gameutil.isInRange(fromPos, center, area.exactPositionRadius) then
		removeArrowTracker(player)
		addExactPositionTracker(center)

		return
	else
		removeExactPositionTracker()
	end

	if not area.keepArrowTracker and gameutil.isInRange(fromPos, center, area.radius) then
		removeArrowTracker(player)

		return
	end

	local trackerEffects = p_trackEffects.sameFloor

	if gameutil.isInRange(fromPos, center, 20, true) then
		if fromPos.z > center.z then
			trackerEffects = p_trackEffects.down
		elseif fromPos.z < center.z then
			trackerEffects = p_trackEffects.up
		end
	end

	local vector = {
		x = center.x - fromPos.x,
		y = center.y - fromPos.y
	}
	local angle = math.atan2(vector.y * -1, vector.x) * math.rad2deg * -1 + 90

	if angle < 0 then
		angle = angle + 360
	end

	local slices = 360 / #trackerEffects
	local index = math.min(#trackerEffects, math.round(angle / slices) + 1)
	local effectId = trackerEffects[index] + 1

	addArrowTracker(player, effectId)
end

function startTrackQuest(questId, requestUpdate)
	local data = getTrackerData()

	data.currentTrackedId = questId

	if requestUpdate then
		requestTrackerInfos(questId)
	end

	local areas = data.areas[questId]
	local panelInfo = data.panelInfo[questId]

	if areas then
		addMinimapCircles(areas)
		updateTrackerEffect()

		for area in values(areas) do
			local npc = getAreaNpc(area)

			addNpcMovementTracker(npc)
		end
	end

	if panelInfo then
		addQuestToTrackerPanel(questId, panelInfo)
	end
end

function chooseNearestArea(questId)
	local data = getTrackerData()
	local areas = data.areas[questId]

	if not areas or #areas == 0 then
		return
	end

	local player = g_game.getLocalPlayer()
	local fromPos = player:getPosition()
	local chosenArea = areas[1]
	local npc = getAreaNpc(chosenArea)
	local pos = npc and npc:getPosition() or chosenArea.pos
	local bestDistance = getDistanceScore(fromPos, pos)

	for index = 2, #areas do
		local area = areas[index]

		npc = getAreaNpc(area)
		pos = npc and npc:getPosition() or area.pos

		local dist = getDistanceScore(fromPos, pos)

		if dist < bestDistance then
			bestDistance = dist
			chosenArea = area
		end
	end

	return chosenArea
end

function addMinimapCircles(areas)
	for area in ivalues(areas) do
		g_minimap.addCircle(area.pos, area.radius, p_blackBorder, false)
		g_minimap.addCircle(area.pos, area.radius, p_yellowFill, true)
		g_minimap.addCircle(area.pos, 0, p_blackCenter, true)
	end
end

function removeMinimapCircles(areas)
	for area in ivalues(areas) do
		g_minimap.removeCircle(area.pos, area.radius, p_blackBorder, false)
		g_minimap.removeCircle(area.pos, area.radius, p_yellowFill, true)
		g_minimap.removeCircle(area.pos, 0, p_blackCenter, true)
	end
end

function addNpcMovementTracker(npc)
	if not npc or p_trackedNpcCids[npc:getId()] then
		return
	end

	p_trackedNpcCids[npc:getId()] = true

	connect(npc, "onPositionChange", onNpcPositionChange)
end

function removeNpcMovementTracker(npc)
	if not npc or not p_trackedNpcCids[npc:getId()] then
		return
	end

	p_trackedNpcCids[npc:getId()] = nil

	disconnect(npc, "onPositionChange", onNpcPositionChange)
end

function addNpcTrack(npc)
	local id = npc:getId()

	if id == p_attachedNpcCid then
		return
	end

	if p_attachedNpcCid then
		removeNpcTrack()
	end

	npc:addAttachedEffect(p_npcTrackEffect, 0, 0, true, AttachedEffectsMasks.Tracker)

	p_attachedNpcCid = id
end

function removeNpcTrack()
	if not p_attachedNpcCid then
		return
	end

	local npc = g_map.getCreatureById(p_attachedNpcCid)

	if npc then
		npc:removeAttachedEffect(AttachedEffectsMasks.Tracker)
	end

	p_attachedNpcCid = nil
end

function addExactPositionTracker(pos)
	if p_exactPositionEffectShown then
		if gameutil.isInRange(p_trackerExactPositionEffect:getPosition(), pos, 0) then
			return
		else
			removeExactPositionTracker()
		end
	end

	p_exactPositionEffectShown = true

	g_map.addThing(p_trackerExactPositionEffect, pos)
end

function removeExactPositionTracker()
	if not p_exactPositionEffectShown then
		return
	end

	g_map.removeThing(p_trackerExactPositionEffect)

	p_exactPositionEffectShown = false
end

function addArrowTracker(player, effectId)
	local data = getTrackerData()

	if data.currentTrackerEffectId == effectId then
		return
	end

	data.currentTrackerEffectId = effectId

	player:removeAttachedEffect(AttachedEffectsMasks.Tracker)
	player:addAttachedEffect(effectId, 1, 1, true, AttachedEffectsMasks.Tracker)
end

function removeArrowTracker(player)
	local data = getTrackerData()

	data.currentTrackerEffectId = nil

	player:removeAttachedEffect(AttachedEffectsMasks.Tracker)
end

function stopTracking()
	local data = getTrackerData()

	if not data.currentTrackedId then
		return
	end

	removeQuestFromTrackerPanel(data.currentTrackedId)

	local areas = data.areas[data.currentTrackedId]

	if not areas then
		return
	end

	local player = g_game.getLocalPlayer()

	removeNpcTrack()
	removeArrowTracker(player)
	removeMinimapCircles(areas)
	removeExactPositionTracker()

	for area in values(areas) do
		local npc = getAreaNpc(area)

		removeNpcMovementTracker(npc)
	end

	data.currentTrackedId = nil
end

function onCheckTracker(widget, checked)
	stopTracking()

	if not checked then
		sendUntrackQuest()

		return
	end

	local parentWidget = widget:getParent()

	for child in ivalues(parentWidget:getChildren()) do
		if child ~= widget then
			child:rchild("tracker"):uncheck()
		end
	end

	local questId = widget.id

	startTrackQuest(questId, true)
	sendTrackQuest(questId)
end

function parseTrackableQuests(quests)
	local data = getTrackerData()

	data.quests = {}

	for questId in ivalues(quests) do
		data.quests[questId] = true
	end
end

function parseTrackerInfos(questId, areas, panelInfo)
	local data = getTrackerData()
	local oldAreas = data.areas[questId]

	if oldAreas then
		removeMinimapCircles(oldAreas)
	end

	data.areas[questId] = {}
	data.panelInfo[questId] = {}

	if areas then
		for info in ivalues(areas) do
			table.insert(data.areas[questId], info)
		end
	end

	if panelInfo then
		data.panelInfo[questId] = panelInfo
	end

	data.quests[questId] = true

	if questId == data.currentTrackedId then
		stopTracking()
		startTrackQuest(questId, false)
	end
end

function deleteTrackerInfos()
	stopTracking()
	clearQuestTrackerPanel()

	local data = getTrackerData()

	data.quests = {}
	data.areas = {}
	data.panelInfo = {}
end

function setCanTrackQuest(questId, canTrack)
	local data = getTrackerData()

	data.quests[questId] = canTrack

	if not canTrack then
		if questId == data.currentTrackedId then
			stopTracking(true)
		end

		data.areas[questId] = nil
		data.panelInfo[questId] = nil
	end
end

function sendEnterArea(questId, pos, radius)
	g_game.sendExtended(AdditionalExtendedIds.Questlog, "enter-area", questId, pos, radius)
end

function sendLeaveArea(questId, pos, radius)
	g_game.sendExtended(AdditionalExtendedIds.Questlog, "leave-area", questId, pos, radius)
end

function sendItemGoalsCompleted(questId, completed)
	g_game.sendExtended(AdditionalExtendedIds.Questlog, "item-goals-completed", questId, completed)
end

function sendTrackQuest(questId)
	g_game.sendExtended(AdditionalExtendedIds.Questlog, "track-quest", questId)
end

function sendUntrackQuest()
	g_game.sendExtended(AdditionalExtendedIds.Questlog, "untrack-quest")
end

function requestTrackerInfos(questId)
	g_game.sendExtended(AdditionalExtendedIds.Questlog, "request-tracker-info", questId)
end

function getDistanceScore(from, to)
	local dx = math.abs(from.x - to.x)
	local dy = math.abs(from.y - to.y)
	local dz = math.abs(from.z - to.z) * 10

	return math.sqrt(dx^2 + dy^2 + dz^2)
end

function getAreaNpc(area)
	return area.npcCid and g_map.getCreatureById(area.npcCid)
end

function getTrackerData()
	if not _G.trackerData then
		_G.trackerData = {
			currentTrackerEffectId = nil,
			currentTrackedId = nil,
			quests = {},
			areas = {},
			panelInfo = {}
		}
	end

	return _G.trackerData
end

function addQuestToTrackerPanel(questId, panelInfo)
	if getQuestPanel(questId) then
		removeQuestFromTrackerPanel(questId)
	end

	local questPanel = e_styler:createWidget("QuestPanel", e_questTrackerPanel, string.format("questpanel-%s", questId))

	if panelInfo.title then
		local titleWidget = e_styler:createWidget("QuestTrackerTitle", questPanel, string.format("title-%s", questId))

		titleWidget:setText(panelInfo.title)

		questPanel.titleWidget = titleWidget
	end

	if panelInfo.description then
		local descriptionWidget = e_styler:createWidget("QuestTrackerDescription", questPanel, string.format("description-%s", questId))

		descriptionWidget:setText(panelInfo.description)

		questPanel.descriptionWidget = descriptionWidget
	end

	if panelInfo.goals then
		local goalsPanel = e_styler:createWidget("QuestTrackerGoals", questPanel, string.format("goals-%s", questId))

		goalsPanel.questId = questId
		goalsPanel.hasItemGoals = false
		goalsPanel.captureAmount = panelInfo.captureAmount

		if panelInfo.timeout or panelInfo.elapsedTime then
			local goalWidget = e_styler:createWidget("QuestTrackerTimeout", goalsPanel)

			goalWidget:rchild("timeTitle"):setChanged(panelInfo.elapsedTime)

			local timeoutPanel = goalWidget:rchild("timerText")
			local nowInSeconds = os.time()
			local timeoutGuarder = timeoutPanel:createOrGetGuarder()

			timeoutPanel.event = timeoutGuarder:cycleEvent(function()
				local time
				local currentTime = os.time()

				if panelInfo.elapsedTime then
					time = currentTime - nowInSeconds + panelInfo.elapsedTime
				else
					time = nowInSeconds + panelInfo.timeout - currentTime
				end

				timeoutPanel.time = time

				formatWidgetTime(timeoutPanel, time < 0 and 0 or time)

				if time < 0 then
					timeoutGuarder:release(timeoutPanel.event)

					timeoutPanel.event = nil
					timeoutPanel.time = 0
				end
			end, 100, true)
		end

		for goal in ivalues(panelInfo.goals) do
			local goalStyle = goal.text and "QuestTrackerTextGoal" or "QuestTrackerGoal"
			local goalWidget = e_styler:createWidget(goalStyle, goalsPanel)

			goalWidget.goal = goal

			local completed = goal.completed or false

			if goal.text then
				goalWidget:setText(goal.text)
			end

			if goal.item then
				goalsPanel.hasItemGoals = true

				goalWidget:setId(string.format("item-%d", goal.item))

				local itemWidget = goalWidget:rchild("item")

				itemWidget:setItemId(goal.item)

				goalWidget.item = goal.item

				local itemsCount = g_game.getItemsCount()
				local remaining = goal.count - (itemsCount[goal.item] or 0)

				completed = remaining <= 0 or goal.completed

				itemWidget:setShowCount(not completed)

				local item = itemWidget:getItem()

				if item:isStackable() then
					itemWidget:setItemCount(goal.count)
				end

				itemWidget:setOwnCount(remaining)
				itemWidget:show()
			elseif goal.outfit then
				goalWidget:setId(string.format("outfit-%s", goal.name))

				goalWidget.name = goal.name
				goalWidget.isTaskCount = goal.isTaskCount

				local creatureWidget = goalWidget:rchild("creature")

				creatureWidget:setOutfit(goal.outfit)

				completed = goal.remaining and goal.remaining <= 0 or goal.completed

				if goal.deliverPokemon then
					completed = modules.game_pokemon.hasPokemon(goal.name) or completed
					goalsPanel.hasItemGoals = true
				end

				if goal.isTaskCount then
					creatureWidget:setTextOffsetX(0)
					creatureWidget:setTextOffsetY(0)
					creatureWidget:setTextAlign(AlignmentFlag.Center)
					creatureWidget:setIconAlign(AlignmentFlag.Center)
				end

				if goal.showRemaining and not completed and goal.remaining then
					creatureWidget:setText(gameutil.formatThousands(goal.remaining))
				end

				creatureWidget:show()

				if goal.elements then
					local elementWidget = goalWidget:rchild("elementIcon")

					elementWidget:setVisible(true)
					elementWidget:setIconSource(gameutil.getElementImage(goal.elements[1]))

					if #goal.elements > 1 then
						local currentIndex = 1
						local guarder = elementWidget:createOrGetGuarder()

						guarder:cycleEvent(function()
							currentIndex = currentIndex % #goal.elements + 1

							local transition = elementWidget:applyTransition("opacity", 0.1, "300ms cubic")

							transition:setFinishedCallback(function()
								elementWidget:setIconSource(gameutil.getElementImage(goal.elements[currentIndex]))
								elementWidget:applyTransition("opacity", 1, "300ms cubic")
							end)
						end, 1000)
					end
				end

				if goal.isCatch then
					local pokeballWidget = goalWidget:rchild("pokeballIcon")

					pokeballWidget:setVisible(true)
				end
			end

			goalWidget:setChecked(completed)
		end

		goalsPanel:sort(SortOrder.Ascending, function(a, b)
			if a.isTaskCount or b.isTaskCount then
				return a.isTaskCount
			else
				if a.item and b.item then
					return a.item < b.item
				elseif a.name and b.name then
					return a.name < b.name
				end

				return a.name
			end
		end)
		_checkPanelCompletion(goalsPanel)
	end
end

function removeQuestFromTrackerPanel(questId)
	local questPanel = e_questTrackerPanel:child(string.format("questpanel-%s", questId))

	if not questPanel or questPanel:isDestroyed() then
		return
	end

	questPanel:destroy()
end

function clearQuestTrackerPanel()
	e_questTrackerPanel:destroyChildren()
end

function getQuestPanel(id)
	return e_questTrackerPanel:child(string.format("questpanel-%s", id))
end

function getItemGoal(panel, item)
	return panel:rchild(string.format("item-%d", item))
end

function getCreatureGoal(panel, name)
	return panel:rchild(string.format("outfit-%s", name))
end

function _onItemCount(id, count)
	for questPanel in ivalues(e_questTrackerPanel:getChildren()) do
		local goalWidget = getItemGoal(questPanel, id)

		if goalWidget then
			local goal = goalWidget.goal
			local itemWidget = goalWidget:rchild("item")
			local oldRemaining = itemWidget:getOwnCount()
			local remaining = goal.count - count
			local completed = remaining <= 0 or goal.completed

			itemWidget:setShowCount(not completed)
			itemWidget:setOwnCount(remaining)
			goalWidget:setChecked(completed)

			if remaining < oldRemaining then
				_animateGoalProgression(goalWidget)
			end

			_checkPanelCompletion(goalWidget:getParent())
		end
	end
end

function _updateCreature(questId, name, remaining)
	local data = getTrackerData()
	local panelInfo = data.panelInfo[questId]

	if panelInfo and panelInfo.goals then
		for goal in ivalues(panelInfo.goals) do
			if goal.name == name then
				goal.remaining = remaining

				break
			end
		end
	end

	local questPanel = getQuestPanel(questId)

	if not questPanel then
		return
	end

	local goalWidget = getCreatureGoal(questPanel, name)

	if not goalWidget then
		return
	end

	local goal = goalWidget.goal
	local creatureWidget = goalWidget:rchild("creature")
	local completed = remaining and remaining <= 0 or goal.completed

	if completed then
		creatureWidget:clearText()
	else
		creatureWidget:setText(gameutil.formatThousands(remaining))
	end

	goalWidget:setChecked(completed)
	_animateGoalProgression(goalWidget)
	_checkPanelCompletion(goalWidget:getParent())
end

function _animateGoalProgression(goalWidget)
	local widget = goalWidget:child("backgroundRect")

	if not widget then
		return
	end

	widget:forwardTransitions()

	local backgroundColor = colortostring(widget:getBackgroundColor())

	widget:applyAnimation("background-color", "200ms 1", OTMLNode.fromTable({
		backgroundColor,
		"pallet-blue-idle",
		backgroundColor,
		"pallet-blue-idle",
		backgroundColor
	}))
end

function _checkPanelCompletion(panel)
	local wasCompleted = panel:isChecked()
	local completed = true
	local captureAmount = panel.captureAmount
	local completedCount = 0

	for child in ivalues(panel:getChildren()) do
		if captureAmount then
			if child:isChecked() then
				completedCount = completedCount + 1
			end

			if captureAmount <= completedCount then
				completed = true

				break
			else
				completed = false
			end
		elseif not child:isChecked() then
			completed = false

			break
		end
	end

	if panel.hasItemGoals and completed ~= wasCompleted then
		sendItemGoalsCompleted(panel.questId, completed)
	end

	panel:setChecked(completed)
end

function _updateTrackerRightAnchor(pokemonPanelPosition)
	local newRightAnchor = p_rightPanel

	if pokemonPanelPosition == "topRight" then
		newRightAnchor = p_pokemonPanel
	end

	if newRightAnchor ~= p_rightAnchor then
		p_rightAnchor = newRightAnchor

		e_guarder:reconnect("rightAnchor", p_rightAnchor, "onGeometryChange", _adjustPosition)
		_adjustPosition()
	end
end

function _adjustPosition()
	local left = p_topMenu:getX() + p_topMenu:getWidth()
	local right = p_rightAnchor:getX()

	if right - left < e_questTrackerPanel.desiredWidth then
		_updateTrackerAnchors("Bottom")
	else
		_updateTrackerAnchors("Middle")
	end
end

function _updateTrackerAnchors(position)
	e_questTrackerPanel:breakAnchors()
	e_questTrackerPanel:addAnchor(AnchorEdge.Right, p_rightAnchor:getId(), AnchorEdge.Left)

	if position == "Middle" then
		e_questTrackerPanel:addAnchor(AnchorEdge.Top, "parent", AnchorEdge.Top)
		e_questTrackerPanel:addAnchor(AnchorEdge.Left, p_topMenu:getId(), AnchorEdge.Right)
	elseif position == "Bottom" then
		e_questTrackerPanel:addAnchor(AnchorEdge.Top, p_topMenu:getId(), AnchorEdge.Bottom)
		e_questTrackerPanel:setWidth(e_questTrackerPanel.desiredWidth)
	end
end

function _toggleMinimizeQuestPanel(minimizeWidget)
	local minimized = not minimizeWidget:isOn()

	minimizeWidget:setOn(minimized)

	local titleWidget = minimizeWidget:getParent()
	local questPanel = titleWidget:getParent()

	for child in ivalues(questPanel:getChildren()) do
		if child ~= titleWidget then
			child:setVisible(not minimized)
		end
	end
end

function _formatTime(timeInSeconds)
	local seconds = timeInSeconds % 60
	local remainingTime = (timeInSeconds - seconds) / 60
	local minutes = remainingTime % 60

	remainingTime = (remainingTime - minutes) / 60

	local hours = remainingTime % 60

	return hours, minutes, seconds
end

function formatWidgetTime(widget, timeInSeconds)
	local hours, minutes, seconds = _formatTime(timeInSeconds)

	widget:setText(string.format("%02d:%02d:%02d", hours, minutes, seconds))
end

function startCustomTracker(title, goals, duration, description, elapsedTime)
	p_customTrackerData = {}

	local questPanel = e_styler:createWidget("QuestPanel", e_questTrackerPanel, "customTracker")
	local titleWidget = e_styler:createWidget("QuestTrackerTitle", questPanel, "customTrackerTitle")

	titleWidget:setText(title)

	if description then
		local descriptionWidget = e_styler:createWidget("QuestTrackerDescription", questPanel, string.format("description-%s", title))

		descriptionWidget:setText(description)
	end

	local goalsPanel = e_styler:createWidget("QuestTrackerGoals", questPanel, "customTrackerGoals")

	for goal in ivalues(goals) do
		_createCustomGoal(goalsPanel, goal)

		p_customTrackerData[goal.goalId] = goal.remaining
	end

	if duration or elapsedTime then
		local goalWidget = e_styler:createWidget("QuestTrackerTimeout", questPanel)

		goalWidget:rchild("timeTitle"):setChanged(elapsedTime)

		local timeoutPanel = goalWidget:rchild("timerText")

		timeoutPanel:setText(title)

		local nowInSeconds = os.time()
		local timeoutGuarder = timeoutPanel:createOrGetGuarder()

		timeoutPanel.event = timeoutGuarder:cycleEvent(function()
			local time
			local currentTime = os.time()

			if elapsedTime then
				time = currentTime - nowInSeconds + elapsedTime
			else
				time = nowInSeconds + duration - currentTime
			end

			timeoutPanel.time = time

			formatWidgetTime(timeoutPanel, time < 0 and 0 or time)

			if time < 0 then
				timeoutGuarder:release(timeoutPanel.event)

				timeoutPanel.event = nil
				timeoutPanel.time = 0
			end
		end, 100, true)
	end
end

function _createCustomGoal(goalsPanel, goal)
	local goalStyle = "QuestTrackerGoal"
	local goalWidget = e_styler:createWidget(goalStyle, goalsPanel)

	goalWidget.goal = goal

	local completed = goal.completed or false

	goalWidget:setId(goal.goalId)

	if goal.visualId then
		goalWidget.visualId = goal.visualId

		local itemWidget = goalWidget:rchild("item")

		itemWidget:setItemId(goal.visualId)

		local remaining = goal.remaining

		completed = remaining <= 0 or goal.completed

		itemWidget:setShowCount(not completed)
		itemWidget:setOwnCount(remaining)
		itemWidget:show()
	elseif goal.outfit then
		goalWidget.outfit = goal.outfit

		local creatureWidget = goalWidget:rchild("creature")

		creatureWidget:setOutfit(goal.outfit)

		completed = goal.remaining and goal.remaining <= 0 or goal.completed

		if goal.isTaskCount then
			creatureWidget:setTextOffsetX(0)
			creatureWidget:setTextOffsetY(0)
			creatureWidget:setTextAlign(AlignmentFlag.Center)
			creatureWidget:setIconAlign(AlignmentFlag.Center)
		end

		if goal.showRemaining and not completed and goal.remaining then
			creatureWidget:setText(goal.remaining)
		end

		creatureWidget:show()

		if goal.isCatch then
			local pokeballWidget = goalWidget:rchild("pokeballIcon")

			pokeballWidget:setVisible(true)
		end
	end

	goalWidget:setChecked(completed)
end

function updateCustomTracker(goalId, remaining)
	local hasGoal = p_customTrackerData[goalId]
	local questPanel = e_questTrackerPanel:getChildById("customTracker")

	if not hasGoal or not questPanel then
		return
	end

	local goalsWidget = questPanel:getChildById("customTrackerGoals")
	local goalWidget = goalsWidget and goalsWidget:getChildById(goalId)

	if not goalsWidget or not goalWidget then
		return
	end

	local widget

	if goalWidget.outfit then
		widget = goalWidget:rchild("creature")
	elseif goalWidget.visualId then
		widget = goalWidget:rchild("item")
	end

	local goal = goalWidget.goal
	local completed = remaining and remaining <= 0 or goal.completed

	if completed then
		widget:clearText()
	else
		widget:setText(remaining)
	end

	goalWidget:setChecked(completed)
	_animateGoalProgression(goalWidget)
	_checkPanelCompletion(goalWidget:getParent())
end

function removeCustomTracker()
	p_customTrackerData = nil

	local questPanel = e_questTrackerPanel:getChildById("customTracker")

	if questPanel then
		questPanel:destroy()
	end
end

function onStartWatchingTv()
	local player = g_game.getLocalPlayer()

	removeArrowTracker(player)
end

function onStopWatchingTv()
	updateTrackerEffect()
end

function onAddPokemon(pokemonName)
	pokemonName = pokemonName:utf8lower()

	for questPanel in ivalues(e_questTrackerPanel:getChildren()) do
		local goalWidget = getCreatureGoal(questPanel, pokemonName)

		if goalWidget then
			local goal = goalWidget.goal

			if goal.deliverPokemon then
				local completed = true

				goalWidget:setChecked(completed)
				_animateGoalProgression(goalWidget)
				_checkPanelCompletion(goalWidget:getParent())
			end
		end
	end
end

function onRemovePokemon(pokemonName)
	pokemonName = pokemonName:utf8lower()

	for questPanel in ivalues(e_questTrackerPanel:getChildren()) do
		local goalWidget = getCreatureGoal(questPanel, pokemonName)

		if goalWidget then
			local goal = goalWidget.goal

			if goal.deliverPokemon then
				local completed = false

				goalWidget:setChecked(completed)
				_checkPanelCompletion(goalWidget:getParent())
			end
		end
	end
end
