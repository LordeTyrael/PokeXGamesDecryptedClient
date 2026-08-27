-- chunkname: @/assets/modules/game_console/console.klua

e_messageHistory = {}
e_currentMessageIndex = 0
e_ignoredChannels = {}
e_filters = {}
e_requestedChannels = {}
e_requestedOwnChannel = false

local s_consolePosition, s_consoleSize, p_hideChatNotification
local p_legacy = false
local p_legacySetupDone
local p_chatStatus = ChatStatus.Hidden
local p_lastCharacter
local p_ignoreSettings = {
	players = {}
}

function init()
	e_styler = g_styler:fork("console")

	e_styler:import("violationwindow")
	e_styler:import("ignorewindow")
	e_styler:import("channelswindow")
	e_styler:import("emoticonswindow")

	e_consoleWindow = e_styler:createWidget("ConsoleWindow", g_gameRootPanel)
	e_consolePanel = e_styler:createWidget("ConsolePanel", e_consoleWindow)
	e_consoleTextEdit = e_consolePanel:getChildById("consoleTextEdit")

	local consoleContentPanel = e_consolePanel:getChildById("consoleContentPanel")

	e_consoleTabBar = e_consolePanel:getChildById("consoleTabBar")

	e_consoleTabBar:setContentWidget(consoleContentPanel)

	e_channels = {}
	e_consoleUnreadNotification = e_styler:createWidget("ConsoleUnreadNotification", e_consoleWindow)
	e_consolePreviewPanel = e_styler:createWidget("ConsolePreviewPanel", e_consoleWindow)

	e_consolePreviewPanel:setId("e_consolePreviewPanel")

	function e_consoleTextEdit:onKeyPress(keyCode, keyboardModifiers)
		if not g_keyboard.isOnlyCtrlPressed() or keyCode ~= Key.C then
			return false
		end

		if self:hasSelection() then
			return false
		end

		local tab = e_consoleTabBar:getCurrentTab()

		if not tab then
			return false
		end

		local consoleBuffer = tab.tabPanel:getChildById("consoleBuffer")

		if not consoleBuffer then
			return false
		end

		local selection = consoleBuffer.selectionText

		if not selection or #selection == 0 then
			return false
		end

		g_window.setClipboardText(selection)

		return true
	end

	connect(e_consoleTextEdit, "onFocusChange", function(self, focused)
		if p_legacy then
			setActive(focused, true)
		end
	end)
	e_consoleWindow:bindKeyDown("Ctrl+E", removeCurrentTab)
	e_consoleWindow:bindKeyDown("Tab", function()
		modules.game_console.navigateTab(1)
	end)
	e_consoleWindow:bindKeyDown("Shift+Tab", function()
		modules.game_console.navigateTab(-1)
	end)
	connect(e_consoleWindow, "onFocusChange", function(self, focused)
		setActive(focused, true)
	end)
	connect(e_consoleWindow, "onGeometryChange", _onConsoleGeometryChange)
	e_styler:createWidget("EmoticonsWindow", g_rootWidget)
	connect(e_emoticonsPopup, "onEscape", function(self)
		self:hide()
	end)

	local emoticonsPanel = e_emoticonsPopup:rchild("emoticonsPanel")

	for _, emoticon in ipairs(e_emoticons) do
		local emoticonWidget = e_styler:createWidget("EmoticonWidget", e_emoticonsPopup)

		emoticonWidget:setImageSource("/assets/images_ui/game/emoticons/" .. emoticon.name)

		local command = "!" .. (emoticon.command or emoticon.name)

		emoticonWidget:setTooltip(command)
		connect(emoticonWidget, "onClick", function()
			g_game.talk(command)
			toggleEmoticonPopup()
		end)
	end

	e_prevChannelButton = e_consolePanel:child("prevChannelButton")
	e_nextChannelButton = e_consolePanel:child("nextChannelButton")

	e_consoleTabBar:setNavigation(e_prevChannelButton, e_nextChannelButton)

	e_consoleTabBar.onSelectionChange = onTabChange
	e_guarderEvents = guarder.new()
	e_guarder = guarder.new(e_guarderEvents, e_consoleWindow, e_emoticonsPopup)

	e_guarder:connect(g_game, "onTalk", onTalk)
	e_guarder:connect(g_game, "onChannelList", onChannelList)
	e_guarder:connect(g_game, "onOpenChannel", onOpenChannel)
	e_guarder:connect(g_game, "onOpenPrivateChannel", onOpenPrivateChannel)
	e_guarder:connect(g_game, "onOpenOwnPrivateChannel", onOpenOwnPrivateChannel)
	e_guarder:connect(g_game, "onCloseChannel", onCloseChannel)
	e_guarder:connect(g_game, "onRuleViolationChannel", onRuleViolationChannel)
	e_guarder:connect(g_game, "onRuleViolationRemove", onRuleViolationRemove)
	e_guarder:connect(g_game, "onRuleViolationCancel", onRuleViolationCancel)
	e_guarder:connect(g_game, "onRuleViolationLock", onRuleViolationLock)
	e_guarder:connect(g_game, "onLegacyInterfaceChange", updateLegacyStatus)
	e_guarder:connect(g_game, "onGameStart", online)
	e_guarder:connect(g_game, "onGameEnd", offline)
	e_guarder:connect(g_game, "onWatchStart", onWatchStart)
	e_guarder:connect(g_game, "onWatchEnd", onWatchEnd)
	e_guarder:connect(g_gameRootPanel, "onGeometryChange", _onWindowGeometryChange)
	e_guarder:connect(g_gameRootPanel:child("gameBottomPanel"), "onFocusChange", function(self, focused)
		if not focused then
			setActive(false, true)
		end
	end)
	e_guarder:addEvent(function()
		modules.menu_options.registerOptions(tr("Chat"), tr("Game"), p_settings)
	end)
	load()
	setActive(false)
	updateLegacyStatus(modules.menu_game.isLegacyInterface())

	if g_game.isOnline() then
		online()
	end
end

function terminate()
	save()

	if g_game.isOnline() then
		clear()
	end

	e_guarder:destroy()
	modules.menu_options.unregisterOptions(tr("Chat"), tr("Game"), p_settings)
end

function save()
	local settings = g_settings.getTable("game_console") or {}

	settings.messageHistory = e_messageHistory

	if p_legacy then
		settings.position = s_consolePosition
		settings.size = s_consoleSize
	else
		settings.position = e_consoleWindow:getPosition()
		settings.size = e_consoleWindow:getSize()
	end

	g_settings.set("game_console", settings)
	saveIgnoreSettings()
end

function load()
	local settings = g_settings.getTable("game_console")

	if settings then
		e_messageHistory = settings.messageHistory or {}
		s_consolePosition = settings.position
		s_consoleSize = settings.size
	else
		s_consolePosition = getConsoleDefaultPos()
	end

	e_consoleWindow:setPosition(s_consolePosition)

	if s_consoleSize then
		e_consoleWindow:setSize(s_consoleSize)
	end

	loadIgnoreSettings()
end

function onTabChange(tabBar, tab)
	if tab == e_defaultTab or tab == e_serverTab then
		e_consolePanel:getChildById("closeChannelButton"):disable()
	else
		e_consolePanel:getChildById("closeChannelButton"):enable()
	end

	if tab then
		tab.blinking = nil
		tab.unread = nil

		updateArrowsNotification()
	end
end

