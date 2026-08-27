-- chunkname: @/assets/modules/menu_updater/menu_updater.klua

e_updateProgress = {
	instantSpeed = 0,
	speed = 0,
	eta = 0,
	receivedBytes = 0,
	doneFiles = 0,
	startedActions = 0,
	totalBytes = 0,
	totalFiles = 0
}

local MaxUpdatersResetTries = 3
local MaxUpdatersResetTriesCooldown = 30000
local p_testUpdate = g_app.hasStartupOption("-test-update")
local p_updateMessage = ""
local p_updaters, p_disabledUpdaters, p_updateTries, p_updatersResetCount

function init()
	e_menu = g_styler:fork("menu_updater"):createWidget("Menu", g_rootWidget)
	e_progressBar = e_menu:child("progress")
	e_speedLabel = e_menu:child("speed")
	e_sizeLabel = e_menu:child("size")
	e_filesLabel = e_menu:child("files")
	e_etaLabel = e_menu:child("eta")
	e_descLabel = e_menu:child("desc")

	e_menu:bindKeyDown("Escape", function()
		modules.menu_navbar.askQuit()
	end)
	g_states:refreshState("menu_updater")

	p_updateTries = 0
	p_updatersResetCount = 0
	p_updaters = {}
	p_disabledUpdaters = {}

	for host in ivalues(UPDATER_HOSTS) do
		p_updaters[host] = {
			lastResolveDns = 0,
			host = host,
			ips = {}
		}
	end
end

function terminate()
	cancelUpdates()
	e_menu:destroy()
end

function enter()
	modules.menu_background.show()
	modules.menu_navbar.hide()
	e_menu:centerIn("parent")
	e_menu:setCustomState("reduced", false)
	e_menu:on()

	if not e_protocol then
		checkUpdates()
	end

	return 500
end

function leave()
	cancelUpdates()
	setUpdateMessage(nil)
	e_menu:off()

	return 500
end

function setUpdateMessage(message)
	p_updateMessage = message

	if message == nil or message == "" or e_silent then
		e_descLabel:hide()
		modules.menu_status.hide()
	else
		e_descLabel:show()
		e_descLabel:setText(message)

		if not g_app.isMobile() then
			modules.menu_status.show(message)
		end
	end
end

function getAvailableUpdaters()
	if p_updatersResetCount >= MaxUpdatersResetTries then
		return
	end

	local updaters = {}
	local now = os.time()

	for host, updater in pairs(p_updaters) do
		local found = false

		for _, ip in ipairs(updater.ips) do
			if now > (p_disabledUpdaters[ip] or 0) then
				table.insert(updaters, ip)

				found = true

				break
			end
		end

		if not found and now > updater.lastResolveDns + 60 then
			table.insert(updaters, host)
		end
	end

	if #updaters == 0 then
		p_updatersResetCount = p_updatersResetCount + 1

		if p_updatersResetCount >= MaxUpdatersResetTries then
			lWarning("All updaters are failing. Allowing player to login.")
			e_guarder:scheduleEvent(function()
				p_updatersResetCount = 0
			end, MaxUpdatersResetTriesCooldown)

			return
		end

		lWarning("No more updaters to try. Enabling them all and trying again.")

		p_disabledUpdaters = {}

		for host, updater in pairs(p_updaters) do
			updater.lastResolveDns = 0
			updater.ips = {}
		end

		return getAvailableUpdaters()
	else
		return updaters
	end
end

function resetUpdatersTries()
	p_updatersResetCount = 0
end

function disconnectProtocols()
	if not e_protocols then
		return
	end

	for _, protocol in pairs(e_protocols) do
		if protocol ~= e_protocol then
			protocol:disconnect()
			disconnect_all(protocol)
		end
	end

	e_protocols = {}
end

