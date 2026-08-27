-- chunkname: @/assets/modules/uilib/uiwidget.klua

local function hasKeyDelay(data)
	local delay = data.delay

	if not delay then
		return false
	end

	local lastDelay = data.lastDelay
	local currentTick = g_clock.ticks()

	if lastDelay and currentTick < lastDelay then
		return true
	end

	data.lastDelay = currentTick + delay

	return false
end

local function keyPressCallback(widget, key)
	local ret = false
	local keyCombo = g_keyboard.getKeyCombo(key)
	local data = widget.keyboardPress[keyCombo]

	if data then
		if hasKeyDelay(data) then
			return data.delayCallback and data.delayCallback() or false
		end

		if data.callback(widget, key, data) ~= false then
			ret = true
		end
	end

	local keyComboNoAlt = g_keyboard.getKeyCombo(key, true)

	if not ret and keyComboNoAlt ~= keyCombo then
		data = widget.keyboardPress[keyComboNoAlt]

		if data then
			if hasKeyDelay(data) then
				return data.delayCallback and data.delayCallback() or false
			end

			if data.callback(widget, key, data) ~= false then
				ret = true
			end
		end
	end

	if not ret and g_keyboard.isAnyModifierPressed() then
		local keyComboNoModifiers = g_keyboard.getKeyCombo(key, true, true)
		local keyComboModifiers = g_keyboard.getKeyModifiersCombo()

		if keyComboNoModifiers ~= keyCombo and widget:hasKeyBind(keyComboNoModifiers) and widget:hasKeyBind(keyComboModifiers) then
			data = widget.keyboardPress[keyComboNoModifiers]

			if data then
				if hasKeyDelay(data) then
					return data.delayCallback and data.delayCallback() or false
				end

				if data.callback(widget, key, data) ~= false then
					ret = true
				end
			end
		end
	end

	if not ret and not widget:isDestroyed() and widget.keyboardPress then
		local anyData = widget.keyboardPress.Any

		if anyData then
			if hasKeyDelay(anyData) then
				return anyData.delayCallback and anyData.delayCallback() or false
			end

			if anyData.callback(widget, key, anyData) ~= false then
				ret = true
			end
		end
	end

	if ret then
		emit(widget, "onWidgetKeyPress", key, data)
	end

	return ret
end

function UIWidget:bindKeyPress(combo, callback, delay, delayCallback)
	if not self.keyboardPress then
		self.keyboardPress = {}

		connect(self, "onKeyPress", keyPressCallback)
	end

	local data = {
		callback = callback,
		delay = delay,
		delayCallback = delayCallback
	}

	self.keyboardPress[combo] = data

	return data
end

function UIWidget:unbindKeyPress(combo, callback)
	if not self.keyboardPress then
		return
	end

	if callback and self.keyboardPress[combo] and self.keyboardPress[combo].callback ~= callback then
		return
	end

	self.keyboardPress[combo] = nil

	if table.empty(self.keyboardPress) then
		disconnect(self, "onKeyPress", keyPressCallback)

		self.keyboardPress = nil
	end
end

local function getKeyPressData(widget, combo)
	if not widget.keyboardPress then
		return
	end

	return widget.keyboardPress[combo]
end

function UIWidget:resetLastKeyPressDelay(combo)
	local data = getKeyPressData(self, combo)

	if not data or not data.lastDelay then
		return
	end

	data.lastDelay = nil
end

function UIWidget:copyLastKeyPressDelay(fromWidget, combo)
	local data = getKeyPressData(self, combo)

	if not data or not data.lastDelay then
		return
	end

	local fromData = getKeyPressData(fromWidget, combo)

	if not fromData then
		return
	end

	data.lastDelay = fromData.lastDelay
end

