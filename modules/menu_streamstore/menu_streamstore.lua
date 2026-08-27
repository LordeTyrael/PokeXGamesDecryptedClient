-- chunkname: @/assets/modules/menu_streamstore/menu_streamstore.klua

local _requestStore, _setupStreamStore, _setupProgressBar, _setupStoreItems, _setupStoreItem, _setupItemInfo, _applyStoreItemTransition, _updateStoreItemByIdentifier, _calculateNewStoreHeight, _updateNewBalance, _getRemainingWeeklyTime, _setupChestItem, _changeChestState, _chestLoop, _showConfirmationToOpenChest, _confirmOpenChest, _generateOpenFrames, _showReceivedChestRewards, _onFinishOpenState, _onFinishCloseState, _onFinishCancelOpenState, p_acquisitionPanel, p_chestDetailsPanel, p_receivedChestRewards, p_currentChestAmount, p_internalWeb, p_chestInfo, p_seasonInfo, p_storeInfo
local p_chestStates = {
	standard = {
		loop = true,
		frames = {
			"idle_chest",
			"jump_chest"
		}
	},
	hover = {
		loop = true,
		frames = {
			"hover_loop_chest",
			"hover_jump_chest"
		}
	},
	click = {
		frames = {
			"expanding_chest",
			"expanded_loop_chest"
		},
		onStartCallback = function()
			_showConfirmationToOpenChest()
		end
	},
	["cancel-open"] = {
		changeTo = "standard",
		frames = {
			"contract_chest"
		},
		onFinishCallback = function()
			_onFinishCancelOpenState()
		end
	},
	open = {
		changeTo = "opened-loop",
		generateFrames = function()
			return _generateOpenFrames()
		end,
		onFinishCallback = function()
			_onFinishOpenState()
		end
	},
	["opened-loop"] = {
		frames = {
			"expanded_opened_loop_chest"
		}
	},
	close = {
		changeTo = "standard",
		frames = {
			"expanded_closing_chest"
		},
		onFinishCallback = function()
			_onFinishCloseState()
		end
	}
}
local p_assetsByFrame = {
	idle_chest = {
		delay = 3000,
		image = "idle_chest"
	},
	jump_chest = {
		delay = 1000,
		image = "jump_chest"
	},
	hover_loop_chest = {
		delay = 3000,
		image = "hover_loop_chest"
	},
	hover_jump_chest = {
		delay = 1000,
		image = "hover_jump_chest"
	},
	expanding_chest = {
		delay = 700,
		music = "music/streamstore_chest",
		image = "expanding_chest"
	},
	expanded_loop_chest = {
		delay = 1000,
		image = "expanded_loop_chest"
	},
	contract_chest = {
		delay = 1000,
		image = "contract_chest"
	},
	expanded_jump_chest = {
		delay = 1000,
		sound = "chest_jump",
		image = "expanded_jump_chest"
	},
	expanded_opening_chest = {
		delay = 1000,
		sound = "chest_opening",
		image = "expanded_opening_chest"
	},
	expanded_opened_loop_chest = {
		delay = 1000,
		image = "expanded_opened_loop_chest"
	},
	expanded_closing_chest = {
		delay = 1000,
		image = "expanded_closing_chest"
	}
}

function init()
	e_styler = g_styler:fork("menu_streamstore")
	e_streamStore = e_styler:createWidget("StreamStore", g_rootWidget)
	e_stateGuard = guarder.new()
	e_guarder = guarder.new(e_stateGuard, e_streamStore)
	p_internalWeb = g_internalGameWeb:newSession(e_guarder)

	g_states:refreshState("menu_streamstore")
end

function terminate()
	if p_acquisitionPanel or p_chestDetailsPanel then
		modules.menu_background.unlock(true)
	end

	e_guarder:destroy()
end

function enter()
	modules.menu_background.displayLoadMessage(tr("Loading store..."))
	e_streamStore:on()
	e_streamStore:setCustomState("loading", true)
	p_internalWeb:connectProtocol()
	_requestStore()
	modules.menu_watch.rescheduleAutoRefreshStreamAccount()
end

