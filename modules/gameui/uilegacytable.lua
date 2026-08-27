-- chunkname: @/assets/modules/gameui/uilegacytable.klua

TABLE_SORTING_ASC = 0
TABLE_SORTING_DESC = 1
UILegacyTable = extends(UIWidget, "UILegacyTable")

function UILegacyTable.create()
	local table = UILegacyTable.internalCreate()

	table.headerRow = nil
	table.headerColumns = {}
	table.dataSpace = nil
	table.rows = {}
	table.rowBaseStyle = nil
	table.columns = {}
	table.columnWidth = {}
	table.columBaseStyle = nil
	table.headerRowBaseStyle = nil
	table.headerColumnBaseStyle = nil
	table.selectedRow = nil
	table.defaultColumnWidth = 80
	table.sortColumn = -1
	table.sortType = TABLE_SORTING_ASC
	table.autoSort = false
	table.headerSorting = true

	return table
end

function UILegacyTable:onDestroy()
	for _, row in pairs(self.rows) do
		row.onClick = nil
	end

	self.rows = {}
	self.columns = {}
	self.headerRow = nil
	self.headerColumns = {}
	self.columnWidth = {}
	self.selectedRow = nil

	if self.dataSpace then
		self.dataSpace:destroyChildren()

		self.dataSpace = nil
	end
end

function UILegacyTable:onSetup()
	local header = self:getChildById("header")

	if header then
		self:setHeader(header)
	end
end

function UILegacyTable:onStyleApply(styleName, styleNode)
	UIWidget.onStyleApply(self, styleName, styleNode)

	for id, node in pairs(styleNode:children()) do
		local parsed = true

		if node:tag() == "table-data" then
			local value = node:valueString()
			local guarder = self:createOrGetGuarder()

			guarder:addEvent(function()
				self:setTableData(self:getParent():getChildById(value))
			end)
		elseif node:tag() == "column-style" then
			local value = node:valueString()
			local guarder = self:createOrGetGuarder()

			guarder:addEvent(function()
				self:setColumnStyle(value)
			end)
		elseif node:tag() == "row-style" then
			local value = node:valueString()
			local guarder = self:createOrGetGuarder()

			guarder:addEvent(function()
				self:setRowStyle(value)
			end)
		elseif node:tag() == "header-column-style" then
			local value = node:valueString()
			local guarder = self:createOrGetGuarder()

			guarder:addEvent(function()
				self:setHeaderColumnStyle(value)
			end)
		elseif node:tag() == "header-row-style" then
			local value = node:valueString()
			local guarder = self:createOrGetGuarder()

			guarder:addEvent(function()
				self:setHeaderRowStyle(value)
			end)
		else
			parsed = false
		end

		if parsed then
			node:justParsed()
		end
	end
end

function UILegacyTable:setColumnWidth(width)
	if self:hasHeader() then
		return
	end

	self.columnWidth = width
end

function UILegacyTable:setDefaultColumnWidth(width)
	self.defaultColumnWidth = width
end

function UILegacyTable:hasHeader()
	return self.headerRow ~= nil
end

function UILegacyTable:clearData()
	if not self.dataSpace then
		return
	end

	self:selectRow(nil)
	self.dataSpace:destroyChildren()

	self.columns = {}
	self.rows = {}
end

function UILegacyTable:setHeader(headerWidget)
	self:removeHeader()

	if self.dataSpace then
		local newHeight = self.dataSpace:getHeight() - headerRow:getHeight() - self.dataSpace:getMarginTop()

		self.dataSpace:applyStyle(OTMLNode.fromValue({
			height = newHeight
		}))
	end

	self.headerColumns = {}
	self.columnWidth = {}

	for colId, column in pairs(headerWidget:getChildren()) do
		column.colId = colId
		column.table = self

		table.insert(self.columnWidth, column:getWidth())
		table.insert(self.headerColumns, column)
	end

	self.headerRow = headerWidget
end

