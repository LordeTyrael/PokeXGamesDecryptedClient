-- chunkname: @/assets/modules/stats/stats.klua

local p_logLocked = false
local p_crashes = {}
local p_errors
local p_clickTimestamps = {}
local p_guarder, p_firstUpdate, p_lastBotCheck
local MAX_ERRORS = 30
local _onLog, _onGameStart, _onGameEnd, _checkBot

function init()
	p_styler = g_styler:fork("stats")
	e_crashReportWindow = p_styler:createWidget("CrashReportWindow", g_rootWidget)
	p_guarder = guarder.new(e_crashReportWindow)

	p_guarder:cycleEvent(_checkBot, 60000, false)
	p_guarder:connect(g_logger, "onLog", _onLog)
	p_guarder:connect(g_game, "onGameStart", _onGameStart)
	p_guarder:connect(g_game, "onGameEnd", _onGameEnd)
	p_guarder:connect(g_game, "onExecuteActionBarHotkey", _onExecuteActionBarHotkey)
	p_guarder:connect(g_mouse, "onMouseMove", _onMouseMove)

	if g_game.isOnline() then
		e_mapClicks = g_settings.getTable(string.format("stats-clicks-data-%s", g_account:getSettingsHash())) or {}
	end

	p_errors = g_settings.getTable("log-errors") or {}
	p_firstUpdate = g_settings.getBoolean("firstUpdate", true)
	p_lastBotCheck = g_clock.millis()
	e_suspiciousActions = {}
	e_trackedMouseMovementCount = 0
end

function terminate()
	if not p_firstUpdate then
		g_settings.set("log-errors", p_errors)
	end

	g_gameWeb:cancelEnvRequests()
	p_guarder:destroy()

	p_guarder = nil
end

function sendAnalytics(analyticType, action, data)
	g_game.sendExtended(AdditionalExtendedIds.Analytics, analyticType, action, data)
end

local function addError(desc, timestamp)
	if #p_errors >= MAX_ERRORS then
		return
	end

	local state = g_states:getState() or "unknown state"
	local position = {
		y = 0,
		x = 0,
		z = 0
	}

	if g_game.isOnline() then
		state = nil
		position = g_localPlayer:getPosition()
	end

	if g_game.isWatching() then
		state = string.format("GTV, %s", g_localPlayer:getName())
	elseif modules.game_tv and modules.game_tv.isWatching() then
		state = string.format("TV, %s", modules.game_tv.getCameramanName())
	end

	table.insert(p_errors, {
		desc = desc,
		timestamp = timestamp,
		state = state,
		position = position
	})

	if not p_guarder:isAcquired("send-errors") or not g_game.isOnline() then
		p_guarder:rescheduleEvent("send-errors", sendErrors, 1000)
	end
end

function registerCrashReport()
	local lastReport

	for file in ivalues(g_resources.listDirectoryFiles("/")) do
		if file:match("crash%-[0-9]+%.log$") then
			file = "/" .. file

			local report = g_resources.readFileContents(file, true)

			if report and #report > 0 then
				local data = {
					comment = "no comment",
					machine = g_crypt.getMachineGUID(),
					build_number = RELEASE_NUMBER,
					report = report,
					file = file
				}

				table.insert(p_crashes, data)

				lastReport = data
			end
		end
	end

	if not gameutil.isDevServer() and lastReport and lastReport.report:find("Running") then
		e_crashReportWindow:raiseActivate()

		e_crashReportWindow.reportData = lastReport
	else
		e_crashReportWindow:disable()
	end
end

function sendCrashReport()
	if not g_game.isOnline() or g_game.isWatching() then
		return
	end

	for data in values(p_crashes) do
		lDebugYellow("Sending crash report %s", data.file)
		g_resources.removeFile(data.file)

		data.file = nil

		sendAnalytics("NewClient", "Crash", data)
	end

	p_crashes = {}
end

function sendCrashReportComment()
	e_crashReportWindow:hide()
	e_crashReportWindow:disable()

	if p_reportComment:getText():len() > 0 and e_crashReportWindow.reportData then
		e_crashReportWindow.reportData.comment = p_reportComment:getText()
		e_crashReportWindow.reportData = nil

		local messageBox = UIMessageBox.displayOkBox("MessageBox", "xf00c", tr("Your report has been submitted. Thank you for your support!"))

		messageBox:setDestroyOnLoseFocus(true)
		messageBox:mergeStyle(OTMLNode.fromTable({
			["icon-color"] = colortostring(Color.fromAlias("pallet-green-idle"))
		}))
	end

	sendCrashReport()
