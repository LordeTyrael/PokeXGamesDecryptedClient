-- chunkname: @/assets/modules/uilib/uitree.klua

UITree = extends(UIWidget, "UITree")

function UITree.create()
	local widget = UITree.internalCreate()

	widget.headerLabelDefaultWidthTolerance = 20
	widget.editingItem = nil

	return widget
end

function UITree:onSetup()
	self.headerWidget = self:getChildById("header")
	self.headerLabels = {}
	self.contentWidget = self:getChildById("content")
	self.contentLayout = self.contentWidget:getLayout()
end

function UITree:onHeaderLabelGeometryChange(headerLabel, oldRect, rect)
	self.contentLayout:setColumnWidth(headerLabel.column - 1, rect.width)
end

function UITree:clear()
	self.contentWidget:destroyChildren()
	self.contentLayout:setNumRows(0)
end

function UITree:addHeaderLabel(text)
	if self.contentWidget:getChildCount() > 0 then
		lTraceError("cant add column if there are rows")

		return
	end

	local lastHeaderLabel = self.headerLabels[#self.headerLabels]
	local headerLabel = self:getStyler():createWidget("TreeHeaderLabel", self.headerWidget)

	headerLabel:setText(text)

	if lastHeaderLabel then
		lastHeaderLabel:setBorderWidthRight(1)
		lastHeaderLabel:removeAnchor(AnchorEdge.Right)
		lastHeaderLabel:setWidth(lastHeaderLabel:getTextSize().width + self.headerLabelDefaultWidthTolerance)

		local resizeBorder = self:getStyler():createWidget("TreeHeaderResizeBorder", self.headerWidget)

		resizeBorder:setBoundWidget(lastHeaderLabel)
		resizeBorder:addAnchor(AnchorEdge.Right, lastHeaderLabel:getId(), AnchorEdge.Right)
		resizeBorder:setMinimum(32)
		resizeBorder:setMaximum(function()
			return 256
		end)
		headerLabel:removeAnchor(AnchorEdge.Left)
		headerLabel:addAnchor(AnchorEdge.Left, lastHeaderLabel:getId(), AnchorEdge.Right)
	end

	connect(headerLabel, "onDoubleClick", function(widget, mousePos, button, clickCount)
		if button == MouseButton.Left and clickCount == 2 then
			self:fitColumn(widget.column)

			return true
		end
	end)
	connect(headerLabel, "onGeometryChange", function(widget, oldRect, rect)
		self:onHeaderLabelGeometryChange(widget, oldRect, rect)
	end)

	headerLabel.column = #self.headerLabels + 1
	headerLabel.editable = false

	table.insert(self.headerLabels, headerLabel)
	self.contentLayout:setNumColumns(#self.headerLabels)

	for i = 1, #self.headerLabels do
		self.contentLayout:setColumnWidth(i - 1, self.headerLabels[i]:getWidth())
	end

	return headerLabel
end

function UITree:insertItemLabel(index, text, editable)
	local item = self:getStyler():createWidget("TreeContentLabel")

	self.contentWidget:insertChild(index, item)
	item:setText(text)
	item:setEditable(editable)
	item:setTree(self)

	return item
end

function UITree:insertItemTevextEdit(index, text)
	local item = self:getStyler():createWidget("TreeContentTextEdit")

	self.contentWidget:insertChild(index, item)
	item:setText(text)

	return item
end

function UITree:insertRow(row, ...)
	local retItems = {}
	local rows = self.contentLayout:getNumRows()
	local columns = self.contentLayout:getNumColumns()

	row = row or rows + 1

	self.contentLayout:insertRow(row - 1)

	local startIndex = (row - 1) * columns
	local args = {
		...
	}

	for i = 1, columns do
		local index = startIndex + i
		local text = args[i]
		local editable = type(text) ~= "nil" and self.headerLabels[i].editable
		local item = self:insertItemLabel(index, text, editable)

		if i == 1 then
			item:setExpandable(true)
		else
			local textOffset = item:getTextOffset()

			item:setTextOffset({
				x = textOffset.x / 2,
				y = textOffset.y
			})
		end

		table.insert(retItems, item)
	end

	return retItems
end

function UITree:addRow(...)
	return self:insertRow(nil, ...)
end

function UITree:removeRow(row)
	local rows = self.contentLayout:getNumRows()
	local columns = self.contentLayout:getNumColumns()

	row = row or rows + 1

	self.contentLayout:eraseRow(row - 1)

	local startIndex = (row - 1) * columns

	for i = 1, columns do
		local item = self.contentWidget:getChildByIndex(startIndex + 1)

		item:destroy()
	end
end

function UITree:fitColumn(column)
	local maxWidth = 0
	local children = self.contentLayout:getColumnChildren(column - 1)

	for i = 1, #children do
		if children[i]:isVisible() then
			local fitWidth = children[i]:getTextSize().width + children[i]:getTextOffset().x

			maxWidth = math.max(maxWidth, fitWidth)
		end
	end

	local headerLabel = self.headerLabels[column]

	maxWidth = math.max(maxWidth, headerLabel:getTextSize().width)
	maxWidth = maxWidth + self.headerLabelDefaultWidthTolerance

	if column == #self.headerLabels then
		local lastHeaderLabel = self.headerLabels[column - 1]
		local lastWidth = lastHeaderLabel:getWidth()
		local width = headerLabel:getWidth()

		lastHeaderLabel:setWidth(lastWidth + width - maxWidth)
	else
		headerLabel:setWidth(maxWidth)
	end
end

function UITree:beginEdit(item)
	local index = self.contentWidget:getChildIndex(item)

	self.contentWidget:removeChild(item)

	local textEdit = self:insertItemTextEdit(index, item:getText())

	textEdit:selectAll()
	textEdit:focus()
	textEdit:grabMouse()
	textEdit:grabKeyboard()

	textEdit.index = index
	textEdit.item = item

	textEdit:bindKeyPress("Enter", function()
		self:finishEdit()

		return true
	end)
	connect(textEdit, "onMouseDown", function(widget, mousePos, button)
		if not widget:containsPoint(mousePos) then
			self:finishEdit()

			return true
		end
	end)

	self.editingItem = textEdit
end

function UITree:finishEdit()
	local index = self.editingItem.index
	local item = self.editingItem.item

	item:setText(self.editingItem:getText(), true)
	disconnect(self.editingItem, "onFocusChange")
	self.editingItem:destroy()

	self.editingItem = nil

	self.contentWidget:insertChild(index, item)
end

function UITree:setRowHeight(row, height)
	self.contentLayout:setRowHeight(row - 1, height)
end

function UITree:setColumnEditable(column, editable)
	local headerLabel = self.headerLabels[column]

	if not headerLabel or headerLabel.editable == editable then
		return
	end

	headerLabel.editable = editable

	local columnChildren = self.contentLayout:getColumnChildren(headerLabel.column - 1)

	for i = 1, #columnChildren do
		columnChildren[i]:setEditable(editable)
	end
end

function UITree:getItemRow(item)
	return self.contentLayout:getWidgetRow(item, 0) + 1
end
