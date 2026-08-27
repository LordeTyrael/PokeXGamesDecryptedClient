-- chunkname: @/assets/modules/uilib/uitable.klua

UITable = extends(UIWidget, "UITable")
TABLE_SORTING_ASC = 0
TABLE_SORTING_DESC = 1

function UITable.create()
	local table = UITable.internalCreate()

	table.headerRow = nil
	table.headerColumns = {}
	table.tableContainer = nil
	table.rows = {}
	table.columns = {}
	table.selectedRow = nil
	table.defaultColumnWidth = 80
	table.sortColumn = -1
	table.sortType = TABLE_SORTING_ASC
	table.autoSort = false
	table.headerSorting = true
	table.lastRowId = 0

	return table
end

function UITable:onDestroy()
	self.rows = {}
	self.columns = {}
	self.headerRow = nil
	self.headerColumns = {}
	self.selectedRow = nil

	if self.tableContainer then
		self.tableContainer:destroyChildren()

		self.tableContainer = nil
	end
end

function UITable:onSetup()
	local header = self:getChildById("header")

	if header and not self:hasHeader() then
		self:setHeader(header)
	end
end

function UITable:onStyleApply(styleName, styleNode)
	UIWidget.onStyleApply(self, styleName, styleNode)

	for id, node in pairs(styleNode:children()) do
		local parsed = true
		local value = node:valueString()

		if node:tag() == "header-columns" then
			self:addHeader(OTMLNode.toTable(node))
		elseif node:tag() == "table-container" then
			self:setTableContainer(self:getSiblingWidget(value))
		else
			parsed = false
		end

		if parsed then
			node:justParsed()
		end
	end
end

function UITable:getNextRowId()
	self.lastRowId = self.lastRowId + 1

	return self.lastRowId
end

function UITable:setDefaultColumnWidth(width)
	self.defaultColumnWidth = width
end

function UITable:hasHeader()
	return self.headerRow ~= nil
end

function UITable:clearData()
	if not self.tableContainer then
		return
	end

	self:selectRow(nil)
	self.tableContainer:destroyChildren()

	self.columns = {}
	self.rows = {}
end

function UITable:setupHeader()
	self:removeHeader()

	local headerRow = self:getStyler():createWidget(self:getStyleName() .. "HeaderRow", self)

	headerRow:setId("header")

	self.headerColumns = {}
	self.headerRow = headerRow

	return headerRow
end

function UITable:setHeader(headerWidget)
	self:removeHeader()

	self.headerColumns = {}

	for colId, column in pairs(headerWidget:getChildren()) do
		column.colId = colId
		column.table = self

		table.insert(self.headerColumns, column)
	end

	self.headerRow = headerWidget
end

function UITable:addHeader(data)
	if not data or type(data) ~= "table" then
		lTraceError("UITable:addHeaderRow - table columns must be provided in a table")

		return
	end

	local headerRow = self:setupHeader()

	for colId, column in pairs(data) do
		local col = self:getStyler():createWidget(column.style or self:getStyleName() .. "HeaderColumn")

		self:addColumn(col, column, colId)
	end

	return headerRow
end

function UITable:addColumn(colWidget, config, id)
	if not self:hasHeader() then
		lTraceError("UITable:addColumn - Header not created.")

		return
	end

	id = id or #self.headerColumns + 1
	colWidget.colId = id
	colWidget.table = self

	if config then
		for type, value in pairs(config) do
			if type == "width" then
				colWidget:setWidth(value)
			elseif type == "height" then
				colWidget:setHeight(value)
			elseif type == "text" then
				colWidget:setText(value)
			elseif type == "icon" then
				colWidget:setIconSource(value)
			elseif type == "onClick" then
				connect(colWidget, "onClick", value)
			elseif type == "name" then
				colWidget.name = value
			elseif type == "sortfunc" then
				colWidget.sortfunc = value
			elseif type == "tooltip" then
				colWidget:setTooltip(value)
			elseif type == "phantom" then
				colWidget:setPhantom(value)
			end
		end
	end

	self.headerRow:addChild(colWidget)
	table.insert(self.headerColumns, colWidget)
	connect(colWidget, "onGeometryChange", function(widget, oldRect, newRect)
		if newRect.width == oldRect.width then
			return
		elseif oldRect.width == 0 then
			return
		end

		for _, row in ipairs(self.rows) do
			local column = row:getChildById("col" .. widget.colId)

			if column and not column.defaultWidth then
				column:setWidth(newRect.width)
			end
		end
	end)
	connect(colWidget, "onVisibilityChange", function(widget, visible)
		for _, row in ipairs(self.rows) do
			local column = row:getChildById("col" .. widget.colId)

			if column then
				column:setVisible(visible)
			end
		end
	end)
