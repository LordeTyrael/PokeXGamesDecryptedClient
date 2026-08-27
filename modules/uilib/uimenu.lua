-- chunkname: @/assets/modules/uilib/uimenu.klua

UIMenu = extends(UIWidget, "UIMenu")

function UIMenu.create()
	local menu = UIMenu.internalCreate()

	return menu
end

function UIMenu:addOption(text, data, popupMenuStyle)
	popupMenuStyle = popupMenuStyle or "Popup" .. self:getStyleName()

	local optionWidget = self:getStyler():createWidget(self:getStyleName() .. "Button", self)

	optionWidget:setText(text)

	local function clickCallback(widget)
		local popupMenu = self:getStyler():createWidget(popupMenuStyle)

		for i = 1, #data do
			if not data[i][1] then
				popupMenu:addSeparator()
			else
				popupMenu:addOption(data[i][1], data[i][2], data[i][3], data[i][4])
			end
		end

		local rect = widget:getRect()
		local pos = {
			x = rect.x,
			y = rect.y + rect.height - 1
		}

		popupMenu:display(pos)
		widget:setChecked(true)

		self.currentChecked = widget
		self.currentPopup = popupMenu

		local function destroyCallback(widget)
			optionWidget:setChecked(false)

			self.currentChecked = nil
			self.currentPopup = nil
		end

		connect(popupMenu, "onDestroy", destroyCallback)
	end

	connect(optionWidget, "onClick", clickCallback)

	local function hoverCallback(widget, hover)
		if hover and self.currentChecked and self.currentChecked ~= widget then
			self.currentPopup:undisplay()
			emit(widget, "onClick", nil, MouseButton.Left)
		end
	end

	connect(optionWidget, "onHoverChange", hoverCallback)
end
