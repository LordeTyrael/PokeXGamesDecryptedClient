-- chunkname: @/assets/modules/diagnostic/diagnostic.klua32

ServerDiagnostics = {
	{
		id = "info",
		cb = function(res)
			worldName = res.serverName
			uptime = res.uptime
			mem = res.mem
			waitlist = res.game_waitlist_count
			tiles = res.game_tiles_count
			items = res.game_items_count
			creatures = res.game_allocated_creatures_count
			monsters = res.game_monsters_count
			npcs = res.game_npcs_count
			players = res.game_players_count
			walking = res.game_creatures_walking_count
			active = res.game_monsters_active_count
			attacking = res.game_monsters_attacking_count
			spawns = res.game_spawn_monsters_count

			local label = e_serverWindow:recursiveGetChildById("serverInfo")

			label:show()
			label:setText(string.format("%s\nOnline for %s\n" .. "Memory: %.2f MB\n" .. "%d Waitlist\n" .. "%d Tiles\n" .. "%d Items\n" .. "%d Creatures\n" .. "%d Monsters\n" .. "%d NPCs\n" .. "%d Players\n" .. "%d Walking Creatures\n" .. "%d Active Monsters\n" .. "%d Monsters Attacking\n" .. "%d Monsters Spawns", worldName, uptime, mem, waitlist, tiles, items, creatures, monsters, npcs, players, walking, active, attacking, spawns))
		end
	},
	{
		id = "lag",
		cb = function(res)
			local diagnosticPanel = e_serverWindow:recursiveGetChildById("serverLag")
			local plot = diagnosticPanel:getChildById("plot")
			local legend = diagnosticPanel:getChildById("legend")

			diagnosticPanel:show()
			plot:pushData(res)
			legend:setText(string.format("Server Lag\nLST: %.2f\nMAX: %.2f\nAVG: %.2f\nMIN: %.2f", plot:getDataLast(), plot:getDataMax(), plot:getDataAverage(), plot:getDataMin()))
		end
	},
	{
		id = "mem",
		cb = function(res)
			local diagnosticPanel = e_serverWindow:recursiveGetChildById("luaMem")
			local plot = diagnosticPanel:getChildById("plot")
			local legend = diagnosticPanel:getChildById("legend")

			diagnosticPanel:show()
			plot:pushData(res)
			legend:setText(string.format("Lua MEM\nLST: %.1fMB\nMAX: %.1fMB\nAVG: %.1fMB\nMIN: %.1fMB", plot:getDataLast(), plot:getDataMax(), plot:getDataAverage(), plot:getDataMin()))
		end
	},
	{
		id = "event",
		cb = function(res)
			local diagnosticPanel = e_serverWindow:recursiveGetChildById("event")
			local plot = diagnosticPanel:getChildById("plot")
			local legend = diagnosticPanel:getChildById("legend")

			diagnosticPanel:show()
			plot:pushData(res)
			legend:setText(string.format("Event Cycles\nLST: %.2fM\nMAX: %.2fM\nAVG: %.2f\nMIN: %.2fM", plot:getDataLast(), plot:getDataMax(), plot:getDataAverage(), plot:getDataMin()))
		end
	},
	{
		id = "lua",
		cb = function(res)
			local diagnosticPanel = e_serverWindow:recursiveGetChildById("lua")
			local plot = diagnosticPanel:getChildById("plot")
			local legend = diagnosticPanel:getChildById("legend")

			diagnosticPanel:show()
			plot:pushData(res)
			legend:setText(string.format("Lua Cycles\nLST: %.2fM\nMAX: %.2fM\nAVG: %.2fM\nMIN: %.2fM", plot:getDataLast(), plot:getDataMax(), plot:getDataAverage(), plot:getDataMin()))
		end
	},
	{
		id = "SQL",
		cb = function(res)
			local diagnosticPanel = e_serverWindow:recursiveGetChildById("sql")
			local plot = diagnosticPanel:getChildById("plot")
			local legend = diagnosticPanel:getChildById("legend")

			diagnosticPanel:show()
			plot:pushData(res)
			legend:setText(string.format("SQL Cycles\nLST: %.1fM\nMAX: %.1fM\nAVG: %.1fM\nMIN: %.1fM", plot:getDataLast(), plot:getDataMax(), plot:getDataAverage(), plot:getDataMin()))
		end
	},
	{
		id = "luacount",
		cb = function(res)
			local diagnosticPanel = e_serverWindow:recursiveGetChildById("luacount")
			local plot = diagnosticPanel:getChildById("plot")
			local legend = diagnosticPanel:getChildById("legend")

			diagnosticPanel:show()
			plot:pushData(res)
			legend:setText(string.format("Lua Calls\nLST: %.2f\nMAX: %.2f\nAVG: %.2f\nMIN: %.2f", plot:getDataLast(), plot:getDataMax(), plot:getDataAverage(), plot:getDataMin()))
		end
	},
	{
		id = "sqlcount",
		cb = function(res)
			local diagnosticPanel = e_serverWindow:recursiveGetChildById("sqlcount")
			local plot = diagnosticPanel:getChildById("plot")
			local legend = diagnosticPanel:getChildById("legend")

			diagnosticPanel:show()
			plot:pushData(res)
			legend:setText(string.format("SQL Queries\nLST: %.2f\nMAX: %.2f\nAVG: %.2f\nMIN: %.2f", plot:getDataLast(), plot:getDataMax(), plot:getDataAverage(), plot:getDataMin()))
		end
	},
	{
		id = "eventcount",
		cb = function(res)
			local diagnosticPanel = e_serverWindow:recursiveGetChildById("eventcount")
			local plot = diagnosticPanel:getChildById("plot")
			local legend = diagnosticPanel:getChildById("legend")

			diagnosticPanel:show()
			plot:pushData(res)
			legend:setText(string.format("Events\nLST: %.2f\nMAX: %.2f\nAVG: %.2f\nMIN: %.2f", plot:getDataLast(), plot:getDataMax(), plot:getDataAverage(), plot:getDataMin()))
		end
	},
	{
		id = "schedulecount",
		cb = function(res)
			local diagnosticPanel = e_serverWindow:recursiveGetChildById("schedulecount")
			local plot = diagnosticPanel:getChildById("plot")
			local legend = diagnosticPanel:getChildById("legend")

			diagnosticPanel:show()
			plot:pushData(res)
			legend:setText(string.format("Schedules\nLST: %.2f\nMAX: %.2f\nAVG: %.2f\nMIN: %.2f", plot:getDataLast(), plot:getDataMax(), plot:getDataAverage(), plot:getDataMin()))
		end
	}
}

