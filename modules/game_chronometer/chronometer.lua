-- chunkname: @/assets/modules/game_chronometer/chronometer.klua

local p_chronometerWindow, p_chronometerOptions
local p_opCode = AdditionalExtendedIds.Chronometer
local p_needSave, p_timersLoaded, p_sound

function init()
	g_game.handleExtended(p_opCode, openChronometerWindow)

	e_styler = g_styler:fork("chronometer")
	p_chronometerWindow = e_styler:createWidget("ChronometerWindow")

	local scrollbar = p_chronometerWindow:getChildById("contentsScrollBar")

	scrollbar:mergeStyle(OTMLNode.fromValue({
		["$on"] = {
			width = "0"
		}
	}))

	p_options = p_chronometerWindow:rchild("options")

	p_options:show()

	p_chronometerOptions = p_chronometerWindow:rchild("chronometerOptions")

	p_chronometerOptions:setVisible(g_settings.getBoolean("chronometer-options-visible", true))

	p_timersList = p_chronometerWindow:rchild("timersPanel")

	g_sounds.preloadSound("alarm")
	p_chronometerWindow:setup(g_gameRootPanel:child("gameRightPanel"))
	p_chronometerWindow:close(true)

	p_timersLoaded = false
	p_needSave = false
	e_guarder = guarder.new(p_chronometerWindow)

	e_guarder:connect(p_options, "onClick", toggleChronometerOptions)
	e_guarder:connect(g_game, "onGameEnd", offline)
end

function terminate()
	if p_needSave then
		saveTimers()
	end

	g_game.unhandleExtended(p_opCode, openChronometerWindow)
	e_guarder:destroy()
end

function offline()
	close()
	p_chronometerWindow:saveSettings()
end

function openChronometerWindow()
	if p_chronometerWindow:isVisible() then
		return
	end

	p_chronometerWindow:open()
	p_chronometerWindow:setTitle(tr("Chronometer"))

	p_needSave = true

	if not p_timersLoaded and not loadTimers() then
		addTimer(false)

		p_timersLoaded = true
	end

	p_sound = g_sounds.prepareSoundEffect("alarm")
end

function close()
	p_chronometerWindow:close(true)

	if p_needSave then
		saveTimers()

		p_needSave = false
	end

	local children = p_timersList:getChildren()

	for k, timer in ipairs(children) do
		if timer.event then
			e_guarder:release(timer.event)

			timer.event = nil
		end
	end

	p_timersLoaded = false

	p_timersList:destroyChildren()
end

function onChronometerMouseDown(widget, mousePos, mouseButton)
	if mouseButton ~= MouseButton.Right then
		return
	end

	local menu = e_styler:createWidget("PopupMenu")

	menu:addOption(tr("Add Stopwatch"), function()
		addTimer(false)
	end)
	menu:addOption(tr("Add Timer"), function()
		setCountdownTime()
	end)
	menu:display(mousePos)

	return true
end

function onClickChronometerButton(self)
	onUseChronometer(self:backwardsGetWidgetById("timerPanel"):getParent(), self:getId())
end

function onHoverChronometerButton(self, hovered)
	self:backwardsGetWidgetById("timerPanel"):getParent():setOn(hovered)
end

function changeTimerLabel(widget)
	local function callback(text)
		if text == "" then
			return
		end

		widget:child("timerPanel"):setText(text)
	end

	local inputBox = e_styler:createRootWidget("InputBox")

	inputBox:setText(tr("Change Title"))
	inputBox:setCallbacks(callback)
	inputBox:addLineEdit(tr("Write the new label for this timer:"), widget:child("timerPanel"):getText(), 20)
	inputBox:setDestroyOnLoseFocus(true)
	inputBox:display()
end

function setCountdownTime(widget)
	local function callback(name, hours, minutes, seconds, notify, alarmSound)
		if not widget then
			widget = addTimer(true)
		end

		widget:child("timerPanel"):setText(name ~= "" and name or tr("Timer"))

		widget.hours = hours
		widget.minutes = minutes
		widget.seconds = seconds
		widget.endTime = hours * 3600000 + minutes * 60000 + seconds * 1000
		widget.notify = notify
		widget.alarmSound = alarmSound
	end

	local inputBox = e_styler:createRootWidget("InputBox")

	inputBox:setText(tr("Edit Timer"))
	inputBox:setCallbacks(callback)
	inputBox:addLineEdit(tr("Name"), widget and widget:child("timerPanel"):getText() or "", 20)
	inputBox:addSpinBox(tr("Hours"), 0, 24, widget and widget.hours or 0, 1)
	inputBox:addSpinBox(tr("Minutes"), 0, 59, widget and widget.minutes or 0, 1)
	inputBox:addSpinBox(tr("Seconds"), 0, 59, widget and widget.seconds or 0, 1)
	inputBox:addCheckBox(tr("Notification when countdown finishes"), widget and widget.notify or false)
	inputBox:addCheckBox(tr("Alarm sound when countdown finishes"), widget and widget.alarmSound or false)
	inputBox:setDestroyOnLoseFocus(true)
	inputBox:display()