function UILegacyTable:addHeader(data)
	if not data or type(data) ~= "table" then
		lError("UILegacyTable:addHeaderRow - table columns must be provided in a table")

		return
	end

	self:removeHeader()

	local columns = {}

	for colId, column in pairs(data) do
		local col = self:getStyler():createWidget(self.headerColumnBaseStyle)

		col.colId = colId
		col.table = self

		for type, value in pairs(column) do
			if type == "width" then
				col:setWidth(value)
			elseif type == "height" then
				col:setHeight(value)
			elseif type == "text" then
				connect(col, "onGeometryChange", function()
					gameutil.formatWidgetTextWithDots(col, value, nil, true)
				end)
			elseif type == "onClick" then
				connect(col, "onClick", value)
			elseif type == "name" then
				col.name = value
			end
		end

		table.insert(columns, col)
	end

	local headerRow = self:getStyler():createWidget(self.headerRowBaseStyle, self)
	local newHeight = self.dataSpace:getHeight() - headerRow:getHeight() - self.dataSpace:getMarginTop()

	self.dataSpace:applyStyle(OTMLNode.fromValue({
		height = newHeight
	}))
	headerRow:setId("header")

	self.headerColumns = {}
	self.columnWidth = {}

	for _, column in pairs(columns) do
		headerRow:addChild(column)

		local width = column:getWidth()

		if column:getRelativeWidth() > -1 then
			width = tostring(column:getRelativeWidth() * 100) .. "%"
		end

		table.insert(self.columnWidth, width)
		table.insert(self.headerColumns, column)
	end

	self.headerRow = headerRow

	return headerRow
end

function UILegacyTable:removeHeader()
	if self:hasHeader() then
		if self.dataSpace then
			local newHeight = self.dataSpace:getHeight() + self.headerRow:getHeight() + self.dataSpace:getMarginTop()

			self.dataSpace:applyStyle(OTMLNode.fromValue({
				height = newHeight
			}))
		end

		self.headerColumns = {}
		self.columnWidth = {}

		self.headerRow:destroy()

		self.headerRow = nil
	end
end

function UILegacyTable:addRow(data, height)
	if not self.dataSpace then
		lError("UILegacyTable:addRow - table data space has not been set, cannot add rows.")

		return
	end

	if not data or type(data) ~= "table" then
		lError("UILegacyTable:addRow - table columns must be provided in a table.")

		return
	end

	local row = self:getStyler():createWidget(self.rowBaseStyle)

	row.table = self

	if height then
		row:setHeight(height)
	end

	local rowId = #self.rows + 1

	row.rowId = rowId

	row:setId("row" .. rowId)

	self.columns[rowId] = {}

	for colId, column in pairs(data) do
		local col = self:getStyler():createWidget(self.columBaseStyle, row)

		if column.width then
			col:setWidth(column.width)
		else
			col:setWidth(self.columnWidth[colId] or self.defaultColumnWidth)
		end

		if column.height then
			col:setHeight(column.height)
		end

		if column.text then
			col:setText(column.text)
		end

		if column.sortvalue then
			col.sortvalue = column.sortvalue
		else
			col.sortvalue = column.text or 0
		end

		table.insert(self.columns[rowId], col)
	end

	self.dataSpace:addChild(row)
	table.insert(self.rows, row)

	if self.autoSort then
		self:sort()
	end

	return row
end

function UILegacyTable:updateRows()
	for rowId = 1, #self.rows do
		local row = self.rows[rowId]

		row.rowId = rowId

		row:setId("row" .. rowId)
	end
end

function UILegacyTable:removeRow(row)
	if self.selectedRow == row then
		self:selectRow(nil)
	end

	row.onClick = nil
	row.table = nil

	table.remove(self.columns, row.rowId)
	table.remove(self.rows, row.rowId)
	self.dataSpace:removeChild(row)
	self:updateRows()
end

function UILegacyTable:toggleSorting(enabled)
	self.autoSort = enabled
end

function UILegacyTable:toggleHeaderSorting(enabled)
	self.headerSorting = enabled
end