function leave()
	e_streamStore:off()

	if p_acquisitionPanel or p_chestDetailsPanel then
		modules.menu_background.unlock(true)
	end

	if e_chestImage.state == "opened-loop" then
		closeChestReceivedRewards()
	end

	modules.menu_watch.stopAutoRefreshStreamAccount()
	modules.menu_background.hideMessage()
	_changeChestState("standard")
	toggleStore(true)
	e_stateGuard:releaseAll()
end

function _requestStore()
	coroutine.try(function()
		local body, header = p_internalWeb:asyncGet("/api/twitch/summary", true)
		local res = cjson.decode(body)
		local data = res.data

		if not data.seasonInfo then
			modules.menu_background.displayStaticMessage(tr("No season available."))

			return
		end

		e_streamStore:setCustomState("loading", false)
		modules.menu_background.hideMessage()
		_setupStreamStore(data)
	end, function(e)
		local msg = modules.menu_watch.getErrorMessage(e)

		modules.menu_background.displayStaticMessage(tr("Error loading store season: %s", msg))
	end)
end

function _setupStreamStore(data)
	p_seasonInfo = data.seasonInfo

	local resetStoreLabel = e_streamStore:rchild("resetStoreLabel")
	local resetTimestamp = p_seasonInfo.resetInfo and p_seasonInfo.resetInfo.resetTimestamp or 0
	local timeLeft = math.max(0, resetTimestamp - os.time())
	local daysLeft = gameutil.getTimeSplit(timeLeft)

	resetStoreLabel:setChanged(daysLeft <= 3)

	if timeLeft <= 900 then
		resetStoreLabel:setText(tr("The store and your points will reset soon."))
	else
		resetStoreLabel:setText(tr("The store and your points will reset in %s.", gameutil.convertTime(timeLeft)))
	end

	local activeEventLabel = e_streamStore:rchild("activeEventLabel")

	if p_seasonInfo.eventInfo then
		activeEventLabel:show()
		activeEventLabel:setText(activeEventLabel.baseText:format(p_seasonInfo.eventInfo.name))
	else
		activeEventLabel:hide()
	end

	local chestInfo = data.chestInfo

	if chestInfo then
		p_chestInfo = chestInfo
		p_chestInfo.pity.progress = data.userInfo.chestsPurchasesInfo.count
		p_chestInfo.pity.hasReceivedPityReward = data.userInfo.chestsPurchasesInfo.hasReceivedPityReward
		p_chestInfo.totalRewardsPercentage = 0

		for item in ivalues(p_chestInfo.randomReward) do
			p_chestInfo.totalRewardsPercentage = p_chestInfo.totalRewardsPercentage + item.chance
		end
	end

	e_streamStore:setCustomState("disableChest", chestInfo == nil)

	p_storeInfo = data.storeInfo

	_changeChestState("standard")
	setupUserProfile()
	_setupStoreItems()
	setupChestButtons()
	_setupProgressBar()

	if not g_settings.getBoolean("streamStoreInformation" .. SEASON_ID) then
		showStreamStoreInformation()
		g_settings.setBoolean("streamStoreInformation" .. SEASON_ID, true)
	end
end

function setupUserProfile()
	local streamAccount = g_account:getStreamAccount()

	if not streamAccount then
		return
	end

	local userPanel = e_streamStore:rchild("userPanel")

	userPanel:rchild("userCoins"):setText(tr(streamAccount.points))
	userPanel:rchild("username"):setText(streamAccount.username)
	userPanel:rchild("warningVip"):setVisible(not g_account:isVIP())

	local remainingWeeklyScore = streamAccount.remainingWeeklyScore
	local hoursLeft = userPanel:rchild("hoursLeft")
	local convertedTime, hours = _getRemainingWeeklyTime(remainingWeeklyScore)

	hoursLeft:rchild("hours"):setText(hours)

	if remainingWeeklyScore == 0 then
		hoursLeft:setTooltip(tr("You have reached your limit for bonus points this week."))
	else
		hoursLeft:setTooltip(tr("You can still watch streams for %s receiving bonus points.", convertedTime))
	end
end

