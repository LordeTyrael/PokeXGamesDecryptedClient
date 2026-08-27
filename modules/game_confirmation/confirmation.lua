-- chunkname: @/assets/modules/game_confirmation/confirmation.klua

local p_opcode = AdditionalExtendedIds.Confirmation
local p_confirmations = {}
local CONFIRMATION_ACCEPT = -1
local CONFIRMATION_REJECT = -2

function init()
	e_styler = g_styler:fork("confirmation"):import("conversion")

	g_game.handleExtended(p_opcode, onReceiveOpCode)

	e_widgetGuarder = guarder.new()
	e_guarder = guarder.new(e_widgetGuarder)

	e_guarder:connect(g_game, "onGameEnd", offline)
	AntiBot.init()
end

function terminate()
	g_game.unhandleExtended(p_opcode, onReceiveOpCode)

	p_confirmations = {}

	e_guarder:destroy()
	AntiBot.terminate()
end

function offline()
	p_confirmations = {}

	e_widgetGuarder:releaseAll()
end

function onReceiveOpCode(params)
	local action = params.action

	if action == "confirmation-window" then
		parseConfirmationWindow(params.config)
	elseif action == "input-box-window" then
		parseInputBoxWindow(params.config)
	elseif action == "conversion" then
		parseConversionWindow(params.config)
	elseif action == "antibot" then
		parseMinigame(params)
	elseif action == "minigame-result" then
		parseMinigameResult(params)
	end
end

function parseMinigame(params)
	AntiBot.onReceiveOpCode(params, params.minigame)
end

function parseMinigameResult(params)
	AntiBot.onReceiveResult(params, params.minigame)
end

function clearById(id, destroyWidget)
	e_widgetGuarder:release("confirmation-update-" .. id)
	e_widgetGuarder:release("confirmation-clear-" .. id)
	e_widgetGuarder:release("confirmation-time-to-confirm" .. id)

	local confirmation = p_confirmations[id]

	if not confirmation then
		return
	end

	if destroyWidget then
		e_widgetGuarder:release(confirmation)
	end

	p_confirmations[id] = nil
end

function _serializeInputs(id, results)
	local confirmation = p_confirmations[id]

	if not confirmation then
		return {}
	end

	local inputBox = confirmation
	local inputIds = inputBox.inputIds
	local data = {}

	for index, value in ipairs(results) do
		if type(value) == "table" then
			value = value.data or value.text
		end

		table.insert(data, {
			id = inputIds[index],
			value = value
		})
	end

	return data
end

function sendConfirmation(id, text)
	clearById(id, true)
	g_game.sendExtended(p_opcode, "callback", id, text)
end

function sendInputBoxResults(id, status, data)
	g_game.sendExtended(p_opcode, "input-box-results", id, status, data)
end

function sendConversion(id, amount)
	g_game.sendExtended(p_opcode, "conversion-result", id, amount)
end

function parseInputBoxWindow(config)
	_destroyConfirmationWindows()

	local id = config.id
	local title = config.title

	local function onEnterFunction(...)
		local data = _serializeInputs(id, {
			...
		})

		sendInputBoxResults(id, true, data)
	end

	local function onEscapeFunction()
		sendInputBoxResults(id, false)
	end

	local inputBox = e_styler:createWidget("InputBox", g_gameRootPanel)

	inputBox:setText(title)
	inputBox:setCallbacks(onEnterFunction, onEscapeFunction)
	e_widgetGuarder:acquire(inputBox)
	connect(inputBox, "onDestroy", function()
		p_confirmations[id] = nil

		e_widgetGuarder:remove(inputBox)

		if inputBox.clockWidget then
			inputBox.clockWidget:destroy()
		end
	end)

	local time = config.time
	local timerEvent

	if time then
		local clockWidget = e_styler:createWidget("InputBoxConfirmationClock", g_gameRootPanel)

		clockWidget:addAnchor(AnchorEdge.Top, inputBox:getId(), AnchorEdge.Top)
		clockWidget:addAnchor(AnchorEdge.Right, inputBox:getId(), AnchorEdge.Right)
		clockWidget:on()

		inputBox.clockWidget = clockWidget
		timerEvent = {
			startedAt = g_clock.millis(),
			totalTime = time,
			clockWidget = clockWidget
		}

		connect(clockWidget, "onDestroy", function()
			timerEvent.clockWidget = nil
		end)
		e_widgetGuarder:recycleEvent("confirmation-update-" .. id, function()
			_updateTimer(timerEvent)
		end, 100)
		e_widgetGuarder:rescheduleEvent("confirmation-clear-" .. id, function()
			clearById(id, true)
		end, time)
	else
		local inputBoxGuarder = inputBox:createOrGetGuarder()

		inputBoxGuarder:connect(LocalPlayer, "onPositionChange", onEscapeFunction)
	end

	local inputs = config.inputs or {}

	for _, input in ipairs(inputs) do
		_parseInput(inputBox, input)
	end

	inputBox:display()

	inputBox.isInputBox = true
	p_confirmations[id] = inputBox

	if inputBox.clockWidget then
		inputBox.clockWidget:raise()
	end
