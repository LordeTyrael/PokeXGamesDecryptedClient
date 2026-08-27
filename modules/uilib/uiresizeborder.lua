-- chunkname: @/assets/modules/uilib/uiresizeborder.klua

UIResizeBorder = extends(UIWidget, "UIResizeBorder")

function UIResizeBorder.create()
	local resizeborder = UIResizeBorder.internalCreate()

	resizeborder:setFocusable(false)
	resizeborder:setMousePressMoveTrack(true)

	resizeborder.minimum = 1
	resizeborder.maximum = 1000

	return resizeborder
end

function UIResizeBorder:setBoundEdge(edge)
	self.vertical = edge == "top" or edge == "bottom"

	if self.vertical then
		self.top = edge == "top"
	else
		self.left = edge == "left"
	end

	self.cursortype = self.vertical and "sizens" or "sizewe"
end

function UIResizeBorder:applyMouseMove(mousePos)
	if not self:isEnabled() then
		return false
	end

	local oldSize = 0
	local newSize = 0

	if self.vertical then
		local factor = self.top and -1 or 1
		local delta = (mousePos.y - self:getY() - self:getHeight() / 2) * factor

		oldSize = self.boundWidget:getHeight()
		newSize = math.clamp(self.boundWidget:getHeight() + delta, self:getMinimum(), self:getMaximum())

		if not self:canResizeWindowLimit(newSize, oldSize) then
			return false
		end

		self.boundWidget:setHeight(newSize)

		if self.top and oldSize ~= self.boundWidget:getHeight() then
			self.boundWidget:setY(self.boundWidget:getY() + oldSize - self.boundWidget:getHeight())
		end
	else
		local factor = self.left and -1 or 1
		local delta = (mousePos.x - self:getX() - self:getWidth() / 2) * factor

		oldSize = self.boundWidget:getWidth()
		newSize = math.clamp(self.boundWidget:getWidth() + delta, self:getMinimum(), self:getMaximum())

		if not self:canResizeWindowLimit(newSize, oldSize) then
			return false
		end

		self.boundWidget:setWidth(newSize)

		if self.left and oldSize ~= self.boundWidget:getWidth() then
			self.boundWidget:setX(self.boundWidget:getX() + oldSize - self.boundWidget:getWidth())
		end
	end

	self:checkBoundary(newSize)
	emit(self.boundWidget, "onResizeBorderMouseMove", self, self.vertical, newSize, mousePos)

	return true
end

function UIResizeBorder:onSetup()
	return
end

function UIResizeBorder:onDestroy()
	if self.hovering then
		g_mouse.popCursor(self.cursortype)
	end
end

function UIResizeBorder:onHoverChange(hovered)
	if hovered and self:isEnabled() then
		if g_mouse.isCursorChanged() or g_mouse.isPressed() then
			return
		end

		g_mouse.pushCursor(self.cursortype)

		self.hovering = true

		if not self:isPressed() then
			self:setOn(true)
		end
	elseif not self:isPressed() and self.hovering then
		g_mouse.popCursor(self.cursortype)
		self:setOn(false)

		self.hovering = false
	end
end

function UIResizeBorder:onMousePressMove(mousePos, mouseButton, mouseMoved)
	return self:applyMouseMove(mousePos)
end

function UIResizeBorder:onMouseUp(mousePos, mouseButton)
	if not self:isHovered() then
		g_mouse.popCursor(self.cursortype)
		self:setOn(false)

		self.hovering = false
	end
end

function UIResizeBorder:onStyleApply(styleName, styleNode)
	UIWidget.onStyleApply(self, styleName, styleNode)

	for id, node in pairs(styleNode:children()) do
		local parsed = true

		if node:tag() == "maximum" then
			self:setMaximum(node:valueDPUnit())
		elseif node:tag() == "minimum" then
			self:setMinimum(node:valueDPUnit())
		elseif node:tag() == "bound-widget" then
			self:setBoundWidget(node:valueString())
		elseif node:tag() == "bound-edge" then
			self:setBoundEdge(node:valueString())
		else
			parsed = false
		end

		if parsed then
			node:justParsed()
		end
	end
end