function UILegacyTable:setSorting(colId, sortType)
	self.headerColumns[colId]:focus()

	if sortType then
		self.sortType = sortType
	elseif self.sortColumn == colId then
		if self.sortType == TABLE_SORTING_ASC then
			self.sortType = TABLE_SORTING_DESC
		else
			self.sortType = TABLE_SORTING_ASC
		end
	else
		self.sortType = TABLE_SORTING_ASC
	end

	self.sortColumn = colId

	self.headerColumns[colId]:setOn(self.sortType == TABLE_SORTING_ASC)
end

function UILegacyTable:getSortType()
	return self.sortType
end

function UILegacyTable:getSortColumn()
	return self.sortColumn
end

function UILegacyTable:getSortColumnName()
	return self.headerColumns[self.sortColumn].name
end

function UILegacyTable:sort()
	if self.sortColumn <= 0 then
		return
	end

	local sortFunction

	if self.sortType == TABLE_SORTING_ASC then
		function sortFunction(rowA, b)
			if rowA.favorite ~= b.favorite then
				return rowA.favorite and not b.favorite
			end

			return rowA:getChildByIndex(self.sortColumn).sortvalue < b:getChildByIndex(self.sortColumn).sortvalue
		end
	else
		function sortFunction(rowA, b)
			if rowA.favorite ~= b.favorite then
				return rowA.favorite and not b.favorite
			end

			return rowA:getChildByIndex(self.sortColumn).sortvalue > b:getChildByIndex(self.sortColumn).sortvalue
		end
	end

	table.sort(self.rows, sortFunction)

	if self.dataSpace then
		self.dataSpace:sort(SortOrder.Ascending, sortFunction)
	end

	self:updateRows()

	self.columns = {}

	for _, row in pairs(self.rows) do
		self.columns[row.rowId] = {}

		for _, column in pairs(row:getChildren()) do
			table.insert(self.columns[row.rowId], column)
		end
	end
end

function UILegacyTable:selectRow(selectedRow)
	if selectedRow == self.selectedRow then
		return
	end

	local previousSelectedRow = self.selectedRow

	self.selectedRow = selectedRow

	if previousSelectedRow then
		previousSelectedRow:setChecked(false)
	end

	if selectedRow then
		selectedRow:setChecked(true)
	end

	emit(self, "onSelectionChange", selectedRow, previousSelectedRow)
end

function UILegacyTable:getSelectedRow()
	return self.selectedRow
end

function UILegacyTable:setTableData(tableData)
	local headerHeight = 0

	if self.headerRow then
		headerHeight = self.headerRow:getHeight()
	end

	self.dataSpace = tableData

	self.dataSpace:applyStyle(OTMLNode.fromValue({
		height = self:getHeight() - headerHeight - self:getMarginTop()
	}))
	connect(tableData, "onChildFocusChange", function(tableData, focusedChild, unfocusedChild, reason)
		self:selectRow(focusedChild)
	end)
end

function UILegacyTable:getTableData()
	return self.dataSpace
end

function UILegacyTable:setRowStyle(style, dontUpdate)
	self.rowBaseStyle = style

	if not dontUpdate then
		for _, row in pairs(self.rows) do
			row:setStyle(style)
		end
	end
end

function UILegacyTable:setColumnStyle(style, dontUpdate)
	self.columBaseStyle = style

	if not dontUpdate then
		for _, columns in pairs(self.columns) do
			for _, col in pairs(columns) do
				col:setStyle(style)
			end
		end
	end
end

function UILegacyTable:setHeaderRowStyle(style)
	self.headerRowBaseStyle = style

	if self.headerRow then
		self.headerRow:setStyle(style)
	end
end

function UILegacyTable:setHeaderColumnStyle(style)
	self.headerColumnBaseStyle = style

	for _, col in pairs(self.headerColumns) do
		col:setStyle(style)
	end
end

UILegacyTableRow = extends(UIWidget, "UILegacyTableRow")
UILegacyTableHeaderColumn = extends(UIButton, "UILegacyTableHeaderColumn")

function UILegacyTableHeaderColumn:onClick()
	if self.table then
		self.table:setSorting(self.colId)

		if self.table.headerSorting then
			self.table:sort()
		end
	end
end
