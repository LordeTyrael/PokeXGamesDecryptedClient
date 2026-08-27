-- chunkname: @/assets/modules/game_diagnostic/diagnostic.klua

ServerDiagnosticExtended = AdditionalExtendedIds.ServerDiagnostic

local p_codes = {}
local p_window, p_profilerWindow, p_profileButton
local DEFAULT_DELAY = 100
local p_diagnostics = {
	{
		id = "info",
		delay = 1000,
		code = "      return g_Game.getServerNameById(getServerId()),\n             getServerDiagnostic('uptime'),\n             getServerDiagnostic('mem')/1000,\n             getServerDiagnostic('game_players_count'),\n             getServerDiagnostic('game_npcs_count'),\n             getServerDiagnostic('game_monsters_count'),\n             getServerDiagnostic('game_waitlist_count'),\n             getServerDiagnostic('game_tiles_count'),\n             getServerDiagnostic('game_items_count'),\n             getServerDiagnostic('game_creatures_walking_count'),\n             getServerDiagnostic('game_monsters_attacking_count'),\n             getServerDiagnostic('game_monsters_active_count'),\n             getServerDiagnostic('game_allocated_creatures_count'),\n             getServerDiagnostic('game_spawn_monsters_count')\n    ",
		cb = function(worldName, uptime, mem, players, npcs, monsters, waitlist, tiles, items, walking, attacking, active, creatures, spawns)
			uptime = uptime:gsub("%.", "")

			local label = p_window:recursiveGetChildById("serverInfo")

			label:show()
			label:setText(string.format("%s\nOnline for %s\n" .. "Memory: %.2f MB\n" .. "%d Monsters  %d NPCs  %d Waitlist  %d Players\n" .. "%d Tiles  %d Items %d Creatures\n" .. "%d Walking Creatures  %d Active Monsters\n" .. "%d Monsters Attacking  %d Monsters Spawns", worldName, uptime, mem, monsters, npcs, waitlist, players, tiles, items, creatures, walking, active, attacking, spawns))
		end
	},
	{
		id = "lag",
		code = "return getServerDiagnostic('lag')",
		delay = DEFAULT_DELAY,
		cb = function(res)
			local diagnosticPanel = p_window:recursiveGetChildById("serverLag")
			local plot = diagnosticPanel:getChildById("plot")
			local legend = diagnosticPanel:getChildById("legend")

			diagnosticPanel:show()
			plot:pushData(res)
			legend:setText(string.format("Server Lag\nLST: %.2f\nMAX: %.2f\nAVG: %.2f\nMIN: %.2f", plot:getDataLast(), plot:getDataMax(), plot:getDataAverage(), plot:getDataMin()))
		end
	},
	{
		id = "mem",
		code = "return collectgarbage(\"count\")/1000",
		delay = DEFAULT_DELAY,
		cb = function(res)
			local diagnosticPanel = p_window:recursiveGetChildById("luaMem")
			local plot = diagnosticPanel:getChildById("plot")
			local legend = diagnosticPanel:getChildById("legend")

			diagnosticPanel:show()
			plot:pushData(res)
			legend:setText(string.format("Lua MEM\nLST: %.1fMB\nMAX: %.1fMB\nAVG: %.1fMB\nMIN: %.1fMB", plot:getDataLast(), plot:getDataMax(), plot:getDataAverage(), plot:getDataMin()))
		end
	},
	{
		id = "event",
		code = "return getServerDiagnostic('event_time')/1000000",
		delay = DEFAULT_DELAY,
		cb = function(res)
			local diagnosticPanel = p_window:recursiveGetChildById("event")
			local plot = diagnosticPanel:getChildById("plot")
			local legend = diagnosticPanel:getChildById("legend")

			diagnosticPanel:show()
			plot:pushData(res)
			legend:setText(string.format("Event Cycles\nLST: %.2fM\nMAX: %.2fM\nAVG: %.2f\nMIN: %.2fM", plot:getDataLast(), plot:getDataMax(), plot:getDataAverage(), plot:getDataMin()))
		end
	},
	{
		id = "lua",
		code = "return getServerDiagnostic('lua_time')/1000000",
		delay = DEFAULT_DELAY,
		cb = function(res)
			local diagnosticPanel = p_window:recursiveGetChildById("lua")
			local plot = diagnosticPanel:getChildById("plot")
			local legend = diagnosticPanel:getChildById("legend")

			diagnosticPanel:show()
			plot:pushData(res)
			legend:setText(string.format("Lua Cycles\nLST: %.2fM\nMAX: %.2fM\nAVG: %.2fM\nMIN: %.2fM", plot:getDataLast(), plot:getDataMax(), plot:getDataAverage(), plot:getDataMin()))
		end
	},
	{
		id = "SQL",
		code = "return getServerDiagnostic('mysql_total_time')/1000000",
		delay = DEFAULT_DELAY,
		cb = function(res)
			local diagnosticPanel = p_window:recursiveGetChildById("sql")
			local plot = diagnosticPanel:getChildById("plot")
			local legend = diagnosticPanel:getChildById("legend")

			diagnosticPanel:show()
			plot:pushData(res)
			legend:setText(string.format("SQL Cycles\nLST: %.1fM\nMAX: %.1fM\nAVG: %.1fM\nMIN: %.1fM", plot:getDataLast(), plot:getDataMax(), plot:getDataAverage(), plot:getDataMin()))
		end
	},
	{
		id = "luacount",
		code = "return getServerDiagnostic('lua_count')",
		delay = DEFAULT_DELAY,
		cb = function(res)
			local diagnosticPanel = p_window:recursiveGetChildById("luacount")
			local plot = diagnosticPanel:getChildById("plot")
			local legend = diagnosticPanel:getChildById("legend")

			diagnosticPanel:show()
			plot:pushData(res)
			legend:setText(string.format("Lua Calls\nLST: %.2f\nMAX: %.2f\nAVG: %.2f\nMIN: %.2f", plot:getDataLast(), plot:getDataMax(), plot:getDataAverage(), plot:getDataMin()))
		end
	},
	{
		id = "sqlcount",
		code = "return getServerDiagnostic('mysql_total_count')",
		delay = DEFAULT_DELAY,
		cb = function(res)
			local diagnosticPanel = p_window:recursiveGetChildById("sqlcount")
			local plot = diagnosticPanel:getChildById("plot")
			local legend = diagnosticPanel:getChildById("legend")

			diagnosticPanel:show()
			plot:pushData(res)
			legend:setText(string.format("SQL Queries\nLST: %.2f\nMAX: %.2f\nAVG: %.2f\nMIN: %.2f", plot:getDataLast(), plot:getDataMax(), plot:getDataAverage(), plot:getDataMin()))
		end
	},
	{
		id = "eventcount",
		code = "return getServerDiagnostic('event_count')",
		delay = DEFAULT_DELAY,
		cb = function(res)
			local diagnosticPanel = p_window:recursiveGetChildById("eventcount")
			local plot = diagnosticPanel:getChildById("plot")
			local legend = diagnosticPanel:getChildById("legend")

			diagnosticPanel:show()
			plot:pushData(res)
			legend:setText(string.format("Events\nLST: %.2f\nMAX: %.2f\nAVG: %.2f\nMIN: %.2f", plot:getDataLast(), plot:getDataMax(), plot:getDataAverage(), plot:getDataMin()))
		end
	},
	{
		id = "schedulecount",
		code = "return getServerDiagnostic('scheduler_count')",
		delay = DEFAULT_DELAY,
		cb = function(res)
			local diagnosticPanel = p_window:recursiveGetChildById("schedulecount")
			local plot = diagnosticPanel:getChildById("plot")
			local legend = diagnosticPanel:getChildById("legend")

			diagnosticPanel:show()
			plot:pushData(res)
			legend:setText(string.format("Schedules\nLST: %.2f\nMAX: %.2f\nAVG: %.2f\nMIN: %.2f", plot:getDataLast(), plot:getDataMax(), plot:getDataAverage(), plot:getDataMin()))
		end
	}
}