function clear()
	local lastChannelsOpen = g_settings.getTable("lastChannelsOpen") or {}
	local char = g_game.getCharacterName()
	local savedChannels = {}

	savedChannels.channels = {}

	for channelId, channelName in pairs(e_channels) do
		if type(channelId) == "number" then
			g_game.leaveChannel(channelId)

			savedChannels.channels[channelName] = channelId
		end
	end

	local removeTabs = {}

	savedChannels.settings = {}

	for i, tab in pairs(e_consoleTabBar:getTabs()) do
		local tabId = tab:getId()

		if tabId:ends("'...") and e_channels[tabId] == tabId then
			table.insert(removeTabs, tabId)
		else
			local tabSettings = {}

			tabSettings.id = tabId
			tabSettings.hidePreview = tab.hidePreview
			tabSettings.showNotification = tab.showNotification

			if tabId ~= tab:getText() then
				tabSettings.name = tab:getText()
			end

			table.insert(savedChannels.settings, tabSettings)
		end
	end

	for tab in ivalues(removeTabs) do
		e_consoleTabBar:removeTab(tab)
	end

	lastChannelsOpen[char] = savedChannels

	g_settings.set("lastChannelsOpen", lastChannelsOpen)

	if e_violationReportTab then
		e_consoleTabBar:removeTab(e_violationReportTab)

		e_violationReportTab = nil
	end

	e_consoleTextEdit:clearText()
	e_guarderEvents:releaseAll()

	if e_violationWindow then
		e_guarder:release(e_violationWindow)
	end

	if e_channelsWindow then
		e_guarder:release(e_channelsWindow)
	end

	if e_consoleUnreadNotification:isOn() then
		e_consoleUnreadNotification:off()
	end

	local ruleViolationTab = getRuleViolationsTab()

	if ruleViolationTab then
		local panel = e_consoleTabBar:getTabPanel(ruleViolationTab)
		local consoleBuffer = panel:getChildById("consoleBuffer")

		consoleBuffer:destroyChildren()
	end

	p_lastCharacter = char

	clearPreviewMessages()
end

function clearSelection(consoleBuffer)
	if not g_app.isMobile() then
		for _, label in pairs(consoleBuffer:getChildren()) do
			label:clearSelection()
		end
	end

	consoleBuffer.selectionText = nil
	consoleBuffer.selection = nil
end

function clearChannel()
	e_consoleTabBar:getCurrentTab().tabPanel:getChildById("consoleBuffer"):destroyChildren()
end

function copyChannel()
	local children = e_consoleTabBar:getCurrentTab().tabPanel:getChildById("consoleBuffer"):getChildren()
	local text = ""

	for _, child in ipairs(children) do
		text = text .. child:getText() .. "\n"
	end

	g_window.setClipboardText(text)
end

function setTextEditText(text)
	e_consoleTextEdit:setText(text)
	e_consoleTextEdit:moveCursorTextEnd()
end

function isRuleViolationReportOpen()
	return e_violationReportTab ~= nil
end

function openPlayerReportRuleViolationChannel(reason, description, categoryId)
	local text = tr("Reason: %s, Description: %s", reason, description)

	modules.game_report.openReport(text, categoryId)

	e_violationReportTab = addTab(tr("Report"), false)

	addTabText(tr("Please, wait patiently for a gamemaster to reply. The estimated time is 10 to 15 minutes, but this period can be extended on busy days. We appreciate your understanding."), SpeakTypesSettings.privateRed, e_violationReportTab)
	addTabText(applyMessagePrefixies(g_game.getCharacterName(), g_localPlayer:getLevel(), text), SpeakTypesSettings.channelYellow, e_violationReportTab, g_game.getCharacterName())

	e_violationReportTab.locked = true
end

function addTab(name, focus)
	local tab = getTab(name)

	if tab then
		if focus == nil then
			focus = true
		end
	else
		tab = e_consoleTabBar:addTab(name, nil, processChannelTabMenu)

		tab:bindMouseDown(MouseButton.Right, processChannelTabMenu)
		connect(tab, "onFocusChange", function()
			tab:forwardTransitions()
			tab:off()
		end)
	end

	if focus then
		e_consoleTabBar:selectTab(tab)
	end

	return tab
end

function removeTab(tab)
	if type(tab) == "string" then
		tab = e_consoleTabBar:getTab(tab)
	end

	if tab == nil then
		return
	end

	if tab == e_defaultTab or tab == e_serverTab then
		return
	end

	if tab == e_violationReportTab then
		g_game.cancelRuleViolation()

		e_violationReportTab = nil
	elseif tab.violationChatName and not tab.locked then
		g_game.closeRuleViolation(tab.violationChatName)
	elseif tab.channelId then
		for k, v in pairs(e_channels) do
			if k == tab.channelId then
				e_channels[k] = nil
			end
		end

		g_game.leaveChannel(tab.channelId)
	elseif tab:getText() == "NPCs" then
		g_game.closeNpcChannel()
	end

	e_consoleTabBar:removeTab(tab)
	updateArrowsNotification()
end

function removeCurrentTab()
	removeTab(e_consoleTabBar:getCurrentTab())
end

function getTab(name)
	local tab = e_consoleTabBar:getTab(name)

	if not tab then
		for itab in ivalues(e_consoleTabBar.contentWidget:getChildren()) do
			if name == itab:getText() then
				tab = itab

				break
			end
		end
	end

	return tab
end

function renameTab(tab, name)
	local function renameFunction(name)
		if name == "" then
			name = tab:getId()
		end

		tab:setText(name)
		tab:setWidth(tab:getTextSize().width + tab:getPaddingLeft() + tab:getPaddingRight())
		updateArrowsNotification()
	end

	if not name then
		local inputBox = UIInputBox.displayTextInputBox("InputBox", tr("Rename tab"), tab:getId(), renameFunction)

		inputBox:setDestroyOnLoseFocus(true)
		connect(inputBox, "onDestroy", function()
			e_guarder:remove(inputBox)
		end)
		e_guarder:acquire(inputBox)
	else
		renameFunction(name)
	end
end

function getChannelTab(channelId)
	local channel = e_channels[channelId]

	if channel then
		return getTab(channel)
	end

	return nil
end

function getRuleViolationsTab()
	if e_violationsChannelId then
		return getChannelTab(e_violationsChannelId)
	end

	return nil
end

function getCurrentTab()
	return e_consoleTabBar:getCurrentTab()
end

function getConsoleDefaultPos()
	return {
		x = dpunittopixels("10sp"),
		y = g_window.getHeight() - e_consoleWindow:getHeight() - dpunittopixels(g_app.isMobile() and "5sp" or "55sp")
	}
end

function getConsolePanel()
	return e_consolePanel
end

function getConsoleTextEdit()
	return e_consoleTextEdit
end

function getConsoleWindow()
	return e_consoleWindow
end

function getCleanName(name)
	if name and string.find(name, "%(") and string.find(name, "%)") then
		name = string.gsub(name, "%(.+%)", "")
		name = string.trim(name)
	end

	return name
end

function addChannel(name, id)
	e_channels[id] = name

	local focus = e_requestedChannels[id] or e_requestedOwnChannel

	if focus then
		setActive(true)

		e_requestedChannels[id] = nil
		e_requestedOwnChannel = false
	elseif not e_ignoredChannels[id] then
		addPreviewText(tr("Channel joined."), SpeakTypesSettings.channelWhite, name)
	end

	e_ignoredChannels[id] = nil

	local tab = getTab(name)

	if not tab then
		tab = addTab(name, focus)
	elseif focus then
		e_consoleTabBar:selectTab(tab)
	end

	if focus then
		sendChannelIntroduction(name, id)
	end

	tab.channelId = id

	return tab
end

function addPrivateChannel(receiver)
	setActive(true)

	e_channels[receiver] = receiver

	local tab = getTab(receiver)

	if not tab then
		tab = addTab(receiver, true)
	else
		e_consoleTabBar:selectTab(tab)
	end

	_parseAntiTheftMessage(tab, receiver)

	return tab
end

