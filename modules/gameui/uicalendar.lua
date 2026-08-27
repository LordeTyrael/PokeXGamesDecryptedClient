-- chunkname: @/assets/modules/gameui/uicalendar.klua

UICalendar = extends(UIWidget, "UICalendar")

local weekDays = {
	{
		abbreviated = tr("Sun"),
		full = tr("Sunday")
	},
	{
		abbreviated = tr("Mon"),
		full = tr("Monday")
	},
	{
		abbreviated = tr("Tue"),
		full = tr("Tuesday")
	},
	{
		abbreviated = tr("Wed"),
		full = tr("Wednesday")
	},
	{
		abbreviated = tr("Thu"),
		full = tr("Thursday")
	},
	{
		abbreviated = tr("Fri"),
		full = tr("Friday")
	},
	{
		abbreviated = tr("Sat"),
		full = tr("Saturday")
	}
}
local monthNames = {
	{
		abbreviated = tr("Jan"),
		full = tr("January")
	},
	{
		abbreviated = tr("Feb"),
		full = tr("February")
	},
	{
		abbreviated = tr("Mar"),
		full = tr("March")
	},
	{
		abbreviated = tr("Apr"),
		full = tr("April")
	},
	{
		abbreviated = tr("May"),
		full = tr("May")
	},
	{
		abbreviated = tr("Jun"),
		full = tr("June")
	},
	{
		abbreviated = tr("Jul"),
		full = tr("July")
	},
	{
		abbreviated = tr("Aug"),
		full = tr("August")
	},
	{
		abbreviated = tr("Sep"),
		full = tr("September")
	},
	{
		abbreviated = tr("Oct"),
		full = tr("October")
	},
	{
		abbreviated = tr("Nov"),
		full = tr("November")
	},
	{
		abbreviated = tr("Dec"),
		full = tr("December")
	}
}
local daysInMonth = {
	31,
	28,
	31,
	30,
	31,
	30,
	31,
	31,
	30,
	31,
	30,
	31
}

function UICalendar.create()
	local calendar = UICalendar.internalCreate()

	calendar.dayMarks = {}
	calendar.dailyEventEnabled = {}

	return calendar
end

function UICalendar:onSetup()
	self:setupWeekDays()
	self:setupDaysPanel()
	self:setupChangeMonth()
	self:setDate(os.time())
end

function UICalendar:onStyleApply(styleName, styleNode)
	UIWidget.onStyleApply(self, styleName, styleNode)
end

function UICalendar:setupChangeMonth()
	local header = self:getHeader()
	local prevButton = header:getChildById("prevButton")
	local nextButton = header:getChildById("nextButton")

	connect(prevButton, "onClick", function()
		self:changeMonth(true)
	end)
	connect(nextButton, "onClick", function()
		self:changeMonth(false)
	end)
end

function UICalendar:setupDaysPanel()
	local daysPanel = self:getChildById("daysPanel")

	for id = 1, 42 do
		local dayWidget = self:getStyler():createWidget("CalendarDayWidget", daysPanel)

		dayWidget:setId(id)
		connect(dayWidget, "onClick", function()
			local month = self.currentMonth
			local year = self.currentYear
			local dMonth = _getDaysInMonth(month, year)
			local wday = _getFirstWeekDayOfMonth(month, year)

			if id >= wday + 1 and id <= dMonth + wday then
				local day = id - wday

				emit(self, "onClickDay", day, month, year)
			end
		end)

		local dailyEventButton = dayWidget:rchild("dailyEvents")

		connect(dailyEventButton, "onClick", function()
			local month = self.currentMonth
			local year = self.currentYear
			local dMonth = _getDaysInMonth(month, year)
			local wday = _getFirstWeekDayOfMonth(month, year)

			if id >= wday + 1 and id <= dMonth + wday then
				local day = id - wday

				emit(self, "onClickDailyEvent", day, month, year)
			end
		end)
	end
end

function UICalendar:setupWeekDays()
	local weekDaysPanel = self:getChildById("weekDays")

	weekDaysPanel:destroyChildren()

	for _, wd in ipairs(weekDays) do
		local widget = self:getStyler():createWidget("CalendarWeekDay", weekDaysPanel)

		widget:setText(wd.full:utf8sub(0, 3))
	end