function checkUpdates(repair, callback, silent)
	if g_app.hasStartupOption("-no-update") then
		if callback then
			callback()
		end

		return
	end

	cancelUpdates()

	e_isUpdated = false
	e_afterUpdateCallback = callback
	e_dontUpdate = g_game.isOnline()

	if silent ~= nil then
		e_silent = silent
	else
		e_silent = e_dontUpdate or e_afterUpdateCallback ~= nil
	end

	if repair then
		g_lamConfig.clear()
		g_resources.removeFile(CLIENT_PATH .. "/.lam")
	end

	modules.menu_characters.addLoginBlock("update")

	if not g_states:isState("menu_updater") then
		modules.menu_login.setLoginEnabled(false, true)
	end

	e_doingRepair = repair
	e_checkingUpdate = false

	resetProgress()
	refreshLabels()
	setUpdateMessage(tr("Connecting to update server..."))

	local updaters = getAvailableUpdaters()

	if not updaters then
		cancelUpdates()

		if callback then
			callback()
		elseif g_states:isState("menu_updater") and (not g_account or not g_account:isLogged()) then
			g_states:setState("menu_login")
		end

		setUpdateMessage(nil)

		return
	end

	e_availableUpdaters = #updaters
	e_protocols = {}

	for updater in ivalues(updaters) do
		local protocol = ProtocolAssetsClient.create()

		table.insert(e_protocols, protocol)
		connect(protocol, "onHandshakeComplete", function()
			if e_protocol then
				protocol:disconnect()
				disconnect_all(protocol)
			else
				e_protocol = protocol

				setUpdateMessage(tr("Checking updates..."))
				_startUpdate()
				disconnectProtocols()
			end
		end)
		connect(protocol, "onError", _onProtocolError)
		connect(protocol, "onResolve", function(self, ips)
			local host = self:getConnectingHost()

			if #ips > 0 and host ~= ips[1] then
				p_updaters[host].ips = ips
				p_updaters[host].lastResolveDns = os.time()
			end
		end)
		protocol:connect(updater, UPDATER_PORT, 10000)
	end
end

function cancelUpdates()
	disconnectProtocols()

	if e_protocol then
		e_protocol:disconnect()
		disconnect_all(e_protocol)

		e_protocol = nil
	end

	if e_pull then
		disconnect_all(e_pull)

		e_pull = nil
	end

	if e_tryEvent then
		e_tryEvent:cancel()

		e_tryEvent = nil
	end

	if e_checkSpeedEvent then
		e_checkSpeedEvent:cancel()

		e_checkSpeedEvent = nil
	end

	if e_afterUpdateCallback then
		e_afterUpdateCallback = nil
	end

	modules.menu_characters.removeLoginBlock("update")

	if not g_states:isState("menu_updater") then
		modules.menu_login.hideUpdater()

		e_isUpdated = true

		e_menu:off()
	end
end

function tryUpdate(message, step, callback)
	modules.menu_characters.removeLoginBlock("update")

	if not g_states:isState("menu_updater") then
		modules.menu_login.hideUpdater()

		e_isUpdated = true

		e_menu:off()
	end

	if p_updateTries >= 5 then
		g_app.scheduleRepair("failed 5 updates")
		setUpdateMessage(tr("Update is failing constantly. Restarting the client in repair mode..."))
		g_app.setAutoRestart(true)
		g_eventDispatcher.schedule(function()
			g_app.quit()
		end, 5000)

		return
	end

	setUpdateMessage(message .. ", " .. tr("trying again in %d seconds", step) .. "...")

	step = step - 1

	if step < 0 then
		checkUpdates(false, callback)
	else
		e_tryEvent = g_eventDispatcher.schedule(function()
			tryUpdate(message, step, callback)
		end, 1000)
	end
end

function isUpdated()
	return e_isUpdated
end

function setUpdated(isUpdated)
	e_isUpdated = isUpdated
end

function _startUpdate()
	if not e_protocol then
		return
	end

	removeCustomAssetsPath()
	removeCustomThingsPath()

	e_pull = e_protocol:createClientSession(CLIENT_REPO, CLIENT_PATH)

	e_pull:setVerbose(g_app.hasStartupOption("-verbose"))
	connect(e_pull, "onStartRebuildIndexHash", _onPullStartRebuildIndexHash)
	connect(e_pull, "onIndexState", _onPullIndexState)
	connect(e_pull, "onError", _onPullError)
	connect(e_pull, "onUpdateBegin", _onPullUpdateBegin)
	connect(e_pull, "onFinishSendingAssets", _onPullFinishSendingAssets)
	connect(e_pull, "onUpdateEnd", _onPullUpdateEnd)
	connect(e_pull, "onUpdateAction", _onPullUpdateAction)
	connect(e_pull, "onUpdateActionDone", _onPullUpdateActionDone)
	connect(e_pull, "onUpdateReceiveData", _onPullUpdateReceiveData)
	connect(e_pull, "onFileHash", _onPullFileHash)

	if e_dontUpdate or g_game.isOnline() then
		e_pull:checkIsUpdated()
	else
		e_pull:update(function()
			return
		end)
	end
end

