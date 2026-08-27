-- chunkname: @/assets/modules/uilib/uipopupmenu.klua

UIPopupMenu = extends(UIWidget, "UIPopupMenu")

local currentMenu

function UIPopupMenu.create()
	local menu = UIPopupMenu.internalCreate()

	menu:setFreePosition(true)

	local layout = UIVerticalLayout.create(menu)

	layout:setFitChildren(true)
	menu:setLayout(layout)

	return menu
end

function UIPopupMenu:display(pos, parentMenu, dontGrabKeyboard, dontGrabMouse)
	if self:getChildCount() == 0 then
		self:destroy()

		return
	end

	if g_ui.isMouseGrabbed() and parentMenu ~= currentMenu then
		self:destroy()

		return
	end

	if currentMenu and not currentMenu:isDestroyed() and parentMenu ~= currentMenu then
		currentMenu:undisplay(true)
	end

	if pos == nil then
		pos = g_mouse.getCursorPosition()
	end

	if not self:getParent() then
		g_rootWidget:addChild(self)
	end

	self:setVisible(true)
	self:setOpacity(255)
	self:raise()

	if g_app.isMobile() then
		pos.y = pos.y - dpunittopixels(TOUCH_OFFSET_Y)
	end

	self:setPosition(pos)

	self.parentMenu = parentMenu

	if not dontGrabMouse then
		self:grabMouse()
	end

	self.grabbedKeyboard = not dontGrabKeyboard

	if self.grabbedKeyboard then
		self:grabKeyboard()
	end

	currentMenu = self

	connect(currentMenu, "onEscape", function()
		local guarder = self:createOrGetGuarder()

		guarder:addEvent(function()
			currentMenu:undisplay(false)
		end)

		return true
	end)

	for child in ivalues(self:getChildren()) do
		if child:hasSelectableNavigation() and child:isEnabled() then
			child:select()

			break
		end
	end

	emit(self, "onDisplay")
end

function UIPopupMenu:onGeometryChange(oldRect, newRect)
	if g_app.isMobile() and oldRect.height ~= newRect.height then
		local delta = oldRect.height - newRect.height

		self:move(self:getX(), self:getY() + delta)
	end

	self:bindRectToParent()
end

function UIPopupMenu:addOption(optionName, optionCallback, shortcut, data)
	local style = type(data) == "table" and "RightButton" or "Button"
	local styler = self:getStyler()
	local optionWidget = styler:createWidget(self:getStyleName() .. style, self)

	optionWidget:setText(optionName)

	if optionCallback and type(data) ~= "table" then
		connect(optionWidget, "onNavigationConfirm", function(self)
			self:getParent():undisplay(false)
			optionCallback()
		end)
		connect(optionWidget, "onClick", function(self)
			self:getParent():undisplay(false)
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

		connect(optionWidget, "onNavigationConfirm", function(widget)
			hoverCallback(widget, true)

			return true
		end)
	end

	if g_app.isMobile() then
		connect(optionWidget, "onTouchDown", hoverCallback)
	else
		connect(optionWidget, "onHoverChange", hoverCallback)
	end

	self:setWidth(math.max(self:getWidth(), width))

	return optionWidget
end

function UIPopupMenu:addSeparator()
	local lastChild = self:getLastChild()

	if not lastChild or lastChild:getId() == "separator" then
		return
	end

	local separator = self:getStyler():createWidget(self:getStyleName() .. "Separator", self)

	separator:setId("separator")
end

function UIPopupMenu:getOptionsCount()
	return self:getChildCount()
end

function UIPopupMenu:onDestroy()
	emit(self, "onDestroyPopupMenu")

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

		if self.parentMenu.grabbedKeyboard then
			self.parentMenu:grabKeyboard()
		end
	end
end

function UIPopupMenu:undisplay(parentsToo)
	local widget = self

	if parentsToo then
		while widget.parentMenu do
			widget = widget.parentMenu
		end
	end

	widget:destroy()
end

function UIPopupMenu:onMouseDown(mousePos, mouseButton)
	if not self:containsPoint(mousePos) and (not self.parentOptionWidget or not self.parentOptionWidget:containsPoint(mousePos)) then
		self:undisplay(false)
	end

	return true
end

function UIPopupMenu:onKeyPress(keyCode, keyboardModifiers)
	if keyCode == Key.Escape or keyCode == Key.ControllerButtonB then
		self:undisplay(false)

		return true
	end

	return false
end

function UIPopupMenu:onNavigationConfirm()
	self:undisplay(false)

	local parent = self.parentMenu

	if parent and parent:hasSelectableNavigation() then
		parent:select()
	end
end

local function onRootGeometryUpdate()
	if currentMenu then
		currentMenu:undisplay(false)
	end
end

connect(g_rootWidget, "onGeometryChange", onRootGeometryUpdate)
