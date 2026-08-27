-- chunkname: @/assets/modules/game_profile/achievements.klua

local p_playerAchievementsPercentByCategory = {}
local p_currentCategory, p_lastClaimedTime
local p_isMale = true

Achievements = {}

function Achievements.init()
	for _, achievementCategory in ipairs(AchievementsCategories) do
		local category = achievementCategory.category
		local achievementCategoryPanel = e_styler:createWidget("AchievementCategoryRow", e_categoryPanel, category)

		achievementCategoryPanel:child("title"):setText(achievementCategory.title)
		achievementCategoryPanel:child("image"):setImageSource(achievementCategory.image)

		achievementCategoryPanel.category = category
	end

	e_mouseTrackerGuarder = guarder.new()
end

function Achievements.terminate()
	e_mouseTrackerGuarder:releaseAll()
end

function Achievements.updatePoints(achievementPoints)
	e_achievementPointsLabel:setText(achievementPoints)
end

function Achievements.onReceiveInfo(achievementsInfo, playerCompletedAmount)
	local totalAchievementsAmount = 0

	for _, achievementCategory in ipairs(achievementsInfo) do
		local category = achievementCategory.category
		local percent = achievementCategory.percent
		local achievementCategoryPanel = e_categoryPanel:child(category)

		achievementCategoryPanel:child("percent"):setPercent(percent)
		achievementCategoryPanel:child("percentLabel"):setText(string.format("%s%%", percent))

		totalAchievementsAmount = totalAchievementsAmount + achievementCategory.total
		p_playerAchievementsPercentByCategory[category] = percent

		achievementCategoryPanel:child("rewardAvailableIcon"):setVisible(achievementCategory.hasReadyAchievements)
	end

	local totalPercent = math.round(playerCompletedAmount / totalAchievementsAmount, 3) * 100

	p_playerAchievementsPercentByCategory.all = totalPercent
	p_currentCategory = p_currentCategory or "all"

	if p_currentCategory == "all" then
		e_achievementsCategoryPanel:show()
		e_achievementsListPanel:hide()
		e_interfaceButton:hide()
	end

	_populateMainProgressBar(p_currentCategory)
end

function Achievements.show(category, achievements)
	e_achievements:destroyChildren()

	for index, achievement in ipairs(achievements) do
		if achievement.steps then
			for i = 1, achievement.steps do
				_createAchievement(achievement, index, i)
			end
		else
			_createAchievement(achievement, index, 1)
		end
	end

	Achievements.sortAchievements()
	onSearchTextChangeAchievement(e_achievementSearchEdit:getText())
	_openCategoryPanel(category)
end

function Achievements.sortAchievements(achievementIdentifier, achievement, hide, step)
	if achievementIdentifier then
		local achievementRow = e_achievements:getChildById(string.format("%s-%s", achievementIdentifier, step))

		if achievementRow then
			if hide then
				achievementRow:hide()

				achievementRow.hidden = true
				achievementRow.rewardAvailable = nil
			elseif achievement then
				_updateAchievementProgress(achievementRow, achievement, achievement.steps)
			end
		end

		if achievement and step < achievement.steps then
			local previousAchievementRow = e_achievements:getChildById(string.format("%s-%s", achievementIdentifier, achievement.steps - 1))

			if previousAchievementRow then
				if hide then
					previousAchievementRow:hide()

					previousAchievementRow.hidden = true
					previousAchievementRow.rewardAvailable = nil
				else
					_updateAchievementProgress(previousAchievementRow, achievement, achievement.steps - 1)
				end

				_createAchievement(achievement, previousAchievementRow.index, achievement.steps)
			end
		end
	end

	e_achievements:sort(SortOrder.Ascending, function(a, b)
		if a.priority ~= b.priority then
			return a.priority < b.priority
		end

		return a.index < b.index
	end)
	_updateClaimAllButton()
end

function _updateClaimAllButton()
	local setVisible = false

	for _, achievement in ipairs(e_achievements:getChildren()) do
		if achievement.rewardAvailable then
			setVisible = true

			break
		end
	end

	e_claimAllFromCategoryButton:setVisible(setVisible)
end

