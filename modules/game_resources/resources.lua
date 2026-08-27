-- chunkname: @/assets/modules/game_resources/resources.klua

local p_backupFiles = {}
local p_backupOption = "import"

function init()
	e_styler = g_styler:fork("resources")
	e_backupWindow = e_styler:createWidget("BackupWindow", g_rootWidget)
	e_guarder = guarder.new(e_backupWindow)

	e_guarder:connect(g_game, "onGameStart", online)
	e_guarder:connect(g_game, "onGameEnd", offline)

	if not g_app.isMobile() then
		e_guarder:addEvent(function()
			modules.menu_options.addFunctionButton("Backup", showBackupWindow, e_backupWindow)
		end)

		if not g_settings.get("legacy-files-restored") then
			g_settings.set("legacy-files-restored", true)
			g_settings.save()

			if not g_resources.fileExists(MYDATA_MINIMAP_FILE) then
				restoreLegacyFiles()
			end
		end
	end
end

function terminate()
	if not g_app.isMobile() then
		modules.menu_options.removeFunctionButton("Backup")
	end

	e_guarder:destroy()
end

function online()
	g_gameRootPanel:addChild(e_backupWindow)
end

function offline()
	g_rootWidget:addChild(e_backupWindow)
end

function showBackupWindow()
	e_backupWindow:raiseActivate()
	modules.menu_options.hide()
end

function hideBackupWindow()
	e_backupWindow:hide()
	e_pathEdit:clearText()
end

function restoreLegacyFiles()
	local mapLoaded
	local legacyUserDir = getLegacyUserDir()

	if not g_resources.addSearchPath(legacyUserDir, true) then
		return
	end

	local oldMinimap = "/minimap.otmm"

	if g_resources.fileExists(oldMinimap, true) then
		g_minimap.loadOtmm(oldMinimap)

		mapLoaded = true
	end

	local oldSettings = "/pxgclient.cfg"

	if g_resources.fileExists(oldSettings, true) then
		restoreLegacySettings(oldSettings)
		g_settings.setBoolean("haveAccount", true)
	end

	g_resources.removeSearchPath(legacyUserDir)

	if mapLoaded then
		g_minimap.saveOtmm(MYDATA_MINIMAP_FILE)
	end
end

function restoreLegacySettings(settings, flagsOnly)
	local buffer = g_resources.readFileContents(settings)
	local bufferUtf8 = latin1toutf8(buffer)
	local otmlNode = OTMLDocument.loadString(bufferUtf8, settings)

	for node in values(otmlNode:children()) do
		if node:tag() == "Minimap" then
			restoreFlags(node, true)
		elseif node:tag() == "game_hotkeys" and not flagsOnly then
			restoreHotkeys(node)
		end
	end

	g_settings.save()
end

function restoreFlags(minimapNode, legacy)
	local flagsNode = minimapNode:get("flags")

	if not flagsNode then
		return
	end

	local flags = {}

	for flagInfo in values(flagsNode:children()) do
		local flag = {}

		for info in values(flagInfo:children()) do
			if info:tag() == "position" then
				local pos = {}

				for posNode in values(info:children()) do
					if posNode:tag() == "x" then
						pos.x = posNode:valueNumber()
					elseif posNode:tag() == "y" then
						pos.y = posNode:valueNumber()
					elseif posNode:tag() == "z" then
						pos.z = posNode:valueNumber()
					end
				end

				flag.position = pos
			else
				flag[info:tag()] = info:valueString()
			end
		end

		if gameutil.isValidPosition(flag.position) and flag.icon then
			if legacy then
				local legacyId = tonumber(flag.icon)

				if legacyId then
					flag.icon = translateLegacyFlag(legacyId + 1)
				end
			end

			_.push(flags, flag)
		end
	end

	if not table.empty(flags) then
		local settings = g_settings.get("Minimap") or {}

		settings.flags = flags
		settings.zoom = settings.zoom or 0

		g_settings.setNode("Minimap", OTMLNode.fromValue(settings))
	end
end

function restoreHotkeys(hotkeysNode)
	local profilesNode = hotkeysNode:get("profiles")

	if not profilesNode then
		return
	end

	local profiles, profilesPages = {}, {}

	for i, profileNode in pairs(profilesNode:children()) do
		local slotIndex = 1
		local profile = {
			profileName = profileNode:tag(),
			profileIndex = i,
			actions = {}
		}

		for hotkey in values(profileNode:children()) do
			for info in values(hotkey:children()) do
				if info:tag() == "itemId" then
					local itemId = info:valueNumber()

					if itemId > 0 and not _.contains(ActionItemsBlacklist, itemId) then
						profile.actions[tostring(slotIndex)] = {
							itemId = itemId
						}
						slotIndex = slotIndex + 1
					end

					break
				end
			end
		end

		_.push(profiles, profile)

		profilesPages[i] = math.ceil(slotIndex / 18)
	end

	if not table.empty(profiles) then
		g_settings.set("actions-pages", profilesPages)
		g_settings.set("actions-slots-info", profiles)
	end