function init()
	g_gameRootPanel:bindKeyDown("F11", toggle)
end

local p_initialized = false

function lazyInit()
	g_game.handleExtended(ServerDiagnosticExtended, _onServerCodeResponse)

	e_styler = g_styler:fork("diagnostic"):import("profiler")
	p_window = e_styler:createWidget("DiagnosticWindow", g_gameRootPanel)
	p_profilerWindow = e_styler:createWidget("ProfilerWindow", g_gameRootPanel)
	p_profileButton = p_window:recursiveGetChildById("luaProfileButton")
	e_guarder = guarder.new(p_window, p_profilerWindow)

	e_guarder:connect(g_game, "onGameEnd", offline)
	e_guarder:connect(g_game, "onMapKnown", online)

	if g_game.isOnline() then
		online()
	end

	p_initialized = true
end

function terminate()
	g_gameRootPanel:unbindKeyDown("F11", toggle)

	if not p_initialized then
		return
	end

	hide()
	e_guarder:destroy()
	g_game.unhandleExtended(ServerDiagnosticExtended)

	p_codes = {}
end

function online()
	if g_game.isGM() then
		-- block empty
	end

	_.each(p_window:recursiveGetChildren(), function(_, w)
		if w:getId() == "plot" then
			w:clearData()
		elseif w:getId() == "legend" then
			w:clearText()
		end
	end)