end

function cancelCrashReportComment()
	e_crashReportWindow:hide()
	e_crashReportWindow:disable()
	sendCrashReport()
end

function getMachineData()
	return {
		id = g_crypt.getMachineGUID(),
		uuid = g_crypt.getMachineUUID(),
		name = g_platform.getMachineName(),
		cpu = g_platform.getCPUName(),
		cpu_cores = g_platform.getNumberOfCPUs(),
		ram = g_platform.getTotalSystemMemory(),
		os_name = g_app.getOsCompactName(),
		os_version = g_platform.getOsVersion(),
		os_guid = g_platform.getMachineGUID(),
		os_language = g_platform.getOsLanguage(),
		os_user = g_platform.getUserName(),
		os_home_dir = g_resources.getHomeDir(),
		mac_hash = g_platform.getMacHash(),
		volume_hash = g_platform.getVolumeHash(),
		build_number = g_app.getVersion(),
		build_commit = g_app.getBuildCommit(),
		build_date = g_app.getBuildDate(),
		build_arch = g_app.getBuildArch(),
		app_dir = g_resources.getBaseDir(),
		app_language = g_app.getLanguage(),
		app_max_fps = g_app.getMaxFps(),
		app_args = getFormattedStartupOptions(),
		graphics_vendor = g_painter.getVendor(),
		graphics_renderer = g_painter.getRenderer(),
		graphics_version = g_painter.getVersion(),
		painter_vsync = g_window.isVsync(),
		painter_async = g_painter.isAsync(),
		painter_name = g_painter.getName(),
		window_width = g_window.getWidth(),
		window_height = g_window.getHeight(),
		window_maximized = g_window.isMaximized(),
		window_fullscreen = g_window.isFullscreen(),
		volume_master = g_settings.getNumber("masterVolume"),
		volume_music = g_settings.getNumber("musicVolume"),
		volume_interface = g_settings.getNumber("interfaceVolume"),
		volume_environment = g_settings.getNumber("environmentVolume"),
		volume_effects = g_settings.getNumber("effectsVolume")
	}
end

function sendMachine()
	sendAnalytics("NewClient", "Machine", getMachineData())
end

function sendErrors()
	if not g_game.isOnline() then
		return
	end

	local errors = p_errors

	p_errors = {}

	if g_app.isDevelMode() then
		return
	end

	local data = {
		machine = g_crypt.getMachineGUID(),
		binary_version = g_app.getBinaryVersion(),
		build_commit = g_app.getBuildCommit(),
		errors = errors
	}

	sendAnalytics("NewClient", "Error", data)
end

function _onLog(level, desc, timestamp)
	if p_logLocked then
		return
	end

	if level == LogLevel.Error then
		p_logLocked = true

		addError(desc, timestamp)

		p_logLocked = false
	end
end

function _onGameStart()
	sendMachine()

	if not g_game.isWatching() then
		if e_crashReportWindow:isExplicitlyEnabled() then
			registerCrashReport()
		else
			sendCrashReport()
		end
	end

	if not table.empty(p_errors) then
		p_guarder:rescheduleEvent("send-errors", sendErrors, 1000)
	end

	e_mapClicks = g_settings.getTable(string.format("stats-clicks-data-%s", g_account:getSettingsHash())) or {}
end

function _onGameEnd()
	g_settings.set(string.format("stats-clicks-data-%s", g_account:getSettingsHash()), e_mapClicks)

	e_suspiciousActions = {}
	e_trackedMouseMovementCount = 0
	e_lastTrackedAction = nil
end