end

function parseConversionWindow(config)
	_destroyConfirmationWindows()

	local id = config.id
	local conversion = config.conversion
	local windowId = string.format("conversion-window-%d", id)
	local conversionWindow = e_styler:createWidget("ConversionWindow", g_gameRootPanel, windowId)

	conversionWindow.confirmationId = id
	conversionWindow.conversionConfig = conversion

	e_widgetGuarder:reacquire(windowId, conversionWindow)

	local fromItemsPanel = conversionWindow:rchild("fromItems")

	for item in ivalues(conversion.from) do
		local itemWidget = e_styler:createWidget("ConversionItem", fromItemsPanel, string.format("conversion-from-item-%d", item.itemId))

		itemWidget:setItemId(item.itemId)
		itemWidget:setItemCount(item.amount)
	end

	local toItemsPanel = conversionWindow:rchild("toItems")

	for item in ivalues(conversion.to) do
		local itemWidget = e_styler:createWidget("ConversionItem", toItemsPanel, string.format("conversion-from-item-%d", item.itemId))

		itemWidget:setItemId(item.itemId)
		itemWidget:setItemCount(item.amount)
	end

	if conversion.max then
		local countSlider = conversionWindow:rchild("countSlider")

		countSlider:setMaximum(conversion.max)
	end

	conversionWindow:raiseActivate()
end

function _parseInput(inputBox, input)
	local inputType = input.type

	if not inputType then
		return
	end

	local inputWidget, inputWidgets

	if inputType == "line-edit" then
		inputWidget = inputBox:addLineEdit(input.label, input.defaultValue or "", input.maxLength)

		if input.textHidden then
			inputWidget:setTextHidden(true)
		end
	elseif inputType == "text-edit" then
		inputWidget = inputBox:addTextEdit(input.label, input.defaultValue or "", input.maxLength, input.visibleLines)
	elseif inputType == "check-box" then
		inputWidget = inputBox:addCheckBox(input.label, input.checked)
	elseif inputType == "check-boxes" then
		inputWidgets = inputBox:addScrollableCheckBoxes(input.boxes)
	elseif inputType == "combo-box" then
		local options = {}
		local index = 1

		for option in ivalues(input.options) do
			options[index] = {
				option.text,
				option.data
			}
			index = index + 1
		end

		inputWidget = inputBox:addComboBox(input.label, options)
	elseif inputType == "spin-box" then
		inputWidget = inputBox:addSpinBox(input.label, input.min, input.max, input.value, input.step)
	elseif inputType == "label" then
		inputWidget = inputBox:addLabel(input.label)
	else
		print("unhandle input type: " .. tostring(inputType))

		return
	end

	if inputWidgets then
		for index, widget in ipairs(inputWidgets) do
			widget:setId(input.id .. index)

			inputBox.inputIds = inputBox.inputIds or {}

			table.insert(inputBox.inputIds, input.id .. index)
		end
	else
		inputWidget:setId(input.id)

		inputBox.inputIds = inputBox.inputIds or {}

		table.insert(inputBox.inputIds, input.id)
	end
end

