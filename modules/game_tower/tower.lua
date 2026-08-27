-- chunkname: @/assets/modules/game_tower/tower.klua

towerOpCode = AdditionalExtendedIds.Tower

local p_floorAmount = 7
local p_floorsConfig = {
	{
		requiredPlayers = 1,
		title = tr("First Floor")
	},
	{
		requiredPlayers = 1,
		title = tr("Second Floor")
	},
	{
		requiredPlayers = 1,
		title = tr("Third Floor")
	},
	{
		requiredPlayers = 1,
		title = tr("Fourth Floor")
	},
	{
		requiredPlayers = 3,
		title = tr("Fifth Floor")
	},
	{
		requiredPlayers = 2,
		title = tr("Sixth Floor")
	},
	{
		requiredPlayers = 1,
		title = tr("Seventh Floor")
	}
}
local colors = {
	wishPoints = "#ddc3fa",
	towerPoints = "#f0b92f"
}

function init()
	e_styler = g_styler:fork("tower")
	e_towerWindow = e_styler:createWidget("TowerWindow", g_gameRootPanel)
	e_guarder = guarder.new(e_towerWindow)

	e_guarder:connect(g_game, "onGameEnd", hide)

	p_rewardPanel = e_towerWindow:rchild("rewardPanel")
	p_floorPanel = e_towerWindow:rchild("floorPanel")
	p_staminaPanel = e_towerWindow:rchild("staminaPanel")
	p_playButton = e_towerWindow:rchild("playButton")

	g_game.handleExtended(towerOpCode, onReceiveOpCode)
end

function terminate()
	g_game.unhandleExtended(towerOpCode, onReceiveOpCode)
	e_guarder:destroy()
end

function hide()
	e_towerWindow:hide()
end

function show()
	e_towerWindow:raiseActivate()
end

function toggle()
	if e_towerWindow:isVisible() then
		hide()
	else
		show()
	end
end

function onReceiveOpCode(params)
	local params = params or {}

	if params.action == "open" then
		local playerInfo = params.playerInfo

		_updatePoints(playerInfo.towerPoints, playerInfo.wishPoints)
		_populateRewards(params.rewards)
		_populateFloors(playerInfo.unlockedFloor, playerInfo.unlockFloorsPrice, playerInfo.lastJoinedFloor)
		_populateStamina(playerInfo.staminaLeft, playerInfo.weeklyStamina)
		_updateAvailableRewards(playerInfo.towerPoints, playerInfo.wishPoints, params.unavailableRewards, params.purchasedRewards)
		show()
	elseif params.action == "updatePoints" then
		_updatePoints(params.towerPoints, params.wishPoints)
		_updateAvailableRewards(params.towerPoints, params.wishPoints, params.unavailableRewards, params.purchasedRewards)
	elseif params.action == "updateFloor" then
		_populateFloors(params.unlockedFloor, params.unlockFloorsPrice)
	elseif params.action == "showFloorRewards" then
		_showFloorRewards(params.floor, params.experience, params.towerPoints, params.wishPoints)
	elseif params.action == "closeWindow" then
		hide()
	end
end

function _updatePoints(towerPoints, wishPoints)
	e_towerWindow:rchild("towerPoints"):setText(towerPoints)
	e_towerWindow:rchild("wishPoints"):setText(wishPoints)
end

function _updatePurchasedAmount(rewardWidget, purchasedAmount)
	local nameWidget = rewardWidget:rchild("rewardName")
	local limitText = string.format("(%s/%s)", purchasedAmount or 0, rewardWidget.purchaseConfig.purchaseLimit)

	nameWidget:setText(rewardWidget.purchaseConfig.name .. " " .. limitText)
end

function _populateRewards(rewards)
	p_rewardPanel:destroyChildren()

	for _, reward in ipairs(rewards) do
		local id = reward.id
		local rewardWidget = e_styler:createWidget("RewardWidget", p_rewardPanel, id)

		rewardWidget.id = id
		rewardWidget.blocked = reward.blocked
		rewardWidget.locked = reward.locked

		local rewardName = reward.name or tr("Locked Reward")

		if reward.purchaseLimit then
			rewardWidget.purchaseConfig = {
				name = rewardName,
				purchaseLimit = reward.purchaseLimit,
				identifier = reward.identifier or reward.id
			}
		end

		_populateRewardWidget(rewardWidget, reward, rewardName)
	end
end