local p_codes = {}
local DIAGNOSTIC_OPCODE = 45

function init()
	e_styler = g_rootStyler:fork("debug_options")

	e_styler:import("developer_options")
	e_styler:import("diagnostic")
	e_styler:import("profiler")
	g_rootWidget:bindKeyDown("Ctrl+F7", toggleDebugPanel)
	g_rootWidget:bindKeyDown("Ctrl+F8", toggleClient)
	g_rootWidget:bindKeyDown("Shift+F8", toggleServer)

	if g_app.hasStartupOption("-devel") then
		g_rootWidget:bindKeyDown("Ctrl+F9", reloadState)
		g_rootWidget:bindKeyDown("Ctrl+F10", reloadModules)
	end

	e_developerPanel = e_styler:createWidget("DeveloperPanel", g_rootWidget)
	e_guarder = guarder.new()

	e_guarder:acquire(e_developerPanel)
	loadSettings()

	if g_app.hasStartupOption("-live-reload") or g_app.hasStartupOption("-lr") then
		if not g_app.hasStartupOption("-disable-reload-sprites") and not g_app.hasStartupOption("-drs") then
			e_liveReloadSprites:check()
		end
	elseif g_app.hasStartupOption("-live-reload-sprites") or g_app.hasStartupOption("-lrs") then
		e_liveReloadSprites:check()
	end
end

local p_initialized = false

function lazyInit()
	e_guarder:connect(g_game, "onGameEnd", offline)
	e_guarder:connect(g_game, "onMapKnown", online)

	if g_game.isOnline() then
		online()
	end

	g_game.handleExtended(DIAGNOSTIC_OPCODE, _onServerCodeResponse)

	p_initialized = true
end

function tryInit()
	if p_initialized then
		return
	end

	lazyInit()
end

function terminate()
	g_rootWidget:unbindKeyDown("Ctrl+F7", toggleDebugPanel)
	g_rootWidget:unbindKeyDown("Ctrl+F8", toggleClient)
	g_rootWidget:unbindKeyDown("Shift+F8", toggleServer)

	if g_app.hasStartupOption("-devel") then
		g_rootWidget:unbindKeyDown("Ctrl+F9", reloadState)
		g_rootWidget:unbindKeyDown("Ctrl+F10", reloadModules)
	end

	e_guarder:destroy()

	if not p_initialized then
		return
	end

	hideServer()
	hideClient()
	g_game.unhandleExtended(DIAGNOSTIC_OPCODE, _onServerCodeResponse)
