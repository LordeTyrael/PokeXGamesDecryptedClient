-- chunkname: @/assets/modules/uilib/uipopupscrollmenu.klua

UIPopupScrollMenu = extends(UIWidget, "UIPopupScrollMenu")

local currentMenu

function UIPopupScrollMenu.create()
	local menu = UIPopupScrollMenu.internalCreate()

	menu:setFreePosition(true)

	return menu
end

function UIPopupScrollMenu:onStyleApply(styleName, styleNode)
	UIWidget.onStyleApply(self, styleName, styleNode)

	for id, node in pairs(styleNode:children()) do
		local parsed = true

		if node:tag() == "scroll-area" then
			local guarder = self:createOrGetGuarder()

			guarder:addEvent(function()
				self:setScrollArea(self:getChildById(node:valueString()))
			end)
		else
			parsed = false
		end

		if parsed then
			node:justParsed()
		end
	end
end

function UIPopupScrollMenu:setScrollArea(scrollArea)
	self.scrollArea = scrollArea
end

function UIPopupScrollMenu:display(pos, parentMenu, dontGrabKeyboard)
	if not self.scrollArea then
		local guarder = self:createOrGetGuarder()

		guarder:addEvent(function()
			if not self.scrollArea then
				lWarning("UIPopupScrollMenu %s did not have scrollArea even after waiting, aborting display", self:getId())
			else
				self:display(pos, parentMenu, dontGrabKeyboard)
			end
		end)

		return
	end

	if self.scrollArea:getChildCount() == 0 then
		self:destroy()

		return
	end

	if g_ui.isMouseGrabbed() and parentMenu ~= currentMenu then
		self:destroy()

		return
	end

	if currentMenu and parentMenu ~= currentMenu then
		currentMenu:undisplay(true)
	end

	if pos == nil then
		pos = g_mouse.getCursorPosition()
	end

	if g_app.isMobile() then
		pos.y = pos.y - dpunittopixels(TOUCH_OFFSET_Y)
	end

	if not self:getParent() then
		g_rootWidget:addChild(self)
	end

	self:setVisible(true)
	self:setOpacity(255)
	self:raise()
	self:setPosition(pos)
	self:grabMouse()

	self.parentMenu = parentMenu

	if not dontGrabKeyboard then
		self:grabKeyboard()
	end

	currentMenu = self

	connect(currentMenu, "onEscape", function()
		local guarder = self:createOrGetGuarder()

		guarder:addEvent(function()
			currentMenu:undisplay(true)
		end)

		return true
	end)
end

function UIPopupScrollMenu:onGeometryChange(oldRect, newRect)
	if g_app.isMobile() and oldRect.height ~= newRect.height then
		local delta = oldRect.height - newRect.height

		self:move(self:getX(), self:getY() + delta)
	end

	self:bindRectToParent()
end

