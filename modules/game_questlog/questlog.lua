-- chunkname: @/assets/modules/game_questlog/questlog.klua

local _parseDiscovers, _setupDiscovers, _setupCategoryCompletedPercent, _selectDiscover, _getSearchText, _sortDiscoversFunction, _getDiscoverCategory, _setupDiscoverWidget, _setupDiscoverInformation, _setupDiscoverRequirements, _setupDiscoverRewards, _setupDiscoverMoneyReward, _setupDiscoverExpReward, _setupDiscoverExtraReward, _setupDiscoverItemReward, _setupDiscoverRegions, _setupDiscoverQuestlogs, _populateQuestline, _setQuestlogMinimized, _isQuestlogMinimized, _isFavorited, _refreshDiscoverList, _onReceiveDiscoverInformation, _onReceiveQuestlineInformation, _selectPrevDiscover, _selectNextDiscover, _changeCategory, _createMapWidgets, _setupNPCButton, _updateMapWidgetPosition
local p_questlogNotificationType = "quest-log"
local p_discoverNotificationType = "discover"
local p_focusedDiscover, p_focusedDiscoverId, p_focusedQuestlog, p_discoverFullMapWidget, p_minimapWidget
local p_favorites = {}
local p_minimizedQuestlogs = {}
local p_discovers = {}
local p_panelByCategory = {}
local p_discoversMapping = {}
local p_questlogsMapping = {}
local p_discoversByQuestlogMapping = {}
local p_mapWidgets = {}
local p_mustRequestQuestlog = true
local p_shouldCreateMapWidgets = true
local p_isDiscoverOnFullMap = false
local p_mapRequest = false
local p_playerGuid

function init()
	e_styler = g_styler:fork("questlog")

	e_styler:import("tracker")

	e_discoverWindow = e_styler:createWidget("DiscoverWindow", g_gameRootPanel)
	p_minimapWidget = modules.game_minimap.getMinimapWidget()
	e_guarder = guarder.new(e_discoverWindow)

	e_guarder:connect(g_game, "onGameEnd", offline)
	e_guarder:connect(modules.game_notification, "onNotificationReceive", onNotificationReceive)
	e_guarder:connect(p_minimapWidget, "onCameraFloorChange", onCameraFloorChange)

	p_discoverFullMapWidget = modules.game_minimap.getDiscoverTabContent()

	g_game.handleExtended(AdditionalExtendedIds.Questlog, onReceiveOpCode)
	e_discoverBody:bindKeyPress("Tab", function()
		if e_searchEdit:isFocused() then
			e_searchEdit:unfocus()
		else
			e_searchEdit:focus()
		end
	end)
	e_discoverBody:bindKeyPress("Up", _selectPrevDiscover)
	e_discoverBody:bindKeyPress("Down", _selectNextDiscover)

	p_favorites = g_settings.getTable("discovers-favorites") or {}
	p_minimizedQuestlogs = g_settings.getTable("discover-minimized-questlogs") or {}

	initTracker()

	for i = 1, 300 do
		local widget = e_styler:createWidget("NPCButtonPlaceholder")

		table.insert(p_mapWidgets, widget)
	end
end

function terminate()
	p_minimapWidget:removeAlternativeWidgetsByTag("discover")
	terminateTracker()
	e_guarder:destroy()
	g_game.unhandleExtended(AdditionalExtendedIds.Questlog, onReceiveOpCode)
	g_settings.set("discovers-favorites", p_favorites)
	g_settings.set("discover-minimized-questlogs", p_minimizedQuestlogs)
end

function offline()
	deleteTrackerInfos()
	hideDiscoverInformation()
	hide()

	p_shouldCreateMapWidgets = true
	p_mustRequestQuestlog = true
	p_discovers = {}
	p_panelByCategory = {}
	p_discoversMapping = {}
	p_questlogsMapping = {}
	p_discoversByQuestlogMapping = {}
end

function show()
	if p_mapRequest then
		p_mapRequest = false

		showDiscoverOnMap()

		return
	end

	e_discoverWindow:raiseActivate()
	e_discoverBody:focusChild()
	getTopMenuButton():setOn(true)
	modules.game_topmenu.deactivateIcon("questLogButton")
	_refreshDiscoverList()

	if p_focusedDiscover then
		_selectDiscover(p_focusedDiscover)
	end
end

function hide()
	e_discoverWindow:hide()
	getTopMenuButton():setOn(false)
end

function hideDiscoverInformation()
	p_focusedDiscover = nil
	p_focusedDiscoverId = nil
	p_focusedQuestlog = nil

	e_discoverLabel:setText(tr("Select a mission."))
	e_discoverInfo:hide()
end

function toggle()
	if e_discoverWindow:isVisible() then
		hide()
	elseif p_mustRequestQuestlog then
		g_game.requestQuestLog()
	else
		show()
	end
end

function getTopMenuButton()
	return modules.game_topmenu.getButton("questLogButton")
end

function onNotificationReceive(params)
	local type = params.type

	if type == p_questlogNotificationType then
		addQuestLogNotification(params)

		return true
	elseif type == p_discoverNotificationType then
		addDiscoverNotification(params)

		return true
	end
end

function addDiscoverNotification(params)
	local widget = modules.game_notification.getNotification(params.type)

	if widget then
		widget:dismiss(true)
	end

	local function callback()
		if p_mustRequestQuestlog then
			g_game.requestQuestLog()
		else
			show()
		end
	end

	if not e_discoverWindow:isVisible() then
		modules.game_topmenu.activateIcon("questLogButton")
	end

	e_guarder:readdEvent("discover", function()
		widget = modules.game_notification.addNotificationId(params.type, params.title, params.description, params.icon, params.duration, callback)
		widget.params = params
	end)
end

