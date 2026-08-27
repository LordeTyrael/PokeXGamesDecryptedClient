-- chunkname: @/assets/modules/game_warning_system/warning_system.klua

local p_warningWindow, p_warningWindowBody, p_warningButton
local p_opCode = AdditionalExtendedIds.Warning
local p_title, p_message
local p_servers = {}
local p_warningTabBar, p_ptTab, p_enTab, p_esTab, p_enTabPanel, p_ptTabPanel, p_esTabPanel, p_params

function init()
	e_styler = g_styler:fork("warning_system")
	p_warningWindow = e_styler:createWidget("WarningWindow", g_gameRootPanel)
	p_warningWindowBody = p_warningWindow:getChildById("windowBody")
	p_warningTabBar = p_warningWindowBody:getChildById("warningTabBar")

	p_warningTabBar:setContentWidget(p_warningWindowBody:getChildById("optionsTabContent"))

	p_enTab = p_warningTabBar:addTab(tr("English"))
	p_enTabPanel = p_enTab.tabPanel:rchild("textMessage")
	p_ptTab = p_warningTabBar:addTab(tr("Portuguese"))
	p_ptTabPanel = p_ptTab.tabPanel:rchild("textMessage")
	p_esTab = p_warningTabBar:addTab(tr("Spanish"))
	p_esTabPanel = p_esTab.tabPanel:rchild("textMessage")
	e_guarder = guarder.new(p_warningWindow)

	e_guarder:connect(g_game, "onGameEnd", hideAll)
	e_guarder:connect(modules.game_notification, "onNotificationReceive", onNotificationReceive)
	g_game.handleExtended(p_opCode, onReceiveOpCode)
end

function terminate()
	g_game.unhandleExtended(p_opCode, onReceiveOpCode)
	removeWarningNotification()
	clear()
	e_guarder:destroy()
end

function onReceiveOpCode(params)
	if params.action == "open_gamemaster" then
		showWarningWindow(params.servers, params.messagesForEdit, params.minLevel, params.maxLevel)
	elseif params.action == "clear" then
		clear()
	elseif params.action == "warning" then
		clear()

		p_warningButton = modules.game_topmenu.getButton("warningButton")

		p_warningButton:show()

		p_message = params.message:gsub("\\n", "\n")

		addWarningNotification()
	end
end

function onNotificationReceive(params)
	if params.type ~= "warning" then
		return
	end

	addWarningNotification(params)

	return true
end

function addWarningNotification(params)
	params = params or {
		temporary = true,
		type = "warning",
		title = tr("Warning"),
		description = tr("Important information!")
	}

	local notification = modules.game_notification.getNotification(params.type)

	if notification then
		notification:dismiss(true)
	end

	notification = modules.game_notification.addNotificationId(params.type, params.title, params.description, "xf071", false, openWarningMessageBox)
	notification.params = params
end

function removeWarningNotification()
	local notification = modules.game_notification.getNotification("warning")

	if notification then
		notification:dismiss(true)
	end
end

function showWarningWindow(servers, messagesForEdit, minLevel, maxLevel)
	p_ptTabPanel:clearText()
	p_enTabPanel:clearText()
	p_esTabPanel:clearText()

	for _, server in ipairs(servers) do
		table.insert(p_servers, {
			checked = true,
			text = server
		})
	end

	p_warningTabBar:selectTab(p_enTab)
	p_enTabPanel:setText(messagesForEdit.enMessage)

	if messagesForEdit.ptMessage ~= messagesForEdit.enMessage then
		p_ptTabPanel:setText(messagesForEdit.ptMessage)
	end

	if messagesForEdit.esMessage ~= messagesForEdit.enMessage then
		p_esTabPanel:setText(messagesForEdit.esMessage)
	end

	p_warningWindowBody:getChildById("minLevel"):setText(minLevel or 1)
	p_warningWindowBody:getChildById("maxLevel"):setText(maxLevel or 999)
	p_warningWindow:show()
	p_warningWindow:raise()
	p_warningWindow:focus()
end

function showServers()
	local function callback(...)
		local servers = {
			...
		}

		for i, v in pairs(servers) do
			p_servers[i].checked = v
		end
	end

	local inputBox = e_styler:createRootWidget("InputBox")

	inputBox:setText(tr("Edit Servers"))
	inputBox:setCallbacks(callback)
	inputBox:addScrollableCheckBoxes(p_servers)
	inputBox:setDestroyOnLoseFocus(true)
	inputBox:display()
end

function hideWarningWindow()
	p_warningWindow:hide()

	p_servers = {}
end

function hideAll()
	hideWarningWindow()
	clear()
end

function openWarningMessageBox()
	local messageBox = UIMessageBox.displayOkBox("MessageBox", "xf071", p_message)

	messageBox:setDestroyOnLoseFocus(true)
end

function clear()
	if p_warningButton then
		p_warningButton:hide()
	end

	removeWarningNotification()
end

function sendWarning(servers, messagePt, messageEn, messageEs, minLevel, maxLevel)
	g_game.sendExtended(p_opCode, "notToClear", servers, messagePt, messageEn, messageEs, minLevel, maxLevel)
	hideWarningWindow()
end

function sendClear(servers)
	g_game.sendExtended(p_opCode, "clearall", servers)
	hideWarningWindow()
end

function sendConfirmationWindow()
	local servers = {}

	for k, v in ipairs(p_servers) do
		if v.checked then
			table.insert(servers, v.text)
		end
	end

	if #servers < 1 then
		displayErrorBox(tr("You must select at least 1 server."))

		return
	end

	local messageEn = p_enTabPanel:getText()
	local messagePt = p_ptTabPanel:getText()
	local messageEs = p_esTabPanel:getText()

	if string.len(messageEn) == 0 then
		displayErrorBox(tr("You need to put at least the english message before sending a warning."))

		return
	end

	if string.len(messagePt) == 0 then
		messagePt = messageEn
	end

	if string.len(messageEs) == 0 then
		messageEs = messageEn
	end

	local minLevel = tonumber(p_warningWindowBody:getChildById("minLevel"):getText()) or 1
	local maxLevel = tonumber(p_warningWindowBody:getChildById("maxLevel"):getText()) or 999

	if maxLevel < minLevel then
		displayErrorBox(tr("The minimum level cannot be higher than the maximum level."))

		return
	end

	local function yes()
		sendWarning(servers, messagePt, messageEn, messageEs, minLevel, maxLevel)
	end

	g_game.displayYesNoBox(tr("You are going to send a warning, are you sure?"), yes, nil, true)
end

function sendClearConfirmation()
	local servers = {}

	for k, v in ipairs(p_servers) do
		if v.checked then
			table.insert(servers, v.text)
		end
	end

	if #servers < 1 then
		displayErrorBox(tr("You must select at least 1 server."))

		return
	end

	local function yes()
		sendClear(servers)
	end

	g_game.displayYesNoBox(tr("You are going to delete a warning, are you sure?"), yes, nil, true)
end

function displayErrorBox(error)
	local errorBox = UIMessageBox.displayOkBox("MessageBox", "xf128", error)

	errorBox:setDestroyOnLoseFocus(true)
end
