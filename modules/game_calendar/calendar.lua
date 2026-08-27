-- chunkname: @/assets/modules/game_calendar/calendar.klua

local p_events = {}
local p_parsedEvents = {}
local p_activeEvents = {}
local p_cachedEvents = {}
local p_types = {}
local p_tournamentData = {}
local p_dungeonEvents = {}
local p_rotations = {}
local p_pageRotations = {}
local p_pageRotationsIndex = 0
local p_dungeonEventsExpiration
local p_opCode = AdditionalExtendedIds.Calendar
local p_lastSentOpCode

function init()
	e_styler = g_styler:fork("styles"):import("calendar"):import("detailwindow"):import("eventwindow")
	e_generalWindow = e_styler:createWidget("GeneralWindow", g_gameRootPanel)
	e_detailWindow = e_styler:createWidget("DetailWindow", g_gameRootPanel)
	e_eventWindow = e_styler:createWidget("EventWindow", g_gameRootPanel)
	e_calendar = e_generalWindow:rchild("calendar")
	e_todayButton = e_calendar:rchild("todayButton")
	e_eventType = e_detailWindow:child("typeName")
	e_previewItem = e_detailWindow:rchild("previewItem")
	e_infoTitle = e_detailWindow:rchild("infoTitle")
	e_generalEventsPanel = e_eventWindow:child("generalEventsPanel")
	e_tournamentInfos = e_detailWindow:rchild("tournamentInfos")
	e_tournamentInfosName = e_detailWindow:rchild("tournamentInfosName")

	g_game.handleExtended(p_opCode, onReceiveOpCode)

	e_guarder = guarder.new(e_generalWindow, e_detailWindow, e_eventWindow)

	e_guarder:connect(g_game, "onGameEnd", offline)
	e_guarder:connect(e_calendar, "onClickMarkup", _onClickMarkup)
	e_guarder:connect(e_calendar, "onClickDailyEvent", _onClickDailyEvent)
	e_guarder:connect(e_calendar, "onClickDay", _onClickDay)
	e_guarder:connect(e_calendar, "onChangePage", _onChangePage)
	e_guarder:connect(modules.game_notification, "onNotificationReceive", onNotificationReceive)
end

function terminate()
	e_guarder:destroy()
	g_game.unhandleExtended(p_opCode, onReceiveOpCode)
end

function offline()
	_closeAll()
	_clearCalendar()
end

function getTopMenuButton()
	return modules.game_topmenu.getButton("calendarButton")
end

function onReceiveOpCode(params)
	local action = params.action

	if action == "showButton" then
		parseEvents(params.types, params.tournament)
	elseif action == "updateDailyGift" then
		local isDisabled = params.disabled
		local time = params.lockedByPz and 0 or params.dailyTime

		parseDailyGift(time, isDisabled)
	elseif action == "dungeons" then
		local dungeonsAvailable = params.dungeons

		parseDungeons(dungeonsAvailable)
	elseif action == "events" then
		parseEventList(params.events)
	end
end

function parseDailyGift(time, isDisabled)
	local button = e_generalWindow:rchild("dailyGift")

	button:setVisible(not isDisabled)

	if isDisabled then
		return
	end

	if time == 0 then
		button:setTooltip(tr("Daily gift ready!"))
		button:on()
	else
		button:setTooltip(tr("Next gift in %s.", gameutil.convertTime(time)))
		button:off()
	end
end