function _setupProgressBar()
	if not p_chestInfo then
		return
	end

	local hasReceivedPityReward = p_chestInfo.pity.hasReceivedPityReward
	local textProgressLabel = e_streamStore:rchild("textProgress")
	local firstNumberProgressLabel = e_streamStore:rchild("firstNumberProgress")
	local secondNumberProgressLabel = e_streamStore:rchild("secondNumberProgress")
	local limit = p_chestInfo.pity.limit
	local progress = hasReceivedPityReward and limit or p_chestInfo.pity.progress

	if hasReceivedPityReward then
		textProgressLabel:setText(tr("You already found %s", p_chestInfo.pity.name))
	else
		textProgressLabel:setText(tr("chests opened to find %s", p_chestInfo.pity.name))
		firstNumberProgressLabel:setText(math.min(progress, limit))
		secondNumberProgressLabel:setText("/" .. limit)
	end

	firstNumberProgressLabel:setChanged(hasReceivedPityReward)
	secondNumberProgressLabel:setChanged(hasReceivedPityReward)
	textProgressLabel:setChanged(hasReceivedPityReward)

	local value = math.floor(progress * 100 / limit)

	e_streamProgressBar:applyTransition("percent", value, "1s cubic")
end

function _setupStoreItems()
	local container = e_showStoreBg:rchild("container")

	container:destroyChildren()

	if p_storeInfo then
		for item in ivalues(p_storeInfo) do
			local widget = e_styler:createWidget("StoreItemPlaceHolder", container)

			widget.item = item
		end
	end
end

function _setupStoreItem(self)
	local item = self.item

	self:setId(item.identifier)
	self:rchild("name"):setText(item.name)
	self:rchild("price"):setText(tr(item.price))
	self:setEnabled(item.remainingPurchases > 0)

	if item.remainingPurchases > 0 then
		self:rchild("remaining"):setText(tr("%s remaining", item.remainingPurchases))
	else
		self:rchild("remaining"):setText(tr("SOLD OUT"))
	end

	local itemWidget = self:rchild("item")
	local rewards = item.rewards

	_setupItemInfo(itemWidget, rewards[1])

	itemWidget.rewards = rewards
	itemWidget.transitionIndex = 1

	if #rewards > 1 then
		_applyStoreItemTransition(itemWidget)
	end
end

function _setupItemInfo(widget, item)
	item.count = item.count or 1

	widget:setItemId(item.id)

	local realItem = widget:getItem()

	if realItem:isStackable() then
		widget:setItemCount(item.count)
	else
		widget:setOwnCount(item.count)
	end
end

function _applyStoreItemTransition(widget)
	if not widget or not e_showStoreBg.isExpanded then
		return
	end

	local transition = widget:applyTransition("opacity", 1e-12, "1500ms")

	transition:setFinishedCallback(function()
		local index = widget.transitionIndex

		index = index + 1

		if index > #widget.rewards then
			index = 1
		end

		widget.transitionIndex = index

		local item = widget.rewards[index]

		_setupItemInfo(widget, item)

		local finishTransition = widget:applyTransition("opacity", 1, "1500ms")

		finishTransition:setFinishedCallback(function()
			_applyStoreItemTransition(widget)
		end)
	end)
end

function _updateStoreItemByIdentifier(item)
	local widget = e_showStoreBg:rchild("container"):rchild(item.identifier)

	if widget then
		local itemInfo = widget.item

		itemInfo.remainingPurchases = item.remainingPurchases

		widget:setEnabled(item.remainingPurchases > 0)

		if item.remainingPurchases > 0 then
			widget:rchild("remaining"):setText(tr("%s remaining", item.remainingPurchases))
		else
			widget:rchild("remaining"):setText(tr("SOLD OUT"))
		end
	end
end

function onFirstDrawStoreItem(self)
	self:setLayoutUpdatesEnabled(false)
	self:mergeStyle(e_styler:getStyle("StoreItem"))

	local dummy = e_styler:createWidget("StoreItem")

	dummy:getLayout():disableUpdates()

	for child in ivalues(dummy:getChildren()) do
		child:setParent(self, true)
	end

	dummy:destroy()
	disconnect(self, "onFirstDraw")
	_setupStoreItem(self)
	self:setLayoutUpdatesEnabled(true)
