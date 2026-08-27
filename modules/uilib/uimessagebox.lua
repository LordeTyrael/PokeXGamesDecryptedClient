-- chunkname: @/assets/modules/uilib/uimessagebox.klua

UIMessageBox = extends(UIWindow, "UIMessageBox")

local p_messageBoxes = {}
local p_messageBox, p_stackYesNoBoxCondition, p_stackOkBoxCondition

function UIMessageBox.create()
	local messageBox = UIMessageBox.internalCreate()

	messageBox.destroyOnLoseFocus = false

	messageBox:setDraggable(false)

	return messageBox
end

function UIMessageBox:onStyleApply(styleName, styleNode)
	UIWidget.onStyleApply(self, styleName, styleNode)

	for id, node in pairs(styleNode:children()) do
		local parsed = true

		if node:tag() == "overlay-style" then
			self.overlayStyle = node:valueString()
		elseif node:tag() == "buttons-widget" then
			self.buttonsWidgetId = node:valueString()
		elseif node:tag() == "description-widget" then
			self.descriptionWidgetId = node:valueString()
		else
			parsed = false
		end

		if parsed then
			node:justParsed()
		end
	end
end

function UIMessageBox:onDestroy()
	if self.overlay then
		self.overlay:unlock(nil, true)
	end

	local index = table.find(p_messageBoxes, self)

	if index then
		p_messageBoxes[index] = nil
	end

	if p_messageBox == self then
		p_messageBox = nil
	end
end

function UIMessageBox:addButton(text, callback, style)
	style = style or self:getStyleName() .. "Button"

	local buttonsPanel = self.buttonsWidgetId and self:child(self.buttonsWidgetId) or self
	local button = self:getStyler():createWidget(style, buttonsPanel)

	button:setText(text)
	connect(button, "onClick", callback)

	return button
end

function UIMessageBox:close()
	if g_app.isStopping() or not emit(self, "onClose") then
		self:destroy()
	end
end

function UIMessageBox:onFocusChange(focused)
	if self.destroyOnLoseFocus and not focused and not self:isDestroyed() then
		self:close()
	end
end

function UIMessageBox:setDestroyOnLoseFocus(destroy)
	self.destroyOnLoseFocus = destroy
end

local IconAliases = {
	error = "xf071"
}

