-- chunkname: @/assets/modules/uilib/uiscrollarea.klua

UIScrollArea = extends(UIWidget, "UIScrollArea")

function UIScrollArea.create()
	local scrollarea = UIScrollArea.internalCreate()

	scrollarea:setClipping(true)

	if g_app.isMobile() then
		scrollarea:setMousePressMoveTrack(true)
	else
		scrollarea:setPhantom(true)
	end

	scrollarea.inverted = false
	scrollarea.alwaysScrollMaximum = false
	scrollarea.autoEnsureChildVisible = true

	return scrollarea
end

function UIScrollArea:onStyleApply(styleName, styleNode)
	UIWidget.onStyleApply(self, styleName, styleNode)

	for id, node in pairs(styleNode:children()) do
		local parsed = true

		if node:tag() == "vertical-scrollbar" then
			local guarder = self:createOrGetGuarder()

			guarder:addEvent(function()
				local parent = self:getParent()

				if parent then
					self:setVerticalScrollBar(parent:getChildById(node:valueString()))
				end
			end)
		elseif node:tag() == "horizontal-scrollbar" then
			local guarder = self:createOrGetGuarder()

			guarder:addEvent(function()
				local parent = self:getParent()

				if parent then
					self:setHorizontalScrollBar(self:getParent():getChildById(node:valueString()))
				end
			end)
		elseif node:tag() == "inverted-scroll" then
			self:setInverted(node:valueBoolean())
		elseif node:tag() == "auto-scroll-maximum" then
			self:setAutoScrollMaximum(node:valueBoolean())
		elseif node:tag() == "always-scroll-maximum" then
			self:setAlwaysScrollMaximum(node:valueBoolean())
		elseif node:tag() == "ensure-child-visible" then
			self:setAutoEnsureChildVisible(node:valueBoolean())
		else
			parsed = false
		end

		if parsed then
			node:justParsed()
		end
	end
end

function UIScrollArea:updateScrollBars()
	local paddingRect = self:getPaddingRect()
	local childrenRect = self:getChildrenRect()
	local scrollWidth = paddingRect.width > 0 and math.max(childrenRect.width - paddingRect.width, 0) or 0
	local scrollHeight = paddingRect.height > 0 and math.max(childrenRect.height - paddingRect.height, 0) or 0
	local scrollbar = self.verticalScrollBar

	if scrollbar then
		if self.inverted then
			scrollbar:setMinimum(-scrollHeight)
			scrollbar:setMaximum(0)
		else
			scrollbar:setMinimum(0)
			scrollbar:setMaximum(scrollHeight)
		end
	end

	local scrollbar = self.horizontalScrollBar

	if scrollbar then
		if self.inverted then
			scrollbar:setMinimum(-scrollWidth)
			scrollbar:setMaximum(0)
		else
			scrollbar:setMinimum(0)
			scrollbar:setMaximum(scrollWidth)
		end
	end

	if self.lastScrollWidth ~= scrollWidth then
		self:onScrollWidthChange(self.lastScrollWidth, scrollWidth)
	end

	if self.lastScrollHeight ~= scrollHeight then
		self:onScrollHeightChange(self.lastScrollHeight, scrollHeight)
	end

	self.lastScrollWidth = scrollWidth
	self.lastScrollHeight = scrollHeight
end

function UIScrollArea:setVerticalScrollBar(scrollbar)
	self.verticalScrollBar = scrollbar

	connect(self.verticalScrollBar, "onValueChange", function(scrollbar, value)
		local virtualOffset = self:getVirtualOffset()

		virtualOffset.y = value

		self:setVirtualOffset(virtualOffset)
		emit(self, "onScrollChange", virtualOffset)
	end)
	self:updateScrollBars()
end

function UIScrollArea:setHorizontalScrollBar(scrollbar)
	self.horizontalScrollBar = scrollbar

	connect(self.horizontalScrollBar, "onValueChange", function(scrollbar, value)
		local virtualOffset = self:getVirtualOffset()

		virtualOffset.x = value

		self:setVirtualOffset(virtualOffset)
		emit(self, "onScrollChange", virtualOffset)
	end)
	self:updateScrollBars()
