-- chunkname: @/assets/modules/game_gamepass/gamepass.klua

local p_pass, p_playerLevel
local p_themePrefix = ""
local p_passesInfos, p_passMissions
local p_opcode = AdditionalExtendedIds.GamePass
local themes = {
	["easter-togepi"] = "EasterTogepi",
	johto = "Johto",
	["halloween-bulba"] = "HalloweenBulba",
	["new-server"] = "NewServer",
	["easter-blastoise"] = "EasterBlastoise",
	["easter-lopunny"] = "EasterLopunny"
}

function init()
	e_styler = g_styler:fork("widgets")

	e_styler:import("gamepass")

	for theme in values(themes) do
		local themeFile = "themes/" .. theme:utf8lower()

		if g_resources.guessFileExists(themeFile, "lui") then
			e_styler:import(themeFile)
		end
	end

	e_gamePassWindow = e_styler:createWidget("GamePassWindow", g_gameRootPanel)
	e_gamePassWindowBody = e_gamePassWindow:rchild("windowBody")
	e_timeRemainingLabel = e_gamePassWindow:rchild("timeRemainingLabel")
	e_passLevelLabel = e_gamePassWindow:rchild("passLevelLabel")
	e_passProgress = e_gamePassWindow:rchild("passProgress")
	e_buyButton = e_gamePassWindow:rchild("buyButton")
	e_claimOldButton = e_gamePassWindow:rchild("claimOldButton")
	e_loadingPanel = e_gamePassWindow:rchild("loadingPanel")
	e_noPassPanel = e_gamePassWindow:rchild("noPassPanel")
	e_tabBar = e_gamePassWindow:rchild("tabBar")
	e_tabBarContent = e_gamePassWindow:rchild("tabBarContent")
	e_guarder = guarder.new(e_gamePassWindow)

	e_guarder:connect(g_game, "onGameEnd", offline)
	e_guarder:connect(modules.game_notification, "onNotificationReceive", onNotificationReceive)

	e_guarderEvents = guarder.new()

	g_game.handleExtended(p_opcode, _onReceiveOpCode)
end

function terminate()
	g_game.unhandleExtended(p_opcode, _onReceiveOpCode)
	e_guarder:destroy()
	e_guarderEvents:destroy()
end

function offline()
	updateTopMenuButtonVisible(false)
	close()

	p_pass = nil
	p_playerLevel = nil
	p_themePrefix = ""
	p_passesInfos = nil
	p_passMissions = nil

	if e_landingPagePanel then
		e_landingPagePanel:destroy()

		e_landingPagePanel = nil
	end
end

function onNotificationReceive(params)
	if params.type ~= "game-pass" then
		return
	end

	e_guarder:readdEvent("gamepass-notification", function()
		addGamePassNotification(params)
	end)

	return true
end

function open()
	e_gamePassWindow:raiseActivate()
	getTopMenuButton():on()

	if not p_pass then
		g_game.sendExtended(p_opcode, "request-passes")
		setupLoading()
	end

	g_game.sendExtended(p_opcode, "request-update")
end

function close()
	getTopMenuButton():off()
	e_gamePassWindow:hide()
	e_guarderEvents:releaseAll()
end

function toggle()
	if e_gamePassWindow:isVisible() then
		close()
	else
		open()
	end
end

function _onReceiveOpCode(params)
	if params.action == "pass-available" then
		updateTopMenuButtonVisible(params.available)
	elseif params.action == "pass-info" then
		updatePass(params)
	elseif params.action == "update-info" then
		updateInformation(params)
	elseif params.action == "update-missions" then
		parseMissions(params)
	end
end

function updateTopMenuButtonVisible(visible)
	getTopMenuButton():mergeStyle(OTMLNode.fromTable({
		visible = visible
	}))
end

function getTopMenuButton()
	return modules.game_topmenu.getButton("gamePassButton")
end

function setupLoading()
	e_loadingPanel:show()
	e_timeRemainingLabel:setText("--")
end

function updatePass(params)
	p_pass = params

	local id = params.id or 0
	local name = params.name or tr("Game Pass")
	local skipLandingPage = g_settings.getBoolean(string.format("gamepass-%s-%s", id, g_account:getSettingsHash()), false) or id == 0

	updateTheme()

	local windowTitleWidget = e_gamePassWindow:rchild("windowHeader")

	windowTitleWidget:setText(name)
	e_claimOldButton:setVisible(params.hasOldPass)

	if not skipLandingPage then
		showLandingPage()
		g_settings.setBoolean(string.format("gamepass-%s-%s", id, g_account:getSettingsHash()), true)
	end

	populatePasses()
	e_loadingPanel:hide()
