-- chunkname: @/assets/modules/game_notification/notification.klua

local p_notificationHistoryPopup, p_notificationHistory
local p_defaultDuration = 3000
local p_defaultIcon = {
	style = "flat",
	size = "24sp",
	code = "xf0f3",
	color = "#f1b904"
}
local p_opcode = AdditionalExtendedIds.Notification
local p_lastCharacter = ""

function init()
	e_styler = g_styler:fork("notification")
	e_notificationPanel = e_styler:createWidget("NotificationPanel", g_gameRootPanel)
	p_notificationHistoryPopup = e_styler:createWidget("NotificationHistoryPopup", g_gameRootPanel)
	p_notificationHistory = p_notificationHistoryPopup:rchild("notifications")

	connect(p_notificationHistory, "onChildAdd", function()
		p_notificationHistoryPopup:rchild("emptyLabel"):applyTransition("opacity", 0, "500ms")

		local childCount = p_notificationHistory:getChildCount()

		p_notificationHistoryPopup:setText(tr("Notifications") .. " (" .. childCount .. ")")
	end)
	connect(p_notificationHistory, "onChildRemove", function()
		if not p_notificationHistory:hasChildren() then
			p_notificationHistoryPopup:rchild("emptyLabel"):applyTransition("opacity", 1, "500ms")
			p_notificationHistoryPopup:setText(tr("Notifications"))
			modules.game_topmenu.deactivateIcon(getTopMenuButton())
		else
			local childCount = p_notificationHistory:getChildCount()

			p_notificationHistoryPopup:setText(tr("Notifications") .. " (" .. childCount .. ")")

			local hasUnreadNotifications = false

			for child in ivalues(p_notificationHistory:getChildren()) do
				if child:isChecked() then
					hasUnreadNotifications = true

					break
				end
			end

			if not hasUnreadNotifications then
				modules.game_topmenu.deactivateIcon(getTopMenuButton())
			end
		end
	end)

	e_guarder = guarder.new(e_notificationPanel, p_notificationHistoryPopup)

	if not g_app.isMobile() then
		e_guarder:addEvent(function()
			modules.menu_options.registerOptions(tr("Ignored Notifications"), tr("Interface"), e_notificationSettings)
		end)
	end

	g_game.handleExtended(p_opcode, onReceiveOpcode)
	e_guarder:connect(g_game, "onGameStart", loadNotifications)
	e_guarder:connect(g_game, "onGameEnd", offline)
	e_guarder:connect(g_app, "onScheduleRepair", _onScheduleRepair)
	e_guarder:connect(modules.game_notification, "onNotificationReceive", _onReceiveLinkNotification)
end

function terminate()
	if not g_app.isMobile() then
		modules.menu_options.unregisterOptions(tr("Ignored Notifications"), tr("Interface"), e_notificationSettings)
	end

	g_game.unhandleExtended(p_opcode, onReceiveOpcode)
	e_guarder:destroy()
end

function onReceiveOpcode(params)
	if params.type and isNotificationIgnored(params.type, params.profession) then
		return
	end

	newNotification(params)
end

function offline()
	hideNotificationHistory()
	saveNotifications()
end

function loadNotifications()
	local char = g_game.getCharacterName()

	if char == p_lastCharacter then
		return
	end

	p_lastCharacter = char

	clearNotifications(true)

	local notifications = g_settings.getTable("notifications")

	if not table.empty(notifications) and notifications[char] then
		for _, params in ipairs(notifications[char]) do
			params.sound = false

			newNotification(params)
		end
	end
end

function saveNotifications()
	local notifications = g_settings.getTable("notifications")

	notifications = notifications or {}

	local char = g_game.getCharacterName()

	notifications[char] = getSavableNotifications()

	g_settings.set("notifications", notifications)
end

function getNotification(id)
	return e_notificationPanel:child(id) or p_notificationHistory:child(id)
end

