-- chunkname: @/assets/modules/game_confirmation/antibot.klua

AntiBot = {}

local _startDecrease, _startIncrease, _setupArrowPos, _onFocusChange
local p_opcode = AdditionalExtendedIds.Confirmation
local p_transitionEvent
local p_canSendValue = true
local p_fishingEvent, p_currentMinigame, p_promises

function AntiBot.init()
	e_minigameStyler = g_styler:fork("antibot")

	e_minigameStyler:import("minigame_cook"):import("fishing"):import("pokemon_cards")

	e_minigameGuarder = guarder.new()
	e_antiBotConfirmation = e_minigameStyler:createWidget("AntiBotConfirmationWindow", g_gameRootPanel)

	e_antiBotConfirmation:bindKeyDown("Space", function()
		return onKeyDown("antibot")
	end)

	e_cookMinigameWindow = e_minigameStyler:createWidget("CookMinigameWindow", g_gameRootPanel)

	e_cookMinigameWindow:bindKeyDown("Space", function()
		return onKeyDown("cook")
	end)

	e_fishingMinigameWindow = e_minigameStyler:createWidget("FishingMinigameWindow", g_rootWidget)

	e_fishingMinigameWindow:bindKeyDown("Space", onPressFish)
	e_fishingMinigameWindow:bindKeyUp("Space", onStopPressFish)

	e_pokemonCardsMinigameWindow = e_minigameStyler:createWidget("PokemonCardsMinigameWindow", g_gameRootPanel)

	e_minigameGuarder:acquireMany(e_antiBotConfirmation, e_cookMinigameWindow, e_fishingMinigameWindow, e_pokemonCardsMinigameWindow)
	e_minigameGuarder:connect(LocalPlayer, "onPositionChange", function()
		sendAndClose(-1)
	end)

	e_minigameEventsGuarder = guarder.new()

	Mastermind.init()
	MusicGame.init()
end

function _onFocusChange(focused)
	if focused then
		return
	end

	sendAndClose(-1)
end

function onKeyDown()
	if not p_canSendValue then
		return
	end

	sendAndClose()
end

function closeMinigames(minigame, value)
	e_minigameEventsGuarder:executeEvent("cook-hide")
	e_minigameEventsGuarder:releaseAll()

	if p_promises then
		p_promises:stop()

		p_promises = nil
	end

	if p_transitionEvent then
		p_transitionEvent:cancel()

		p_transitionEvent = nil
	end

	if not minigame or minigame ~= "cook" or value and value < 0 then
		e_cookMinigameWindow:hide()
	end

	e_antiBotConfirmation:hide()
	e_fishingMinigameWindow:hide()
	e_pokemonCardsMinigameWindow:hide()
	Mastermind.hide()
	MusicGame.hide()

	p_currentMinigame = nil
end

function sendValue(value, hashKey, validateInformation)
	local minigame = p_currentMinigame

	if not minigame then
		return
	end

	local valueToSend = value

	if not valueToSend then
		if minigame == "antibot" then
			valueToSend = math.round(e_antiBotProgressBar:getPercent())
		elseif minigame == "cook" then
			local marginBottom = e_antiBotPlayerLine:getMarginBottom()
			local scale = DPUnit.getGlobalSPScale()

			valueToSend = math.ceil(marginBottom / scale)
		end
	end

	local responseHash = hashKey and g_crypt.sha1(hashKey)

	g_game.sendExtended(p_opcode, "antibot", valueToSend, responseHash, validateInformation)

	p_currentMinigame = nil
	e_hashKey = nil
end

function AntiBot.terminate()
	Mastermind.terminate()
	MusicGame.terminate()
	e_minigameGuarder:destroy()
	e_minigameEventsGuarder:destroy()
end

function sendAndClose(value, hashKey)
	local minigame = p_currentMinigame

	sendValue(value, hashKey)
	closeMinigames(minigame, value)
end