end

function UITable:getColumnByIndex(index)
	if not self:hasHeader() then
		lTraceError("UITable:getColumnByIndex - Header not created.")

		return false
	end

	return self.headerRow:getChildByIndex(index)
end

function UITable:removeHeader()
	if self:hasHeader() then
		self.headerColumns = {}

		self.headerRow:destroy()

		self.headerRow = nil
	end
end

function UITable:setLayoutUpdatesEnabled(enabled)
	if self.tableContainer then
		self.tableContainer:setLayoutUpdatesEnabled(enabled)
	end
end

function UITable:addCustomRow(style)
	if not self.tableContainer then
		lTraceError("UITable:addRow - table container has not been set, cannot add rows.")

		return
	end

	local row = self:getStyler():createWidget(style)

	row.table = self

	local rowId = self:getNextRowId()

	row.rowId = rowId

	row:setId("row" .. rowId)

	self.columns[rowId] = {}

	self.tableContainer:addChild(row)
	table.insert(self.rows, row)

	if self.autoSort then
		local guarder = self:createOrGetGuarder()

		guarder:readdEvent("table_sort", function()
			self:sort()
		end)
	end

	return row
end

function UITable:addRow(data, height)
	if not self.tableContainer then
		lTraceError("UITable:addRow - table container has not been set, cannot add rows.")

		return
	end

	if not data or type(data) ~= "table" then
		lTraceError("UITable:addRow - table columns must be provided in a table.")

		return
	end

	local row = self:getStyler():createWidget(self:getStyleName() .. "Row")

	row:setEmitOnGeometryChange(false)
	row:setEmitOnLayoutUpdate(false)

	row.table = self

	if height then
		row:setHeight(height)
	end

	local rowId = self:getNextRowId()

	row.rowId = rowId

	row:setId("row" .. rowId)

	self.columns[rowId] = {}

	for colId, column in pairs(data) do
		local col = self:getStyler():createWidget(column.style or self:getStyleName() .. "Column", row)

		col:setEmitOnGeometryChange(false)
		col:setEmitOnLayoutUpdate(false)
		col:setId("col" .. colId)

		if column.width then
			col.defaultWidth = column.width

			col:setWidth(column.width)
		else
			local width = self.defaultColumnWidth
			local headerColumn = self.headerColumns[colId]

			if headerColumn then
				width = headerColumn:getWidth()
			end

			col:setWidth(width)
		end

		if column.height then
			col:setHeight(column.height)
		end

		if column.text then
			col:setText(column.text)
		end

		if column.html then
			col:setHTML(column.html)
		end

		if column.icon then
			col:setIconSource(column.icon)
		end

		if column.sortvalue then
			col.sortvalue = column.sortvalue
		else
			col.sortvalue = column.text or 0
		end

		if column.data then
			col.data = column.data
		end

		if column.color then
			col:setColor(column.color)
		end

		if column.click then
			if column.singleClick then
				function col.onClick()
					column.click(row, col)
				end
			else
				function col.onDoubleClick()
					column.click(row, col)

					return true
				end
			end
		end

		if column.mouseDown then
			function col:onMouseDown(mousePos, button)
				column.mouseDown(row, col, mousePos, button)
			end
		end

		if column.touchHold then
			function col:onTouchHold(finger, touchPos)
				column.touchHold(row, col, finger, touchPos)
			end
		end

		local headerColumn = self.headerColumns[colId]

		if headerColumn and not headerColumn:isVisible() then
			col:hide()
		end

		table.insert(self.columns[rowId], col)
	end

	self.tableContainer:addChild(row)
	table.insert(self.rows, row)

	if self.autoSort then
		local guarder = self:createOrGetGuarder()

		guarder:readdEvent("table_sort", function()
			self:sort()
		end)
	end

	return row