function parseConfirmationWindow(config)
	if not config.stackable then
		_destroyConfirmationWindows()
	end

	local id = config.id

	local function onEnterFunction()
		sendConfirmation(id, CONFIRMATION_ACCEPT)

		return true
	end

	local function onEscapeFunction()
		sendConfirmation(id, CONFIRMATION_REJECT)
	end

	local messageBox = e_styler:createWidget("ConfirmationMessageBox", g_gameRootPanel, "confirmation-" .. id)

	messageBox:setText(config.message)

	local idealWidth = messageBox:getPaddingLeft() + messageBox:getPaddingRight()
	local delayedButtons = {}
	local timeToConfirm = config.timeToConfirm and config.timeToConfirm > 0 and config.timeToConfirm

	for index, btn in ipairs(config.buttons) do
		local isLastButton = index == #config.buttons
		local text = isLastButton and btn.text or timeToConfirm or btn.text
		local button = messageBox:addButton(text, function()
			sendConfirmation(id, index)
		end, index ~= #config.buttons and "MessageBoxButtonMain" or "MessageBoxButton")

		idealWidth = idealWidth + button:getWidth()

		if timeToConfirm and not isLastButton then
			table.insert(delayedButtons, {
				widget = button,
				text = btn.text,
				time = timeToConfirm - 1
			})
			button:disable()
		end
	end

	if timeToConfirm then
		e_widgetGuarder:recycleEvent("confirmation-time-to-confirm" .. id, function()
			local needRelease

			for _, button in ipairs(delayedButtons) do
				if button.time <= 0 then
					button.widget:setText(button.text)
					button.widget:enable()

					needRelease = true
				else
					button.widget:setText(button.time)

					button.time = button.time - 1
				end
			end

			if needRelease then
				e_widgetGuarder:release("confirmation-time-to-confirm" .. id)
				connect(messageBox, "onEnter", onEnterFunction)
			end
		end, 1000)
	else
		connect(messageBox, "onEnter", onEnterFunction)
	end

	idealWidth = idealWidth + (#config.buttons - 1) * messageBox:getLayout():getSpacing()
	idealWidth = math.max(messageBox:getTextSize(true).width, idealWidth)

	connect(messageBox, "onEscape", onEscapeFunction)
	connect(messageBox, "onDestroy", function(self)
		if self.clockWidget then
			self.clockWidget:destroy()
		end
	end)
	e_widgetGuarder:acquire(messageBox)

	local time = config.time

	if time then
		local clockWidget = e_styler:createWidget("ConfirmationClock", g_gameRootPanel, "clock-widget-" .. id)

		clockWidget:addAnchor(AnchorEdge.VerticalCenter, messageBox:getId(), AnchorEdge.VerticalCenter)
		clockWidget:addAnchor(AnchorEdge.Left, messageBox:getId(), AnchorEdge.Left)
		clockWidget:on()

		messageBox.clockWidget = clockWidget

		local timerEvent = {
			startedAt = g_clock.millis(),
			totalTime = time,
			clockWidget = clockWidget
		}

		connect(clockWidget, "onDestroy", function()
			timerEvent.clockWidget = nil
		end)
		e_widgetGuarder:recycleEvent("confirmation-update-" .. id, function()
			_updateTimer(timerEvent)
		end, 100)
		e_widgetGuarder:rescheduleEvent("confirmation-clear-" .. id, function()
			clearById(id, true)
		end, time)
	else
		local messageBoxGuarder = messageBox:createOrGetGuarder()

		messageBoxGuarder:connect(LocalPlayer, "onPositionChange", onEscapeFunction)
		messageBox:setTextPaddingLeft(dpunittopixels("40sp"))
	end

	messageBox:applyTransition("width", idealWidth, "200ms")
	messageBox:applyTransition("height", messageBox:getTextSize(true).height, "200ms")
	messageBox:on()
	messageBox:focus()
	messageBox:raise()

	messageBox.isConfirmationWindow = true
	messageBox.stackable = config.stackable
	p_confirmations[id] = messageBox

	if messageBox.clockWidget then
		messageBox.clockWidget:raise()
	end
end

function _updateTimer(timerEvent)
	if not timerEvent.clockWidget then
		return
	end

	local progress = timerEvent.clockWidget:child("timeConfirmation")
	local percent = 100 - (g_clock.millis() - timerEvent.startedAt) / timerEvent.totalTime * 100

	progress:setPercent(percent)
end

function _destroyConfirmationWindows()
	for id, messageBox in pairs(p_confirmations) do
		if messageBox.isInputBox then
			sendInputBoxResults(id, false)
		elseif messageBox.isConfirmationWindow and not messageBox.stackable then
			sendConfirmation(id, CONFIRMATION_REJECT)
		end
	end
end

function onConversionConfirm(self)
	local countSlider = self:rchild("countSlider")
	local amount = countSlider:getValue()

	sendConversion(self.confirmationId, amount)
	e_widgetGuarder:release(self:getId())
end

function onConversionCancel(self)
	sendConversion(self.confirmationId, 0)
	e_widgetGuarder:release(self:getId())
end

function onConversionChangeCountSlider(self, value)
	local conversionWindow = self:getParent():getParent()
	local conversion = conversionWindow.conversionConfig
	local fromItemsPanel = conversionWindow:rchild("fromItems")

	for index, itemWidget in ipairs(fromItemsPanel:getChildren()) do
		local conversionBaseAmount = conversion.from[index].amount

		itemWidget:setItemCount(conversionBaseAmount * value)
	end

	local toItemsPanel = conversionWindow:rchild("toItems")

	for index, itemWidget in ipairs(toItemsPanel:getChildren()) do
		local conversionBaseAmount = conversion.to[index].amount

		itemWidget:setItemCount(conversionBaseAmount * value)
	end
end