end

function updateInformation(params)
	local exp = params.experience or 0
	local expPerLevel = p_pass.expPerLevel or 1
	local level = math.floor(exp / expPerLevel)
	local currentLevelExp = exp - level * expPerLevel
	local isRewardCollectedUpdate = params.rewardCollectedUpdate

	e_passLevelLabel:setText(string.format(e_passLevelLabel.baseText, level))
	e_passProgress:setPercent(currentLevelExp / expPerLevel * 100)
	e_passProgress:setTooltip(string.format("%s / %s", currentLevelExp, expPerLevel))
	e_timeRemainingLabel:setText("--")

	local timeRemaining = params.timeRemaining

	if timeRemaining then
		local timeRemainingText = gameutil.convertTime(timeRemaining)

		e_timeRemainingLabel:setText(timeRemainingText)
	end

	local boughtAnyPass = false

	p_passesInfos = params.passesInfos
	p_playerLevel = params.playerLevel

	if p_passesInfos then
		p_passesInfos.level = level
	end

	local hasRewardsToClaim = false
	local passesPanel = e_gamePassWindow:rchild("passesPanel")

	for passPanel in ivalues(passesPanel:getChildren()) do
		local passIndex = passPanel.passIndex

		if passIndex then
			local passInfo = p_passesInfos[passIndex]

			boughtAnyPass = boughtAnyPass or passInfo.bought

			for prizeWidget in ivalues(passPanel:getChildren()) do
				local claimed = false
				local lockedByPlayerLevel = prizeWidget.playerLevel and p_playerLevel < prizeWidget.playerLevel
				local locked = not passInfo.free and not passInfo.bought or level < prizeWidget.prizeIndex or lockedByPlayerLevel
				local canUnlock = (passInfo.free or passInfo.bought) and locked

				if prizeWidget.isRepeatPrize then
					claimed = level >= prizeWidget.prizeIndex and level - prizeWidget.prizeIndex < passInfo.claimedRepeatPrizes
				else
					claimed = passInfo.claimedIndexes[prizeWidget.prizeIndex]

					prizeWidget:setOn(canUnlock)
				end

				prizeWidget:setEnabled(not claimed)
				prizeWidget:setChanged(claimed or locked)
				prizeWidget:setChecked(claimed)

				hasRewardsToClaim = hasRewardsToClaim or not claimed and not locked

				if not isRewardCollectedUpdate then
					animateMultipleRewardPanels(prizeWidget)
				end
			end
		end
	end

	e_gamePassWindow:rchild("claimAll"):setVisible(hasRewardsToClaim)

	local bought = boughtAnyPass and p_pass.id

	e_buyButton:setEnabled(not bought and p_pass.passes)
	e_buyButton:setChanged(bought)
	e_claimOldButton:setEnabled(params.canClaimOld)
	e_gamePassWindow:rchild("timeLabel"):setChanged(params.timeRemainingToClaimOldPass)

	if params.timeRemainingToClaimOldPass then
		local timeRemainingText = gameutil.convertTime(params.timeRemainingToClaimOldPass)

		e_timeRemainingLabel:setText(timeRemainingText)
	end
end

function parseMissions(params)
	local missions = params.missions

	if params.first then
		p_passMissions = {}
	end

	for _, mission in ipairs(missions) do
		table.insert(p_passMissions, mission)
	end

	if params.last then
		updateMissions()
	end
end