function getSavableNotifications()
	local savableNotifications = {}
	local visibleNotifications = e_notificationPanel:getChildren()
	local historyNotifications = p_notificationHistory:getChildren()

	for _, notification in ipairs(visibleNotifications) do
		if not notification.params.temporary then
			table.insert(savableNotifications, notification.params)
		end
	end

	for _, notification in ipairs(historyNotifications) do
		if not notification.params.temporary then
			table.insert(savableNotifications, notification.params)
		end
	end

	return savableNotifications
end

function isNotificationIgnored(notificationType, profession)
	local ignored = g_settings.get("notification-ignore-" .. notificationType)

	if not profession then
		return ignored
	end

	local playerProfession = g_localPlayer.originalProfessionName or "none"

	if ignored == ProfessionNotifications.Others and playerProfession ~= profession then
		return true
	end

	return ignored == ProfessionNotifications.All
end

function dismiss(widget, forward)
	if widget.dismissed then
		return
	end

	local transition = widget:applyTransition("opacity", 0, "300ms")

	transition:setFinishedCallback(function()
		widget:destroy()
	end)

	widget.dismissed = true

	if forward then
		widget:forwardTransitions()
	end
end

function newNotification(params)
	if not params.type or not emit(modules.game_notification, "onNotificationReceive", params) then
		if not params.title or not params.description then
			lWarning("received notification without title or description. type: " .. (params.type or "none"))
		else
			local widget = addNotification(params.title, params.description, params.icon, params.duration, function()
				if params.minimapPosition then
					modules.game_minimap.showPositionOnFullMap(params.minimapPosition)
				else
					local msg = UIMessageBox.displayOkBox("MessageBox", params.icon or p_defaultIcon.code, params.description)

					msg:setDestroyOnLoseFocus(true)
				end
			end, params.sound, params.fixed)

			widget.params = params
		end
	end
end

function addNotificationWidget(widget, duration, callback, sound, fixed)
	if not widget then
		lWarning("trying to add notification widget but no widget was sent")

		return
	end

	e_notificationPanel:raise()
	e_notificationPanel:addChild(widget)
	widget:setCustomState("fixed", fixed or false)

	local dismissWidget = widget:rchild("dismiss")

	connect(dismissWidget, "onClick", function()
		dismiss(widget)
	end)

	widget.dismiss = dismiss

	local titleWidget = widget:rchild("title")
	local titleText = titleWidget:getText()

	if gameutil.formatWidgetTextWithDots(titleWidget, titleText) then
		connect(titleWidget, "onGeometryChange", function()
			gameutil.formatWidgetTextWithDots(titleWidget, titleText)
		end)
	end

	connect(widget, "onClick", function(self)
		if callback then
			callback()
		end

		local transition = self:applyTransition("opacity", 0, "500ms")

		transition:setFinishedCallback(function()
			if self.params and self.params.minimize then
				self:recursiveCancelTransitions()
				self:rchild("timer"):hide()
				addNotificationToHistory(self)
			else
				self:destroy()
			end
		end)
	end)
	widget:setOpacity(0)

	local showTransition = widget:applyTransition("opacity", 1, "500ms")

	duration = duration == nil and p_defaultDuration or duration

	if duration then
		local timerBar = widget:rchild("timer")

		timerBar:setVisible(true)

		local timerTransition = timerBar:applyTransition("width", 6, duration .. "ms")

		timerTransition:pause()
		timerTransition:setFinishedCallback(function()
			local disappearTransition = widget:applyTransition("opacity", 0, "500ms")

			disappearTransition:setFinishedCallback(function()
				addNotificationToHistory(widget)
			end)
		end)
		showTransition:setFinishedCallback(function()
			timerTransition:unpause()
		end)
		connect(widget, "onOnState", function(self, on)
			if on then
				timerTransition:pause()
			else
				timerTransition:unpause()
			end
		end)
	end

	if sound == nil then
		g_game.playInterfaceSound("notification_01")
	elseif not sound then
		-- block empty
	elseif type(sound) == "string" then
		g_game.playInterfaceSound(sound)
	else
		lWarning("wrong notification sound format: %s", type(sound))
	end
