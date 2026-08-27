-- chunkname: @/assets/modules/stdlib/tablehtml.klua

TableHTML = newclass("TableHTML")

function TableHTML.create()
	local object = TableHTML.internalCreate()

	object.m_verticalHeaderLabels = {}
	object.m_horizontalHeaderLabels = {}
	object.m_items = {}
	object.m_rowCount = 0
	object.m_columnCount = 0

	return object
end

function TableHTML:setRowCount(count)
	self.m_rowCount = count
end

function TableHTML:setColumnCount(count)
	self.m_columnCount = count
end

function TableHTML:setVerticalHeaderLabel(row, label)
	self.m_verticalHeaderLabels[row] = label
end

function TableHTML:setHorizontalHeaderLabel(column, label)
	self.m_horizontalHeaderLabels[column] = label
end

function TableHTML:setItem(row, column, item)
	local contentRow = self.m_items[row]

	if not contentRow then
		contentRow = {}
		self.m_items[row] = contentRow
	end

	contentRow[column] = item
end

function TableHTML:getCode()
	local r = ""

	r = r .. "<html>\n"
	r = r .. "<body>\n"
	r = r .. "<table border=\"1\">\n"

	for i = 0, self.m_rowCount do
		r = r .. "<tr>\n"

		if i == 0 then
			if not table.empty(self.m_verticalHeaderLabels) then
				r = r .. "<td></td>"
			end

			for j = 1, self.m_columnCount do
				r = r .. "<td><b>" .. self.m_horizontalHeaderLabels[j] .. "<b></td>"
			end
		else
			if not table.empty(self.m_verticalHeaderLabels) then
				r = r .. "<td>" .. self.m_verticalHeaderLabels[i] .. "</td>"
			end

			for j = 1, self.m_columnCount do
				r = r .. "<td>" .. self.m_items[i][j] .. "</td>"
			end
		end

		r = r .. "</tr>\n"
	end

	r = r .. "</table>\n"
	r = r .. "</body>\n"
	r = r .. "</html>\n"

	return r
end

function TableHTML:save(filename)
	local r = self:getCode()
	local file = io.open(filename, "w")

	file:write(r)
	file:close()
end