function updateMissions()
	local missions = p_passMissions
	local shouldGroup = shouldGroupMissions()

	if shouldGroup then
		missions = groupMissions(missions)
	end

	table.sort(missions, function(a, b)
		if a.points ~= b.points then
			return a.points > b.points
		elseif a.category ~= b.category then
			return a.category < b.category
		elseif a.id ~= b.id then
			return a.id < b.id
		else
			return a.number < b.number
		end
	end)

	local missionsPanel = e_gamePassWindow:rchild("missionsPanel")
	local missionPanelCount = missionsPanel:getChildCount()
	local seasonMissionsPanel = e_gamePassWindow:rchild("seasonMissionsPanel")
	local fixedMissionPanelCount = seasonMissionsPanel:getChildCount()

	for panel in ivalues(missionsPanel:getChildren()) do
		panel:destroyChildren()
	end

	for panel in ivalues(seasonMissionsPanel:getChildren()) do
		panel:destroyChildren()
	end

	local alreadyShownById = {}
	local normalIndex = 1
	local fixedIndex = 1

	for index, mission in ipairs(missions) do
		if not mission.showOnlyNearestMissionToDone or not alreadyShownById[mission.id] then
			local container

			if mission.fixedMission then
				container = seasonMissionsPanel:getChildByIndex((fixedIndex - 1) % fixedMissionPanelCount + 1)
				fixedIndex = fixedIndex + 1
			else
				container = missionsPanel:getChildByIndex((normalIndex - 1) % missionPanelCount + 1)
				normalIndex = normalIndex + 1
			end

			local missionWidget = e_styler:createWidget(p_themePrefix .. "PassMission", container)
			local iconWidget = missionWidget:rchild("icon")

			if mission.icon and g_resources.guessFileExists("images/missions/" .. mission.icon, "png") then
				iconWidget:setImageSource("images/missions/" .. mission.icon)
			end

			local pointsWidget = missionWidget:rchild("points")

			pointsWidget:setText(string.format(pointsWidget.baseText, mission.points))

			local textWidget = missionWidget:rchild("text")

			textWidget:setText(mission.text)

			local progressWidget = missionWidget:rchild("progress")

			progressWidget:setText(string.format("%s/%s", mission.progress, mission.count))
			progressWidget:setPercent(mission.progress / mission.count * 100)

			local grouped = false
			local stack = false
			local passPrimaryColor = e_tabBarContent:getFocusedChild():getImageColor()
			local groupCountWidget = missionWidget:rchild("groupCount")

			if shouldGroup and mission.groupCount and mission.groupCount > 1 and not mission.showOnlyNearestMissionToDone then
				groupCountWidget:setText(mission.groupCount)
				groupCountWidget:setImageColor(passPrimaryColor)

				grouped = true
				stack = true
			end

			local stackMissionWidget = missionWidget:rchild("stackMission")

			stackMissionWidget:setVisible(not mission.countOnlyOne)

			if not mission.countOnlyOne then
				stackMissionWidget:setIconColor(passPrimaryColor)

				stack = true
			end

			textWidget:setChanged(grouped or stack or mission.region)
			groupCountWidget:setVisible(grouped)

			local missionRegion = mission.region and mission.region:lower()

			if missionRegion ~= "kanto" then
				local regionConfig = RegionsByName[missionRegion]

				if regionConfig then
					local regionWidget = missionWidget:rchild("region")

					regionWidget:show()
					regionWidget:setTooltip(string.format(regionWidget.baseText, missionRegion:ucwords()))
					regionWidget:setIconSource(regionConfig.icon)
				end
			end

			alreadyShownById[mission.id] = true
		end
	end

	e_seasonMissionsButton:setVisible(fixedIndex > 1)
end

function showLandingPage()
	if e_landingPagePanel then
		e_landingPagePanel:destroy()
	end

	e_landingPagePanel = e_styler:createWidget(p_themePrefix .. "PassLandingPage", e_gamePassWindow, "landingPage")

	if p_pass.landingPageImage then
		local landingPageImagePath = "themes/images/" .. p_pass.landingPageImage.path

		if g_resources.guessFileExists(landingPageImagePath, "png") then
			local landingPageImageWidget = e_landingPagePanel:rchild("landingImage")

			landingPageImageWidget:setImageSource(landingPageImagePath)
			landingPageImageWidget:setSize(string.format("%ssp %ssp", p_pass.landingPageImage.width, p_pass.landingPageImage.height))
		end
	end

	local titleLabel = e_landingPagePanel:rchild("titleLabel")

	titleLabel:setText(p_pass.name:utf8upper())

	for pass in ivalues(p_pass.passes) do
		if not pass.free then
			for prize in ivalues(pass.prizes) do
				checkPrizeToLandingPage(prize)
			end
		end
	end

	e_landingPagePanel:raiseActivate()
end

function checkPrizeToLandingPage(prize)
	if prize.items then
		for _, item in ipairs(prize.items) do
			if item.showInLandingPage then
				addPrizeToLandingPage(item)
			end
		end
	elseif prize.showInLandingPage then
		addPrizeToLandingPage(prize)
	end
end