function addPrivateText(text, speaktype, name, isPrivateCommand, creatureName, receiverName, fromPlayerLevel)
	local focus = false

	if speaktype.npcChat then
		name = "NPCs"
		focus = true
	end

	local privateTab = getTab(name)

	if privateTab == nil then
		if not g_settings.getBoolean("autoOpenPrivateChannel") and not focus or isPrivateCommand and not privateTab then
			privateTab = e_defaultTab
		else
			privateTab = addTab(name, focus)
			e_channels[name] = name

			_parseAntiTheftMessage(privateTab, name, fromPlayerLevel)
		end

		privateTab.npcChat = speaktype.npcChat
	elseif focus then
		e_consoleTabBar:selectTab(privateTab)
	end

	addTabText(text, speaktype, privateTab, creatureName, receiverName)
end

function addText(text, speaktype, tabName, creatureName)
	if text == "You will receive your bless back when you lose the current one." or text == "You will receive your bless plus back when you lose the current one." then
		return
	end

	local tab = getTab(tabName)

	if tab ~= nil then
		addTabText(text, speaktype, tab, creatureName)
	end
end

function addPreviewText(text, speaktype, tab, receiverName)
	if tab.hidePreview or speaktype.hidePreview or speaktype.screenTarget or g_settings.getBoolean("hideChatPreview") then
		return
	end

	if g_settings.getBoolean("showPrivateMessagesOnScreen") and speaktype.speakType == SpeakTypesSettings.private.speakType then
		return
	end

	local previewLabel = e_styler:createWidget("ConsolePreviewLabel", e_consolePreviewPanel)

	previewLabel:setId("consolePreviewLabel" .. e_consolePreviewPanel:getChildCount())

	local previewText = "[%s] %s"

	if speaktype == SpeakTypesSettings.private then
		previewText = previewText:format(tr("Private"), text)
	elseif speaktype == SpeakTypesSettings.privatePlayerToPlayer then
		previewText = previewText:format(tr("To %s", receiverName), text)
	else
		previewText = previewText:format(type(tab) == "string" and tab or tab:getText(), text)
	end

	previewLabel:setText(previewText)
	previewLabel:setColor(speaktype.color)
	e_guarder:scheduleEvent(function()
		if previewLabel:isDestroyed() then
			return
		end

		local transitionEffect = previewLabel:applyTransition("opacity", 0, "1000ms")

		transitionEffect:setFinishedCallback(function()
			previewLabel:destroy()
		end)
	end, 5000)
end

function addTabText(text, speaktype, tab, creatureName, receiverName)
	if not tab or tab.locked or not text or #text == 0 then
		return
	end

	addPreviewText(text, speaktype, tab, receiverName)

	if g_settings.getBoolean("showTimestampsInChat") then
		text = os.date("%H:%M") .. " " .. text
	end

	local panel = e_consoleTabBar:getTabPanel(tab)
	local consoleBuffer = panel:getChildById("consoleBuffer")
	local label = e_styler:createWidget("ConsoleLabel", consoleBuffer)

	label:setId("consoleLabel" .. consoleBuffer:getChildCount())
	label:setText(text)
	label:setColor(speaktype.color)

	if e_consoleTabBar:getCurrentTab() ~= tab then
		e_consoleTabBar:blinkTab(tab, 6)

		tab.blinking = true

		updateArrowsNotificationForTab(tab)
	end

	local localPlayerName = gameutil.isDevServer() and g_localPlayer:getName() or g_game.getCharacterName()
	local isLoginMessage = (tab == e_defaultTab or tab == e_serverTab) and e_guarder:isAcquired("ignore-login-notification")

	if getCleanName(creatureName) ~= localPlayerName and not isLoginMessage then
		tab.unread = not tab:isFocused() or not not isConsoleHidden()

		if tab.unread and isTabNotificationOn(tab) then
			updateUnreadNotification(not tab.hidePreview and 6000 or nil)
		end
	end

	label.name = creatureName

	function consoleBuffer:onMouseUp(mousePos, mouseButton)
		processMessageMenu(mousePos, mouseButton, nil, nil, nil, tab)
	end

	function label:onMouseUp(mousePos, mouseButton)
		processMessageMenu(mousePos, mouseButton, creatureName, text, self, tab)
	end

	function label:onMouseDown(mousePos, button)
		if button == MouseButton.Left then
			clearSelection(consoleBuffer)
		end
	end

	function label:onDragEnter(mousePos)
		clearSelection(consoleBuffer)
		setActive(true, true)

		return true
	end

	function label:onDragLeave(droppedWidget, mousePos)
		if not consoleBuffer.selection then
			return true
		end

		local text = {}

		for selectionChild = consoleBuffer.selection.first, consoleBuffer.selection.last do
			local label = self:getParent():getChildByIndex(selectionChild)

			if label then
				table.insert(text, label:getSelection())
			end
		end

		consoleBuffer.selectionText = table.concat(text, "\n")

		return true
	end

	function label:onDragMove(mousePos, mouseMoved)
		local parent = self:getParent()
		local parentRect = parent:getPaddingRect()
		local selfIndex = parent:getChildIndex(self)
		local child = parent:getChildByPos(mousePos)

		if not child then
			if mousePos.y < self:getY() then
				for index = selfIndex - 1, 1, -1 do
					local label = parent:getChildByIndex(index)

					if label:getY() + label:getHeight() > parentRect.y then
						if mousePos.y >= label:getY() and mousePos.y <= label:getY() + label:getHeight() or index == 1 then
							child = label

							break
						end
					else
						child = parent:getChildByIndex(index + 1)

						break
					end
				end
			elseif mousePos.y > self:getY() + self:getHeight() then
				for index = selfIndex + 1, parent:getChildCount() do
					local label = parent:getChildByIndex(index)

					if label:getY() <= parentRect.y + parentRect.height then
						if mousePos.y >= label:getY() and mousePos.y <= label:getY() + label:getHeight() or index == parent:getChildCount() then
							child = label

							break
						end
					else
						child = parent:getChildByIndex(index - 1)

						break
					end
				end
			else
				child = self
			end
		end

		if not child then
			return false
		end

		local childIndex = parent:getChildIndex(child)

		clearSelection(consoleBuffer)

		local textBegin = self:getTextPos(self:getLastLeftClickPosition())
		local textPos = self:getTextPos(mousePos)

		self:setSelection(textBegin, textPos)

		consoleBuffer.selection = {
			first = math.min(selfIndex, childIndex),
			last = math.max(selfIndex, childIndex)
		}

		if child ~= self then
			for selectionChild = consoleBuffer.selection.first + 1, consoleBuffer.selection.last - 1 do
				local label = parent:getChildByIndex(selectionChild)

				if label then
					label:selectAll()
				end
			end

			local textPos = child:getTextPos(mousePos)

			if selfIndex < childIndex then
				child:setSelection(0, textPos)
			else
				child:setSelection(string.len(child:getText()), textPos)
			end
		end

		return true
	end

	if consoleBuffer:getChildCount() > MAX_LINES_GM or not g_game.isGM() and consoleBuffer:getChildCount() > MAX_LINES then
		consoleBuffer:getFirstChild():destroy()
	end
end

function removeTabLabelByName(tab, name)
	local panel = e_consoleTabBar:getTabPanel(tab)
	local consoleBuffer = panel:getChildById("consoleBuffer")

	for _, label in pairs(consoleBuffer:getChildren()) do
		if label.name == name then
			label:destroy()
		end
	end
end