end

function UICalendar:setDate(timestamp)
	local date = os.date("*t", timestamp)

	self.timestamp = timestamp

	self:updatePage(date.month, date.year)
end

function UICalendar:gotoCurrentDate()
	local month = tonumber(os.date("%m"))
	local year = tonumber(os.date("%Y"))

	self:updatePage(month, year)
end

function UICalendar:updatePage(month, year)
	month = month or self.currentMonth
	year = year or self.currentYear

	local from = {
		year = self.currentYear,
		month = self.currentMonth
	}

	self.currentMonth = month
	self.currentYear = year

	self:getMonthLabel():setText(monthNames[month].full:utf8sub(0, 3) .. " " .. year)

	local daysPanel = self:getDaysPanel()
	local dMonth = _getDaysInMonth(month, year)
	local wday = _getFirstWeekDayOfMonth(month, year)

	for id = 1, 42 do
		local widget = daysPanel:getChildById(id)

		if id >= wday + 1 and id <= dMonth + wday then
			local day = id - wday

			widget:child("number"):setText(day)
			widget:setChecked(year == tonumber(os.date("%Y")) and month == tonumber(os.date("%m")) and day == tonumber(os.date("%d")))
			self:updateWidgetDayMarks(widget, day)
			self:updateDailyEvent(widget, day)
		else
			widget:child("number"):setText("")
			widget:uncheck()
			self:cleanWidgetMarkups(widget)
		end
	end

	local to = {
		year = self.currentYear,
		month = self.currentMonth
	}

	emit(self, "onChangePage", from, to)
end

function UICalendar:changeMonth(decrease)
	local year = self.currentYear
	local month = self.currentMonth

	if decrease then
		month = month - 1

		if month < 1 then
			month = 12
			year = year - 1
		end
	else
		month = month + 1

		if month > 12 then
			month = 1
			year = year + 1
		end
	end

	self:updatePage(month, year)
end

function UICalendar:getHeader()
	return self:getChildById("header")
end

function UICalendar:getMiddleHeader()
	return self:getChildById("middleHeader")
end

function UICalendar:getDaysPanel()
	return self:getChildById("daysPanel")
end

function UICalendar:getWeekDaysPanel()
	return self:getChildById("weekDays")
end

function UICalendar:getMonthLabel()
	return self:getHeader():getChildById("month")
end

function UICalendar:getYearLabel()
	return self:getHeader():getChildById("year")
end

function UICalendar:updateWidgetDayMarks(widget, day, month, year)
	month = month or self.currentMonth
	year = year or self.currentYear

	local panel = widget:getChildById("dayMarksPanel")

	panel:destroyChildren()

	local marks = self:getDayMarkups(day, month, year)

	if not marks then
		return
	end

	if widget:getParent():getLayout():getWidgetRow(widget, 0) ~= -1 or day == 1 then
		table.sort(marks, function(a, b)
			if a.fromTime then
				if not b.fromTime then
					return true
				elseif a.fromTime < b.fromTime then
					return true
				end
			end

			return false
		end)

		for i, mark in ipairs(marks) do
			mark.sortIndex = i
		end
	else
		table.sort(marks, function(a, b)
			return a.mergedPos and not b.mergedPos
		end)

		for i, mark in ipairs(marks) do
			mark.sortIndex = i
		end

		for mark in ivalues(marks) do
			if mark.mergedPos and mark.mergedPos ~= "first" then
				for child in ivalues(widget:getSiblingWidget("prev"):child("dayMarksPanel"):getChildren()) do
					if child.type == mark.type then
						local oldIndex, newIndex = mark.sortIndex, child.sortIndex

						if oldIndex ~= newIndex then
							local markToReplace = _.findWhere(marks, {
								sortIndex = newIndex
							})

							if markToReplace then
								markToReplace.sortIndex = oldIndex
							end

							mark.sortIndex = newIndex
						end

						break
					end
				end
			end
		end
	end

	for mark in ivalues(marks) do
		local markWidget = self:getStyler():createWidget("CalendarDayMarkup", panel)

		markWidget:setTooltip(mark.tooltip)
		markWidget:setMarginTop((mark.sortIndex - 1) * markWidget:getHeight())

		markWidget.sortIndex = mark.sortIndex
		markWidget.type = mark.type

		local overlay = markWidget:child("overlay")

		overlay:setBackgroundColor(mark.color)

		if mark.icon then
			overlay:setIconSource(string.format(overlay.baseIcon, mark.icon))
		end

		if mark.mergedPos then
			if mark.mergedPos == "first" then
				markWidget:setMarginRight(0)
				overlay:setBackgroundBorderRadiusRight(0)
			elseif mark.mergedPos == "last" then
				markWidget:setMarginLeft(0)
				overlay:setBackgroundBorderRadiusLeft(0)
			else
				markWidget:setMarginLeft(0)
				markWidget:setMarginRight(0)
				overlay:setBackgroundBorderRadius(0)
			end
		end

		connect(markWidget, "onClick", function()
			emit(self, "onClickMarkup", mark.type, day, month, year)
		end)
	end