function addQuestLogNotification(params)
	local widget = modules.game_notification.getNotification(params.type)

	if widget then
		widget:dismiss(true)
	end

	local function callback()
		local discoverWidget = p_discoversByQuestlogMapping[params.questIndex]

		if discoverWidget then
			p_focusedDiscoverId = discoverWidget.discover.id
			p_focusedDiscover = discoverWidget
		else
			p_focusedQuestlog = params.questIndex
		end

		g_game.requestQuestLog()
	end

	if not e_discoverWindow:isVisible() then
		modules.game_topmenu.activateIcon("questLogButton")
	end

	e_guarder:readdEvent("quest-log", function()
		widget = modules.game_notification.addNotificationId(params.type, params.title, params.description, params.icon, params.duration, callback)
		widget.params = params
	end)
end

function onReceiveOpCode(params)
	local action = params.action

	if action == "tracker-infos" then
		local currentTrackedId = params.currentTrackedId
		local quests = params.quests

		parseTrackableQuests(quests)

		if currentTrackedId then
			startTrackQuest(currentTrackedId, true)
		end
	elseif action == "delete-tracker-info" then
		deleteTrackerInfos()
	elseif action == "update-tracked-id" then
		local data = getTrackerData()
		local oldTrackedId = data.currentTrackedId
		local newTrackedId = params.currentTrackedId

		if oldTrackedId ~= newTrackedId then
			stopTracking()

			if newTrackedId then
				startTrackQuest(newTrackedId, true)
			end
		end

		if params.tempTracker then
			data.tempId = oldTrackedId
		end
	elseif action == "update-tracker-infos" then
		local questId = params.questId
		local areas = params.areas
		local panelInfo = params.panelInfo
		local canTrack = params.canTrack

		if canTrack then
			parseTrackerInfos(questId, areas, panelInfo)
		else
			setCanTrackQuest(questId, canTrack)
		end
	elseif action == "update-tracker-panel" then
		local questId = params.questId
		local name = params.name
		local remaining = params.remaining

		_updateCreature(questId, name, remaining)
	elseif action == "stop-temp-tracker" then
		local data = getTrackerData()
		local oldTempId = data.tempId
		local currentTrackedId = data.currentTrackedId

		removeCustomTracker()

		if oldTempId and oldTempId ~= currentTrackedId then
			stopTracking()
			startTrackQuest(oldTempId, true)
			sendTrackQuest(oldTempId)
		end

		data.tempId = nil
	elseif action == "start-custom-tracker" then
		local title = params.title
		local goals = params.goals
		local duration = params.duration
		local description = params.description
		local elapsedTime = params.elapsedTime
		local data = getTrackerData()
		local oldTrackedId = data.currentTrackedId

		stopTracking()

		data.tempId = oldTrackedId

		removeCustomTracker()
		startCustomTracker(title, goals, duration, description, elapsedTime)
	elseif action == "update-custom-tracker" then
		local goalId = params.goalId
		local remaining = params.remaining

		updateCustomTracker(goalId, remaining)
	elseif action == "discover-regions" then
		_setupDiscoverRegions(params.regions, params.currentRegion)
	elseif action == "discovers-data" then
		_parseDiscovers(params.discovers, params.first, params.last)
	elseif action == "discover-information" then
		_onReceiveDiscoverInformation(params)
	elseif action == "questline-information" then
		_onReceiveQuestlineInformation(params)
	elseif action == "player-guid" then
		p_playerGuid = tostring(params.playerGuid)
	elseif action == "clear-discovers-cache" then
		p_mustRequestQuestlog = true
		p_shouldCreateMapWidgets = true

		if e_discoverWindow:isVisible() then
			g_game.requestQuestLog()
		end
	else
		lWarning("Unhandled opcode %s.", tostring(action))
	end
end

function _parseDiscovers(discovers, first, last)
	if first then
		p_discovers = {}
	end

	for discover in ivalues(discovers) do
		table.insert(p_discovers, discover)
	end

	if last then
		_setupDiscovers(p_discovers)
	end
end

function _setupDiscovers(discovers)
	p_mustRequestQuestlog = false
	p_panelByCategory = {}

	e_discoverContainer:destroyChildren()
	e_discoverContainer:setLayoutUpdatesEnabled(false)

	if table.empty(discovers) then
		show()

		return
	end

	local completedsByCategory = {}

	for discover in ivalues(discovers) do
		local categoryPanel = _getDiscoverCategory(discover)
		local category = discover.category
		local widget = e_styler:createWidget("DiscoverPlaceholder", categoryPanel.container)

		widget:setId(discover.id)
		widget:setCustomState("journey", category == "journey")

		widget.discover = discover
		widget.category = category
		widget.searchText = _getSearchText(discover)
		discover.widget = widget
		p_discoversMapping[discover.id] = widget

		if discover.questlogs then
			for questlog in ivalues(discover.questlogs) do
				p_discoversByQuestlogMapping[questlog] = widget
			end

			if not completedsByCategory[category] then
				completedsByCategory[category] = {
					totalAmount = 0,
					completedAmount = 0
				}
			end

			completedsByCategory[category].totalAmount = completedsByCategory[category].totalAmount + 1

			if discover.hasCompleted then
				completedsByCategory[category].completedAmount = completedsByCategory[category].completedAmount + 1
			end
		elseif discover.name then
			p_discoversByQuestlogMapping[discover.id] = widget
		end
	end

	e_discoverContainer:sort(SortOrder.Ascending, function(a, b)
		return CategoriesSortOrder[a.category] < CategoriesSortOrder[b.category]
	end)

	for category, panel in pairs(p_panelByCategory) do
		panel.container:sort(SortOrder.Ascending, _sortDiscoversFunction)
		_setupCategoryCompletedPercent(panel, completedsByCategory[category])
	end

	if p_focusedQuestlog and p_discoversByQuestlogMapping[p_focusedQuestlog] then
		p_focusedDiscoverId = p_discoversByQuestlogMapping[p_focusedQuestlog].discover.id
		p_focusedQuestlog = nil
	end

	local data = getTrackerData()
	local trackedId = data.currentTrackedId

	if p_focusedDiscoverId and p_discoversMapping[p_focusedDiscoverId] then
		_selectDiscover(p_discoversMapping[p_focusedDiscoverId])
	elseif trackedId and p_discoversByQuestlogMapping[trackedId] then
		_selectDiscover(p_discoversByQuestlogMapping[trackedId])
	end

	show()
	_refreshDiscoverList()
	e_discoverContainer:setLayoutUpdatesEnabled(true)
