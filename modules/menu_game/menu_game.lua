-- chunkname: @/assets/modules/menu_game/menu_game.klua

local LOGIN_CONNECTION_CHECK_DELAY = 35000
local LOGIN_SHOW_CANCEL_DELAY = 5000
local MAX_LOGIN_TRIES = 5
local p_loginTries = 1
local p_interfaceVisible = true
local p_loggedOutByUser = false
local p_autoReconnecting = false
local p_fastAutoReconnect = false
local p_waitListMessage
local p_justEnteredWaitList = false
local p_legacyInterface = false
local p_opacityWidgets = {
	{},
	{},
	{}
}
local p_interfaceOpacity = {
	1,
	1,
	1
}
local p_floatingNumbersOpacity = 1
local p_floatingTextsOpacity = 1
local p_staticTextsOpacity = 1
local p_interfacePhantom = false
local p_checkMouseOverWidgets, p_lastLoginTime
local p_mdiChildren = {}
local p_fillLeft, p_fillRight, s_currentSkin, p_skinsButton

function init()
	e_styler = g_styler:fork("menu_game")

	e_styler:import("skins")

	_G.g_gameRootPanel = e_styler:createWidget("MenuGame", g_rootWidget)
	_G.g_gameMapPanel = g_gameRootPanel:rchild("gameMapPanel")

	g_map.setLightFadeDuration(ThingCategory.Item, 200)
	g_map.setLightFadeDuration(ThingCategory.Creature, 200)
	g_map.setLightFadeDuration(ThingCategory.Effect, 200)
	g_map.setLightFadeDuration(ThingCategory.Missile, 200)
	g_game.setPingDelay(1000)

	e_skinsWindow = e_styler:createWidget("SkinsWindow", g_rootWidget)
	e_guarderEvents = guarder.new()
	e_moduleGuard = guarder.new(e_guarderEvents, g_gameRootPanel, e_skinsWindow)

	e_moduleGuard:connect(g_game, "onLoginError", _onGameLoginError)
	e_moduleGuard:connect(g_game, "onUpdateNeeded", _onGameUpdateNeeded)
	e_moduleGuard:connect(g_game, "onConnectionError", _onGameConnectionError)
	e_moduleGuard:connect(g_game, "onGameStart", _onGameStart)
	e_moduleGuard:connect(g_game, "onMapKnown", _onMapKnown)
	e_moduleGuard:connect(g_game, "onLoginWait", _onGameLoginWait)
	e_moduleGuard:connect(g_game, "onGameEnd", _onGameEnd)
	e_moduleGuard:connect(g_game, "onConnectionFailing", _onConnectionFailing)
	e_moduleGuard:connect(g_game, "onProtocolGameParseError", _onProtocolGameParseError)
	e_moduleGuard:connect(g_map, "onChangeAwareRange", _onMapChangeAwareRange)
	e_moduleGuard:connect(g_app, "onClose", _onClose)
	e_moduleGuard:connect(g_settings, "onToggleShowFps", _onToggleShowFps)
	e_guarder:connect(g_game, "onFlashbang", onFlashbang)
	e_guarder:connect(g_game, "onGameImageOverlay", onGameImageOverlay)

	e_leftPanel = g_gameRootPanel:getChildById("gameLeftPanel")
	e_rightPanel = g_gameRootPanel:getChildById("gameRightPanel")
	e_bottomPanel = g_gameRootPanel:getChildById("gameBottomPanel")
	e_splitter = g_gameRootPanel:getChildById("splitter")
	p_fillLeft = g_gameRootPanel:getChildById("fillLeft")
	p_fillRight = g_gameRootPanel:getChildById("fillRight")

	g_gameRootPanel:setAutoRepeatDelay(250)
	connect(g_gameRootPanel, "onKeyText", function(self, keyText)
		if modules.game_console and modules.game_console.isAlwaysActive() then
			modules.game_console.setActive(true)
			modules.game_console.addTextEditText(keyText)
		end
	end)

	local function registerCb(self, child)
		local childId = child:getId()

		e_moduleGuard:release("register-widget-" .. childId)
		e_moduleGuard:release("reset-widget-opacity-" .. childId)

		if child.opacityGroup or child:getClassName() == "UIMDIWindow" then
			_registerWidget(child)
		else
			e_moduleGuard:readdEvent("register-widget-" .. childId, function()
				_registerWidget(child)
			end)
		end
	end

	local function unregisterCb(self, child)
		local childId = child:getId()

		e_moduleGuard:release("register-widget-" .. childId)

		if _unregisterWidget(child) then
			e_moduleGuard:readdEvent("reset-widget-opacity-" .. childId, function()
				_resetWidgetIdleOpacity(child)
			end)
		end
	end

	local function onSidePanelsChildAddCb(...)
		registerCb(...)
		_onSidePanelsChildAdd(...)
	end

	connect(g_gameRootPanel, "onChildAdd", registerCb)
	connect(g_gameRootPanel, "onChildRemove", unregisterCb)
	connect(g_gameMapPanel, "onChildAdd", registerCb)
	connect(g_gameMapPanel, "onChildRemove", unregisterCb)
	connect(e_leftPanel, "onChildAdd", onSidePanelsChildAddCb)
	connect(e_leftPanel, "onChildRemove", unregisterCb)
	connect(e_rightPanel, "onChildAdd", onSidePanelsChildAddCb)
	connect(e_rightPanel, "onChildRemove", unregisterCb)

	for child in ivalues(g_gameRootPanel:getChildren()) do
		registerCb(g_gameRootPanel, child)
	end

	for child in ivalues(g_gameMapPanel:getChildren()) do
		registerCb(g_gameMapPanel, child)
	end

	local skinsPanel = e_skinsWindow:rchild("skinsPanel")

	for skin in ivalues(e_skins) do
		local skinWidget = e_styler:createWidget("SkinWidget", skinsPanel, skin.path)

		skinWidget:setText(skin.name)

		if skin.path ~= "none" and g_resources.guessFileExists("/assets/images/skins/" .. skin.path, "png") then
			connect(skinWidget, "onFirstDraw", function(self)
				skinWidget:setImageSource("/assets/images/skins/" .. skin.path)
			end)
		end
	end

	e_moduleGuard:connect(g_mouse, "onMouseMove", _scheduleMouseOverCheck)
	_setupDefaultFloorFadingOption()

	p_legacyInterface = g_settings.getBoolean("legacyInterface")

	if not g_app.isMobile() then
		p_skinsButton = modules.menu_options.addFunctionButton(tr("Skins"), openSkinsWindow, e_skinsWindow)
	end

	modules.menu_options.registerOptions(tr("Screen"), tr("Game"), e_settingsGame)
	modules.menu_options.registerOptions(tr("General"), tr("Interface"), e_settingsInterface)

	p_bondedChange = true

	modules.menu_options.registerOptions(tr("Opacity"), tr("Interface"), e_settingsOpacity)

	p_bondedChange = nil

	if not g_app.isMobile() then
		e_minimapOpacitySlider = modules.menu_options.getOptionWidget("minimapOpacity", true)
		e_sidePanelOpacitySlider = modules.menu_options.getOptionWidget("sidePanelOpacity", true)
	end

	if _G.reloginOnInit then
		g_states:pushState("menu_game")

		_G.reloginOnInit = nil
	end

	load()
