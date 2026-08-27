-- chunkname: @/assets/modules/uilib/uicalendar.klua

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
		abbreviated = tr("Jan___abbreviated"),
		full = tr("January")
	},
	{
		abbreviated = tr("Feb___abbreviated"),
		full = tr("February")
	},
	{
		abbreviated = tr("Mar___abbreviated"),
		full = tr("March")
	},
	{
		abbreviated = tr("Apr___abbreviated"),
		full = tr("April")
	},
	{
		abbreviated = tr("May___abbreviated"),
		full = tr("May")
	},
	{
		abbreviated = tr("Jun___abbreviated"),
		full = tr("June")
	},
	{
		abbreviated = tr("Jul___abbreviated"),
		full = tr("July")
	},
	{
		abbreviated = tr("Aug___abbreviated"),
		full = tr("August")
	},
	{
		abbreviated = tr("Sep___abbreviated"),
		full = tr("September")
	},
	{
		abbreviated = tr("Oct___abbreviated"),
		full = tr("October")
	},
	{
		abbreviated = tr("Nov___abbreviated"),
		full = tr("November")
	},
	{
		abbreviated = tr("Dec___abbreviated"),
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
	calendar.currentMonth = nil
	calendar.currentYear = nil
	calendar.showOtherMonths = false
	calendar.reverseMarkups = false

	return calendar
end

function UICalendar:onSetup()
	self:setupWidgets()
	self:setupWeekDays()
	self:setupDaysPanel()
	self:setDate(os.time())
end

function UICalendar:setupWidgets()
	local headerPanel = self:getStyler():createWidget(self:getStyleName() .. "Header", self)

	headerPanel:setId("header")

	local weekDaysPanel = self:getStyler():createWidget(self:getStyleName() .. "WeekDays", self)

	weekDaysPanel:setId("weekDays")

	local daysPanel = self:getStyler():createWidget(self:getStyleName() .. "Days", self)

	daysPanel:setId("daysPanel")
end

function UICalendar:setupDaysPanel()
	local daysPanel = self:getChildById("daysPanel")
	local week = 1

	for id = 1, 42 do
		local dayWidget = self:getStyler():createWidget(self:getStyleName() .. "Day", daysPanel)

		dayWidget:setId(id)

		if dayWidget:hasCustomStateRegistered("oddWeek") and math.fmod(week, 2) ~= 0 then
			dayWidget:setCustomState("oddWeek", true)
		end

		dayWidget.week = week
		week = week + 1

		if week > 7 then
			week = 1
		end

		connect(dayWidget, "onClick", function()
			local month = self.currentMonth
			local year = self.currentYear
			local dMonth = _getDaysInMonth(month, year)
			local wday = _getFirstWeekDayOfMonth(month, year)

			if id >= wday + 1 and id <= dMonth + wday then
				local day = id - wday

				emit(self, "onClickDay", dayWidget, day, month, year)
			end
		end)
		connect(dayWidget, "onHoverChange", function(_, hovered)
			local month = self.currentMonth
			local year = self.currentYear
			local dMonth = _getDaysInMonth(month, year)
			local wday = _getFirstWeekDayOfMonth(month, year)

			if id >= wday + 1 and id <= dMonth + wday then
				local day = id - wday

				emit(self, "onHoverDayChange", dayWidget, hovered, day, month, year)
			end
		end)
	end
end

function UICalendar:setupWeekDays()
	local weekDaysPanel = self:getChildById("weekDays")

	weekDaysPanel:destroyChildren()

	for _, wd in ipairs(weekDays) do
		local widget = self:getStyler():createWidget(self:getStyleName() .. "WeekDay", weekDaysPanel)

		widget:setText(tr(wd.abbreviated))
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

	local daysPanel = self:getDaysPanel()
	local pmonth, pyear = self:getPreviusMonth(month, year)
	local nmonth, nyear = self:getNextMonth(month, year)
	local pdMonth = _getDaysInMonth(pmonth, pyear)
	local dMonth = _getDaysInMonth(month, year)
	local wday = _getFirstWeekDayOfMonth(month, year)
	local todayYear = tonumber(os.date("%Y"))
	local todayMonth = tonumber(os.date("%m"))
	local todayDay = tonumber(os.date("%d"))

	for id = 1, 42 do
		local widget = daysPanel:getChildById(id)

		if id >= wday + 1 and id <= dMonth + wday then
			local day = id - wday

			widget:child("number"):setText(day)
			widget:setChecked(year == todayYear and month == todayMonth and day == todayDay)
			self:updateWidgetDayMarks(widget, day, month, year)
			widget:enable()
		elseif self.showOtherMonths then
			local otherDay = -1
			local otherMonth = month
			local otherYear = year

			if id - wday <= 0 then
				otherDay = pdMonth + (id - wday)
				otherMonth = pmonth
				otherYear = pyear
			else
				otherDay = id - wday - dMonth
				otherMonth = nmonth
				otherYear = nyear
			end

			widget:child("number"):setText(otherDay)
			widget:uncheck()
			self:updateWidgetDayMarks(widget, otherDay, otherMonth, otherYear)
			widget:disable()
		else
			widget:child("number"):clearText()
			widget:uncheck()
			self:cleanWidgetMarkups(widget)
			widget:disable()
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
		month, year = self:getPreviusMonth(month, year)
	else
		month, year = self:getNextMonth(month, year)
	end

	self:updatePage(month, year)
end

function UICalendar:getHeader()
	return self:getChildById("header")
end

function UICalendar:getDaysPanel()
	return self:getChildById("daysPanel")
end

function UICalendar:getWeekDaysPanel()
	return self:getChildById("weekDays")
end

function UICalendar:updateWidgetDayMarks(widget, day, month, year)
	month = month or self.currentMonth
	year = year or self.currentYear

	local panel = widget:getChildById("dayMarksPanel")

	panel:destroyChildren()
	emit(self, "onDayUpdate", widget, day, month, year)

	local marks = self:getDayMarkups(day, month, year)

	if not marks or table.empty(marks) then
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

	if self.reverseMarkups then
		table.sort(marks, function(a, b)
			return a.sortIndex > b.sortIndex
		end)
	end

	for mark in ivalues(marks) do
		if mark.autoCreate ~= false then
			local markWidget = self:getStyler():createWidget(self:getStyleName() .. "DayMarkup", panel)

			markWidget.sortIndex = mark.sortIndex
			markWidget.type = mark.type

			emit(self, "onCreateMarkup", widget, markWidget, mark, day, month, year)
			connect(markWidget, "onClick", function()
				emit(self, "onClickMarkup", widget, markWidget, mark, day, month, year)
			end)
			connect(markWidget, "onHoverChange", function(_, hovered)
				emit(self, "onHoverMarkupChange", widget, markWidget, hovered, mark, day, month, year)
			end)
		end
	end
end

function UICalendar:cleanWidgetMarkups(widget)
	local panel = widget:getChildById("dayMarksPanel")

	panel:destroyChildren()
	emit(self, "onClearDay", widget)
end

function UICalendar:addDayMarkup(day, month, year, fromTime, mergedPos, eventType, config, autoCreate)
	month = month or self.currentMonth
	year = year or self.currentYear

	local hashDate = self:hashDate(day, month, year)

	if not self.dayMarks[hashDate] then
		self.dayMarks[hashDate] = {}
	end

	local newMark = {
		fromTime = fromTime,
		mergedPos = mergedPos,
		type = eventType,
		config = config,
		autoCreate = autoCreate
	}
	local marks = self.dayMarks[hashDate]

	table.insert(marks, newMark)

	if month == self.currentMonth and year == self.currentYear then
		local daysPanel = self:getDaysPanel()
		local wday = _getFirstWeekDayOfMonth(month, year)
		local widget = daysPanel:getChildById(day + wday)

		if widget then
			self:updateWidgetDayMarks(widget, day, month, year)
		end
	end

	return newMark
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

function UICalendar:getPreviusMonth(month, year)
	month = month - 1

	if month < 1 then
		month = 12
		year = year - 1
	end

	return month, year
end

function UICalendar:getNextMonth(month, year)
	month = month + 1

	if month > 12 then
		month = 1
		year = year + 1
	end

	return month, year
end

function UICalendar:getCurrentYear()
	return self.currentYear
end

function UICalendar:getCurrentMonthName(abbreviated)
	local month = self.currentMonth
	local monthName = _getMonthName(month)

	if abbreviated then
		return monthName.abbreviated
	end

	return monthName.full
end

function UICalendar:getWeekDayString(day, month, year)
	local dayTime = os.time({
		year = year,
		month = month,
		day = day
	})
	local weekDayNum = tonumber(os.date("%w", dayTime))
	local stringDay = weekDays[weekDayNum + 1].full

	return string.lower(stringDay)
end

function UICalendar:setShowOtherMonths(value)
	self.showOtherMonths = value
end

function UICalendar:setReverseMarkups(value)
	self.reverseMarkups = value
end

function UICalendar:onStyleApply(styleName, styleNode)
	UIWidget.onStyleApply(self, styleName, styleNode)

	for id, node in pairs(styleNode:children()) do
		local parsed = true

		if node:tag() == "show-other-months" then
			self:setShowOtherMonths(node:valueBoolean())
		elseif node:tag() == "reverse-markups" then
			self:setReverseMarkups(node:valueBoolean())
		else
			parsed = false
		end

		if parsed then
			node:justParsed()
		end
	end
end

function _getDaysInMonth(month, year)
	local day = daysInMonth[month]

	if month == 2 and date.isleapyear(year) then
		return 29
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