function parseDungeons(dungeonsAvailable)
	p_dungeonEvents = {}

	local now = os.time()

	p_dungeonEventsExpiration = now + 15

	for dungeon in ivalues(dungeonsAvailable) do
		if dungeon.timeLeft then
			dungeon.time = now + dungeon.timeLeft
		end

		if dungeon.endsIn then
			dungeon.endTime = now + dungeon.endsIn
		end

		if dungeon.places then
			table.sort(dungeon.places, function(a, b)
				return a < b
			end)

			dungeon.place = table.concat(dungeon.places, "\n")
		end

		local dungeonExpirationTime

		if dungeon.endTime then
			if _isCurrentDay(dungeon.endTime) then
				dungeon.availableText = tr("Available until %s", os.date("%H:%M", dungeon.endTime))
			else
				dungeon.availableText = tr("Available until %s at %s", _getFormattedDayAndMonth(dungeon.endTime), os.date("%H:%M", dungeon.endTime))
			end

			dungeonExpirationTime = dungeon.endTime
		elseif dungeon.time then
			if now >= dungeon.time then
				dungeon.availableText = tr("Currently available")
			else
				local date

				if _isCurrentDay(dungeon.time) then
					date = tr("Today")
				else
					date = _getFormattedDayAndMonth(dungeon.time)
				end

				dungeon.availableText = tr("%s at %s", date, os.date("%H:%M", dungeon.time))
			end
		end

		dungeon.phantom = not dungeon.place

		if dungeonExpirationTime and dungeonExpirationTime < p_dungeonEventsExpiration then
			p_dungeonEventsExpiration = dungeonExpirationTime
		end

		table.insert(p_dungeonEvents, dungeon)
	end

	table.bubblesort(p_dungeonEvents, function(a, b)
		local aTime = a.endTime or a.time
		local bTime = b.endTime or b.time

		if aTime == bTime then
			return a.name > b.name
		else
			return bTime < aTime
		end
	end)
	e_dungeonsButton:setVisible(not table.empty(p_dungeonEvents))
end

function openDailyGift()
	g_game.sendExtended(p_opCode, "dailyLogin")
	toggleCalendar()
end

function toggleCalendar()
	if not p_lastSentOpCode or p_lastSentOpCode ~= os.date("%d") then
		_clearCalendar()
		g_game.sendExtended(p_opCode, "request")

		p_lastSentOpCode = os.date("%d")
	end

	if e_detailWindow:isVisible() then
		e_detailWindow:hide()
		e_eventWindow:show()
		e_eventWindow:focus()
		e_eventWindow:raise()

		return
	end

	if e_generalWindow:isVisible() then
		e_generalWindow:hide()
		getTopMenuButton():setOn(false)

		return
	end

	local now = os.time()

	if not p_dungeonEventsExpiration or now > p_dungeonEventsExpiration then
		_clearDungeons()
		g_game.sendExtended(p_opCode, "request-dungeons")
	end

	if e_eventWindow:isVisible() then
		e_eventWindow:hide()
	end

	getTopMenuButton():setOn(true)
	e_generalWindow:show()
	e_generalWindow:focus()
	e_generalWindow:raise()
end

function showActiveEvents()
	table.bubblesort(p_activeEvents, function(a, b)
		return a.outfit and not b.outfit
	end)
	table.bubblesort(p_activeEvents, function(a, b)
		return a.outfit and b.outfit and a.name > b.name
	end)
	table.bubblesort(p_activeEvents, function(a, b)
		return a.actualRotation and not b.actualRotation
	end)
	e_generalEventsPanel:destroyChildren()

	for event in ivalues(p_activeEvents) do
		_createEventPanel(event, event.toTime and event.date.clientDate)
	end

	showEventsWindow()
end

function showDungeons()
	e_generalEventsPanel:destroyChildren()

	for event in ivalues(p_dungeonEvents) do
		_createEventPanel(event, event.availableText)
	end

	showEventsWindow(tr("Dungeons"))
end

function showEventsWindow(title)
	e_generalWindow:setVisible(false)
	e_eventWindow:setText(title or tr("Events"))
	e_eventWindow:child("subtitle"):setText("")
	e_eventWindow:child("subtitle"):disable()
	e_eventWindowScrollBar:reset()
	e_eventWindow:show()
	e_eventWindow:raise()
	e_eventWindow:focus()
end

function clickGeneralEvent()
	local selectedWidget = e_generalEventsPanel:getFocusedChild()

	e_eventWindow:hide()

	if selectedWidget.info.type == 3 or selectedWidget.info.type == "3end" then
		getTopMenuButton():setOn(false)
		modules.game_shop.show()

		return
	end

	e_detailWindow:show()
	e_detailWindow:raise()
	e_detailWindow:focus()
	_changeEvent(selectedWidget)
end