function _createAchievement(achievement, index, step)
	if achievement.secret and not achievement.title and not achievement.titles then
		createSecretAchievementRow(index)

		return
	end

	local identifier = string.format("%s-%s", achievement.identifier, step)
	local achievementRow = e_styler:createWidget("AchievementRow", e_achievements, identifier)

	_setupAchievementRow(achievementRow, achievement, index, step)
	_updateAchievementProgress(achievementRow, achievement, step)
end

function createSecretAchievementRow(index)
	local achievementRow = e_styler:createWidget("AchievementRow", e_achievements)
	local secretText = "???"

	achievementRow:child("title"):setText(secretText)
	achievementRow:child("description"):setText(secretText)
	achievementRow:child("icon"):setIconSource("/assets/images_ui/game/titles/ach_interrogation")
	achievementRow:child("percent"):setPercent(0)
	achievementRow:child("percentLabel"):setText("???/???")
	achievementRow:child("percent"):disable()

	achievementRow.priority = 2
	achievementRow.index = index
	achievementRow.searchText = secretText
end

function _setupAchievementRow(achievementRow, achievement, index, step)
	local title = achievement.titles and achievement.titles[step] or achievement.title

	title = string.format(title, gameutil.intToRoman(step))

	local valueToComplete = achievement.valuesToComplete and achievement.valuesToComplete[step] or achievement.valueToComplete
	local description = achievement.descriptions and achievement.descriptions[step] or achievement.description

	description = string.format(description, tr(valueToComplete))

	achievementRow:child("title"):setText(title)
	achievementRow:child("description"):setText(description)
	achievementRow:child("icon"):setIconSource(gameutil.getTitleImage(achievement.icon))

	local completed = achievement.lastStepCompleted and achievement.lastStepCompleted == step
	local percent

	percent = completed and 100 or math.round(achievement.currentProgress / valueToComplete, 2) * 100

	achievementRow:child("percent"):setPercent(percent)

	local reward = achievement.rewards and achievement.rewards[step] or achievement.reward
	local accountReward = achievement.accountRewards and achievement.accountRewards[step] or achievement.accountReward

	achievementRow.index = index
	achievementRow.identifier = achievement.identifier
	achievementRow.reward = reward
	achievementRow.accountReward = accountReward
	achievementRow.accountRewardCollected = achievement.accountRewardCollectedIndex and step <= achievement.accountRewardCollectedIndex
	achievementRow.searchText = string.format("%s-%s", title or "", description or ""):lower()
	achievementRow.step = step

	local isPrimalAchievement = achievement.primalAchievements and achievement.primalAchievements[step] or achievement.isPrimalAchievement or false

	achievementRow:setCustomState("isPrimalAchievement", isPrimalAchievement)
end

function _updateAchievementProgress(achievementRow, achievement, step)
	achievementRow.rewardAvailable = nil

	local valueToComplete = achievement.valuesToComplete and achievement.valuesToComplete[step] or achievement.valueToComplete

	if step < achievement.steps or achievement.lastStepClaimed == step then
		achievementRow:setOn(true)
		achievementRow:child("percent"):disable()

		achievementRow.priority = 3
		achievementRow.rewardCollected = true
	elseif (not achievement.lastStepCompleted or step > achievement.lastStepCompleted) and valueToComplete > achievement.currentProgress then
		achievementRow:child("percent"):disable()

		achievementRow.priority = 2

		local barText = string.format("%s/%s", achievement.currentProgress, valueToComplete)

		achievementRow:child("percentLabel"):setText(barText)
	else
		local rewardsIcon = achievementRow:child("rewardsIcon")
		local particlesWidget = e_styler:createWidget("RewardItemParticles", rewardsIcon)

		particlesWidget:applyStyle(OrangeOtml)
		achievementRow:setChanged(true)

		achievementRow.priority = 1
		achievementRow.rewardAvailable = true
	end
end

function Achievements.claimPointsReward()
	g_game.sendExtended(Opcode, "claim-points-rewards")
end

function Achievements.claimAchievementRewards(achievementRow)
	if not achievementRow.identifier then
		return
	end

	if p_lastClaimedTime and g_clock.millis() - p_lastClaimedTime < 2000 then
		displayFadeMessage(tr("Wait a moment before claiming an achievement again."), g_mouse.getCursorPosition())

		return
	end

	p_lastClaimedTime = g_clock.millis()

	g_game.sendExtended(Opcode, "claim-achievement", achievementRow.identifier)