end

function addNotificationId(id, title, description, icon, duration, callback, sound, fixed)
	local widget = e_styler:createWidget("NotificationWindow", nil, id)

	widget:setTooltip(description)

	local titleWidget = widget:rchild("title")

	title = title or tr("Notification")

	titleWidget:setText(title)

	local descriptionWidget = widget:rchild("description")

	if description and gameutil.formatWidgetTextWithDots(descriptionWidget, description) then
		connect(widget, "onGeometryChange", function()
			gameutil.formatWidgetTextWithDots(descriptionWidget, description)
		end)
	end

	local iconSource = p_defaultIcon.size
	local iconSize
	local iconWidget = widget:rchild("icon")

	if icon and type(icon) == "table" then
		iconSize = icon.size or iconSize

		if icon.source then
			iconSource = icon.source
		else
			icon.style = icon.style or p_defaultIcon.style
			icon.size = icon.size or p_defaultIcon.size
			icon.code = icon.code or p_defaultIcon.code
			iconSource = gameutil.formatIcon(icon)
		end
	else
		icon = {
			style = p_defaultIcon.style,
			size = p_defaultIcon.size,
			code = icon or p_defaultIcon.code
		}
		iconSource = gameutil.formatIcon(icon)
	end

	iconSize = dpunittopixels(iconSize)

	iconWidget:setIconSize({
		width = iconSize,
		height = iconSize
	})
	iconWidget:setIconColor(icon.color or p_defaultIcon.color)
	iconWidget:setIconSource(iconSource)
	addNotificationWidget(widget, duration, callback, sound, fixed)

	return widget
end

function addNotification(title, description, icon, duration, callback, sound, fixed)
	return addNotificationId(nil, title, description, icon, duration, callback, sound, fixed)
end

function addNotificationToHistory(widget)
	p_notificationHistory:addChild(widget)
	widget:change()
	widget:applyTransition("opacity", 1, "500ms")

	local timerBar = widget:rchild("timer")

	timerBar:setVisible(false)

	if not widget.params then
		lWarning("added notification without parameters to history")
	elseif widget.params.notSaveInHistory then
		dismiss(widget, true)

		return
	elseif widget.params.minimize then
		widget.params.minimize = nil
	end

	local pinWidget = widget:rchild("pin")

	if pinWidget then
		pinWidget:setVisible(widget.params and not widget.params.temporary)
	end

	local timeLapsed = widget:rchild("timeLapsed")

	if timeLapsed then
		local nowEvent = e_timeLapsedTexts[TimeLapsedEvent.Now]

		widget.notificationStartTime = g_clock.seconds()

		if type(nowEvent.text) == "string" then
			timeLapsed:setText(nowEvent.text)
		else
			timeLapsed:setText(nowEvent.text(0))
		end

		widget.nextEvent = type(nowEvent.nextEvent) == "function" and nowEvent.nextEvent(0) or nowEvent.nextEvent

		local registerNextEvent

		function registerNextEvent()
			local nowEvent = e_timeLapsedTexts[widget.nextEvent]
			local time = g_clock.seconds() - widget.notificationStartTime

			if type(nowEvent.text) == "string" then
				timeLapsed:setText(nowEvent.text)
			else
				timeLapsed:setText(nowEvent.text(time))
			end

			widget.nextEvent = type(nowEvent.nextEvent) == "function" and nowEvent.nextEvent(time) or nowEvent.nextEvent
			widget.timeLapsedEvent = e_guarder:scheduleEvent(registerNextEvent, nowEvent.nextEventDelay)
		end

		widget.timeLapsedEvent = e_guarder:scheduleEvent(registerNextEvent, nowEvent.nextEventDelay)

		connect(widget, "onDestroy", function()
			e_guarder:release(widget.timeLapsedEvent)
		end)
	end

	if not p_notificationHistory:isVisible() then
		markUnreadNotification(widget)
	end