function AntiBot.onReceiveOpCode(params, minigame)
	closeMinigames(minigame)

	local minigameWindow

	p_currentMinigame = minigame
	p_canSendValue = true
	e_hashKey = params.minigameConfig.hashKey

	if minigame == "antibot" then
		minigameWindow = e_antiBotConfirmation

		_setupAntibotMinigame(params.minigameConfig, params.theme)
	elseif minigame == "cook" then
		minigameWindow = e_cookMinigameWindow

		_setupCookMinigame(params.minigameConfig, params.isValidatingAgain)
	elseif minigame == "fishing" then
		minigameWindow = e_fishingMinigameWindow

		_setupFishingMinigame(params.minigameConfig)
	elseif minigame == "pokemon-cards" then
		minigameWindow = e_pokemonCardsMinigameWindow

		_setupPokemonCardsMinigame(params.minigameConfig)
	elseif minigame == "mastermind" then
		Mastermind.openMainWindow(params.minigameConfig)
	elseif minigame == "music" then
		MusicGame.openMainWindow(params.minigameConfig)
	end

	if minigameWindow then
		e_minigameEventsGuarder:connect(minigameWindow, "onFocusChange", function(widget, focused)
			_onFocusChange(focused, minigame)
		end)
	end
end

function AntiBot.onReceiveResult(params, minigame)
	local config = params.minigameConfig

	if minigame == "cook" then
		_onReceiveCookResult(params)
	end
end

function _setupAntibotMinigame(minigameConfig, theme)
	local theme = minigameConfig.theme
	local themeConfig = antiBotThemes[theme]

	if themeConfig.orientation then
		if themeConfig.orientation == "horizontal" then
			e_antiBotConfirmation:setRotation(0)
		elseif themeConfig.orientation == "vertical" then
			e_antiBotConfirmation:setRotation(-90)
		end
	end

	if themeConfig.iconSource then
		local icon = {
			style = "blackrounded",
			size = "32sp",
			code = themeConfig.iconSource
		}

		e_antiBotArrow:setIconSource(gameutil.formatIcon(icon))

		local validationTimes = minigameConfig.validationTimes
		local text = tr("You need to pass this test %d more time.", validationTimes)

		if validationTimes > 1 then
			text = tr("You need to pass this test %d more times.", validationTimes)
		end

		e_remainingText:setText(text)
	end

	e_antiBotConfirmation:raiseActivate()
	e_antiBotConfirmation:setHeight(ANTIBOT_DEFAULT_HEIGHT)
	_setupArrowPos(minigameConfig.value)
	e_antiBotProgressBar:setPercent(0)
	_startIncrease(minigameConfig.speed)
end

function _startDecrease(speed)
	local transition = e_antiBotProgressBar:applyTransition("percent", 1, speed and speed .. "ms" or ANTIBOT_TRANSITION_DELAY)

	transition:setFinishedCallback(function()
		_startIncrease(speed)
	end)
end

function _startIncrease(speed)
	local transition = e_antiBotProgressBar:applyTransition("percent", 100, speed and speed .. "ms" or ANTIBOT_TRANSITION_DELAY)

	transition:setFinishedCallback(function()
		_startDecrease(speed)
	end)
end

function _setupArrowPos(percent)
	local percent = percent / 100
	local pos = e_antiBotProgressBar:getWidth() * percent - e_antiBotArrow:getWidth() / 2

	e_antiBotArrow:setMarginLeft(pos)
	e_antiBotArrow:show()
end

function _setupCookMinigame(minigameConfig, isValidatingAgain)
	e_cookMinigameWindow:raiseActivate()
	e_cookMinigameWindow:setChanged(false)

	local validationTimes = minigameConfig.validationTimes
	local text = tr("You need to pass this test %d more time.", validationTimes)

	if validationTimes > 1 then
		text = tr("You need to pass this test %d more times.", validationTimes)
	end

	e_cookMinigameWindow:recursiveGetChildById("triesLabel"):setText(text)

	if p_transitionEvent then
		p_transitionEvent:cancel()

		p_transitionEvent = nil
	end

	p_canSendValue = false

	local direction = math.random(0, 1)

	if not isValidatingAgain then
		_setCookMinigame(minigameConfig, direction)
	end

	e_minigameEventsGuarder:scheduleEvent(function()
		_setCookMinigame(minigameConfig, direction, true)

		p_canSendValue = true
	end, 1500)
end

function _setCookMinigame(minigameConfig, direction, start)
	local margin = string.format("%dsp", minigameConfig.value)

	e_antiBotCorrectLine:setMarginBottom(margin)
	e_panImage:setImageSource("images/default_pan")

	if direction == 1 then
		e_antiBotPlayerLine:setMarginBottom(COOK_MIN_MARGIN)

		if start then
			_startCookIncrease(minigameConfig.speed)
		end
	else
		e_antiBotPlayerLine:setMarginBottom(COOK_MAX_MARGIN)

		if start then
			_startCookDecrease(minigameConfig.speed)
		end
	end