function _onMapClick(pos, origin)
	local posHash = string.format("%05d%05d%03d", pos.x, pos.y, pos.z)

	if e_mapClicks[posHash] then
		return
	end

	local timestamps = p_clickTimestamps[posHash] or {}
	local now = g_clock.millis()
	local timeSinceLast = now - (timestamps[#timestamps] or 0)

	if timeSinceLast < 500 then
		return
	elseif timeSinceLast > 900000 then
		timestamps = {}
	end

	table.insert(timestamps, now)

	p_clickTimestamps[posHash] = timestamps

	local count = #timestamps
	local suspicious = false
	local reason = ""

	if count > 50 then
		suspicious = true
		reason = "too many"
	elseif count > 15 then
		local sumDelay = 0
		local delays = {}

		for i = 2, count do
			local timestamp = timestamps[i]
			local prevTimestamp = timestamps[i - 1]
			local delay = timestamp - prevTimestamp

			sumDelay = sumDelay + delay

			table.insert(delays, delay)
		end

		local averageDelay = sumDelay / (count - 1)
		local sumStdev = 0

		for delay in ivalues(delays) do
			sumStdev = sumStdev + (delay - averageDelay)^2
		end

		local stdev = math.sqrt(sumStdev / #delays)
		local coefficientVariation = stdev / averageDelay

		suspicious = coefficientVariation < 0.5
		reason = string.format("variation %.2f avg %d", coefficientVariation, averageDelay)
	end

	if suspicious then
		e_mapClicks[posHash] = true

		g_game.sendExtended(AdditionalExtendedIds.Bot, string.format("clicks %s %s %05d %05d %03d", reason, count, pos.x, pos.y, pos.z))
	end
end

function _onExecuteActionBarHotkey(action, itemId, thing)
	if action.useType ~= ActionUseType.Quick then
		return
	end

	if thing:isPokeball() then
		return
	end

	if IgnoreActionItems[itemId] then
		return
	end

	local data = {
		suspicion = 0,
		item = itemId,
		mousePos = g_mouse:getCursorPosition(),
		mouseMovements = e_trackedMouseMovementCount
	}

	if thing:isItem() then
		data.target = string.format("Item %s", thing:getId())
	elseif thing:isCreature() then
		data.target = string.format("Creature %s", thing:getName())
	end

	if thing:isInInterface() then
		data.location = "interface"
	else
		data.pos = thing:getPosition()
		data.location = gameutil.formatPos(thing:getPosition())
	end

	if data.pos then
		local lastAction = e_lastTrackedAction

		if lastAction then
			if data.mouseMovements > 0 then
				data.mouseDiff = {
					x = lastAction.mousePos.x - data.mousePos.x,
					y = lastAction.mousePos.y - data.mousePos.y
				}
			end

			if lastAction.pos then
				data.posDiff = {
					x = data.pos.x - lastAction.pos.x,
					y = data.pos.y - lastAction.pos.y
				}
			end
		end
	end

	if data.mouseMovements == 1 then
		if data.posDiff and data.mouseDiff and (data.posDiff.x ~= 0 or data.posDiff.y ~= 0) and (data.mouseDiff.x > 10 or data.mouseDiff.y > 10) then
			data.suspicion = data.suspicion + 1
		end

		local windowSize = g_window.getSize()

		if data.mouseDiff and (data.mouseDiff.x >= windowSize.width * 0.01 or data.mouseDiff.y >= windowSize.height * 0.01) then
			data.suspicion = data.suspicion + 1
		end
	end

	if data.suspicion >= 2 then
		table.insert(e_suspiciousActions, data)

		if #e_suspiciousActions >= 5 then
			g_game.sendExtended(AdditionalExtendedIds.Bot, "actions", e_suspiciousActions)

			e_suspiciousActions = {}
		end
	end

	e_lastTrackedAction = data
	e_trackedMouseMovementCount = 0
end

function _onMouseMove(mousePos)
	if not g_game.isOnline() then
		return
	end

	e_trackedMouseMovementCount = e_trackedMouseMovementCount + 1
end

local programs = {
	{
		search = {
			116,
			123,
			118,
			120,
			106,
			115,
			58,
			58
		},
		name = {
			74,
			112,
			108,
			122
		}
	},
	{
		search = {
			55,
			54,
			51,
			53,
			56,
			58,
			62,
			58,
			58,
			59,
			66,
			61,
			66
		},
		name = {
			78,
			99,
			102,
			118,
			116,
			78,
			108,
			116,
			121,
			111,
			125
		}
	}
}

function _checkBot()
	p_lastBotCheck = g_clock.millis()

	if not g_game.isOnline() then
		return
	end

	local windowTitle = g_window.getSystemTitle()
	local foundBot

	if windowTitle ~= "PokeXGames" and windowTitle ~= "PokeXGames - Restarting" then
		foundBot = "Title Modified: " .. g_window.getTitle()
	else
		for program in ivalues(programs) do
			local search = ""

			for i, char in ipairs(program.search) do
				search = search .. string.char(char - i)
			end

			if g_platform.isProcessRunning(search, "") then
				local bName = ""

				for i, char in ipairs(program.name) do
					bName = bName .. string.char(char - i)
				end

				foundBot = string.format("%s|%s", bName, g_platform.getWindowProcessName(search))

				break
			end
		end
	end

	if foundBot then
		g_game.sendExtended(AdditionalExtendedIds.Bot, foundBot)
	end
end

function getLastBotCheck()
	return p_lastBotCheck
end