end

function _setupCategoryCompletedPercent(categoryPanel, completeds)
	local completedPercentLabel = categoryPanel:rchild("completedPercent")

	if not completeds then
		completedPercentLabel:clearText()

		return
	end

	local percent = math.floor(completeds.completedAmount / completeds.totalAmount * 100)

	completedPercentLabel:setText(string.format(completedPercentLabel.baseText, percent))
	categoryPanel:rchild("completedPercent"):setVisible(e_showCompleteButton:isChecked())
end

function _getSearchText(discover)
	local title = discover.title or discover.name or ""
	local description = discover.description or ""
	local npcName = discover.npcName or ""
	local str = string.format("%s-%s-%s", title, description, npcName):lower()

	return str
end

function _sortDiscoversFunction(a, b)
	local discoverA = a.discover
	local discoverB = b.discover

	if not discoverA then
		return false
	end

	if not discoverB then
		return true
	end

	if discoverA.new ~= discoverB.new then
		return discoverA.new == true
	end

	local aFav = _isFavorited(discoverA.id)
	local bFav = _isFavorited(discoverB.id)

	if aFav ~= bFav then
		return aFav
	end

	local aCompleted = discoverA.hasCompleted
	local bCompleted = discoverB.hasCompleted

	if aCompleted ~= bCompleted then
		return not aCompleted
	end

	local aStarted = discoverA.hasStarted
	local bStarted = discoverB.hasStarted

	if aStarted ~= bStarted then
		return aStarted
	end

	local aPending = discoverA.hasPendingTask
	local bPending = discoverB.hasPendingTask

	if aPending ~= bPending then
		return aPending
	end

	local levelA = discoverA.requirements and discoverA.requirements.level
	local levelB = discoverB.requirements and discoverB.requirements.level

	if levelA or levelB then
		if not levelA then
			return false
		end

		if not levelB then
			return true
		end

		if levelA ~= levelB then
			return levelB < levelA
		end
	end

	local NWLevelA = discoverA.requirements and discoverA.requirements.NWLevel
	local NWLevelB = discoverB.requirements and discoverB.requirements.NWLevel

	if NWLevelA or NWLevelB then
		if not NWLevelA then
			return false
		end

		if not NWLevelB then
			return true
		end

		if NWLevelA ~= NWLevelB then
			return NWLevelB < NWLevelA
		end
	end

	local nameA = discoverA.title or discoverA.name
	local nameB = discoverB.title or discoverB.name

	return nameA < nameB
end

function _getDiscoverCategory(discover)
	local category = discover.category

	if not category or not CategoriesAssets[category] then
		category = "uncategorized"
		discover.category = category
	end

	if not p_panelByCategory[category] then
		local categoryPanel = e_styler:createWidget("DiscoverCategory", e_discoverContainer)
		local categoryAssets = CategoriesAssets[category]
		local header = categoryPanel:rchild("header")

		header:rchild("text"):setText(categoryAssets.name)
		header:setImageSource(categoryAssets.header)
		header:rchild("infoIcon"):setTooltip(categoryAssets.infoText)

		categoryPanel.container = categoryPanel:rchild("container")
		categoryPanel.category = category
		p_panelByCategory[category] = categoryPanel

		return categoryPanel
	end

	return p_panelByCategory[category]
end

function onDiscoverFirstDraw(self)
	self:setLayoutUpdatesEnabled(false)

	local style = self.discover.category == "journey" and "JourneyDiscoverWidget" or "DiscoverWidget"

	self:mergeStyle(e_styler:getStyle(style))

	local dummy = e_styler:createWidget(style)

	dummy:getLayout():disableUpdates()

	for child in ivalues(dummy:getChildren()) do
		child:setParent(self, true)
	end

	dummy:destroy()
	_setupDiscoverWidget(self, self.discover)
	self:setLayoutUpdatesEnabled(true)
end

function _setupDiscoverWidget(self, discover)
	local categoryAssets = CategoriesAssets[discover.category]

	if discover.category == "journey" then
		self:rchild("npcStarter"):setText(discover.npcName)
		self:rchild("banner"):setImageSource(string.format("images/banners/%s", discover.banner))
		self:rchild("new"):setVisible(discover.new)
	else
		self:rchild("background"):setBackgroundColor(categoryAssets.backgroundColor)
		self:rchild("fade"):setImageSource(categoryAssets.fade)
	end

	if discover.hasCompleted or discover.hasStarted then
		self:change()
		self:setChecked(discover.hasCompleted)
		self:rchild("status"):setCustomState("pendingTask", discover.hasPendingTask)
	end

	local titleLabel = self:rchild("title")

	if gameutil.formatWidgetTextWithDots(titleLabel, discover.title or discover.name) then
		connect(titleLabel, "onGeometryChange", function()
			gameutil.formatWidgetTextWithDots(titleLabel, discover.title or discover.name)
		end)
	end

	self:rchild("favoriteButton"):setChecked(_isFavorited(discover.id))
end