end

function _calculateNewStoreHeight()
	local newStoreHeight
	local heightScaleFactor = math.ceil(e_showStoreBg.expandedHeight / e_showStoreBg.contractedHeight)

	if e_showStoreBg.isExpanded then
		newStoreHeight = math.floor(e_showStoreBg:getHeight() / heightScaleFactor)
	else
		newStoreHeight = math.floor(e_showStoreBg:getHeight() * heightScaleFactor)
	end

	return newStoreHeight
end

function toggleStore(forceClose)
	if forceClose then
		if not e_streamStore:isChecked() then
			return
		end

		e_streamStore:forwardTransitions()
	elseif e_showStoreBg.inTransition then
		return
	end

	e_streamStore:setChecked(not e_streamStore:isChecked())

	local newStoreHeight = _calculateNewStoreHeight()

	e_showStoreBg.isExpanded = not e_showStoreBg.isExpanded
	e_showStoreBg.inTransition = true

	local transition = e_showStoreBg:applyTransition("height", newStoreHeight, "200ms")

	transition:setFinishedCallback(function()
		e_showStoreBg.inTransition = false
	end)

	if e_showStoreBg.isExpanded then
		local container = e_showStoreBg:rchild("container")

		for child in ivalues(container:getChildren()) do
			local itemWidget = child:rchild("item")

			if itemWidget and itemWidget.rewards and #itemWidget.rewards > 1 then
				_applyStoreItemTransition(itemWidget)
			end
		end
	end
end

function showStreamStoreInformation()
	local resetDate = gameutil.getFormatedDateByTime(p_seasonInfo.resetInfo.resetTimestamp).stringDate
	local interval = gameutil.convertTime(p_seasonInfo.points.interval)
	local text = string.format(SYSTEM_INFORMATION_TEXT, resetDate, interval, p_seasonInfo.points.add, p_seasonInfo.points.pointsAfterWeeklyTimes, interval)

	if p_seasonInfo.eventInfo then
		text = string.format("%s %s", text, string.format(SYSTEM_INFORMATION_TEXT_EVENT_COMPLEMENT, p_seasonInfo.eventInfo.name, p_seasonInfo.points.eventExtra, interval))
	end

	text = string.format("%s<br/><br/><highlight>%s</highlight>", text, SYSTEM_INFORMATION_TEXT_VIP_WARNING)

	modules.menu_background.displayTextWindow(tr("System Information"), text)
end

function changePurchaseAmount(value)
	local valueWidget = p_acquisitionPanel:rchild("value")
	local plusButton = p_acquisitionPanel:rchild("plusButton")
	local minusButton = p_acquisitionPanel:rchild("minusButton")
	local newValue = math.clamp(valueWidget.value + value, 1, valueWidget.maxValue)

	valueWidget.value = newValue

	plusButton:setEnabled(newValue < valueWidget.maxValue)
	minusButton:setEnabled(newValue > 1)
	valueWidget:setText(valueWidget.value)
	_updateNewBalance()
end

function _updateNewBalance()
	local streamAccount = g_account:getStreamAccount()
	local userPoints = streamAccount and streamAccount.points or 0
	local itemInfo = p_acquisitionPanel.item
	local value = tonumber(p_acquisitionPanel:rchild("value"):getText())
	local totalPrice = itemInfo.price * value
	local newBalanceWidget = p_acquisitionPanel:rchild("newBalance")
	local newBalance = userPoints - totalPrice

	newBalanceWidget:setText(string.format(newBalanceWidget.baseText, tr(newBalance)))
	newBalanceWidget:setChanged(newBalance < 0)
	p_acquisitionPanel:rchild("confirmButton"):setEnabled(newBalance >= 0)
	p_acquisitionPanel:rchild("price"):setText(tr(totalPrice))

	local container = p_acquisitionPanel:rchild("container")

	for widget in ivalues(container:getChildren()) do
		local item = widget.item
		local countWidget = widget:rchild("count")

		if item.duration then
			local days, hours, min = gameutil.getTimeSplit(item.duration * value)
			local totalDurationInMinutes = days * 24 * 60 + hours * 60 + min

			countWidget:setText(string.format("%s%s", totalDurationInMinutes, tr("min___minutes")))
		else
			countWidget:setText(string.format("%sx", item.count * value))
		end
	end

	p_acquisitionPanel.value = value