end

function addTimer(isCountdown)
	local widget = e_styler:createWidget("ChronometerTimer", p_timersList)

	if isCountdown then
		widget:child("timerPanel"):setText(tr("Timer"))

		widget.isCountdown = true
	else
		widget:child("timerPanel"):setText(tr("Stopwatch"))
	end

	function widget.onMouseDown(widget, mousePos, mouseButton)
		if mouseButton ~= MouseButton.Right then
			return
		end

		local menu = e_styler:createWidget("PopupMenu")

		menu:addOption(tr("Edit"), function()
			onUseChronometer(widget, "edit")
		end)
		menu:addOption(tr("Remove"), function()
			onUseChronometer(widget, "remove")
		end)
		menu:addSeparator()
		menu:addOption(tr("Add Stopwatch"), function()
			addTimer(false)
		end)
		menu:addOption(tr("Add Timer"), function()
			setCountdownTime()
		end)
		menu:display(mousePos)
	end

	return widget
end

function saveTimers()
	local instances = {}
	local children = p_timersList:getChildren()

	for k, timer in ipairs(children) do
		if not timer.isPanel then
			local instance = {}

			instance.isCountdown = timer.isCountdown
			instance.hours = timer.hours
			instance.minutes = timer.minutes
			instance.seconds = timer.seconds
			instance.time = timer.time
			instance.status = timer.status or 0
			instance.endTime = timer.endTime
			instance.systemStartTime = timer.systemStartTime
			instance.systemEndTime = timer.systemEndTime
			instance.notify = timer.notify
			instance.alarmSound = timer.alarmSound
			instance.title = timer:child("timerPanel"):getText()

			table.insert(instances, instance)
		end
	end

	g_settings.set("chronometer-timers", instances)
end

local function cycleStopwatch(startTime, widget)
	local time = g_clock.millis() - startTime

	formatWidgetTime(widget, time)

	widget.time = time
end

local function cycleTimer(startTime, widget)
	local time = startTime - g_clock.millis()

	widget.time = time

	formatWidgetTime(widget, time < 0 and 0 or time)

	if time < 0 then
		if widget.notify then
			local notification = modules.game_notification.addNotification(tr("Chronometer"), tr("%s has finished", widget:child("timerPanel"):getText()), "xf2f2", nil, nil, false)

			notification.params = {
				temporary = true
			}
		end

		if widget.alarmSound and p_sound and not p_sound:isPlaying() then
			p_sound:setVolume(g_sounds.getInterfaceVolume())
			p_sound:play()
		end

		e_guarder:release(widget.event)

		widget.event = nil
		widget.time = 0
		widget.status = ChronometerStatus.Stopped

		updateWidgetButtons(widget)
	end
end

function loadTimers()
	local instances = g_settings.getTable("chronometer-timers")

	if not instances or table.empty(instances) then
		return false
	end

	local millis = g_clock.millis()
	local nowTime = os.time() * 1000

	for k, setting in ipairs(instances) do
		local widget = addTimer(setting.isCountdown)

		widget.time = setting.time
		widget.hours = setting.hours
		widget.minutes = setting.minutes
		widget.seconds = setting.seconds
		widget.status = setting.status or ChronometerStatus.Stopped
		widget.endTime = setting.endTime
		widget.systemStartTime = setting.systemStartTime
		widget.systemEndTime = setting.systemEndTime
		widget.notify = setting.notify
		widget.alarmSound = setting.alarmSound

		widget:child("timerPanel"):setText(setting.title)

		local timeDiff

		if widget.status == ChronometerStatus.Running then
			if widget.isCountdown then
				local endTime = widget.systemEndTime * 1000

				timeDiff = endTime - nowTime + widget.time % 1000
				widget.event = e_guarder:cycleEvent(function()
					cycleTimer(millis + timeDiff, widget)
				end, 100, true)
			else
				local startTime = widget.systemStartTime * 1000

				timeDiff = nowTime - startTime + widget.time % 1000
				widget.event = e_guarder:cycleEvent(function()
					cycleStopwatch(millis - timeDiff, widget)
				end, 100, true)
			end
		elseif widget.status == ChronometerStatus.Paused then
			formatWidgetTime(widget, widget.time)
		end

		updateWidgetButtons(widget)
	end

	p_timersLoaded = true

	return true
