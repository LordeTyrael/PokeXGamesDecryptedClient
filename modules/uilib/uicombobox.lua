-- chunkname: @/assets/modules/uilib/uicombobox.klua

UIComboBox = extends(UIWidget, "UIComboBox")

function UIComboBox.create()
	local combobox = UIComboBox.internalCreate()

	combobox:setFocusable(false)

	combobox.options = {}
	combobox.currentIndex = -1
	combobox.yoffset = 0
	combobox.mouseScroll = true
	combobox.defaultWidth = -1
	combobox.copyWidthWidget = nil

	return combobox
end

function UIComboBox:clearOptions()
	self.options = {}
	self.currentIndex = -1

	self:clearText()
end

function UIComboBox:getOptions()
	return self.options
end

function UIComboBox:setCurrentOption(text, userEdit)
	for i, v in ipairs(self.options) do
		if v.text == text then
			if self.currentIndex == i then
				break
			end

			self.currentIndex = i

			self:setText(v.text)
			emit(self, "onOptionChange", v.text, v.data)
			emit(self, "onDataChange", v.data)

			if userEdit then
				emit(self, "onOptionEdit", v.text, v.data)
			end

			return
		end
	end
end

function UIComboBox:setOption(text)
	self:setCurrentOption(text)
end

function UIComboBox:setData(data)
	self:setCurrentOptionByData(data)
end

function UIComboBox:selectNextOption(rotate)
	if #self.options > 1 then
		local nextIndex = self:calculateNextIndex(1, rotate)

		self:setCurrentIndex(nextIndex, false)
	end
end

function UIComboBox:selectPreviousOption(rotate)
	if #self.options > 1 then
		local nextIndex = self:calculateNextIndex(-1, rotate)

		self:setCurrentIndex(nextIndex, false)
	end
end

function UIComboBox:setCurrentOptionByData(data, userEdit)
	for i, v in ipairs(self.options) do
		if v.data == data then
			self.currentIndex = i

			self:setText(v.text)
			emit(self, "onOptionChange", v.text, v.data, v.shortcut)
			emit(self, "onDataChange", v.data)

			if userEdit then
				emit(self, "onOptionEdit", v.text, v.data, v.shortcut)
			end

			return
		end
	end
end

function UIComboBox:calculateNextIndex(increment, rotate)
	local optionsAmount = #self.options
	local currentIndex = self.currentIndex
	local newIndex = currentIndex

	repeat
		newIndex = newIndex + increment

		if (optionsAmount < newIndex or newIndex < 1) and not rotate then
			return currentIndex
		end

		newIndex = (newIndex - 1) % optionsAmount + 1
	until not self.options[newIndex].hidden or newIndex == currentIndex

	return newIndex
end

function UIComboBox:setCurrentIndex(index, userEdit)
	if index >= 1 and index <= #self.options then
		local v = self.options[index]

		self.currentIndex = index

		self:setText(v.text)
		emit(self, "onOptionChange", v.text, v.data, v.shortcut)
		emit(self, "onDataChange", v.data)

		if userEdit then
			emit(self, "onOptionEdit", v.text, v.data, v.shortcut)
		end
	end
end

function UIComboBox:getCurrentOption()
	return self.options[self.currentIndex]
end

function UIComboBox:getCurrentIndex()
	return self.currentIndex
end

function UIComboBox:getOption(option)
	if not option then
		return self:getCurrentOption()
	else
		return self.options[option]
	end
end

function UIComboBox:addOption(text, data, shortcut, hidden)
	for i = 1, #self.options + 1 do
		if not self.options[i] or self:getSortOrder() == SortOrder.Ascending and text < self.options[i].text or self:getSortOrder() == SortOrder.Descending and text > self.options[i].text then
			table.insert(self.options, i, {
				text = text,
				data = data,
				shortcut = shortcut,
				hidden = hidden
			})

			if i == 1 then
				self:setCurrentIndex(i)
			end

			return i
		end
	end
end

function UIComboBox:removeOption(text, userEdit)
	for i, v in ipairs(self.options) do
		if v.text == text then
			table.remove(self.options, i)

			if self.currentIndex == i then
				self:setCurrentIndex(1, userEdit)
			elseif i < self.currentIndex then
				self.currentIndex = self.currentIndex - 1
			end

			return
		end
	end
end

function UIComboBox:removeOptionByData(data, userEdit)
	for i, v in ipairs(self.options) do
		if v.data == data then
			table.remove(self.options, i)

			if self.currentIndex == i then
				self:setCurrentIndex(1, userEdit)
			elseif i < self.currentIndex then
				self.currentIndex = self.currentIndex - 1
			end

			return
		end
	end
end

function UIComboBox:setParentMenu(parentMenu)
	self.parentMenu = parentMenu
end

