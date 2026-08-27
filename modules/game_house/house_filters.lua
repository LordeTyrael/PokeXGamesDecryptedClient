-- chunkname: @/assets/modules/game_house/house_filters.klua

local p_filterPanel, _populateNameFilter, _populateActionFilter, _populateDateFilter, _populatePositionFilter

function closeHouseFilters()
	if p_filterPanel and not p_filterPanel:isDestroyed() then
		e_guarder:release(p_filterPanel)
	end

	p_filterPanel = nil
end

function toggleFilter(button, logsWidget)
	local filterType = button.filterType

	if e_guarder:isAcquired("toggle-filter-" .. filterType) then
		return
	end

	local style = "NormalFilterPanel"

	if filterType == "date" then
		style = "DateFilterPanel"
	elseif filterType == "position" then
		style = "PositionFilterPanel"
	end

	p_filterPanel = e_styler:createRootWidget(style)

	e_guarder:acquire(p_filterPanel)

	local buttonPos = button:getPosition()

	p_filterPanel:breakAnchors()
	p_filterPanel:move(buttonPos.x, buttonPos.y + button:getHeight() + 5)
	p_filterPanel:raiseActivate()

	p_filterPanel.button = button
	p_filterPanel.logsWidget = logsWidget
	p_filterPanel.filterType = filterType

	if filterType == "name" then
		_populateNameFilter(logsWidget)
	elseif filterType == "action" then
		_populateActionFilter(logsWidget)
	elseif filterType == "date" then
		_populateDateFilter(logsWidget)
	elseif filterType == "position" then
		_populatePositionFilter(logsWidget)
	end
end

function clickOnFilter(self)
	local button = p_filterPanel.button
	local logsWidget = p_filterPanel.logsWidget
	local filterType = p_filterPanel.filterType

	if not logsWidget.filters then
		logsWidget.filters = {
			[filterType] = {}
		}
	elseif not logsWidget.filters[filterType] then
		logsWidget.filters[filterType] = {}
	end

	local value
	local filter = logsWidget.filters[filterType]

	if filterType == "date" then
		value = self.day

		self:setChecked(not self:isChecked())
	elseif filterType == "position" then
		local text = p_filterPanel:rchild("coordinateInput"):getText()
		local _, coordinate = modules.game_minimap.checkCoordinate(text)

		value = math.hashposition(coordinate)
		logsWidget.filters.textPos = text

		self:check()
	else
		value = self:rchild("name"):getText()

		self:setChecked(not self:isChecked())
	end

	if self:isChecked() then
		filter[value] = true
	else
		filter[value] = nil
	end

	if table.empty(filter) then
		button:uncheck()

		logsWidget.filters[filterType] = nil

		if table.empty(logsWidget.filters) then
			logsWidget.filters = nil
		end
	else
		button:check()
	end

	logsWidget.populatePage(true)
end

function _populateNameFilter(logsWidget)
	local container = p_filterPanel:rchild("container")
	local clearWidget = e_styler:createWidget("ClearFilter", container)
	local namesMap = {}
	local nameFilters = logsWidget.filters and logsWidget.filters.name

	for log in ivalues(logsWidget.logs) do
		local playerName = log.player

		if not namesMap[playerName] then
			local widget = e_styler:createWidget("NameFilter", container)

			widget:rchild("name"):setText(playerName)
			widget:setChecked(nameFilters and nameFilters[playerName])

			namesMap[playerName] = true
		end
	end
end

function _populateActionFilter(logsWidget)
	local container = p_filterPanel:rchild("container")
	local clearWidget = e_styler:createWidget("ClearFilter", container)

	clearWidget.action = -1

	local actionsMap = {}
	local actionsFilters = logsWidget.filters and logsWidget.filters.action

	for log in ivalues(logsWidget.logs) do
		local actionConfig = HouseActionsConfig[log.action] or HouseActionsConfig[HouseActions.Unknown]
		local name = actionConfig.name

		if not actionsMap[name] then
			local widget = e_styler:createWidget("ActionFilter", container)

			widget:rchild("name"):setText(name)

			widget.action = log.action

			widget:setChecked(actionsFilters and actionsFilters[name])

			actionsMap[name] = true

			local iconConfig = actionConfig.icon
			local iconWidget = widget:rchild("icon")

			if iconConfig then
				local source = iconConfig.source:gsub("(%-)%d+sp(%-)", "%1" .. "16sp" .. "%2")

				iconWidget:setIconSource(source)
				iconWidget:setIconColor(iconConfig.color)

				if iconConfig.rotation then
					iconWidget:setRotation(iconConfig.rotation)
				end
			else
				iconWidget:hide()
			end
		end
	end

	container:sort(SortOrder.Ascending, function(a, b)
		return a.action < b.action
	end)
