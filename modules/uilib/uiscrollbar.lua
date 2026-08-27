-- chunkname: @/assets/modules/uilib/uiscrollbar.klua

UIScrollBar = extends(UIWidget, "UIScrollBar")

local function calcValues(self)
	local slider = self:getChildById("sliderButton")
	local decrementButton = self:getChildById("decrementButton")
	local incrementButton = self:getChildById("incrementButton")
	local minimumButton = self:getChildById("minimumButton")
	local maximumButton = self:getChildById("maximumButton")
	local dummyClass = {
		getMarginTop = function()
			return 0
		end,
		getMarginBottom = function()
			return 0
		end,
		getMarginLeft = function()
			return 0
		end,
		getMarginRight = function()
			return 0
		end,
		getHeight = function()
			return 0
		end,
		getWidth = function()
			return 0
		end,
		getMarginRect = function()
			return {
				height = 0,
				width = 0
			}
		end
	}

	decrementButton = decrementButton or dummyClass
	incrementButton = incrementButton or dummyClass
	minimumButton = minimumButton or dummyClass
	maximumButton = maximumButton or dummyClass

	local pxrange, center

	if self.orientation == "vertical" then
		pxrange = self:getPaddingRect().height - decrementButton:getHeight() - decrementButton:getMarginTop() - decrementButton:getMarginBottom() - incrementButton:getHeight() - incrementButton:getMarginTop() - incrementButton:getMarginBottom() - minimumButton:getHeight() - minimumButton:getMarginTop() - minimumButton:getMarginBottom() - maximumButton:getHeight() - maximumButton:getMarginTop() - maximumButton:getMarginBottom()
		center = self:getY() + math.floor(self:getPaddingRect().height / 2) + self:getPaddingTop()
	else
		pxrange = self:getPaddingRect().width - decrementButton:getWidth() - decrementButton:getMarginLeft() - decrementButton:getMarginRight() - incrementButton:getWidth() - incrementButton:getMarginLeft() - incrementButton:getMarginRight() - minimumButton:getWidth() - minimumButton:getMarginLeft() - minimumButton:getMarginRight() - maximumButton:getWidth() - maximumButton:getMarginLeft() - maximumButton:getMarginRight()
		center = self:getX() + math.floor(self:getPaddingRect().width / 2) + self:getPaddingLeft()
	end

	local range = self.maximum - self.minimum + 1
	local proportion

	if self.sliderProportion then
		proportion = self.sliderProportion
	elseif self.pixelsScroll then
		proportion = pxrange / (range + pxrange)
	else
		proportion = math.min(math.max(self.step, 1), range) / range
	end

	local px = math.floor(math.max(proportion * pxrange, self.sliderMinimumWidth))

	if proportion == 1 then
		px = pxrange
	elseif px % 2 == 0 then
		px = px + 1
	end

	local offset = 0

	if range == 0 or self.value == self.minimum then
		if self.orientation == "vertical" then
			offset = -math.ceil((self:getPaddingRect().height - px) / 2) + decrementButton:getMarginRect().height + minimumButton:getMarginRect().height
		else
			offset = -math.ceil((self:getPaddingRect().width - px) / 2) + decrementButton:getMarginRect().width + minimumButton:getMarginRect().width
		end
	elseif range > 1 and self.value == self.maximum then
		if self.orientation == "vertical" then
			offset = math.floor((self:getPaddingRect().height - px) / 2) - incrementButton:getMarginRect().height - maximumButton:getMarginRect().height
		else
			offset = math.floor((self:getPaddingRect().width - px) / 2) - incrementButton:getMarginRect().width - maximumButton:getMarginRect().width
		end
	elseif range > 1 then
		offset = ((self.value - self.minimum) / (range - 1) - 0.5) * (pxrange - px)
	end

	return range, pxrange, px, offset, center
end

local function updateSlider(self)
	local slider = self:getChildById("sliderButton")

	if slider == nil then
		return
	end

	local range, pxrange, px, offset, center = calcValues(self)

	if self.orientation == "vertical" then
		if not slider:isFixedSize() then
			slider:setHeight(px + 2)
		end

		slider:setMarginTop(offset)
	else
		if not slider:isFixedSize() then
			slider:setWidth(px + 2)
		end

		slider:setMarginLeft(offset)
	end

	local status = self.maximum ~= self.minimum

	if self.onWhenEnabled then
		self:setOn(status)
	end

	for child in ivalues(self:getChildren()) do
		child:setEnabled(status)
	end
end

local function updateText(self)
	if not self.showValue then
		return
	end

	local text

	if type(self.showValue) == "string" then
		text = string.format(self.showValue, self.value)
	elseif type(self.showValue) == "function" then
		text = self.showValue(self.value)
	else
		text = tostring(self.value)
	end

	self:setText(text)