end

function UIScrollArea:setInverted(inverted)
	self.inverted = inverted
end

function UIScrollArea:setAutoEnsureChildVisible(value)
	self.autoEnsureChildVisible = value
end

function UIScrollArea:setAlwaysScrollMaximum(value)
	self.alwaysScrollMaximum = value
end

function UIScrollArea:setAutoScrollMaximum(value)
	self.autoScrollMaximum = value
end

function UIScrollArea:isAlwaysScrollMaximum()
	return toboolean(self.alwaysScrollMaximum)
end

function UIScrollArea:onLayoutUpdate()
	self:updateScrollBars()
end

function UIScrollArea:getHorizontalScrollBarAcceleration()
	return self.horizontalScrollBarAcceleration or 0
end

function UIScrollArea:speedUpHorizontalScrollBar()
	self.horizontalScrollBarAcceleration = self:getHorizontalScrollBarAcceleration() + 1

	local guarder = self:createOrGetGuarder()

	guarder:rescheduleEvent("horizontalScrollBar-acceleration", function()
		self.horizontalScrollBarAcceleration = 0
	end, 500)
end

function UIScrollArea:speedDownHorizontalScrollBar(stop)
	if stop then
		local guarder = self:createOrGetGuarder()

		guarder:release("horizontalScrollBar-acceleration")

		self.horizontalScrollBarAcceleration = 0
	end
end

function UIScrollArea:getVerticalScrollBarAcceleration()
	return self.verticalScrollBarAcceleration or 0
end

function UIScrollArea:speedUpVerticalScrollBar()
	self.verticalScrollBarAcceleration = self:getVerticalScrollBarAcceleration() + 1

	local guarder = self:createOrGetGuarder()

	guarder:rescheduleEvent("verticalScrollBar-acceleration", function()
		self.verticalScrollBarAcceleration = 0
	end, 500)
end

function UIScrollArea:speedDownVerticalScrollBar(stop)
	if stop then
		local guarder = self:createOrGetGuarder()

		guarder:release("verticalScrollBar-acceleration")

		self.verticalScrollBarAcceleration = 0
	end
end

function UIScrollArea:onMousePressMove(mousePos, button, mouseMoved)
	if self.verticalScrollBar then
		self.verticalScrollBar:increment(-mouseMoved.y, true)
	end

	if self.horizontalScrollBar then
		self.horizontalScrollBar:increment(-mouseMoved.x, true)
	end

	if not self.mousePressMoved and g_app.isMobile() then
		self.inertialTicks = g_clock.ticks()
		self.mousePressStartPosition = mousePos

		if self.horizontalScrollBarTransition then
			self.horizontalScrollBarTransition:cancel()

			self.horizontalScrollBarTransition = nil
		end

		if self.verticalScrollBarTransition then
			self.verticalScrollBarTransition:cancel()

			self.verticalScrollBarTransition = nil
		end

		self.mousePressMoved = true
	end

	return true
end

function UIScrollArea:onTouchPressLeave(finger, touchPos, pressure)
	if not self.mousePressMoved then
		return
	end

	local mousePressDuration = g_clock.ticks() - self.inertialTicks

	if mousePressDuration == 0 then
		return
	end

	local mouseMoved = {
		x = touchPos.x - self.mousePressStartPosition.x,
		y = touchPos.y - self.mousePressStartPosition.y
	}
	local horizontalScrollBar = self.horizontalScrollBar

	if horizontalScrollBar then
		local speed = math.floor(math.abs(mouseMoved.x) / mousePressDuration) + self:getHorizontalScrollBarAcceleration()
		local value = mouseMoved.x * speed

		if value ~= 0 then
			self.horizontalScrollBarTransition = horizontalScrollBar:applyTransition("value", horizontalScrollBar.value - value, "2s quintic ease-out")

			self:speedUpHorizontalScrollBar()
		end
	end

	local verticalScrollBar = self.verticalScrollBar

	if verticalScrollBar then
		local speed = math.floor(math.abs(mouseMoved.y) / mousePressDuration) + self:getVerticalScrollBarAcceleration()
		local value = mouseMoved.y * speed

		if value ~= 0 then
			self.verticalScrollBarTransition = verticalScrollBar:applyTransition("value", verticalScrollBar.value - value, "2s quintic ease-out")

			self:speedUpVerticalScrollBar()
		end
	end

	self.mousePressStartPosition = nil
	self.mousePressMoved = false