function UIMessageBox.displayYesNoBox(style, icon, message, yesCallback, noCallback, delayToConfirm)
	local messageBox = g_rootStyler:createWidget(style, g_rootWidget)

	if p_stackYesNoBoxCondition then
		local oldMessageBoxIndex = table.find_if(p_messageBoxes, function(v)
			return p_stackYesNoBoxCondition(v, style, icon, message)
		end)
		local oldMessageBox

		if oldMessageBoxIndex then
			oldMessageBox = p_messageBoxes[oldMessageBoxIndex]

			table.remove(p_messageBoxes, oldMessageBoxIndex)
		end

		table.insert(p_messageBoxes, messageBox)

		if oldMessageBox then
			emit(oldMessageBox, "onEscape")
		end
	else
		local oldMessageBox = p_messageBox

		p_messageBox = messageBox

		if oldMessageBox then
			emit(oldMessageBox, "onEscape")
		end
	end

	local yesButton

	local function yesCallbackFunc()
		if not yesButton or not yesButton:isEnabled() then
			return
		end

		if yesCallback then
			yesCallback(messageBox)
		end

		if not messageBox:isDestroyed() then
			if messageBox.overlay then
				if not g_app.isStopping() then
					messageBox.overlay:unlock()

					messageBox.overlay = nil
				else
					messageBox.overlay:destroy()

					messageBox.overlay = nil
				end
			end

			messageBox:close()
		end

		return true
	end

	local function noCallbackFunc()
		if noCallback then
			noCallback(messageBox)
		end

		if not messageBox:isDestroyed() then
			if messageBox.overlay then
				if not g_app.isStopping() then
					messageBox.overlay:unlock()

					messageBox.overlay = nil
				else
					messageBox.overlay:destroy()

					messageBox.overlay = nil
				end
			end

			messageBox:close()
		end

		return true
	end

	if icon then
		icon = IconAliases[icon] or icon

		messageBox:setIconSource("@FontAwesome-glowed-24sp-" .. icon)
	end

	local descriptionWidget = messageBox.descriptionWidgetId and messageBox:child(messageBox.descriptionWidgetId)

	if descriptionWidget then
		descriptionWidget:setText(message)
	else
		messageBox:setText(message)
	end

	yesButton = messageBox:addButton(tr("Yes"), yesCallbackFunc, style .. "ButtonMain")

	if delayToConfirm then
		yesButton:disable()

		local guarder = messageBox:createOrGetGuarder()

		for delayCycle = 0, delayToConfirm do
			guarder:scheduleEvent(function()
				yesButton:setText(delayToConfirm - delayCycle)

				if delayCycle == delayToConfirm then
					yesButton:enable()
					yesButton:setText(tr("Yes"))
				end
			end, delayCycle * 1000)
		end
	end

	messageBox:addButton(tr("No"), noCallbackFunc, style .. "Button")

	if not descriptionWidget then
		messageBox:applyTransition("width", math.max(messageBox:getTextSize(true).width, messageBox:getWidth()), "200ms")
		messageBox:applyTransition("height", messageBox:getTextSize(true).height, "200ms")
	end

	connect(messageBox, "onEnter", yesCallbackFunc)
	connect(messageBox, "onEscape", noCallbackFunc)

	if messageBox.overlayStyle then
		messageBox.overlay = UIOverlay.display(messageBox.overlayStyle)

		connect(messageBox.overlay, "onDestroy", function()
			messageBox.overlay = nil
		end)
	end

	messageBox:on()
	messageBox:raise()
	messageBox:focus()

	return messageBox
end

function UIMessageBox.displayOkBox(style, icon, message, callback)
	local messageBox = g_rootStyler:createWidget(style, g_rootWidget)

	if p_stackOkBoxCondition then
		local oldMessageBoxIndex = table.find_if(p_messageBoxes, function(v)
			return p_stackOkBoxCondition(v, style, icon, message)
		end)
		local oldMessageBox

		if oldMessageBoxIndex then
			oldMessageBox = p_messageBoxes[oldMessageBoxIndex]

			table.remove(p_messageBoxes, oldMessageBoxIndex)
		end

		table.insert(p_messageBoxes, messageBox)

		if oldMessageBox then
			emit(oldMessageBox, "onEscape")
		end
	else
		local oldMessageBox = p_messageBox

		p_messageBox = messageBox

		if oldMessageBox then
			emit(oldMessageBox, "onEscape")
		end
	end

	local function callbackFunc()
		if callback then
			callback(messageBox)
		end

		if not messageBox:isDestroyed() then
			if messageBox.overlay then
				if not g_app.isStopping() then
					messageBox.overlay:unlock()

					messageBox.overlay = nil
				else
					messageBox.overlay:destroy()

					messageBox.overlay = nil
				end
			end

			messageBox:close()
		end

		return true
	end

	if icon then
		icon = IconAliases[icon] or icon

		messageBox:setIconSource("@FontAwesome-normal-28sp-" .. icon)
	end

	local descriptionWidget = messageBox.descriptionWidgetId and messageBox:child(messageBox.descriptionWidgetId)

	if descriptionWidget then
		descriptionWidget:setText(message)
	else
		messageBox:setText(message)
	end

	messageBox:addButton(tr("Ok"), callbackFunc, style .. "ButtonMain")

	if not descriptionWidget then
		messageBox:applyTransition("width", math.max(messageBox:getTextSize(true).width, messageBox:getWidth() / 2), "200ms")
		messageBox:applyTransition("height", messageBox:getTextSize(true).height, "200ms")
	end

	connect(messageBox, "onEnter", callbackFunc)
	connect(messageBox, "onEscape", callbackFunc)

	if messageBox.overlayStyle then
		messageBox.overlay = UIOverlay.display(messageBox.overlayStyle, callbackFunc)
	end

	messageBox:on()
	messageBox:raise()
	messageBox:focus()

	return messageBox