function _requestUpdate(pull, needsUpdate, known)
	if g_app.isMobile() or not g_states:isState("menu_updater") and g_account and not not g_account:isLogged() then
		g_states:pushState("menu_updater")
		modules.menu_background.toggleCancelButton()
	end

	if e_checkingUpdate then
		if not known then
			if not e_doingRepair then
				g_app.scheduleRepair("failed update")
				g_app.setAutoRestart(true)
				g_app.quit()
			else
				finishUpdate(tr("Repair failed, please try downloading the game again."))
			end
		else
			finishUpdate(tr("Update finished, but new updates are available!"))
			tryUpdate(tr("New updates available"), 3, e_afterUpdateCallback)
		end
	else
		setUpdateMessage(tr("Calculating updates..."))

		e_updateProgress.totalFiles = 0
		e_updateProgress.startedActions = 0
		e_updateProgress.doneFiles = 0

		refreshLabels()
		preUpdate()
	end
end

function disableUpdaterIP(host, ip)
	if ip ~= "" then
		lWarning("Received a protocol error from host %s (%s) and disabled it for 60 seconds.", host, ip)

		p_disabledUpdaters[ip] = os.time() + 60
	else
		local updater = p_updaters[host]

		if updater then
			lWarning("Received a protocol error from host %s and disabled all its ips for 60 seconds.", host)

			for _, hostIp in ipairs(updater.ips) do
				p_disabledUpdaters[hostIp] = os.time() + 60
			end

			updater.lastResolveDns = os.time()
		end
	end
end

function disableProtocol(protocol)
	local ip = protocol:getStringIp()
	local host = protocol:getConnectingHost()

	disableUpdaterIP(host, ip)

	e_availableUpdaters = e_availableUpdaters - 1

	if e_availableUpdaters > 0 and protocol ~= e_protocol then
		return true
	end

	return false
end

function _onProtocolError(self, code, message)
	if disableProtocol(self) then
		return
	end

	local callback = e_afterUpdateCallback
	local desc = tr("Updater connection failed: %s (error %d)", message, code)

	resetProgress()
	refreshLabels()
	cancelUpdates()
	tryUpdate(desc, 5, callback)
end

function _onPullError(pull, code, message)
	if disableProtocol(e_protocol) then
		return
	end

	local desc = tr("Update failed: %s (error %d)", message, code)

	lError(desc)

	local callback = e_afterUpdateCallback

	resetProgress()
	refreshLabels()
	cancelUpdates()
	setUpdateMessage(desc)

	p_updateTries = p_updateTries + 1

	tryUpdate(desc, 5, callback)
end

function _onPullStartRebuildIndexHash(pull, indexCount)
	setUpdateMessage(tr("Checking files integrity..."))

	e_updateProgress.totalFiles = indexCount
	e_updateProgress.startedActions = indexCount
	e_updateProgress.doneFiles = 0

	refreshLabels()
end

function _onPullIndexState(pull, needsUpdate, known)
	if needsUpdate then
		if e_dontUpdate or g_game.isOnline() then
			local params = {
				temporary = true,
				icon = "xf0ad",
				type = "update-available",
				title = tr("Update available"),
				description = tr("Logout to update")
			}

			if modules.game_notification.getNotification(params.type) then
				return
			end

			local notification = modules.game_notification.addNotificationId(params.type, params.title, params.description, params.icon, nil, function()
				local msgBox = UIMessageBox.displayOkBox("MessageBox", "xf129", tr("A new update is available! Your client will be updated the next time you log in."))

				msgBox:setDestroyOnLoseFocus(true)
			end)

			notification.params = params

			addCustomAssetsPath()
			addCustomThingsPath()
			modules.menu_characters.removeLoginBlock("update")

			return
		end

		local function func()
			_requestUpdate(pull, needsUpdate, known)
		end

		if g_app.isMobile() then
			local minSize = 900
			local checkFunc

			function checkFunc()
				local availableSize = math.floor(g_platform.getAvailableInternalMemorySize() / 1024)

				if availableSize ~= -1 and availableSize < minSize then
					g_game.displayYesNoBox(tr("There's not enough free memory space for the update."), function()
						e_guarder:addEvent(checkFunc)
					end, g_app.quit, false, tr("TRY AGAIN"), tr("QUIT"), true)
				elseif not g_platform.hasWifiConnection() then
					g_game.displayYesNoBox(tr("There's a new update available but you're not connected to Wi-Fi. Update anyway?"), func, g_app.quit, false, tr("UPDATE"), tr("QUIT"), true)
				else
					func()
				end
			end

			checkFunc()
		else
			func()
		end
	else
		local message = tr("No updates needed!")

		if e_doingRepair then
			postUpdate()

			message = tr("Repair completed!")
		elseif e_checkingUpdate then
			postUpdate()

			message = tr("Update finished!")
		end

		if e_afterUpdateCallback then
			e_afterUpdateCallback()
		end

		finishUpdate(message)
		addCustomAssetsPath()
		addCustomThingsPath()

		if g_states:isState("menu_updater") then
			g_states:popState()
		end

		setUpdateMessage(nil)
	end