function _clearCalendar()
	p_types = {}
	p_events = {}
	p_parsedEvents = {}
	p_tournamentData = {}
	p_activeEvents = {}
	p_cachedEvents = {}
	p_dungeonEvents = {}
	p_rotations = {}
	p_lastSentOpCode = nil
	p_dungeonEventsExpiration = nil

	e_activeEventsButton:hide()
	e_dungeonsButton:hide()
	e_calendar:cleanMarkups()
end

function _clearDungeons()
	p_dungeonEvents = {}
	p_dungeonEventsExpiration = nil

	e_dungeonsButton:hide()
end

function _closeAll()
	if e_detailWindow then
		e_detailWindow:hide()
	end

	if e_generalWindow then
		e_generalWindow:hide()
	end

	if e_eventWindow then
		e_eventWindow:hide()
	end
end

function parseEvents(types, tournamentData)
	p_events = {}
	p_types = types
	p_tournamentData = tournamentData
	p_cachedEvents = {}
	p_rotations = {}

	local rotationIndex = 1
	local time = os.time()

	for __, eventInfo in ipairs(p_parsedEvents) do
		if (tostring(eventInfo.type):find("end") or table.contains(p_types[eventInfo.type], EVENT_TYPE_DUNGEON) or eventInfo.time) and not eventInfo.toDate then
			if not p_events[eventInfo.type] then
				p_events[eventInfo.type] = {}
			end

			local eventTable = p_events[eventInfo.type]

			if eventInfo.typeName then
				eventTable.name = eventInfo.typeName
				eventTable.color = eventInfo.color
			end

			if eventInfo.time == 0 or eventInfo.actualRotation and not eventInfo.toTime then
				eventInfo.time = time
				eventInfo.daily = true
			end

			if eventInfo.type == EVENT_TYPE_DUNGEON and eventInfo.toTime then
				local isNewRotation

				if not p_rotations[rotationIndex] then
					isNewRotation = true
				elseif eventInfo.time > p_rotations[rotationIndex].fromTime then
					rotationIndex = rotationIndex + 1
					isNewRotation = true
				end

				if isNewRotation then
					p_rotations[rotationIndex] = {
						fromTime = eventInfo.time,
						toTime = eventInfo.toTime or eventInfo.time,
						list = {}
					}
				elseif eventInfo.toTime then
					p_rotations[rotationIndex].toTime = math.max(eventInfo.toTime, p_rotations[rotationIndex].toTime)
				end

				table.insert(p_rotations[rotationIndex].list, eventInfo)
			else
				if not _isCurrentDay(eventInfo.time) then
					eventInfo.daily = false
				end

				if not eventInfo.date then
					eventInfo.date = {}
				end

				if not eventInfo.mergedPos then
					eventInfo.date.clientDate = os.date("%d/%m", eventInfo.time)
				end

				eventInfo.date.hours = os.date("%H:%M", eventInfo.time)

				table.insert(p_events[eventInfo.type], eventInfo)

				if not eventInfo.mergedPos and eventInfo.toTime and not eventInfo.actualRotation then
					eventInfo.date.clientDate = string.format("%s - %s", eventInfo.date.clientDate, os.date("%d/%m", eventInfo.toTime))
					eventInfo.fromTime = eventInfo.time
					eventInfo.mergedPos = "first"

					_addMergedEvents(p_parsedEvents, eventInfo)
				end
			end
		end
	end

	_setupCalendarMarks()
	e_calendar:updatePage()
end

function parseEventList(events)
	p_parsedEvents = _.append(p_parsedEvents, events)
end

