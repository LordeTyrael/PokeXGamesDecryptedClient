-- chunkname: @/assets/modules/uilib/uitextedit.klua

function UITextEdit:onStyleApply(styleName, styleNode)
	UIWidget.onStyleApply(self, styleName, styleNode)

	for id, node in pairs(styleNode:children()) do
		local parsed = true

		if node:tag() == "vertical-scrollbar" then
			local guarder = self:createOrGetGuarder()

			guarder:addEvent(function()
				self:setVerticalScrollBar(self:getSiblingWidget(node:valueString()))
			end)
		elseif node:tag() == "horizontal-scrollbar" then
			local guarder = self:createOrGetGuarder()

			guarder:addEvent(function()
				self:setHorizontalScrollBar(self:getSiblingWidget(node:valueString()))
			end)
		elseif node:tag() == "validation-label" then
			local guarder = self:createOrGetGuarder()

			guarder:addEvent(function()
				self:setValidationLabel(self:getSiblingWidget(node:valueString()))
			end)
		elseif node:tag() == "placeholder" then
			local guarder = self:createOrGetGuarder()

			guarder:addEvent(function()
				self:setupPlaceholder(styleName, node:valueString())
			end)
		elseif node:tag() == "placeholder-opacity" then
			local guarder = self:createOrGetGuarder()

			guarder:addEvent(function()
				self:setPlaceholderOpacity(node:valueNumber())
			end)
		else
			parsed = false
		end

		if parsed then
			node:justParsed()
		end
	end
end

function UITextEdit:onMouseWheel(mousePos, mouseWheel)
	if self.verticalScrollBar and self:isMultiline() then
		if mouseWheel == MouseWheelDirection.Up then
			self.verticalScrollBar:decrement()
		else
			self.verticalScrollBar:increment()
		end

		return true
	elseif self.horizontalScrollBar then
		if mouseWheel == MouseWheelDirection.Down then
			self.horizontalScrollBar:increment()
		else
			self.horizontalScrollBar:decrement()
		end

		return true
	end
end

function UITextEdit:onTextAreaUpdate(virtualRect, totalSize)
	self:updateScrollBars()
end

function UITextEdit:setVerticalScrollBar(scrollbar)
	self.verticalScrollBar = scrollbar

	connect(self.verticalScrollBar, "onValueChange", function(scrollbar, value)
		local virtualOffset = self:getTextVirtualOffset()

		virtualOffset.y = value

		self:setTextVirtualOffset(virtualOffset)
	end)
	self:updateScrollBars()
end

function UITextEdit:setHorizontalScrollBar(scrollbar)
	self.horizontalScrollBar = scrollbar

	connect(self.horizontalScrollBar, "onValueChange", function(scrollbar, value)
		local virtualOffset = self:getTextVirtualOffset()

		virtualOffset.x = value

		self:setTextVirtualOffset(virtualOffset)
	end)
	self:updateScrollBars()
end

function UITextEdit:updateScrollBars()
	local scrollSize = self:getTextSize()
	local scrollWidth = math.max(scrollSize.width - self:getTextVirtualSize().width, 0)
	local scrollHeight = math.max(scrollSize.height - self:getTextVirtualSize().height, 0)
	local scrollbar = self.verticalScrollBar

	if scrollbar then
		scrollbar:setMinimum(0)
		scrollbar:setMaximum(scrollHeight)
		scrollbar:setValue(self:getTextVirtualOffset().y)
	end

	local scrollbar = self.horizontalScrollBar

	if scrollbar then
		scrollbar:setMinimum(0)
		scrollbar:setMaximum(scrollWidth)
		scrollbar:setValue(self:getTextVirtualOffset().x)
	end
end

function UITextEdit:setValidator(validatior)
	self.validator = validatior
end

function UITextEdit:setValidatorText(text, valid)
	self.valid = valid
	self.validationError = text

	self:setCustomState("valid", valid)

	if self.validationLabel then
		self.validationLabel:applyTransition("text", text, "250ms")
		self.validationLabel:setCustomState("valid", valid)
	end
end

function UITextEdit:checkValidations()
	if self.validator then
		local valid, error = self.validator(self, self:getText())

		if self.valid ~= valid or self.validationError ~= error then
			self:setValidatorText(error, valid)
			emit(self, "onValidationChange", valid, error)
		end
	end
end

function UITextEdit:onTextChange(text, userEdit)
	if text == "" and not userEdit and self.validator then
		self:reset()
	else
		self:checkValidations()
	end
end

function UITextEdit:onValidationChange(valid, error)
	return
end

function UITextEdit:reset()
	self:setCustomState("valid", true)
	self:clearText()
	self:unchange()
	self:recursiveForwardTransitions()

	if self.validationLabel then
		self.validationLabel:clearText()
		self.validationLabel:setCustomState("valid", true)
		self.validationLabel:forwardTransitions()
	end

	self.valid = nil
	self.validationError = nil
end

function UITextEdit:isValid()
	return self.valid
end

function UITextEdit:getValidationError()
	return self.validationError
end

function UITextEdit:setValidationLabel(validationLabel)
	self.validationLabel = validationLabel
end

function UITextEdit:getPlaceholder()
	return self.placeholder and self.placeholder:getText() or ""
end

function UITextEdit:setPlaceholder(text)
	if self.placeholder then
		self.placeholder:setText(text)
	else
		self:setupPlaceholder(self:getStyleName(), text)
	end
end

function UITextEdit:setPlaceholderOpacity(opacity)
	self.placeholderOpacity = opacity

	if self.placeholder then
		self.placeholder:setOpacity(opacity)
	end
end

function UITextEdit:setupPlaceholder(styleName, text)
	if self.placeholder then
		return self:setPlaceholder(text)
	end

	styleName = styleName .. "Placeholder"

	if self:getStyler():getElement(styleName) ~= nil then
		self.placeholder = self:getStyler():createWidget(styleName, self)
	else
		self.placeholder = self:getStyler():createWidget("Placeholder", self)

		self.placeholder:setFontFamily(self:getFontFamily())
		self.placeholder:setFontStyle(self:getFontStyle())
		self.placeholder:setFontSize(self:getFontSize())
		self.placeholder:setColor(OTMLNode.toTable(self:getStyle()).color or "white")
	end

	if self.placeholderOpacity then
		self.placeholder:setOpacity(self.placeholderOpacity)
	end

	self.placeholder:setText(text)
	self.placeholder:setTextAlign(self:getTextAlign())
	self.placeholder:setTextOffset(self:getTextOffset())
	self.placeholder:setTextWrap(self:hasTextWrap())
	self.placeholder:setTextPaddingTop(self:getTextPaddingTop())
	self.placeholder:setTextPaddingLeft(self:getTextPaddingLeft())
	self.placeholder:setVisible(self:getText():len() == 0)
	connect(self, "onTextChange", function(self, text)
		self.placeholder:setVisible(text:len() == 0)
	end)
end