end

function finishUpdate(message)
	g_settings.setBoolean("firstUpdate", false)

	if g_app.isMobile() then
		setUpdateMessage(nil)
		modules.loading.showLoadingText(message)
	else
		setUpdateMessage(message)
	end

	cancelUpdates()
	refreshLabels()

	p_updateTries = 0
end

function preUpdate()
	if p_testUpdate then
		return
	end

	g_sprites.unload()

	for _, file in pairs(g_resources.listDirectoryFilesRecursive(CLIENT_PATH)) do
		if string.ends(file, ".tmp") or string.ends(file, ".old") then
			g_resources.removeFile(CLIENT_PATH .. "/" .. file)
		end
	end
end

function installShortcut()
	if g_app.getOsCompactName() == "linux" then
		if not g_resources.fileExists("/pxgme-linux") then
			return
		end

		local desktopData = "#!/usr/bin/env xdg-open\n[Desktop Entry]\nCategories=Game;\nComment=PokeXGames\nEncoding=UTF-8\nExec=\"BINARY_PATH\"\nIcon=ICON_PATH\nTerminal=false\nStartupNotify=true\nStartupWMClass=pxgme-linux\nKeywords=game;\nName=PokeXGames\nTerminal=false\nType=Application\nValue=1.0\n"

		desktopData = desktopData:gsub("ICON_PATH", g_resources.getRealPath("/assets/pxgmeclient.png"))
		desktopData = desktopData:gsub("BINARY_PATH", g_resources.getRealPath("/pxgme-linux"))

		g_resources.makeFileExecutable("/pxgme.desktop")
		g_resources.writeFileContents("/pxgme.desktop", desktopData)
	end

	if not e_doingRepair and g_settings.getBoolean("installed-shortcut", false) then
		return
	end

	if g_app.getOsCompactName() == "linux" then
		local desktopFile = g_resources.getRealPath("/pxgme.desktop")
		local menuDesktopFile = g_resources.getHomeDir() .. "/.local/share/applications/pxgme.desktop"

		g_platform.copyFile(desktopFile, menuDesktopFile)

		local userDesktopFile = g_resources.getHomeDir() .. "/Desktop/PokeXGames.desktop"

		g_platform.copyFile(desktopFile, userDesktopFile)
		g_settings.setBoolean("installed-shortcut", true)
	end
end

function postUpdate()
	if g_app.getOsCompactName() == "linux" then
		g_resources.makeFileExecutable("/pxgme-linux")
	end

	installShortcut()

	if not g_app.hasStartupOption("-no-restart") then
		g_app.setAutoRestart(true)
	end

	g_app.quit()
end

function refreshLabels()
	local percent
	local downloadFinished = e_updateProgress.startedActions == e_updateProgress.totalFiles

	if downloadFinished then
		if e_updateProgress.totalFiles == 0 then
			percent = 0
		else
			percent = 100 * e_updateProgress.doneFiles / e_updateProgress.totalFiles
		end
	elseif e_updateProgress.totalBytes > 0 then
		percent = 100 * e_updateProgress.receivedBytes / e_updateProgress.totalBytes
	elseif e_updateProgress.totalFiles > 0 then
		percent = 100 * e_updateProgress.startedActions / e_updateProgress.totalFiles
	else
		percent = 100
	end

	local hours = math.floor(e_updateProgress.eta / 3600)
	local minutes = math.floor(e_updateProgress.eta % 3600 / 60)
	local seconds = e_updateProgress.eta % 3600 % 60

	percent = math.min(percent, 100)

	if downloadFinished then
		e_filesLabel:setText(e_updateProgress.doneFiles .. "/" .. e_updateProgress.totalFiles)

		if e_updateProgress.doneFiles == 0 and e_updateProgress.totalFiles == 0 then
			e_filesLabel:hide()
		else
			e_filesLabel:show()
		end
	else
		e_filesLabel:setText(e_updateProgress.startedActions .. "/" .. e_updateProgress.totalFiles)

		if e_updateProgress.startedActions == 0 and e_updateProgress.totalFiles == 0 then
			e_filesLabel:hide()
		else
			e_filesLabel:show()
		end
	end

	if e_updateProgress.eta > 0 then
		e_etaLabel:setText(string.format("%02d:%02d:%02d", hours, minutes, seconds))
		e_etaLabel:show()
	else
		e_etaLabel:hide()
	end

	if e_updateProgress.instantSpeed > 0 then
		if e_updateProgress.instantSpeed > 1000000000 then
			e_speedLabel:setText(string.format("%.2f GB/s", e_updateProgress.instantSpeed / 1000000000))
		elseif e_updateProgress.instantSpeed > 1000000 then
			e_speedLabel:setText(string.format("%.2f MB/s", e_updateProgress.instantSpeed / 1000000))
		else
			e_speedLabel:setText(string.format("%.2f KB/s", e_updateProgress.instantSpeed / 1000))
		end

		e_speedLabel:show()
	else
		e_speedLabel:hide()
	end

	if e_updateProgress.totalBytes > 0 then
		e_sizeLabel:setText(string.format("%.2fMB " .. tr("of") .. " %.2fMB", e_updateProgress.receivedBytes / 1000000, e_updateProgress.totalBytes / 1000000))
		e_sizeLabel:show()
	else
		e_sizeLabel:hide()
	end

	e_progressBar:applyTransition(g_app.isMobile() and "percent" or "value", percent, "100ms")

	if p_updateMessage and not g_app.isMobile() then
		modules.menu_status.update(p_updateMessage .. string.format(" (%.1f%%)", percent))
	end