end

function terminate()
	save()

	if g_states:isState("menu_game") then
		_G.reloginOnInit = true
	end

	modules.menu_options.unregisterOptions(tr("Screen"), tr("Game"), e_settingsGame)
	modules.menu_options.unregisterOptions(tr("General"), tr("Interface"), e_settingsInterface)
	modules.menu_options.unregisterOptions(tr("Opacity"), tr("Interface"), e_settingsOpacity)

	if not g_app.isMobile() then
		modules.menu_options.removeFunctionButton(tr("Skins"))
	end

	g_game.forceLogout()
	e_moduleGuard:destroy()

	_G.g_gameRootPanel = nil
	_G.g_gameMapPanel = nil
end

function enter(fromWaitList, avoidUpdateCheck)
	if fromWaitList then
		modules.menu_status.hide()
		modules.menu_navbar.hide()
		g_states:cancelNextStates()

		return
	end

	if isInWaitList() then
		modules.menu_navbar.show()
		modules.menu_background.show()
		modules.menu_background.displayLoadMessage(p_waitListMessage, false, function()
			leaveWaitList(true)
		end)
		modules.menu_status.hide()
	elseif not avoidUpdateCheck and modules.menu_updater then
		showLoginMessage()
		modules.menu_updater.checkUpdates(false, function()
			if g_states:isState("menu_game") then
				login(true)
			end
		end)
	else
		login()
	end
end

function leave()
	e_guarderEvents:releaseAll()
	g_gameRootPanel:off()
	g_gameRootPanel:hide()
	g_game.forceLogout()
	modules.menu_characters.removeLoginBlock("logging-in")

	if not p_autoReconnecting then
		modules.menu_background.hideMessage()
		modules.menu_status.hide()
	end

	if isInWaitList() then
		modules.menu_status.show(p_waitListMessage)
	end

	if p_autoReconnecting then
		p_autoReconnecting = false

		if p_fastAutoReconnect then
			p_fastAutoReconnect = false

			return 1
		else
			return 500
		end
	elseif p_loginTries > 1 then
		p_loginTries = 1
	end

	return 1
end

function onFlashbang(millis, fadeMillis, color)
	g_game.getMapPanel():showOverlayColor(color or "white", millis > 0 and millis / 1000 or millis, fadeMillis / 1000)
end

function onGameImageOverlay(imagePath, opacity)
	local rootPanel = g_game.getRootPanel()
	local gameImageOverlay = rootPanel:rchild("gameImageOverlay")

	gameImageOverlay:forwardTransitions()

	if not imagePath or imagePath == "" then
		local transition = gameImageOverlay:applyTransition("opacity", 1e-12, "500ms")

		transition:setFinishedCallback(function(self)
			gameImageOverlay:setVisible(false)
			gameImageOverlay:setImageSource("")
		end)
	else
		gameImageOverlay:setVisible(true)
		gameImageOverlay:setOpacity(1e-12)
		gameImageOverlay:applyTransition("opacity", opacity or 1, "500ms")

		if imagePath:starts("/assets/images/overlays/") then
			gameImageOverlay:setImageSource(imagePath)
		else
			gameImageOverlay:setImageSource(string.format("/assets/images/overlays/%s", imagePath))
		end
	end
end

function save()
	g_settings.set("game-interface-splitter-margin", e_splitter:getMarginBottom())
	g_settings.set("game-interface-skin", s_currentSkin)
end

function load()
	e_splitter:setMarginBottom(e_splitter:canUpdateMargin(g_settings.getInteger("game-interface-splitter-margin")))

	s_currentSkin = g_settings.getString("game-interface-skin")

	updateSkin()
end

function login(retry)
	enterGame(g_loginCharacter.world, g_loginCharacter.name, g_loginCharacter.world_host, g_loginCharacter.world_port, retry)
end

function relogin()
	p_autoReconnecting = true
	p_fastAutoReconnect = true

	emit(g_game, "onFastReconnect")
	g_game.forceLogout()
	g_states:pushState("menu_game", false, true)
end

function enterGame(world, name, host, port, retry)
	port = g_loginCharacter.customPort or port

	local encryptedGameserverIp = g_loginCharacter.customEncryptedGameserverIp or g_loginCharacter.encrypted_gameserver_ip

	if g_loginCharacter.customPort or g_loginCharacter.customEncryptedGameserverIp then
		g_game.setIsArenaServer(true)
	end

	if not retry then
		g_game.forceLogout()
		showLoginMessage()
	end

	e_guarderEvents:rescheduleEvent("check-login-connection", checkLoginConnection, LOGIN_CONNECTION_CHECK_DELAY)

	p_lastLoginTime = os.time()

	if USE_SGP and not gameutil.isDevServer() then
		g_sgpProxies.setContextId("production")
		g_game.loginWorldSGP(g_account:getNumber(), g_account:getPassword(), world, 0, name, encryptedGameserverIp, SGP.PublicProxies, SGP.ProtectedGameConnections)
	else
		g_game.loginWorldLegacy(g_account:getNumber(), g_account:getPassword(), world, name, host, port)
	end