end

function importFiles(files)
	local folder = p_backupFiles.folder

	if not folder or not g_resources.addSearchPath(folder, true) then
		return
	end

	local restart, mapLoaded, reloadFlags

	if files.settings and g_resources.fileExists(files.settings, true) then
		if g_resources.getFileExtension(files.settings) == "cfg" then
			restoreLegacySettings(files.settings)

			reloadFlags = true
		else
			g_settings.import(files.settings, true)
		end

		restart = true
	elseif files.mapMarks and g_resources.fileExists(files.mapMarks, true) then
		restoreLegacySettings(files.mapMarks, true)

		reloadFlags = true
	end

	if reloadFlags and modules.game_minimap then
		local minimapWidget = modules.game_minimap.getMinimapWidget()

		minimapWidget:removeSavableFlags()
		minimapWidget:load()
	end

	if files.minimap and g_resources.fileExists(files.minimap, true) then
		g_minimap.clean()
		g_minimap.loadOtmm(files.minimap)

		mapLoaded = true
	end

	g_resources.removeSearchPath(folder)

	if restart then
		g_app.setAutoRestart(true)
		g_app.quit()
	else
		if mapLoaded then
			g_minimap.saveOtmm(MYDATA_MINIMAP_FILE)
		end

		e_guarder:addEvent(function()
			_showSuccessMessage(tr("Files successfully imported."))
		end)
	end
end

function exportFiles(files)
	local folder = p_exportFolder

	if not folder then
		return
	end

	g_settings.save()

	local writeDir = g_resources.getWriteDir()

	if not g_resources.setWriteDir(folder) then
		g_game.displayErrorBox(tr("Failed to set write directory to \"%s\".", folder), true)

		return
	end

	if files.settings then
		local document = g_settings.getDocument()

		document:save("/settings.otml")
	elseif files.mapMarks then
		if modules.game_minimap then
			local minimapWidget = modules.game_minimap.getMinimapWidget()

			minimapWidget:save()
		end

		local settingsNode = g_settings.getNode("Minimap")

		if settingsNode then
			local file = OTMLDocument.create()

			file:addChild(settingsNode)
			file:save("/mapmarks.otml")
		end
	end

	if files.minimap then
		g_minimap.saveOtmm("/minimap.otmm")
	end

	g_resources.setWriteDir(writeDir)
	e_guarder:addEvent(function()
		_showSuccessMessage(tr("Files successfully exported."))
	end)
end

function translateLegacyFlag(legacyId)
	return MapFlagsLegacy[legacyId] or "flag"
end

function getLegacyUserDir()
	local clientFolder = g_app.getOsCompactName() == "windows" and "pxgclient" or ".pxgclient"

	return string.format("%s%s/", g_resources.getLegacyUserDir(), clientFolder)
end

function onConfirm()
	if not e_okButton:isEnabled() or table.empty(p_backupFiles) then
		return
	end

	local files, notes = {}, {}
	local folder = p_backupFiles.folder
	local message, yesCb

	if p_backupOption ~= "export" then
		local inFight = bit32.band(g_localPlayer:getStates(), 128) ~= 0

		if p_backupFiles.settings and e_settingsCheck:isChecked() and g_game.isOnline() and inFight then
			modules.menu_options.releaseFunctionButtonHideCallback("Backup")
			hideBackupWindow()

			local message = tr("In order to import settings, you need to logout first.")
			local messageBox = UIMessageBox.displayOkBox("MessageBox", "xf071", message)

			messageBox:setDestroyOnLoseFocus(true)

			return
		end

		message = tr("Are you sure you want to import the following files?")

		function yesCb()
			importFiles(files)
		end
	else
		message = tr("Are you sure you want to export the following files?")

		function yesCb()
			exportFiles(files)
		end
	end

	if p_backupFiles.minimap and e_mapCheck:isChecked() then
		files.minimap = p_backupFiles.minimap
		message = string.format("%s\n%s%s", message, folder, p_backupFiles.minimap:gsub("/", ""))
		notes.minimap = true
	end

	if p_backupFiles.settings then
		local settingsStr = string.format("\n%s%s", folder, p_backupFiles.settings:gsub("/", ""))

		if e_settingsCheck:isChecked() then
			files.settings = p_backupFiles.settings
			message = message .. settingsStr

			if p_backupOption ~= "export" then
				notes.restart = true
			end
		elseif e_mapMarksCheck:isChecked() then
			files.mapMarks = p_backupFiles.settings
			message = string.format("%s%s (%s)", message, settingsStr, tr("map marks only"))
			notes.marks = true
		end
	elseif p_backupFiles.mapMarks and e_mapMarksCheck:isChecked() then
		files.mapMarks = p_backupFiles.mapMarks
		message = string.format("%s\n%s%s", message, folder, p_backupFiles.mapMarks:gsub("/", ""))
	end

	if table.empty(files) then
		return
	end

	if notes then
		local showNote = true

		if p_backupOption ~= "export" then
			if notes.marks then
				message = string.format("%s\n%s %s", message, tr("NOTE:"), tr("All your map marks are going to be replaced."))
				showNote = false
			end

			if notes.minimap then
				if showNote then
					message = string.format("%s\n%s %s", message, tr("NOTE:"), tr("All your map is going to be replaced."))
					showNote = false
				else
					message = string.format("%s\n%s", message, tr("All your map is going to be replaced."))
				end
			end
		end

		if notes.restart then
			if showNote then
				message = string.format("%s\n%s %s", message, tr("NOTE:"), tr("This process will RESTART the client."))
			else
				message = string.format("%s\n%s", message, tr("This process will RESTART the client."))
			end
		end
	end

	g_game.displayYesNoBox(message, yesCb, nil, true)