end

function _getRemainingWeeklyTime(remainingWeeklyScore)
	if not p_seasonInfo then
		return 0
	end

	local interval = p_seasonInfo.points.interval
	local seconds = interval * remainingWeeklyScore
	local convertedTime = gameutil.convertTime(seconds)
	local days, hours, minutes = gameutil.getTimeSplit(seconds)
	local totalHours = days * 24 + hours

	if totalHours == 0 and minutes > 0 then
		totalHours = 1
	end

	return convertedTime, totalHours
end

function showAcquisitionPanel(self)
	modules.menu_background.lock(hideFinishAcquisitionPanel)

	p_acquisitionPanel = e_styler:createWidget("AcquisitionPanel", g_rootWidget)

	e_stateGuard:acquire(p_acquisitionPanel)

	local container = p_acquisitionPanel:rchild("container")
	local itemInfo = self.item

	p_acquisitionPanel.item = itemInfo

	for item in ivalues(itemInfo.rewards) do
		local widget = e_styler:createWidget("AcquisitionItem", container)
		local itemWidget = widget:rchild("item")

		item.count = item.count or 1

		_setupItemInfo(itemWidget, item)
		widget:rchild("count"):setText(item.count .. "x")
		widget:rchild("name"):setText(item.name)
		widget:rchild("unique"):setVisible(item.unique)

		widget.item = item
	end

	p_acquisitionPanel:rchild("value").maxValue = itemInfo.remainingPurchases

	local maxPurchaseWidget = p_acquisitionPanel:rchild("maxPurchase")

	maxPurchaseWidget:setText(string.format(maxPurchaseWidget.baseText, tr(itemInfo.remainingPurchases)))
	changePurchaseAmount(0)
	p_acquisitionPanel:raiseActivate()
end

function hideFinishAcquisitionPanel()
	e_stateGuard:release(p_acquisitionPanel)

	p_acquisitionPanel = nil
end

function confirmAcquisition()
	local identifier = p_acquisitionPanel.item.identifier
	local amount = p_acquisitionPanel.value

	p_acquisitionPanel:rchild("confirmButton"):check()
	coroutine.try(function()
		local body, header = p_internalWeb:asyncPost("/api/twitch/shop/order/rewards", cjson.encode({
			[identifier] = amount
		}))
		local res = cjson.decode(body)
		local data = res.data

		if p_acquisitionPanel or p_chestDetailsPanel then
			modules.menu_background.unlock(true)
		end

		modules.menu_watch.setupStreamAccount({
			points = data.userInfo.points
		})
		_updateStoreItemByIdentifier(data.purchasesRemaining[1])

		local box = UIMessageBox.displayOkBox("MessageBox", "xf00c", tr("You have successfully purchased your package! To collect your reward, please check your in-game Mailbox."))

		box:setDestroyOnLoseFocus(true)
	end, function(e)
		if p_acquisitionPanel or p_chestDetailsPanel then
			modules.menu_background.unlock(true)
		end

		local msg = modules.menu_watch.getErrorMessage(e)
		local box = UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", tr("Error purchasing item: %s", msg))

		box:setDestroyOnLoseFocus(true)
	end)
end

function showChestDetails()
	if not p_chestInfo then
		return
	end

	modules.menu_background.lock(hideChestDetailsPanel)

	p_chestDetailsPanel = e_styler:createWidget("ChestDetailsPanel", g_rootWidget)

	e_stateGuard:acquire(p_chestDetailsPanel)

	local container = p_chestDetailsPanel:rchild("container")
	local detailsDescriptionLabel = container:rchild("detailsDescription")

	detailsDescriptionLabel:setHTML(string.format(CHEST_DETAILS_TEXT, p_chestInfo.pity.limit))

	for item in ivalues(p_chestInfo.randomReward) do
		local widget = e_styler:createWidget("ChestItemPlaceHolder", container)

		widget.item = item
	end

	p_chestDetailsPanel:raiseActivate()