end

function online()
	if e_serverWindow then
		moses.each(e_serverWindow:recursiveGetChildren(), function(_, w)
			if w:getId() == "plot" then
				w:clearData()
			elseif w:getId() == "legend" then
				w:clearText()
			end
		end)
	end
end

function offline()
	hideServer()
end

function toggleDebugPanel()
	tryInit()
	e_developerPanel:setOn(not e_developerPanel:isOn())
end

function reloadState()
	g_states:setState(g_states:getState())
end

function reloadModules()
	g_states:reset()
	g_modules.reloadModules()
end

function toggleDeveloperPanel(on)
	if on then
		e_developerPanel:raise()
		e_debugModePanel:on()
		e_developerOptionsPanel:on()
	else
		e_debugModePanel:off()
		e_developerOptionsPanel:off()
	end
end

function toggleDebugMode(on)
	if on then
		updateCollisionFlags(true, true)
	else
		g_ui.setDrawDebugBoxes(false)
		g_ui.setDrawMapCollisionBoxes(false)
		g_ui.setDrawMapSpriteCoverBoxes(false)
		hideOptions()
	end
end

function toggleOptions()
	if e_optionsPanel:isEnabled() then
		hideOptions()
	else
		showOptions()
	end
end

function showOptions()
	e_optionsPanel:enable()
	e_optionsPanel:focus()
	e_optionsPanel:grabMouse()
	e_developerOptionsPanel:off()
end

function hideOptions()
	if not e_optionsPanel or not e_optionsPanel:isExplicitlyEnabled() then
		return
	end

	e_optionsPanel:disable()
	e_optionsPanel:ungrabMouse()
	e_developerOptionsPanel:on()
end

function onOptionsMouseDown(self, mousePos)
	if not self:containsPoint(mousePos) then
		hideOptions()
	end

	return true
end

function toggleDeveloperOptionsMode(on)
	if not on then
		hideDeveloperOptions()
	end
end

function toggleDeveloperOptions()
	if e_developerSettingsPanel:isEnabled() then
		hideDeveloperOptions()
	else
		showDeveloperOptions()
	end
end

function showDeveloperOptions()
	e_developerSettingsPanel:enable()
	e_developerSettingsPanel:focus()
	e_developerSettingsPanel:grabMouse()
end

function hideDeveloperOptions()
	if not e_developerSettingsPanel or not e_developerSettingsPanel:isExplicitlyEnabled() then
		return
	end

	e_developerSettingsPanel:disable()
	e_developerSettingsPanel:ungrabMouse()
end

function onDeveloperOptionCheckedChange(self, checked)
	if not self.settingsId then
		return
	end

	g_settings.set(self.settingsId, checked)

	if self.optionRet then
		self.optionRet(checked)
	end
end

function onDeveloperOptionsMouseDown(self, mousePos)
	if not self:containsPoint(mousePos) then
		hideDeveloperOptions()
	end

	return true
end

function onDeveloperOpenDialogClick(self)
	local lineEdit = self:getParent():child("edit")
	local path = lineEdit:getText():gsub("[^/\\]+$", "")
	local filters = ""
	local bin = false
	local id = self:getParent():getId()

	if id == "textEditorSource" then
		filters = "Code\x00*.exe"
		bin = true
	elseif id == "objectEditorPath" then
		filters = "ObjectEditor\x00*.exe"
		bin = true
	elseif id == "mapEditorPath" then
		filters = "mapeditor\x00*.exe"
		bin = true
	end

	local outpath = ""

	if bin then
		outpath = g_platform.openFileDialog(OpenDialogFlags.File, "Select a Executable", path, filters)
	else
		outpath = g_platform.openFileDialog(OpenDialogFlags.SelectFolder, "Select a Folder", path, filters)
	end

	if outpath == "" then
		return
	end

	lineEdit:setText(outpath)
end