end

local function parseSliderPos(self, slider, pos, move)
	local delta, hotDistance

	if self.orientation == "vertical" then
		delta = move.y
		hotDistance = pos.y - slider:getY()
	else
		delta = move.x
		hotDistance = pos.x - slider:getX()
	end

	if delta > 0 and hotDistance + delta > self.hotDistance or delta < 0 and hotDistance + delta < self.hotDistance then
		local range, pxrange, px, offset, center = calcValues(self)
		local newvalue = self.value + delta * (range / (pxrange - px))

		self:setValue(newvalue, true)
	end
end

local function parseSliderPress(self, slider, pos, button)
	if self.orientation == "vertical" then
		self.hotDistance = pos.y - slider:getY()
	else
		self.hotDistance = pos.x - slider:getX()
	end
end

local function onMousePress(self)
	local pos = g_mouse.getCursorPosition()
	local decrementButton = self:child("decrementButton")
	local delta

	if self.orientation == "vertical" then
		delta = pos.y - self:getY()

		if decrementButton then
			delta = delta - decrementButton:getHeight() - decrementButton:getMarginTop() - self:getPaddingTop()
		end
	else
		delta = pos.x - self:getX()

		if decrementButton then
			delta = delta - decrementButton:getWidth() - decrementButton:getMarginLeft() - self:getPaddingLeft()
		end
	end

	local range, pxrange, px, offset, center = calcValues(self)
	local slider = self:getChildById("sliderButton")

	if slider and slider:isFixedSize() then
		delta = delta - px
	else
		local distanceFactor = (0.5 - delta / math.max(1, pxrange)) * 2

		if distanceFactor < 0 then
			distanceFactor = distanceFactor * 2
		end

		delta = delta - px / 2 * distanceFactor
	end

	local distance = delta / math.max(1, pxrange)
	local value = math.lerp(self:getMinimum(), self:getMaximum(), distance)

	self:setValue(value, true)
end

function UIScrollBar.create()
	local scrollbar = UIScrollBar.internalCreate()

	scrollbar:setFocusable(false)

	scrollbar.value = 0
	scrollbar.minimum = -999999
	scrollbar.maximum = 999999
	scrollbar.step = 1
	scrollbar.sliderMinimumWidth = 10
	scrollbar.orientation = "vertical"
	scrollbar.invertedScroll = false
	scrollbar.pixelsScroll = false
	scrollbar.showValue = false
	scrollbar.mouseScroll = true
	scrollbar.sliderMousePress = true
	scrollbar.onWhenEnabled = true

	return scrollbar
end

function UIScrollBar:onSetup()
	self.setupDone = true

	local sliderButton = self:getChildById("sliderButton")
	local decrementButton = self:getChildById("decrementButton")
	local incrementButton = self:getChildById("incrementButton")
	local minimumButton = self:getChildById("minimumButton")
	local maximumButton = self:getChildById("maximumButton")

	if decrementButton then
		decrementButton:bindMousePress(MouseButton.Left, function()
			self:decrement(nil, true)
		end, 300, 30)
	end

	if incrementButton then
		incrementButton:bindMousePress(MouseButton.Left, function()
			self:increment(nil, true)
		end, 300, 30)
	end

	if minimumButton then
		minimumButton:bindMousePress(MouseButton.Left, function()
			self:decrement(self:getValue(), true)
		end, 300, 30)
	end

	if maximumButton then
		maximumButton:bindMousePress(MouseButton.Left, function()
			self:increment(self:getMaximum(), true)
		end, 300, 30)
	end

	sliderButton:bindMousePressMove(function(widget, mousePos, mouseButton, mouseMoved)
		parseSliderPos(self, sliderButton, mousePos, mouseMoved)
	end)
	sliderButton:bindMouseDown(MouseButton.Left, function(widget, mousePos, mouseButton)
		parseSliderPress(self, sliderButton, mousePos, mouseButton)
	end)
	self:setSliderMousePress(toboolean(self.sliderMousePress))
	updateSlider(self)
	updateText(self)
end