function processChannelTabMenu(tab, mousePos, mouseButton)
	local menu = e_styler:createWidget("PopupMenu")

	if tab ~= e_defaultTab and tab ~= e_serverTab then
		menu:addOption(tr("Close"), function()
			removeTab(tab)
		end)
	end

	menu:addOption(tr("Rename"), function()
		renameTab(tab)
	end)

	if not isLegacyConsole() then
		if tab.hidePreview then
			menu:addOption(tr("Show preview messages"), function()
				tab.hidePreview = false
			end)
		else
			menu:addOption(tr("Hide preview messages"), function()
				tab.hidePreview = true
			end)
		end

		if not p_hideChatNotification then
			if not isTabNotificationOn(tab) then
				menu:addOption(tr("Show messages notification"), function()
					tab.showNotification = true
				end)
			else
				menu:addOption(tr("Hide messages notification"), function()
					tab.showNotification = false
				end)
			end
		end
	end

	if e_consoleTabBar:getCurrentTab() == tab then
		menu:addSeparator()
		menu:addOption(tr("Clear messages"), function()
			clearChannel()
		end)
		menu:addOption(tr("Copy all"), function()
			copyChannel()
		end)
	end

	menu:display(mousePos)
end

function processMessageMenu(mousePos, mouseButton, creatureName, text, label, tab)
	if mouseButton == MouseButton.Right then
		local menu = e_styler:createWidget("PopupMenu")

		if creatureName and string.find(creatureName, "%(") and string.find(creatureName, "%)") then
			creatureName = string.gsub(creatureName, "%(.+%)", "")
			creatureName = string.trim(creatureName)
		end

		if creatureName and #creatureName > 0 then
			if creatureName ~= g_game.getCharacterName() then
				menu:addOption(tr("Message to %s", creatureName), function()
					g_game.openPrivateChannel(creatureName)
				end)

				if not g_game.isWatching() and not g_localPlayer:hasVip(creatureName) then
					menu:addOption(tr("Add to friends list"), function()
						g_game.addVip(creatureName)
					end)
				end

				if getOwnPrivateTab() then
					menu:addSeparator()
					menu:addOption(tr("Invite to private chat"), function()
						g_game.inviteToOwnChannel(creatureName)
					end)
					menu:addOption(tr("Exclude from private chat"), function()
						g_game.excludeFromOwnChannel(creatureName)
					end)
				end

				if isIgnored(creatureName) then
					menu:addOption(tr("Unignore") .. " " .. creatureName, function()
						removeIgnoredPlayer(creatureName)
					end)
				else
					menu:addOption(tr("Ignore") .. " " .. creatureName, function()
						addIgnoredPlayer(creatureName)
					end)
				end

				if (g_localPlayer:isTutor() or g_game.isGM()) and modules.game_report then
					menu:addOption(tr("Silence %s", creatureName), function()
						modules.game_report.tutorBan(creatureName, nil, text, tab:getId())
					end)
				end

				if modules.game_community then
					menu:addOption(tr("View profile"), function()
						modules.game_community.viewProfile(creatureName)
					end)
				end

				menu:addSeparator()
			end

			menu:addOption(tr("Copy name"), function()
				g_window.setClipboardText(creatureName)
			end)
		end

		local consoleBuffer = tab.tabPanel:getChildById("consoleBuffer")

		if consoleBuffer then
			local selection = consoleBuffer.selectionText

			if label and selection and #selection > 0 then
				menu:addOption(tr("Copy") .. " (Ctrl+C)", function()
					g_window.setClipboardText(selection)
				end)
			end
		end

		if text then
			menu:addOption(tr("Copy message"), function()
				g_window.setClipboardText(text)
			end)
		end

		menu:addOption(tr("Copy all"), function()
			copyChannel()
		end)

		if tab.violations and creatureName then
			menu:addSeparator()
			menu:addOption(tr("Assist %s", creatureName), function()
				processViolation(creatureName, text)
			end)
		end

		menu:display(mousePos)
	end
end

function toggleChat()
	setActive(p_chatStatus == ChatStatus.Hidden)
end

function sendCurrentMessageAndToggle()
	if p_chatStatus == ChatStatus.Hidden or not e_consoleTextEdit:isFocused() then
		setActive(true)

		return
	end

	sendCurrentMessage()

	if not isAlwaysActive() then
		setActive(false)
	end
end

function sendCurrentMessage(sendAndToggle)
	if p_chatStatus == ChatStatus.Hidden or not e_consoleTextEdit:isFocused() then
		setActive(true)

		return
	end

	local message = e_consoleTextEdit:getText()
	local email = g_account:getEmail()

	if message:find(g_account:getNumber()) or message:find(g_account:getPassword(), 1, true) or email and message:find(email, 1, true) then
		g_game.displayYesNoBox(tr("Your message contains your password, email or account number.\nAre you sure you want to send it?"), function()
			sendMessage(message)
			e_consoleTextEdit:clearText()
		end)

		return
	end

	if #message == 0 then
		if p_chatStatus ~= ChatStatus.Hidden then
			setActive(false)
		end

		return
	end

	e_consoleTextEdit:clearText()
	sendMessage(message)
end

function addFilter(filter)
	table.insert(e_filters, filter)
end

function removeFilter(filter)
	table.removevalue(e_filters, filter)
end

