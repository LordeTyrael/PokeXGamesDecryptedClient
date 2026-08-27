-- chunkname: @/assets/modules/uilib/uitooltip.klua

UITooltip = extends(UIWidget, "UITooltip")

local p_tooltips = {}
local p_defaultTooltipWidget, p_currentHoveredWidget, p_currentTooltipWidget, p_currentShowEvent
local p_lastDisplayTicks = 0
local p_touchUpCaptured

local function onGlobalHoveredWidgetChange(hovered, oldHovered)
	if p_currentHoveredWidget == hovered then
		return
	end

	if p_currentShowEvent then
		p_currentShowEvent:cancel()

		p_currentShowEvent = nil
	end

	if hovered and hovered.tooltip then
		local tooltip = hovered.tooltip
		local delay = 0

		if not p_currentTooltipWidget and g_clock.ticks() > p_lastDisplayTicks + TOOLTIP_HOVER_RESET_TIME then
			delay = hovered:getTooltipDelay()

			if delay < 0 then
				local tooltipWidget

				tooltipWidget, tooltip = UITooltip.getTooltipWidget(tooltip, hovered)
				delay = tooltipWidget and tooltipWidget.m_showDelay or 0
			end
		end

		if delay > 0 then
			local guarder = hovered:createOrGetGuarder()

			p_currentShowEvent = guarder:scheduleEvent(function()
				UITooltip.displayTooltip(tooltip, hovered)

				p_currentShowEvent = nil
			end, delay)
		else
			UITooltip.displayTooltip(tooltip, hovered)
		end

		p_currentHoveredWidget = hovered
	else
		UITooltip.displayTooltip()

		p_currentHoveredWidget = nil
	end
end

function UITooltip.create()
	local tooltip = UITooltip.internalCreate()

	tooltip:setPhantom(true)
	tooltip:setFocusable(false)
	tooltip:setVisible(false)
	tooltip:setFreePosition(true)

	tooltip.m_followMouse = false
	tooltip.m_followMouseOffset = {
		x = 0,
		y = 0
	}
	tooltip.m_showDelay = 0

	if #p_tooltips == 0 then
		connect(g_ui, "onHoveredWidgetChange", onGlobalHoveredWidgetChange)
	end

	table.insert(p_tooltips, tooltip)

	return tooltip
end

function UITooltip.refreshTooltip(widget)
	if p_currentHoveredWidget == widget then
		UITooltip.displayTooltip(widget.tooltip, widget)
	end
end

function UITooltip.displayFixedWidgetTooltip(widget)
	if not widget then
		return
	end

	local tooltip = UITooltip.displayTooltip(widget:getTooltip(), widget)

	if not tooltip then
		return
	end

	tooltip:setFollowMouse(false)
	tooltip:updateTooltipPosition(widget:getPosition())

	tooltip.isFixed = true

	local hideTooltip

	function hideTooltip()
		if tooltip and tooltip.isFixed then
			UITooltip.displayTooltip("")
			tooltip:setFollowMouse(true)

			tooltip.isFixed = nil
		end

		disconnect(g_mouse, "onMouseMove", hideTooltip)
	end

	connect(g_mouse, "onMouseMove", hideTooltip)
	connect(widget, "onDestroy", hideTooltip)
	connect(widget, "onVisibilityChange", hideTooltip)
end

function UITooltip.displayTooltip(tooltip, widget)
	local tooltipWidget

	if tooltip then
		tooltipWidget, tooltip = UITooltip.getTooltipWidget(tooltip, widget)

		if tooltipWidget then
			if type(tooltip) == "string" then
				tooltipWidget:setText(tooltip)
			elseif not tooltip then
				tooltipWidget:clearText()
			end
		end
	end

	if p_currentTooltipWidget and p_currentTooltipWidget ~= tooltipWidget then
		p_currentTooltipWidget:hide()

		p_lastDisplayTicks = g_clock.ticks()
	end

	p_currentTooltipWidget = tooltipWidget

	if tooltipWidget then
		tooltipWidget:show()
		tooltipWidget:raise()
		tooltipWidget:updateTooltipPosition()

		if g_app.isMobile() and not p_touchUpCaptured then
			local hideTooltip

			function hideTooltip()
				disconnect(g_touch, "onTouchUp", hideTooltip)

				p_touchUpCaptured = nil

				UITooltip.displayTooltip()
			end

			connect(g_touch, "onTouchUp", hideTooltip)

			p_touchUpCaptured = true
		end
	end

	return tooltipWidget