end

function checkLoginConnection()
	if g_game.isOnline() or g_game.isConnectionOk() or isInWaitList() then
		return
	end

	p_autoReconnecting = true

	g_states:resetState("menu_game", false, true)
	lDebugBlue("Login server didn't respond. Trying to reconnect...")
end

function showCancelButton()
	if isInWaitList() or not modules.menu_background.isShowingMessage() then
		return
	end

	local function cb()
		if g_states:getState() == "menu_game" then
			g_states:setState("menu_characters")
		end
	end

	modules.menu_background.toggleCancelButton(cb, tr("CANCEL"))
end

function showLoginMessage()
	g_gameRootPanel:off()
	g_gameRootPanel:hide()
	modules.menu_navbar.hide()
	modules.menu_background.show()
	modules.menu_background.displayLoadMessage(tr("Logging into world"))
	e_guarderEvents:rescheduleEvent("show-cancel-button", showCancelButton, LOGIN_SHOW_CANCEL_DELAY)
end

function leaveWaitList(cancel)
	e_moduleGuard:release("waitlist")
	e_moduleGuard:release("waitlist-cancel")
	modules.menu_navbar.setNavButtonEnabled("watch", true)
	modules.menu_status.hide()

	p_waitListMessage = nil
	p_justEnteredWaitList = false

	if cancel then
		g_states:setState("menu_characters")
	end
end

function isInWaitList()
	return p_waitListMessage ~= nil
end

function toggleDisplays()
	local opts = {
		{
			true,
			true,
			true,
			true
		},
		{
			true,
			true,
			true,
			false
		},
		{
			true,
			true,
			false,
			false
		},
		{
			true,
			false,
			false,
			false
		},
		{
			false,
			false,
			false,
			false
		}
	}
	local now = {
		g_settings.getBoolean("showHealthBars", true),
		g_settings.getBoolean("showCreatureNames", true),
		g_settings.getBoolean("adjustNameBar", true),
		g_settings.getBoolean("showPlayerSkull", true)
	}
	local nextOpt = opts[1]

	for i, opt in ipairs(opts) do
		if table.compare(opt, now) then
			if i + 1 <= #opts then
				nextOpt = opts[i + 1]
			end

			break
		end
	end

	g_settings.set("showHealthBars", nextOpt[1])
	g_settings.set("showCreatureNames", nextOpt[2])
	g_settings.set("adjustNameBar", nextOpt[3])
	g_settings.set("showPlayerSkull", nextOpt[4])
end

function updateSidePanelsAnchors(showFps)
	if g_settings.getBoolean("pokemon-legacy", false) then
		e_leftPanel:addAnchor(AnchorEdge.Top, "parent", AnchorEdge.Top)
		e_leftPanel:addAnchor(AnchorEdge.Bottom, "parent", AnchorEdge.Bottom)
		e_rightPanel:addAnchor(AnchorEdge.Top, "parent", AnchorEdge.Top)
		e_rightPanel:addAnchor(AnchorEdge.Bottom, "parent", AnchorEdge.Bottom)
		e_rightPanel:setMarginTop(0)
	else
		local flipped, lowered = modules.game_pokemon.isFlipped(), modules.game_pokemon.isLowered()

		if flipped then
			e_leftPanel:addAnchor(AnchorEdge.Top, "parent", AnchorEdge.Top)
			e_leftPanel:addAnchor(AnchorEdge.Bottom, "parent", AnchorEdge.Bottom)
			e_rightPanel:addAnchor(AnchorEdge.Top, lowered and "parent" or "pokemonTeamPanel", lowered and AnchorEdge.Top or AnchorEdge.Bottom)
			e_rightPanel:addAnchor(AnchorEdge.Bottom, lowered and "pokemonTeamPanel" or "parent", lowered and AnchorEdge.Top or AnchorEdge.Bottom)
			e_rightPanel:setMarginTop(lowered and 0 or 1)
		else
			e_leftPanel:addAnchor(AnchorEdge.Top, lowered and "parent" or "pokemonTeamPanel", lowered and AnchorEdge.Top or AnchorEdge.Bottom)
			e_leftPanel:addAnchor(AnchorEdge.Bottom, lowered and "pokemonTeamPanel" or "parent", lowered and AnchorEdge.Top or AnchorEdge.Bottom)
			e_rightPanel:addAnchor(AnchorEdge.Top, "parent", AnchorEdge.Top)
			e_rightPanel:addAnchor(AnchorEdge.Bottom, "parent", AnchorEdge.Bottom)
			e_rightPanel:setMarginTop(0)
		end
	end

	_onToggleShowFps(showFps)
end