function updateDeveloperSettings(self, text, userEdit)
	local id = self:getParent():getId()
	local setting
	local searchPath = false

	if id == "textEditorSource" then
		setting = "text-editor-path"
	elseif id == "objectEditorPath" then
		setting = "object-editor-path"
	elseif id == "mapEditorPath" then
		setting = "map-editor-path"
	elseif id == "serverProjectFiles" then
		setting = "lua-source-path"
	elseif id == "developerBranchName" then
		setting = "developer-branch-name"
	elseif id == "projectCustomAssets" then
		setting = "project-custom-assets"
		searchPath = true
	elseif id == "projectGitHubAssets" then
		setting = "project-github-assets"
		searchPath = true
	elseif id == "lunaGitHubAssets" then
		setting = "luna-github-assets"
		searchPath = true
	end

	local oldValue = g_settings.get(setting)

	if oldValue and oldValue ~= text and searchPath then
		g_resources.removeSearchPath(oldValue)
	end

	g_settings.set(setting, text)

	if searchPath and text ~= "" then
		g_resources.addSearchPath(text .. "/")
	end
end

function loadSettings()
	local flags = g_settings.get("debug-mode-flags")
	local children = e_optionsPanel:getChildren()

	for child in ivalues(e_developerSettingsPanel:getChildren()) do
		moses.push(children, child)
	end

	for child in ivalues(children) do
		if flags and flags > 0 and child.flag and bit32.band(flags, child.flag) ~= 0 or child.settingsId and g_settings.get(child.settingsId) then
			child:check()
		end
	end

	local user = g_platform.getUserName()
	local textEditorPath = g_settings.get("text-editor-path")

	if not textEditorPath then
		if g_app.getOsName() == "Windows" then
			textEditorPath = string.format("C:\\Users\\%s\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe", user)
		else
			textEditorPath = "/usr/bin/code"
		end
	end

	e_developerSettingsPanel:child("textEditorSource"):child("edit"):setText(textEditorPath)

	local objectEditorPath = g_settings.get("object-editor-path")

	if not objectEditorPath and g_app.getOsName() == "Windows" then
		objectEditorPath = string.format("C:\\Users\\%s\\Dropbox\\objecteditor\\ObjectEditor.exe", user)
	end

	e_developerSettingsPanel:child("objectEditorPath"):child("edit"):setText(objectEditorPath)

	local mapEditorPath = g_settings.get("map-editor-path")

	if not mapEditorPath and g_app.getOsName() == "Windows" then
		mapEditorPath = string.format("C:\\Users\\%s\\Dropbox\\mapeditor\\mapeditor.exe", user)
	end

	e_developerSettingsPanel:child("mapEditorPath"):child("edit"):setText(mapEditorPath)

	local serverProjectFiles = g_settings.get("lua-source-path")

	if not serverProjectFiles then
		if g_app.getOsName() == "Windows" then
			serverProjectFiles = string.format("C:\\Users\\%s\\Dropbox", user)
		else
			serverProjectFiles = string.format("/home/%s/Dropbox", user)
		end
	end

	e_developerSettingsPanel:child("serverProjectFiles"):child("edit"):setText(serverProjectFiles)

	local developerBranchName = g_settings.get("developer-branch-name")

	if developerBranchName then
		e_developerSettingsPanel:child("developerBranchName"):child("edit"):setText(developerBranchName)
	end

	local projectCustomAssets = g_settings.get("project-custom-assets")

	if not projectCustomAssets then
		if g_app.hasStartupOption("-custom-assets-path") then
			projectCustomAssets = g_app.getStartupOption("-custom-assets-path")
		elseif g_app.hasStartupOption("-cap") then
			projectCustomAssets = g_app.getStartupOption("-cap")
		elseif g_app.getOsName() == "Windows" then
			projectCustomAssets = string.format("C:\\Users\\%s\\Dropbox\\project_name", user)
		else
			projectCustomAssets = string.format("/home/%s/Dropbox/project_name", user)
		end
	end

	e_developerSettingsPanel:child("projectCustomAssets"):child("edit"):setText(projectCustomAssets)

	local projectGitHubAssets = g_settings.get("project-github-assets")

	projectGitHubAssets = projectGitHubAssets or g_resources.getWorkDir()

	e_developerSettingsPanel:child("projectGitHubAssets"):child("edit"):setText(projectGitHubAssets)

	local lunaGitHubAssets = g_settings.get("luna-github-assets")

	if not lunaGitHubAssets then
		local workDir = g_resources.getWorkDir():gsub("[/\\]+$", "")

		lunaGitHubAssets = workDir:match("(.+)[/\\].+$") .. "/luna/"
	end

	e_developerSettingsPanel:child("lunaGitHubAssets"):child("edit"):setText(lunaGitHubAssets)