end

function onFolderTextChange(self, text)
	local isImport = p_backupOption ~= "export"

	if isImport then
		p_backupFiles = {}

		_disableOptions()
	else
		_setOkEnabled(false)
	end

	if text ~= "" then
		e_guarder:rescheduleEvent("scan-folder", function()
			if isImport then
				_scanFolder(text)
			else
				_scanExportFolder(text)
			end
		end, 600)
	else
		e_guarder:release("scan-folder")
	end
end

function onSelectionChange(self, focusedChild)
	if not focusedChild or not e_okButton then
		return
	end

	e_pathEdit:clearText()

	if focusedChild:getId() == "export" then
		e_okButton:change()

		p_backupOption = "export"

		_scanMyData()
	else
		e_okButton:unchange()

		p_backupOption = "import"

		_disableOptions()
	end
end

function onSettingsCheckedChange(self, checked)
	if checked then
		e_mapMarksCheck:check()
		e_mapMarksCheck:disable()
	else
		e_mapMarksCheck:enable()
	end
end

function _showSuccessMessage(message)
	modules.menu_options.releaseFunctionButtonHideCallback("Backup")
	hideBackupWindow()
	e_guarder:addEvent(function()
		local messageBox = UIMessageBox.displayOkBox("MessageBox", "xf00c", message)

		messageBox:setDestroyOnLoseFocus(true)
		messageBox:mergeStyle(OTMLNode.fromTable({
			["icon-color"] = colortostring(Color.fromAlias("pallet-green-idle"))
		}))
	end)
end

function _scanFolder(folder)
	folder = folder:gsub("\\", "/")

	if folder:sub(-1) ~= "/" then
		folder = folder .. "/"
	end

	p_backupFiles = {}

	if not g_resources.addSearchPath(folder, true) then
		return
	end

	p_backupFiles.folder = folder

	local enableButton
	local minimap = "/minimap.otmm"

	if g_resources.fileExists(minimap, true) then
		p_backupFiles.minimap = minimap

		_enableMapOption()

		enableButton = true
	end

	local possibleSettings = {
		"/pxgclient.cfg",
		"/settings.cfg",
		"/settings.otml"
	}

	for settings in ivalues(possibleSettings) do
		if g_resources.fileExists(settings, true) then
			p_backupFiles.settings = settings

			_enableSettingsOption()

			enableButton = true

			break
		end
	end

	if not p_backupFiles.settings then
		local mapMarks = "/mapmarks.otml"

		if g_resources.fileExists(mapMarks, true) then
			p_backupFiles.mapMarks = mapMarks

			_enableMapMarksOption()

			enableButton = true
		end
	end

	g_resources.removeSearchPath(folder)

	if enableButton then
		_setOkEnabled(true)
	end
end

function _scanExportFolder(folder)
	folder = folder:gsub("\\", "/")

	if folder:sub(-1) ~= "/" then
		folder = folder .. "/"
	end

	p_exportFolder = folder

	if g_resources.addSearchPath(folder) then
		g_resources.removeSearchPath(folder)
		_setOkEnabled(true)

		return
	end
end

function _scanMyData()
	p_backupFiles.folder = MYDATA_DIR

	if g_resources.fileExists(MYDATA_MINIMAP_FILE) then
		p_backupFiles.minimap = MINIMAP_FILE

		_enableMapOption()
	end

	if g_resources.fileExists(MYDATA_DIR .. SETTINGS_FILE) then
		p_backupFiles.settings = SETTINGS_FILE

		_enableSettingsOption()
	end
end

function _disableOptions()
	local options = {
		e_settingsCheck,
		e_mapCheck,
		e_mapMarksCheck,
		e_okButton
	}

	for option in ivalues(options) do
		option:disable()
		option:uncheck()
	end
end

function _enableMapOption()
	e_mapCheck:enable()
	e_mapCheck:check()
end

function _enableMapMarksOption(onlyOptions)
	e_mapMarksCheck:enable()
	e_mapMarksCheck:check()
end

function _enableSettingsOption()
	e_settingsCheck:enable()
	e_settingsCheck:check()
end

function _setOkEnabled(enabled)
	e_okButton:setEnabled(enabled)
end