function _populateRewardWidget(rewardWidget, reward, rewardName)
	local nameWidget = rewardWidget:rchild("rewardName")

	nameWidget:setText(rewardName)

	local color = reward.color

	if color then
		nameWidget:setColor(color)
	end

	if rewardWidget.locked or reward.pokeId then
		local rewardImage = rewardWidget:child("rewardPokemonImage")
		local imagePath = rewardWidget.locked and "images/unknownReward" or gameutil.getPokeImage(reward.pokeId, reward.shinyId or 0)

		rewardImage:setImageSource(imagePath)
	elseif reward.clientId then
		local rewardImage = rewardWidget:child("rewardItemImage")

		rewardImage:setChecked(false)
		rewardImage:setItemId(reward.clientId)
	end

	local towerCost = reward.towerCost

	if towerCost then
		local costPanel = rewardWidget:rchild("costPanel")
		local costWidget = e_styler:createWidget("CostWidget", costPanel)

		costWidget:setText(rewardWidget.locked and " - " or towerCost)
		costWidget:setChecked(false)
		costWidget:setTooltip(tr("Tower Points"))
		costWidget:setIconSource("images/towerIcon")
	end

	local wishCost = reward.wishCost

	if wishCost then
		local costPanel = rewardWidget:rchild("costPanel")
		local costWidget = e_styler:createWidget("CostWidget", costPanel)

		costWidget:setText(rewardWidget.locked and " - " or wishCost)
		costWidget:setChecked(true)
		costWidget:setTooltip(tr("Wish Points"))
		costWidget:setIconSource("images/wishIcon")
	end

	rewardWidget.rewardCost = {
		towerCost = towerCost,
		wishCost = wishCost
	}
end

function _populateFloors(playerUnlockedFloor, unlockFloorsPrice, lastJoinedFloor)
	if not p_floorPanel:hasChildren() then
		_createFloorsWidget(unlockFloorsPrice)
	end

	local floorsWidgets = p_floorPanel:getChildren()
	local unlockFloorId = playerUnlockedFloor + 1

	for i, floorWidget in ipairs(floorsWidgets) do
		local floorNumber = floorWidget.id

		if unlockFloorId == floorNumber then
			floorWidget:setChecked(true)
			floorWidget:enable()
		elseif playerUnlockedFloor < floorNumber then
			floorWidget:disable()
		else
			floorWidget:setChecked(false)
			floorWidget:enable()
		end

		if lastJoinedFloor == floorNumber then
			floorWidget:focus()
		end

		floorWidget:setChanged(false)
	end
end

function _createFloorsWidget(unlockFloorsPrice)
	for floorNumber = p_floorAmount, 1, -1 do
		local floorWidget = e_styler:createWidget("FloorPlaceHolder", p_floorPanel, "floor" .. floorNumber)
		local floorConst = p_floorsConfig[floorNumber]

		floorWidget:child("floorTitle"):setText(floorConst.title)

		local floorImage = string.format("images/floors/%s", "floor" .. floorNumber)

		if g_resources.guessFileExists(floorImage, "png") then
			floorWidget:setImageSource(floorImage)
		else
			lWarning("missing floor image %s", floorImage)
		end

		local requiredPlayers = floorConst.requiredPlayers

		_createTeamSizeIcon(floorWidget, requiredPlayers)

		floorWidget.unlockPrice = unlockFloorsPrice[floorNumber]
		floorWidget.id = floorNumber
	end
end

function _createTeamSizeIcon(floorWidget, requiredPlayers)
	local teamSize = floorWidget:rchild("teamSize")
	local teamSizeLabel = floorWidget:rchild("teamSizeLabel")

	teamSize:destroyChildren()

	for i = 1, requiredPlayers do
		e_styler:createWidget("TeamSizeIcon", teamSize)
	end

	local requiredPlayersText = requiredPlayers == 1 and tr("%d player") or tr("%d players")

	teamSizeLabel:setText(string.format(requiredPlayersText, requiredPlayers))
end

function _populateStamina(staminaAmount, maxStaminaAmount)
	p_staminaPanel:destroyChildren()

	for staminaCount = 1, maxStaminaAmount do
		local staminaWidget = e_styler:createWidget("StaminaWidget", p_staminaPanel)

		if staminaAmount < staminaCount then
			staminaWidget:setChecked(true)
		else
			staminaWidget:setChecked(false)
		end
	end

	p_staminaPanel:setTooltip("" .. staminaAmount .. " / " .. maxStaminaAmount .. "")
end

