-- chunkname: @/assets/modules/game_minimap/minimap.klua

local p_cameraUpdateLocked, p_cameraUnlockReset, p_preloaded, p_oldZoom, p_oldPos, p_oldOffset, p_lastKnowPos, p_lastMapSave, p_isTrackingMouse, p_isFullMapView
local p_flagsInfo = {}

function init()
	e_styler = g_styler:fork("minimap"):import("flagwindow")
	e_minimapWindow = e_styler:createWidget("MinimapWindow")

	connect(e_minimapWindow, "onLock", function(self)
		self:setCustomState("locked", true)
	end)
	connect(e_minimapWindow, "onUnlock", function(self)
		self:setCustomState("locked", false)
	end)

	e_minimapWindow.lockWidget = e_minimapButtons:child("lock")

	e_minimapWindow:setup(g_gameRootPanel:getChildById("gameRightPanel"), true)

	e_minimapFlagWindow = e_styler:createWidget("MinimapFlagWindow", g_gameRootPanel)
	e_guarderTrack = guarder.new()
	e_guarderEvents = guarder.new()
	e_guarder = guarder.new(e_minimapWindow, e_guarderTrack, e_guarderEvents)

	e_guarder:connect(g_game, "onGameStart", online)
	e_guarder:connect(g_game, "onGameEnd", offline)
	e_guarder:connect(g_game, "onWatchStart", onWatchStart)
	e_guarder:connect(g_game, "onWatchEnd", onWatchEnd)
	e_guarder:connect(g_game, "onReceiveWorldTime", onReceiveWorldTime)
	e_guarder:connect(LocalPlayer, "onLevelChange", onLevelChange)
	e_guarder:connect(LocalPlayer, "onPositionChange", updateCameraPosition)

	local function untrackFunc(drag)
		modules.game_party.untrackMinimapMembers()

		if drag then
			_lockCameraUpdate()
		end
	end

	e_guarder:connect(e_minimapWidget, "onCameraPositionChange", updateMinimap)
	e_guarder:connect(e_minimapWidget, "onResetCameraPosition", untrackFunc)
	e_guarder:connect(e_minimapWidget, "onMinimapDragEnter", function()
		untrackFunc(true)
	end)
	e_guarder:connect(e_minimapWindow, "onOpen", function(self)
		local toggleButton = self.toggleButton or getTopMenuButton()

		toggleButton:setOn(true)
	end)
	e_guarder:connect(e_minimapWindow, "onClose", function(self)
		local toggleButton = self.toggleButton or getTopMenuButton()

		toggleButton:setOn(false)
	end)
	getTopMenuButton():setOn(e_minimapWindow:isOpen())
	preload()

	for _, c in pairs(MapImages) do
		g_minimap.loadImage(c.image, {
			x = c.refPos.x - c.pixelPos.x,
			y = c.refPos.y - c.pixelPos.y,
			z = c.refPos.z
		}, 0.6)
	end

	for _, icon in pairs(MapIcons) do
		local widget = e_styler:createWidget("MapIcons")

		widget:setImageSource("/assets/images_ui/game/minimap/" .. icon.source)
		widget:setTooltip(icon.name)
		e_minimapWidget:addAlternativeWidget(widget, icon.pos, icon.maxZoom, icon.minZoom)
	end

	for region in values(MapLocations) do
		for location in values(region) do
			if location.text and not location.hidden then
				local widget = e_styler:createWidget("MapCities")

				widget:setId("mapLabel-" .. location.text)
				widget:setText(location.text:gsub("(_*)_.*$", ""))
				e_minimapWidget:addAlternativeWidget(widget, location.pos, location.maxZoom, location.minZoom)
			end
		end
	end

	if g_game.isOnline() then
		refresh()
	end

	e_minimapWidget:setStyler(e_styler)
	e_minimapWidget:toggleFlags(g_settings.getBoolean("showMinimapFlags"))
	e_minimapWidget:limitMarks(200)
	setupEditFlags()
	modules.menu_options.registerOptions(tr("Minimap"), tr("Interface"), e_settings)

	if g_app.isMobile() then
		setLegacy(true)
	end

	FullMap.init()