function UIPopupScrollMenu:addOption(optionName, optionCallback, shortcut, data)
	if not self.scrollArea then
		local guarder = self:createOrGetGuarder()

		guarder:addEvent(function()
			if not self.scrollArea then
				lWarning("UIPopupScrollMenu %s did not have scrollArea even after waiting, aborting option %s", self:getId(), optionName)
			else
				self:addOption(optionName, optionCallback, shortcut, data)
			end
		end)

		return
	end

	local style = type(data) == "table" and "RightButton" or "Button"
	local styler = self:getStyler()
	local optionWidget = self:getStyler():createWidget(self:getStyleName() .. style, self.scrollArea)

	optionWidget:setText(optionName)

	if optionCallback and type(data) ~= "table" then
		connect(optionWidget, "onClick", function(self)
			self:getParent():getParent():undisplay(true)
			optionCallback()
		end)
	end

	local width = optionWidget:getMarginRect().width + self:getPaddingLeft() + self:getPaddingRight()

	if shortcut then
		local shortcutLabel = styler:createWidget(self:getStyleName() .. "ShortcutLabel", optionWidget)
		local resize = true

		if type(shortcut) == "table" then
			resize = toboolean(shortcut.resizable)

			if shortcut.color then
				shortcutLabel:setColor(shortcut.color)
			end

			if shortcut.icon then
				shortcutLabel:setIconSource(shortcut.icon)
			end

			shortcutLabel:setText(shortcut.text)
		else
			shortcutLabel:setText(shortcut)
		end

		if resize then
			width = width + shortcutLabel:getMarginRect().width
		end
	end

	local function hoverCallback(widget, hover)
		if hover then
			local parentMenu = widget:getParent()

			if parentMenu.subMenu then
				parentMenu.subMenu:undisplay()

				parentMenu.subMenu = nil
			end
		end
	end

	if type(data) == "function" then
		optionWidget:setChecked(data())
	elseif type(data) == "boolean" then
		optionWidget:setChecked(data)
	elseif type(data) == "table" then
		function hoverCallback(widget, hover)
			if hover then
				local parentMenu = widget:getParent()
				local subMenu = styler:createWidget(parentMenu:getStyleName())

				for k, v in pairs(data) do
					if not v[1] then
						subMenu:addSeparator()
					else
						subMenu:addOption(unpack(v, 1, table.maxn(v)))
					end
				end

				local rect = widget:getRect()
				local pos = {
					x = rect.x + rect.width,
					y = rect.y - 1
				}

				if parentMenu.subMenu then
					parentMenu.subMenu:undisplay()
				end

				connect(subMenu, "onDestroy", function(widget)
					parentMenu.subMenu = nil
				end)

				subMenu.parentOptionWidget = widget
				parentMenu.subMenu = subMenu

				subMenu:display(pos, parentMenu)
			end
		end
	end

	connect(optionWidget, "onHoverChange", hoverCallback)
	self:setWidth(math.max(self:getWidth(), width))

	return optionWidget
end

function UIPopupScrollMenu:addSeparator()
	if not self.scrollArea then
		local guarder = self:createOrGetGuarder()

		guarder:addEvent(function()
			if not self.scrollArea then
				lWarning("UIPopupScrollMenu %s did not have scrollArea even after waiting, aborting separator", self:getId())
			else
				self:addSeparator()
			end
		end)

		return
	end

	local lastChild = self.scrollArea:getLastChild()

	if not lastChild or lastChild:getId() == "separator" then
		return
	end

	local separator = self:getStyler():createWidget(self:getStyleName() .. "Separator", self.scrollArea)

	separator:setId("separator")
end

function UIPopupScrollMenu:getOptionsCount()
	return self.scrollArea and self.scrollArea:getChildCount() or 0
end

function UIPopupScrollMenu:onDestroy()
	if self.subMenu then
		self.subMenu.parentMenu = nil

		self.subMenu:destroy()
	end

	if currentMenu == self then
		currentMenu = self.parentMenu
	end

	self:ungrabMouse()

	if self.parentMenu then
		self.parentMenu.subMenu = nil

		self.parentMenu:grabMouse()
	end
end

function UIPopupScrollMenu:undisplay(parentsToo)
	local widget = self

	if parentsToo then
		while widget.parentMenu do
			widget = widget.parentMenu
		end
	end

	widget:destroy()
end

function UIPopupScrollMenu:onMouseDown(mousePos, mouseButton)
	if not self:containsPoint(mousePos) and (not self.parentOptionWidget or not self.parentOptionWidget:containsPoint(mousePos)) then
		self:destroy()
	end

	return true
end

function UIPopupScrollMenu:onKeyPress(keyCode, keyboardModifiers)
	if keyCode == Key.Escape or keyCode == Key.ControllerButtonB then
		self:undisplay(true)

		return true
	end

	return false
end

local function onRootGeometryUpdate()
	if currentMenu then
		currentMenu:undisplay(true)
	end
end

connect(g_rootWidget, "onGeometryChange", onRootGeometryUpdate)