function UIResizeBorder:onVisibilityChange(visible)
	if visible and self:getMaximum() == self:getMinimum() then
		self:hide()
	end
end

function UIResizeBorder:setBoundWidget(widget)
	if type(widget) == "string" then
		widget = self:getSiblingWidget(widget)
	end

	if self.boundWidget then
		disconnect(self.boundWidget, "onVisibilityChange", widget.resizeBorderVisibilityChangeCallback)

		self.boundWidget.resizeBorderVisibilityChangeCallback = nil

		disconnect(self.boundWidget, "onGeometryChange", widget.resizeBorderGeometryChangeCallback)

		self.boundWidget.resizeBorderGeometryChangeCallback = nil
	end

	self.boundWidget = widget

	local function fixSize(widget)
		if self.vertical then
			if widget:getHeight() < self:getMinimum() then
				widget:setHeight(self:getMinimum())
			end

			if widget:getHeight() > self:getMaximum() then
				widget:setHeight(self:getMaximum())
			end
		else
			if widget:getWidth() < self:getMinimum() then
				widget:setWidth(self:getMinimum())
			end

			if widget:getWidth() > self:getMaximum() then
				widget:setWidth(self:getMaximum())
			end
		end
	end

	local function onBoundWidgetVisibilityChange(widget, visible)
		self:setVisible(visible)

		if visible and self:isEnabled() then
			fixSize(widget)
		end
	end

	connect(widget, "onVisibilityChange", onBoundWidgetVisibilityChange)

	widget.resizeBorderVisibilityChangeCallback = onBoundWidgetVisibilityChange

	local function onBoundWidgetGeometryChange(widget, oldRect, rect)
		if widget:isVisible() and self:isEnabled() then
			fixSize(widget)
		end
	end

	connect(widget, "onGeometryChange", onBoundWidgetGeometryChange)

	widget.resizeBorderGeometryChangeCallback = onBoundWidgetGeometryChange

	self:setVisible(widget:isVisible())
end

function UIResizeBorder:setMaximum(maximum)
	self.maximum = maximum

	self:checkBoundary()
end

function UIResizeBorder:setMinimum(minimum)
	self.minimum = minimum

	self:checkBoundary()
end

function UIResizeBorder:setValue(value)
	if self.vertical then
		self.boundWidget:setHeight(math.clamp(value, self:getMinimum(), self:getMaximum()))
	else
		self.boundWidget:setWidth(math.clamp(value, self:getMinimum(), self:getMaximum()))
	end
end

function UIResizeBorder:getMaximum()
	return type(self.maximum) == "function" and self:maximum() or self.maximum
end

function UIResizeBorder:getMinimum()
	return type(self.minimum) == "function" and self:minimum() or self.minimum
end

function UIResizeBorder:getValue()
	if self.vertical then
		return self.boundWidget:getHeight()
	else
		return self.boundWidget:getWidth()
	end
end

function UIResizeBorder:setBoundWidgetSize(size)
	if self.vertical then
		self.boundWidget:setHeight(size)
	else
		self.boundWidget:setWidth(size)
	end

	self:checkBoundary(size)
end

function UIResizeBorder:getBoundWidgetSize()
	if self.vertical then
		return self.boundWidget:getHeight()
	else
		return self.boundWidget:getWidth()
	end
end

function UIResizeBorder:checkBoundary(size)
	if self.boundWidget then
		size = size or self:getBoundWidgetSize()

		if self:getMaximum() == self:getMinimum() and size == self:getMaximum() then
			self:hide()
		else
			self:show()
		end
	end
end

function UIResizeBorder:canResizeWindowLimit(newSize, oldSize)
	if self.vertical then
		if self.top then
			if self.boundWidget:getY() + oldSize - newSize < 0 then
				return false
			end
		else
			local maxHeight = g_window:getHeight() - self.boundWidget:getY()

			if maxHeight < newSize then
				return false
			end
		end
	elseif self.left then
		if self.boundWidget:getX() + oldSize - newSize < 0 then
			return false
		end
	else
		local maxWidth = g_window:getWidth() - self.boundWidget:getX()

		if maxWidth < newSize then
			return false
		end
	end

	return true
end