function addPrizeToLandingPage(prize)
	local landingRewardsPanel = e_landingPagePanel:rchild("rewardsPanel")
	local prizeWidget = e_styler:createWidget(p_themePrefix .. "PremiumPassReward", landingRewardsPanel)
	local panel = prizeWidget:rchild("rewardsPanel")

	if prize.itemId then
		local itemWidget = e_styler:createWidget("PassItemReward", panel)

		itemWidget:setItemId(prize.itemId)

		local item = itemWidget:getItem()

		if item:isStackable() then
			itemWidget:setItemCount(prize.amount)
		elseif prize.amount > 1 then
			itemWidget:setOwnCount(prize.amount)
		end

		prizeWidget:setTooltip(string.format("%sx %s", prize.amount, prize.name))
	elseif prize.outfit then
		local outfitWidget = e_styler:createWidget("PassOutfit", panel)

		prize.outfit.type = p_pass.showMaleOutfit and prize.outfit.lookTypeMale or prize.outfit.lookTypeFemale or prize.outfit.type

		outfitWidget:setOutfit(prize.outfit)
		prizeWidget:setTooltip(prize.name)
	end

	local particleWidget = prizeWidget:rchild("particle")

	particleWidget:hide()
end

function updateTheme()
	local theme = p_pass.theme

	if themes[theme] then
		p_themePrefix = themes[theme]
	else
		p_themePrefix = ""
	end

	local timeRemainingParent = e_gamePassWindowBody

	if e_timeRemainingLabel then
		timeRemainingParent = e_timeRemainingLabel:getParent()

		e_timeRemainingLabel:destroy()
	end

	e_timeRemainingLabel = e_styler:createWidget(p_themePrefix .. "PassTimeRemainingLabel", timeRemainingParent)

	local buyButtonParent = e_gamePassWindowBody

	if e_buyButton then
		buyButtonParent = e_buyButton:getParent()

		e_buyButton:destroy()
	end

	e_buyButton = e_styler:createWidget(p_themePrefix .. "PassBuyButton", buyButtonParent)

	local claimOldButtonParent = e_gamePassWindowBody

	if e_claimOldButton then
		claimOldButtonParent = e_claimOldButton:getParent()

		e_claimOldButton:destroy()
	end

	e_claimOldButton = e_styler:createWidget(p_themePrefix .. "PassClaimOldButton", claimOldButtonParent)

	local passProgressParent = e_gamePassWindowBody

	if e_passProgress then
		passProgressParent = e_passProgress:getParent()

		e_passProgress:destroy()
	end

	e_passProgress = e_styler:createWidget(p_themePrefix .. "PassProgressBar", passProgressParent)

	local tabBarButtonStyle = e_styler:getStyle(p_themePrefix .. "PassTabBarButton")

	for _, child in ipairs(e_tabBar:getChildren()) do
		child:mergeStyle(tabBarButtonStyle)
	end

	local tabBarPanelStyle = e_styler:getStyle(p_themePrefix .. "PassTabBarPanel")

	for _, child in ipairs(e_tabBarContent:getChildren()) do
		child:mergeStyle(tabBarPanelStyle)
	end

	local groupMissionsButtonElement = e_styler:getElement(p_themePrefix .. "GroupMissionsButton")

	if groupMissionsButtonElement then
		local groupMissionsButtonStyle = e_styler:getStyle(p_themePrefix .. "GroupMissionsButton")

		e_gamePassWindow:rchild("groupMissions"):mergeStyle(groupMissionsButtonStyle)
		e_gamePassWindow:rchild("groupSeasonMissions"):mergeStyle(groupMissionsButtonStyle)
	end

	local claimAllButtonElement = e_styler:getElement(p_themePrefix .. "ClaimAllButton")

	if claimAllButtonElement then
		local claimAllButtonStyle = e_styler:getStyle(p_themePrefix .. "ClaimAllButton")

		e_gamePassWindow:rchild("claimAll"):mergeStyle(claimAllButtonStyle)
	end
end