end

function getAssetsFiles()
	local paths = {
		g_settings.get("project-custom-assets"),
		g_settings.get("project-github-assets"),
		g_settings.get("luna-github-assets")
	}

	return paths
end

function getServerProjectFiles()
	local sourcePath = g_settings.get("lua-source-path")

	if not sourcePath then
		return
	end

	local paths = {
		sourcePath
	}
	local developerBranchName = g_settings.get("developer-branch-name")

	if developerBranchName then
		table.insert(paths, string.format("%s/branches/%s", sourcePath, developerBranchName))
	end

	return paths
end

function openMapEditor(map, position, itemId)
	local mapEditor = g_settings.get("map-editor-path")

	if not mapEditor then
		g_game.displayErrorBox("Map Editor path not found. Configure it on Developer Options menu (Ctrl+F7).")

		return false
	end

	local sourcePath = g_settings.get("lua-source-path")

	if not sourcePath then
		g_game.displayErrorBox("Server Project Files path not found. Configure it on Developer Options menu (Ctrl+F7).")

		return false
	end

	sourcePath = sourcePath:gsub("\\", "/")

	local mapFile = string.format("%s/%s", sourcePath, map)
	local f = io.open(mapFile, "r")

	if not f then
		g_game.displayErrorBox(string.format("Map not found on '%s'", mapFile))

		return false
	end

	f:close()

	local args = {
		mapFile
	}

	if position then
		table.insert(args, string.format("-position=%d,%d,%d", position.x, position.y, position.z))
	end

	if itemId then
		table.insert(args, string.format("-item=%d", itemId))
	end

	local result = g_platform.spawnProcess(mapEditor, args)

	if not result then
		UIMessageBox.displayOkBox("MessageBox", "xf071", tr("Failed to spawn: %s.", mapEditor))
	end

	return result
end

function openObjectEditor(category, id)
	local objectEditor = g_settings.get("object-editor-path")

	if not objectEditor then
		g_game.displayErrorBox("Object Editor path not found. Configure it on Developer Options menu (Ctrl+F7).")

		return false
	end

	local options = {
		glaclient = "gla",
		rpgclient = "drakantos"
	}
	local args = {
		string.format("-game=%s", options[g_app.getCompactName()]),
		string.format("-c=%d", category),
		string.format("-id=%d", id)
	}
	local result = g_platform.spawnProcess(objectEditor, args)

	if not result then
		UIMessageBox.displayOkBox("MessageBox", "xf071", tr("Failed to spawn: %s.", objectEditor))
	end

	return result
end

function openTextEditor(possiblePaths, file, column)
	local textEditor = g_settings.get("text-editor-path")

	if not textEditor then
		g_game.displayErrorBox("Text Editor path not found. Configure it on Developer Options menu (Ctrl+F7).")

		return false
	end

	local lineNumber = tonumber(file:match(":(%d+)$")) or 0
	local rawFile = "/" .. file:gsub(":%d+$", "")

	local function fileExists(basePath)
		local cleanFile = rawFile:gsub("^/", "")
		local fullPath = basePath .. "/" .. cleanFile
		local f = io.open(fullPath, "r")

		if f then
			f:close()

			return true
		end

		return false
	end

	local path

	for _, possiblePath in ipairs(possiblePaths) do
		if fileExists(possiblePath) then
			path = possiblePath .. "/" .. rawFile
		end
	end

	if not path then
		g_game.displayErrorBox(string.format("Unable to find file %s", rawFile))

		return false
	end

	if lineNumber ~= 0 then
		path = path .. ":" .. lineNumber

		if column then
			path = path .. ":" .. column
		end
	end

	local result = g_platform.spawnProcess(textEditor, {
		"-g",
		path
	})

	if not result then
		UIMessageBox.displayOkBox("MessageBox", "xf071", tr("Failed to spawn: %s.", textEditor))
	end

	return result
end

function toggleCollisionFlag(flagId)
	if not e_optionsPanel then
		return
	end

	for child in ivalues(e_optionsPanel:getChildren()) do
		if child:getId() == flagId then
			child:setChecked(not child:isChecked())

			return
		end
	end
end

