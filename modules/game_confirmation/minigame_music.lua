-- chunkname: @/assets/modules/game_confirmation/minigame_music.klua

MusicGame = {}

local p_hits = 0
local p_missedNoteErrors = 0
local p_wrongHitsErrors = 0
local p_maxErrors, p_currentErrorMargin, p_hotkeysCombo, p_hotkeysSave
local p_columnHotkeys = {}
local p_playing = false
local p_finishing = false
local p_currentConfig

function MusicGame.init()
	e_musicgameStyler = g_styler:fork("minigame_music")
	e_musicgameWindow = e_musicgameStyler:createWidget("MusicMinigameWindow", g_gameRootPanel)

	e_musicgameWindow:bindKeyDown("Space", MusicGame.startMinigame)

	e_musicgameGuarderEvents = guarder.new()
	e_musicgameGuarder = guarder.new(e_musicgameWindow, e_musicgameGuarderEvents)

	e_musicgameGuarder:connect(g_game, "onGameEnd", MusicGame.hide)
	e_musicgameGuarder:connect(g_game, "onMasterVolumeChange", MusicGame.refreshMusicButton)
	e_musicgameGuarder:connect(g_game, "onMusicVolumeChange", MusicGame.refreshMusicButton)
	MusicGame.setupConfig()
end

function MusicGame.terminate()
	e_musicgameGuarder:destroy()
	g_settings.set("hotkeys-minigame-music", p_hotkeysSave)
end

function MusicGame.hide()
	if not e_musicgameWindow:isVisible() and not e_musicgameWindow:isOn() then
		return
	end

	e_musicgameWindow:off()
	e_musicgameWindow:hide()
	e_musicgameGuarderEvents:releaseAll()
	e_musicgameResultPanel:uncheck()
	e_musicgameResultPanel:hide()
	e_progressBarIcon:unchange()
	e_musicgameMinigamePanel:unchange()
	e_timeLeftLabel:unchange()

	for i = 1, MUSICGAME_MAXCOLUMN do
		MusicGame.getNotesPanel(i):destroyChildren()

		local column = e_columnsPanel:child("column" .. i)

		column:child("noteButton"):setRotation(0)

		local columnHotkeys = p_columnHotkeys[i]

		if columnHotkeys then
			for _, hotkey in ipairs(columnHotkeys) do
				if hotkey.bindFunc then
					modules.game_hotkeys.unbindTemporaryKeyDown(hotkey.key, hotkey.bindFunc)
					modules.game_hotkeys.unbindTemporaryKeyPress(hotkey.key, hotkey.pressFunc)

					hotkey.bindFunc = nil
					hotkey.pressFunc = nil
				end
			end
		end
	end

	p_hits = 0
	p_missedNoteErrors = 0
	p_wrongHitsErrors = 0
	p_maxErrors = nil
	p_currentConfig = nil
	p_currentErrorMargin = nil
	p_playing = false
	p_finishing = false
end

function MusicGame.openMainWindow(config)
	config.minigameSpeed = config.minigameSpeed * (e_musicgamePanel:getHeight() / MUSICGAME_REFERENCE_HEIGHT)
	p_maxErrors = config.errorsToLose
	p_currentConfig = config

	MusicGame.setupCustomImages(config)
	MusicGame.refreshMusicButton()
	MusicGame.updateProgressBar(0, true)
	MusicGame.updateHitsText()
	e_musicgameStartPanel:on()
	e_musicgameWindow:on()
	e_musicgameWindow:raiseActivate()
end

function MusicGame.setupCustomImages(config)
	local backgroundImage = config.hideBackgroundImage and "" or config.backgroundImage or e_musicgamePanel.defaultBackgroundImage

	e_musicgamePanel:setImageSource(backgroundImage)

	local topImage = config.hideTopImage and "" or config.topImage or e_musicgameTopImage.defaultImage

	e_musicgameTopImage:setImageSource(topImage)

	e_musicgameResultPanel.winImage = config.winImage or MUSICGAME_IMAGES.win
	e_musicgameResultPanel.loseImage = config.loseImage or MUSICGAME_IMAGES.lose
	e_progressBarIcon.losingBar = config.losingBarImage or MUSICGAME_IMAGES.losingBar
	e_progressBarIcon.winningBar = config.winningBarImage or MUSICGAME_IMAGES.winningBar

	e_progressBarIcon:setImageSource(e_progressBarIcon.losingBar)
	e_musicgameProgressBar:setVisible(not config.hideProgressBar)
	e_musicgameInfoPanel:setVisible(not config.hideInfoPanel)

	local buttonImages = config.buttonImages

	for i = 1, MUSICGAME_MAXCOLUMN do
		local column = e_columnsPanel:child("column" .. i)
		local disabled = i > config.columnAmount
		local opacity = disabled and MUSICGAME_DISABLED_OPACITY or MUSICGAME_ENABLED_OPACITY

		column:setOpacity(opacity)

		local columnImageSource = buttonImages and buttonImages[i] or MUSICGAME_IMAGES.buttons[i]
		local noteButton = column:child("noteButton")

		noteButton:setIconSource(columnImageSource)

		local color = config.columnColors and config.columnColors[i] or MUSICGAME_IMAGES.colors[i]

		column:rchild("hitEffect"):setIconColor(color)
	end