end

function offline()
	hide()
end

function toggle()
	if not g_game.isGM() then
		return
	end

	if not p_initialized then
		lazyInit()
	end

	if p_window:isVisible() then
		hide()
	else
		show()
	end
end

function show()
	if not g_game.isGM() then
		return
	end

	if p_window:isVisible() then
		return
	end

	_.each(p_diagnostics, function(_, diagnostic)
		sendServerLuaCode(diagnostic.id, diagnostic.code, diagnostic.delay)
		handleServerCodeResponse(diagnostic.id, diagnostic.cb)
	end)
	p_window:show()
	g_game.setPingDelay(40)
end

function hide()
	if p_window:isExplicitlyVisible() then
		p_window:hide()
		g_game.setPingDelay(1000)
		_.each(p_diagnostics, function(_, diagnostic)
			unhandleServerCodeResponse(diagnostic.id, diagnostic.cb)
		end)
	end

	if p_profilerWindow:isVisible() then
		toggleLuaProfile()
	end
end

function sendServerLuaCode(id, code, delay)
	delay = delay or 0

	g_game.enableBotCall()
	g_game.sendExtended(ServerDiagnosticExtended, "start", id, code, delay)
	g_game.disableBotCall()
end

function cancelServerLuaCode(id)
	g_game.enableBotCall()
	g_game.sendExtended(ServerDiagnosticExtended, "stop", id)
	g_game.disableBotCall()
end

function handleServerCodeResponse(id, cb)
	if p_codes[id] then
		lWarning("Server code response already handled: " .. id)
	end

	p_codes[id] = cb
end

function unhandleServerCodeResponse(id, cb)
	p_codes[id] = nil

	if g_game.isOnline() then
		cancelServerLuaCode(id)
	end
end

function _onServerCodeResponse(id, ...)
	if p_codes[id] then
		p_codes[id](...)
	elseif id == "profiler" then
		p_profilerWindow:setText(...)
		print("New profile information (interval " .. p_profilerWindow:recursiveGetChildById("updateInterval"):getText() .. ")")
		print(...)
	elseif id == "profiler_start" then
		p_profileButton:setText("Stop Lua Profiler")
	elseif id == "profiler_stop" then
		p_profileButton:setText("Start Lua Profiler")
	else
		lWarning("Unhandled server code response: " .. tostring(id))
	end