function _addMergedEvents(events, eventInfo)
	local fromDate, toDate = os.date("*t", eventInfo.time), os.date("*t", eventInfo.toTime)
	local start = true

	for year = fromDate.year, toDate.year do
		local fromMonth, toMonth = 1, 12

		if start then
			fromMonth = fromDate.month
		end

		if year == toDate.year then
			toMonth = toDate.month
		end

		for month = fromMonth, toMonth do
			local fromDay, toDay = 1, g_game.getDaysInMonth(month, year)

			if start then
				fromDay = fromDate.day
				start = nil
			end

			if month == toDate.month and year == toDate.year then
				toDay = toDate.day
			end

			for day = fromDay, toDay do
				if day ~= fromDate.day or month ~= fromDate.month or year ~= fromDate.year then
					local eventClone = _.clone(eventInfo)

					eventClone.time = os.time({
						min = 40,
						sec = 1,
						hour = 7,
						year = year,
						month = month,
						day = day
					})

					if day ~= toDate.day or month ~= toDate.month or year ~= toDate.year then
						eventClone.mergedPos = "middle"
					else
						eventClone.mergedPos = "last"
						eventClone.icon = eventInfo.icon or MarkIconByType[eventInfo.type]
						eventClone.type = eventInfo.type .. "end"
					end

					table.insert(events, eventClone)
				end
			end
		end
	end
end

function _createEvents(eventType, day, month, year)
	if not p_events[eventType] then
		return false
	end

	local events = {}
	local fromTime = os.time({
		min = 0,
		sec = 0,
		hour = 0,
		year = year,
		month = month,
		day = day
	})
	local toTime = os.time({
		min = 59,
		sec = 59,
		hour = 23,
		year = year,
		month = month,
		day = day
	})

	for event in ivalues(p_events[eventType]) do
		if toTime >= event.time and fromTime <= event.time and (day == tonumber(os.date("%d", fromTime)) or day == tonumber(os.date("%d", toTime))) then
			local eventDate

			if event.mergedPos then
				eventDate = event.date.clientDate
			elseif event.date.clientDate and event.date.clientDate:find("-") and event.toTime <= event.time then
				eventDate = string.format(tr("Ends at %s"), event.date.hours)
			elseif not _isEventActive(event) then
				eventDate = string.format(tr("Starts at %s"), event.date.hours)
			end

			_.push(events, {
				info = event,
				date = eventDate
			})
		end
	end

	table.bubblesort(events, function(a, b)
		return a.info.date.hours and b.info.date.hours and a.info.time > b.info.time
	end)

	for event in values(events) do
		_createEventPanel(event.info, event.date)
	end

	return true
end

function _createEventPanel(event, date)
	local eventWindow = e_styler:createWidget("EventPanel", e_generalEventsPanel)

	eventWindow.info = event

	if event.phantom then
		eventWindow:setPhantom(true)
	end

	local name = event.name

	name = name:gsub("\n", " - ")

	eventWindow:child("eventInfo"):setText(name)
	eventWindow:child("eventDate"):setText(date or tr("Currently active"))

	local iconWidget = eventWindow:child("itemIcon")
	local customImage = _getCustomImage(event)

	if customImage then
		iconWidget = eventWindow:child("pokeImage")

		iconWidget:setImageSource(customImage)
	elseif event.outfit then
		iconWidget = eventWindow:child("outfitPreview")

		iconWidget:setOutfit(event.outfit)
		iconWidget:show()
	elseif event.itemId then
		iconWidget:setItemId(event.itemId)
		iconWidget:setVisible(true)
	else
		iconWidget:setWidth(0)
	end

	if event.completed then
		eventWindow:rchild("checkIcon"):show()
		iconWidget:change()
	end
end