end

function UIScrollArea:onMouseWheel(mousePos, mouseWheel)
	if g_app.isMobile() then
		if self.horizontalScrollBarTransition then
			self.horizontalScrollBarTransition:cancel()

			self.horizontalScrollBarTransition = nil
		end

		if self.verticalScrollBarTransition then
			self.verticalScrollBarTransition:cancel()

			self.verticalScrollBarTransition = nil
		end
	end

	if self.verticalScrollBar then
		emit(self.verticalScrollBar, "onMouseWheel", mousePos, mouseWheel)
	elseif self.horizontalScrollBar then
		emit(self.horizontalScrollBar, "onMouseWheel", mousePos, mouseWheel)
	end

	return true
end

function UIScrollArea:ensureChildVisible(child, smooth, offY)
	if self.horizontalScrollBarTransition then
		self.horizontalScrollBarTransition:cancel()

		self.horizontalScrollBarTransition = nil
	end

	if self.verticalScrollBarTransition then
		self.verticalScrollBarTransition:cancel()

		self.verticalScrollBarTransition = nil
	end

	if not child then
		return
	end

	local paddingRect = self:getPaddingRect()
	local scrollBar = self.horizontalScrollBar
	local horizontal = true

	if self.verticalScrollBar then
		scrollBar = self.verticalScrollBar
		horizontal = false
	end

	if not scrollBar then
		return
	end

	local childY = child:getY() + (offY or 0)

	if not smooth then
		if not horizontal then
			local deltaY = paddingRect.y - childY

			if deltaY > 0 then
				scrollBar:decrement(deltaY)
			end

			deltaY = childY + child:getHeight() - (paddingRect.y + paddingRect.height)

			if deltaY > 0 then
				scrollBar:increment(deltaY)
			end
		else
			local deltaX = paddingRect.x - child:getX()

			if deltaX > 0 then
				scrollBar:decrement(deltaX)
			end

			deltaX = child:getX() + child:getWidth() - (paddingRect.x + paddingRect.width)

			if deltaX > 0 then
				scrollBar:increment(deltaX)
			end
		end
	else
		local currentValue = scrollBar.value
		local delta

		if not horizontal then
			local deltaY1 = paddingRect.y - childY
			local deltaY2 = childY + child:getHeight() - (paddingRect.y + paddingRect.height)

			if deltaY1 > 0 then
				delta = -deltaY1
			elseif deltaY2 > 0 then
				delta = deltaY2
			end
		else
			local deltaX1 = paddingRect.x - child:getX()
			local deltaX2 = child:getX() + child:getWidth() - (paddingRect.x + paddingRect.width)

			if deltaX1 > 0 then
				delta = -deltaX1
			elseif deltaX2 > 0 then
				delta = deltaX2
			end
		end

		if not delta then
			return
		end

		local te = TransitionEffectFloat.spawn(scrollBar, function(self, value)
			self:setValue(value)
		end, currentValue, currentValue + delta, 0.5, EaseEquation.Quintic, EaseFunction.Out)

		if horizontal then
			self.horizontalScrollBarTransition = te
		else
			self.verticalScrollBarTransition = te
		end
	end
end