function updateCollisionFlags(now, load)
	if not now then
		e_guarder:readdEvent("update-collision-flags", function()
			updateCollisionFlags(true)
		end)

		return
	end

	local flags = 0

	for child in ivalues(e_optionsPanel:getChildren()) do
		if child.flag and child:isChecked() then
			flags = flags + child.flag
		end

		if not load and child.settingsId then
			g_settings.set(child.settingsId, child:isChecked())
		end
	end

	if not load then
		g_settings.set("debug-mode-flags", flags)
	end

	if not e_debugModePanel:isOn() then
		return
	end

	g_ui.setMapCollisionBoxFlags(flags)
	g_ui.setDrawMapCollisionBoxes(flags > 0)
	g_ui.setDrawDebugBoxes(e_optionFlagWidgets:isChecked())
	g_ui.setDrawMapSpriteCoverBoxes(e_optionFlagOcclusion:isChecked())
end

function toggleClient()
	if e_clientWindow and e_clientWindow:isVisible() then
		hideClient()
	else
		showClient()
	end
end

function toggleServer()
	if e_serverWindow and e_serverWindow:isVisible() then
		hideServer()
	else
		showServer()
	end
end

function showClient()
	if not g_account:isGM() and not g_app.hasStartupOption("-debug-hotkeys") and not g_app.hasStartupOption("-dh") then
		return
	end

	tryInit()

	if g_account:isGM() and g_game.isOnline() then
		g_game.ping()
		g_game.setPingDelay(40)
	end

	if not e_clientWindow then
		e_clientWindow = e_styler:createWidget("ClientDiagnosticWindow", g_rootWidget)

		e_guarder:acquire(e_clientWindow)
	end

	e_clientWindow:show()
end

function hideClient()
	if not e_clientWindow then
		return
	end

	g_game.setPingDelay(1000)
	e_clientWindow:hide()
end

function showServer()
	if not g_account:isGM() then
		return
	end

	tryInit()

	if not e_serverWindow then
		e_serverWindow = e_styler:createWidget("ServerDiagnosticWindow", g_rootWidget)
		e_profilerWindow = e_styler:createWidget("ServerProfilerWindow", g_rootWidget)

		e_guarder:acquire(e_serverWindow)
		e_guarder:acquire(e_profilerWindow)

		e_profileButton = e_serverWindow:recursiveGetChildById("luaProfileButton")
	end

	if e_serverWindow:isVisible() then
		return
	end

	for _, diagnostic in ipairs(ServerDiagnostics) do
		sendServerLuaCode(diagnostic.id)
		handleServerCodeResponse(diagnostic.id, diagnostic.cb)
	end

	e_serverWindow:show()
end

function hideServer()
	if not e_serverWindow or not e_serverWindow:isVisible() then
		return
	end

	e_serverWindow:hide()

	for _, diagnostic in ipairs(ServerDiagnostics) do
		unhandleServerCodeResponse(diagnostic.id, diagnostic.cb)
	end

	if e_profilerWindow:isVisible() then
		toggleLuaProfile()
	end
end

function sendServerLuaCode(id, message, updateInterval)
	g_game.sendExtended(DIAGNOSTIC_OPCODE, {
		action = "start",
		id = id,
		message = message,
		updateInterval = updateInterval
	})
end

function cancelServerLuaCode(id)
	g_game.sendExtended(DIAGNOSTIC_OPCODE, {
		action = "stop",
		id = id
	})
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

function _onServerCodeResponse(params)
	local action = params.action

	if p_codes[action] then
		local answer = params.answer

		p_codes[action](answer)
	elseif action == "profiler" then
		local answer = params.answer

		e_profilerWindow:setText(answer)
		print("New profile information")
		print(answer)
	elseif action == "profiler_start" then
		e_profileButton:setText("Stop Lua Profiler")
	elseif action == "profiler_stop" then
		e_profileButton:setText("Start Lua Profiler")
	else
		lWarning("Unhandled server code response: " .. tostring(action))
	end
end

function startProfile()
	sendServerLuaCode("profiler_start")
	e_profilerWindow:show()
end

