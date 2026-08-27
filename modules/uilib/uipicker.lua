-- chunkname: @/assets/modules/uilib/uipicker.klua

UIPicker = extends(UIWidget, "UIPicker")

function UIPicker.create()
	local picker = UIPicker.internalCreate()

	picker.options = {}
	picker.currentIndex = -1
	picker.mouseScroll = true

	local guarder = picker:createOrGetGuarder()

	guarder:addEvent(function()
		picker:setupButtons()
	end)

	return picker
end

function UIPicker:setupButtons()
	local previousStyleName = self:getStyleName() .. "PreviousButton"

	if not self:getStyler():getElement(previousStyleName) then
		previousStyleName = "HorizontalPickerPreviousButton"
	end

	local nextStyleName = self:getStyleName() .. "NextButton"

	if not self:getStyler():getElement(nextStyleName) then
		nextStyleName = "HorizontalPickerNextButton"
	end

	local currentIndex = self.currentIndex or 1
	local previousButton = self:getStyler():createWidget(previousStyleName, self)

	previousButton:setId(self:getId() .. "PreviousButton")
	previousButton:setEnabled(currentIndex > 1)
	connect(previousButton, "onClick", function()
		self:selectPreviousOption()
	end)

	self.previousButton = previousButton

	local nextButton = self:getStyler():createWidget(nextStyleName, self)

	nextButton:setId(self:getId() .. "NextButton")
	nextButton:setEnabled(currentIndex ~= #self.options)
	connect(nextButton, "onClick", function()
		self:selectNextOption()
	end)

	self.nextButton = nextButton
end

function UIPicker:clearOptions()
	self.options = {}
	self.currentIndex = -1

	self:clearText()
end

function UIPicker:getOptions()
	return self.options
end

function UIPicker:setCurrentOption(text, userEdit)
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

function UIPicker:setOption(text)
	self:setCurrentOption(text)
end

function UIPicker:setData(data)
	self:setCurrentOptionByData(data)
end

function UIPicker:selectNextOption(rotate)
	if #self.options > 1 then
		if rotate and self.currentIndex == #self.options then
			self:setCurrentIndex(1, true)

			return
		end

		self:setCurrentIndex(self.currentIndex + 1, true)
	end
end

function UIPicker:selectPreviousOption(rotate)
	if #self.options > 1 then
		if rotate and self.currentIndex == 1 then
			self:setCurrentIndex(#self.options, true)

			return
		end

		self:setCurrentIndex(self.currentIndex - 1, true)
	end
end

function UIPicker:setCurrentOptionByData(data, userEdit)
	for i, v in ipairs(self.options) do
		if v.data == data then
			self:setCurrentIndex(i, userEdit)

			return
		end
	end
end

function UIPicker:setCurrentIndex(index, userEdit)
	if index >= 1 and index <= #self.options then
		local v = self.options[index]

		self.currentIndex = index

		self:setText(v.text)
		emit(self, "onOptionChange", v.text, v.data, v.shortcut)
		emit(self, "onDataChange", v.data)

		if userEdit then
			emit(self, "onOptionEdit", v.text, v.data, v.shortcut)
		end

		if self.previousButton then
			self.previousButton:setEnabled(index > 1)
		end

		if self.nextButton then
			self.nextButton:setEnabled(index ~= #self.options)
		end
	end
end

function UIPicker:getCurrentOption()
	return self.options[self.currentIndex]
end

function UIPicker:getCurrentIndex()
	return self.currentIndex
end

function UIPicker:getOption(option)
	if not option then
		return self:getCurrentOption()
	else
		return self.options[option]
	end
end

function UIPicker:addOption(text, data, shortcut)
	for i = 1, #self.options + 1 do
		if not self.options[i] then
			table.insert(self.options, i, {
				text = text,
				data = data,
				shortcut = shortcut
			})

			if i == 1 then
				self:setCurrentIndex(i)
			end

			return i
		end
	end
end

function UIPicker:removeOption(text, userEdit)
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

function UIPicker:removeOptionByData(data, userEdit)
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

function UIPicker:onNavigationConfirm()
	if not self:isFocused() then
		self:focus()
	else
		self:unfocus()
	end

	return true
end

function UIPicker:onMouseWheel(mousePos, direction)
	if not self.mouseScroll then
		return false
	end

	if direction == MouseWheelDirection.Up then
		self:selectNextOption()
	elseif direction == MouseWheelDirection.Down then
		self:selectPreviousOption()
	end

	return true
end

function UIPicker:onStyleApply(styleName, styleNode)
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
					if tonumber(tag) then
						tag = tonumber(tag)
					end

					self:addOption(cNode:valueString(), tag)
				else
					self:addOption(cNode:valueString())
				end
			end
		elseif node:tag() == "data" then
			for cId, cNode in pairs(node:children()) do
				local option = self.options[cId]

				if option then
					option.data = cNode:valueString()
				end
			end
		else
			parsed = false
		end

		if parsed then
			node:justParsed()
		end
	end
end

function UIPicker:setMouseScroll(scroll)
	self.mouseScroll = scroll
end

function UIPicker:canMouseScroll()
	return self.mouseScroll
end

function UIPicker:setSortOrder(sortOrder)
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

function UIPicker:getOptionTextByData(data)
	for i, v in ipairs(self.options) do
		if v.data == data then
			return v.text
		end
	end

	return false
end

function UIPicker:onParentSelectLeft()
	self:selectPreviousOption()

	return true
end

function UIPicker:onParentSelectRight()
	self:selectNextOption()

	return true
end