end

function MusicGame.startMinigame()
	if not e_musicgameWindow:isOn() or not p_currentConfig or p_playing or p_finishing then
		return
	end

	local columns = p_currentConfig.columnAmount or MUSICGAME_MAXCOLUMN

	for i = 1, columns do
		local hotkeys = p_columnHotkeys[i]

		if not hotkeys or table.empty(hotkeys) then
			UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", tr("You need to assign at least one hotkey for each column to start the minigame."))

			return
		end
	end

	p_playing = true

	e_musicgameStartPanel:off()
	e_musicgameGuarderEvents:scheduleEvent(MusicGame.prepareMinigame, MUSICGAME_START_TIME)

	for i = 1, MUSICGAME_MAXCOLUMN do
		local columnHotkeys = p_columnHotkeys[i]

		if columnHotkeys then
			for _, hotkey in ipairs(columnHotkeys) do
				local function bindFunc()
					MusicGame.onKeyDown(i)
				end

				local function pressFunc()
					return
				end

				modules.game_hotkeys.bindTemporaryKeyDown(hotkey.key, bindFunc)
				modules.game_hotkeys.bindTemporaryKeyPress(hotkey.key, pressFunc)

				hotkey.bindFunc = bindFunc
				hotkey.pressFunc = pressFunc
			end
		end
	end
end

function MusicGame.prepareMinigame()
	local config = p_currentConfig

	p_currentErrorMargin = (config.errorMargin or 0) / 100

	if config.music then
		MusicGame.setNotes(config)
	else
		MusicGame.setRandomNotes(config)
	end

	if config.musicPath then
		g_sounds.playMusic(config.musicPath)
	end
end

function MusicGame.setNotes(config)
	local lastSpawnDelay = 0
	local columnOccupiedTimes = {}

	for _, note in ipairs(config.music) do
		local selectedColumn = note[1]
		local spawnDelay = note[2]

		if selectedColumn == 0 then
			selectedColumn = MusicGame.findAvailableColumn(config, note, columnOccupiedTimes)
		end

		MusicGame.spawnNote(config, selectedColumn, spawnDelay)

		lastSpawnDelay = spawnDelay
	end

	local timeToComplete = lastSpawnDelay + MusicGame.getFallDuration()

	MusicGame.scheduleMinigameResult(timeToComplete, e_hashKey)
	MusicGame.setupTimeLeft(timeToComplete)
end

function MusicGame.findAvailableColumn(config, note, columnOccupiedTimes, tries)
	local spawnDelay = note[2]
	local selectedColumn = math.random(1, config.columnAmount)

	if not columnOccupiedTimes[selectedColumn] or spawnDelay > columnOccupiedTimes[selectedColumn] then
		columnOccupiedTimes[selectedColumn] = spawnDelay + config.minigameSpeed

		return selectedColumn
	elseif tries and tries >= 50 then
		for i = 1, config.columnAmount do
			local columnOccupiedTime = columnOccupiedTimes[i]

			if not columnOccupiedTime or columnOccupiedTime < spawnDelay + config.minigameSpeed then
				return i
			end
		end

		lError(string.format("Musicgame :: Failed to find an available column after 50 tries - spawnTime %s", spawnDelay))
	else
		tries = (tries or 0) + 1

		return MusicGame.findAvailableColumn(config, note, columnOccupiedTimes, tries)
	end
end

