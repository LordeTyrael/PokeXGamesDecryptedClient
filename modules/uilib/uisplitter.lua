-- chunkname: @/assets/modules/uilib/uisplitter.klua

UISplitter = extends(UIWidget, "UISplitter")

function UISplitter.create()
	local splitter = UISplitter.internalCreate()

	splitter:setFocusable(false)
	splitter:setMousePressMoveTrack(true)

	splitter.relativeMargin = "bottom"

	return splitter
end

function UISplitter:onHoverChange(hovered)
	local margin = self.vertical and self:getMarginBottom() or self:getMarginRight()

	if hovered and (self:canUpdateMargin(margin + 1) ~= margin or self:canUpdateMargin(margin - 1) ~= margin) then
		if g_mouse.isCursorChanged() or g_mouse.isPressed() then
			return
		end

		if self:getWidth() > self:getHeight() then
			self.vertical = true
			self.cursortype = "vertical"
		else
			self.vertical = false
			self.cursortype = "horizontal"
		end

		self.hovering = true

		g_mouse.pushCursor(self.cursortype)

		if not self:isPressed() then
			self:setOn(true)
		end
	elseif not self:isPressed() and self.hovering then
		g_mouse.popCursor(self.cursortype)
		self:setOn(false)

		self.hovering = false
	end
end

function UISplitter:onMousePressMove(mousePos, mouseButton, mouseMoved)
	if self:isPressed() then
		if self.vertical then
			local delta = mousePos.y - self:getY() - self:getHeight() / 2
			local newMargin = self:canUpdateMargin(self:getMarginBottom() - delta)
			local currentMargin = self:getMarginBottom()

			if newMargin ~= currentMargin then
				self.newMargin = newMargin

				if not self.event or self.event:isExecuted() then
					local guarder = self:createOrGetGuarder()

					self.event = guarder:addEvent(function()
						self:setMarginBottom(self.newMargin)
					end)
				end
			end
		else
			local delta = mousePos.x - self:getX() - self:getWidth() / 2
			local newMargin = self:canUpdateMargin(self:getMarginRight() - delta)
			local currentMargin = self:getMarginRight()

			if newMargin ~= currentMargin then
				self.newMargin = newMargin

				if not self.event or self.event:isExecuted() then
					local guarder = self:createOrGetGuarder()

					self.event = guarder:addEvent(function()
						self:setMarginRight(self.newMargin)
					end)
				end
			end
		end

		return true
	end
end

function UISplitter:onMouseUp(mousePos, mouseButton)
	if not self:isHovered() then
		g_mouse.popCursor(self.cursortype)
		self:setOn(false)

		self.hovering = false
	end
end

function UISplitter:onStyleApply(styleName, styleNode)
	UIWidget.onStyleApply(self, styleName, styleNode)

	for id, node in pairs(styleNode:children()) do
		local parsed = true

		if node:tag() == "relative-margin" then
			self.relativeMargin = node:valueString()
		else
			parsed = false
		end

		if parsed then
			node:justParsed()
		end
	end
end

function UISplitter:canUpdateMargin(newMargin)
	return newMargin
end