function _setupTournamentInfos(event, root)
	local levelCap = event.levelCap or event.referenceLevel

	if levelCap then
		local levelCapPanel = e_styler:createWidget("EventInfoPanel", root)
		local levelCapName = levelCapPanel:child("infoName")

		levelCapName:setText(tr("Level Cap"))

		local levelInfo = levelCapPanel:child("infoText")

		levelInfo:setText(levelCap)

		if event.referenceLevel and p_tournamentData.level then
			levelCapName:setText(tr("Reference Level"))
			levelInfo:setPhantom(false)

			local levelTooltip = tr("All players starting from level &cap& will have their level changed to &max&. Players below level &cap& will also be scaled up in this tournament, but not up to the limit.")

			levelTooltip = levelTooltip:gsub("&cap&", levelCap)
			levelTooltip = levelTooltip:gsub("&max&", p_tournamentData.level)

			levelInfo:setTooltip(levelTooltip)
		end
	end

	local heldCap = event.heldCap

	if heldCap then
		local heldCapPanel = e_styler:createWidget("EventInfoPanel", root)
		local heldCapName = heldCapPanel:child("infoName")

		heldCapName:setText(tr("Held Cap"))

		local heldInfo = heldCapPanel:child("infoText")

		heldInfo:setText(tr("Tier") .. " " .. heldCap)

		local forceHeldTier = event.forceHeldTier

		if forceHeldTier and p_tournamentData.held then
			heldInfo:setPhantom(false)

			local heldTooltip = tr("All held items starting from tier &cap& will have their tier changed to &tier&. Held items below tier &cap& will also be scaled up in this tournament, but not up to the limit.")

			heldTooltip = heldTooltip:gsub("&cap&", heldCap)
			heldTooltip = heldTooltip:gsub("&tier&", p_tournamentData.held)

			heldInfo:setTooltip(heldTooltip)
		end
	end

	local forceBoost = event.forceBoost

	if forceBoost then
		local forceBoostPanel = e_styler:createWidget("EventInfoPanel", root)
		local forceBoostName = forceBoostPanel:child("infoName")

		forceBoostName:setText(tr("Boost Cap"))

		local boostInfo = forceBoostPanel:child("infoText")

		boostInfo:setText(forceBoost)

		if p_tournamentData.boost then
			boostInfo:setPhantom(false)

			local boostTooltip = tr("All Pokémon with boost starting from &cap& will have their boost changed to &max&. Pokémon with boost below &cap& will also be scaled up in this tournament, but not up to the limit.")

			boostTooltip = boostTooltip:gsub("&cap&", forceBoost)
			boostTooltip = boostTooltip:gsub("&max&", p_tournamentData.boost)

			boostInfo:setTooltip(boostTooltip)
		end
	end

	local pokemonTier = event.pokemonTier

	if pokemonTier then
		local pokemonTierPanel = e_styler:createWidget("EventInfoPanel", root)
		local pokemonTierName = pokemonTierPanel:child("infoName")

		pokemonTierName:setText(tr("Pokémon Cap"))

		local pokemonTierInfo = pokemonTierPanel:child("infoText")

		pokemonTierInfo:setText(string.format("%s %s", pokemonTier.max, pokemonTier.category))
		pokemonTierInfo:setPhantom(false)

		local pokemonTierTooltip = tr("You can only use up to &max& &tier& Pokémon. Usage of Pokémon below &tier& is not limited.")

		pokemonTierTooltip = pokemonTierTooltip:gsub("&max&", pokemonTier.max)
		pokemonTierTooltip = pokemonTierTooltip:gsub("&tier&", pokemonTier.category)

		pokemonTierInfo:setTooltip(pokemonTierTooltip)
	end

	local finalMatchMode = event.finalMatchMode

	if finalMatchMode then
		local finalMatchModePanel = e_styler:createWidget("EventInfoPanel", root)
		local finalMathModeName = finalMatchModePanel:child("infoName")

		finalMathModeName:setText(tr("Final Match Mode"))

		local finalMatchModeInfo = finalMatchModePanel:child("infoText")

		finalMatchModeInfo:setText(finalMatchMode)
	end

	local pokeview = event.pokeview

	if pokeview then
		local pokeviewPanel = e_styler:createWidget("EventInfoPanel", root)
		local pokeviewName = pokeviewPanel:child("infoName")

		pokeviewName:setText(tr("Duel Mode"))

		local pokeviewInfo = pokeviewPanel:child("infoText")

		pokeviewInfo:setText("PokéView")
	end
end