function MusicGame.setRandomNotes(config)
	local currentTime = 0
	local isSimultaneousNote = false
	local simultaneousCount = 1
	local lastSpawnTime = 0
	local columnOccupiedUntil = {}
	local timeToEachNote

	if config.maxRandomTime then
		timeToEachNote = config.maxRandomTime / config.maxNoteCount
	end

	for i = 1, config.maxNoteCount do
		local selectedColumn = math.random(1, config.columnAmount)
		local baseDelay = timeToEachNote or config.delayToEachNote
		local randomness = config.delayToEachRandomness or 0
		local delayToNote = math.random(baseDelay - randomness, baseDelay + randomness)
		local spawningTime = currentTime + delayToNote

		currentTime = currentTime + delayToNote

		if isSimultaneousNote then
			spawningTime = lastSpawnTime
			isSimultaneousNote = false
		end

		if config.simultaneousNote and simultaneousCount < config.simultaneousNote then
			local randomChance = math.random(1, 100)

			if randomChance <= config.simultaneousChance then
				simultaneousCount = simultaneousCount + 1
				isSimultaneousNote = true
			end
		end

		if not isSimultaneousNote then
			simultaneousCount = 1
		end

		local columnOccupiedTime = columnOccupiedUntil[selectedColumn]

		if columnOccupiedTime and spawningTime < columnOccupiedTime then
			local foundAvailableColumn = false

			for attempt = 1, 20 do
				local randomColumn = math.random(1, config.columnAmount)
				local randomColumnOccupied = columnOccupiedUntil[randomColumn]

				if not randomColumnOccupied or randomColumnOccupied < spawningTime then
					selectedColumn = randomColumn
					foundAvailableColumn = true

					break
				end
			end

			if not foundAvailableColumn then
				for column = 1, config.columnAmount do
					local columnTime = columnOccupiedUntil[column]

					if not columnTime or columnTime < spawningTime then
						selectedColumn = column
						foundAvailableColumn = true

						break
					end
				end
			end

			if not foundAvailableColumn then
				spawningTime = columnOccupiedTime
			end
		end

		local columnFreeTime = MusicGame.calculateDelay(config, columnOccupiedUntil, spawningTime)

		columnOccupiedUntil[selectedColumn] = columnFreeTime

		MusicGame.spawnNote(config, selectedColumn, spawningTime)

		lastSpawnTime = spawningTime
	end

	local timeToComplete = currentTime + MusicGame.getFallDuration()

	MusicGame.scheduleMinigameResult(timeToComplete, e_hashKey)
	MusicGame.setupTimeLeft(timeToComplete)
end

function MusicGame.calculateDelay(config, delayByColumn, currentDelay)
	return currentDelay + math.floor(config.minigameSpeed / 2)
end

function MusicGame.spawnNote(config, columnNumber, spawnDelay)
	if columnNumber == 0 then
		columnNumber = math.random(1, config.columnAmount)
	end

	local column = e_columnsPanel:child("column" .. columnNumber)
	local notesPanel = MusicGame.getNotesPanel(columnNumber)
	local config = p_currentConfig
	local noteImages = config.noteImages
	local imageSource = noteImages and noteImages[columnNumber] or MUSICGAME_IMAGES.notes[columnNumber]

	e_musicgameGuarderEvents:scheduleEvent(function()
		local note = e_musicgameStyler:createWidget("NoteSpawn", notesPanel)
		local notesPanelPosition = notesPanel:getPosition()
		local noteButton = column:child("noteButton")
		local buttonPosition = noteButton:getPosition()
		local xButtonPosition = buttonPosition.x
		local yButtonPosition = buttonPosition.y
		local xDisplacement = MUSICGAME_DISPLACEMENTS[columnNumber] * DPUnit.getGlobalSPScale()

		note:setPosition({
			x = xButtonPosition + xDisplacement,
			y = notesPanelPosition.y
		})
		note:setIconSource(imageSource)
		note:setVisible(true)

		local columnHeight = column:getHeight()
		local targetY = yButtonPosition + columnHeight * 0.25
		local fallDuration = MusicGame.getFallDuration()
		local margin = noteButton:getHeight() * p_currentErrorMargin
		local bottomPosY = yButtonPosition + noteButton:getHeight() + margin
		local noteCenterHeight = note:getHeight() / 2
		local transition = note:applyTransition("y", targetY, string.format("%dms", fallDuration))

		transition:setValueCallback(function(self, value)
			note:setPosition({
				x = note:getPosition().x,
				y = value
			})

			if not note.destroying and value + noteCenterHeight > bottomPosY then
				if not note.pressed then
					MusicGame.updateErrorsAndHits(false, true)
				end

				local destroyTransition = note:applyTransition("opacity", 0, "200ms cubic ease-out")

				destroyTransition:setFinishedCallback(function(self)
					note:destroy()
				end)

				note.destroying = true
			end
		end)

		local distanceFromStartToButton = yButtonPosition - notesPanelPosition.y
		local distanceFromButtonToEnd = targetY - yButtonPosition
		local finalXOffset = -(xDisplacement / distanceFromStartToButton) * distanceFromButtonToEnd
		local finalX = xButtonPosition + finalXOffset

		note:applyTransition("x", finalX, string.format("%dms", fallDuration))

		local iconDistance = yButtonPosition - notesPanelPosition.y
		local iconSizeTime = iconDistance / config.minigameSpeed * 1000

		note:applyTransition("icon-size", MUSICGAME_ICON_SIZE, string.format("%dms", iconSizeTime))
	end, spawnDelay)
