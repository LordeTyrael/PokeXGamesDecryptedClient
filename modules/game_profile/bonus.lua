-- chunkname: @/assets/modules/game_profile/bonus.klua

Bonus = {}

function Bonus.init()
	local tabContent = e_profilePublicWindow:rchild("optionsTabContent")
	local bonusTabBarPanel = tabContent:rchild("bonusTabBarPanel")

	e_bonusList = bonusTabBarPanel:rchild("bonusList")
	e_bonusInventory = bonusTabBarPanel:rchild("bonusInventory")

	e_guarder:connect(g_game, "onGameEnd", Bonus.offline)
end

function Bonus.terminate()
	return
end

function Bonus.offline()
	e_guarder:release("bonus-confirmation")
end

function Bonus.onOpenProfile()
	Bonus.requestShop()
end

function Bonus.requestShop()
	g_game.sendExtended(Opcode, "bonus-request-shop")
end

function Bonus.parseShop(shop)
	local bonusList = e_bonusList

	bonusList:destroyChildren()

	for bonus in ivalues(shop) do
		Bonus.addBonusToList(bonus, bonusList)
	end
end

function Bonus.parseFinishPurchase(success, message)
	if success then
		displayFadeMessage(tr("Bonus activated!"), g_mouse.getCursorPosition())
	else
		UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", message)
	end
end

function Bonus.setupBonusInventory(inventory)
	local bonusList = e_bonusList

	bonusList:destroyChildren()

	for bonus in ivalues(inventory) do
		if bonus.type == "generic" then
			-- block empty
		else
			Bonus.addBonusToList(bonus, bonusList)
		end
	end
end

function Bonus.setupGenericBonus(bonus)
	local genericBonusExplanation = e_bonusMainWindow:rchild("genericBonusExplanation")
	local text

	if bonus.amount >= 1 then
		if bonus.amount == 1 then
			text = string.format(genericBonusExplanation.baseTextSingular, bonus.amount)
		else
			text = string.format(genericBonusExplanation.baseTextPlural, bonus.amount)
		end

		if bonus.timeLeft then
			text = text .. " " .. string.format(genericBonusExplanation.baseTextExpiration, gameutil.convertTime(bonus.timeLeft))
		end
	else
		text = string.format(genericBonusExplanation.baseTextEmpty)
	end

	genericBonusExplanation:setHTML(text)
end

function Bonus.addBonusToList(bonus, bonusList)
	local bonusPanel = e_styler:createWidget("BonusContent", bonusList, string.format("%s-bonus", bonus.name))

	bonusPanel.bonus = bonus

	local nameWidget = bonusPanel:rchild("name")

	nameWidget:setText(bonus.name)

	local itemWidget = bonusPanel:rchild("item")

	itemWidget:setItemId(bonus.itemId)

	local config = ConfigByBonusType[bonus.type]

	if config then
		if config.color then
			bonusPanel:setImageColor(config.color)
		end

		local text

		if config.text and (not bonus.currentBonus or bonus.currentBonus > 0) then
			text = config.text

			if bonus.currentBonus then
				text = text:gsub("&currentBonus&", bonus.currentBonus)
			end

			if bonus.currentBonusPercentage then
				text = text:gsub("&currentBonusPercentage&", string.format("%.0f", bonus.currentBonusPercentage))
			end
		elseif config.noBonusText and bonus.currentBonus == 0 then
			text = config.noBonusText
		end

		local explanationWidget = bonusPanel:rchild("explanation")

		explanationWidget:setHTML(text)
	end

	local activateButton = bonusPanel:rchild("activate")

	if bonus.prices then
		activateButton:setEnabled(#bonus.prices > bonus.amountPurchased)
	else
		activateButton:disable()
	end
end

function Bonus.calculatePriceSum(bonus, amount)
	local total = 0

	for i = 1, amount do
		local index = bonus.amountPurchased + i
		local price = bonus.prices[index]

		if price then
			total = total + price * 100
		end
	end

	return total
end

function Bonus.updateConfirmationCount(bonusConfirmationWindow, amount)
	local bonus = bonusConfirmationWindow.bonus
	local durationWidget = bonusConfirmationWindow:rchild("duration")

	durationWidget:setText(string.format(durationWidget.baseText, gameutil.convertTimeShort(bonus.duration * amount)))

	local costPanel = bonusConfirmationWindow:rchild("costPanel")
	local moneyValueWidget = costPanel:rchild("moneyValue")
	local price = Bonus.calculatePriceSum(bonus, amount)

	moneyValueWidget:setText(gameutil.formatPreciseMoney(price))
end

function Bonus:showConfirmation()
	local bonusPanel = self:getParent()
	local bonus = bonusPanel.bonus
	local bonusConfirmationWindow = e_styler:createWidget("BonusConfirmationWindow", g_gameRootPanel)

	bonusConfirmationWindow.bonus = bonus

	e_guarder:reacquire("bonus-confirmation", bonusConfirmationWindow)

	local itemWidget = bonusConfirmationWindow:rchild("item")

	itemWidget:setItemId(bonus.itemId)

	local sliderWidget = bonusConfirmationWindow:rchild("amountSlider")

	sliderWidget:setMaximum(#bonus.prices - bonus.amountPurchased)

	local bonusValueWidget = bonusConfirmationWindow:rchild("bonusValue")

	bonusValueWidget:setText(string.format("+%d %s", bonus.value, bonus.name))

	local activationWarningWidget = bonusConfirmationWindow:rchild("activationWarning")

	if bonus.timeLeft > 0 then
		activationWarningWidget:setText(activationWarningWidget.baseTextExtend)
	else
		activationWarningWidget:setText(activationWarningWidget.baseText)
	end

	Bonus.updateConfirmationCount(bonusConfirmationWindow, 1)
	bonusConfirmationWindow:raiseActivate()
end

function Bonus:onChangeConfirmationSlider(value)
	local bonusConfirmationWindow = self:getParent()

	Bonus.updateConfirmationCount(bonusConfirmationWindow, value)
end

function Bonus:confirmBonusActivation()
	local bonus = self.bonus
	local sliderWidget = self:rchild("amountSlider")
	local amount = sliderWidget:getValue()

	local function yesFunc()
		g_game.sendExtended(Opcode, "bonus-purchase", bonus.type, amount)
	end

	local price = Bonus.calculatePriceSum(bonus, amount)
	local formattedPrice = gameutil.formatPreciseMoney(price)
	local formattedDuration = gameutil.convertTimeShort(bonus.duration * amount)

	g_game.displayYesNoBox(tr("You will pay %s to activate a %s bonus for %s. This bonus can't be paused or disabled after activated. Do you want to proceed?", formattedPrice, bonus.name, formattedDuration), yesFunc, nil, true, nil, nil, nil, 3)
	e_guarder:release("bonus-confirmation")
end

function Bonus:cancelBonusConfirmation()
	e_guarder:release("bonus-confirmation")
end