function _setupCalendarMarks()
	p_activeEvents = {}

	for eventTable in values(p_events) do
		table.sort(eventTable, function(a, b)
			return a.fromTime and b.fromTime and a.fromTime < b.fromTime or a.mergedPos and not b.mergedPos or false
		end)

		for event in ivalues(eventTable) do
			local day = os.date("%d", event.time)
			local month = os.date("%m", event.time)
			local year = os.date("%Y", event.time)

			if not event.isRotation and event.type ~= EVENT_TYPE_DAILY then
				local hash = e_calendar:hashDate(day, month, year)

				if not _hasEventType(hash, event.type) then
					if not event.daily then
						local name = event.typeName

						if event.mergedPos == "first" then
							name = tr("First day of %s", name)
						elseif event.mergedPos == "last" then
							name = tr("Last day of %s", name)
						elseif event.finish then
							name = eventTable.name
						end

						local color = stringtocolor(event.color or eventTable.color)

						color = {
							r = math.max(0, color.r * 0.66),
							g = math.max(0, color.g * 0.66),
							b = math.max(0, color.b * 0.66)
						}

						e_calendar:addDayMarkup(day, color, name, month, year, event.icon or MarkIconByType[event.type], event.fromTime, event.mergedPos, event.type)
					end

					if not p_cachedEvents[hash] then
						p_cachedEvents[hash] = {}
					end

					table.insert(p_cachedEvents[hash], event.type)
				end

				if not event.mergedPos and _isEventActive(event) or event.mergedPos and _isCurrentDay(event.time) then
					table.insert(p_activeEvents, event)
				end
			elseif event.type == EVENT_TYPE_DAILY then
				e_calendar:enableDailyEvent(day, month, year)

				local hash = e_calendar:hashDate(day, month, year)

				if not _hasEventType(hash, event.type) then
					if not p_cachedEvents[hash] then
						p_cachedEvents[hash] = {}
					end

					table.insert(p_cachedEvents[hash], event.type)
				end
			end
		end
	end

	e_activeEventsButton:show()
end

function _changeEvent(widget)
	local event = widget.info

	if not event then
		return
	end

	e_detailWindow:child("eventName"):setText(event.name)

	local infosWidget = e_detailWindow:child("info")

	infosWidget:destroyChildren()

	local item = e_detailWindow:child("itemInfo")
	local outfit = e_detailWindow:child("outfitPreview")
	local pokemon = e_detailWindow:child("pokeImage")

	item:hide()
	outfit:hide()
	pokemon:disable()

	local customImage = _getCustomImage(event)

	if customImage then
		pokemon:enable()
		pokemon:setImageSource(customImage)
	elseif event.outfit then
		outfit:setOutfit(event.outfit)
		outfit:show()
	elseif event.itemId then
		item:show()
		item:setItemId(event.itemId)
	end

	local minLevel = event.minLevel
	local maxLevel = event.maxLevel
	local levelRange

	if maxLevel and minLevel then
		if maxLevel >= MAX_LEVEL then
			levelRange = tr("Over level %s", minLevel)
		elseif minLevel == 0 then
			levelRange = tr("Under level %s", maxLevel)
		else
			levelRange = minLevel .. "-" .. maxLevel
		end
	end

	if levelRange then
		local levelRangePanel = e_styler:createWidget("EventInfoPanel", infosWidget)
		local levelName = levelRangePanel:child("infoName")

		levelName:setText(tr("Level Range"))

		local levelRangeWidget = levelRangePanel:child("infoText")

		levelRangeWidget:setText(levelRange)
	end

	if event.place then
		local placePanel = e_styler:createWidget("EventInfoPanel", infosWidget)
		local placeName = placePanel:child("infoName")

		placeName:setText(tr("Place"))

		local placeInfoWidget = placePanel:child("infoText")

		placeInfoWidget:setText(event.place)
	end

	if event.description then
		local descriptionPanel = e_styler:createWidget("EventInfoPanel", infosWidget)
		local descriptionName = descriptionPanel:child("infoName")

		descriptionName:setText(tr("Description"))

		local descriptionInfoWidget = descriptionPanel:child("infoText")

		descriptionInfoWidget:setText(event.description)
	end

	if event.mergedPos then
		local datePanel = e_styler:createWidget("EventInfoPanel", infosWidget)

		datePanel:child("infoName"):setText(tr("Duration"))
		datePanel:child("infoText"):setText(event.date.clientDate)
	elseif event.date or event.daily then
		local datePanel = e_styler:createWidget("EventInfoPanel", infosWidget)

		datePanel:child("infoName"):setText(tr("Start Time"))

		local dateInfo = datePanel:child("infoText")

		if event.daily and _isCurrentDay(event.time) then
			dateInfo:setText(tr("All day"))
		else
			dateInfo:setText(event.date.hours)
		end

		if event.date.clientDate and event.date.clientDate:find("-") then
			local durationPanel = e_styler:createWidget("EventInfoPanel", infosWidget)

			durationPanel:child("infoName"):setText(tr("Duration"))
			durationPanel:child("infoText"):setText(event.date.clientDate)
		end
	end

	if event.type == EVENT_TYPE_TOURNAMENT then
		_setupTournamentInfos(event, infosWidget)
	end

	return true