end

function MusicGame.getFallDuration()
	local column = e_columnsPanel:child("column1")
	local button = column:child("noteButton")
	local yButtonPosition = button:getPosition().y
	local notesPanel = MusicGame.getNotesPanel(1)
	local notesPanelPosition = notesPanel:getPosition()
	local columnHeight = column:getHeight()
	local targetY = yButtonPosition + columnHeight * 0.25
	local totalDistance = targetY - notesPanelPosition.y

	return totalDistance / p_currentConfig.minigameSpeed * 1000
end

function MusicGame.onKeyDown(column)
	if not e_musicgameWindow:isOn() or not p_playing then
		return
	end

	local columnPressed = e_columnsPanel:child("column" .. column)

	if not columnPressed then
		return
	end

	local noteButton = columnPressed:child("noteButton")

	MusicGame.checkNotePressed(column, noteButton)
end

function MusicGame.checkNotePressed(column, noteButton)
	local notesPanel = MusicGame.getNotesPanel(column)

	for _, note in ipairs(notesPanel:getChildren()) do
		if not note:isDestroyed() and not note.pressed and not note.destroying and MusicGame.checkPressArea(note, noteButton) then
			note.pressed = true

			note:cancelTransitions()

			local destroyTransition = note:applyTransition("opacity", 0, "200ms cubic ease-out")

			destroyTransition:setFinishedCallback(function(self)
				note:destroy()
			end)
			MusicGame.updateErrorsAndHits(true)
			MusicGame.noteButtonEffect(noteButton, column, true)

			return
		end
	end

	MusicGame.noteButtonEffect(noteButton, column, false)
	MusicGame.updateErrorsAndHits(false)
end

function MusicGame.checkPressArea(note, noteButton)
	local buttonY = noteButton:getPosition().y
	local buttonHeight = noteButton:getHeight()
	local buttonBottomY = buttonY + buttonHeight
	local margin = buttonHeight * p_currentErrorMargin
	local fromY = buttonY - margin
	local toY = buttonBottomY + margin
	local notePosY = note:getPosition().y
	local noteCenterPosY = notePosY + note:getHeight() / 2

	return noteCenterPosY <= toY and fromY <= noteCenterPosY
end

function MusicGame.noteButtonEffect(widget, columnNumber, hit)
	if hit then
		local sizeTransition = widget:applyTransition("icon-size", MUSICGAME_HIT_SIZE, "200ms cubic")

		sizeTransition:setFinishedCallback(function(self)
			widget:applyTransition("icon-size", MUSICGAME_ICON_SIZE, "200ms cubic")
		end)

		local hitEffect = widget:child("hitEffect")
		local effectTransition = hitEffect:applyTransition("opacity", 1, "50ms cubic")

		effectTransition:setFinishedCallback(function(self)
			hitEffect:applyTransition("opacity", 0, "200ms cubic")
		end)
	else
		local animation = widget:applyAnimation("rotation", "0.05s 2 alternate", MUSICGAME_ERROR_EFFECT)

		e_musicgameGuarderEvents:scheduleEvent(function()
			animation:cancel()
			widget:setRotation(0)
		end, 200)
	end
end

function MusicGame.updateErrorsAndHits(hit, missedNote)
	if not p_playing then
		return
	end

	if hit then
		p_hits = p_hits + 1
	else
		if missedNote then
			p_missedNoteErrors = p_missedNoteErrors + 1
		else
			p_wrongHitsErrors = p_wrongHitsErrors + 1
		end

		local totalErrors = p_missedNoteErrors + p_wrongHitsErrors

		if p_maxErrors and totalErrors >= p_maxErrors then
			MusicGame.onCompleteMinigame(-1, nil, e_hashKey)
		end
	end

	MusicGame.updateHitsText()