end

function Achievements.onClickClaimCategory()
	if not p_currentCategory then
		return
	end

	if p_lastClaimedTime and g_clock.millis() - p_lastClaimedTime < 2000 then
		displayFadeMessage(tr("Wait a moment before claiming an achievement again."), g_mouse.getCursorPosition())

		return
	end

	p_lastClaimedTime = g_clock.millis()

	g_game.sendExtended(Opcode, "claim-category-achievements", p_currentCategory)
end

function Achievements.showCategory(category)
	g_game.sendExtended(Opcode, "request-achievements", category)
end

function _populateMainProgressBar(category)
	local percent = p_playerAchievementsPercentByCategory[category] or 0

	e_totalProgressBar:setPercent(percent)
	e_totalProgressLabel:setText(string.format("%s%%", percent))

	local categoryLabel

	if category == "all" then
		categoryLabel = tr("Achievements")
	else
		local categoryConfig = table.findbyfield(AchievementsCategories, "category", category)

		if categoryConfig then
			categoryLabel = categoryConfig.title
		else
			categoryLabel = tr("Unknown Category")
		end
	end

	e_mainAchievementsLabel:setText(categoryLabel)
end

function Achievements.addAchievementNotification(params)
	local notificationId = params.type .. params.description .. params.step
	local description = string.format(params.description, gameutil.intToRoman(params.step))
	local icon = {
		size = "32sp",
		color = "pallet-idle",
		source = "/assets/images_ui/game/titles/" .. params.icon
	}
	local widget = modules.game_notification.addNotificationId(notificationId, params.title, description, icon, params.duration, function()
		Achievements.showCategory(params.category)
	end)

	widget.params = params
end

function Achievements.onOpenProfile(forceRequestCategories)
	if forceRequestCategories or not p_currentCategory or p_currentCategory == "all" then
		p_currentCategory = nil

		g_game.sendExtended(Opcode, "open-achievements")
	elseif p_currentCategory then
		Achievements.showCategory(p_currentCategory)
	end
end

function Achievements.offline()
	p_currentCategory = nil
end

function Achievements.updateGender(isMale)
	p_isMale = isMale
end

function _openCategoryPanel(category)
	p_currentCategory = category

	if not e_profilePublicWindow:isVisible() then
		e_profilePublicWindow:raiseActivate()
		e_tabBar:selectTab(e_achievementsTabBar)
	end

	_populateMainProgressBar(category)
	e_achievementsCategoryPanel:hide()
	e_achievementsListPanel:show()
	e_interfaceButton:show()
end

function Achievements:showRewardsPanel(hovered)
	if not e_generalRewardsWindow:isVisible() then
		local widget = self:child("rewardsIcon") or self

		e_mouseTrackerGuarder:connect(g_mouse, "onMouseMove", function()
			_onMouseMove(widget)
		end)
	end

	if not hovered and not _isInspecting() or not self.reward then
		e_generalRewardsWindow:hide()
		e_mouseTrackerGuarder:releaseAll()
	else
		_populateRewardsPanel(self)
		updateMousePosition(e_generalRewardsWindow)
		e_generalRewardsWindow:raiseActivate()
	end
end

function _populateRewardsPanel(self)
	e_stagesRewards:destroyChildren()

	local reward = self.reward
	local rewardCollected = self.rewardCollected

	_createReward(reward, rewardCollected)

	local accountReward = self.accountReward

	if accountReward then
		local accountRewardCollected = self.accountRewardCollected

		_createReward(accountReward, accountRewardCollected)
	end
end