end

function UITable:removeRow(row, destroy)
	if self.selectedRow == row then
		self:selectRow(nil)
	end

	row.table = nil
	self.columns[row.rowId] = nil

	table.removevalue(self.rows, row)
	self.tableContainer:removeChild(row)

	if destroy then
		row:destroy()
	end
end

function UITable:removeRows()
	for i, row in ipairs(self.rows) do
		row.table = nil
	end

	self.selectedRow = nil
	self.columns = {}
	self.rows = {}
	self.lastRowId = 0

	self.tableContainer:destroyChildren()
end

function UITable:toggleSorting(enabled)
	self.autoSort = enabled
end

function UITable:toggleHeaderSorting(enabled)
	self.headerSorting = enabled
end

function UITable:setSorting(colId, sortType)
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
end

function UITable:getSortType()
	return self.sortType
end

function UITable:getSortTypeName()
	if self.sortType == TABLE_SORTING_DESC then
		return "DESC"
	else
		return "ASC"
	end
end

function UITable:getSortColumn()
	return self.sortColumn
end

function UITable:getSortColumnName()
	if self.sortColumn and self.headerColumns[self.sortColumn] then
		return self.headerColumns[self.sortColumn].name
	end

	return nil
end

function UITable:sort()
	if self.sortColumn <= 0 then
		return
	end

	local column = self.headerColumns[self.sortColumn]

	if not column then
		return
	end

	self:selectRow(nil)

	if column.sortfunc then
		table.sort(self.rows, function(rowA, rowB)
			return column.sortfunc(rowA:getChildByIndex(self.sortColumn), rowB:getChildByIndex(self.sortColumn), self.sortType)
		end)
	elseif self.sortType == TABLE_SORTING_ASC then
		table.sort(self.rows, function(rowA, rowB)
			return rowA:getChildByIndex(self.sortColumn).sortvalue < rowB:getChildByIndex(self.sortColumn).sortvalue
		end)
	else
		table.sort(self.rows, function(rowA, rowB)
			return rowA:getChildByIndex(self.sortColumn).sortvalue > rowB:getChildByIndex(self.sortColumn).sortvalue
		end)
	end

	if self.tableContainer then
		self.tableContainer:setLayoutUpdatesEnabled(false)
		self.tableContainer:removeChildren()
	end

	self.columns = {}

	for _, row in ipairs(self.rows) do
		if self.tableContainer then
			self.tableContainer:addChild(row)
		end

		self.columns[row.rowId] = {}

		for _, column in pairs(row:getChildren()) do
			table.insert(self.columns[row.rowId], column)
		end
	end

	if self.tableContainer then
		self.tableContainer:setLayoutUpdatesEnabled(true)
	end
end

function UITable:selectRow(selectedRow)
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

function UITable:getSelectedRow()
	return self.selectedRow
end

function UITable:setTableContainer(tableContainer)
	self.tableContainer = tableContainer
end

function UITable:getTableContainer()
	return self.tableContainer
end

function UITable:getRows()
	return self.rows
end

function UITable:getRowById(id)
	for _, row in ipairs(self.rows) do
		if row:getId() == tostring(id) then
			return row
		end
	end
end

UITableRow = extends(UIWidget, "UITableRow")

function UITableRow:onFocusChange(focused)
	if focused and self.table then
		self.table:selectRow(self)
	end
end

UITableHeaderColumn = extends(UIButton, "UITableHeaderColumn")

function UITableHeaderColumn:onClick()
	if self.table then
		self.table:setSorting(self.colId)

		if self.table.headerSorting then
			self.table:sort()
		end

		emit(self.table, "onHeaderColumnClick", self, self.colId)
	end
end