end

function hideChestDetailsPanel()
	e_stateGuard:release(p_chestDetailsPanel)

	p_chestDetailsPanel = nil
end

function _setupChestItem(self)
	local item = self.item

	self:rchild("item"):setItemId(item.id)
	self:rchild("name"):setText(item.name)

	local configByRarity = CONFIG_BY_RARITY[item.rarity]

	if configByRarity then
		local color = configByRarity.color

		self:rchild("rarity"):setText(configByRarity.name)
		self:rchild("itemPanel"):setBorderColor(color)
		self:rchild("rarity"):setColor(color)
		self:rchild("descriptionPanel"):setImageColor(color)
	end

	local rarityProbabilityWidget = self:rchild("rarityProbability")

	rarityProbabilityWidget:setText(string.format(rarityProbabilityWidget.baseText, item.chance / p_chestInfo.totalRewardsPercentage * 100))
end

function setupChestButtons()
	if not p_chestInfo or e_guarder:isAcquired("opening-chest") then
		return
	end

	local streamAccount = g_account:getStreamAccount()
	local userPoints = streamAccount and streamAccount.points or 0

	e_openChest:setText(string.format(e_openChest.baseText, tr(p_chestInfo.price)))

	e_openChest.price = p_chestInfo.price

	e_openChest:setEnabled(userPoints >= e_openChest.price)
	e_openMaxChest:setText(string.format(e_openMaxChest.baseText, tr(p_chestInfo.price * 10)))

	e_openMaxChest.price = p_chestInfo.price * 10

	e_openMaxChest:setEnabled(userPoints >= e_openMaxChest.price)
end

function onFirstDrawChestItem(self)
	self:setLayoutUpdatesEnabled(false)
	self:mergeStyle(e_styler:getStyle("ChestItem"))

	local dummy = e_styler:createWidget("ChestItem")

	dummy:getLayout():disableUpdates()

	for child in ivalues(dummy:getChildren()) do
		child:setParent(self, true)
	end

	dummy:destroy()
	disconnect(self, "onFirstDraw")
	_setupChestItem(self)
	self:setLayoutUpdatesEnabled(true)
end

function _changeChestState(state)
	e_chestImage.state = state
	e_chestImage.frameIndex = 0

	e_stateGuard:release("chest-loop")
	_chestLoop()
end

function _chestLoop()
	local state = e_chestImage.state
	local stateConfig = state and p_chestStates[state]

	if not state or not stateConfig then
		return
	end

	if e_chestImage.lastState ~= state then
		if stateConfig.onStartCallback then
			stateConfig.onStartCallback()
		end

		if stateConfig.generateFrames then
			stateConfig.generatedFrames = stateConfig.generateFrames()
		end

		e_chestImage.lastState = state
	end

	local stateFrames = stateConfig.generatedFrames or stateConfig.frames
	local frameIndex = e_chestImage.frameIndex + 1

	if frameIndex > #stateFrames then
		if stateConfig.changeTo then
			_changeChestState(stateConfig.changeTo)

			return
		elseif stateConfig.loop then
			frameIndex = 1
		end
	end

	local frame = stateFrames[frameIndex]
	local assets = frame and p_assetsByFrame[frame]

	if not assets then
		return
	end

	e_chestImage.frameIndex = frameIndex

	if assets.sound then
		g_game.playInterfaceSound(assets.sound)
	end

	if assets.music then
		g_sounds.clearMusicQueue()
		g_sounds.queueMusicEx(assets.music, 0.15)
	end

	e_chestImage:restartImageAnimation()

	local imagePath = "/assets/modules/menu_streamstore/images/chest/" .. assets.image

	e_chestImage:setImageSource(imagePath)

	if frameIndex == #stateFrames and stateConfig.onFinishCallback then
		stateConfig.onFinishCallback()
	end

	e_stateGuard:rescheduleEvent("chest-loop", function()
		_chestLoop()
	end, assets.delay)
end