function _setupDefaultFloorFadingOption()
	local settingsFadingSpeed = g_settings.getInteger("floorFadingSpeed", #FloorFadingSpeed + 1)

	if not settingsFadingSpeed or not FloorFadingSpeed[settingsFadingSpeed] then
		local lowMemory = g_platform.getTotalSystemMemory() <= 3221225472

		g_settings.set("floorFadingSpeed", lowMemory and FloorFadingSpeedByName.Disabled or FloorFadingSpeedByName.Default)
	end
end

function _onToggleShowFps(show)
	local margin = "25sp"

	if modules.game_pokemon and not g_settings.getBoolean("pokemon-legacy", false) and modules.game_pokemon.isTopLeft() then
		margin = 1
	elseif not show then
		margin = 0
	end

	e_leftPanel:setMarginTop(margin)
end

function _scheduleMouseOverCheck(pos)
	if not p_checkMouseOverWidgets or not g_game.isOnline() then
		return
	end

	e_moduleGuard:rescheduleEvent("check-mouse-over-widgets", function()
		_checkMouseOverWidgets(pos or g_mouse.getCursorPosition())
	end, 10)
end

function _registerWidget(child)
	local className = child:getClassName()

	if className ~= "UIMDIWindow" and not child.opacityGroup or _isWidgetRegistered(child) then
		return
	end

	if className == "UIMDIWindow" then
		table.insert(p_mdiChildren, child)
	end

	table.insert(p_opacityWidgets[_getWidgetGroup(child)], child)

	if not child:hasCustomStateRegistered("idle") then
		child:registerCustomState("idle", false)
	end

	local idle = p_interfacePhantom or not child:containsPoint(g_mouse.getCursorPosition())

	child:setCustomState("idle", idle)
	_onWidgetCustomStateChange(child, "idle", idle, p_interfacePhantom)
	_scheduleMouseOverCheck()
	connect(child, "onCustomStateChange", _onWidgetCustomStateChange)
	connect(child, "onVisibilityChange", _onWidgetVisibilityChange)
end

function _unregisterWidget(child)
	local t, index = _isWidgetRegistered(child)

	if not index then
		return false
	end

	table.remove(t, index)

	if child:getClassName() == "UIMDIWindow" then
		index = table.find(p_mdiChildren, child)

		if index then
			table.remove(p_mdiChildren, index)
		end
	end

	disconnect(child, "onCustomStateChange", _onWidgetCustomStateChange)
	disconnect(child, "onVisibilityChange", _onWidgetVisibilityChange)

	return true
end

function _setWidgetIdleOpacity(widget, opacity)
	if widget.bondedOpacityWidget then
		widget.idleOpacity = opacity
		opacity = math.max(opacity, widget.bondedOpacityWidget.idleOpacity or 1)

		widget.bondedOpacityWidget:setOpacity(opacity)
	end

	widget:setOpacity(opacity)
end

function _resetWidgetIdleOpacity(widget)
	widget:cancelTransitions(10)
	_setWidgetIdleOpacity(widget, 1)
end

function _onWidgetCustomStateChange(self, stateName, on, param)
	if stateName == "idle" then
		local ignoreIdle = param

		_updateWidgetOpacity(self, on, nil, ignoreIdle)
	end
end

function _onWidgetVisibilityChange(self, visible)
	if visible then
		local group = _getWidgetGroup(self)

		e_guarderEvents:readdEvent("update-widgets-opacity-" .. group, function()
			_checkMouseOverWidgets(g_mouse.getCursorPosition())
			_updateWidgetsOpacity(group)
		end)
	end
end

function _onClose()
	if g_game.isOnline() then
		tryLogout(true)

		return true
	else
		return false
	end
end

function _onGameStart()
	e_guarderEvents:releaseAll()
	g_sounds.stopMusic(1000)

	if isInWaitList() then
		leaveWaitList()
	end

	if not g_states:isState("menu_game") then
		g_states:pushState("menu_game", true)
	end

	if g_loginCharacter.customPort or g_loginCharacter.customEncryptedGameserverIp then
		g_game.setIsArenaServer(true)
	end

	p_loginTries = 1
	p_loggedOutByUser = false

	modules.menu_status.hide()
	modules.menu_navbar.hide()
	g_gameMapPanel:followCreature(g_localPlayer)
	g_gameRootPanel:addChild(e_skinsWindow)
	_scheduleMouseOverCheck()
	e_moduleGuard:addEvent(function()
		if g_game.isGM() then
			g_gameMapPanel:setMaxZoomOut(513)
			g_gameMapPanel:setLimitVisibleRange(false)
		else
			local awareRange = g_map.getAwareRange()

			g_gameMapPanel:setMaxZoomOut(awareRange.bottom + awareRange.top + 1 - 3)
			g_gameMapPanel:setLimitVisibleRange(true)
		end
	end)
	e_guarderEvents:recycleEvent("check-stats", checkStatsModule, 60000, true)
end

function _onMapKnown()
	if g_game.isWatching() then
		return
	end

	modules.menu_background.hideMessage()
	modules.menu_background.hide()
	g_gameRootPanel:on()
	g_gameRootPanel:show()
	g_gameRootPanel:enable()
	modules.menu_characters.removeLoginBlock("logging-in")
end

function _leaveGame()
	if g_app.isStopping() then
		return
	end

	if g_app.hasStartupOption("-game-auto-relogin") and not p_loggedOutByUser then
		g_states:resetState("menu_game", false, true)
	else
		g_states:setState("menu_characters")
	end
end

function _onGameEnd(cleanDisconnect)
	g_game.resetWalkMode()
	g_gameMapPanel:shake(0, 0, 0, 0)
	g_rootWidget:addChild(e_skinsWindow)
	e_moduleGuard:release("check-connection")

	for child in ivalues(_getOpacityWidgets()) do
		child:setCustomState("idle", false)
	end

	onGameImageOverlay()
	_leaveGame()
end

function _onMapChangeAwareRange(awareRange)
	local mapPanel, rootPanel = g_game.getMapPanel(), g_game.getRootPanel()
	local width = awareRange.left + awareRange.right + 1
	local height = awareRange.top + awareRange.bottom + 1

	if not g_game.isGM() then
		mapPanel:setMaxZoomOut(height - 3)
	end

	mapPanel:setZoom(height - 3)
	mapPanel:setVisibleDimension({
		width = width - 3,
		height = height - 3
	})
	e_moduleGuard:addEvent(function()
		_onRootPanelGeometryChange(rootPanel)
	end)
end

function _onGameLoginWait(message, time)
	if g_game.isWatching() then
		return
	end

	if g_states:isState("menu_game") then
		modules.menu_navbar.show()
		modules.menu_navbar.setNavButtonEnabled("watch", false)
		modules.menu_background.displayLoadMessage(message, false, function()
			leaveWaitList(true)
		end)
	else
		modules.menu_status.show(message)
	end

	p_waitListMessage = message
	p_justEnteredWaitList = true

	e_moduleGuard:recycleEvent("waitlist", function()
		if g_game.isLogging() then
			return
		end

		if g_loginCharacter and not g_game.isOnline() then
			login(true)
		else
			leaveWaitList()
		end
	end, time * 1000)
	e_moduleGuard:rescheduleEvent("waitlist-cancel", function()
		leaveWaitList(true)
	end, 3 * time * 1000)
end

function _onGameLoginError(message)
	if g_game.isWatching() then
		return
	end

	leaveWaitList()
	modules.menu_background.hideMessage()
	modules.menu_background.displayOkBox("error", message, _leaveGame)
end

function _onGameConnectionError(message, code, clean)
	e_guarderEvents:release("check-login-connection")

	if g_game.isOnline() then
		return
	end

	if isInWaitList() then
		if code == SystemErrorCode.Eof and p_justEnteredWaitList then
			p_justEnteredWaitList = false
		else
			leaveWaitList()
		end
	end

	if not g_states:isState("menu_game") or g_game.isWatching() or code == SystemErrorCode.Eof then
		return
	end

	if g_app.hasStartupOption("-game-auto-relogin") or gameutil.isDevServer() then
		p_autoReconnecting = true

		g_states:resetState("menu_game", false, true)
		modules.menu_status.show(tr("Server might be offline. Trying to reconnect") .. "...")
	elseif p_loginTries < MAX_LOGIN_TRIES then
		p_autoReconnecting = true
		p_loginTries = p_loginTries + 1

		g_states:resetState("menu_game", false, true)
		lDebugBlue("Login failed. Trying to reconnect...")
	else
		modules.menu_background.hideMessage()
		modules.menu_background.displayOkBox("error", translateSystemError(code, message), _leaveGame)
	end
end

function _onGameUpdateNeeded(signature)
	e_guarderEvents:release("check-login-connection")

	if g_game.isWatching() then
		return
	end

	leaveWaitList()
	modules.menu_background.hideMessage()
	modules.menu_background.displayOkBox("error", tr("Update your client."), _leaveGame)
end

function tryLogout(quit)
	local function yesCb()
		if quit then
			g_app.quit()
		elseif g_game.isWatching() then
			modules.menu_gamewatch.logout()
		else
			if g_game.isConnectionOk() then
				g_game.safeLogout()
			else
				g_game.forceLogout()
			end

			p_loggedOutByUser = true
		end
	end

	local function noCb()
		return
	end

	if g_app.hasStartupOption("-game-fast-logout") then
		yesCb()

		return
	end

	local msg = tr("Are you sure you want to logout?")

	if g_game.isWatching() then
		if not quit then
			msg = tr("Are you sure you want to stop watching?")
		else
			msg = tr("Are you sure you want to close the game?")
		end
	elseif not g_game.isConnectionOk() then
		msg = tr("Your connection is failing, if you logout now your character will be still online. Are you sure you want to force logout?")
	elseif quit then
		msg = tr("If you close the game now your character might continue online. Are you sure you want to force logout?")
	end

	local messageBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", msg, yesCb, noCb)

	if g_app.isMobile() then
		local guarder = messageBox:createOrGetGuarder()

		local function _destroy()
			guarder:addEvent(function()
				if not messageBox:isDestroyed() then
					messageBox:destroy()
				end
			end)
		end

		guarder:connect(g_game, "onWatchEnd", _destroy)
		guarder:connect(messageBox, "onDestroy", function()
			disconnect(g_game, "onWatchEnd", _destroy)
		end)
		guarder:connect(messageBox.overlay, "onOnState", _destroy)

		return
	end

	messageBox.onFocusBlurGameMap = true

	local rootPanel = g_game.getRootPanel()

	if not rootPanel:isVisible() then
		rootPanel = g_rootWidget
	end

	rootPanel:addChild(messageBox)
	messageBox:centerIn("parent")
	messageBox:recursiveFocus()
	messageBox:raise()
	messageBox:setDestroyOnLoseFocus(true)
end

function openSkinsWindow()
	local skinsPanel = e_skinsWindow:rchild("skinsPanel")
	local selectedSkin = skinsPanel:child(s_currentSkin)

	if selectedSkin and not selectedSkin:isFocused() then
		selectedSkin:focus()
	end

	e_skinsWindow:raiseActivate()
end

function confirmSkin()
	local newSkin = e_skinsWindow:rchild("skinsPanel"):getFocusedChild()

	if not newSkin then
		return
	end

	s_currentSkin = newSkin:getId()

	updateSkin()
	e_skinsWindow:hide()
end

function updateSkin(skin)
	skin = skin or s_currentSkin

	if skin == "none" then
		p_fillLeft:setIconSource("")
		p_fillRight:setIconSource("")

		return
	end

	local path = "/assets/images/skins/" .. skin

	if not g_resources.guessFileExists(path, "png") then
		return
	end

	p_fillLeft:setIconSource(path)
	p_fillRight:setIconSource(path)
end

function toggleInterfaceVisibility()
	local fpsWindow = g_rootWidget:rchild("fpsWindow")

	if not p_interfaceVisible then
		g_gameMapPanel:lower()
		g_gameMapPanel:setDrawNames(g_settings.getBoolean("showCreatureNames"))
		g_gameMapPanel:setDrawCustomLabel(DrawLabels.SubName, g_settings.getBoolean("showCreatureNames"))
		g_gameMapPanel:setDrawHealthBars(g_settings.getBoolean("showHealthBars"))
		g_gameMapPanel:setDrawTexts(g_settings.getBoolean("displayTextMessages"))
		g_gameWatchMapPanel:lower()
		g_gameWatchMapPanel:setDrawNames(g_settings.getBoolean("showCreatureNames"))
		g_gameWatchMapPanel:setDrawCustomLabel(DrawLabels.SubName, g_settings.getBoolean("showCreatureNames"))
		g_gameWatchMapPanel:setDrawHealthBars(g_settings.getBoolean("showHealthBars"))
		g_gameWatchMapPanel:setDrawTexts(g_settings.getBoolean("displayTextMessages"))

		if g_settings.getBoolean("showFps") then
			fpsWindow:raise()
			fpsWindow:show()
		end
	else
		g_gameMapPanel:raise()
		g_gameMapPanel:setDrawNames(false)
		g_gameMapPanel:setDrawCustomLabel(DrawLabels.SubName, false)
		g_gameMapPanel:setDrawHealthBars(false)
		g_gameMapPanel:setDrawTexts(false)
		g_gameWatchMapPanel:raise()
		g_gameWatchMapPanel:setDrawNames(false)
		g_gameWatchMapPanel:setDrawCustomLabel(DrawLabels.SubName, false)
		g_gameWatchMapPanel:setDrawHealthBars(false)
		g_gameWatchMapPanel:setDrawTexts(false)
		fpsWindow:hide()
	end

	p_interfaceVisible = not p_interfaceVisible
end

function toggleInterfacePhantom()
	p_checkMouseOverWidgets = true
	p_interfacePhantom = not p_interfacePhantom

	e_leftPanel:setPhantomChildren(p_interfacePhantom)
	e_leftPanel:setPropagateMouseEvent(not p_interfacePhantom)
	e_rightPanel:setPhantomChildren(p_interfacePhantom)
	e_rightPanel:setPropagateMouseEvent(not p_interfacePhantom)
	_onSidePanelsOpacityChange(nil, true)
	_onMinimapOpacityChange(nil, true)
	_checkMouseOverWidgets(g_mouse.getCursorPosition())
	emit(g_game, "onToggleInterfacePhantom", p_interfacePhantom)
end

function toggleLegacyInterface()
	g_settings.set("legacyInterface", not g_settings.getBoolean("legacyInterface"))

	return true
end

function isInterfaceVisible()
	return p_interfaceVisible
end

function isLegacyInterface()
	return p_legacyInterface
end

function _onRootPanelGeometryChange(self)
	if p_legacyInterface and not g_game.isWatching() then
		return
	end

	local mapPanel = g_game.getMapPanel()
	local visibleDimension = mapPanel:getVisibleDimension()
	local desiredWidth = self:getHeight() * mapPanel:getAspectRatio()
	local tileWidth = desiredWidth / visibleDimension.width
	local mapPanelX = (self:getWidth() - desiredWidth) / 2

	if s_keepAllTilesVisible and mapPanelX < 0 and math.abs(mapPanelX) > 0.5 * tileWidth then
		mapPanel:setWidth(self:getWidth())
		mapPanel:setHeight(self:getWidth() / mapPanel:getAspectRatio())
	else
		mapPanel:setHeight(self:getHeight())
		mapPanel:setWidth(self:getHeight() * mapPanel:getAspectRatio())
	end
end

function _onRootPanelChildFocusChange(self)
	local mapPanel = self:child("gameMapPanel")

	if mapPanel then
		local focusedChild = self:getFocusedChild()
		local blur = not g_settings.getBoolean("blurGameMap") or not focusedChild or not focusedChild.onFocusBlurGameMap or p_legacyInterface

		mapPanel:setOn(blur)
	end
end

function _onConnectionFailing(warn, timeElapsed)
	if warn then
		e_moduleGuard:rescheduleEvent("check-connection", function()
			if g_game.isOnline() and not g_game.isConnectionOk() then
				g_game.forceLogout()
			end
		end, math.max(1000, 30000 - timeElapsed))
	else
		e_moduleGuard:release("check-connection")
	end

	local rootPanel = g_game.getRootPanel()
	local redScreen = rootPanel:rchild("connectionRedScreen")

	redScreen:setVisible(not g_game.isDead() and warn)
end

function _onProtocolGameParseError(what)
	modules.menu_updater.resetUpdatersTries()

	if gameutil.isDevServer() or p_lastLoginTime and os.time() >= p_lastLoginTime + 10 then
		return
	end

	if g_map.isMapKnown() then
		g_game.displayErrorBox(tr("Could not parse game information: \n%s\nPlease update your client.", what), true)
	else
		g_game.forceLogout()
		g_game.displayErrorBox(tr("Could not parse game map information. Please update your client."), false, function()
			modules.menu_updater.checkUpdates()
		end)
	end
end

function _onLegacyInterfaceChange(legacy)
	p_legacyInterface = legacy

	if legacy then
		g_gameMapPanel:setMapStretch(false)
		g_gameMapPanel:breakAnchors()
		g_gameMapPanel:addAnchor(AnchorEdge.Top, "parent", AnchorEdge.Top)
		g_gameMapPanel:addAnchor(AnchorEdge.Bottom, "gameBottomPanel", AnchorEdge.Top)
		g_gameMapPanel:addAnchor(AnchorEdge.Left, "gameLeftPanel", AnchorEdge.Right)
		g_gameMapPanel:addAnchor(AnchorEdge.Right, "gameRightPanel", AnchorEdge.Left)
		g_gameMapPanel:setPaddingRight(1)
		g_gameMapPanel:setPaddingLeft(1)
		g_gameMapPanel:setImageSource("/assets/images_ui/gamemappanel")
		e_bottomPanel:show()
		e_splitter:show()

		if p_skinsButton then
			p_skinsButton:show()
		end
	else
		g_gameMapPanel:setMapStretch(true)
		g_gameMapPanel:breakAnchors()
		g_gameMapPanel:addAnchor(AnchorEdge.VerticalCenter, "parent", AnchorEdge.VerticalCenter)
		g_gameMapPanel:addAnchor(AnchorEdge.HorizontalCenter, "parent", AnchorEdge.HorizontalCenter)
		g_gameMapPanel:setPaddingRight(0)
		g_gameMapPanel:setPaddingLeft(0)
		g_gameMapPanel:setImageSource("")
		e_bottomPanel:hide()
		e_splitter:hide()
		e_skinsWindow:hide()

		if p_skinsButton then
			p_skinsButton:hide()
		end

		_onRootPanelGeometryChange(g_gameRootPanel)
	end

	p_fillLeft:setOn(legacy)
	p_fillRight:setOn(legacy)
	emit(g_game, "onLegacyInterfaceChange", legacy)
end

function _onFloorFadingSpeedChange(speed)
	if g_settings.getBoolean("enableLight") then
		return
	end

	speed = tonumber(speed)

	if not speed or not FloorFadingSpeed[speed] then
		return
	end

	g_gameMapPanel:setFloorFadeDuration(FloorFadingSpeed[speed])
	g_gameWatchMapPanel:setFloorFadeDuration(FloorFadingSpeed[speed])
end

function _onAnimatedTextAppear(animatedText)
	local text = animatedText:getText():gsub(" STK", "")
	local isNumber = false

	if tonumber(text) then
		local color = animatedText:getColor()

		if color.r ~= 255 or color.g ~= 255 or color.b ~= 255 then
			isNumber = true
		end
	end

	local settingsOpacity = isNumber and p_floatingNumbersOpacity or p_floatingTextsOpacity

	animatedText:setOpacity(math.clamp(settingsOpacity, 0, 1))
end

function _onStaticTextAppear(staticText)
	if _.contains(OpacityStaticTextModes, staticText:getMessageMode()) then
		staticText:setOpacity(math.clamp(p_staticTextsOpacity, 0, 1))
	end
end

function _onFloatingOpacityChange(opacity)
	if p_floatingTextsOpacity >= 1 and p_floatingNumbersOpacity >= 1 then
		e_moduleGuard:release("animated-text-appear-cb")
	elseif not e_moduleGuard:isAcquired("animated-text-appear-cb") then
		connect(g_map, "onAnimatedTextAppear", _onAnimatedTextAppear)
		e_moduleGuard:reacquire("animated-text-appear-cb", function()
			disconnect(g_map, "onAnimatedTextAppear", _onAnimatedTextAppear)
		end)
	end
end

function _onFloatingNumbersOpacityChange(opacity)
	p_floatingNumbersOpacity = opacity

	_onFloatingOpacityChange(opacity)
end

function _onFloatingTextsOpacityChange(opacity)
	p_floatingTextsOpacity = opacity

	_onFloatingOpacityChange(opacity)
end

function _onStaticTextsOpacityChange(opacity)
	p_staticTextsOpacity = opacity

	if opacity >= 1 then
		e_moduleGuard:release("static-text-appear-cb")
	elseif not e_moduleGuard:isAcquired("static-text-appear-cb") then
		connect(g_map, "onStaticTextAppear", _onStaticTextAppear)
		e_moduleGuard:reacquire("static-text-appear-cb", function()
			disconnect(g_map, "onStaticTextAppear", _onStaticTextAppear)
		end)
	end
end

function _onGeneralOpacityChange(opacity, ignoreIdle)
	if not p_checkMouseOverWidgets and opacity and opacity < 1 then
		p_checkMouseOverWidgets = true

		_checkMouseOverWidgets(g_mouse.getCursorPosition())
	end

	if opacity then
		_setGroupOpacity(OpacityGroup.General, opacity)
	end

	_onGroupOpacityChange(OpacityGroup.General, ignoreIdle)

	if not p_bondedChange and _getGroupOpacity(OpacityGroup.General) == 1 and _getGroupOpacity(OpacityGroup.SidePanels) == 1 and g_settings.get("sidePanelOpacity-unbonded") then
		g_settings.remove("sidePanelOpacity-unbonded")
	elseif opacity and not g_settings.get("sidePanelOpacity-unbonded") then
		e_guarder:addEvent(function()
			p_bondedChange = true

			e_sidePanelOpacitySlider:setValue(opacity * 100)

			p_bondedChange = nil
		end)
	end
end

function _onMinimapOpacityChange(opacity, ignoreIdle)
	if not p_checkMouseOverWidgets and opacity and opacity < 1 then
		p_checkMouseOverWidgets = true

		_checkMouseOverWidgets(g_mouse.getCursorPosition())
	end

	if opacity then
		_setGroupOpacity(OpacityGroup.Minimap, opacity)
	end

	if not p_bondedChange and opacity and opacity < 1 then
		g_settings.set("minimapOpacity-unbonded", true)
	end

	_onGroupOpacityChange(OpacityGroup.Minimap, ignoreIdle)

	if not p_bondedChange and _getGroupOpacity(OpacityGroup.SidePanels) == 1 and _getGroupOpacity(OpacityGroup.Minimap) == 1 and g_settings.get("minimapOpacity-unbonded") then
		g_settings.remove("minimapOpacity-unbonded")
	end
end

function _onSidePanelsOpacityChange(opacity, ignoreIdle)
	if not p_checkMouseOverWidgets and opacity and opacity < 1 then
		p_checkMouseOverWidgets = true

		_checkMouseOverWidgets(g_mouse.getCursorPosition())
	end

	if opacity then
		_setGroupOpacity(OpacityGroup.SidePanels, opacity)
	end

	if not p_bondedChange and opacity and opacity < 1 then
		g_settings.set("sidePanelOpacity-unbonded", true)
	end

	_onGroupOpacityChange(OpacityGroup.SidePanels, ignoreIdle)

	if not p_bondedChange and _getGroupOpacity(OpacityGroup.General) == 1 and _getGroupOpacity(OpacityGroup.SidePanels) == 1 and g_settings.get("sidePanelOpacity-unbonded") then
		g_settings.remove("sidePanelOpacity-unbonded")
	end

	if not p_bondedChange and _getGroupOpacity(OpacityGroup.SidePanels) == 1 and _getGroupOpacity(OpacityGroup.Minimap) == 1 and g_settings.get("minimapOpacity-unbonded") then
		g_settings.remove("minimapOpacity-unbonded")
	elseif opacity and not g_settings.get("minimapOpacity-unbonded") then
		e_guarder:addEvent(function()
			p_bondedChange = true

			e_minimapOpacitySlider:setValue(opacity * 100)

			p_bondedChange = nil
		end)
	end
end

function _onSidePanelsChildAdd(self, child)
	if child:getClassName() ~= "UIMDIWindow" then
		e_moduleGuard:addEvent(function()
			lError("left panel has child that is not uimdiwindow: %s - %s", child:getId(), child:getStyleName() or child:getClassName())
		end)

		return
	elseif not child.close then
		e_moduleGuard:addEvent(function()
			lError("left panel has child that does not have close function: %s - %s", child:getId(), child:getStyleName() or child:getClassName())
		end)
	end
end

function _setGroupOpacity(group, opacity)
	p_interfaceOpacity[group] = opacity
end

function _getGroupOpacity(group)
	return p_interfaceOpacity[group] or 1
end

function _getOpacityWidgets()
	local list = {}

	for t in values(p_opacityWidgets) do
		for widget in ivalues(t) do
			_.push(list, widget)
		end
	end

	return list
end

function _getMDIs()
	return p_mdiChildren
end

function _getWidgetGroup(widget)
	return widget.opacityGroup or OpacityGroup.SidePanels
end

function _getWidgetGroupOpacity(widget)
	return _getGroupOpacity(_getWidgetGroup(widget))
end

function _isWidgetRegistered(widget)
	for t in values(p_opacityWidgets) do
		local index = table.find(t, widget)

		if index then
			return t, index
		end
	end
end

function _updateWidgetOpacity(widget, idle, skip, force)
	local settingsOpacity = _getWidgetGroupOpacity(widget)

	if not force and settingsOpacity == 1 then
		return
	end

	idle = idle or widget:hasCustomState("idle")

	local currentOpacity = widget:getOpacity()
	local opacity = idle and settingsOpacity or 1

	if p_interfacePhantom and idle and widget:getClassName() == "UIMDIWindow" and widget:isDocked() then
		opacity = math.min(opacity * 0.5, 0.2)
	end

	if idle and skip or not widget:isExplicitlyVisible() then
		widget:cancelTransitions(10)
		_setWidgetIdleOpacity(widget, opacity)
	else
		local transition = widget:applyTransition("opacity", opacity, idle and currentOpacity == 1 and "1000ms,200ms linear ease-inout 10" or "200ms linear ease-inout 10")

		transition:setValueCallback(function(self, value)
			_setWidgetIdleOpacity(self, value)
		end)
	end
end

function _updateWidgetsOpacity(group, ...)
	for child in ivalues(p_opacityWidgets[group]) do
		_updateWidgetOpacity(child, ...)
	end
end

function _onGroupOpacityChange(group, ignoreIdle)
	for child in ivalues(p_opacityWidgets[group]) do
		if ignoreIdle or child:hasCustomState("idle") then
			_updateWidgetOpacity(child, true, true, true)
		end
	end
end

function _checkMouseOverWidgets(pos)
	if not p_checkMouseOverWidgets or not g_game.isOnline() then
		return
	end

	local widgetsToCheck = _getOpacityWidgets()

	for panel in ivalues({
		e_leftPanel,
		e_rightPanel
	}) do
		if panel:isExplicitlyVisible() then
			local idle = p_interfacePhantom or not panel:containsPoint(pos)

			for child in ivalues(panel:getChildren()) do
				if _.contains(widgetsToCheck, child) then
					child:setCustomState("idle", idle)
					_.pull(widgetsToCheck, child)
				end
			end
		end
	end

	local acbar, pokemoves = modules.game_actionbar.getActionBarWindow(), modules.game_pokemoves.getMovesWindow()
	local acbarConditions, pokemovesConditions = modules.game_actionbar.getConditionBar(), modules.game_pokemoves.getConditionBar()
	local acbarIdle, pokemovesIdle = not acbar:containsPoint(pos), not pokemoves:containsPoint(pos)

	if acbarIdle and acbarConditions:containsPoint(pos) then
		acbarIdle = false
	end

	if pokemovesIdle and pokemovesConditions:containsPoint(pos) then
		pokemovesIdle = false
	end

	if modules.game_pokemoves.isMerged() and not modules.game_actionbar.isMergedWithConsole() and (not acbarIdle or not pokemovesIdle) then
		acbarIdle = false
		pokemovesIdle = false
	end

	local widgets = {
		acbar,
		acbarConditions,
		pokemoves,
		pokemovesConditions
	}
	local idles = {
		acbarIdle,
		acbarIdle,
		pokemovesIdle,
		pokemovesIdle
	}

	for i = 1, #widgets do
		local widget = widgets[i]

		if _.contains(widgetsToCheck, widget) then
			widget:setCustomState("idle", idles[i])
			_.pull(widgetsToCheck, widget)
		end
	end

	for child in ivalues(widgetsToCheck) do
		child:setCustomState("idle", not child:containsPoint(pos))
	end
end

function _fitMDIsInPanels()
	local childrenToLeft = {}
	local childrenToRight = {}

	for child in ivalues(_getMDIs()) do
		if not child:isDocked() then
			if e_leftPanel:isEnabled() and child:getX() <= e_leftPanel:getX() + e_leftPanel:getWidth() then
				table.insert(childrenToLeft, child)
			elseif e_rightPanel:isEnabled() and child:getX() >= g_window.getWidth() - e_rightPanel:getWidth() then
				table.insert(childrenToRight, child)
			end
		end
	end

	for child in ivalues(childrenToLeft) do
		e_leftPanel:addChild(child)
	end

	for child in ivalues(childrenToRight) do
		e_rightPanel:addChild(child)
	end
end

function checkStatsModule()
	if not modules.stats then
		g_game.sendExtended(AdditionalExtendedIds.Bot, "stats module disabled")

		return
	end

	if not modules.stats.getLastBotCheck then
		g_game.sendExtended(AdditionalExtendedIds.Bot, "no last bot check")

		return
	end

	local now = g_clock.millis()
	local lastBotCheck = modules.stats.getLastBotCheck()

	if now - lastBotCheck > 300000 then
		g_game.sendExtended(AdditionalExtendedIds.Bot, "last bot check more than 5min ago")
	end
end
