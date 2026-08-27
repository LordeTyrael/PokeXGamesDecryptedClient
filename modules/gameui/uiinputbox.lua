-- chunkname: @/assets/modules/gameui/uiinputbox.klua

function UIInputBox:display(okButtonText, cancelButtonText, okButtonStyle, cancelButtonStyle)
	okButtonText = okButtonText or tr("Ok")
	cancelButtonText = cancelButtonText or tr("Cancel")
	okButtonStyle = okButtonStyle or "BlueSmallButton"
	cancelButtonStyle = cancelButtonStyle or "SmallButton"

	local buttonsWidget = self:getStyler():createWidget(self:getStyleName() .. "ButtonsPanel", self)
	local okButton = self:getStyler():createWidget(okButtonStyle, buttonsWidget)

	okButton:setText(okButtonText)
	connect(okButton, "onClick", self.onEnterFunction)

	local cancelButton = self:getStyler():createWidget(cancelButtonStyle, buttonsWidget)

	cancelButton:setText(cancelButtonText)
	connect(cancelButton, "onClick", self.onEscapeFunction)
	buttonsWidget:setHeight(okButton:getHeight())
	self:raise()
	self:activate()
end

function UIInputBox.displayTextInputBox(style, title, label, okCallback, cancelCallback, text, maxLength, textHidden)
	local inputBox = g_styler:createRootWidget(style)

	inputBox:hide()
	inputBox:setCallbacks(okCallback, cancelCallback)
	inputBox:setText(title)

	local lineEdit = inputBox:addLineEdit(nil, text, maxLength)

	lineEdit:setPlaceholder(label)
	lineEdit:setTextHidden(textHidden)
	inputBox:display()

	return inputBox
end