local function keyDownCallback(widget, key)
	local ret = false
	local keyCombo = g_keyboard.getKeyCombo(key)
	local data = widget.keyboardDown[keyCombo]

	if data then
		if hasKeyDelay(data) then
			return false
		end

		if data.callback(widget, key, data) ~= false then
			ret = true
		end
	end

	local keyComboNoAlt = g_keyboard.getKeyCombo(key, true)

	if not ret and keyComboNoAlt ~= keyCombo then
		data = widget.keyboardDown[keyComboNoAlt]

		if data then
			if hasKeyDelay(data) then
				return false
			end

			if data.callback(widget, key, data) ~= false then
				ret = true
			end
		end
	end

	if not ret and g_keyboard.isAnyModifierPressed() then
		local keyComboNoModifiers = g_keyboard.getKeyCombo(key, true, true)
		local keyComboModifiers = g_keyboard.getKeyModifiersCombo()

		if keyComboNoModifiers ~= keyCombo and widget:hasKeyBind(keyComboNoModifiers) and widget:hasKeyBind(keyComboModifiers) then
			data = widget.keyboardDown[keyComboNoModifiers]

			if data then
				if hasKeyDelay(data) then
					return false
				end

				if data.callback(widget, key, data) ~= false then
					ret = true
				end
			end
		end
	end

	if not ret and not widget:isDestroyed() and widget.keyboardDown then
		local anyData = widget.keyboardDown.Any

		if anyData then
			if hasKeyDelay(anyData) then
				return false
			end

			if anyData.callback(widget, key, anyData) ~= false then
				ret = true
			end
		end
	end

	if ret then
		emit(widget, "onWidgetKeyDown", key, data)
	end

	return ret
end

function UIWidget:bindKeyDown(combo, callback, delay)
	if not self.keyboardDown then
		self.keyboardDown = {}

		connect(self, "onKeyDown", keyDownCallback)
	end

	local data = {
		callback = callback,
		delay = delay
	}

	self.keyboardDown[combo] = data

	return data
end

function UIWidget:unbindKeyDown(combo, callback)
	if not self.keyboardDown then
		return
	end

	if callback and self.keyboardDown[combo] and self.keyboardDown[combo].callback ~= callback then
		return
	end

	self.keyboardDown[combo] = nil

	if table.empty(self.keyboardDown) then
		disconnect(self, "onKeyDown", keyDownCallback)

		self.keyboardDown = nil
	end
end

local function keyUpCallback(widget, key)
	local ret = false
	local keyCombo = g_keyboard.getKeyCombo(key)
	local data = widget.keyboardUp[keyCombo]

	if data then
		if hasKeyDelay(data) then
			return false
		end

		if data.callback(widget, key, data) ~= false then
			ret = true
		end
	end

	local keyComboNoAlt = g_keyboard.getKeyCombo(key, true, true)

	if not ret and keyComboNoAlt ~= keyCombo then
		data = widget.keyboardUp[keyComboNoAlt]

		if data then
			if hasKeyDelay(data) then
				return false
			end

			if data.callback(widget, key, data) ~= false then
				ret = true
			end
		end
	end

	if not ret and g_keyboard.isAnyModifierPressed() then
		local keyComboNoModifiers = g_keyboard.getKeyCombo(key, true, true)
		local keyComboModifiers = g_keyboard.getKeyModifiersCombo()

		if keyComboNoModifiers ~= keyCombo and widget:hasKeyBind(keyComboNoModifiers) and widget:hasKeyBind(keyComboModifiers) then
			data = widget.keyboardUp[keyComboNoModifiers]

			if data then
				if hasKeyDelay(data) then
					return false
				end

				if data.callback(widget, key, data) ~= false then
					ret = true
				end
			end
		end
	end

	if not ret and not widget:isDestroyed() and widget.keyboardUp then
		local anyData = widget.keyboardUp.Any

		if anyData then
			if hasKeyDelay(anyData) then
				return false
			end

			if anyData.callback(widget, key, anyData) ~= false then
				ret = true
			end
		end
	end

	if ret then
		emit(widget, "onWidgetKeyUp", key, data)
	end

	return ret
end

function UIWidget:bindKeyUp(combo, callback, delay)
	if not self.keyboardUp then
		self.keyboardUp = {}

		connect(self, "onKeyUp", keyUpCallback)
	end

	local data = {
		callback = callback,
		delay = delay
	}

	self.keyboardUp[combo] = data

	return data
end