end

function resetProgress()
	e_updateProgress.totalFiles = 0
	e_updateProgress.totalBytes = 0
	e_updateProgress.startedActions = 0
	e_updateProgress.doneFiles = 0
	e_updateProgress.eta = 0
	e_updateProgress.speed = 0
	e_updateProgress.instantSpeed = 0
	e_updateProgress.receivedBytes = 0
end

function _onPullUpdateEnd(pull, changed)
	if p_testUpdate then
		finishUpdate(tr("Update finished!"))
		addCustomAssetsPath()
		addCustomThingsPath()

		return
	end

	e_checkingUpdate = true

	pull:checkIsUpdated()
end

function _onPullFileHash(pull)
	e_updateProgress.doneFiles = e_updateProgress.doneFiles + 1

	e_guarder:readdEvent("refresh-labels", refreshLabels)
end

function _onPullUpdateBegin(pull, totalBytes, totalFiles)
	if e_dontUpdate or g_game.isOnline() then
		lError("help! _onPullUpdateBegin when it shouldn't! dontupdate %s, isOnline %s", e_dontUpdate, g_game.isOnline())
	end

	if not g_states:isState("menu_updater") and not g_app.isMobile() then
		e_menu:setCustomState("reduced", true)
		modules.menu_login.showUpdater(e_menu)
		e_menu:on()
	end

	if g_app.isMobile() then
		modules.loading.hideLoadingText()
	end

	setUpdateMessage(tr("Updating..."))
	resetProgress()

	e_updateProgress.totalFiles = totalFiles
	e_updateProgress.totalBytes = totalBytes
	e_updateProgress.speed = e_protocol:getReceivedBytesSpeed()
	e_updateProgress.instantSpeed = e_protocol:getInstantReceivedBytesSpeed()
	e_checkSpeedEvent = g_eventDispatcher.cycle(function()
		e_updateProgress.speed = e_protocol:getReceivedBytesSpeed()
		e_updateProgress.instantSpeed = e_protocol:getInstantReceivedBytesSpeed()

		if e_updateProgress.speed > 0 then
			e_updateProgress.eta = math.ceil((e_updateProgress.totalBytes - e_updateProgress.receivedBytes) / e_updateProgress.speed)
		else
			e_updateProgress.eta = 0
		end

		refreshLabels()
	end, 100)

	e_protocol:restartTrafficCounter()
	e_protocol:trackTraffic()
	refreshLabels()
end

function _onPullFinishSendingAssets(pull)
	setUpdateMessage(tr("Writing files to the disk.."))
	e_checkSpeedEvent:cancel()

	e_checkSpeedEvent = nil

	refreshLabels()
end

function _onPullUpdateAction(pull, path)
	e_updateProgress.startedActions = e_updateProgress.startedActions + 1
end

function _onPullUpdateActionDone(pull, path, success, file)
	e_updateProgress.doneFiles = e_updateProgress.doneFiles + 1

	refreshLabels()
end

function _onPullUpdateReceiveData(pull, size)
	e_updateProgress.receivedBytes = e_updateProgress.receivedBytes + size
end