function UIScrollArea:ensureChildVisibleOnTop(child)
	if self.horizontalScrollBarTransition then
		self.horizontalScrollBarTransition:cancel()

		self.horizontalScrollBarTransition = nil
	end

	if self.verticalScrollBarTransition then
		self.verticalScrollBarTransition:cancel()

		self.verticalScrollBarTransition = nil
	end

	if not child then
		return
	end

	local paddingRect = self:getPaddingRect()

	if self.verticalScrollBar then
		local deltaY = paddingRect.y - child:getY()

		if deltaY > 0 then
			self.verticalScrollBar:decrement(deltaY)
		elseif deltaY < 0 then
			self.verticalScrollBar:increment(-deltaY)
		end
	elseif self.horizontalScrollBar then
		local deltaX = paddingRect.x - child:getX()

		if deltaX > 0 then
			self.horizontalScrollBar:decrement(deltaX)
		elseif deltaX < 0 then
			self.horizontalScrollBar:increment(-deltaX)
		end
	end
end

function UIScrollArea:ensureChildVisibleOnCenter(child, smooth)
	if self.horizontalScrollBarTransition then
		self.horizontalScrollBarTransition:cancel()

		self.horizontalScrollBarTransition = nil
	end

	if self.verticalScrollBarTransition then
		self.verticalScrollBarTransition:cancel()

		self.verticalScrollBarTransition = nil
	end

	if not child then
		return
	end

	local paddingRect = self:getPaddingRect()
	local scrollBar = self.horizontalScrollBar
	local delta, horizontal

	if self.verticalScrollBar then
		scrollBar = self.verticalScrollBar
		delta = paddingRect.y + paddingRect.height * 0.5 - child:getHeight() * 0.5 - child:getY()
	else
		delta = paddingRect.x + paddingRect.width * 0.5 - child:getWidth() * 0.5 - child:getX()
		horizontal = true
	end

	if not scrollBar or delta == 0 then
		return
	end

	if not smooth then
		if delta > 0 then
			scrollBar:decrement(delta, false, true)
		else
			scrollBar:increment(-delta, false, true)
		end
	else
		local currentValue = scrollBar.value
		local te = TransitionEffectFloat.spawn(scrollBar, function(self, value)
			self:setValue(value, false, true)
		end, currentValue, currentValue - delta, 0.5, EaseEquation.Quintic, EaseFunction.Out)

		if horizontal then
			self.horizontalScrollBarTransition = te
		else
			self.verticalScrollBarTransition = te
		end
	end
end

function UIScrollArea:onChildFocusChange(focusedChild, oldFocused, reason)
	if not self.autoEnsureChildVisible then
		return
	end

	if focusedChild and (reason == FocusReason.Mouse or reason == FocusReason.Keyboard or reason == FocusReason.Other) then
		self:ensureChildVisible(focusedChild)
	end
end

function UIScrollArea:onScrollWidthChange(oldWidth, width)
	if self.horizontalScrollBar then
		if self.alwaysScrollMaximum or self.autoScrollMaximum and self.lastScrollWidth == self.horizontalScrollBar:getValue() then
			self.horizontalScrollBar:setValue(self.horizontalScrollBar:getMaximum())
		end

		emit(self.horizontalScrollBar, "onScrollWidthChange", oldWidth, width)
	end
end

function UIScrollArea:onScrollHeightChange(oldHeight, height)
	if self.verticalScrollBar then
		if self.alwaysScrollMaximum or self.autoScrollMaximum and self.lastScrollHeight == self.verticalScrollBar:getValue() then
			self.verticalScrollBar:setValue(self.verticalScrollBar:getMaximum())
		end

		emit(self.verticalScrollBar, "onScrollHeightChange", oldHeight, height)
	end
end

function UIScrollArea:onDragEnter(mousePos)
	return true
end

function UIScrollArea:onDragMove(mousePos, mouseMoved)
	local scrollWidth = math.max(self:getChildrenRect().width - self:getPaddingRect().width, 0)
	local scrollHeight = math.max(self:getChildrenRect().height - self:getPaddingRect().height, 0)
	local virtualOffset = self:getVirtualOffset()
	local offsetX = math.min(math.max(0, virtualOffset.x - mouseMoved.x), scrollWidth)

	if self.horizontalScrollBar then
		self.horizontalScrollBar:setValue(offsetX, true)
	end

	local offsetY = math.min(math.max(0, virtualOffset.y - mouseMoved.y), scrollHeight)

	if self.verticalScrollBar then
		self.verticalScrollBar:setValue(offsetY, true)
	end
end
