-- chunkname: @/assets/modules/uilib/uiradiogroup.klua

UIRadioGroup = newclass("UIRadioGroup")

function UIRadioGroup.create()
	local radiogroup = UIRadioGroup.internalCreate()

	radiogroup.widgets = {}
	radiogroup.selectedWidget = nil

	function radiogroup.radioOnClick(widget)
		if radiogroup:canDeselect() and radiogroup.justDeselected then
			radiogroup.justDeselected = false

			return
		end

		radiogroup:selectWidget(widget)
	end

	function radiogroup.radioOnCheckChange(widget, checked)
		if checked then
			radiogroup:selectWidget(widget)
		elseif radiogroup:getSelectedWidget() == widget then
			radiogroup:selectWidget(nil)

			radiogroup.justDeselected = true
		end
	end

	function radiogroup.radioOnSelectedChange(widget, selected)
		if selected then
			radiogroup:selectWidget(widget)
		elseif radiogroup:getSelectedWidget() == widget then
			radiogroup:selectWidget(nil)

			radiogroup.justDeselected = true
		end
	end

	return radiogroup
end

function UIRadioGroup:destroy()
	self.selectedWidget = nil

	for k, widget in pairs(self.widgets) do
		self:removeWidget(widget)
	end

	self.widgets = {}
	self.radioOnClick = nil
	self.radioOnCheckChange = nil

	disconnect_all(self)
end

function UIRadioGroup:addWidgetChildren(widget, selectFirst)
	for _, child in ipairs(widget:getChildren()) do
		self:addWidget(child)
	end
end

function UIRadioGroup:addWidget(widget)
	table.insert(self.widgets, widget)
	connect(widget, "onClick", widget, self.radioOnClick)
	connect(widget, "onCheckedChange", widget, self.radioOnCheckChange)

	if self:getSelectOnNavigation() then
		connect(widget, "onSelectedChange", widget, self.radioOnSelectedChange)
	end
end

function UIRadioGroup:removeWidget(widget)
	if self.selectedWidget == widget then
		self:selectWidget(nil, true)
	end

	disconnect(widget, "onClick", widget, self.radioOnClick)
	disconnect(widget, "onCheckedChange", widget, self.radioOnCheckChange)

	if self:getSelectOnNavigation() then
		disconnect(widget, "onSelectedChange", widget, self.radioOnSelectedChange)
	end

	table.removevalue(self.widgets, widget)
end

function UIRadioGroup:removeWidgets()
	if self.selectedWidget then
		self:selectWidget(nil, true)
	end

	for _, widget in pairs(self.widgets) do
		disconnect(widget, "onClick", widget, self.radioOnClick)
		disconnect(widget, "onCheckedChange", widget, self.radioOnCheckChange)

		if self:getSelectOnNavigation() then
			disconnect(widget, "onSelectedChange", widget, self.radioOnSelectedChange)
		end
	end

	self.widgets = {}
end

function UIRadioGroup:selectWidget(selectedWidget, force)
	if self:isDisabled() and not force or selectedWidget == self.selectedWidget then
		return
	end

	local previousSelectedWidget = self.selectedWidget

	self.selectedWidget = selectedWidget

	if previousSelectedWidget then
		previousSelectedWidget:setChecked(false)
	end

	if selectedWidget then
		selectedWidget:setChecked(true)

		if self:getSelectOnNavigation() and selectedWidget:hasSelectableNavigation() then
			selectedWidget:select()
		end
	end

	emit(self, "onSelectionChange", selectedWidget, previousSelectedWidget)
end

function UIRadioGroup:selectWidgetById(id)
	for _, widget in pairs(self.widgets) do
		if widget:getId() == id then
			self:selectWidget(widget)

			break
		end
	end
end

function UIRadioGroup:getWidgetById(id)
	for _, widget in pairs(self.widgets) do
		if widget:getId() == id then
			return widget
		end
	end

	return nil
end

function UIRadioGroup:selectWidgetByIndex(index)
	self:selectWidget(self.widgets[index])
end

function UIRadioGroup:selectFirstWidget()
	self:selectWidget(self:getFirstEnabledWidget())
end

function UIRadioGroup:selectNextWidget()
	if not self.selectedWidget then
		self:selectFirstWidget()
	else
		for i = 1, #self.widgets do
			if self.widgets[i] == self.selectedWidget then
				for j = i + 1, #self.widgets + i do
					local index = j <= #self.widgets and j or j - #self.widgets
					local widget = self.widgets[index]

					if widget and widget:isEnabled() and widget:isExplicitlyVisible() then
						self:selectWidget(widget)

						break
					end
				end

				break
			end
		end
	end
end

function UIRadioGroup:selectPreviousWidget()
	if not self.selectedWidget then
		self:selectFirstWidget()
	else
		for i = 1, #self.widgets do
			if self.widgets[i] == self.selectedWidget then
				for j = 1, #self.widgets do
					local index = i - j >= 1 and i - j or #self.widgets + 1 - j
					local widget = self.widgets[index]

					if widget and widget:isEnabled() and widget:isExplicitlyVisible() then
						self:selectWidget(widget)

						break
					end
				end

				break
			end
		end
	end
end

function UIRadioGroup:clearSelected()
	if not self.selectedWidget then
		return
	end

	local previousSelectedWidget = self.selectedWidget

	self.selectedWidget:setChecked(false)

	self.selectedWidget = nil

	emit(self, "onSelectionChange", nil, previousSelectedWidget)
end

function UIRadioGroup:getSelectedWidget()
	return self.selectedWidget
end

function UIRadioGroup:getFirstWidget()
	return self.widgets[1]
end

function UIRadioGroup:getFirstEnabledWidget()
	for i = 1, #self.widgets do
		if self.widgets[i]:isEnabled() then
			return self.widgets[i]
		end
	end

	return nil
end

function UIRadioGroup:getWidgets()
	return self.widgets
end

function UIRadioGroup:setCanDeselect(deselect)
	self.deselect = deselect
end

function UIRadioGroup:canDeselect()
	return self.deselect
end

function UIRadioGroup:setSelectOnNavigation(select)
	self.selectOnNavigation = select
end

function UIRadioGroup:getSelectOnNavigation()
	return toboolean(self.selectOnNavigation)
end

function UIRadioGroup:enable()
	self.disabled = nil
end

function UIRadioGroup:disable()
	self.disabled = true
end

function UIRadioGroup:isDisabled()
	return toboolean(self.disabled)
end