end

function removeTimer(widget)
	if widget.event then
		e_guarder:release(widget.event)

		widget.event = nil
	end

	widget:destroy()
end

function onUseChronometer(widget, command)
	if command == "edit" then
		if widget.isCountdown then
			setCountdownTime(widget)
		else
			changeTimerLabel(widget)
		end

		return
	elseif command == "remove" then
		local function yesFunc()
			removeTimer(widget)
		end

		local messagebox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to remove %s?", widget:child("timerPanel"):getText()), yesFunc)

		messagebox:setDestroyOnLoseFocus(true)

		return
	end

	if widget.status == ChronometerStatus.Stopped then
		if command == "playpause" then
			local startTime = g_clock.millis()
			local now = os.date("*t")

			if widget.isCountdown then
				now.hour = now.hour + widget.hours
				now.min = now.min + widget.minutes
				now.sec = now.sec + widget.seconds
				widget.systemEndTime = os.time(now)
				widget.event = e_guarder:cycleEvent(function()
					cycleTimer(startTime + widget.endTime, widget)
				end, 100, true)
			else
				widget.systemStartTime = os.time(now)
				widget.event = e_guarder:cycleEvent(function()
					cycleStopwatch(startTime, widget)
				end, 100, true)
			end

			widget.status = ChronometerStatus.Running
		elseif command == "stopreset" then
			resetWidgetTime(widget)
		end
	elseif widget.status == ChronometerStatus.Running then
		widget.event:execute()
		e_guarder:release(widget.event)

		widget.event = nil

		if command == "playpause" then
			widget.status = widget.isCountdown and ChronometerStatus.Stopped or ChronometerStatus.Paused
		elseif command == "stopreset" then
			widget.status = ChronometerStatus.Stopped
		end
	elseif widget.status == ChronometerStatus.Paused then
		if command == "playpause" then
			if not widget.isCountdown then
				widget.systemStartTime = os.time() - math.floor(widget.time / 1000)

				local startTime = g_clock.millis() - widget.time

				widget.event = e_guarder:cycleEvent(function()
					cycleStopwatch(startTime, widget)
				end, 100, true)
			end

			widget.status = ChronometerStatus.Running
		else
			resetWidgetTime(widget)

			widget.status = ChronometerStatus.Stopped
		end
	else
		if widget.event then
			widget.event:execute()
			e_guarder:release(widget.event)

			widget.event = nil
		end

		resetWidgetTime(widget)

		widget.status = ChronometerStatus.Stopped
	end

	updateWidgetButtons(widget)
end

function _formatTime(millis, isCountdown)
	local roundFunction = isCountdown and math.ceil or math.floor

	millis = roundFunction(millis / 1000)

	local seconds = millis % 60

	millis = (millis - seconds) / 60

	local minutes = millis % 60

	millis = (millis - minutes) / 60

	local hours = millis % 60

	return hours, minutes, seconds
end

function formatWidgetTime(widget, millis)
	local hours, minutes, seconds = _formatTime(millis, widget.isCountdown)

	widget:rchild("hours"):child("text"):setText(string.format("%02d", hours))
	widget:rchild("minutes"):child("text"):setText(string.format("%02d", minutes))
	widget:rchild("seconds"):child("text"):setText(string.format("%02d", seconds))
end

function resetWidgetTime(widget)
	widget:rchild("hours"):child("text"):setText("--")
	widget:rchild("minutes"):child("text"):setText("--")
	widget:rchild("seconds"):child("text"):setText("--")
end

function updateWidgetButtons(widget)
	local status = widget.status
	local playpause = widget:rchild("playpause")
	local stopreset = widget:rchild("stopreset")
	local edit = widget:rchild("edit")

	if status == ChronometerStatus.Stopped then
		playpause:enable()
		playpause:off()
		edit:enable()
		stopreset:on()
	elseif status == ChronometerStatus.Running then
		if widget.isCountdown then
			playpause:disable()
			edit:disable()
		end

		playpause:on()
		stopreset:off()
	elseif status == ChronometerStatus.Paused then
		playpause:enable()
		playpause:off()
		stopreset:on()
	end
end

function toggleChronometerOptions()
	p_chronometerOptions:setVisible(not p_chronometerOptions:isVisible())
	g_settings.set("chronometer-options-visible", p_chronometerOptions:isVisible())
end