function _updateAvailableRewards(towerPoints, wishPoints, unavailableRewards, purchasedRewards)
	for _, reward in ipairs(p_rewardPanel:getChildren()) do
		local towerCost = reward.rewardCost.towerCost
		local wishCost = reward.rewardCost.wishCost
		local canBuyReward = true

		if towerCost and towerPoints < tonumber(towerCost) then
			canBuyReward = false
		elseif wishCost and wishPoints < tonumber(wishCost) then
			canBuyReward = false
		end

		if unavailableRewards and unavailableRewards[reward.id] then
			canBuyReward = false
		end

		if reward.purchaseConfig then
			local purchaseAmount = purchasedRewards and purchasedRewards[reward.purchaseConfig.identifier] and purchasedRewards[reward.purchaseConfig.identifier].amount

			_updatePurchasedAmount(reward, purchaseAmount)
		end

		reward:rchild("claimRewardButton"):setEnabled(canBuyReward)
	end

	p_rewardPanel:sort(SortOrder.Ascending, _sortRewards)
end

function _showFloorRewards(floor, experience, towerPoints, wishPoints)
	local floorsWidgets = p_floorPanel:getChildren()
	local widget

	for i, floorWidget in ipairs(floorsWidgets) do
		if floorWidget.id == floor then
			widget = floorWidget
		end
	end

	if not widget then
		return
	end

	widget:setChanged(true)

	local experienceWidget = widget:rchild("towerExperienceReward")
	local experience = "+ " .. experience

	experienceWidget:setText(tr("%s experience", experience))

	local towerPointsWidget = widget:rchild("towerPointsReward")
	local text = wishPoints and tr("%s Wish Points") or tr("%s Tower Points")

	towerPointsWidget:setText(tr(text, wishPoints or towerPoints))
	towerPointsWidget:setColor(wishPoints and colors.wishPoints or colors.towerPoints)
end

function onFloorFocusChange(floorWidget)
	if floorWidget:isChecked() then
		p_playButton:disable()

		return
	end

	p_playButton:enable()
end

function onClickFloor(floorWidget)
	if not floorWidget:isChecked() then
		return
	end

	sendRequestToUnlockFloor(floorWidget.id, floorWidget.unlockPrice)
end

function _displayYesNoBox(message, yesCallback)
	local e_msgBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", message, yesCallback)

	e_msgBox:setDestroyOnLoseFocus(true)
end

function sendRequestToBuyReward(rewardPanel)
	local rewardWidget = rewardPanel:getParent()
	local buttonId = rewardWidget.id
	local name = rewardWidget:rchild("rewardName"):getText()
	local message = ""
	local costPanel = rewardWidget:rchild("costPanel")
	local towerCost = rewardWidget.rewardCost.towerCost
	local wishCost = rewardWidget.rewardCost.wishCost

	if towerCost and wishCost then
		message = tr("Are you sure you want to purchase %s for %s Tower Points and %s Wish Points?", name, towerCost, wishCost)
	elseif towerCost and not wishCost then
		message = tr("Are you sure you want to purchase %s for %s Tower Points?", name, towerCost)
	else
		message = tr("Are you sure you want to purchase %s for %s Wish Points?", name, wishCost)
	end

	_displayYesNoBox(message, function()
		g_game.sendExtended(towerOpCode, "itemButton", buttonId)
	end)
end

function sendRequestToEnterFloor()
	local floorWidget = p_floorPanel:getFocusedChild()

	if not floorWidget then
		return
	end

	local floor = floorWidget.id

	_displayYesNoBox(tr("Are you sure you want to enter the %s?", p_floorsConfig[floor].title), function()
		g_game.sendExtended(towerOpCode, "startFloor", floor)
	end)
end

function sendRequestToUnlockFloor(floor, unlockPrice)
	_displayYesNoBox(tr("Are you sure you want to unlock the %s for %d Tower Points?", p_floorsConfig[floor].title, unlockPrice), function()
		g_game.sendExtended(towerOpCode, "unlockFloor", floor)
	end)
end

function sendRequestToShowRewards(floorWidget)
	local floor = floorWidget.id

	if not floor then
		return
	end

	g_game.sendExtended(towerOpCode, "request-floor-rewards", floor)
end

function _sortRewards(a, b)
	if a:isEnabled() ~= b:isEnabled() then
		return a:isEnabled()
	end

	if a.locked ~= b.locked then
		return not a.locked
	end

	if a.blocked ~= b.blocked then
		return not a.blocked
	end

	local wishCostA = a.rewardCost.wishCost
	local wishCostB = b.rewardCost.wishCost
	local towerCostA = a.rewardCost.towerCost
	local towerCostB = b.rewardCost.towerCost

	if not wishCostA and not wishCostB then
		return (towerCostA or 0) < (towerCostB or 0)
	end

	if wishCostA and towerCostB or towerCostA and wishCostB then
		return wishCostA and towerCostB
	end

	return (wishCostA or 0) < (wishCostB or 0)
end