function UIWidget:unbindKeyUp(combo, callback)
	if not self.keyboardUp then
		return
	end

	if callback and self.keyboardUp[combo] and self.keyboardUp[combo].callback ~= callback then
		return
	end

	self.keyboardUp[combo] = nil

	if table.empty(self.keyboardUp) then
		disconnect(self, "onKeyUp", keyUpCallback)

		self.keyboardUp = nil
	end
end

function UIWidget:hasKeyBind(combo)
	if self.keyboardDown and self.keyboardDown[combo] or self.keyboardUp and self.keyboardUp[combo] or self.keyboardPress and self.keyboardPress[combo] then
		return true
	end

	return false
end

local function mousePressCallback(widget, pos, button)
	local data = widget.mousePress[button]

	if not data then
		return false
	end

	local guarder = widget:createOrGetGuarder()
	local event = guarder:scheduleEvent(function()
		data.callback(widget, pos, button, data)

		local cycleEvent = guarder:cycleEvent(function()
			data.callback(widget, pos, button, data)
		end, data.repeatDelay)

		cycleEvent:setCondition(function()
			return widget:isPressed()
		end)
	end, data.delay)

	event:setCondition(function()
		return widget:isPressed()
	end)
	data.callback(widget, pos, button, data)

	return true
end

function UIWidget:bindMousePress(button, callback, delay, repeatDelay)
	repeatDelay = repeatDelay or 30

	if not self.mousePress then
		self.mousePress = {}

		connect(self, "onMouseDown", mousePressCallback)

		if g_app.isMobile() then
			self:setMousePressMoveTrack(true)
		end
	end

	local data = {
		callback = callback,
		delay = delay,
		repeatDelay = repeatDelay
	}

	self.mousePress[button] = data

	return data
end

function UIWidget:unbindMousePress(button, callback)
	if not self.mousePress then
		return
	end

	local data = self.mousePress[button]

	if callback and data and data.callback ~= callback then
		return
	end

	self.mousePress[button] = nil

	if table.empty(self.mousePress) then
		disconnect(self, "onMouseDown", mousePressCallback)

		if g_app.isMobile() then
			self:setMousePressMoveTrack(false)
		end

		self.mousePress = nil
	end
end

local function mousePressMoveCallback(widget, pos, button, moved)
	if widget:isPressed() then
		widget.mousePressMove(widget, pos, button, moved)

		return true
	end

	return false
end

function UIWidget:bindMousePressMove(callback)
	self.mousePressMove = callback

	self:setMousePressMoveTrack(true)
	connect(self, "onMousePressMove", mousePressMoveCallback)
end

function UIWidget:unbindMousePressMove(callback)
	if callback and self.mousePressMove ~= callback then
		return
	end

	self.mousePressMove = nil

	disconnect(self, "onMousePressMove", mousePressMoveCallback)
end

local function mouseUpCallback(widget, pos, button)
	local callback = widget.mouseUp[button] or widget.mouseUp[MouseButton.None]

	if callback then
		return callback(widget, pos, button)
	end

	return false
end

function UIWidget:bindMouseUp(button, callback)
	button = button or MouseButton.None

	if not self.mouseUp then
		self.mouseUp = {}

		connect(self, "onMouseUp", mouseUpCallback)
	end

	self.mouseUp[button] = callback
end

function UIWidget:unbindMouseUp(button, callback)
	if not self.mouseUp then
		return
	end

	if callback and self.mouseUp[button] ~= callback then
		return
	end

	button = button or MouseButton.None
	self.mouseUp[button] = nil

	if table.empty(self.mouseUp) then
		disconnect(self, "onMouseUp", mouseUpCallback)

		self.mouseUp = nil
	end
end

local function mouseDownCallback(widget, pos, button)
	local callback = widget.mouseDown[button] or widget.mouseDown[MouseButton.None]

	if callback then
		return callback(widget, pos, button)
	end

	return false
end

function UIWidget:bindMouseDown(button, callback)
	button = button or MouseButton.None

	if not self.mouseDown then
		self.mouseDown = {}

		connect(self, "onMouseDown", mouseDownCallback)
	end

	self.mouseDown[button] = callback
end

function UIWidget:unbindMouseDown(button)
	if not self.mouseDown then
		return
	end

	button = button or MouseButton.None
	self.mouseDown[button] = nil

	if table.empty(self.mouseDown) then
		disconnect(self, "onMouseDown", mouseDownCallback)

		self.mouseDown = nil
	end