function _createReward(reward, rewardCollected, isAccountReward)
	local rewardPanel = e_styler:createWidget("ChestRewardPanel", e_stagesRewards)
	local rewardCollectedIcon = rewardPanel:child("collectedIcon")

	rewardCollectedIcon:setVisible(rewardCollected)

	local stageLabel = rewardPanel:child("stageLabel")

	stageLabel:setChanged(collected)

	if isAccountReward then
		stageLabel:setText(tr("Account Rewards"))
	else
		stageLabel:setText(tr("Rewards"))
	end

	local rewardItems = rewardPanel:child("rewardsPanel")

	if reward.items then
		for item in values(reward.items) do
			local itemImage = e_styler:createWidget("ItemWidgetLook", rewardItems)

			itemImage:setItemId(item.itemId)

			local amount = item.amount
			local realItem = itemImage:getItem()

			if realItem:isStackable() and amount > 1 then
				itemImage:setItemCount(amount)
			elseif amount > 1 then
				itemImage:setOwnCount(amount)
			end
		end
	end

	if reward.exp then
		local itemImage = e_styler:createWidget("ItemWidget", rewardItems)

		itemImage:setImageSource("/assets/images_ui/game/exp")
		itemImage:setTooltip(tr(reward.exp) .. " XP")
	end

	if reward.NWExp then
		local itemImage = e_styler:createWidget("ItemWidget", rewardItems)

		itemImage:setImageSource("/assets/images_ui/game/expnw")
		itemImage:setTooltip(tr(reward.NWExp) .. " NW XP")
	end

	local achievementPoints = reward.achievementPoints

	if achievementPoints then
		local itemWidget = e_styler:createWidget("RewardItem", rewardItems)

		itemWidget:setItemId(ACHIEVEMENT_POINT_ITEM_ID)
		itemWidget:setText(achievementPoints)

		if achievementPoints > 1 then
			itemWidget:setTooltip(string.format("%s %s", achievementPoints, tr("Achievement Points")))
		else
			itemWidget:setTooltip(string.format("%s %s", achievementPoints, tr("Achievement Point")))
		end
	end

	if reward.title then
		local itemImage = e_styler:createWidget("ItemWidget", rewardItems)

		itemImage:setItemId(TITLE_ITEM_ID)
		itemImage:setTooltip(tr("Title: %s", reward.titleName))
	end

	if reward.outfits then
		for _, outfit in ipairs(reward.outfits) do
			local outfitImage = e_styler:createWidget("OutfitWidget", rewardItems)
			local lookType = p_isMale and outfit.lookTypeMale or outfit.lookTypeFemale

			outfitImage:setOutfit({
				type = lookType
			})
			outfitImage:setTooltip(outfit.name)
		end
	end

	if reward.addPlayerAccountTalentPoints then
		local itemImage = e_styler:createWidget("ItemWidget", rewardItems)

		itemImage:setItemId(TALENT_POINT_ITEM_ID)
		itemImage:setText(reward.addPlayerAccountTalentPoints)

		if reward.addPlayerAccountTalentPoints > 1 then
			itemImage:setTooltip(string.format("%s %s", reward.addPlayerAccountTalentPoints, tr("Constellation Points")))
		else
			itemImage:setTooltip(string.format("%s %s", reward.addPlayerAccountTalentPoints, tr("Constellation Point")))
		end
	end

	if reward.extraMaxLevel then
		local itemImage = e_styler:createWidget("ItemWidget", rewardItems)

		itemImage:setItemId(MAX_LEVEL_ITEM_ID)
		itemImage:setText(reward.extraMaxLevel)
		itemImage:setTooltip(string.format("%s %s", reward.extraMaxLevel, tr("Extra Max Level")))
	end
end

function _onMouseMove(iconWidget)
	local rewardsPanel = e_generalRewardsWindow

	if not rewardsPanel or rewardsPanel:isDestroyed() or not rewardsPanel:isVisible() then
		e_mouseTrackerGuarder:releaseAll()

		return
	end

	if not _isInspecting() then
		if iconWidget:isDestroyed() or not iconWidget:isVisible() then
			e_mouseTrackerGuarder:releaseAll()
			e_generalRewardsWindow:hide()
		else
			emit(iconWidget, "onHoverChange", iconWidget:isHovered())
		end
	end
end

function _isInspecting()
	return g_keyboard.isShiftPressed()
end

function updateMousePosition(window)
	if window:isVisible() and _isInspecting() then
		return
	end

	local mousePos = g_mouse.getCursorPosition()
	local x = mousePos.x - window:getWidth() - 2
	local y = mousePos.y - 2

	window:move(x, y)
end

function onSearchTextChangeAchievement(text)
	local achievements = e_achievements:getChildren()
	local searchText = text:lower()
	local setVisible = text == ""

	for _, achievement in ipairs(achievements) do
		if not achievement.hidden then
			if setVisible then
				achievement:setVisible(true)
			else
				local condition = string.find(achievement.searchText, searchText, 1, true)

				achievement:setVisible(condition)
			end
		end
	end
end