end

function terminate()
	FullMap.terminate()
	saveMap()

	if g_game.isOnline() and p_isFullMapView then
		toggleFullMap()
	end

	modules.menu_options.unregisterOptions(tr("Minimap"), tr("Interface"), e_settings)
	e_guarder:destroy()
end

function online()
	FullMap.online()
	refresh()
end

function offline()
	FullMap.offline()
	e_minimapFlagWindow:hide()
	g_minimap.removeAllCircles()
	e_guarderEvents:releaseAll()

	if not g_app.isStopping() then
		local time = os.clock()

		if not p_lastMapSave and time >= MAP_SAVE_INTERVAL or p_lastMapSave and time - p_lastMapSave >= MAP_SAVE_INTERVAL then
			saveMap()
			g_settings.save()

			p_lastMapSave = time
		end
	else
		g_eventDispatcher.add(function()
			g_settings.save()
		end)
	end

	if p_isFullMapView then
		toggleFullMap()
	end

	e_minimapWindow:saveSettings()
end

function onWatchStart()
	FullMap.online()
end

function onWatchEnd()
	FullMap.offline()
	e_minimapFlagWindow:hide()
	g_minimap.removeAllCircles()

	if p_isFullMapView then
		toggleFullMap()
	end
end

function preload()
	loadMap(false)

	p_preloaded = true
end

function refresh()
	loadMap(not p_preloaded)
	updateCameraPosition()
	updateHouseFlagsVisibility()
end

function toggle()
	local isOpen = e_minimapWindow:isOpen()

	if isOpen then
		e_minimapWindow:close()
	else
		e_minimapWindow:open()
	end
end

function getTopMenuButton()
	return modules.game_topmenu.getButton("minimapButton")
end

function setupEditFlags()
	e_flagsPanel:destroyChildren()

	for _, flag in ipairs(MapFlags) do
		p_flagsInfo[flag.id] = flag

		local flagWidget = e_styler:createWidget("IconSquare", e_flagsPanel)
		local isFont = flag.source:find("@Font")

		flagWidget:setId("flag-" .. flag.id)

		if isFont or g_resources.guessFileExists(flag.source, "png") then
			flagWidget:setIconSource(flag.source:gsub("%d+", "18", 1))
		end

		flagWidget:setIconColor(flag.defaultColor or "white")
		flagWidget:setCustomState("isFont", isFont)
	end

	e_colorsPanel:destroyChildren()

	for _, color in ipairs(MapFlagsColor) do
		local colorWidget = e_styler:createWidget("ColorSquare", e_colorsPanel)

		colorWidget:setId("color-" .. color)
		colorWidget:setBackgroundColor(color)

		colorWidget.colorId = color
	end
end

function minimapMoveLeft()
	_lockCameraUpdate()
	e_minimapWidget:move(1, 0)
end

function minimapMoveRight()
	_lockCameraUpdate()
	e_minimapWidget:move(-1, 0)
end

function minimapMoveUp()
	_lockCameraUpdate()
	e_minimapWidget:move(0, 1)
end

function minimapMoveDown()
	_lockCameraUpdate()
	e_minimapWidget:move(0, -1)
end

function updateMinimap(self, pos, oldPos)
	UIMinimap.onCameraPositionChange(self, pos, oldPos)
	updateBackgroundColor(pos.z)

	if oldPos.z ~= pos.z then
		emit(self, "onCameraFloorChange", pos, oldPos)
	end
end

function loadMap(clean)
	if clean then
		g_minimap.clean()
	end

	if clean or not p_preloaded then
		local minimapFile = "/mydata/minimap.otmm"

		if g_resources.fileExists(minimapFile) then
			g_minimap.loadOtmm(minimapFile)
		end

		e_minimapWidget:load()
	end
end