end

function UIWidget:onStyleApply(styleName, styleNode)
	for id, node in pairs(styleNode:children()) do
		local parsed = true

		if node:tag() == "tooltip" then
			self:setTooltip(node:valueString())
		elseif node:tag() == "tooltip-delay" then
			self:setTooltipDelay(node:valueNumber())
		elseif node:tag() == "font-auto-resize" then
			local resize = node:valueBoolean()

			self:setResizeFontToFit(resize, resize)
		elseif node:tag() == "font-auto-resize-height" then
			self:setResizeFontToFit(false, node:valueBoolean())
		elseif node:tag() == "font-auto-resize-width" then
			self:setResizeFontToFit(node:valueBoolean(), false)
		elseif node:tag() == "font-resize-to-fit" then
			self:setResizeFontToFit(node:valueDPUnit(), node:valueDPUnit())
		elseif node:tag() == "font-resize-to-fit-width" then
			self:setResizeFontToFit(node:valueDPUnit(), true)
		elseif node:tag() == "font-resize-to-fit-width-only" then
			self:setResizeFontToFit(node:valueDPUnit(), false)
		elseif node:tag() == "font-resize-to-fit-height" then
			self:setResizeFontToFit(true, node:valueDPUnit())
		elseif node:tag() == "font-resize-to-fit-height-only" then
			self:setResizeFontToFit(false, node:valueDPUnit())
		elseif node:tag() == "selectable-navigation-ensure-visible" then
			self:setSelectableNavigationEnsureVisible(node:valueBoolean())
		elseif node:tag() == "select-on-active" then
			self:setSelectOnActive(node:valueBoolean())
		elseif node:tag() == "children-placeholder" then
			self:setChildrenPlaceholder(node:valueString())
		elseif node:tag():starts("@bind ") then
			local tag = node:tag():sub(7)
			local env = getglobalenv()

			if tag == "self" then
				local var = node:valueString()

				if env[var] ~= nil then
					error("variable already set in environment while binding " .. var)
				end

				env[var] = self
			elseif tag == "child" then
				local params = node:valueString():split(" ")
				local childId = params[1]
				local var = params[2]

				if not var or not childId then
					error("trying to bind child with invalid params! @bind child: childId var")
				end

				if env[var] ~= nil then
					error("variable already set in environment while binding " .. var)
				end

				local _bindChild

				function _bindChild()
					disconnect(self, "onSetup", _bindChild)

					getglobalenv()[var] = self:child(childId)
				end

				connect(self, "onSetup", _bindChild)
			else
				local scopeVar = node:valueString():split(".")[1]
				local scopeField = node:valueString():sub(#scopeVar + 2)

				observer.smartBind(env[scopeVar], scopeField, self, tag, true)
			end
		else
			parsed = false
		end

		if parsed then
			node:justParsed()
		end
	end
end

function UIWidget:setTooltip(tooltip)
	if tooltip == "" then
		tooltip = nil
	end

	if self.tooltip == tooltip then
		return
	end

	self.tooltip = tooltip

	UITooltip.refreshTooltip(self)
end

function UIWidget:setTooltipDelay(delay)
	self.tooltipDelay = delay
end

function UIWidget:getTooltip()
	return self.tooltip
end

function UIWidget:getTooltipDelay()
	return self.tooltipDelay or -1
end

function UIWidget:onTouchDown()
	if self.tooltip then
		UITooltip.displayTooltip(self.tooltip, self)
	end
end

function UIWidget:shake(frequency, distance, duration, fade)
	TransitionEffectFloat.spawn(self, function(widget, value)
		local xoff = 0
		local yoff = 0

		if value > 0 then
			local step = g_clock.seconds() * frequency
			local level = fade and value or 1

			xoff = math.noise3(step) * level * distance
			yoff = math.noise3(step, 128, 128) * level * distance
		end

		widget:setMarginLeft(xoff)
		widget:setMarginTop(yoff)
	end, 1, 0, duration / 1000, EaseEquation.Quartic, EaseFunction.InOut)
end

function UIWidget:getFollowingWidget()
	return self.followingWidget
end

function UIWidget:stopFollowingWidget()
	if not self.followingWidget then
		return
	end

	local disconnectFunc = self.followingWidget.followDisconnect

	if disconnectFunc then
		disconnectFunc()

		self.followingWidget.followDisconnect = nil
	end

	self.followingWidget = nil
end

function UIWidget:updateFollowWidget()
	local guarder = self:createOrGetGuarder()

	guarder:execute("follow-widget")
end

function UIWidget:followWidget(widget, offset, updateVisiblity, centerX, centerY)
	self:stopFollowingWidget()

	local offset = offset or {
		x = 0,
		y = 0
	}

	local function _onFollowedWidgetChangeVisibility(followWidget, visible)
		self:setVisible(visible)
	end

	local function _onWidgetDestroy()
		self:stopFollowingWidget()
	end

	local function _followWidget(followWidget)
		if not followWidget then
			return
		end

		local position = followWidget:getPosition()

		if centerX then
			position.x = position.x + followWidget:getWidth() * 0.5 - self:getWidth() * 0.5
		end

		if centerY then
			position.y = position.y + followWidget:getHeight() * 0.5 - self:getHeight() * 0.5
		end

		self:setPosition({
			x = position.x + offset.x,
			y = position.y + offset.y
		})
	end

	local function _onFollowedWidgetGeometryChange(followWidget, oldRect, newRect)
		self:updateFollowWidget()
	end

	local guarder = self:createOrGetGuarder()

	guarder:remove("follow-widget")
	guarder:reacquire("follow-widget", function()
		_followWidget(self:getFollowingWidget())
	end)

	if not self.followingWidget then
		connect(self, "onDestroy", _onWidgetDestroy)
		connect(widget, "onDestroy", _onWidgetDestroy)
		connect(widget, "onGeometryChange", _onFollowedWidgetGeometryChange)

		if updateVisiblity then
			connect(widget, "onVisibilityChange", _onFollowedWidgetChangeVisibility)
		end

		local function disconnections()
			disconnect(self, "onDestroy", _onWidgetDestroy)
			disconnect(widget, "onDestroy", _onWidgetDestroy)
			disconnect(widget, "onGeometryChange", _onFollowedWidgetGeometryChange)

			if updateVisiblity then
				disconnect(widget, "onVisibilityChange", _onFollowedWidgetChangeVisibility)
			end
		end

		widget.followDisconnect = disconnections
		self.followingWidget = widget

		_followWidget(widget)
	end
end

function UIWidget:setResizeFontToFit(maxWidth, maxHeight, sourceFontSize)
	if self.resizeFontGeometryChangeCallback then
		disconnect(self, "onGeometryChange", self.resizeFontGeometryChangeCallback)

		self.resizeFontGeometryChangeCallback = nil
	end

	if self.resizeFontValues then
		disconnect(self, "onTextChange", _resizeFontToFit)

		self.resizeFontValues = nil
	end

	if not maxWidth and not maxHeight then
		return
	end

	local isFixedWidth = true

	if maxWidth == true then
		maxWidth = self:getWidth()
		isFixedWidth = false
	end

	local isFixedHeight = true

	if maxHeight == true then
		maxHeight = self:getHeight()
		isFixedHeight = false
	end

	sourceFontSize = sourceFontSize or self:getFontSize()
	self.resizeFontValues = {
		sourceFontSize = sourceFontSize,
		maxWidth = maxWidth,
		maxHeight = maxHeight
	}

	connect(self, "onTextChange", _resizeFontToFit)

	if not isFixedWidth or not isFixedHeight then
		local function resizeFontGeometryChangeCallback(self)
			if not self.resizeFontValues then
				return
			end

			local changed = false
			local newWidth = self:getWidth()

			if not isFixedWidth and newWidth ~= self.resizeFontValues.maxWidth then
				self.resizeFontValues.maxWidth = newWidth
				changed = true
			end

			local newHeight = self:getHeight()

			if not isFixedHeight and newHeight ~= self.resizeFontValues.maxHeight then
				self.resizeFontValues.maxHeight = newHeight
				changed = true
			end

			if changed then
				_resizeFontToFit(self)
			end
		end

		connect(self, "onGeometryChange", resizeFontGeometryChangeCallback)

		self.resizeFontGeometryChangeCallback = resizeFontGeometryChangeCallback
	end

	_resizeFontToFit(self)
end

local function convertResizeParamToNumber(param)
	if type(param) == "string" then
		param = dpunittopixelsrounded(param)
	elseif type(param) == "boolean" then
		param = 0
	end

	return param
end

function UIWidget:resizeFontToFit(sourceFontSize, maxWidth, maxHeight, skipNull)
	sourceFontSize = convertResizeParamToNumber(sourceFontSize)
	maxWidth = convertResizeParamToNumber(maxWidth)
	maxHeight = convertResizeParamToNumber(maxHeight)

	self:scaleFontToFit(sourceFontSize, maxWidth, maxHeight, skipNull)
end

function _resizeFontToFit(self)
	if self.resizeFontValues then
		self:resizeFontToFit(self.resizeFontValues.sourceFontSize, self.resizeFontValues.maxWidth, self.resizeFontValues.maxHeight, true)
	end
end

function UIWidget:confirmNavigation(parentWidget, key, keyUp)
	local fromController = key and g_gameController.hasKey(key)
	local selectedWidget = g_ui.getSelectedWidget()

	if not selectedWidget or parentWidget and not parentWidget:hasChild(selectedWidget) then
		selectedWidget = parentWidget
	end

	if selectedWidget then
		if selectedWidget.confirmKeyUp and not keyUp or not selectedWidget.confirmKeyUp and keyUp then
			return true
		end

		local parent = parentWidget or selectedWidget:getParent()

		if parent and emit(parent, "onChildNavigationConfirm", fromController) then
			selectedWidget:unselect()

			return true
		end

		if emit(selectedWidget, "onNavigationConfirm", fromController) then
			selectedWidget:unselect()

			return true
		end

		for child in ivalues(selectedWidget:getChildren()) do
			if emit(child, "onParentNavigationConfirm", fromController) then
				selectedWidget:unselect()

				return true
			end
		end
	end

	return false
end

function UIWidget:setSelectableNavigationEnsureVisible(ensureVisible)
	if ensureVisible then
		connect(self, "onSelectedChange", _ensureVisibleSelectedChange)
	else
		disconnect(self, "onSelectedChange", _ensureVisibleSelectedChange)
	end
end

function UIWidget:setSelectOnActive(selectOnActive)
	if selectOnActive then
		connect(self, "onActiveChange", _onActiveChange)
	else
		disconnect(self, "onActiveChange", _onActiveChange)
	end
end

function UIWidget:setChildrenPlaceholder(placeholder)
	local oldPlaceholder = self.childrenPlaceholder

	self.childrenPlaceholder = placeholder

	local function addFunc()
		self:setText("")
	end

	local function removeFunc()
		if self:getChildCount() == 0 then
			self:setText(self.childrenPlaceholder or "")
		end
	end

	removeFunc()

	if not oldPlaceholder then
		connect(self, "onChildAdd", addFunc)
		connect(self, "onChildRemove", removeFunc)
	end
end

function UIWidget:backwardsGetWidgetByClassName(className)
	local parent = self:getParent()

	if not parent then
		return nil
	end

	for child in ivalues(parent:getChildren()) do
		if child:getClassName() == className then
			return child
		end
	end

	return parent:backwardsGetWidgetByClassName(className)
end

function _ensureVisibleSelectedChange(self, selected)
	if selected then
		local scrollArea
		local parent = self:getParent()

		if parent and parent:getClassName() == "UIScrollArea" then
			scrollArea = parent
		else
			scrollArea = self:backwardsGetWidgetByClassName("UIScrollArea")
		end

		if scrollArea then
			scrollArea:ensureChildVisible(self)
		end
	end
end

function _onActiveChange(self, active)
	if active and self:hasSelectableNavigation() then
		self:select(FocusReason.Active)
	end
end

function UIWidget:getGuarder()
	return self.guarder
end

function UIWidget:createOrGetGuarder()
	if not self.guarder then
		self.guarder = guarder.new()

		connect(self, "onDestroy", function()
			self.guarder:destroy()
		end)
	end

	return self.guarder
end
