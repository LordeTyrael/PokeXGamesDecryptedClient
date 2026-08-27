-- chunkname: @/assets/modules/uilib/uitreeitem.klua

UITreeItem = extends(UIWidget, "UITreeItem")

function UITreeItem.create()
	local widget = UITreeItem.internalCreate()

	widget.rows = {}
	widget.expandable = false
	widget.editable = false
	widget.tree = nil
	widget.buttons = {}

	return widget
end

function UITreeItem:onClick(mousePos, button)
	if button == MouseButton.Left then
		if self:hasCustomState("expandable") then
			self:setChecked(not self:isChecked())
		elseif self.editable and button == MouseButton.Left then
			self.tree:beginEdit(self)

			return true
		end
	elseif button == MouseButton.Right and self.rightClickCallback then
		self.rightClickCallback()
	end
end

function UITreeItem:onCheckedChange(checked)
	if checked then
		self:internalExpand()
	else
		self:internalContract()
	end
end

function UITreeItem:addRow(...)
	if self.expandable then
		if #self.rows == 0 then
			self:setCustomState("expandable", true)
		end

		local row = self.tree:getItemRow(self) + self:getSize() + 1
		local items = self.tree:insertRow(row, ...)

		items[1]:increaseOffset(self, 8)
		table.insert(self.rows, items)

		if not self:isChecked() then
			self.tree:setRowHeight(row, 0)
			self:setRowVisible(#self.rows, false)
		end

		return items
	end
end

function UITreeItem:removeRow(row, selfRow)
	selfRow = selfRow or self.tree:getItemRow(self)

	self.rows[row][1]:removeRows()
	table.remove(self.rows, row)

	row = row + selfRow + self:getSize(row - 1) - #self.rows

	self.tree:removeRow(row)
end

function UITreeItem:removeRows()
	local selfRow = self.tree:getItemRow(self)

	for i = #self.rows, 1, -1 do
		self:removeRow(i, selfRow)
	end

	self:setCustomState("expandable", false)
end

function UITreeItem:expand()
	if self.expandable then
		self:setChecked(true)
	end
end

function UITreeItem:contract()
	if self.expandable then
		self:setChecked(false)
	end
end

function UITreeItem:internalExpand()
	if not self:isChecked() then
		return
	end

	for i = 1, #self.rows do
		self.rows[i][1]:internalExpand()
	end

	local row = self.tree:getItemRow(self)

	for i = 1, #self.rows do
		self.tree:setRowHeight(row + i, -1)
		self:setRowVisible(i, true)

		row = row + self.rows[i][1]:getSize()
	end
end

function UITreeItem:internalContract()
	for i = 1, #self.rows do
		self.rows[i][1]:internalContract()
	end

	local row = self.tree:getItemRow(self)

	for i = 1, #self.rows do
		self.tree:setRowHeight(row + i, 0)
		self:setRowVisible(i, false)

		row = row + self.rows[i][1]:getSize()
	end
end

function UITreeItem:setTree(tree)
	self.tree = tree
end

function UITreeItem:setExpandable(expandable)
	if self.expandable == expandable then
		return
	end

	self.expandable = expandable

	if expandable then
		self:setEditable(false)
	end

	if #self.rows > 0 and expandable and not self:hasCustomState("expandable") then
		self:setCustomState("expandable", true)
	end
end

function UITreeItem:setEditable(editable)
	if self.editable == editable then
		return
	end

	self.editable = editable

	if editable then
		self:setExpandable(false)
	end
end

function UITreeItem:setRowVisible(row, visible)
	local items = self.rows[row]

	for i = 1, #items do
		items[i]:setVisible(visible)
	end
end

function UITreeItem:setRightClickCallback(callback)
	self.rightClickCallback = callback
end

function UITreeItem:getSize(max)
	max = max or #self.rows

	local size = #self.rows

	for i = 1, math.min(#self.rows, max) do
		size = size + self.rows[i][1]:getSize()
	end

	return size
end

function UITreeItem:getExpandedChildren()
	local r = {}

	for i = 1, #self.rows do
		table.insert(r, self.rows[i][1]:isExpanded())
	end

	return r
end

function UITreeItem:isExpanded()
	return self:isChecked()
end

function UITreeItem:increaseOffset(parent, x)
	if parent then
		local iconOffset = parent:getIconOffset()

		self:setIconOffset({
			x = iconOffset.x + x,
			y = iconOffset.y
		})

		local textOffset = parent:getTextOffset()

		self:setTextOffset({
			x = textOffset.x + x,
			y = textOffset.y
		})
	end
end

function UITreeItem:setInvisible(invisible)
	local row = self.tree:getItemRow(self)

	if not invisible then
		self.tree:setRowHeight(row, -1)
	else
		self.tree:setRowHeight(row, 0)
	end
end

function UITreeItem:addButton(text, callback, style)
	local button = self:getStyler():createWidget(style or "Button", self)

	button:setText(text)
	button:addAnchor(AnchorEdge.Top, "parent", AnchorEdge.Top)
	button:addAnchor(AnchorEdge.Bottom, "parent", AnchorEdge.Bottom)

	if #self.buttons == 0 then
		button:addAnchor(AnchorEdge.Right, "parent", AnchorEdge.Right)
	else
		button:addAnchor(AnchorEdge.Right, self.buttons[#self.buttons]:getId(), AnchorEdge.Left)
	end

	connect(button, "onClick", callback)
	table.insert(self.buttons, button)

	return button
end

function UITreeItem:addComboBox(options, callback)
	local combobox = self:getStyler():createWidget("ComboBox", self)

	combobox:addAnchor(AnchorEdge.Top, "parent", AnchorEdge.Top)
	combobox:addAnchor(AnchorEdge.Bottom, "parent", AnchorEdge.Bottom)
	combobox:addAnchor(AnchorEdge.Left, "parent", AnchorEdge.Left)
	combobox:addAnchor(AnchorEdge.Right, "parent", AnchorEdge.Right)
	combobox:setMouseScroll(false)

	for i = 1, #options do
		combobox:addOption(options[i][1], options[i][2])
	end

	if callback then
		connect(combobox, "onOptionEdit", callback)
	end

	return combobox
end

function UITreeItem:addCheckBox(checked, callback)
	local checkbox = self:getStyler():createWidget("CheckBox", self)

	checkbox:addAnchor(AnchorEdge.VerticalCenter, "parent", AnchorEdge.VerticalCenter)
	checkbox:addAnchor(AnchorEdge.Left, "parent", AnchorEdge.Left)
	checkbox:setMarginLeft(4)
	checkbox:setChecked(checked)
	connect(checkbox, "onClickCheck", callback)

	return checkbox
end