function saveMap()
	local minimapFile = "/mydata/minimap.otmm"

	g_minimap.saveOtmm(minimapFile)
	e_minimapWidget:save()
end

function updateCameraPosition()
	local pos = g_localPlayer:getPosition()

	if not pos then
		return
	end

	if not e_minimapWidget:isDragging() then
		if not p_isFullMapView then
			if not p_cameraUpdateLocked then
				e_minimapWidget:moveToPosition(pos)
				e_minimapWidget:setFollowingCreature(g_localPlayer)
			else
				p_cameraUnlockReset = true
			end
		end

		e_minimapWidget:setCrossPosition(pos)

		p_oldPos = pos
		p_oldOffset = {
			x = 0,
			y = 0
		}
	elseif not p_isFullMapView then
		_lockCameraUpdate()
	end

	_setCoordinates(pos)

	if not p_isFullMapView then
		p_lastKnowPos = {
			x = pos.x,
			y = pos.y,
			z = pos.z
		}
	end
end

function showFlagWindow(minimap, pos, flag)
	local function okFunc()
		if e_minimapFlagWindow.flag then
			e_minimapFlagWindow.flag = nil

			minimap:removeFlag(pos)
		end

		local focusedFlag = e_flagsPanel:getFocusedChild()
		local focusedColor = e_colorsPanel:getFocusedChild()

		focusedFlag = focusedFlag and focusedFlag:getId():sub(6) or nil
		focusedColor = focusedColor and focusedColor:getId():sub(7) or nil

		if focusedFlag then
			minimap:addFlag(pos, p_flagsInfo[focusedFlag], e_minimapFlagWindow:child("desc"):getText(), nil, focusedColor)

			p_flagsInfo[focusedFlag].customColor = focusedColor
		end

		e_minimapFlagWindow:hide()

		return true
	end

	e_minimapFlagWindow.flag = flag

	e_minimapFlagWindow:child("position"):setText(string.format("%i, %i, %i", pos.x, pos.y, pos.z))
	e_minimapFlagWindow:child("desc"):setText(flag and flag.description or "")

	e_minimapFlagWindow:child("okButton").onClick = okFunc

	local flagToFocus, colorToFocus

	if flag then
		e_minimapFlagWindow:child("desc"):moveCursorLineEnd()

		flagToFocus = e_flagsPanel:child("flag-" .. flag.icon)

		if flag.color and p_flagsInfo[flag.icon] and p_flagsInfo[flag.icon].defaultColor then
			colorToFocus = e_colorsPanel:child("color-" .. flag.color)
		end
	end

	if flagToFocus then
		e_flagsPanel:focusChild(flagToFocus)
	end

	emit(e_flagsPanel, "onChildFocusChange", e_flagsPanel:getFocusedChild())

	if colorToFocus then
		e_colorsPanel:focusChild(colorToFocus)
	end

	e_minimapFlagWindow.onEnter = okFunc

	e_minimapFlagWindow:setParent(g_game.getRootPanel())
	e_minimapFlagWindow:centerIn("parent")
	e_minimapFlagWindow:show()
	e_minimapFlagWindow:raise()
	e_minimapFlagWindow:focus()
end

function getFlagInfoById(id, automap)
	for t in ivalues(automap and {
		MapFlagsOld,
		MapFlags
	} or {
		MapFlags,
		MapFlagsOld
	}) do
		for flag in values(t) do
			if flag.id and flag.id == id then
				return flag
			end
		end
	end

	if automap then
		lError("missing flag " .. id .. ", it will be registered using template flag")
	end

	local flag = table.copy(TEMPLATE_MAP_FLAG)

	flag.id = id

	table.insert(MapFlagsOld, flag)

	return flag
end

function onDestroyFlag(flag)
	if e_minimapFlagWindow and e_minimapFlagWindow.flag and e_minimapFlagWindow.flag == flag then
		e_minimapFlagWindow.flag = nil

		if e_minimapFlagWindow:isVisible() then
			e_minimapFlagWindow:hide()
		end
	end