function onHoverChestButtons(self, hovered)
	if hovered then
		_changeChestState("hover")
	elseif e_chestImage.state == "hover" then
		_changeChestState("standard")
	end
end

function onClickOpenChest(amount)
	if not p_chestInfo then
		return
	end

	e_openMaxChest:disable()
	e_openChest:disable()
	modules.menu_navbar.hide()
	e_backgroundOverlay:change()

	p_currentChestAmount = amount

	e_guarder:acquire("opening-chest", function()
		modules.menu_navbar.show()
		modules.menu_background.playStartupMusic()
	end)
	_changeChestState("click")
end

function _showConfirmationToOpenChest()
	local msg = tr("Opening %s chests will cost you %s points. Do you want to continue?", p_currentChestAmount, tr(p_currentChestAmount * p_chestInfo.price))

	if p_currentChestAmount == 1 then
		msg = tr("Opening %s chest will cost you %s points. Do you want to continue?", p_currentChestAmount, tr(p_currentChestAmount * p_chestInfo.price))
	end

	local cancelButton = e_confirmOpenChestPanel:rchild("cancelButton")
	local continueButton = e_confirmOpenChestPanel:rchild("continueButton")

	cancelButton:disable()
	continueButton:disable()
	e_confirmOpenChestPanel:rchild("label"):setText(msg)
	e_confirmOpenChestPanel:change()

	local label = e_confirmOpenChestPanel:rchild("label")

	label:applyTransition("opacity", "1", "600ms")
	cancelButton:applyTransition("opacity", "1", "600ms")

	local transition = continueButton:applyTransition("opacity", "1", "600ms")
	local frameAssets = p_assetsByFrame.expanding_chest

	e_stateGuard:scheduleEvent(function()
		cancelButton:enable()
		continueButton:enable()
	end, frameAssets.delay)
end

function cancelOpenChest()
	p_currentChestAmount = nil

	e_backgroundOverlay:unchange()
	e_confirmOpenChestPanel:unchange()
	e_guarder:release("opening-chest")
	e_confirmOpenChestPanel:recursiveForwardTransitions()
	e_confirmOpenChestPanel:rchild("label"):setOpacity(0)
	e_confirmOpenChestPanel:rchild("cancelButton"):setOpacity(0)
	e_confirmOpenChestPanel:rchild("continueButton"):setOpacity(0)
	_changeChestState("cancel-open")
end

function continueOpenChest()
	e_confirmOpenChestPanel:unchange()
	e_confirmOpenChestPanel:recursiveForwardTransitions()
	e_confirmOpenChestPanel:rchild("label"):setOpacity(0)
	e_confirmOpenChestPanel:rchild("cancelButton"):setOpacity(0)
	e_confirmOpenChestPanel:rchild("continueButton"):setOpacity(0)
	_confirmOpenChest(p_currentChestAmount)

	p_currentChestAmount = nil
end

function _confirmOpenChest(amount)
	coroutine.try(function()
		local body, header = p_internalWeb:asyncPost("/api/twitch/shop/order/chests", cjson.encode({
			amount = amount
		}))
		local res = cjson.decode(body)
		local data = res.data

		p_chestInfo.pity.progress = data.userInfo.chestsPurchasesInfo.count
		p_chestInfo.pity.hasReceivedPityReward = data.userInfo.chestsPurchasesInfo.hasReceivedPityReward
		p_receivedChestRewards = data.rewards

		modules.menu_watch.setupStreamAccount({
			points = data.userInfo.points
		})
		e_receivedRewardsPanel:change()
		e_stateGuard:scheduleEvent(function()
			_changeChestState("open")
		end, 300)
	end, function(e)
		local msg = modules.menu_watch.getErrorMessage(e)
		local box = UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", tr("Error opening chest: %s", msg))

		box:setDestroyOnLoseFocus(true)
		_changeChestState("cancel-open")
		e_backgroundOverlay:unchange()
		e_confirmOpenChestPanel:unchange()
		e_receivedRewardsPanel:unchange()
		e_guarder:release("opening-chest")
	end)
end

