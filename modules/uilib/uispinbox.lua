-- chunkname: @/assets/modules/uilib/uispinbox.klua

UISpinBox = extends(UITextEdit, "UISpinBox")

function UISpinBox.create()
	local spinbox = UISpinBox.internalCreate()

	spinbox:setValidCharacters("0123456789.")
	spinbox:setCursorVisible(false)

	spinbox.minimum = 0
	spinbox.maximum = 0
	spinbox.value = 0
	spinbox.step = 1
	spinbox.firstchange = true
	spinbox.operator = "+"

	spinbox:setText("")

	return spinbox
end

function UISpinBox:onSetup()
	return
end

function UISpinBox:onMouseWheel(mousePos, direction)
	if direction == MouseWheelDirection.Up then
		self:up(true)
	elseif direction == MouseWheelDirection.Down then
		self:down(true)
	end

	return true
end

function UISpinBox:onKeyPress()
	return false
end

function UISpinBox:onTextEdit(text)
	self:setValue(self:getValueByText(text), true)
end

function UISpinBox:onStyleApply(styleName, styleNode)
	UIWidget.onStyleApply(self, styleName, styleNode)

	for id, node in pairs(styleNode:children()) do
		local parsed = true

		if node:tag() == "maximum" then
			self:setMaximum(node:valueNumber())
		elseif node:tag() == "minimum" then
			self:setMinimum(node:valueNumber())
		elseif node:tag() == "step" then
			self:setStep(node:valueNumber())
		elseif node:tag() == "operator" then
			self:setOperator(node:valueString())
		elseif node:tag() == "value" then
			self:setValue(node:valueNumber())
		elseif node:tag() == "allow-rotation" then
			self:setAllowRotation(node:valueBoolean())
		else
			parsed = false
		end

		if parsed then
			node:justParsed()
		end
	end
end

function UISpinBox:up(userEdit, step)
	step = step or self.step

	if self.operator == "+" then
		self:setValue(self.value + step, userEdit)
	elseif self.operator == "*" then
		self:setValue(self.value * step, userEdit)
	end
end

function UISpinBox:down(userEdit, step)
	step = step or self.step

	if self.operator == "+" then
		self:setValue(self.value - step, userEdit)
	elseif self.operator == "*" then
		self:setValue(self.value / step, userEdit)
	end
end

function UISpinBox:setValue(value, userEdit)
	if value and self.allowRotation then
		if value < self.value and self.value == self.minimum then
			value = self.maximum
		elseif value > self.value and self.value == self.maximum then
			value = self.minimum
		end
	end

	value = value or 0
	value = math.max(math.min(self.maximum, value), self.minimum)

	if value == self.value then
		return
	end

	self.value = value

	emit(self, "onValueChange", value, userEdit)

	if userEdit then
		emit(self, "onValueEdit", value)
	end
end

function UISpinBox:getValue()
	return self.value
end

function UISpinBox:setMinimum(minimum)
	minimum = minimum or -9.223372036854776e+18
	self.minimum = minimum

	if self.minimum > self.maximum then
		self.maximum = self.minimum
	end

	if minimum > self.value then
		self:setValue(minimum)
	end

	emit(self, "onMinimumChange", minimum)
end

function UISpinBox:getMinimum()
	return self.minimum
end

function UISpinBox:setMaximum(maximum)
	maximum = maximum or 9.223372036854776e+18
	self.maximum = maximum

	if maximum < self.value then
		self:setValue(maximum)
	end

	emit(self, "onMaximumChange", maximum)
end

function UISpinBox:getMaximum()
	return self.maximum
end

function UISpinBox:setStep(step)
	self.step = step or 1
end

function UISpinBox:setOperator(operator)
	self.operator = operator or "+"
end

function UISpinBox:setAllowRotation(allow)
	self.allowRotation = allow
end

function UISpinBox:getValueByText(text)
	if text:len() == 0 then
		return self.minimum
	end

	local number = tonumber(text)

	if not number then
		self:setText("")

		return self.minimum
	elseif number < self.minimum or number > self.maximum then
		local newNumber = tonumber(string.sub(text, #text))

		if newNumber and newNumber >= self.minimum and newNumber <= self.maximum then
			self:setText(newNumber)

			return newNumber
		else
			self:setText("")

			return self.minimum
		end
	else
		self:setText(number)

		return number
	end
end