end

function showFullMap(openOnGroundFloor)
	if not p_isFullMapView then
		toggleFullMap(openOnGroundFloor)
	else
		e_minimapWidget:setAlternativeWidgetsVisible(true)
	end
end

function isOnFlyTile(pos)
	pos = pos or g_localPlayer:getPosition()

	if not pos then
		return false
	end

	local tile = g_map.getTile(pos)

	if not tile then
		return false
	end

	local ground = tile:getGround()

	if not ground then
		return false
	end

	return table.find(FLY_TILES, ground:getId()) ~= nil
end

function getRegionGroundFloor()
	if modules.game_nightmare and modules.game_nightmare.isInNightmareWorld() then
		return REGION_GROUND_FLOOR.Nightmare
	elseif g_localPlayer.currentRegion == Regions.Johto then
		return REGION_GROUND_FLOOR.Johto
	else
		return REGION_GROUND_FLOOR.Kanto
	end
end

function getFlyFullMapFloor(playerPos)
	if not isOnFlyTile(playerPos) then
		return
	end

	local groundZ = getRegionGroundFloor()
	local floorsAboveGround = groundZ - playerPos.z

	if floorsAboveGround >= FLY_MIN_FLOORS_ABOVE_GROUND then
		return groundZ
	end
end

function toggleFullMap(openOnGroundFloor)
	if not p_isFullMapView then
		p_isFullMapView = true

		e_minimapWindow:disable()
		FullMap.show()

		if p_isTrackingMouse then
			e_guarderTrack:releaseAll()

			p_isTrackingMouse = false

			e_minimapWindow:unchange()
		end
	else
		p_isFullMapView = false

		e_minimapWindow:enable()
		FullMap.hide()
	end

	emit(g_game, "onToggleFullMap", p_isFullMapView)

	local zoom = p_oldZoom or 0
	local pos = p_oldPos or e_minimapWidget:getCameraPosition()
	local offset = p_oldOffset or e_minimapWidget:getCameraOffset()

	if p_isFullMapView and not isDZPos(pos) then
		if openOnGroundFloor then
			pos.z = getRegionGroundFloor()
		else
			local playerPos = g_localPlayer:getPosition()

			if playerPos then
				pos.z = playerPos.z

				local flyFloor = getFlyFullMapFloor(playerPos)

				if flyFloor then
					pos.z = flyFloor
				end
			end
		end
	end

	p_oldZoom = e_minimapWidget:getZoom()
	p_oldPos = e_minimapWidget:getCameraPosition()
	p_oldOffset = e_minimapWidget:getCameraOffset()

	e_minimapWidget:setZoom(zoom)
	e_minimapWidget:setCameraPosition(pos)
	e_minimapWidget:setCameraOffset(offset)

	if not p_isFullMapView then
		_resetCoordinates()
	end

	if p_oldPos.z == pos.z then
		e_minimapWidget:updateMarks(true)
	end

	updateBackgroundColor(pos.z)
end

function toggleMinimapButtonVisibility(id, visible)
	e_minimapButtons:child(id):setVisible(visible)
end

function updateBackgroundColor(z)
	if p_isFullMapView then
		e_minimapWidget:setColor("#000000bb")
	elseif z == 7 then
		e_minimapWidget:setColor("#1f007a")
	else
		e_minimapWidget:setColor("#000000")
	end
end

function updateHouseFlagsVisibility()
	if g_settings.getString("minimapHouseFlagsDisplay") ~= "default" then
		return
	end

	if g_account and g_game.isOnline() then
		local maxLevel = math.max(g_account:getMaxLevel(), g_localPlayer:getLevel())

		e_minimapWidget:setShowingIcon("house", maxLevel >= HOUSE_FLAG_MIN_LEVEL)
	end
end

function trackWindowMouse()
	if not p_isTrackingMouse then
		e_guarderTrack:connect(g_mouse, "onMouseMove", onWindowMouseMove)

		p_isTrackingMouse = true
	end
