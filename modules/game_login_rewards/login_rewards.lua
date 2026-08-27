-- chunkname: @/assets/modules/game_login_rewards/login_rewards.klua

local p_opCode = AdditionalExtendedIds.LoginRewards
local p_timerEvent

function init()
	e_styler = g_styler:fork("login_rewards")
	e_mainWindow = e_styler:createWidget("LoginRewardWindow", g_gameRootPanel)
	e_rewardsPanel = e_mainWindow:getChildById("rewardsPanel")
	e_extraRewardPanel = e_mainWindow:getChildById("extraRewardPanel")
	e_bonusAvailablePanel = e_mainWindow:getChildById("bonusAvailablePanel")
	e_activateBonusWindow = e_styler:createWidget("ActivateBonusWindow", g_gameRootPanel)

	g_game.handleExtended(p_opCode, onReceiveOpCode)

	e_guarder = guarder.new(e_mainWindow, e_activateBonusWindow)

	e_guarder:connect(g_game, "onGameEnd", close)
end

function terminate()
	close()
	e_guarder:destroy()
	g_game.unhandleExtended(p_opCode, onReceiveOpCode)
end

function close()
	e_mainWindow:hide()
	e_activateBonusWindow:hide()

	e_animateBonusOnNext = nil

	if e_dialogInputBox then
		e_dialogInputBox:destroy()

		e_dialogInputBox = nil
	end

	if e_bonusAnimationWidget then
		e_bonusAnimationWidget:destroy()

		e_bonusAnimationWidget = nil
	end
end

function onEnter(self)
	local claimButton = self:rchild("claimButton")

	if claimButton:isEnabled() and claimButton.onClick then
		claimButton.onClick()
	else
		close()
	end
end

function showActivateBonusWindow()
	e_activateBonusWindow:raiseActivate()
end

function closeActivateBonusWindow()
	e_activateBonusWindow:hide()
end

function confirmBonus()
	local focus = e_bonusesPanel:getFocusedChild()

	if not focus then
		return
	end

	local chosenBonus = {
		index = focus:getIndex(),
		type = focus.bonus.type
	}

	local function yesFunc()
		g_game.sendExtended(p_opCode, "activate-bonus", chosenBonus)
		closeActivateBonusWindow()
	end

	g_game.displayYesNoBox(tr("Are you sure you want to activate this %s bonus?", focus.bonus.name), yesFunc, nil, true)
end

function onReceiveOpCode(params)
	local action = params.action

	if action == "load-items" then
		_parseLoadItems(params.config, params.items, params.extraReward, params.bonus, params.availableBonus)
	end
end

function _sendClaimItem(eventId)
	local char = g_game.getCharacterName()

	local function func()
		g_game.sendExtended(p_opCode, "claim-item", eventId)
		g_settings.set("rewards-last-char-" .. g_account:getSettingsHash(), char)

		if e_currentClaimItem and e_currentClaimItem.bonus then
			e_animateBonusOnNext = true
		end

		e_currentClaimItem = nil
		e_currentClaimItemWidget = nil
	end

	local oldSettings = "rewards-last-char-" .. g_crypt.encrypt(g_account:getNumber())
	local lastClaimedChar

	if g_settings.get(oldSettings) then
		lastClaimedChar = g_settings.get(oldSettings)

		g_settings.remove(oldSettings)
		g_settings.set("rewards-last-char-" .. g_account:getSettingsHash(), tostring(lastClaimedChar))
	else
		lastClaimedChar = g_settings.get("rewards-last-char-" .. g_account:getSettingsHash())
	end

	if lastClaimedChar and lastClaimedChar ~= char then
		g_game.displayYesNoBox(tr("Are you sure you want to claim your daily gift with this character (%s)?", char), func, nil, true)
	else
		func()
	end
end