function _setupDiscoverInformation()
	e_discoverInfo:show()

	local info = p_focusedDiscover.discover

	e_discoverLabel:clearText()
	e_discoverInfo:rchild("discoverTitle"):setText(info.title or info.name)
	e_discoverInfo:setChecked(info.hasCompleted)

	local npcPanel = e_discoverInfo:rchild("npcPanel")

	npcPanel:setVisible(info.npcName and not info.parsedQuestlogs)

	local backgroundColor = CategoriesAssets[info.category].backgroundColor

	if info.npcName then
		npcPanel:rchild("outfitPanel"):setImageColor(backgroundColor)
		npcPanel:rchild("outfit"):setOutfit(info.npcOutfit)
		npcPanel:rchild("name"):setText(info.npcName)
		npcPanel:setOn(not info.requirements or table.empty(info.requirements))

		if info.requirements and not table.empty(info.requirements) then
			_setupDiscoverRequirements(info, npcPanel)
		end
	end

	local descriptionPanel = e_discoverInfo:rchild("descriptionPanel")

	descriptionPanel:setVisible(info.description)

	if info.description then
		local descriptionHtml = descriptionPanel:rchild("html")

		descriptionHtml:clearText()
		descriptionHtml:setHeight(1)

		local description = info.description
		local periodicTypeMessage = info.periodicTypeMessage or info.periodicType and MessageByPeriodicType[info.periodicType]

		if periodicTypeMessage then
			description = string.format("%s<br><highlight>%s</highlight>", description, periodicTypeMessage)
		end

		descriptionHtml:setHTML(description)
		descriptionPanel:setChanged(info.parsedQuestlogs)
	end

	local rewardsPanel = e_discoverInfo:rchild("rewardsPanel")
	local hasRewards = info.rewards and not table.empty(info.rewards)

	rewardsPanel:setVisible(hasRewards)
	e_discoverInfo:setChanged(not hasRewards)

	if hasRewards then
		_setupDiscoverRewards(info, rewardsPanel)
	end

	local questlogPanel = e_discoverInfo:rchild("questlogPanel")

	questlogPanel:setVisible(info.parsedQuestlogs)

	if info.parsedQuestlogs then
		_setupDiscoverQuestlogs(info.parsedQuestlogs, questlogPanel)
	end
end

function _setupDiscoverRequirements(info, npcPanel)
	local requirements = info.requirements
	local texts = {}

	if requirements.level then
		table.insert(texts, string.format("%s %s", tr("Level"), requirements.level))
	end

	if requirements.maxLevel then
		table.insert(texts, string.format("%s %s", tr("Max Level"), requirements.maxLevel))
	end

	if requirements.NWLevel then
		table.insert(texts, string.format("%s %s", tr("Nightmare Level"), requirements.NWLevel))
	end

	if requirements.professionLevel then
		table.insert(texts, string.format("%s %s", tr("Profession Level"), requirements.professionLevel))
	end

	if requirements.extra then
		for extra in ivalues(requirements.extra) do
			table.insert(texts, extra)
		end
	end

	if requirements.discovers then
		for discover in ivalues(requirements.discovers) do
			table.insert(texts, string.format("<a id=\"discover\" href=\"%s\">%s</a>", discover.id, discover.name))
		end
	end

	if requirements.achievements then
		for achievement in ivalues(requirements.achievements) do
			local title = string.format(achievement.title, gameutil.intToRoman(achievement.step))

			table.insert(texts, string.format("<a id=\"achievement\" href=\"%s\">%s</a>", achievement.category, title))
		end
	end

	npcPanel:rchild("requirementsHtml"):setHTML(table.concat(texts, ", "))
end

function _setupDiscoverRewards(info, rewardsPanel)
	local rewards = info.rewards
	local container = rewardsPanel:rchild("container")

	rewardsPanel:rchild("containerScrollBar"):reset()
	container:destroyChildren()
	container:setChecked(info.hasCompleted)

	if rewards.expTooltip or rewards.exp then
		_setupDiscoverExpReward(container, "exp_normal", rewards.exp, rewards.expTooltip)
	end

	if rewards.NWExpTooltip or rewards.NWExp then
		_setupDiscoverExpReward(container, "exp_nw", rewards.NWExp, rewards.NWExpTooltip)
	end

	if rewards.overMaxLevelExp then
		_setupDiscoverExpReward(container, "exp_over", rewards.overMaxLevelExp)
	end

	if rewards.fishingExp then
		_setupDiscoverExpReward(container, "exp_fishing", rewards.fishingExp)
	end

	if rewards.extra then
		for reward in ivalues(rewards.extra) do
			if reward.icon == "money" then
				_setupDiscoverMoneyReward(container, reward.text)
			else
				_setupDiscoverExtraReward(container, reward.icon, reward.text)
			end
		end
	end

	if rewards.items then
		for reward in ivalues(rewards.items) do
			if MoneyItemIdsValue[reward.itemId] then
				local value = MoneyItemIdsValue[reward.itemId]

				_setupDiscoverMoneyReward(container, value * (reward.amount or reward.count) * 100, reward.tooltip)
			else
				_setupDiscoverItemReward(container, reward)
			end
		end
	end

	if rewards.outfits then
		for reward in ivalues(rewards.outfits) do
			local widget = e_styler:createWidget("DiscoverReward", container)
			local outfit = widget:rchild("outfit")

			outfit:setOutfit({
				type = reward.type
			})

			local tooltip

			if reward.tooltip then
				tooltip = reward.tooltip
			elseif not string.find(reward.name:lower(), "outfit", 1, true) then
				tooltip = string.format("%s Outfit", reward.name)
			else
				tooltip = reward.name
			end

			outfit:setTooltip(tooltip)
			outfit:show()
		end
	end

	container:sort(SortOrder.Ascending, function(a, b)
		local orderA = a.order or 0
		local orderB = b.order or 0

		return orderB < orderA
	end)
	rewardsPanel:rchild("title"):setChecked(container:getChildCount() > 1)
