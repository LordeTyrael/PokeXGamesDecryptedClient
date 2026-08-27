-- chunkname: @/assets/modules/uilib/uiinputbox.klua

UIInputBox = extends(UIWindow, "UIInputBox")

function UIInputBox.create()
	local inputBox = UIInputBox.internalCreate()

	inputBox.destroyOnLoseFocus = false
	inputBox.inputs = {}

	return inputBox
end

function UIInputBox:setCallbacks(okCallback, cancelCallback)
	function self.onEnterFunction()
		local results = {}

		for _, func in pairs(self.inputs) do
			table.insert(results, func())
		end

		okCallback(unpack(results))

		if not self:isDestroyed() then
			self:destroy()
		end

		return true
	end

	function self.onEscapeFunction()
		if cancelCallback then
			cancelCallback()
		end

		if not self:isDestroyed() then
			self:destroy()
		end

		return true
	end

	connect(self, "onEnter", self.onEnterFunction)
	connect(self, "onEscape", self.onEscapeFunction)
end

function UIInputBox:onFocusChange(focused)
	if self.destroyOnLoseFocus and not focused and not self:isDestroyed() then
		self:destroy()
	end
end

function UIInputBox:setDestroyOnLoseFocus(destroy)
	self.destroyOnLoseFocus = destroy
end

function UIInputBox:addLabel(text)
	local label = self:getStyler():createWidget(self:getStyleName() .. "Label", self)

	label:setText(text)

	return label
end

function UIInputBox:addHtmlLabel(text)
	local label = self:getStyler():createWidget(self:getStyleName() .. "HtmlLabel", self)

	label:setHTML(text)

	return label
end

function UIInputBox:addLineEdit(labelText, defaultText, maxLength)
	if labelText then
		self:addLabel(labelText)
	end

	local lineEdit = self:getStyler():createWidget(self:getStyleName() .. "LineEdit", self)

	if defaultText then
		lineEdit:setText(defaultText)
		lineEdit:moveCursorLineEnd()
	end

	if maxLength then
		lineEdit:setMaxLength(maxLength)
	end

	if #self.inputs == 0 then
		lineEdit:focus()
	end

	table.insert(self.inputs, function()
		return lineEdit:getText()
	end)

	return lineEdit
end

function UIInputBox:addLineSecretEdit(labelText, defaultText, maxLength)
	if labelText then
		self:addLabel(labelText)
	end

	local lineEdit = self:getStyler():createWidget(self:getStyleName() .. "SecretLineEdit", self)
	local secretButton = lineEdit:child("secret")

	if secretButton then
		connect(secretButton, "onClick", function()
			local toggled = lineEdit:hasCustomState("secret")

			lineEdit:setCustomState("secret", not toggled)
		end)
	end

	if defaultText then
		lineEdit:setText(defaultText)
		lineEdit:moveCursorLineEnd()
	end

	if maxLength then
		lineEdit:setMaxLength(maxLength)
	end

	if #self.inputs == 0 then
		lineEdit:focus()
	end

	table.insert(self.inputs, function()
		return lineEdit:getText()
	end)

	return lineEdit
end

function UIInputBox:addPasswordEdit(labelText, defaultText, maxLength)
	if labelText then
		self:addLabel(labelText)
	end

	local lineEdit = self:getStyler():createWidget(self:getStyleName() .. "PasswordEdit", self)

	if defaultText then
		lineEdit:setText(defaultText)
		lineEdit:moveCursorLineEnd()
	end

	if maxLength then
		lineEdit:setMaxLength(maxLength)
	end

	if #self.inputs == 0 then
		lineEdit:focus()
	end

	table.insert(self.inputs, function()
		return lineEdit:getText()
	end)

	return lineEdit
end