end

function setLegacy(legacy)
	_setupMinimapButtons("legacy", legacy)
	e_minimapWindow:setCustomState("legacy", legacy)

	local heightDiff = math.round(dpunittopixels("36sp")) - e_minimapWindow:getBaseHeight()

	e_minimapWindow:setContentMinimumHeight(dpunittopixels(legacy and "60sp" or "115sp") + heightDiff)
end

function isDZPos(pos)
	return pos.x > DZ_OFFSET_X
end

function getMinimapWidget()
	return e_minimapWidget
end

function getMinimapWindow()
	return e_minimapWindow
end

function isFullMapView()
	return p_isFullMapView
end

function addMultifloorAlternativeWidget(widget, pos, maxZoom, minZoom, clearOnGameEnd, tag)
	local arrowPanel = e_styler:createWidget("MinimapWidgetArrowPanel", widget)

	e_minimapWidget:addAlternativeWidget(widget, pos, maxZoom, minZoom, clearOnGameEnd, tag, true)
	connect(widget, "onMinimapWidgetFloorChange", updateWidgetArrow)

	local cameraPos = e_minimapWidget:getCameraPosition()

	updateWidgetArrow(widget, cameraPos.z)
end

function updateWidgetArrow(widget, floor)
	local pos = widget.sourcePos
	local floorDistance = pos.z - floor
	local arrowPanel = widget:rchild("arrowPanel")

	if floorDistance == 0 then
		arrowPanel:check()
	else
		arrowPanel:uncheck()
		arrowPanel:setChanged(floorDistance > 0)
	end
end

function onClickReset()
	e_minimapWidget:reset(true, true)
	_unlockCameraUpdate()
end

function onClickFloorUp()
	e_minimapWidget:floorUp(1)
	_lockCameraUpdate()
end

function onClickFloorDown()
	e_minimapWidget:floorDown(1)
	_lockCameraUpdate()
end

function onClickZoomIn()
	e_minimapWidget:zoomIn()
	_lockCameraUpdate()
end

function onClickZoomOut()
	e_minimapWidget:zoomOut()
	_lockCameraUpdate()
end

function onClickLock()
	e_minimapWindow:toggleLock()
end

function onWindowMouseMove(mousePos)
	local isWindowHovered = e_minimapWindow:isEnabled() and e_minimapWindow:recursiveGetChildByPos(mousePos, true) ~= nil or e_fullMapWindow:isVisible() and e_fullMapWindow:recursiveGetChildByPos(mousePos, true) ~= nil

	if not isWindowHovered then
		e_guarderTrack:releaseAll()

		p_isTrackingMouse = false

		_resetCoordinates()
	else
		local pos = e_minimapWidget:getTilePosition(mousePos)

		if not pos or pos.x == 65535 then
			_resetCoordinates()
		else
			_setCoordinates(pos)
		end
	end

	e_minimapWindow:setChanged(isWindowHovered)
	e_mapCoordinates:setChanged(isWindowHovered)
end

function onHouseFlagsDisplayChange(v)
	if v ~= "default" then
		e_minimapWidget:setShowingIcon("house", v ~= "disabled" and true or false)

		return
	end

	e_guarder:addEvent(updateHouseFlagsVisibility)
end

function onLevelChange(localPlayer, level, levelPercent, oldLevel)
	if oldLevel < HOUSE_FLAG_MIN_LEVEL and level >= HOUSE_FLAG_MIN_LEVEL then
		updateHouseFlagsVisibility()
	end
end

function _lockCameraUpdate()
	p_cameraUpdateLocked = true

	local creature

	if g_game.isOnline() then
		creature = e_minimapWidget:getFollowingCreature()

		e_minimapWidget:setFollowingCreature(nil)
	end

	e_guarder:rescheduleEvent("unlock-camera-update", function()
		if p_cameraUnlockReset then
			p_cameraUnlockReset = nil

			if g_game.isOnline() then
				e_minimapWidget:setFollowingCreature(creature)
				e_minimapWidget:reset(true)
			end
		end

		p_cameraUpdateLocked = nil
	end, CAMERA_UPDATE_LOCK_TIME)