end

function _onReceiveCookResult(params)
	local config = params.minigameConfig

	if params.success then
		e_panImage:setImageSource("images/correct_pan")
	else
		e_panImage:setImageSource("images/wrong_pan")
	end

	e_panImage:restartImageAnimation()

	if params.lastMinigame then
		local successTimes = params.successTimes
		local text = ""

		if successTimes then
			if successTimes > 1 then
				text = tr("You hit the fire spot %d times.", successTimes)
			elseif successTimes == 1 then
				text = tr("You hit the fire spot %d time.", successTimes)
			end
		else
			text = tr("You didn't hit the fire once.")
		end

		e_cookResultLabel:setText(text)
		e_cookMinigameWindow:setChanged(true)
		e_minigameEventsGuarder:rescheduleEvent("cook-hide", function()
			e_panImage:setImageSource("images/default_pan")
			closeMinigames()
		end, 1400)
	end
end

function _startCookDecrease(speed)
	p_transitionEvent = e_antiBotPlayerLine:applyTransition("margin-bottom", COOK_MIN_MARGIN, COOK_TRANSITION_DELAY)

	p_transitionEvent:setFinishedCallback(function()
		_startCookIncrease(speed)
	end)
end

function _startCookIncrease(speed)
	p_transitionEvent = e_antiBotPlayerLine:applyTransition("margin-bottom", COOK_MAX_MARGIN, COOK_TRANSITION_DELAY)

	p_transitionEvent:setFinishedCallback(function()
		_startCookDecrease(speed)
	end)
end

function _setupFishingMinigame(minigameConfig)
	local themeConfig = minigameConfig.theme and FISHING_THEMES[minigameConfig.theme]

	if themeConfig.iconSource then
		local icon = {
			style = "rounded",
			size = "32sp",
			code = themeConfig.iconSource
		}

		e_fishingArrow:setIconSource(gameutil.formatIcon(icon))
	end

	e_fishingMinigameWindow:raiseActivate()
	_startRandomFish(minigameConfig.fishSpeed, minigameConfig.fishDelayToMove)
	e_minigameEventsGuarder:rescheduleEvent("check-event", function()
		checkFish(minigameConfig.delayToCheckFish, 0, minigameConfig.onSuccessPercent, minigameConfig.onFailPercent, e_hashKey)
	end, 250)
	e_fishingProgressBar:setMarginBottom("-150sp")

	local hexColor = generateHexColor()

	e_fishingArrow:setIconColor(hexColor)
	e_fishingText:setText("0%")
end

function _startRandomFish(fishSpeed, fishDelayToMove)
	local newSize = math.random(-160, 160)

	p_transitionEvent = e_fishingArrowPanel:applyTransition("margin-bottom", newSize .. "sp", fishSpeed .. "ms")

	e_minigameEventsGuarder:rescheduleEvent("random-fish", function()
		_startRandomFish(fishSpeed, fishDelayToMove)
	end, fishSpeed + fishDelayToMove)
end

function onPressFish()
	local marginBottom = e_fishingProgressBar:getMarginBottom()
	local scale = DPUnit.getGlobalSPScale()
	local currentMargin = math.ceil(marginBottom / scale)
	local newMargin = math.min(150, currentMargin + 75)

	p_fishingEvent = e_fishingProgressBar:applyTransition("margin-bottom", newMargin .. "sp", "250ms")

	e_minigameEventsGuarder:rescheduleEvent("unlock-event", onPressFish, 250)
end

function onStopPressFish()
	p_fishingEvent = e_fishingProgressBar:applyTransition("margin-bottom", -150 .. "sp", "1500ms")

	e_minigameEventsGuarder:release("unlock-event")
end

function checkFish(delayToCheckFish, totalPercent, successPercent, failPercent, hashKey)
	local scale = DPUnit.getGlobalSPScale()
	local originalFishMargin = e_fishingArrowPanel:getMarginBottom()
	local fishMargin = math.ceil(originalFishMargin / scale)
	local fishMargin = e_fishingArrowPanel:getMarginBottom()
	local originalBarMargin = e_fishingProgressBar:getMarginBottom()
	local barMargin = math.ceil(originalBarMargin / scale)
	local barHeight = e_fishingProgressBar:getWidth()
	local bonusPercent = successPercent

	if barMargin > fishMargin + barHeight or fishMargin > barMargin + barHeight then
		bonusPercent = failPercent
	end

	totalPercent = totalPercent + bonusPercent

	e_fishingText:setText(math.round(totalPercent) .. "%")

	if totalPercent >= 100 then
		onStopPressFish()
		sendAndClose(1, hashKey)
	elseif totalPercent <= -100 then
		onStopPressFish()
		sendAndClose(-1)
	else
		e_minigameEventsGuarder:rescheduleEvent("check-event", function()
			checkFish(delayToCheckFish, totalPercent, successPercent, failPercent, hashKey)
		end, delayToCheckFish)
	end