end

function _populateDateFilter(logsWidget)
	local now = os.time()
	local dates = {}

	for i = 0, LogsDayRange + 2 do
		local date = os.date("*t", now - i * 24 * 60 * 60)

		table.insert(dates, {
			day = date.day,
			hasLog = i <= LogsDayRange
		})
	end

	local dateFilters = logsWidget.filters and logsWidget.filters.date
	local container = p_filterPanel:rchild("container")

	for date in ivalues(_.reverse(dates)) do
		local widget = e_styler:createWidget("DayFilter", container)

		widget:setText(date.day)
		widget:setChecked(dateFilters and dateFilters[date.day])
		widget:setChanged(date.hasLog)
		widget:setEnabled(date.hasLog)

		widget.day = date.day
	end
end

function _populatePositionFilter(logsWidget)
	if logsWidget.filters and logsWidget.filters.textPos then
		p_filterPanel:rchild("coordinateInput"):setText(logsWidget.filters.textPos)
	end
end

function clearFilter()
	local logsWidget = p_filterPanel.logsWidget
	local button = p_filterPanel.button

	if logsWidget.filters then
		logsWidget.filters[p_filterPanel.filterType] = nil
		logsWidget.filters.textPos = nil
	end

	e_guarder:release(p_filterPanel)

	p_filterPanel = nil

	logsWidget.populatePage(true)
	button:uncheck()
end

function getFilteredLogs(logsWidget)
	local logs = logsWidget.logs
	local filters = logsWidget.filters

	if not filters then
		return logs
	end

	local parsedLogs = {}

	for log in ivalues(logs) do
		local playerName = log.player
		local shouldAdd = true

		if filters.name and not filters.name[playerName] then
			shouldAdd = false
		end

		local actionConfig = HouseActionsConfig[log.action] or HouseActionsConfig[HouseActions.Unknown]
		local actionName = actionConfig.name

		if filters.action and not filters.action[actionName] then
			shouldAdd = false
		end

		if filters.position and not filters.position[math.hashposition(log.toPos)] and not filters.position[math.hashposition(log.fromPos)] then
			shouldAdd = false
		end

		local logDate = os.date("*t", log.date)

		if filters.date and not filters.date[logDate.day] then
			shouldAdd = false
		end

		if filters.text and not string.find(log.searchText, filters.text, 1, true) then
			shouldAdd = false
		end

		if shouldAdd then
			table.insert(parsedLogs, log)
		end
	end

	return parsedLogs
end

function onFilterFocusChange(self, focused, reason)
	if not focused and reason ~= FocusReason.Active and p_filterPanel and not p_filterPanel:isDestroyed() then
		e_guarder:hold("toggle-filter-" .. p_filterPanel.filterType, 200)
		e_guarder:release(p_filterPanel)

		p_filterPanel = nil
	end
end

function onFilterPosSearchTextChange(self, coordinate)
	local invalidIcon = p_filterPanel:rchild("invalidCoordIcon")
	local invalidText = p_filterPanel:rchild("invalidCoordText")

	if coordinate:trim() == "" then
		invalidIcon:hide()
		invalidText:hide()

		return
	end

	invalidIcon:show()
	invalidText:show()

	local isValid, coordinate = modules.game_minimap.checkCoordinate(coordinate)

	invalidIcon:setChanged(isValid)
	invalidText:setChanged(isValid)

	if isValid then
		invalidText:setText(string.format(tr("Valid coordinate: %d, %d, %d", coordinate.x, coordinate.y, coordinate.z)))
	end

	p_filterPanel:rchild("applyButton"):setEnabled(isValid)
end

function onFilterTextChange(self, text)
	local logsWidget = self:getParent():rchild("itemLogsContainer")

	if not logsWidget.filters then
		logsWidget.filters = {}
	end

	if text:trim() == "" then
		logsWidget.filters.text = nil

		if table.empty(logsWidget.filters) then
			logsWidget.filters = nil
		end
	else
		logsWidget.filters.text = text:utf8lower()
	end

	logsWidget.populatePage(true)
end