end

function _unlockCameraUpdate()
	e_guarder:release("unlock-camera-update")

	p_cameraUpdateLocked = nil
end

function _setCoordinates(pos)
	e_mapCoordinates:setText(string.format("(%d, %d, %d)", pos.x, pos.y, pos.z))
end

function _resetCoordinates()
	local pos = p_lastKnowPos or g_localPlayer:getPosition()

	if not pos then
		e_mapCoordinates:setText("")

		return
	end

	_setCoordinates(pos)
end

function _setupMinimapButtons(state, on)
	e_mapCoordinates:setCustomState(state, on)
	e_minimapButtons:setCustomState(state, on)

	for child in ivalues(e_minimapButtons:getChildren()) do
		if child:hasCustomState(state) == on then
			return
		end

		local wasFullMap, wasLegacy = child:hasCustomState("isFullMap"), child:hasCustomState("legacy")
		local hadAnyState = wasFullMap or wasLegacy
		local hadBothStates = wasFullMap and wasLegacy

		if child.hasAnchorsChange and (on and not hadAnyState or not on and not hadBothStates) then
			child:breakAnchors()
		end

		child:setCustomState(state, on)
	end
end

function _onChangeIcon(self, focused)
	if not focused then
		return
	end

	local iconInfo = p_flagsInfo[focused:getId():sub(6)]

	if iconInfo and iconInfo.defaultColor then
		local color = focused.lastColor or iconInfo.customColor or iconInfo.defaultColor

		e_colorsPanel:focusChild(e_colorsPanel:child("color-" .. color))
		e_colorsPanel:enable()
	else
		e_colorsPanel:focusChild(e_colorsPanel:child("color-white"))
		e_colorsPanel:disable()
	end
end

function _onChangeIconColor(self, focused)
	if not focused or focused:getBackgroundColor().a == 0 then
		return
	end

	local focusedIcon = e_flagsPanel:getFocusedChild()

	focusedIcon:setIconColor(focused:getBackgroundColor())

	focusedIcon.lastColor = focused.colorId
end

function onReceiveWorldTime(currentWorldTime, nextUpdateInterval, worldTimeIncreasePerUpdate, worldTimeUpdateInterval)
	_updateVisualWorldTime(currentWorldTime)

	local function updateWorldTime()
		currentWorldTime = currentWorldTime + worldTimeIncreasePerUpdate

		if currentWorldTime > 1440 then
			currentWorldTime = currentWorldTime % 1440
		end

		_updateVisualWorldTime(currentWorldTime)
	end

	e_guarderEvents:rescheduleEvent("update-world-time", function()
		updateWorldTime()
		e_guarderEvents:recycleEvent("world-time-event", function()
			updateWorldTime()
		end, worldTimeUpdateInterval * 1000)
	end, nextUpdateInterval * 1000)
end

function _updateVisualWorldTime(worldTime)
	local time, suffix = _formatTime(worldTime)

	e_minimapWorldTime:setText(time)
	e_minimapWorldTimeSuffix:setText(suffix)

	local iconWidget = e_minimapTimeWidget:child("icon")

	for _, timeConfig in ipairs(GameTimeClockIcons) do
		if worldTime > timeConfig.from and worldTime <= timeConfig.to then
			iconWidget:setIconSource(timeConfig.icon)
			iconWidget:setIconColor(timeConfig.color or "")

			break
		end
	end
end

function _formatTime(minutes)
	local hours = math.floor(minutes / 60)
	local minutes = math.floor(minutes % 60)
	local suffix = "AM"

	if hours >= 12 then
		suffix = "PM"

		if hours > 12 then
			hours = hours % 12
		end
	end

	if hours == 0 then
		hours = 12
	end

	return string.format("%02d:%02d", hours, minutes), suffix
end