end

function _setupDiscoverMoneyReward(container, value, tooltip)
	local id = string.format("reward-money")
	local widgetById = container:getChildById(id)

	if widgetById then
		value = value + widgetById.value
		tooltip = widgetById.tooltip or tooltip

		widgetById:destroy()
	end

	local widget = e_styler:createWidget("DiscoverMoneyReward", container)
	local item = widget:rchild("item")
	local textLabel = widget:rchild("text")

	widget:setId(id)

	local parsedTooltip = widget.tooltip or tooltip

	if parsedTooltip then
		textLabel.guarder = e_guarder
		widget.tooltip = parsedTooltip

		gameutil.formatWidgetTextWithDotsVertical(textLabel, parsedTooltip, nil, true)
		e_guarder:addEvent(function()
			local textPaddingRect = textLabel:getTextPaddingRect()
			local textSize = textLabel:getTextSize()

			if textSize.width < textPaddingRect.width then
				textLabel:setWidth(textSize.width)
			end
		end)
	else
		widget.value = (widget.value or 0) + value

		local textValue = math.floor(widget.value / 100)

		textLabel:setTextWrap(false)
		textLabel:change()
		textLabel:setText(tr(textValue))
		textLabel:setTooltip(gameutil.formatPreciseMoney(widget.value))

		widget.order = 2
	end
end

function _setupDiscoverExpReward(container, icon, value, tooltip)
	local widget = e_styler:createWidget("DiscoverExpReward", container)
	local image = widget:rchild("image")
	local iconPath = "images/icons/" .. icon
	local textLabel = widget:rchild("text")

	if iconPath and g_resources.guessFileExists(iconPath, "png") then
		image:setImageSource("images/icons/" .. icon)
	else
		image:setImageSource("images/icons/reward")
	end

	local sufix

	if icon == "exp_normal" then
		sufix = "Exp"
	elseif icon == "exp_nw" then
		sufix = "NW Exp"
	elseif icon == "exp_over" then
		sufix = "Improved Exp"
	elseif icon == "exp_fishing" then
		sufix = "Fishing Exp"
	end

	if tooltip then
		textLabel.guarder = e_guarder

		textLabel:setText(tooltip)
		gameutil.formatWidgetTextWithDotsVertical(textLabel, tooltip, nil, true)
		e_guarder:addEvent(function()
			local textPaddingRect = textLabel:getTextPaddingRect()
			local textSize = textLabel:getTextSize()

			if textSize.width < textPaddingRect.width then
				textLabel:setWidth(textSize.width)
			end
		end)
	else
		textLabel:setTextWrap(false)
		textLabel:setText(tr(value))
		textLabel:setTooltip(string.format("%s %s", tr(value), sufix))

		local textPaddingRect = textLabel:getTextPaddingRect()
		local textSize = textLabel:getTextSize()

		if textSize.width > textPaddingRect.width then
			textLabel:change()
		end
	end

	widget.order = 3
end

function _setupDiscoverExtraReward(container, icon, text, tooltip)
	local widget = e_styler:createWidget("DiscoverExtraReward", container)
	local image = widget:rchild("image")
	local iconPath = "images/icons/" .. icon
	local textLabel = widget:rchild("text")

	if iconPath and g_resources.guessFileExists(iconPath, "png") then
		image:setImageSource("images/icons/" .. icon)
		textLabel:setTooltip(tooltip)
	else
		image:setImageSource("images/icons/reward")
	end

	widget.order = 1
	textLabel.guarder = e_guarder

	gameutil.formatWidgetTextWithDotsVertical(textLabel, text, nil, true)
	e_guarder:addEvent(function()
		local textPaddingRect = textLabel:getTextPaddingRect()
		local textSize = textLabel:getTextSize()

		if textSize.width < textPaddingRect.width then
			textLabel:setWidth(math.min(textPaddingRect.width, textSize.width + 5))
		end
	end)
end

function _setupDiscoverItemReward(container, reward)
	local id = string.format("item-%s-%s", reward.itemId, reward.unique)
	local widget = container:getChildById(id) or e_styler:createWidget("DiscoverReward", container)
	local amount = (widget.amount or 0) + (reward.amount or reward.count or 1)

	widget:setId(id)
	widget:setChanged(reward.unique)

	widget.amount = amount

	local item = widget:rchild("item")

	item:show()
	item:setItemId(reward.itemId)

	local realItem = item:getItem()

	if realItem:isStackable() then
		item:setItemCount(amount)
	elseif amount > 1 then
		item:setOwnCount(amount)
	end

	if reward.tooltip or reward.pokemonName then
		item.hideLook = true

		item:setTooltip(reward.tooltip or reward.pokemonName)

		if reward.tooltip then
			local infoIcon = widget:rchild("infoIcon")

			infoIcon:show()
			infoIcon:setTooltip(reward.tooltip)
		end
	end
end

function _setupDiscoverRegions(regions, currentRegion)
	local comboBoxes = {
		e_regionsComboBox,
		p_discoverFullMapWidget:rchild("regionsComboBox")
	}

	for comboBox in ivalues(comboBoxes) do
		comboBox:clearOptions()
		comboBox:addOption(tr("All"), "all")

		for region in ivalues(regions) do
			comboBox:addOption(region.name, region.id)
		end

		if currentRegion then
			comboBox:setCurrentOptionByData(currentRegion)
		end
	end
end