function sendMessage(message, tab)
	local tab = tab or getCurrentTab()

	if not tab then
		return
	end

	for k, func in pairs(e_filters) do
		if func(message) then
			return true
		end
	end

	local name = tab:getId()

	if tab == e_serverTab or tab == getRuleViolationsTab() then
		tab = e_defaultTab
		name = e_defaultTab:getId()
	end

	local channel = tab.channelId
	local originalMessage = message
	local chatCommandSayMode, chatCommandPrivate, chatCommandPrivateReady, chatCommandMessage

	chatCommandMessage = message:match("^%#y (.*)")

	if chatCommandMessage ~= nil then
		chatCommandSayMode = "yell"
		channel = 0
		message = chatCommandMessage
	end

	local chatCommandMessage = message:match("^%#w (.*)")

	if chatCommandMessage ~= nil then
		chatCommandSayMode = "whisper"
		message = chatCommandMessage
		channel = 0
	end

	local chatCommandMessage = message:match("^%#s (.*)")

	if chatCommandMessage ~= nil then
		chatCommandSayMode = "say"
		message = chatCommandMessage
		channel = 0
	end

	local spellCommandMessage = message:match("^m[0-9]+$")

	if spellCommandMessage ~= nil and #message <= 3 or message == "h1" or message == "h2" then
		chatCommandSayMode = "say"
		channel = 0
	end

	local findIni, findEnd, chatCommandInitial, chatCommandPrivate, chatCommandEnd, chatCommandMessage = message:find("([%*%@])(.+)([%*%@])(.*)")

	if findIni == 1 and chatCommandInitial == chatCommandEnd then
		chatCommandPrivateRepeat = false

		if chatCommandInitial == "*" then
			setTextEditText("*" .. chatCommandPrivate .. "* ")
		end

		message = chatCommandMessage:trim()
		chatCommandPrivateReady = true
	end

	message = message:gsub("^(%s*)(.*)", "%2")

	if #message == 0 then
		return
	end

	e_currentMessageIndex = 0

	if #e_messageHistory == 0 or e_messageHistory[#e_messageHistory] ~= originalMessage then
		table.insert(e_messageHistory, originalMessage)

		if #e_messageHistory > MAX_HISTORY then
			table.remove(e_messageHistory, 1)
		end
	end

	if message == "!pokestop" then
		return modules.game_pokemon.pokeStop()
	elseif g_game.isGM() and message == "/notation" and modules.game_ruleviolation then
		e_guarder:addEvent(function()
			modules.game_ruleviolation.toggle()
		end)

		return true
	elseif (g_localPlayer:isTutor() or g_game.isGM()) and message:starts("/tban") and modules.game_report then
		e_guarder:addEvent(function()
			local params = message:sub(6, #message):explode(";")

			modules.game_report.tutorBan(params[1], params[2])
		end)

		return true
	end

	local speaktypedesc

	if (channel or tab == e_defaultTab) and not chatCommandPrivateReady then
		if tab == e_defaultTab then
			speaktypedesc = chatCommandSayMode or SayModes[e_consolePanel:getChildById("sayModeButton").sayMode].speakTypeDesc

			if speaktypedesc ~= "say" then
				sayModeChange(2)
			end
		else
			speaktypedesc = chatCommandSayMode or "channelYellow"
		end

		g_game.talkChannel(SpeakTypesSettings[speaktypedesc].speakType, channel, message)

		return
	else
		local isPrivateCommand = false
		local priv = true
		local tabname = name

		if chatCommandPrivateReady then
			speaktypedesc = "privatePlayerToPlayer"
			name = chatCommandPrivate
			isPrivateCommand = true
		elseif tab.npcChat then
			speaktypedesc = "privatePlayerToNpc"
		elseif tab == e_violationReportTab then
			if e_violationReportTab.locked then
				if modules.game_textmessage then
					modules.game_textmessage.displayFailureMessage("Wait for a gamemaster reply.")
				end

				return
			end

			speaktypedesc = "rvrContinue"
			tabname = tr("Report")
		elseif tab.violationChatName then
			speaktypedesc = "rvrAnswerTo"
			name = tab.violationChatName
			tabname = tab.violationChatName .. "'..."
		else
			speaktypedesc = "privatePlayerToPlayer"
		end

		local speaktype = SpeakTypesSettings[speaktypedesc]

		g_game.talkPrivate(speaktype.speakType, name, message)

		message = applyMessagePrefixies(g_game.getCharacterName(), g_localPlayer:getLevel(), message)

		addPrivateText(message, speaktype, tabname, isPrivateCommand, g_game.getCharacterName(), name)
	end
end

function sayModeChange(sayMode)
	local buttom = e_consolePanel:getChildById("sayModeButton")

	if sayMode == nil then
		sayMode = buttom.sayMode + 1
	end

	if sayMode > #SayModes then
		sayMode = 1
	end

	buttom:setIconSource(SayModes[sayMode].icon)

	buttom.sayMode = sayMode
end

function getOwnPrivateTab()
	if not e_ownPrivateName then
		return
	end

	return getTab(e_ownPrivateName)
end

function navigateMessageHistory(step)
	if p_chatStatus == ChatStatus.Hidden then
		return
	end

	local numCommands = #e_messageHistory

	if numCommands > 0 then
		e_currentMessageIndex = math.min(math.max(e_currentMessageIndex + step, 0), numCommands)

		if e_currentMessageIndex > 0 then
			local command = e_messageHistory[numCommands - e_currentMessageIndex + 1]

			setTextEditText(command)
		else
			e_consoleTextEdit:clearText()
		end
	end
end

function navigateTab(step)
	if step > 0 then
		e_consoleTabBar:selectNextTab(true)
	elseif step < 0 then
		e_consoleTabBar:selectPrevTab(true)
	end
end

function navigateToTab(tab)
	e_consoleTabBar:selectTab(tab)
end

function applyMessagePrefixies(name, level, message)
	if name and #name > 0 then
		local levelText = g_settings.getBoolean("showLevelsInChat") and level > 0 and " [" .. level .. "]" or ""

		message = name .. levelText .. ": " .. message
	end

	return message
end

function onTalk(name, level, mode, message, channelId, creaturePos)
	if mode == MessageModes.GamemasterBroadcast then
		if modules.game_textmessage then
			modules.game_textmessage.displayBroadcastMessage(name .. ": " .. message)
		end

		return
	end

	speaktype = SpeakTypes[mode]

	if not speaktype then
		lError("unhandled onTalk message mode " .. mode .. ": " .. message)

		return
	end

	local cleanName = getCleanName(name)

	if mode ~= MessageModes.Spell then
		if cleanName ~= g_game.getCharacterName() then
			if mode == MessageModes.Yell and isIgnoringYelling() then
				return
			elseif speaktype.private and isIgnoringPrivate() and mode ~= MessageModes.NpcFrom then
				return
			elseif isIgnored(cleanName) then
				return
			elseif speaktype.private and getTab(cleanName) == nil and g_settings.getBoolean("privateMessageFromFriends") then
				local isFriend = false

				for friend in values(g_game.getVips()) do
					if friend[1] == cleanName then
						isFriend = true

						break
					end
				end

				if not isFriend then
					return
				end
			end
		elseif isIgnored(cleanName) then
			return
		end
	end

	if mode == MessageModes.RVRChannel then
		channelId = e_violationsChannelId
	end

	if (mode == MessageModes.Say or mode == MessageModes.Whisper or mode == MessageModes.Yell or mode == MessageModes.Spell or mode == MessageModes.MonsterSay or mode == MessageModes.MonsterYell or mode == MessageModes.NpcFrom or mode == MessageModes.BarkLow or mode == MessageModes.BarkLoud) and creaturePos then
		local staticMessage = message

		if mode == MessageModes.NpcFrom then
			-- block empty
		end

		local staticText = StaticText.create()
		local staticMode = speaktype.staticMode or mode

		staticText:addMessage(name, staticMode, staticMessage)
		g_map.addThing(staticText, creaturePos, -1)
	end

	if speaktype == SpeakTypesSettings.none then
		return
	end

	if speaktype.hideInConsole then
		return
	end

	local composedMessage = applyMessagePrefixies(name, level, message)

	if mode == MessageModes.RVRAnswer then
		if e_violationReportTab then
			if e_violationReportTab.locked then
				e_violationReportTab.locked = false

				e_consoleTabBar:selectTab(e_violationReportTab)
			end

			addTabText(composedMessage, speaktype, e_violationReportTab, name)
		end
	elseif mode == MessageModes.RVRContinue then
		addText(composedMessage, speaktype, name .. "'...", name)
	elseif speaktype.private then
		addPrivateText(composedMessage, speaktype, cleanName, false, name, nil, level)

		if g_settings.getBoolean("showPrivateMessagesOnScreen") and speaktype.speakType == SpeakTypesSettings.private.speakType and modules.game_textmessage then
			modules.game_textmessage.displayPrivateMessage(name .. ":\n" .. message)
		end
	else
		local channel = tr("Default___channel")

		if not speaktype.default then
			channel = e_channels[channelId]
		end

		if channel then
			addText(composedMessage, speaktype, channel, name)
		else
			lWarning("message in channel id " .. channelId .. " which is unknown, this is a server bug, relogin if you want to see messages in this channel")
		end
	end
end

function requestOpenChannel(channelId)
	addChannelInRequestedList(channelId)
	g_game.joinChannel(channelId)
end

function onOpenChannel(channelId, channelName)
	addChannel(channelName, channelId)
end

function onOpenPrivateChannel(receiver)
	addPrivateChannel(receiver)
end

function onOpenOwnPrivateChannel(channelId, channelName)
	local privateTab = getTab(channelName)

	if privateTab == nil then
		addChannel(channelName, channelId)
	end

	e_ownPrivateName = channelName
end

function onCloseChannel(channelId)
	local channel = e_channels[channelId]

	if channel then
		local tab = getTab(channel)

		if tab then
			local msg = string.format(tr("Channel closed."), channel)

			addPreviewText(msg, SpeakTypesSettings.channelWhite, channel)
			e_consoleTabBar:removeTab(tab)

			for k, v in pairs(e_channels) do
				if k == tab.channelId then
					e_channels[k] = nil
				end
			end
		end
	end
end

function processViolation(name, text)
	local tabname = name .. "'..."
	local tab = addTab(tabname, true)

	e_channels[tabname] = tabname
	tab.violationChatName = name
	tab.locked = false

	g_game.openRuleViolation(name)
	addTabText(text, SpeakTypesSettings.say, tab, name)
end

function onRuleViolationChannel(channelId)
	e_violationsChannelId = channelId

	local tab = addChannel(tr("Reports"), channelId)

	tab.violations = true
end

function onRuleViolationRemove(name)
	local tab = getRuleViolationsTab()

	if not tab then
		return
	end

	removeTabLabelByName(tab, name)
end

function onRuleViolationCancel(name)
	local tab = getTab(name .. "'...")

	if not tab then
		return
	end

	addTabText(tr("%s has finished the request", name) .. ".", SpeakTypesSettings.privateRed, tab)

	tab.locked = true
end

function onRuleViolationLock()
	if not e_violationReportTab then
		return
	end

	e_violationReportTab.locked = false

	addTabText(tr("Your request has been closed") .. ".", SpeakTypesSettings.privateRed, e_violationReportTab)

	e_violationReportTab.locked = true
end

function doChannelListSubmit()
	local channelListPanel = e_channelsWindow:rchild("channelList")
	local openPrivateChannelWith = e_channelsWindow:rchild("openPrivateChannelWith"):getText()

	if openPrivateChannelWith ~= "" then
		if openPrivateChannelWith:lower() ~= g_game.getCharacterName():lower() then
			g_game.openPrivateChannel(openPrivateChannelWith)
		elseif modules.game_textmessage then
			modules.game_textmessage.displayFailureMessage("You cannot create a private chat channel with yourself.")
		end
	else
		local selectedChannelLabel = channelListPanel:getFocusedChild()

		if not selectedChannelLabel then
			return
		end

		if selectedChannelLabel.channelId == 65535 then
			g_game.openOwnChannel()

			e_requestedOwnChannel = true
		else
			requestOpenChannel(selectedChannelLabel.channelId)
		end
	end

	e_guarder:release(e_channelsWindow)

	return true
end

function onChannelList(channelList)
	if e_channelsWindow then
		e_guarder:release(e_channelsWindow)
	end

	e_channelsWindow = e_styler:createWidget("ChannelsWindow", g_game.getRootPanel())

	e_guarder:acquire(e_channelsWindow)

	local channelListPanel = e_channelsWindow:rchild("channelList")

	connect(e_channelsWindow, "onEnter", doChannelListSubmit)
	connect(e_channelsWindow, "onEscape", function()
		e_guarder:release(e_channelsWindow)
	end)
	connect(e_channelsWindow, "onDestroy", function()
		e_channelsWindow = nil
	end)
	e_channelsWindow:bindKeyPress("Down", function()
		channelListPanel:focusNextChild(FocusReason.Keyboard)
	end)
	e_channelsWindow:bindKeyPress("Up", function()
		channelListPanel:focusPreviousChild(FocusReason.Keyboard)
	end)

	for k, v in pairs(channelList) do
		local channelId = v[1]
		local channelName = v[2]

		if #channelName > 0 then
			local label = e_styler:createWidget("ChannelListLabel", channelListPanel)

			label.channelId = channelId

			label:setText(channelName)
			label:setPhantom(false)

			label.onDoubleClick = doChannelListSubmit
		end
	end

	e_channelsWindow:recursiveFocus()
end

function loadIgnoreSettings()
	p_ignoreSettings.players = g_settings.getTable("IgnorePlayers") or {}
end

function saveIgnoreSettings()
	g_settings.set("IgnorePlayers", p_ignoreSettings.players)
end

function isIgnored(name)
	return table.find(p_ignoreSettings.players, name, true)
end

function addIgnoredPlayer(name)
	if not isIgnored(name) then
		table.insert(p_ignoreSettings.players, name)
	end
end

function removeIgnoredPlayer(name)
	table.removevalue(p_ignoreSettings.players, name)
end

function removeIgnore(widget)
	local ignoreListPanel = widget:getParent()

	ignoreListPanel:removeChild(widget)
	widget:destroy()
end

local function _updateArrowsNotification()
	local showLeft, showRight = false, false

	for tab in ivalues(e_consoleTabBar:getTabs()) do
		local tabDir = getTabDirection(tab)

		if (tabDir == "left" and not showLeft or tabDir == "right" and not showRight) and isTabBlinkingOutOfSight(tab) then
			if tabDir == "left" then
				showLeft = true
			else
				showRight = true
			end

			if showLeft and showRight then
				break
			end
		end
	end

	e_prevChannelButton:setOn(showLeft)
	e_nextChannelButton:setOn(showRight)
end

function updateArrowsNotification()
	e_guarder:rescheduleEvent("update-arrows-notification", _updateArrowsNotification, 25)
end

function updateArrowsNotificationForTab(tab)
	if isTabBlinkingOutOfSight(tab) then
		local tabDir = getTabDirection(tab)
		local button = tabDir == "left" and e_prevChannelButton or e_nextChannelButton

		button:on()
	end
end

function updateUnreadNotification(delay)
	e_guarderEvents:release("show-notification")

	if not g_game.isOnline() or isLegacyConsole() or p_hideChatNotification or p_chatStatus ~= ChatStatus.Hidden then
		if e_consoleUnreadNotification:isOn() then
			e_consoleUnreadNotification:off()
		end

		return
	end

	if g_app.isMobile() then
		e_consoleUnreadNotification:on()
	end

	local unread = getUnreadNotifications()

	if unread > 0 then
		e_consoleUnreadNotification:child("count"):setText(unread)

		if g_app.isMobile() then
			e_consoleUnreadNotification:child("count"):show()
		end

		if e_consoleUnreadNotification:isOn() then
			return
		end

		if delay and unread == 1 then
			e_guarderEvents:rescheduleEvent("show-notification", function()
				e_consoleUnreadNotification:on()
			end, delay)
		else
			e_consoleUnreadNotification:on()
		end
	elseif g_app.isMobile() then
		e_consoleUnreadNotification:child("count"):hide()
	else
		e_consoleUnreadNotification:off()
	end
end

function isConsoleHidden()
	return not isLegacyConsole() and p_chatStatus == ChatStatus.Hidden
end

function isIgnoringPrivate()
	return g_settings.getBoolean("ignorePrivateMessages")
end

function isIgnoringYelling()
	return true
end

function isLegacyConsole()
	return p_legacy and not g_game.isWatching()
end

function isTabNotificationOn(tab)
	if tab.showNotification ~= nil then
		return tab.showNotification
	end

	return isTabPrivate(tab)
end

function isTabBlinkingOutOfSight(tab)
	return tab.blinking and not tab:child("readArea"):isDrawing()
end

function isTabPrivate(tab)
	return not tab.channelId and tab ~= e_defaultTab and tab ~= e_serverTab
end

function getTabDirection(tab)
	if tab:getX() <= e_consoleTabBar:getWidth() / 2 then
		return "left"
	else
		return "right"
	end
end

function getUnreadNotifications()
	local unread = 0

	for tab in ivalues(e_consoleTabBar:getTabs()) do
		if tab.unread and isTabNotificationOn(tab) then
			unread = unread + 1
		end
	end

	return unread
end

function onChangeNotificationDisplay(v)
	local hide = v == ConsoleNotificationDisplay.Disabled

	p_hideChatNotification = hide

	if not hide then
		local flipped = _.contains({
			ConsoleNotificationDisplay.TopRight,
			ConsoleNotificationDisplay.BottomRight
		}, v)
		local lowered = _.contains({
			ConsoleNotificationDisplay.BottomLeft,
			ConsoleNotificationDisplay.BottomRight
		}, v)
		local anchorEdgeHorizontal = flipped and AnchorEdge.Right or AnchorEdge.Left
		local anchorEdgeVertical = lowered and AnchorEdge.Bottom or AnchorEdge.Top

		e_consoleUnreadNotification:breakAnchors()
		e_consoleUnreadNotification:addAnchor(anchorEdgeHorizontal, "parent", anchorEdgeHorizontal)
		e_consoleUnreadNotification:addAnchor(anchorEdgeVertical, "parent", anchorEdgeVertical)
	end

	updateUnreadNotification()

	if not hide then
		e_consoleUnreadNotification:forwardTransitions()
	end
end

function onNotificationClick(self)
	if e_guarderEvents:isAcquired("ignore-notification-release") then
		return
	end

	setActive(true)
end

function onNotificationDragEnter(self)
	return true
end

function onNotificationDragMove(self, pos, moved)
	e_consoleWindow:move(e_consoleWindow:getX() + moved.x, e_consoleWindow:getY() + moved.y)
	e_consoleWindow:bindRectToParent()

	return true
end

function onNotificationDragLeave(self)
	e_guarderEvents:hold("ignore-notification-release", 1)

	return true
end

function onClickIgnoreButton()
	if e_ignoreWindow then
		return
	end

	e_ignoreWindow = e_styler:createWidget("IgnoreWindow", g_game.getRootPanel())

	e_guarder:acquire(e_ignoreWindow)

	local ignoreListPanel = e_ignoreWindow:rchild("ignoreList")

	connect(e_ignoreWindow, "onEscape", function()
		e_guarder:release(e_ignoreWindow)
	end)
	connect(e_ignoreWindow, "onDestroy", function()
		e_ignoreWindow = nil
	end)

	local newlyIgnoredPlayers = {}
	local addButton = e_ignoreWindow:rchild("addButton")

	local function addFunction(text)
		if text == "" then
			return
		end

		if table.find(p_ignoreSettings.players, text) then
			return
		end

		if table.find(newlyIgnoredPlayers, text) then
			return
		end

		local label = e_styler:createWidget("IgnoreListLabel", ignoreListPanel)

		label:setText(text)
		table.insert(newlyIgnoredPlayers, text)
	end

	connect(addButton, "onClick", function()
		local inputBox = UIInputBox.displayTextInputBox("InputBox", tr("Add player to list"), tr("Player name") .. "...", addFunction)

		inputBox:setDestroyOnLoseFocus(true)
		connect(inputBox, "onDestroy", function()
			e_guarder:remove(inputBox)
		end)
		e_guarder:acquire(inputBox)
	end)

	local saveButton = e_ignoreWindow:rchild("buttonSave")

	local function saveFunction()
		p_ignoreSettings.players = {}

		for i = 1, ignoreListPanel:getChildCount() do
			addIgnoredPlayer(ignoreListPanel:getChildByIndex(i):getText())
		end

		e_guarder:release(e_ignoreWindow)
	end

	saveButton.onClick = saveFunction

	connect(e_ignoreWindow, "onEnter", function()
		saveFunction()

		return true
	end)

	for _, name in pairs(p_ignoreSettings.players) do
		local label = e_styler:createWidget("IgnoreListLabel", ignoreListPanel)

		label:setText(name)
		label:setPhantom(false)
	end
end

function online()
	e_defaultTab = addTab(tr("Default___channel"), true)
	e_serverTab = addTab(tr("Server Log"), false)

	connect(e_defaultTab, "onDestroy", function()
		e_defaultTab = nil
	end)
	connect(e_serverTab, "onDestroy", function()
		e_serverTab = nil
	end)
	onTabChange(e_consoleTabBar, e_defaultTab)

	if isLegacyConsole() then
		updateLegacyStatus(p_legacy)
	end

	updateChatStatus(ChatStatus.Hidden)
	e_guarder:addEvent(function()
		if g_game.isGM() then
			e_consoleTextEdit:setMaxLength(1000)
		else
			e_consoleTextEdit:setMaxLength(255)
		end
	end)

	local channelsSettings = {
		{
			id = tr("Default___channel")
		},
		{
			id = tr("Server Log")
		}
	}
	local lastChannelsOpen = g_settings.getTable("lastChannelsOpen")
	local char = g_game.getCharacterName()

	if lastChannelsOpen then
		local savedChannels = lastChannelsOpen[char]

		if savedChannels then
			channelsSettings = savedChannels.settings or channelsSettings

			local channels = savedChannels.channels or {}

			for channelName, channelId in pairs(channels) do
				channelId = tonumber(channelId)

				if channelId ~= -1 and channelId < 103 then
					addTab(channelName, false)
					g_game.joinChannel(channelId)

					e_ignoredChannels[channelId] = true
				end
			end
		end
	end

	for channelId, channelName in pairs(e_channels) do
		if type(channelId) == "number" and (not e_ignoredChannels[channelId] or channelId == 0 and char ~= p_lastCharacter) or type(channelId) == "string" and char ~= p_lastCharacter then
			local tab = getTab(channelName)

			if tab then
				e_consoleTabBar:removeTab(tab)
			end

			e_channels[channelId] = nil
		end
	end

	local tabCount = #e_consoleTabBar:getTabs()

	for i, tabSettings in ipairs(channelsSettings) do
		local tab = e_consoleTabBar:getTab(tabSettings.id or tabSettings.name)

		if tab then
			if tabSettings.name and tabSettings.id then
				renameTab(tab, tabSettings.name)
			end

			tab.hidePreview = tabSettings.hidePreview
			tab.showNotification = tabSettings.showNotification

			e_consoleTabBar:moveChildToIndex(tab, math.min(i, tabCount))
		end
	end

	for tab in ivalues(e_consoleTabBar:getTabs()) do
		local panel = e_consoleTabBar:getTabPanel(tab)

		for label in ivalues(panel:child("consoleBuffer"):getChildren()) do
			local color = label:getColor()
			local newColor = colortostring(color):sub(0, -3) .. "88"

			label:setColor(stringtocolor(newColor))
		end
	end

	navigateToTab(e_consoleTabBar:getTabs()[1])
	updateUnreadNotification()
	e_guarder:hold("ignore-login-notification", 1)
	e_guarder:scheduleEvent(function()
		for channelId, _ in pairs(e_ignoredChannels) do
			g_game.joinChannel(channelId)
		end
	end, 3000)
end

function offline()
	clear()
end

function onWatchStart()
	online()
	e_emoticonButton:hide()
	e_guarder:addEvent(function()
		if #e_consoleTabBar:getTabs() >= 3 then
			navigateToTab(string.format("%s's Channel", g_localPlayer:getName()))
		end
	end)

	local virtualOffsetHack

	function virtualOffsetHack(self, visible)
		if visible then
			self:onGeometryChange()
			disconnect(self, "onVisibilityChange", virtualOffsetHack)
		end
	end

	connect(e_consoleTabBar, "onVisibilityChange", virtualOffsetHack)
end

function onWatchEnd()
	offline()
	e_emoticonButton:show()
end

function isActive()
	return p_chatStatus == ChatStatus.Active
end

function addTextEditText(text)
	e_consoleTextEdit:addText(text)
end

function setActive(active, keepText)
	if active then
		updateChatStatus(ChatStatus.Active, keepText)
	else
		updateChatStatus(ChatStatus.Hidden, keepText)
	end
end

function updateLegacyStatus(legacy)
	if g_game.isWatching() then
		p_legacy = legacy

		return
	end

	if legacy then
		if not p_legacy then
			s_consolePosition = e_consoleWindow:getPosition()
			s_consoleSize = e_consoleWindow:getSize()
		end

		e_consoleWindow:setFreePosition(false)
		e_consoleWindow:setParent(g_gameRootPanel:child("gameBottomPanel"))
		e_consoleWindow:fill("parent")
		e_consolePanel:setCustomState("legacy", true)
		e_guarder:readdEvent("add-anchor-top", function()
			if modules.game_actionbar.isMergedWithConsole() then
				e_consoleWindow:addAnchor(AnchorEdge.Top, "actionBarWindow", AnchorEdge.Bottom)
			end
		end)
	else
		e_guarder:release("add-anchor-top")
		e_consoleWindow:setFreePosition(true)
		e_consoleWindow:setParent(g_gameRootPanel)
		e_consoleWindow:breakAnchors()
		e_consoleWindow:setPosition(s_consolePosition)
		e_consoleWindow:setSize(s_consoleSize)
		e_consolePanel:setCustomState("legacy", false)
	end

	p_legacy = legacy
	p_legacySetupDone = true

	updateChatStatus(ChatStatus.Hidden)
end

function updateChatStatus(v, keepText)
	local rightResizeBorder = e_consoleWindow:child("rightResizeBorder")
	local bottomResizeBorder = e_consoleWindow:child("bottomResizeBorder")
	local topResizeBorder = e_consoleWindow:child("topResizeBorder")
	local leftResizeBorder = e_consoleWindow:child("leftResizeBorder")
	local bottomRightResizeBorder = e_consoleWindow:child("bottomRightResizeBorder")
	local topRightResizeBorder = e_consoleWindow:child("topRightResizeBorder")
	local bottomLeftResizeBorder = e_consoleWindow:child("bottomLeftResizeBorder")
	local topLeftResizeBorder = e_consoleWindow:child("topLeftResizeBorder")
	local tab = getCurrentTab()

	e_consoleWindow:raise()

	v = v or p_chatStatus

	if isLegacyConsole() then
		e_consoleWindow:setPhantom(false)
		e_consoleWindow:setFocusable(v == ChatStatus.Active)
		e_consoleWindow:getParent():setFocusable(v == ChatStatus.Active)
		e_consolePanel:show()
		e_consolePreviewPanel:hide()
		e_consoleWindow:setDraggable(false)
		rightResizeBorder:disable()
		bottomResizeBorder:disable()
		topResizeBorder:disable()
		leftResizeBorder:disable()
		rightResizeBorder:hide()
		bottomResizeBorder:hide()
		topResizeBorder:hide()
		leftResizeBorder:hide()
		bottomRightResizeBorder:disable()
		topRightResizeBorder:disable()
		bottomLeftResizeBorder:disable()
		topLeftResizeBorder:disable()
		bottomRightResizeBorder:hide()
		topRightResizeBorder:hide()
		bottomLeftResizeBorder:hide()
		topLeftResizeBorder:hide()

		if v == ChatStatus.Hidden then
			e_consoleWindow:unfocus()
			e_consoleTextEdit:unfocus()
		elseif v == ChatStatus.Active then
			e_consoleTextEdit:recursiveFocus(FocusReason.Keyboard)
		end
	else
		local isShown = v == ChatStatus.Active

		e_consoleWindow:setPhantom(not isShown)
		e_consoleWindow:setFocusable(isShown)
		e_consolePanel:setVisible(isShown)
		e_consolePreviewPanel:setVisible(not isShown)
		e_consoleWindow:setDraggable(isShown)
		rightResizeBorder:setEnabled(isShown)
		bottomResizeBorder:setEnabled(isShown)
		topResizeBorder:setEnabled(isShown)
		leftResizeBorder:setEnabled(isShown)
		rightResizeBorder:setVisible(isShown)
		bottomResizeBorder:setVisible(isShown)
		topResizeBorder:setVisible(isShown)
		leftResizeBorder:setVisible(isShown)
		rightResizeBorder:setPhantom(not isShown)
		bottomResizeBorder:setPhantom(not isShown)
		topResizeBorder:setPhantom(not isShown)
		leftResizeBorder:setPhantom(not isShown)
		bottomRightResizeBorder:setEnabled(isShown)
		topRightResizeBorder:setEnabled(isShown)
		bottomLeftResizeBorder:setEnabled(isShown)
		topLeftResizeBorder:setEnabled(isShown)
		bottomRightResizeBorder:setVisible(isShown)
		topRightResizeBorder:setVisible(isShown)
		bottomLeftResizeBorder:setVisible(isShown)
		topLeftResizeBorder:setVisible(isShown)
		bottomRightResizeBorder:setPhantom(not isShown)
		topRightResizeBorder:setPhantom(not isShown)
		bottomLeftResizeBorder:setPhantom(not isShown)
		topLeftResizeBorder:setPhantom(not isShown)

		if v == ChatStatus.Hidden then
			e_emoticonsPopup:hide()

			if not keepText then
				e_consoleTextEdit:clearText()
			end

			if tab then
				local consoleBuffer = tab.tabPanel:getChildById("consoleBuffer")

				if consoleBuffer then
					clearSelection(consoleBuffer)
				end
			end
		elseif v == ChatStatus.Active then
			e_consoleTextEdit:recursiveFocus(FocusReason.Keyboard)
		end
	end

	if tab and (p_chatStatus == ChatStatus.Active or v == ChatStatus.Active) then
		tab.blinking = nil
		tab.unread = nil
	end

	p_chatStatus = v

	updateUnreadNotification()
	updateArrowsNotification()
end

function toggleEmoticonPopup()
	if e_emoticonsPopup:isVisible() then
		e_emoticonsPopup:hide()
	else
		e_emoticonsPopup:raise()
		e_emoticonsPopup:activate()

		local pos = e_emoticonButton:getPosition()

		pos.x = pos.x - e_emoticonsPopup:getWidth()
		pos.y = pos.y - e_emoticonsPopup:getHeight()

		e_emoticonsPopup:setPosition(pos)
	end
end

function isAlwaysActive()
	return g_settings.getBoolean("chatAlwaysActive")
end

function toggleChatAlwaysActive()
	g_settings.set("chatAlwaysActive", not isAlwaysActive())
	updateChatAlwaysActive()
end

function updateChatAlwaysActive()
	local button = e_consoleWindow:rchild("chatAlwaysActiveButton")
	local alwaysActive = isAlwaysActive()

	e_consoleTextEdit:setShiftNavigation(alwaysActive)
	button:setOn(alwaysActive)
end

function clearPreviewMessages()
	e_consolePreviewPanel:destroyChildren()
end

function _onConsoleGeometryChange(self, oldRect, newRect)
	if oldRect.width ~= newRect.width then
		updateArrowsNotification()
	end
end

function _onWindowGeometryChange()
	local rect = e_consoleWindow:getRect()

	if rect.x + rect.width > g_window.getWidth() then
		e_consoleWindow:setWidth(g_window.getWidth() - rect.x)
	end

	if rect.y + rect.height > g_window.getHeight() then
		e_consoleWindow:setHeight(g_window.getHeight() - rect.y)
	end
end

function addChannelInRequestedList(channelId)
	e_requestedChannels[channelId] = true
end

function sendChannelIntroduction(channelName, channelId)
	local introductionMessage = IntroductionMessages[channelId]

	if not introductionMessage then
		return
	end

	local link = Links[channelId]

	if link then
		introductionMessage = string.format(introductionMessage, link)
	end

	addText(introductionMessage, SpeakTypesSettings.privateRed, channelName)
end

function _parseAntiTheftMessage(tab, fromPlayerName, fromPlayerLevel)
	if string.starts(fromPlayerName, "GM ") or string.starts(fromPlayerName, "[GM] ") then
		return
	end

	for friend in values(g_game.getVips()) do
		if friend[1] == fromPlayerName then
			return
		end
	end

	local message = ""

	if not fromPlayerLevel or fromPlayerLevel > AntiTheftPrivateMessages.MinimumLevel then
		message = AntiTheftPrivateMessages.OverMinLevel[math.random(1, #AntiTheftPrivateMessages.OverMinLevel)]
	else
		message = AntiTheftPrivateMessages.UnderMinLevel[math.random(1, #AntiTheftPrivateMessages.UnderMinLevel)]
	end

	addTabText(message, SpeakTypesSettings.antiTheftMessage, tab)
end