end

function MusicGame.updateHitsText()
	e_hitsLabel:setText(tostring(p_hits))

	local errors = p_missedNoteErrors + p_wrongHitsErrors
	local errorsString = p_maxErrors and string.format("%s/%s", errors, p_maxErrors) or tostring(errors)

	e_errorsLabel:setText(errorsString)

	local hitsToWin = p_currentConfig.hitsToWin

	if hitsToWin then
		local percent = math.floor(p_hits / hitsToWin * 100)

		MusicGame.updateProgressBar(percent)
	end
end

function MusicGame.updateProgressBar(percent, skipAnimation)
	if skipAnimation then
		e_hitsProgressBar:setPercent(percent)
	else
		e_hitsProgressBar:applyTransition("percent", percent, "500ms cubic ease-out")
	end

	if p_currentConfig.ignoreProgressBarIconAnimation then
		return
	end

	local halfBar = percent >= 50
	local isChanged = e_progressBarIcon:isChanged()

	if skipAnimation then
		e_progressBarIcon:setImageSource(halfBar and e_progressBarIcon.winningBar or e_progressBarIcon.losingBar)
		e_progressBarIcon:setChanged(halfBar)
	elseif halfBar and not isChanged then
		e_progressBarIcon:change()

		local transition = e_progressBarIcon:applyTransition("opacity", 0.2, "200ms cubic ease-out")

		transition:setFinishedCallback(function(self)
			e_progressBarIcon:setImageSource(e_progressBarIcon.winningBar)
			e_progressBarIcon:applyTransition("opacity", 1, "200ms cubic ease-in")
		end)
	end
end

function MusicGame.setupTimeLeft(timeLeft)
	local seconds = math.floor(timeLeft / 1000)

	e_timeLeftLabel:setText(MusicGame.formatTime(seconds))
	e_timeLeftLabel:change()

	local startMillis = g_clock.millis()
	local start = os.time()

	e_musicgameGuarderEvents:recycleEvent("time-left-timer", function()
		local now = os.time()
		local nowMillis = g_clock.millis()
		local elapsed = now - start
		local remaining = seconds - elapsed

		e_timeLeftLabel:setText(MusicGame.formatTime(remaining))

		if nowMillis >= startMillis + timeLeft then
			e_musicgameGuarderEvents:release("time-left-timer")
		end

		if not p_currentConfig.hitsToWin then
			local elapsedMillis = nowMillis - startMillis
			local percent = elapsedMillis / timeLeft * 100

			MusicGame.updateProgressBar(percent)
		end
	end, 100, true)
end

function MusicGame.formatTime(secs)
	local _, _, minutes, seconds = gameutil.getTimeSplit(secs)

	return string.format("%02d:%02d", minutes, seconds)
end

function MusicGame.onCompleteMinigame(value, skipResult, hashKey)
	g_sounds.stopMusic()
	g_sounds.playNextQueuedMusic()

	p_playing = false
	p_finishing = true

	if not skipResult then
		local hitsToWin = p_currentConfig.hitsToWin
		local loseValue = p_currentConfig.errorsToLose
		local totalErrors = p_missedNoteErrors + p_wrongHitsErrors
		local win = (not hitsToWin or hitsToWin <= value) and (not loseValue or totalErrors < loseValue)
		local image = win and e_musicgameResultPanel.winImage or e_musicgameResultPanel.loseImage

		e_musicgameResultPanel:setImageSource(image)
		e_musicgameResultPanel:check()
		e_musicgameResultPanel:show()
		e_musicgameMinigamePanel:change()
	end

	e_musicgameGuarderEvents:releaseAll()

	local timeToClose = skipResult and 0 or MUSICGAME_RESULT_TIME

	e_musicgameGuarderEvents:scheduleEvent(function()
		local validateInformation = {
			hits = p_hits,
			missedNotes = p_missedNoteErrors,
			wrongHits = p_wrongHitsErrors,
			errorMargin = p_currentErrorMargin
		}

		sendValue(value, hashKey, validateInformation)
		MusicGame.hide()
		closeMinigames()
	end, timeToClose)
end

function MusicGame.closeMinigame()
	if not e_musicgameWindow:isVisible() then
		return
	end

	local function yesCallback()
		MusicGame.onCompleteMinigame(-1, true, e_hashKey)
	end

	local messageBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to close? This will count as a defeat."), yesCallback)

	messageBox:setDestroyOnLoseFocus(true)