function _setupDiscoverQuestlogs(questlogs, container)
	local data = getTrackerData()

	container:destroyChildren()

	for questlog in ivalues(questlogs) do
		local index = questlog.index
		local questlogWidget = e_styler:createWidget("DiscoverQuestlog", container)
		local header = questlogWidget:rchild("header")
		local tracker = header:rchild("tracker")

		header:rchild("text"):setText(questlog.title)
		header:rchild("completeText"):setVisible(questlog.hasCompleted)
		tracker:setVisible(not questlog.hasCompleted)
		tracker:setChecked(data.currentTrackedId == index)
		tracker:recursiveForwardTransitions()
		questlogWidget:setChanged(questlog.questline and not _isQuestlogMinimized(questlog.id))

		questlog.widget = questlogWidget
		questlogWidget.id = index
		questlogWidget.parsedQuestlog = questlog
		p_questlogsMapping[index] = questlog

		if questlog.questline then
			_populateQuestline(questlogWidget, questlog.questline)
		end
	end
end

function _populateQuestline(questlogWidget)
	local container = questlogWidget:rchild("container")

	container:destroyChildren()

	for line in ivalues(questlogWidget.parsedQuestlog.questline) do
		local questlineWidget = e_styler:createWidget("DiscoverQuestline", container)

		questlineWidget:rchild("title"):setText(line.title)
		questlineWidget:rchild("description"):setText(line.description)
		questlineWidget:rchild("completed"):setVisible(line.hasCompleted)
	end
end

function _selectDiscover(discoverWidget, skipCentralization)
	if p_focusedDiscover then
		p_focusedDiscover:unfocus()

		p_focusedDiscover = nil
		p_focusedDiscoverId = nil
	end

	if not discoverWidget then
		hideDiscoverInformation()

		return
	end

	local categoryPanel = p_panelByCategory[discoverWidget.category]

	if not categoryPanel then
		return
	end

	toggleCategory(categoryPanel, true)

	p_focusedDiscover = discoverWidget
	p_focusedDiscoverId = discoverWidget:getId()

	categoryPanel.container:focusChild(discoverWidget)
	e_discoverContainer:ensureChildVisible(discoverWidget)
	e_guarder:scheduleEvent(function()
		e_discoverContainer:ensureChildVisible(discoverWidget)
	end, 10)
	e_discoverInfo:hide()
	e_discoverLabel:setText(tr("Loading mission..."))
	e_guarder:scheduleEvent(function()
		local requestDetails = p_mustRequestQuestlog or not discoverWidget.hasDetails

		g_game.sendExtended(AdditionalExtendedIds.Questlog, "request-discover-information", p_focusedDiscoverId, requestDetails)
	end, 100)

	if p_isDiscoverOnFullMap then
		showFocusedDiscoverLocation(skipCentralization)
	end
end

function onChildFocusChangeCategoryContainerPanel(self, focusedChild, oldFocusedChild, reason)
	if focusedChild == oldFocusedChild or p_focusedDiscover == focusedChild then
		return
	end

	if focusedChild and focusedChild.category then
		_selectDiscover(focusedChild)
	end
end

function toggleCategory(categoryPanel, force)
	local category = categoryPanel.category
	local toggleButton = categoryPanel:rchild("toggleButton")

	toggleButton:setChecked(force or not toggleButton:isChecked())
	categoryPanel:rchild("container"):setVisible(force or toggleButton:isChecked())
end

function toggleCategoryButton(id)
	local button = e_categoryButtonsPanel:rchild(id)

	if not button then
		return
	end

	button:setChecked(not button:isChecked())

	local fullMapWidget = modules.game_minimap.getFullMapWindow()
	local fullMapCategoryPanel = fullMapWidget:rchild("discoverCategoriesPanel")

	fullMapCategoryPanel:rchild(id):setChecked(button:isChecked())
	_refreshDiscoverList()
end

function toggleShowExploration()
	e_showExplorationButton:setChecked(not e_showExplorationButton:isChecked())
	p_discoverFullMapWidget:rchild("showExplorationButton"):setChecked(e_showExplorationButton:isChecked())
	_refreshDiscoverList()
end

function toggleShowComplete()
	e_showCompleteButton:setChecked(not e_showCompleteButton:isChecked())

	local showComplete = e_showCompleteButton:isChecked()

	p_discoverFullMapWidget:rchild("showCompleteButton"):setChecked(showComplete)
	_refreshDiscoverList()

	for categoryPanel in values(p_panelByCategory) do
		categoryPanel:rchild("completedPercent"):setVisible(showComplete)
	end
end

function toggleFavorites()
	e_favoriteButton:setChecked(not e_favoriteButton:isChecked())
	p_discoverFullMapWidget:rchild("favoriteButton"):setChecked(e_favoriteButton:isChecked())
	_refreshDiscoverList()
end

function toggleLimitByLevel(checked)
	if checked ~= nil then
		e_limitByLevelBox:setChecked(checked)
	else
		p_discoverFullMapWidget:rchild("limitByLevelBox"):setChecked(e_limitByLevelBox:isChecked())
	end

	_refreshDiscoverList()
end

function onRegionEdit(data, mustChange)
	if mustChange then
		e_regionsComboBox:setCurrentOptionByData(data)
	else
		p_discoverFullMapWidget:rchild("regionsComboBox"):setCurrentOptionByData(data)
	end

	_refreshDiscoverList()
end

function onSearchTextEdit(text, mustChange)
	if mustChange then
		e_searchEdit:setText(text)
	else
		p_discoverFullMapWidget:rchild("searchEdit"):setText(text)
	end

	e_guarder:rescheduleEvent("search-filter", function()
		_refreshDiscoverList(true)
	end, 200)
end

function toggleQuestlog(self)
	self:setChanged(not self:isChanged())

	local isExpanded = self:isChanged()
	local parsedQuestlog = self.parsedQuestlog

	if parsedQuestlog then
		_setQuestlogMinimized(parsedQuestlog.id, not isExpanded)
	end

	if isExpanded then
		if parsedQuestlog and parsedQuestlog.questline then
			_populateQuestline(self)
		else
			g_game.sendExtended(AdditionalExtendedIds.Questlog, "request-questline-information", self.id)
		end
	end