function UIScrollBar:onStyleApply(styleName, styleNode)
	UIWidget.onStyleApply(self, styleName, styleNode)

	for id, node in pairs(styleNode:children()) do
		local parsed = true

		if node:tag() == "maximum" then
			self:setMaximum(node:valueNumber())
		elseif node:tag() == "minimum" then
			self:setMinimum(node:valueNumber())
		elseif node:tag() == "step" then
			self:setStep(dpunittopixels(node:valueString()))
		elseif node:tag() == "orientation" then
			self:setOrientation(node:valueString())
		elseif node:tag() == "value" then
			self:setValue(node:valueNumber())
		elseif node:tag() == "pixels-scroll" then
			self.pixelsScroll = node:valueBoolean()
		elseif node:tag() == "show-value" then
			self:setShowValue(node:toValue())
		elseif node:tag() == "mouse-scroll" then
			self:setMouseScroll(node:valueBoolean())
		elseif node:tag() == "slider-minimum-width" then
			self.sliderMinimumWidth = node:valueNumber()
		elseif node:tag() == "slider-proportion" then
			self.sliderProportion = node:valueNumber()
		elseif node:tag() == "slider-mouse-press" then
			self:setSliderMousePress(node:valueBoolean())
		elseif node:tag() == "inverted-scroll" then
			self:setInvertedScroll(node:valueBoolean())
		elseif node:tag() == "on-when-enabled" then
			self:setOnWhenEnabled(node:valueBoolean())
		else
			parsed = false
		end

		if parsed then
			node:justParsed()
		end
	end
end

function UIScrollBar:decrement(count, userEdit, force)
	count = count or self.step

	self:setValue(self.value - count, userEdit, force)
end

function UIScrollBar:increment(count, userEdit, force)
	count = count or self.step

	self:setValue(self.value + count, userEdit, force)
end

function UIScrollBar:lock()
	self.locked = true
end

function UIScrollBar:unlock()
	self.locked = nil
end

function UIScrollBar:setMaximum(maximum)
	if maximum == self.maximum then
		return
	end

	self.maximum = maximum

	if maximum < self.minimum then
		self:setMinimum(maximum)
	end

	if maximum < self.value then
		self:setValue(maximum)
	else
		updateSlider(self)
	end

	emit(self, "onMaximumChange", maximum)
end

function UIScrollBar:setMinimum(minimum)
	if minimum == self.minimum then
		return
	end

	self.minimum = minimum

	if minimum > self.maximum then
		self:setMaximum(minimum)
	end

	if minimum > self.value then
		self:setValue(minimum)
	else
		updateSlider(self)
	end

	emit(self, "onMinimumChange", minimum)
end

function UIScrollBar:setRange(minimum, maximum)
	self:setMinimum(minimum)
	self:setMaximum(maximum)
end

function UIScrollBar:setValue(value, userEdit, force)
	if self.locked and not force then
		return
	end

	value = tonumber(value)

	if not value then
		return
	end

	if not force then
		value = math.max(math.min(value, self.maximum), self.minimum)
	end

	if self.value == value then
		return
	end

	local delta = value - self.value

	self.value = value

	updateSlider(self)
	updateText(self)

	if self.setupDone then
		emit(self, "onValueChange", math.floor(value), delta, userEdit)
	end
end

function UIScrollBar:setShowValue(showValue)
	self.showValue = showValue

	updateText(self)
end

function UIScrollBar:setMouseScroll(scroll)
	self.mouseScroll = scroll
end

function UIScrollBar:reset()
	self:setValue(self.minimum)
end

function UIScrollBar:setStep(step)
	self.step = step

	updateSlider(self)
end

function UIScrollBar:setOrientation(orientation)
	self.orientation = orientation
end

function UIScrollBar:setText(text)
	local valueLabel = self:getChildById("valueLabel")

	if valueLabel then
		valueLabel:setText(text)
		self:clearText()
	else
		UIWidget.setText(self, text)
	end
end

function UIScrollBar:setSliderMousePress(enable)
	self.sliderMousePress = enable

	if enable then
		self:bindMousePress(MouseButton.Left, onMousePress, 30)
	else
		self:unbindMousePress(MouseButton.Left, onMousePress)
	end
end

function UIScrollBar:setInvertedScroll(inverted)
	self.invertedScroll = inverted
end

function UIScrollBar:setOnWhenEnabled(enable)
	self.onWhenEnabled = enable
end

function UIScrollBar:onGeometryChange()
	updateSlider(self)
end

function UIScrollBar:onMouseWheel(mousePos, mouseWheel)
	if not self.mouseScroll then
		return false
	end

	if mouseWheel == MouseWheelDirection.Up then
		if self.orientation == "vertical" and not self.invertedScroll or self.orientation == "horizontal" and self.invertedScroll then
			self:decrement(nil, true)
		else
			self:increment(nil, true)
		end
	elseif self.orientation == "vertical" and not self.invertedScroll or self.orientation == "horizontal" and self.invertedScroll then
		self:increment(nil, true)
	else
		self:decrement(nil, true)
	end

	return true
end

function UIScrollBar:getMaximum()
	return self.maximum
end

function UIScrollBar:getMinimum()
	return self.minimum
end

function UIScrollBar:getValue()
	return math.floor(self.value)
end

function UIScrollBar:getStep()
	return self.step
end

function UIScrollBar:getOrientation()
	return self.orientation
end

function UIScrollBar:getShowValue()
	return self.showValue
end

function UIScrollBar:getMouseScroll()
	return self.mouseScroll
end