function refreshProfile()
	if not e_profilerWindow or not e_profilerWindow:isVisible() then
		return
	end

	local profileOpts = ""
	local stackDepth = tonumber(e_profilerWindow:recursiveGetChildById("stackDepth"):getText()) or 0

	stackDepth = math.clamp(math.floor(stackDepth), 0, 128)

	if stackDepth > 0 then
		profileOpts = profileOpts .. string.format("%d", stackDepth)
	end

	local inverseStackDepth = tonumber(e_profilerWindow:recursiveGetChildById("inverseStackDepth"):getText()) or 0

	inverseStackDepth = math.clamp(math.floor(inverseStackDepth), 0, 128)

	if inverseStackDepth > 0 then
		profileOpts = profileOpts .. string.format("-%d", inverseStackDepth)
	end

	if e_profilerWindow:recursiveGetChildById("showFullPaths"):isChecked() then
		profileOpts = profileOpts .. "p"
	end

	if e_profilerWindow:recursiveGetChildById("showModuleLines"):isChecked() then
		profileOpts = profileOpts .. "l"
	end

	if e_profilerWindow:recursiveGetChildById("showVMStates"):isChecked() then
		profileOpts = profileOpts .. "v"
	end

	if e_profilerWindow:recursiveGetChildById("showVMZones"):isChecked() then
		profileOpts = profileOpts .. "z"
	end

	if e_profilerWindow:recursiveGetChildById("showSampleCounts"):isChecked() then
		profileOpts = profileOpts .. "r"
	end

	local minimumPercentage = tonumber(e_profilerWindow:recursiveGetChildById("minimumPercentage"):getText()) or 3

	minimumPercentage = math.clamp(math.floor(minimumPercentage), 0, 100)

	local sampleInterval = tonumber(e_profilerWindow:recursiveGetChildById("sampleInterval"):getText()) or 10

	sampleInterval = math.clamp(math.floor(sampleInterval), 1, 1000)
	profileOpts = profileOpts .. string.format("m%di%d", minimumPercentage, sampleInterval)

	local updateInterval = tonumber(e_profilerWindow:recursiveGetChildById("updateInterval"):getText()) or 1000

	updateInterval = math.clamp(math.floor(updateInterval), 100, 3600000)

	cancelServerLuaCode("profiler")
	sendServerLuaCode("profiler", profileOpts, updateInterval)
	e_profilerWindow:setText("Collecting data...")
	e_profileButton:setText("Stop Lua Profiler")
end

function stopProfile()
	cancelServerLuaCode("profiler")
	sendServerLuaCode("profiler_stop")
	e_profilerWindow:hide()
end

function toggleLuaProfile()
	if not e_profilerWindow:isVisible() then
		startProfile()
		refreshProfile()
	else
		stopProfile()
	end
end

-- ====== PXG Extras (appended by build_devpanel_module.py) ======
-- Numeric HP% under the name + nameplates always on. Toggle: Ctrl+Alt+F10.
-- Fully client-side; server values are re-read every tick.

pxg_np_enabled = false
local pxg_guarder = nil

local function pxg_hp_color(hp)
	if hp > 70 then
		return '#00ff00'
	elseif hp >= 30 then
		return '#ffff00'
	end
	return '#ff0000'
end

local function pxg_apply_creature(c)
	pcall(function() c:setShowHealth(true) end)
	pcall(function() c:setHideName(false) end)
	pcall(function()
		local hp = c:getHealthPercent()
		if hp then
			c:setSubName(tostring(math.floor(hp)) .. '%')
			pcall(function() c:setSubNameColor(pxg_hp_color(hp)) end)
		end
	end)
end

local function pxg_get_player()
	local p = nil
	pcall(function() if g_game.getControllingCreature then p = g_game.getControllingCreature() end end)
	if not p then pcall(function() if g_game.getLocalPlayer then p = g_game.getLocalPlayer() end end) end
	if not p then pcall(function() p = g_localPlayer end) end
	return p
end