end

function _setQuestlogMinimized(questlogId, minimized)
	if not minimized then
		p_minimizedQuestlogs[questlogId] = nil
	else
		p_minimizedQuestlogs[questlogId] = true
	end
end

function _isQuestlogMinimized(questlogId)
	return p_minimizedQuestlogs[questlogId]
end

function setFavorited(self)
	self:setChecked(not self:isChecked())

	local parent = self:getParent():getParent()
	local id = parent:getId()

	if self:isChecked() then
		if not p_favorites[p_playerGuid] then
			p_favorites[p_playerGuid] = {}
		end

		p_favorites[p_playerGuid][id] = true
	elseif p_favorites[p_playerGuid] then
		p_favorites[p_playerGuid][id] = nil
	end

	if p_favorites[p_playerGuid] and table.empty(p_favorites[p_playerGuid]) then
		p_favorites[p_playerGuid] = nil
	end

	if e_favoriteButton:isChecked() then
		_refreshDiscoverList()
	end

	local categoryPanel = parent.category and p_panelByCategory[parent.category]

	if categoryPanel then
		categoryPanel.container:sort(SortOrder.Ascending, _sortDiscoversFunction)
	end
end

function _isFavorited(id)
	return p_favorites[p_playerGuid] and p_favorites[p_playerGuid][id]
end

function onElementClickRequirementsLabel(widget, tag, id, url)
	if id == "discover" then
		local discover = p_discoversMapping[url]

		if discover then
			_selectDiscover(discover)
		else
			g_game.displayErrorBox(tr("Required mission not found."))
		end
	elseif id == "achievement" then
		modules.game_profile.Achievements.showCategory(url)
	end

	return true
end

function _refreshDiscoverList(expandCategory)
	local region = e_regionsComboBox:getCurrentOption().data
	local text = e_searchEdit:getText():trim():lower()
	local limitByLevel = e_limitByLevelBox:isChecked()
	local level = g_localPlayer:getLevel()
	local NWLevel = g_localPlayer:getNightmareLevel() or 0
	local showFavorites = e_favoriteButton:isChecked()
	local showComplete = e_showCompleteButton:isChecked()
	local showExploration = e_showExplorationButton:isChecked()

	for category, panel in pairs(p_panelByCategory) do
		local container = panel.container

		for child in ivalues(container:getChildren()) do
			local shouldShow = true
			local info = child.discover
			local requirements = info.requirements

			if region ~= "all" and info.region ~= region and (info.region ~= "general" or region ~= "kanto" and region ~= "johto" and region ~= "general") then
				shouldShow = false
			elseif text ~= "" and not string.find(child.searchText, text, 1, true) then
				shouldShow = false
			elseif limitByLevel and requirements and (requirements.level and level < requirements.level or requirements.NWLevel and NWLevel < requirements.NWLevel or requirements.maxLevel and level > requirements.maxLevel) then
				shouldShow = false
			elseif showFavorites and not _isFavorited(child:getId()) then
				shouldShow = false
			elseif not showComplete and info.hasCompleted then
				shouldShow = false
			elseif not showExploration and not info.hasStarted then
				shouldShow = false
			end

			local activatedCategories = {}

			for button in ivalues(e_categoryButtonsPanel:getChildren()) do
				if button:isChecked() then
					for category in ivalues(button.categories) do
						activatedCategories[category] = true
					end
				end
			end

			if not table.empty(activatedCategories) and not activatedCategories[info.category] then
				shouldShow = false
			end

			child:setVisible(shouldShow)

			local mapWidget = child.mapWidget

			if mapWidget and p_isDiscoverOnFullMap then
				mapWidget:setCustomState("alternativeOn", shouldShow)
			end
		end

		if container:getChildVisibleCount() > 0 then
			panel:show()

			if expandCategory then
				toggleCategory(panel, true)
			end
		else
			panel:hide()
		end
	end

	if p_focusedDiscover and not p_focusedDiscover:isExplicitlyVisible() then
		hideDiscoverInformation()
	end
end

function _onReceiveDiscoverInformation(info)
	local id = info.id

	if p_focusedDiscoverId ~= id then
		return
	end

	id = tonumber(id) or id

	local widget = p_discoversMapping[id]

	if not widget then
		e_discoverLabel:setText(tr("Mission not found."))

		return
	end

	info.action = nil
	widget.hasDetails = true

	table.merge(widget.discover, info)
	_setupDiscoverInformation()
end

function _onReceiveQuestlineInformation(info)
	local questlog = p_questlogsMapping[info.id]

	if not questlog then
		return
	end

	questlog.questline = info.questline

	local widget = questlog.widget

	if widget and not widget:isDestroyed() and widget:isVisible() then
		_populateQuestline(widget)
	end
end

function _selectPrevDiscover()
	if not p_focusedDiscover then
		return
	end

	local categoryPanel = p_panelByCategory[p_focusedDiscover.category]
	local container = categoryPanel:rchild("container")
	local focusedChild = container:getFocusedChild()

	container:focusPreviousChild(FocusReason.Keyboard)

	if container:getFocusedChild() == focusedChild then
		_changeCategory(categoryPanel, -1)
	end
end

function _selectNextDiscover()
	if not p_focusedDiscover then
		return
	end

	local categoryPanel = p_panelByCategory[p_focusedDiscover.category]
	local container = categoryPanel:rchild("container")
	local focusedChild = container:getFocusedChild()

	container:focusNextChild(FocusReason.Keyboard)

	if container:getFocusedChild() == focusedChild then
		_changeCategory(categoryPanel, 1)
	end
end