end

function MusicGame.scheduleMinigameResult(delay, hashKey)
	e_musicgameGuarderEvents:scheduleEvent(function()
		if not e_musicgameWindow:isVisible() or not p_currentConfig then
			return
		end

		MusicGame.onCompleteMinigame(p_hits, nil, hashKey)
	end, delay)
end

function MusicGame.getNotesPanel(column)
	return e_columnsPanel:child("column" .. column):child("notesPanel")
end

function MusicGame.setupConfig()
	p_hotkeysSave = g_settings.getTable("hotkeys-minigame-music") or {}
	p_hotkeysCombo = {}

	for i = 1, MUSICGAME_MAXCOLUMN do
		local function bindFunc()
			return true
		end

		local function assigncb(key)
			MusicGame.refreshHotkeys(i, key)
		end

		local hotkey = {
			action = string.format("musicgame%d", i),
			text = tr("Music Game Column %d", i)
		}

		e_guarder:addEvent(function()
			modules.game_hotkeys.addHotkeyToCategory(hotkey, "music", bindFunc, assigncb, p_hotkeysCombo, p_hotkeysSave, true)
		end)

		local column = e_musicgameStyler:createWidget("ColumnPanel", e_columnsPanel, "column" .. i)
		local hotkeyWidget = column:child("hotkey")

		function hotkeyWidget.onClick()
			modules.game_hotkeys.beginReassignByAction(hotkey.action, 1, p_hotkeysCombo, p_hotkeysSave, true)
		end

		column:rchild("hitEffect"):setIconColor(MUSICGAME_IMAGES.colors[i])
	end
end

function MusicGame.refreshHotkeys(column, key)
	e_guarder:addEvent(function()
		MusicGame.updateHotkeys(column, key)
	end)
end

function MusicGame.updateHotkeys(column, key)
	local columnHotkeys = p_columnHotkeys[column]

	if columnHotkeys then
		for _, hotkey in ipairs(p_columnHotkeys[column]) do
			if hotkey.bindFunc then
				local combo = tostring(hotkey.key)

				modules.game_hotkeys.unbindTemporaryKeyDown(combo, hotkey.bindFunc)
				modules.game_hotkeys.unbindTemporaryKeyPress(combo, hotkey.pressFunc)
			end
		end

		p_columnHotkeys[column] = nil
	end

	local action = string.format("musicgame%d", column)

	for _, hotkey in ipairs(p_hotkeysSave) do
		if hotkey.combo and hotkey.action == action then
			if not p_columnHotkeys[column] then
				p_columnHotkeys[column] = {}
			end

			local combo = tostring(hotkey.combo)
			local columnHotkey = {
				key = combo
			}

			if p_playing then
				local function bindFunc()
					MusicGame.onKeyDown(column)
				end

				local function pressFunc()
					return
				end

				modules.game_hotkeys.bindTemporaryKeyDown(combo, bindFunc)
				modules.game_hotkeys.bindTemporaryKeyPress(combo, pressFunc)

				columnHotkey.bindFunc = bindFunc
				columnHotkey.pressFunc = pressFunc
			end

			table.insert(p_columnHotkeys[column], columnHotkey)
		end
	end

	MusicGame.refreshHotkeyText(column)
end

function MusicGame.refreshHotkeyText(column)
	local widget = e_columnsPanel:child("column" .. column)
	local hotkeyLabel = widget:rchild("hotkeyCombo")
	local action = string.format("musicgame%d", column)
	local text, hotkeyIndex

	for _, hotkey in ipairs(p_hotkeysSave) do
		if hotkey.combo and hotkey.action == action and (not text or hotkeyIndex > hotkey.index) then
			text = hotkey.combo
			hotkeyIndex = hotkey.index
		end
	end

	if text then
		hotkeyLabel:setText(text)
		hotkeyLabel:on()
	else
		hotkeyLabel:setText(tr("None"))
		hotkeyLabel:off()
	end
end

function MusicGame.refreshMusicButton()
	local masterVolume = g_settings.get("masterVolume")
	local musicVolume = g_settings.get("musicVolume")
	local isMuted = masterVolume == 0 or musicVolume == 0

	e_musicToggleButton:setChanged(isMuted)
end

function MusicGame.toggleMusicMute()
	modules.menu_options.showIn(tr("Audio"), tr("Volume"))
end