end

function generateHexColor()
	local function randomInt()
		return math.random(0, 255)
	end

	return string.format("#%02X%02X%02X", randomInt(), randomInt(), randomInt())
end

function _setupPokemonCardsMinigame(minigameConfig)
	local pokemonCards = minigameConfig.cards

	e_cardsPanel:destroyChildren()

	local minimumWidth = 0

	for i, card in ipairs(pokemonCards) do
		local cardWidget = e_minigameStyler:createWidget("CardWidget", e_cardsPanel)

		if i ~= 1 then
			local cardSize = CARDS_WIDTH + MARGIN_BETWEEN_CARDS

			cardWidget:setMarginLeft((i - 1) * cardSize)

			minimumWidth = minimumWidth + cardSize
		else
			minimumWidth = minimumWidth + CARDS_WIDTH
		end

		local pokemonImage = cardWidget:rchild("pokemonImage")

		pokemonImage:setImageSource(gameutil.getPokeImage(card.pokemonId))
		pokemonImage:off()
		cardWidget:disable()
	end

	e_informPokemonLabel:setText(string.format(e_informPokemonLabel.baseText, minigameConfig.correctCardName:ucnonspaces()))
	e_pokemonCardsMinigameWindow:raiseActivate()
	e_cardsPanel:setMinimumWidth(minimumWidth)

	local widgets = e_cardsPanel:getChildren()

	p_promises = promises.new()

	p_promises:wait(2000)

	for cardWidget in ivalues(widgets) do
		p_promises:add(function()
			local pokemonImage = cardWidget:rchild("pokemonImage")

			pokemonImage:check()

			return 500
		end)
	end

	p_promises:add(function()
		for cardWidget in ivalues(widgets) do
			local pokemonImage = cardWidget:rchild("pokemonImage")

			pokemonImage:on()
		end

		return 1250
	end)

	for i = 1, minigameConfig.cardsTransitions do
		p_promises:add(function()
			_transitionCards()

			return 1250
		end)
	end

	p_promises:add(function()
		_enableCards(true)
	end)
	p_promises:start()
end

function _transitionCards()
	local childCount = e_cardsPanel:getChildCount()

	if childCount < 2 then
		lError("must have at least two cards for the Pokémon cards minigame")

		return
	end

	local numberOne = math.random(childCount)
	local numberTwo

	repeat
		numberTwo = math.random(childCount)
	until numberTwo ~= numberOne

	local firstWidget, secondWidget = e_cardsPanel:getChildByIndex(numberOne), e_cardsPanel:getChildByIndex(numberTwo)
	local firstMargin, secondMargin = firstWidget:getMarginLeft(), secondWidget:getMarginLeft()

	_transitionWidget(firstWidget, false, secondMargin)
	_transitionWidget(secondWidget, true, firstMargin)
end

function _transitionWidget(widget, up, newMargin)
	local pos = widget:getPosition()
	local currentMarginTop = widget:getMarginTop()
	local yTransition = widget:applyTransition("margin-top", up and -CARDS_MARGIN_DIFFERENCE or CARDS_MARGIN_DIFFERENCE, "0.4s cubic")
	local xTransition = widget:applyTransition("margin-left", newMargin, "0.7s cubic")

	yTransition:setFinishedCallback(function(self, skipped)
		self:applyTransition("margin-top", currentMarginTop, "0.4s cubic")
	end)
end

function _enableCards(enable)
	for card in ivalues(e_cardsPanel:getChildren()) do
		card:setEnabled(enable)
	end
end

function chooseCard(self)
	local pokemonImage = self:rchild("pokemonImage")

	pokemonImage:off()
	pokemonImage:uncheck()
	_enableCards(false)
	sendValue(self:getIndex(), e_hashKey)
	e_minigameEventsGuarder:scheduleEvent(function()
		closeMinigames()
	end, 1250)
end