end

function UITooltip.setDefaultTooltipWidget(widget)
	p_defaultTooltipWidget = widget
end

function UITooltip.getTooltipWidget(tooltip, widget)
	local tooltipWidget

	if type(tooltip) == "string" and p_defaultTooltipWidget then
		tooltipWidget = p_defaultTooltipWidget
	elseif type(tooltip) == "function" then
		local ret = tooltip(widget)

		if type(ret) == "userdata" then
			tooltipWidget = ret
		else
			tooltip = ret
			tooltipWidget = p_defaultTooltipWidget
		end
	elseif type(tooltip) == "userdata" then
		tooltipWidget = tooltip
	end

	if tooltipWidget and type(tooltipWidget) ~= "userdata" then
		lError("Invalid tooltip widget type")

		tooltipWidget = nil
	end

	if tooltipWidget and tooltipWidget:isDestroyed() then
		tooltipWidget = nil
	end

	return tooltipWidget, tooltip
end

function UITooltip:onDestroy()
	if self == p_defaultTooltipWidget then
		p_defaultTooltipWidget = nil
	end

	if self == p_currentTooltipWidget then
		p_currentTooltipWidget = nil
	end

	table.removevalue(p_tooltips, self)

	if #p_tooltips == 0 then
		disconnect(g_ui, "onHoveredWidgetChange", onGlobalHoveredWidgetChange)

		p_currentHoveredWidget = nil
	end

	self:setFollowMouse(false)
end

function UITooltip:onStyleApply(styleName, styleNode)
	UIWidget.onStyleApply(self, styleName, styleNode)

	for id, node in pairs(styleNode:children()) do
		local parsed = true

		if node:tag() == "follow-mouse-offset" then
			self:setFollowMouseOffset(node:valuePoint())
		elseif node:tag() == "follow-mouse" then
			self:setFollowMouse(node:valueBoolean())
		elseif node:tag() == "show-delay" then
			self:setShowDelay(node:valueNumber())
		else
			parsed = false
		end

		if parsed then
			node:justParsed()
		end
	end
end

function UITooltip:updateTooltipPosition(position)
	if not self:isVisible() or not self.m_followMouse and not position then
		return
	end

	local size = self:getSize()
	local mousePos = position or g_mouse.getCursorPosition()
	local pos = {
		x = mousePos.x - size.width + self.m_followMouseOffset.x,
		y = mousePos.y - size.height + self.m_followMouseOffset.y
	}

	if g_app.isMobile() then
		pos.y = pos.y - dpunittopixels(TOUCH_OFFSET_Y)
	end

	if pos.y >= self:getParent():getHeight() then
		pos.y = mousePos.y
	end

	if pos.x < 0 then
		pos.x = mousePos.x
	end

	self:setPosition(pos)
	self:bindRectToParent()
end

function UITooltip:onGeometryChange()
	self:updateTooltipPosition()
end

function UITooltip:setFollowMouse(followMouse)
	if followMouse then
		function self.onMouseMove()
			self:updateTooltipPosition()
		end

		connect(g_mouse, "onMouseMove", self.onMouseMove)
	else
		disconnect(g_mouse, "onMouseMove", self.onMouseMove)

		self.onMouseMove = nil
	end

	self.m_followMouse = followMouse

	self:updateTooltipPosition()
end

function UITooltip:setFollowMouseOffset(mouseOffset)
	self.m_followMouseOffset = mouseOffset

	self:updateTooltipPosition()
end

function UITooltip:setShowDelay(delay)
	self.m_showDelay = delay
end