end

function _isEventActive(event)
	local time = os.time()

	return event.actualRotation and not event.toTime or event.daily or event.toTime and time >= event.time and time <= event.toTime
end

function _isCurrentDay(time)
	return os.date("%d %m %Y", os.time()) == os.date("%d %m %Y", time)
end

function _isCurrentMonth(time)
	return os.date("%m %Y", os.time()) == os.date("%m %Y", time)
end

function _isSameDay(time1, time2)
	return os.date("%d %m %Y", time1) == os.date("%d %m %Y", time2)
end

function _getFormattedDayAndMonth(time)
	local date = tr("&month&/&day&")

	date = date:gsub("&day&", "%%d")
	date = date:gsub("&month&", "%%m")
	date = os.date(date, time)

	return date
end

function _hasEventType(hash, id)
	if not p_cachedEvents[hash] then
		return false
	end

	for checkId in ivalues(p_cachedEvents[hash]) do
		if id == checkId then
			return true
		end
	end

	return false
end

function _onClickDay(self, day, month, year)
	local cachedEvents = p_cachedEvents[e_calendar:hashDate(day, month, year)]

	if not cachedEvents then
		return
	end

	e_generalEventsPanel:destroyChildren()

	for _, cachedEventId in pairs(cachedEvents) do
		if cachedEventId ~= EVENT_TYPE_DAILY then
			_createEvents(cachedEventId, day, month, year)
		end
	end

	if e_generalEventsPanel:hasChildren() then
		showEventsWindow()
	end
end

function _onClickDailyEvent(widget, day, month, year)
	_showEventType(EVENT_TYPE_DAILY, day, month, year)
end

function _onClickMarkup(widget, eventType, day, month, year)
	_showEventType(eventType, day, month, year)
end

function _showEventType(eventType, day, month, year)
	local dayEvents = p_cachedEvents[e_calendar:hashDate(day, month, year)]

	if not dayEvents or not p_events[eventType] then
		return
	end

	e_generalEventsPanel:destroyChildren()

	if not _createEvents(eventType, day, month, year) then
		return
	end

	e_generalWindow:setVisible(false)
	e_eventWindow:setText(tr("Events"))
	e_eventWindow:child("subtitle"):enable()
	e_eventWindow:child("subtitle"):setText(p_events[eventType].name)
	e_eventWindow:setVisible(true)
	e_eventWindow:focus()
	e_eventWindow:raise()
end

function _onChangePage(self, fromPage, toPage)
	_refreshRotations(toPage)

	local isCurrentMonth = _isCurrentMonth(os.time({
		day = 1,
		month = toPage.month,
		year = toPage.year
	}))

	e_todayButton:setEnabled(not isCurrentMonth)

	if isCurrentMonth then
		_changeRotationToCurrentTime()
	end
end

function _refreshRotations(pageInfo)
	local month, year = pageInfo.month, pageInfo.year
	local lastDay = g_game.getDaysInMonth(month, year)
	local fromTime = os.time({
		day = 1,
		min = 0,
		sec = 0,
		hour = 0,
		year = year,
		month = month
	})
	local toTime = os.time({
		min = 59,
		sec = 59,
		hour = 23,
		year = year,
		month = month,
		day = lastDay
	})

	p_pageRotations = {}

	for rotationIndex, rotation in ipairs(p_rotations) do
		if (rotation.fromTime - fromTime) * (rotation.fromTime - toTime) <= 0 or (rotation.toTime - fromTime) * (rotation.toTime - toTime) <= 0 then
			table.insert(p_pageRotations, rotationIndex)
		end
	end

	_refreshRotationPanel(table.empty(p_pageRotations) and 0 or 1)
