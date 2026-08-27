-- chunkname: @/assets/modules/uilib/uicombinedresizeborder.klua

UICombinedResizeBorder = extends(UIWidget, "UICombinedResizeBorder")

function UICombinedResizeBorder.create()
	local resizeborder = UICombinedResizeBorder.internalCreate()

	resizeborder:setFocusable(false)
	resizeborder:setMousePressMoveTrack(true)

	return resizeborder
end

function UICombinedResizeBorder:setBoundVerticalBorder(widget)
	if type(widget) == "string" then
		widget = self:getSiblingWidget(widget)
	end

	self.verticalWidget = widget
end

function UICombinedResizeBorder:setBoundHorizontalBorder(widget)
	if type(widget) == "string" then
		widget = self:getSiblingWidget(widget)
	end

	self.horizontalWidget = widget
end

function UICombinedResizeBorder:onDestroy()
	if self.hovering then
		g_mouse.popCursor(self:getEdgeCursor())
	end
end

function UICombinedResizeBorder:onHoverChange(hovered)
	if hovered and self:isEnabled() then
		if g_mouse.isCursorChanged() or g_mouse.isPressed() then
			return
		end

		g_mouse.pushCursor(self:getEdgeCursor())

		self.hovering = true

		if not self:isPressed() then
			self.horizontalWidget:setOn(true)
			self.verticalWidget:setOn(true)
		end
	elseif not self:isPressed() and self.hovering then
		g_mouse.popCursor(self:getEdgeCursor())
		self.horizontalWidget:setOn(false)
		self.verticalWidget:setOn(false)

		self.hovering = false
	end
end

function UICombinedResizeBorder:onMousePressMove(mousePos, mouseButton, mouseMoved)
	local moved

	if self.horizontalWidget and self.horizontalWidget:applyMouseMove(mousePos) then
		moved = true
	end

	if self.verticalWidget and self.verticalWidget:applyMouseMove(mousePos) then
		moved = true
	end

	return moved
end

function UICombinedResizeBorder:onMouseUp(mousePos, mouseButton)
	if not self:isHovered() then
		g_mouse.popCursor(self:getEdgeCursor())
		self.horizontalWidget:setOn(false)
		self.verticalWidget:setOn(false)

		self.hovering = false
	end
end

function UICombinedResizeBorder:onStyleApply(styleName, styleNode)
	UIWidget.onStyleApply(self, styleName, styleNode)

	for id, node in pairs(styleNode:children()) do
		local parsed = true

		if node:tag() == "bound-vertical-border" then
			self:setBoundVerticalBorder(node:valueString())
		elseif node:tag() == "bound-horizontal-border" then
			self:setBoundHorizontalBorder(node:valueString())
		else
			parsed = false
		end

		if parsed then
			node:justParsed()
		end
	end
end

function UICombinedResizeBorder:getEdgeCursor()
	local left = self.horizontalWidget and self.horizontalWidget.left
	local top = self.verticalWidget and self.verticalWidget.top

	if left and not top or not left and top then
		return "sizenesw"
	else
		return "sizenwse"
	end
end