function _generateOpenFrames()
	if not p_receivedChestRewards then
		return
	end

	local maxJumps = 1

	for item in ivalues(p_receivedChestRewards) do
		local jumps = item.rarity and CONFIG_BY_RARITY[item.rarity] and CONFIG_BY_RARITY[item.rarity].jumps

		if jumps and maxJumps < jumps then
			maxJumps = jumps
		end
	end

	local frames = {}

	for i = 1, maxJumps do
		table.insert(frames, "expanded_loop_chest")
		table.insert(frames, "expanded_jump_chest")
	end

	table.insert(frames, "expanded_loop_chest")
	table.insert(frames, "expanded_opening_chest")

	return frames
end

function _showReceivedChestRewards(ignoreTransitions)
	e_receivedRewardsPanel:rchild("skipButton"):hide()

	if not p_receivedChestRewards then
		return
	end

	table.sort(p_receivedChestRewards, function(a, b)
		return a.rarity > b.rarity
	end)

	local container = e_receivedRewardsPanel:rchild("container")
	local layout = container:getLayout()
	local itemsDelay = 200
	local labelsDelay

	if #p_receivedChestRewards > 1 then
		layout:setAlign(AlignmentFlag.Left)

		labelsDelay = 2000
	else
		layout:setAlign(AlignmentFlag.Center)

		labelsDelay = 200
	end

	if ignoreTransitions then
		itemsDelay = 0
		labelsDelay = 10

		g_game.playInterfaceSound("chest_loot")
	end

	for i, item in ipairs(p_receivedChestRewards) do
		local widget = e_styler:createWidget("ChestReceivedItem", container)

		_setupItemInfo(widget:rchild("item"), item)
		widget:setTooltip(item.name)

		local configByRarity = CONFIG_BY_RARITY[item.rarity]

		if configByRarity then
			local imagePath

			if item.unique then
				imagePath = configByRarity.imagePath.unique
			else
				imagePath = configByRarity.imagePath.default
			end

			widget:setImageSource(imagePath)
		end

		e_stateGuard:scheduleEvent(function()
			if not ignoreTransitions then
				g_game.playInterfaceSound("chest_loot")
			end

			widget:check()
		end, i * itemsDelay)
	end

	local label = e_receivedRewardsPanel:rchild("label")

	label:applyTransition("opacity", "1", labelsDelay .. "ms")

	local closeLabel = e_receivedRewardsPanel:rchild("closeLabel")

	closeLabel:applyTransition("opacity", "1", labelsDelay .. "ms")
	e_guarder:scheduleEvent(function()
		connect(e_backgroundOverlay, "onMouseDown", function()
			closeChestReceivedRewards(true)
		end)
	end, 200)

	p_receivedChestRewards = nil
end

function closeChestReceivedRewards(mustChangeState)
	e_backgroundOverlay:unchange()
	e_receivedRewardsPanel:unchange()
	e_guarder:release("opening-chest")
	e_receivedRewardsPanel:recursiveForwardTransitions()
	e_receivedRewardsPanel:rchild("skipButton"):show()
	e_receivedRewardsPanel:rchild("closeLabel"):setOpacity(0)
	e_receivedRewardsPanel:rchild("label"):setOpacity(0)
	e_receivedRewardsPanel:rchild("container"):destroyChildren()

	if mustChangeState then
		_changeChestState("close")
	end
end

function skipChestAnimation()
	if e_chestImage.state == "opened-loop" then
		return
	end

	_changeChestState("opened-loop")
	_showReceivedChestRewards(true)
end

function _onFinishOpenState()
	local frameAssets = p_assetsByFrame.expanded_opening_chest

	e_stateGuard:scheduleEvent(function()
		_showReceivedChestRewards()
	end, frameAssets.delay)
end

function _onFinishCloseState()
	disconnect(e_backgroundOverlay, "onMouseDown")

	local frameAssets = p_assetsByFrame.expanded_closing_chest

	e_stateGuard:scheduleEvent(function()
		setupChestButtons()
		_setupProgressBar()
	end, frameAssets.delay)
end

function _onFinishCancelOpenState()
	local frameAssets = p_assetsByFrame.contract_chest

	e_stateGuard:scheduleEvent(function()
		setupChestButtons()
	end, frameAssets.delay)
end