function _parseLoadItems(config, items, extraReward, bonus, availableBonus)
	local eventId = config.eventId
	local canClaim = config.canClaim
	local timeToNext = config.timeToNext
	local currentIndex = config.currentIndex

	if p_timerEvent then
		e_guarder:release(p_timerEvent)

		p_timerEvent = nil
	end

	local claimButton = e_mainWindow:recursiveGetChildById("claimButton")

	claimButton:setEnabled(true)

	if canClaim then
		function claimButton.onClick()
			_sendClaimItem(eventId)
		end
	else
		if config.openDiamondShop then
			function claimButton.onClick()
				if e_dialogInputBox then
					e_dialogInputBox:destroy()

					e_dialogInputBox = nil
				end

				local function yesCb()
					e_dialogInputBox = nil

					e_mainWindow:hide()
					modules.game_shop.show()
				end

				local function noCb()
					e_dialogInputBox = nil
				end

				local text = tr("You must be VIP in order to collect this gift. Would you like to acquire VIP benefits? This window will lead you to the Diamond Shop.")

				e_dialogInputBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", text, yesCb, noCb)
			end
		else
			claimButton.onClick = nil

			claimButton:setEnabled(false)
		end

		_setTimer(timeToNext, config.lockedByPz)
	end

	if config.banner then
		local bannerWidget = e_mainWindow:recursiveGetChildById("banner")
		local imagePath = string.format("images/%s", config.banner)

		if gameutil.hasImage(imagePath) then
			bannerWidget:setImageSource(imagePath)
		end
	end

	e_currentClaimItem = nil
	e_currentClaimItemWidget = nil

	_loadItemsPanel(items, currentIndex)
	_loadExtraItemsPanel(extraReward, #items)
	e_bonusAvailablePanel:setVisible(bonus ~= nil)

	if bonus then
		_loadBonusInfoPanel(bonus, availableBonus)
	end
end

function _setTimer(timeToNext, lockedByPz)
	local newText = string.format(e_timeToNextGift.baseText, gameutil.convertTime(timeToNext))

	e_timeToNextGift:mergeStyle(OTMLNode.fromTable({
		text = newText
	}))
	e_timeToNextGift:setChanged(lockedByPz == true)
	e_timeToNextGift:setVisible(true)

	if not lockedByPz then
		modules.game_calendar.parseDailyGift(timeToNext)
	end

	p_timerEvent = e_guarder:cycleEvent(function()
		if not e_mainWindow:isVisible() then
			e_guarder:release(p_timerEvent)

			p_timerEvent = nil

			return
		end

		timeToNext = timeToNext - 1

		local newText = string.format(e_timeToNextGift.baseText, gameutil.convertTime(timeToNext))

		e_timeToNextGift:mergeStyle(OTMLNode.fromTable({
			text = newText
		}))
	end, 1000)
end

function _loadExtraItemsPanel(extraReward, lastRewardDay)
	if not extraReward then
		e_extraRewardPanel:hide()

		return
	end

	local itemIdWidget = e_extraRewardPanel:getChildById("itemId")
	local itemName = string.format("<highlight>%dx %s</highlight>", extraReward.amount, extraReward.itemName)

	itemIdWidget:setItemId(extraReward.spriteId)

	if itemIdWidget:getItem():isStackable() then
		itemIdWidget:setItemCount(extraReward.amount)
	elseif extraReward.amount > 1 then
		itemIdWidget:setOwnCount(extraReward.amount)
	end

	local text = string.format(e_tipLabel.baseText, lastRewardDay, itemName)

	text = string.format("<center><h5>%s</h5></center>", text)

	e_tipLabel:setMarkdown(text)
end

function _loadItemsPanel(items, currentIndex)
	e_rewardsPanel:destroyChildren()

	for index, item in ipairs(items) do
		_createItem(e_rewardsPanel, item, index, currentIndex)
	end

	e_mainWindow:raiseActivate()

	if e_animateBonusOnNext then
		e_guarder:rescheduleEvent("animate-new-bonus", _animateNewBonus, 200)

		e_animateBonusOnNext = nil
	end
end

function _loadBonusInfoPanel(bonusTypes, availableBonus)
	local text = "<center><h5>%s %s</h5></center>"

	if availableBonus == 1 then
		text = string.format(text, e_bonusLabel.baseTextSingular, e_bonusLabel.baseText)
	else
		text = string.format(text, e_bonusLabel.baseTextPlural, e_bonusLabel.baseText)
	end

	text = text:format(availableBonus)

	e_bonusLabel:setMarkdown(text)

	local hasBonus = availableBonus > 0

	e_bonusAvailablePanel:rchild("greenAnimationPanel"):setVisible(hasBonus)
	e_activateBonusButton:setEnabled(hasBonus)
	e_bonusesPanel:destroyChildren()

	for _, bonus in ipairs(bonusTypes) do
		local bonusWidget = e_styler:createWidget("BonusItem", e_bonusesPanel)

		bonusWidget:setTooltip(tr("You will receive bonus %s for %s.", bonus.name, gameutil.convertTime(bonus.duration)))
		bonusWidget:rchild("bonus"):setItemId(bonus.itemId)
		bonusWidget:rchild("name"):setText(gameutil.convertTime(bonus.duration))

		bonusWidget.bonus = bonus
	end
end

function _createItem(parent, item, index, currentIndex)
	local widget = e_styler:createWidget("DailyRewardItem", parent)
	local label = widget:getChildById("dayLabel")
	local itemWidget = widget:getChildById("itemPreview")

	itemWidget:setItemId(item.spriteId)

	if itemWidget:getItem():isStackable() then
		itemWidget:setItemCount(item.amount)
	elseif item.amount > 1 then
		itemWidget:setOwnCount(item.amount)
	end

	item.itemName = item.itemName:ucnonspaces()

	if item.amount > 1 then
		item.itemName = string.format("%dx %s", item.amount, item.itemName)
	end

	if item.unique then
		item.itemName = string.format("%s\n%s", item.itemName, tr("Unique item"))
	end

	if item.bonus then
		if item.amount > 1 then
			widget:setTooltip(tr("%sx Monthly Bonuses", item.amount))
		else
			widget:setTooltip(tr("%sx Monthly Bonus", item.amount))
		end
	else
		widget:setTooltip(item.itemName)
	end

	widget:setChecked(item.highlight)

	local vip = widget:getChildById("vip")

	vip:setVisible(item.vip == true)

	if item.current then
		if not item.acquired then
			widget:on()
			e_timeToNextGift:hide()
		end

		e_currentClaimItem = item
		e_currentClaimItemWidget = itemWidget
	end

	if item.acquired then
		label:check()
	elseif index < currentIndex then
		label:change()
	else
		widget:child("claimed"):hide()
		label:setText(string.format(label.baseText, index))
		itemWidget:setOpacity(1)
	end
end

function _animateNewBonus()
	g_game.playInterfaceSound("notification_04")

	local fromPos = e_currentClaimItemWidget:getPosition()

	e_bonusAnimationWidget = e_styler:createWidget("AnimationWidget", g_gameRootPanel)

	e_bonusAnimationWidget:raise()
	e_bonusAnimationWidget:setPosition(fromPos)

	local toPos = e_activateBonusButton:getPosition()

	toPos.x = toPos.x + e_activateBonusButton:getWidth() / 2 - e_bonusAnimationWidget:getWidth() / 2
	toPos.y = toPos.y + e_activateBonusButton:getHeight() / 2 - e_bonusAnimationWidget:getHeight() / 2

	local xTransition = e_bonusAnimationWidget:applyTransition("x", toPos.x, "1.8s cubic ease-inout")
	local yTransition = e_bonusAnimationWidget:applyTransition("y", toPos.y, "1.8s cubic ease-inout")

	xTransition:setFinishedCallback(function(self, skipped)
		local opacityTransition = self:applyTransition("opacity", 0, "0.5s")

		opacityTransition:setFinishedCallback(function(self, skipped)
			e_bonusAnimationWidget = nil

			self:destroy()
		end)
	end)
end