end

function startProfile()
	sendServerLuaCode("profiler_start", "    local res = 'failed'\n    pcall(function()\n      if reports then\n        g_modules.jitprofiler.stop()\n      end\n      reports = { 'Collecting data...' }\n      res = 'started'\n    end)\n    return res\n  ")
	p_profilerWindow:show()
end

function refreshProfile()
	if not p_profilerWindow or not p_profilerWindow:isVisible() then
		return
	end

	local profileOpts = ""
	local stackDepth = tonumber(p_profilerWindow:recursiveGetChildById("stackDepth"):getText()) or 0

	stackDepth = math.clamp(math.floor(stackDepth), 0, 128)

	if stackDepth > 0 then
		profileOpts = profileOpts .. string.format("%d", stackDepth)
	end

	local inverseStackDepth = tonumber(p_profilerWindow:recursiveGetChildById("inverseStackDepth"):getText()) or 0

	inverseStackDepth = math.clamp(math.floor(inverseStackDepth), 0, 128)

	if inverseStackDepth > 0 then
		profileOpts = profileOpts .. string.format("-%d", inverseStackDepth)
	end

	if p_profilerWindow:recursiveGetChildById("showFullPaths"):isChecked() then
		profileOpts = profileOpts .. "p"
	end

	if p_profilerWindow:recursiveGetChildById("showModuleLines"):isChecked() then
		profileOpts = profileOpts .. "l"
	end

	if p_profilerWindow:recursiveGetChildById("showVMStates"):isChecked() then
		profileOpts = profileOpts .. "v"
	end

	if p_profilerWindow:recursiveGetChildById("showVMZones"):isChecked() then
		profileOpts = profileOpts .. "z"
	end

	if p_profilerWindow:recursiveGetChildById("showSampleCounts"):isChecked() then
		profileOpts = profileOpts .. "r"
	end

	local minimumPercentage = tonumber(p_profilerWindow:recursiveGetChildById("minimumPercentage"):getText()) or 3

	minimumPercentage = math.clamp(math.floor(minimumPercentage), 0, 100)

	local sampleInterval = tonumber(p_profilerWindow:recursiveGetChildById("sampleInterval"):getText()) or 10

	sampleInterval = math.clamp(math.floor(sampleInterval), 1, 1000)
	profileOpts = profileOpts .. string.format("m%di%d", minimumPercentage, sampleInterval)

	local updateInterval = tonumber(p_profilerWindow:recursiveGetChildById("updateInterval"):getText()) or 1000

	updateInterval = math.clamp(math.floor(updateInterval), 100, 3600000)

	cancelServerLuaCode("profiler")
	sendServerLuaCode("profiler", "    local res = 'failed'\n    pcall(function()\n      if not reports then\n        res = 'stopped'\n        return\n      end\n      g_modules.jitprofiler.stop()\n      res = table.concat(reports)\n      local totable = {}\n      reports = totable\n      local out = {}\n      out.write = function(self, text)\n        pcall(function()\n          table.insert(totable, text)\n        end)\n      end\n      g_modules.jitprofiler.start('" .. profileOpts .. "', out)\n    end)\n    return res\n  ", updateInterval)
	p_profilerWindow:setText("Collecting data...")
	p_profileButton:setText("Stop Lua Profiler")
end

function stopProfile()
	cancelServerLuaCode("profiler")
	sendServerLuaCode("profiler_stop", "    local res = 'failed'\n    pcall(function()\n      if reports then\n        g_modules.jitprofiler.stop()\n        res = table.concat(reports)\n        reports = nil\n      end\n    end)\n    return res\n  ")
	p_profilerWindow:hide()
end

function toggleLuaProfile()
	if not p_profilerWindow:isVisible() then
		startProfile()
		refreshProfile()
	else
		stopProfile()
	end
end