function UIInputBox:addTextEdit(labelText, defaultText, maxLength, visibleLines)
	if labelText then
		self:addLabel(labelText)
	end

	local textEdit = self:getStyler():createWidget(self:getStyleName() .. "TextEdit", self)

	if defaultText then
		textEdit:setText(defaultText)
	end

	if maxLength then
		textEdit:setMaxLength(maxLength)
	end

	visibleLines = visibleLines or 1

	textEdit:setHeight(textEdit:getHeight() * visibleLines)

	if #self.inputs == 0 then
		textEdit:focus()
	end

	table.insert(self.inputs, function()
		return textEdit:getText()
	end)

	return textEdit
end

function UIInputBox:addScrollableCheckBoxes(boxes)
	local panelParent = self:getStyler():createWidget(self:getStyleName() .. "ScrollPanel", self)
	local panel = panelParent:child("inputPanel")
	local ret = {}

	for _, boxInfo in ipairs(boxes) do
		local checkBox = self:getStyler():createWidget(self:getStyleName() .. "CheckBox", panel)

		checkBox:setText(boxInfo.text)
		checkBox:setChecked(boxInfo.checked)
		table.insert(self.inputs, function()
			return checkBox:isChecked()
		end)
		table.insert(ret, checkBox)
	end

	return ret
end

function UIInputBox:addCheckBox(text, checked)
	local checkBox = self:getStyler():createWidget(self:getStyleName() .. "CheckBox", self)

	checkBox:setText(text)
	checkBox:setChecked(checked)
	table.insert(self.inputs, function()
		return checkBox:isChecked()
	end)

	return checkBox
end

function UIInputBox:addComboBox(labelText, options, callback)
	if labelText then
		self:addLabel(labelText)
	end

	local comboBox = self:getStyler():createWidget(self:getStyleName() .. "ComboBox", self)

	for i = 1, #options do
		comboBox:addOption(options[i][1], options[i][2], options[i][3])
	end

	table.insert(self.inputs, function()
		return comboBox:getCurrentOption()
	end)

	if callback then
		connect(comboBox, "onOptionEdit", callback)
	end

	return comboBox
end

function UIInputBox:addSpinBox(labelText, minimum, maximum, value, step)
	if labelText then
		self:addLabel(labelText)
	end

	local spinBox = self:getStyler():createWidget(self:getStyleName() .. "SpinBox", self)

	spinBox:setMinimum(minimum)
	spinBox:setMaximum(maximum)
	spinBox:setValue(value)
	spinBox:setStep(step)
	table.insert(self.inputs, function()
		return spinBox:getValue()
	end)

	return spinBox
end

function UIInputBox:display(okButtonText, cancelButtonText)
	okButtonText = okButtonText or tr("Ok")
	cancelButtonText = cancelButtonText or tr("Cancel")

	local buttonsWidget = self:getStyler():createWidget(self:getStyleName() .. "ButtonsPanel", self)
	local okButton = self:getStyler():createWidget(self:getStyleName() .. "Button", buttonsWidget)

	okButton:setText(okButtonText)
	connect(okButton, "onClick", self.onEnterFunction)

	local cancelButton = self:getStyler():createWidget(self:getStyleName() .. "Button", buttonsWidget)

	cancelButton:setText(cancelButtonText)
	connect(cancelButton, "onClick", self.onEscapeFunction)
	buttonsWidget:setHeight(okButton:getHeight())
	self:raise()
	self:activate()
end

function UIInputBox.displayTextInputBox(style, title, label, okCallback, cancelCallback, text, maxLength, optionalSecret)
	local inputBox = g_styler:createRootWidget(style)

	inputBox:hide()
	inputBox:setCallbacks(okCallback, cancelCallback)
	inputBox:setText(title)

	if not optionalSecret then
		inputBox:addLineEdit(label, text, maxLength)
	else
		inputBox:addLineSecretEdit(label, text, maxLength)
	end

	inputBox:display()

	return inputBox
end

function UIInputBox.displayNumberInputBox(style, title, label, okCallback, cancelCallback, min, max, value, step)
	local inputBox = g_styler:createRootWidget(style)

	inputBox:hide()
	inputBox:setCallbacks(okCallback, cancelCallback)
	inputBox:setText(title)
	inputBox:addSpinBox(label, min, max, value, step)
	inputBox:display()

	return inputBox
end