function populatePasses()
	local passes = p_pass.passes
	local passesPanel = e_gamePassWindow:rchild("passesPanel")

	passesPanel:destroyChildren()
	e_guarderEvents:releaseAll()
	e_noPassPanel:setVisible(not passes)
	e_tabBar:setVisible(passes)
	e_tabBarContent:setVisible(passes)

	if not passes then
		return
	end

	for passIndex, pass in ipairs(passes) do
		local passLabel
		local premiumPass = false

		if pass.free then
			passLabel = e_styler:createWidget(p_themePrefix .. "FreePassLabel", passesPanel)
		else
			premiumPass = true
			passLabel = e_styler:createWidget(p_themePrefix .. "PremiumPassLabel", passesPanel)

			if passIndex > 2 then
				passLabel:setText(string.format("%s %s", tr("Premium"):utf8upper(), passIndex - 1))
			end
		end

		local passPanel = e_styler:createWidget(p_themePrefix .. "PassPanel", passesPanel)

		passPanel.passIndex = passIndex

		for prizeIndex, prize in pairs(pass.prizes) do
			local prizeWidget = e_styler:createWidget(p_themePrefix .. (premiumPass and "PremiumPassReward" or "PassReward"), passPanel)

			prizeWidget.passIndex = passIndex
			prizeWidget.prizeIndex = prizeIndex
			prizeWidget.playerLevel = prize.playerLevel

			local tooltip = ""

			if prize.playerLevel then
				tooltip = tr("You need to be at least level %s to claim this reward.", prize.playerLevel) .. "\n"
			end

			if prize.itemId or prize.outfit then
				if prize.amount and prize.amount > 1 then
					tooltip = string.format("%s%sx %s", tooltip, prize.amount, prize.name)
				else
					tooltip = string.format("%s%s", tooltip, prize.name)
				end

				addPrizeToPanel(prizeWidget, prizeIndex, prize)
			else
				prizeWidget:setCustomState("multiple", true)

				if prize.items then
					local itemsTooltip = ""

					for _, item in ipairs(prize.items) do
						addPrizeToPanel(prizeWidget, prizeIndex, item)

						if itemsTooltip ~= "" then
							itemsTooltip = string.format("%s, ", itemsTooltip)
						end

						if item.amount and item.amount > 1 then
							itemsTooltip = string.format("%s%sx %s", itemsTooltip, item.amount, item.name)
						else
							itemsTooltip = string.format("%s%s", itemsTooltip, item.name)
						end
					end

					tooltip = string.format("%s%s", tooltip, itemsTooltip)
				end

				animateMultipleRewardPanels(prizeWidget)
			end

			if prize.translatedDescription then
				tooltip = string.format("%s\n%s", tooltip, prize.translatedDescription)
			end

			prizeWidget:setTooltip(tooltip)
		end

		passPanel:sort(SortOrder.Ascending, function(a, b)
			return a.prizeIndex < b.prizeIndex
		end)

		local repeatPrize = pass.repeatPrize

		if repeatPrize then
			local lastPrize = passPanel:getLastChild()
			local repeatPrizeIndex = lastPrize.prizeIndex + 1
			local repeatPrizeWidget = e_styler:createWidget(p_themePrefix .. (premiumPass and "PremiumPassReward" or "PassReward"), passPanel)

			repeatPrizeWidget.passIndex = passIndex
			repeatPrizeWidget.prizeIndex = repeatPrizeIndex
			repeatPrizeWidget.isRepeatPrize = true

			local itemWidget = e_styler:createWidget("PassItemReward", repeatPrizeWidget:rchild("rewardsPanel"))

			itemWidget:setItemId(repeatPrize.itemId)

			local item = itemWidget:getItem()

			if item:isStackable() then
				itemWidget:setItemCount(repeatPrize.amount)
			elseif repeatPrize.amount > 1 then
				itemWidget:setOwnCount(repeatPrize.amount)
			end

			repeatPrizeWidget:setTooltip(tr("You will receive this prize for every pass level after %s: \n%s", lastPrize.prizeIndex, string.format("%sx %s", repeatPrize.amount, repeatPrize.name)))

			local levelWidget = repeatPrizeWidget:rchild("level")

			levelWidget:setText(repeatPrizeIndex .. "+")
		end
	end
end

function addPrizeToPanel(prizeWidget, prizeIndex, prize)
	local panel = prizeWidget:rchild("rewardsPanel")

	if prize.itemId then
		local itemWidget = e_styler:createWidget("PassItemReward", panel)

		itemWidget:setItemId(prize.itemId)

		local item = itemWidget:getItem()

		if item:isStackable() then
			itemWidget:setItemCount(prize.amount)
		elseif prize.amount > 1 then
			itemWidget:setOwnCount(prize.amount)
		end
	elseif prize.outfit then
		local outfitWidget = e_styler:createWidget("PassOutfit", panel)

		prize.outfit.type = p_pass.showMaleOutfit and prize.outfit.lookTypeMale or prize.outfit.lookTypeFemale or prize.outfit.type

		outfitWidget:setOutfit(prize.outfit)
	end

	local levelWidget = prizeWidget:rchild("level")

	levelWidget:setText(prizeIndex)
end

