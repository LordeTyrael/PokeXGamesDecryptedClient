-- chunkname: @/assets/modules/uilib/uibutton.klua

UIButton = extends(UIWidget, "UIButton")

function UIButton.create()
	local button = UIButton.internalCreate()

	button.mouseButton = MouseButton.Left

	button:setFocusable(false)

	return button
end

function UIButton:onClick(pos, button)
	if not self.mouseButton then
		return
	end

	if type(self.mouseButton) == "table" then
		return not table.contains(self.mouseButton, button)
	end

	return button ~= self.mouseButton
end

function UIButton:onMouseUp(pos, button)
	return self:isPressed(button)
end

function UIButton:setMouseButton(mouseButton)
	self.mouseButton = mouseButton
end