end

function UIMessageBox.displayCustomBox(style, icon, message, buttons, confirmCallback, cancelCallback, skipConfirmConnect)
	local messageBox

	if type(style) == "userdata" then
		messageBox = style
		style = messageBox:getStyleName()
	else
		messageBox = g_rootStyler:createWidget(style, g_rootWidget)
	end

	if p_stackOkBoxCondition then
		local oldMessageBoxIndex = table.find_if(p_messageBoxes, function(v)
			return p_stackOkBoxCondition(v, style, icon, message)
		end)
		local oldMessageBox

		if oldMessageBoxIndex then
			oldMessageBox = p_messageBoxes[oldMessageBoxIndex]

			table.remove(p_messageBoxes, oldMessageBoxIndex)
		end

		table.insert(p_messageBoxes, messageBox)

		if oldMessageBox then
			emit(oldMessageBox, "onEscape")
		end
	else
		local oldMessageBox = p_messageBox

		p_messageBox = messageBox

		if oldMessageBox then
			emit(oldMessageBox, "onEscape")
		end
	end

	local function confirmCallbackFunc()
		if confirmCallback then
			confirmCallback(messageBox)
		end

		if not messageBox:isDestroyed() then
			if messageBox.overlay then
				messageBox.overlay:unlock()

				messageBox.overlay = nil
			end

			messageBox:close()
		end

		return true
	end

	local function cancelCallbackFunc()
		local callback = cancelCallback or confirmCallback

		if callback then
			callback(messageBox)
		end

		if not messageBox:isDestroyed() then
			if messageBox.overlay then
				messageBox.overlay:unlock()

				messageBox.overlay = nil
			end

			messageBox:close()
		end

		return true
	end

	if icon then
		icon = IconAliases[icon] or icon

		messageBox:setIconSource("@FontAwesome-normal-28sp-" .. icon)
	end

	local descriptionWidget = messageBox.descriptionWidgetId and messageBox:child(messageBox.descriptionWidgetId)

	if descriptionWidget then
		descriptionWidget:setText(message)
	else
		messageBox:setText(message)
	end

	for _, button in ipairs(buttons) do
		local buttonMessage = button.text

		local function buttonCallbackFunc()
			if button.callbackFunc then
				button.callbackFunc(messageBox)
			end

			if not messageBox:isDestroyed() then
				if messageBox.overlay then
					messageBox.overlay:unlock()

					messageBox.overlay = nil
				end

				messageBox:close()
			end

			return true
		end

		local buttonStyle = button.style or style .. "ButtonMain"
		local buttonWidget = messageBox:addButton(buttonMessage, buttonCallbackFunc, buttonStyle)

		if button.id then
			buttonWidget:setId(button.id)
		end
	end

	if not descriptionWidget then
		messageBox:applyTransition("width", math.max(messageBox:getTextSize(true).width, messageBox:getWidth() / 2), "200ms")
		messageBox:applyTransition("height", messageBox:getTextSize(true).height, "200ms")
	end

	if not skipConfirmConnect then
		connect(messageBox, "onEnter", confirmCallbackFunc)
	end

	connect(messageBox, "onEscape", cancelCallbackFunc)

	if messageBox.overlayStyle then
		messageBox.overlay = UIOverlay.display(messageBox.overlayStyle, cancelCallbackFunc)
	end

	messageBox:on()
	messageBox:raise()
	messageBox:focus()

	return messageBox, confirmCallbackFunc
end

function UIMessageBox.setYesNoBoxStackCondition(condition)
	p_stackYesNoBoxCondition = condition
end

function UIMessageBox.setOkBoxStackCondition(condition)
	p_stackOkBoxCondition = condition
end