function animateMultipleRewardPanels(panel)
	local rewardPanel = panel:getChildById("rewardsPanel")

	if not rewardPanel or not panel:hasCustomState("multiple") then
		return
	end

	for _, child in ipairs(rewardPanel:getChildren()) do
		child:setOpacity(0)
	end

	animateMultipleRewardWidget(rewardPanel, 1)
end

function animateMultipleRewardWidget(panel, currentIndex)
	if not e_gamePassWindow:isVisible() then
		return
	end

	local widget = panel:getChildByIndex(currentIndex)
	local transition = widget:applyTransition("opacity", 1, "1000ms cubic ease-out")

	transition:setFinishedCallback(function(self)
		e_guarderEvents:scheduleEvent(function()
			local finishTransition = widget:applyTransition("opacity", 0, "1000ms cubic ease-out")

			finishTransition:setFinishedCallback(function(self)
				local isLastWidget = currentIndex == panel:getChildCount()
				local nextIndex = not isLastWidget and currentIndex + 1 or 1

				animateMultipleRewardWidget(panel, nextIndex)
			end)
		end, 1000)
	end)
end

function claimReward(widget)
	if not widget.passIndex or not widget.prizeIndex then
		return
	end

	local passInfo = p_passesInfos[widget.passIndex]

	if widget.isRepeatPrize then
		g_game.sendExtended(p_opcode, "claim-repeat-prize", widget.passIndex)
	elseif widget:isChanged() and (passInfo.free or passInfo.bought) then
		if widget.playerLevel and p_playerLevel < widget.playerLevel and p_passesInfos.level >= widget.prizeIndex then
			UIMessageBox.displayOkBox("MessageBox", "xf071", tr("You need to be at least level %s to claim this reward.", widget.playerLevel))

			return
		end

		local targetLevel = widget.prizeIndex

		g_game.sendExtended(p_opcode, "buy-level", targetLevel)
	else
		g_game.sendExtended(p_opcode, "claim-prize", widget.passIndex, widget.prizeIndex)
	end
end

function buyPass()
	local passIndex = 2
	local price = p_pass.passes[passIndex].price

	local function ok()
		g_game.sendExtended(p_opcode, "buy-pass", passIndex)
	end

	UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Purchasing this game pass will unlock its premium rewards for your current character, not the whole account. Are you sure you want to buy this game pass for %s diamonds?", price), ok)
end

function claimOldPrizes()
	g_game.sendExtended(p_opcode, "claim-old-prizes")
end

function addGamePassNotification(params)
	local widget = modules.game_notification.getNotification(params.type)

	if widget then
		widget:dismiss(true)
	end

	if e_gamePassWindow:isVisible() then
		open()

		return
	end

	widget = modules.game_notification.addNotificationId(params.type, params.title, params.description, params.icon, params.duration, open)
	widget.params = params
end

function shouldGroupMissions()
	return e_gamePassWindow:rchild("groupMissions"):isChecked()
end

function toggleGroupMissions()
	local groupMissionsWidget = e_gamePassWindow:rchild("groupMissions")
	local groupSeasonMissionWidget = e_gamePassWindow:rchild("groupSeasonMissions")
	local newState = not groupMissionsWidget:isChecked()

	groupMissionsWidget:setChecked(newState)
	groupSeasonMissionWidget:setChecked(newState)
	updateMissions()
end

function groupMissions(missions)
	local groupedMissions = {}

	for mission in ivalues(missions) do
		local category = mission.category

		if not groupedMissions[category] then
			groupedMissions[category] = {}
		end

		local parsedText = mission.text:gsub("%d+", "0")

		if not groupedMissions[category][parsedText] then
			mission.groupCount = 1
			mission.progressLeft = (mission.count - mission.progress) / mission.count
			groupedMissions[category][parsedText] = mission
		else
			local groupedMission = groupedMissions[category][parsedText]
			local progressLeft = (mission.count - mission.progress) / mission.count

			if progressLeft < groupedMission.progressLeft then
				mission.groupCount = groupedMission.groupCount
				mission.progressLeft = progressLeft
				groupedMissions[category][parsedText] = mission
			end

			groupedMissions[category][parsedText].groupCount = groupedMissions[category][parsedText].groupCount + 1
		end
	end

	local parsedMissions = {}

	for category, parsedTexts in pairs(groupedMissions) do
		for parsedText, mission in pairs(parsedTexts) do
			table.insert(parsedMissions, mission)
		end
	end

	return parsedMissions
end

function claimAll()
	g_game.sendExtended(p_opcode, "claim-all")
end