end

function clearNotifications(forward)
	local function clear(children)
		for _, notification in ipairs(children) do
			dismiss(notification, forward)
		end
	end

	clear(e_notificationPanel:getChildren())
	clear(p_notificationHistory:getChildren())
	modules.game_topmenu.deactivateIcon(getTopMenuButton())
end

function showNotificationHistory()
	local notificationButton = getTopMenuButton()

	p_notificationHistoryPopup:setPosition({
		x = notificationButton:getX(),
		y = notificationButton:getY() + notificationButton:getHeight() + dpunittopixels("20sp")
	})
	p_notificationHistoryPopup:raiseActivate()
	notificationButton:setOn(true)
	modules.game_topmenu.deactivateIcon(notificationButton)
end

function markUnreadNotification(widget)
	if widget:getParent() ~= p_notificationHistory then
		return
	end

	widget:check()

	local markRead

	function markRead(self, visible)
		if visible then
			self:uncheck()
			disconnect(self, "onVisibilityChange", markRead)
			modules.game_topmenu.deactivateIcon(getTopMenuButton())
		end
	end

	if p_notificationHistoryPopup:isVisible() then
		local guarder = widget:createOrGetGuarder()

		guarder:scheduleEvent(function()
			markRead(widget, true)
		end, 2000)
	else
		connect(widget, "onVisibilityChange", markRead)
		modules.game_topmenu.activateIcon(getTopMenuButton())
	end
end

function hideNotificationHistory()
	if not p_notificationHistoryPopup then
		return
	end

	p_notificationHistoryPopup:hide()
	getTopMenuButton():setOn(false)
end

function toggleNotificationHistory()
	if p_notificationHistoryPopup:isVisible() then
		hideNotificationHistory()
	else
		showNotificationHistory()
	end
end

function getTopMenuButton()
	return modules.game_topmenu.getButton("notificationButton")
end

function _onScheduleRepair(reason)
	if not g_game.isOnline() or g_game.isWatching() or getNotification("repair-scheduled") then
		return
	end

	local function callback()
		local function yesCallback()
			if not g_app.hasStartupOption("-no-restart") then
				g_app.setAutoRestart(true)
			end

			g_app.quit()
		end

		local messageBox = UIMessageBox.displayYesNoBox("MessageBox", "xf071", tr("The repair tool was scheduled for the next startup because the following error has occurred: \n%s \n\nDo you want to restart your client now?", reason), yesCallback)

		messageBox:setDestroyOnLoseFocus(true)
	end

	local params = {
		type = "repair-scheduled",
		temporary = true,
		title = tr("Scheduled Repair"),
		description = tr("An error was detected.")
	}
	local notification = addNotificationId(params.type, params.title, params.description, "xf6e3", 10000, callback)

	notification.params = params
end

function _onReceiveLinkNotification(params)
	if params.type ~= "link" then
		return
	end

	_addLinkNotification(params)

	return true
end

function _addLinkNotification(params)
	local id = string.format("%s-%s-%s", params.type, params.title, params.link)
	local notification = getNotification(id)

	if notification then
		notification:dismiss(true)
	end

	local function callback()
		local linkOpened = false

		local function yesFunc()
			g_platform.openUrl(params.link)

			linkOpened = true
		end

		local msgBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", params.message, yesFunc)

		msgBox:setDestroyOnLoseFocus(true)
		connect(msgBox, "onDestroy", function()
			if params.duration == false and not linkOpened then
				_addLinkNotification(params)
			end
		end)
	end

	notification = addNotificationId(id, params.title, params.description, params.icon, params.duration, callback, nil, params.duration == false)
	notification.params = params
end