function pxg_probe()
	print('[PXG] --- creature probe ---')
	local ok, err = pcall(function()
		local player = pxg_get_player()
		if not player then print('[PXG] no local player') return end
		local pos = player:getPosition()
		local specs = g_map.getSpectatorsInRange(pos, false, 14, 14)
		print('[PXG] spectators: ' .. #specs)
		local target = nil
		for _, c in ipairs(specs) do
			if c ~= player then target = c break end
		end
		if not target then print('[PXG] no other creature nearby') return end

		local function has(m)
			local ok2, v = pcall(function() return type(target[m]) end)
			return ok2 and v or ('ERR:' .. tostring(v))
		end
		print('[PXG] id=' .. tostring(pcall(function() return target:getId() end)))
		for _, m in ipairs({'getName','getHealthPercent','setSubName','setShowHealth','setHideName','setHealthPercent','setSubNameColor'}) do
			print('[PXG] ' .. m .. ' -> ' .. tostring(has(m)))
		end

		local hp_ok, hp = pcall(function() return target:getHealthPercent() end)
		print('[PXG] getHealthPercent = ' .. tostring(hp) .. ' (ok=' .. tostring(hp_ok) .. ')')

		local s_ok, s_err = pcall(function() target:setSubName('TEST') end)
		print('[PXG] setSubName("TEST") ok=' .. tostring(s_ok) .. ' err=' .. tostring(s_err))

		local h_ok, h_err = pcall(function() target:setShowHealth(true) end)
		print('[PXG] setShowHealth(true) ok=' .. tostring(h_ok) .. ' err=' .. tostring(h_err))
	end)
	if not ok then print('[PXG] probe failed: ' .. tostring(err)) end
end

function pxg_nameplates_tick()
	if not pxg_np_enabled or not g_game.isOnline() then
		return
	end
	local ok, err = pcall(function()
		local player = pxg_get_player()
		if not player then return end
		local pos = player:getPosition()
		for _, c in ipairs(g_map.getSpectatorsInRange(pos, false, 14, 14)) do
			if c ~= player then
				pxg_apply_creature(c)
			end
		end
	end)
	if not ok then
		print('[PXG] nameplate tick error: ' .. tostring(err))
	end
end

function pxg_zoom(d)
	pcall(function()
		local m = g_game.getMapPanel()
		if not m then return end
		m:setMaxZoomOut(100)
		local z = m:getZoom()
		m:setZoom(z + d)
		print('[PXG] zoom ' .. (d < 0 and 'out' or 'in') .. ' -> ' .. tostring(z + d))
	end)
end

function pxg_set_enabled(checked)
	checked = checked and true or false
	pcall(function() g_settings.set('debug-mode-health-percent', checked) end)
	if checked == pxg_np_enabled then
		return
	end
	toggle_pxg_nameplates()
end

local function pxg_sync_checkbox()
	pcall(function()
		if e_optionFlagHealthPercent then
			e_optionFlagHealthPercent:setChecked(pxg_np_enabled)
		end
	end)
end

function toggle_pxg_nameplates()
	if not pxg_guarder then
		local ok, g = pcall(function() return guarder.new() end)
		if ok then pxg_guarder = g end
	end
	pxg_np_enabled = not pxg_np_enabled
	pxg_sync_checkbox()
	print('[PXG] numeric HP/nameplates ' .. (pxg_np_enabled and 'ON' or 'OFF'))
	if pxg_np_enabled then
		if not pxg_guarder then return end
	else
		-- one cleanup pass: clear our subname labels
		pcall(function()
			local player = pxg_get_player()
			if not player then return end
			local pos = player:getPosition()
			for _, c in ipairs(g_map.getSpectatorsInRange(pos, false, 14, 14)) do
				if c ~= player then
					pcall(function() c:setSubName('') end)
				end
			end
		end)
		return
	end
	local function loop()
		if not pxg_np_enabled then return end
		pxg_nameplates_tick()
		pxg_guarder:scheduleEvent(loop, 500)
	end
	pxg_nameplates_tick()
	pxg_guarder:scheduleEvent(loop, 500)
end

-- keep the Client Diagnostic checkbox in sync with the window state
do
	local pxg_orig_show_client = showClient
	function showClient()
		pxg_orig_show_client()
		pcall(function()
			if e_optionFlagClientDiag and not e_optionFlagClientDiag:isChecked() then
				e_optionFlagClientDiag:setChecked(true)
			end
		end)
	end

	local pxg_orig_hide_client = hideClient
	function hideClient()
		pxg_orig_hide_client()
		pcall(function()
			if e_optionFlagClientDiag and e_optionFlagClientDiag:isChecked() then
				e_optionFlagClientDiag:setChecked(false)
			end
		end)
	end
end

-- wrap module init/terminate so the extras bind alongside the original panel
do
	local pxg_orig_init = init
	function init()
		pxg_orig_init()
		pcall(function()
			g_rootWidget:bindKeyDown('Ctrl+Alt+F10', toggle_pxg_nameplates)
			g_rootWidget:bindKeyDown('Ctrl+Alt+F9', pxg_probe)
			print('[PXG] extras loaded - Ctrl+Alt+F10 numeric HP% | Ctrl+Alt+F9 probe')
		end)
	end

	local pxg_orig_terminate = terminate
	function terminate()
		pxg_np_enabled = false
		pcall(function() g_rootWidget:unbindKeyDown('Ctrl+Alt+F10', toggle_pxg_nameplates) end)
		pxg_orig_terminate()
	end
end