end

function UICalendar:cleanWidgetMarkups(widget)
	local panel = widget:getChildById("dayMarksPanel")

	panel:destroyChildren()

	local dailyEventsIcon = widget:rchild("dailyEvents")

	dailyEventsIcon:hide()
end

function UICalendar:enableDailyEvent(day, month, year, color)
	month = month or self.currentMonth
	year = year or self.currentYear

	local hashDate = self:hashDate(day, month, year)

	if not self.dailyEventEnabled[hashDate] then
		self.dailyEventEnabled[hashDate] = true
	end
end

function UICalendar:updateDailyEvent(widget, day, month, year)
	month = month or self.currentMonth
	year = year or self.currentYear

	local hashDate = self:hashDate(day, month, year)
	local dailyEventsIcon = widget:rchild("dailyEvents")

	if not self.dailyEventEnabled[hashDate] then
		dailyEventsIcon:setVisible(false)

		return
	end

	dailyEventsIcon:setVisible(true)
end

function UICalendar:addDayMarkup(day, color, tooltip, month, year, icon, fromTime, mergedPos, eventType)
	month = month or self.currentMonth
	year = year or self.currentYear

	local hashDate = self:hashDate(day, month, year)

	if not self.dayMarks[hashDate] then
		self.dayMarks[hashDate] = {}
	end

	local marks = self.dayMarks[hashDate]

	table.insert(marks, {
		color = color,
		tooltip = tooltip,
		icon = icon,
		fromTime = fromTime,
		mergedPos = mergedPos,
		type = eventType
	})

	if month == self.currentMonth and year == self.currentYear then
		local daysPanel = self:getDaysPanel()
		local wday = _getFirstWeekDayOfMonth(month, year)
		local widget = daysPanel:getChildById(day + wday)

		if widget then
			self:updateWidgetDayMarks(widget, day, month, year)
		end
	end
end

function UICalendar:removeDayMarkups(day, month, year)
	month = month or self.currentMonth
	year = year or self.currentYear

	local hashDate = self:hashDate(day, month, year)

	if self.dayMarks[hashDate] then
		self.dayMarks[hashDate] = nil
	end
end

function UICalendar:getDayMarkups(day, month, year)
	month = month or self.currentMonth
	year = year or self.currentYear

	return self.dayMarks[self:hashDate(day, month, year)]
end

function UICalendar:hashDate(day, month, year)
	return string.format("%02d%02d%04d", day, month, year)
end

function UICalendar:cleanMarkups()
	self.dayMarks = {}

	self:updatePage()
end

function _getDaysInMonth(month, year)
	local day = daysInMonth[month]

	if month == 2 and year % 4 == 0 then
		if year % 100 == 0 then
			if year % 400 == 0 then
				day = 29
			end
		else
			day = 29
		end
	end

	return day
end

function _getFirstWeekDayOfMonth(month, year)
	local time = os.time({
		day = 1,
		year = year,
		month = month
	})

	return tonumber(os.date("%w", time))
end

function _getMonthName(month)
	return monthNames[month]
end

g_game.getDaysInMonth = _getDaysInMonth
g_game.getFirstWeekDayOfMonth = _getFirstWeekDayOfMonth
g_game.getMonthName = _getMonthName