end

function _refreshRotationPanel(index)
	p_pageRotationsIndex = index

	e_rotationPrevButton:setEnabled(index > 1)
	e_rotationNextButton:setEnabled(index ~= 0 and index < #p_pageRotations)
	e_rotationPokemons:destroyChildren()

	local rotationIndex = p_pageRotations[index]

	if index > 0 and rotationIndex then
		e_dungeonRotation:check()

		local dungeons = _getDungeonsByRotationIndex(rotationIndex)

		table.sort(dungeons, function(a, b)
			return (not a.description or not a.description:lower():find("gold")) and b.description and b.description:lower():find("gold")
		end)

		local goldenCount = 0

		for dungeon in ivalues(dungeons) do
			if dungeon.description:lower():find("gold") then
				goldenCount = goldenCount + 1
			end

			local pokemon = e_styler:createWidget("PokePanel", e_rotationPokemons)
			local tooltip = dungeon.name .. "\n" .. dungeon.description

			if dungeon.extraDungeonsInfo then
				local time = dungeon.extraDungeonsInfo.time

				if time <= dungeon.toTime then
					tooltip = tooltip .. "\n " .. tr("Ends %s at %s AM", _getFormattedDayAndMonth(time), EVENT_START_TIME)
				end
			end

			pokemon:setTooltip(tooltip)
			pokemon:child("pokeImage"):setImageSource(gameutil.getPokeImage(dungeon.pokemonId, dungeon.shinyId))
		end

		local fromDate = os.date("%d/%m", p_rotations[rotationIndex].fromTime)
		local toDate = os.date("%d/%m", p_rotations[rotationIndex].toTime)

		e_rotationDate:setText(string.format("%s - %s", fromDate, toDate))
		e_rotationDate:setTooltip(tr("Starts %s at %s AM\nEnds %s at %s AM", fromDate, EVENT_START_TIME, toDate, EVENT_START_TIME))
		e_rotationTitle:setChanged(#dungeons >= 6 and goldenCount > 2)
	else
		e_dungeonRotation:uncheck()
		e_rotationTitle:unchange()
	end
end

function _prevRotation()
	local index = p_pageRotationsIndex

	index = index > 1 and index - 1 or index

	_refreshRotationPanel(index)
end

function _nextRotation()
	local index = p_pageRotationsIndex

	index = index < #p_pageRotations and index + 1 or index

	_refreshRotationPanel(index)
end

function _changeRotationToCurrentTime()
	local rotationIndex = _getRotationIndexByTime(os.time())

	if rotationIndex then
		local navIndex = _.find(p_pageRotations, rotationIndex)

		if navIndex then
			_refreshRotationPanel(navIndex)
		end
	end
end

function _getDungeonsByRotationIndex(rotationIndex)
	if table.empty(p_rotations) or not p_rotations[rotationIndex] then
		return {}
	end

	local dungeons = {}

	for dungeon in ivalues(p_rotations[rotationIndex].list) do
		table.insert(dungeons, dungeon)
	end

	return dungeons
end

function _getRotationIndexByTime(time)
	if table.empty(p_rotations) then
		return nil
	end

	for index, rotation in pairs(p_rotations) do
		if time >= rotation.fromTime and time <= rotation.toTime then
			return index
		end
	end

	return nil
end

function onNotificationReceive(params)
	if params.type ~= "daily-login" then
		return
	end

	showCalendarNotification(params)

	return true
end

function showCalendarNotification(params)
	if modules.game_notification.getNotification(params.type) then
		return
	end

	local notification = modules.game_notification.addNotificationId(params.type, params.title, params.description, params.icon, nil, function()
		g_game.sendExtended(p_opCode, "dailyLogin")
	end)

	notification.params = params
end

function _getCustomImage(event)
	if event.pokemonId then
		return gameutil.getPokeImage(event.pokemonId, event.shinyId)
	elseif event.customImage then
		return "/assets/images/" .. event.customImage
	end
end