local function onShowComboBox(self, mousePos, mouseButton)
	if mouseButton ~= MouseButton.Left then
		return
	end

	local menu = self:getStyler():createWidget(self:getStyleName() .. "PopupMenu")

	menu:setId(self:getId() .. "PopupMenu")

	local visibilityChangeCb

	function visibilityChangeCb(self, visible)
		if not visible then
			disconnect(self, "onVisibilityChange", visibilityChangeCb)
			menu:undisplay(true)
		end
	end

	connect(self, "onVisibilityChange", visibilityChangeCb)

	local function destroyCb()
		if not menu:isDestroyed() then
			menu:undisplay()
		end
	end

	connect(self, "onDestroy", destroyCb)
	connect(menu, "onDestroy", function()
		disconnect(self, "onDestroy", destroyCb)
		disconnect(self, "onVisibilityChange", visibilityChangeCb)
		emit(self, "onDestroyComboBoxMenu", menu)
		self:setOn(false)
	end)

	for i, v in ipairs(self.options) do
		if not v.hidden then
			menu:addOption(v.text, function()
				self:setCurrentOption(v.text, true)
			end, v.shortcut)
		end
	end

	local copyWidthWidget = self.copyWidthWidget

	if copyWidthWidget then
		menu:setWidth(copyWidthWidget:getWidth())
		menu:display({
			x = copyWidthWidget:getX(),
			y = copyWidthWidget:getY() + self:getHeight() + self.yoffset
		}, self.parentMenu)
	else
		local defaultWidth = self.defaultWidth

		if defaultWidth ~= -1 then
			menu:setWidth(defaultWidth)
		else
			menu:setWidth(self:getWidth())
		end

		menu:display({
			x = self:getX(),
			y = self:getY() + self:getHeight() + self.yoffset
		}, self.parentMenu)
	end

	emit(self, "onDisplayComboBoxMenu", menu)
	self:setOn(true)
end

function UIComboBox:onMouseDown(mousePos, mouseButton)
	if not g_app.isMobile() then
		onShowComboBox(self, mousePos, mouseButton)
	end

	return true
end

function UIComboBox:onClick(mousePos, mouseButton)
	if g_app.isMobile() then
		onShowComboBox(self, mousePos, mouseButton)

		return true
	end
end

function UIComboBox:onNavigationConfirm()
	onShowComboBox(self, nil, MouseButton.Left)

	return true
end

function UIComboBox:onParentNavigationConfirm()
	onShowComboBox(self, nil, MouseButton.Left)

	return false
end

function UIComboBox:onMousePressMove(mousePos, button, mouseMoved)
	return false
end

function UIComboBox:onMouseWheel(mousePos, direction)
	if not self.mouseScroll then
		return false
	end

	if direction == MouseWheelDirection.Up and self.currentIndex > 1 then
		local nextIndex = self:calculateNextIndex(-1, false)

		self:setCurrentIndex(nextIndex, true)
	elseif direction == MouseWheelDirection.Down and self.currentIndex < #self.options then
		local nextIndex = self:calculateNextIndex(1, false)

		self:setCurrentIndex(nextIndex, true)
	end

	return true
end

function UIComboBox:onStyleApply(styleName, styleNode)
	UIWidget.onStyleApply(self, styleName, styleNode)

	for id, node in pairs(styleNode:children()) do
		local parsed = true

		if node:tag() == "mouse-scroll" then
			self.mouseScroll = node:valueBoolean()
		elseif node:tag() == "options" then
			for cId, cNode in pairs(node:children()) do
				local tag = cNode:tag()

				cNode:justParsed()

				if tag and tag ~= "" then
					self:addOption(cNode:valueString(), tag)
				else
					self:addOption(cNode:valueString())
				end
			end
		elseif node:tag() == "y-offset" then
			self.yoffset = node:valueInteger()
		elseif node:tag() == "data" then
			for cId, cNode in pairs(node:children()) do
				local option = self.options[cId]

				if option then
					option.data = cNode:valueString()
				end
			end
		elseif node:tag() == "default-width" then
			self.defaultWidth = node:valueInteger()
		elseif node:tag() == "copy-width-from" then
			local parentId = node:valueString()
			local guarder = self:createOrGetGuarder()

			guarder:addEvent(function()
				local parent = self:getParent()

				if parent then
					if parentId ~= "parent" then
						self:copyWidthFromWidget(parent:getChildById(parentId))
					else
						self:copyWidthFromWidget(parent)
					end
				end
			end)
		else
			parsed = false
		end

		if parsed then
			node:justParsed()
		end
	end
end

function UIComboBox:setMouseScroll(scroll)
	self.mouseScroll = scroll
end

function UIComboBox:canMouseScroll()
	return self.mouseScroll
end

function UIComboBox:setSortOrder(sortOrder)
	UIWidget.setSortOrder(self, sortOrder)

	local f

	if sortOrder == SortOrder.Ascending then
		function f(a, b)
			return a.text < b.text
		end
	else
		function f(a, b)
			return a.text > b.text
		end
	end

	if f then
		table.sort(self.options, f)
	end
end

function UIComboBox:getOptionTextByData(data)
	for i, v in ipairs(self.options) do
		if v.data == data then
			return v.text
		end
	end

	return false
end

function UIComboBox:setDefaultWidth(value)
	self.defaultWidth = value
end

function UIComboBox:copyWidthFromWidget(widget)
	self.copyWidthWidget = widget
end