function _changeCategory(currentCategory, increment)
	local childCount = e_discoverContainer:getChildCount()
	local currentIndex = currentCategory:getIndex()
	local newIndex = currentIndex

	repeat
		newIndex = newIndex + increment
		newIndex = (newIndex - 1) % childCount + 1
	until e_discoverContainer:getChildByIndex(newIndex):isExplicitlyVisible() or newIndex == currentIndex

	local category = e_discoverContainer:getChildByIndex(newIndex)
	local container = category:rchild("container")

	if increment >= 1 then
		container:focusNextChild(FocusReason.Keyboard)
	else
		container:focusPreviousChild(FocusReason.Keyboard)
	end
end

function _createMapWidgets()
	local cameraPos = p_minimapWidget:getCameraPosition()

	p_minimapWidget:setLayoutUpdatesEnabled(false)

	local index = 1

	for discover in ivalues(p_discovers) do
		if discover.pos then
			local widget = p_mapWidgets[index]

			if not widget then
				widget = e_styler:createWidget("NPCButtonPlaceholder")

				table.insert(p_mapWidgets, widget)
			end

			local discoverWidget = discover.widget

			discoverWidget.mapWidget = widget
			widget.discover = discover
			widget.discoverWidget = discoverWidget

			local pos = {
				x = discover.pos.x,
				y = discover.pos.y,
				z = cameraPos.z
			}

			if p_minimapWidget:hasChild(widget) then
				widget.pos = pos
			else
				p_minimapWidget:addAlternativeWidget(widget, pos, nil, nil, nil, "discover")
			end

			if widget.alreadySetup then
				_setupNPCButton(widget)
			end

			index = index + 1
		end
	end

	for i = index, #p_mapWidgets do
		local mapWidget = p_mapWidgets[i]

		if p_minimapWidget:hasChild(mapWidget) then
			mapWidget:setCustomState("alternativeOn", false)
		end
	end

	p_minimapWidget:setLayoutUpdatesEnabled(true)

	p_shouldCreateMapWidgets = false
end

function onNPCButtonFirstDraw(self)
	self:setLayoutUpdatesEnabled(false)
	self:mergeStyle(e_styler:getStyle("NPCButton"))

	local dummy = e_styler:createWidget("NPCButton")

	dummy:getLayout():disableUpdates()

	for child in ivalues(dummy:getChildren()) do
		child:setParent(self, true)
	end

	dummy:destroy()
	_setupNPCButton(self)
	self:setLayoutUpdatesEnabled(true)
end

function _setupNPCButton(self)
	local discover = self.discover

	self:setImageColor(CategoriesAssets[discover.category].backgroundColor)
	self:rchild("outfit"):setOutfit(discover.npcOutfit)
	self:setTooltip(discover.title or discover.name)

	self.alreadySetup = true

	_updateMapWidgetPosition(self)
end

function onClickNpcButton(self)
	_selectDiscover(self.discoverWidget, true)
	show()
end

function onCameraFloorChange(minimap, cameraPos)
	if not p_isDiscoverOnFullMap then
		return
	end

	local widgets = minimap:getAlternativeWidgetsByTag("discover")

	for widget in ivalues(widgets) do
		_updateMapWidgetPosition(widget, cameraPos)
	end
end

function _updateMapWidgetPosition(widget, cameraPos)
	cameraPos = cameraPos or p_minimapWidget:getCameraPosition()

	local pos = widget.discover.pos
	local floorDistance = pos.z - cameraPos.z
	local topArrow = widget:rchild("topArrow")
	local bottomArrow = widget:rchild("bottomArrow")

	if topArrow and bottomArrow then
		topArrow:setVisible(floorDistance < 0)
		bottomArrow:setVisible(floorDistance > 0)
	end

	local mapPos = {
		x = pos.x,
		y = pos.y,
		z = cameraPos.z
	}

	widget.pos = mapPos

	p_minimapWidget:centerInPosition(widget, mapPos)
end

function showFocusedDiscoverLocation(skipCentralization)
	if not p_focusedDiscover or not p_focusedDiscover.discover.pos then
		return
	end

	if not p_isDiscoverOnFullMap then
		modules.game_minimap.showFullMap()
		modules.game_minimap.focusDiscoverTab()
	end

	if skipCentralization then
		return
	end

	local mapWidget = p_focusedDiscover and p_focusedDiscover.mapWidget

	if not mapWidget then
		return
	end

	_updateMapWidgetPosition(mapWidget)
	p_minimapWidget:moveToPosition(p_focusedDiscover.discover.pos)
	p_minimapWidget:raiseChild(mapWidget)
	mapWidget:focus()
end

function showDiscoverOnMap()
	e_discoverContainer:setParent(p_discoverFullMapWidget, true)
	e_discoverScrollBar:setParent(p_discoverFullMapWidget, true)
	e_discoverContainer:setMarginLeft("10sp")
	e_guarder:acquireMany(e_discoverContainer, e_discoverScrollBar)

	p_isDiscoverOnFullMap = true

	if p_mustRequestQuestlog then
		p_mapRequest = true

		g_game.requestQuestLog()

		return
	end

	if p_shouldCreateMapWidgets then
		_createMapWidgets()
	else
		for widget in ivalues(p_minimapWidget:getAlternativeWidgetsByTag("discover")) do
			if widget.alreadySetup then
				_updateMapWidgetPosition(widget)
			end
		end
	end

	e_guarder:addEvent(_refreshDiscoverList)
end

function hideDiscoverOnMap()
	e_discoverContainer:setParent(e_discoverBody, true)
	e_discoverScrollBar:setParent(e_discoverBody, true)
	e_discoverContainer:setMarginLeft("1sp")
	e_guarder:remove(e_discoverContainer)
	e_guarder:remove(e_discoverScrollBar)

	p_isDiscoverOnFullMap = false

	p_minimapWidget:setAlternativeWidgetsVisible(false, "discover")
end
