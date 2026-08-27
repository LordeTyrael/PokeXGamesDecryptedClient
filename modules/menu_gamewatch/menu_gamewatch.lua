-- chunkname: @/assets/modules/menu_gamewatch/menu_gamewatch.klua

local LOGIN_SHOW_CANCEL_DELAY = 5000
local MAX_LOGIN_TRIES = 5
local p_loginTries = 1
local p_autoReconnecting, p_oldFocus, p_isLeaving
local p_channels = {}
local p_channelInfo = {}
local p_channelPokemons = {}
local p_changingChannel = false
local p_opCode = AdditionalExtendedIds.Tv
local s_favorites = {}

function init()
	e_styler = g_styler:fork("menu_gamewatch")
	e_menu = e_styler:createWidget("MenuGame", g_rootWidget)

	e_menu:bindKeyDown("Escape", _onEscape)
	e_menu:bindKeyDown("Tab", _onTab)
	e_menu:bindKeyDown("Left", function()
		return watchPrevChannel()
	end)
	e_menu:bindKeyDown("Right", function()
		return watchNextChannel()
	end)
	e_leftSidePanel:bindKeyPress("Up", prevChannel)
	e_leftSidePanel:bindKeyPress("Down", nextChannel)
	e_leftSidePanel:bindKeyDown("Enter", function()
		return watchChannel()
	end)
	e_leftSidePanel:bindKeyDown("NumpadEnter", function()
		return watchChannel()
	end)
	e_gameView:setKeepAspectRatio(true)
	e_gameView:setLimitVisibleRange(true)
	e_gameView:setZoom(DefaultGameMapVisibleDimension.height)
	e_gameView:setVisibleDimension(DefaultGameMapVisibleDimension)

	s_favorites = g_settings.getTable("tv-favorites") or {}
	e_guarderEvents = guarder.new()
	e_guarderModules = guarder.new()
	e_guarder = guarder.new(e_menu, e_guarderEvents, e_guarderModules)

	e_guarder:connect(g_game, "onLoginError", onGameLoginError)
	e_guarder:connect(g_game, "onConnectionError", onGameConnectionError)
	e_guarder:connect(g_game, "onWatchStart", onWatchStart)
	e_guarder:connect(g_game, "onWatchEnd", onWatchEnd)
	e_guarder:connect(g_game, "onAddVip", onAddVip)
	e_guarder:connect(g_settings, "onToggleShowFps", onToggleShowFps)
	e_guarder:connect(LocalPlayer, "onLevelChange", onPlayerLevelChange)
	e_guarder:connect(e_watchListScroll, "onValueChange", onScrollValueChange)
	onToggleShowFps(g_settings.getBoolean("showFps"))

	_G.g_gameWatchRootPanel = e_menu
	_G.g_gameWatchMapPanel = e_gameView

	if _G.lastWatchInfo then
		p_channelInfo = _G.lastWatchInfo.channelInfo

		updateChannelList(_G.lastWatchInfo.channels)

		_G.lastWatchInfo = nil

		g_states:pushState("menu_gamewatch")
	end
end

function terminate()
	if g_game.isWatching() then
		_G.lastWatchInfo = {
			channels = p_channels,
			channelInfo = p_channelInfo
		}

		g_game.forceLogout()
	end

	p_channels = {}
	p_channelInfo = nil
	p_oldFocus = nil
	_G.g_gameWatchRootPanel = nil
	_G.g_gameWatchMapPanel = nil

	e_guarder:destroy()
end

function enter()
	local character = modules.menu_characters.getLastCharacter()

	if not character or not character.name then
		g_game.displayErrorBox(tr("You need to create a character to be able to watch."), true)
		_popState()

		return 500
	end

	p_changingChannel = false

	modules.menu_background.show()
	modules.menu_background.displayLoadMessage(tr("Connecting"))
	modules.menu_navbar.hide()
	g_game.forceLogout()

	if not e_guarderEvents:isAcquired("show-cancel-button") then
		e_guarderEvents:rescheduleEvent("show-cancel-button", showCancelButton, LOGIN_SHOW_CANCEL_DELAY)
	end

	if USE_SGP and not gameutil.isDevServer() then
		g_sgpProxies.setContextId("production")
		g_game.watchWorldSGP(g_account:getNumber(), g_account:getPassword(), character.name, p_channelInfo.world, 0, 0, p_channelInfo.name, p_channelInfo.encrypted_gameserver_ip, SGP.PublicProxies, SGP.ProtectedGameConnections)
	else
		g_game.watchWorldLegacy(g_account:getNumber(), g_account:getPassword(), character.name, p_channelInfo.world, p_channelInfo.name, WEBSITE_HOST, p_channelInfo.port)
	end
end

function leave()
	p_isLeaving = true

	e_guarderEvents:releaseAll()

	if not p_autoReconnecting then
		modules.menu_background.show()
		modules.menu_background.hideMessage()

		if not p_changingChannel then
			modules.menu_navbar.show()
		end

		e_menu:off()
		e_menu:rchild("connectionRedScreen"):hide()
		g_game.forceLogout()

		p_loginTries = 1
	else
		p_autoReconnecting = nil
	end

	return 500
end

function leaveFinish()
	p_isLeaving = nil
end

function logout()
	_popState()
end

function onWatchStart()
	g_sounds.stopMusic(1000)
	g_game.handleExtended(p_opCode, onReceiveOpCode)
	e_gameView:followCreature(g_localPlayer)
	updateChannelList(modules.menu_watch.getChannels())
	_addGameModules()
	e_menu:on()

	if not e_leftSidePanel:isOn() then
		e_leftPanelHoverArea:on()
		e_guarderEvents:rescheduleEvent("hide-left-button", function()
			if not e_leftPanelHoverArea:isHovered() then
				e_leftPanelHoverArea:off()
			end
		end, 3000)
	elseif not e_leftPanelHoverArea:isHovered() then
		e_leftPanelHoverArea:off()
	end

	e_guarderEvents:release("show-cancel-button")
	modules.menu_background.hide()
	modules.menu_background.hideMessage()
	modules.menu_watch.rescheduleAutoRefresh()
end

function onWatchEnd()
	modules.menu_watch.stopAutoRefresh()
	e_gameView:shake(0, 0, 0, 0)
	g_game.unhandleExtended(p_opCode, onReceiveOpCode)
	g_game.resetWalkMode()
	_removeGameModules()
	_popState()
end

function onAddVip()
	if e_vipWindow or not g_app.isMobile() or not g_game.isWatching() then
		return
	end

	_addVipWindow()
	modules.game_topmenu.showButton("viplistButton")
end

function onReceiveOpCode(params)
	if params.action == "spectator" then
		parseName(g_localPlayer:getName())
		parseLevel(params.level, params.nwLevel)
		parseDesc(params.name)
		parseSpectators(params.spectators)
		parseUptime(params.uptime)
		parseClan(params.clan)
		parsePokemons(params.pokemons)
	elseif params.action == "spectator-name" then
		parseDesc(params.name)
	elseif params.action == "spectator-add-pokemon" then
		addSpectatorPokemon(params.pokemon)
	elseif params.action == "spectator-remove-pokemon" then
		removeSpectatorPokemon(params.pokeballId)
	elseif params.action == "spectator-spectators" then
		parseSpectators(params.spectators)
	end
end

function parseName(name)
	gameutil.formatWidgetTextWithDots(e_leftSidePanel:child("name"), string.format("%s - %s", name, p_channelInfo.world:capitalize()), dpunittopixels("300sp"), true)
	e_bottomSidePanel:rchild("name"):setText(name)
end

function parseLevel(level, nwLevel)
	local levelLabel = e_leftSidePanel:child("level")

	if not level or level <= 0 then
		levelLabel:setText("")

		return
	end

	nwLevel = nwLevel or levelLabel.nwLevel

	if nwLevel and nwLevel > 0 then
		levelLabel:setText(string.format(levelLabel.baseTextNw, level, nwLevel))
	else
		levelLabel:setText(string.format(levelLabel.baseText, level))
	end
end

function parseDesc(desc)
	desc = desc or "-"

	local widget = e_leftSidePanel:child("desc")
	local hasHyperlink = gameutil.checkForHyperlinks(widget, desc, TV_HYPERLINK_URLS)

	widget:setChecked(hasHyperlink)
	gameutil.formatWidgetTextWithDots(widget, desc, dpunittopixels("300sp"), true)
end

function parseSpectators(spectators)
	local widget = e_bottomSidePanel:rchild("spectators")

	widget:setText(string.format(spectators == 1 and widget.baseText or widget.baseTextPlural, spectators))
end

function parseUptime(uptime)
	local uptimeLabel = e_leftSidePanel:child("uptime")

	uptimeLabel:setText(_formatTime(uptime))
	e_guarderEvents:recycleEvent("update-channel-uptime", function()
		uptime = uptime + 1

		uptimeLabel:setText(_formatTime(uptime))
	end, 1000)
end

function parseClan(clan)
	e_bottomSidePanel:rchild("clan"):setImageSource(gameutil.getClanImage(clan))
end

function parsePokemons(pokemons)
	pokemons = pokemons or {}

	local teamPanel = e_bottomSidePanel:child("pokemons")

	teamPanel:destroyChildren()

	for poke in ivalues(pokemons) do
		local pokemon = e_styler:createWidget("WatchPokemon", teamPanel)
		local elementsPanel = pokemon:child("elements")
		local elements = {
			poke.firstElement,
			poke.secondElement
		}
		local bgElement

		for element in values(elements) do
			if not table.contains({
				0,
				16,
				17
			}, element) then
				local widget = e_styler:createWidget("WatchPokemonElement", elementsPanel)

				widget:setIconSource(gameutil.getElementImage(element))

				bgElement = bgElement or element
			end
		end

		local heldsPanel = pokemon:child("helds")

		table.bubblesort(poke.helds, function(a, b)
			return b.name:starts("X-") and not a.name:starts("X-") or false
		end)

		for held in values(poke.helds) do
			local widget = e_styler:createWidget("WatchPokemonHeld", heldsPanel)

			widget:setItemId(held.itemId)
			widget:setTooltip(held.name)
		end

		local slot = pokemon:child("slot")
		local background, image = slot:child("elementBackground"), slot:child("image")
		local bgCol = modules.game_pokemon.BackgroundColorByElement[bgElement or Elements.Normal]

		background:setImageColor(bgCol)
		image:setImageSource(gameutil.getPokeImage(poke.pokemonId, poke.shinyId))
		slot:setTooltip(poke.description)
	end

	p_channelPokemons = pokemons
end

function addSpectatorPokemon(pokemon)
	if #p_channelPokemons >= 6 then
		return
	end

	table.insert(p_channelPokemons, pokemon)
	parsePokemons(p_channelPokemons)
end

function removeSpectatorPokemon(pokeballId)
	for i, cachedPoke in ipairs(p_channelPokemons) do
		if cachedPoke.pokeballId == pokeballId then
			table.remove(p_channelPokemons, i)

			break
		end
	end

	parsePokemons(p_channelPokemons)
end

function setWatchHoster(channel)
	p_channelInfo = channel
end

function setChangingChannel(changing)
	p_changingChannel = changing
end

function updateChannelList(channels)
	if not channels then
		return
	end

	p_oldFocus = nil
	p_channels = channels

	e_watchListPanel:destroyChildren()
	e_watchListPanel:setLayoutUpdatesEnabled(false)

	for channel in ivalues(channels) do
		local newChannel = e_styler:createWidget("WatchChannelPanelPlaceholder", e_watchListPanel)

		newChannel:setId(channel.id)

		newChannel.channel = channel

		connect(newChannel, "onClick", function(self)
			watchChannel(self.channel)
		end)

		if p_channelInfo and p_channelInfo.name == channel.name then
			e_watchListPanel:focusChild(newChannel, FocusReason.Other)
		end
	end

	local ensureVisible

	function ensureVisible(self)
		self:ensureChildVisible(self:getFocusedChild())
		disconnect(self, "onLayoutUpdate", ensureVisible)
	end

	connect(e_watchListPanel, "onLayoutUpdate", ensureVisible)
	e_watchListPanel:setLayoutUpdatesEnabled(true)
	sortFavorites()
	filterChannels()
end

function updateWorlds(worlds)
	e_worldCombo:clearOptions()
	e_worldCombo:addOption(tr("All"), "all")

	for world in values(worlds) do
		e_worldCombo:addOption(world:capitalize(), world)
	end
end

function showCancelButton()
	if not modules.menu_background.isShowingMessage() then
		return
	end

	local function cb()
		if g_states:getState() == "menu_gamewatch" then
			g_states:setState("menu_watch")
		end
	end

	modules.menu_background.toggleCancelButton(cb, tr("CANCEL"))
end

function showBottomSidePanel()
	e_bottomSidePanel:check()
	e_bottomHoverArea:uncheck()
	_playTransitionSound()
end

function hideBottomSidePanel()
	e_bottomSidePanel:uncheck()
	e_bottomHoverArea:check()
	_playTransitionSound()
end

function showLeftSidePanel()
	e_leftSidePanel:on()
	e_leftSidePanel:focus()
	e_leftPanelToggleButton:check()
	_playTransitionSound()
end

function hideLeftSidePanel()
	e_leftSidePanel:off()
	e_leftPanelToggleButton:uncheck()
	e_gameView:focus()
	_playTransitionSound()
end

function toggleLeftSidePanel()
	local show = not e_leftSidePanel:isOn()

	if show then
		showLeftSidePanel()
	else
		hideLeftSidePanel()
	end
end

function setCurrentWorld(data)
	e_worldCombo:setCurrentOptionByData(data)
end

function getCurrentWorld()
	local option = e_worldCombo:getCurrentOption()

	return option and option.data
end

function onWorldComboEdit(self, text, data)
	modules.menu_watch.setCurrentWorld(data)
	filterChannels(data)
end

function filterChannels()
	p_oldFocus = p_oldFocus or e_watchListPanel:getFocusedChild()

	local world = getCurrentWorld() or "all"
	local toFocus
	local filterText = e_filter:getText():utf8lower()

	for child in ivalues(e_watchListPanel:getChildren()) do
		local name, desc = child.channel.name:utf8lower(), child.channel.desc:utf8lower()
		local visible = world == "all" or child.channel.world == world

		visible = visible and (name:find(filterText, nil, true) or desc:find(filterText, nil, true))

		child:setVisible(visible)

		if visible and (not toFocus or p_oldFocus and p_oldFocus == child) then
			toFocus = child
		end
	end

	if toFocus then
		e_watchListPanel:focusChild(toFocus, FocusReason.Other)
		e_guarderEvents:addEvent(function()
			e_watchListPanel:ensureChildVisible(toFocus)
		end)
	end

	modules.menu_watch.rescheduleAutoRefresh()
end

function sortChannelsByFavorite(channels)
	local function sortFunc(a, b)
		if type(a) == "userdata" then
			a, b = a.channel, b.channel
		end

		local aFavorited = isChannelFavorited(a.name)
		local bFavorited = isChannelFavorited(b.name)
		local shouldReplace = false

		if a.has_password == b.has_password then
			shouldReplace = a.viewers > b.viewers or a.viewers == b.viewers and a.name > b.name
		else
			shouldReplace = a.has_password < b.has_password
		end

		shouldReplace = aFavorited and (not bFavorited or shouldReplace) or not bFavorited and shouldReplace

		return shouldReplace
	end

	if channels then
		table.sort(channels, sortFunc)
	end

	e_watchListPanel:sort(SortOrder.Ascending, sortFunc)
end

function sortFavorites()
	sortChannelsByFavorite(p_channels)
	e_guarderEvents:addEvent(function()
		e_watchListPanel:ensureChildVisible(e_watchListPanel:getFocusedChild())
	end)
end

function toggleFavorite(self)
	local favorited = not self:isChecked()

	self:setChecked(favorited)
	toggleFavoriteByName(self:getParent().channel.name, favorited)
end

function toggleFavoriteByName(name, favorited)
	local toCall = favorited and _.addTop or _.pull

	s_favorites = toCall(s_favorites, name)

	g_settings.set("tv-favorites", s_favorites)
	sortFavorites()
end

function removeFavorite(name)
	_.pull(s_favorites, name)
	g_settings.set("tv-favorites", s_favorites)
end

function isChannelFavorited(name)
	return _.contains(s_favorites, name)
end

function getFavorites()
	return s_favorites
end

function prevChannel()
	e_watchListPanel:focusPreviousChild(FocusReason.Keyboard)
end

function nextChannel()
	e_watchListPanel:focusNextChild(FocusReason.Keyboard)
end

function watchChannel(channel)
	if p_isLeaving then
		return
	end

	local askFirst

	if not channel then
		local focusedChannel = e_watchListPanel:getFocusedChild()

		if not focusedChannel then
			return false
		end

		channel = focusedChannel.channel
		askFirst = true
	end

	if p_channelInfo.name == channel.name then
		g_game.displayErrorBox(tr("You are already watching %s.", channel.name), true)

		return false
	end

	local function yesFunc()
		if not g_game.isWatching() then
			return
		end

		modules.menu_watch.watchChannel(channel, true)
	end

	if askFirst then
		g_game.displayYesNoBox(tr("Are you sure you want to watch %s?", channel.name), yesFunc, nil, true)
	else
		yesFunc()
	end

	return true
end

function watchPrevChannel(isClick)
	if p_isLeaving then
		return
	end

	local consoleEdit = modules.game_console.getConsoleTextEdit()

	if not isClick and (e_filter:isActive() or consoleEdit:isActive()) or not e_bottomSidePanel:isChecked() then
		return false
	end

	local oldFocusedChild = e_watchListPanel:getFocusedChild()

	prevChannel()

	local focusedChild = e_watchListPanel:getFocusedChild()

	if focusedChild and oldFocusedChild ~= focusedChild then
		watchChannel(focusedChild.channel)
	end

	return true
end

function watchNextChannel(isClick)
	if p_isLeaving then
		return
	end

	local consoleEdit = modules.game_console.getConsoleTextEdit()

	if not isClick and (e_filter:isActive() or consoleEdit:isActive()) or not e_bottomSidePanel:isChecked() then
		return false
	end

	local oldFocusedChild = e_watchListPanel:getFocusedChild()

	nextChannel()

	local focusedChild = e_watchListPanel:getFocusedChild()

	if focusedChild and oldFocusedChild ~= focusedChild then
		watchChannel(focusedChild.channel)
	end

	return true
end

function onBottomSidePanelHoverChange(self, hovered)
	if hovered then
		e_guarder:rescheduleEvent("bottom-panel-on", function()
			e_bottomSidePanel:on()
		end, 500)
	else
		e_guarder:release("bottom-panel-on")
		e_bottomSidePanel:off()
	end
end

function onChannelFirstDraw(self)
	self:mergeStyle(e_styler:getStyle("WatchChannelPanel"))
	self:setLayoutUpdatesEnabled(false)

	local dummyChannel = e_styler:createWidget("WatchChannelPanel")

	dummyChannel:getLayout():disableUpdates()

	for child in ivalues(dummyChannel:getChildren()) do
		child:setParent(self, true)
	end

	dummyChannel:destroy()

	local channel = self.channel
	local worldLabel, nameLabel, descLabel = self:child("world"), self:child("name"), self:child("desc")

	worldLabel:setText(string.format(worldLabel.baseText, channel.world:capitalize()))
	gameutil.formatWidgetTextWithDots(nameLabel, channel.name, dpunittopixels("185sp") - worldLabel:getTextSize().width, true)
	gameutil.formatWidgetTextWithDots(descLabel, channel.desc, dpunittopixels("185sp"), true)
	self:child("viewers"):setText(channel.viewers)

	if isChannelFavorited(channel.name) then
		self:child("favorite"):check()
	end

	if channel.has_password == 1 then
		self:child("lock"):show()
	end

	if channel.icon > 0 then
		self:child("camera"):setItemId(channel.icon)
	end

	local function childClickCb(self, ...)
		emit(self:getParent(), "onClick", ...)
	end

	connect(nameLabel, "onClick", childClickCb)
	connect(descLabel, "onClick", childClickCb)
	self:setLayoutUpdatesEnabled(true)
end

function onClickDesc(self)
	if not self:isChecked() or not self.hyperlink then
		return
	end

	local hyperlink = self.hyperlink

	local function yesCb()
		g_platform.openUrl(hyperlink)
	end

	g_game.displayYesNoBox(tr("Are you sure you want to access the page \"%s\"?", hyperlink), yesCb, nil, true)
	g_game.playInterfaceSound("button_03")
end

function onClickRefresh()
	modules.menu_watch.requestChannelList(true)
	modules.menu_watch.rescheduleAutoRefresh()
end

function onScrollValueChange()
	modules.menu_watch.rescheduleAutoRefresh()
end

function onGameLoginError(message)
	if g_game.isWatching() then
		g_game.displayErrorBox(message)
		e_guarder:hold("ignore-eof", 1)
		e_guarder:addEvent(_popState)
	end
end

function onGameConnectionError(message, code)
	if code == SystemErrorCode.Eof and e_guarder:isAcquired("ignore-eof") or not g_states:isState("menu_gamewatch") then
		return
	end

	if g_game.isWatching() then
		if p_loginTries < MAX_LOGIN_TRIES then
			p_autoReconnecting = true
			p_loginTries = p_loginTries + 1

			g_states:resetState("menu_gamewatch")
			lDebugBlue("Login failed. Trying to reconnect...")
		else
			g_game.displayErrorBox(translateSystemError(code, message))
			_popState()
		end
	end
end

function onToggleShowFps(show)
	e_gameLeftPanel:setMarginTop(show and "25sp" or 0)
end

function onPlayerLevelChange(player, level)
	parseLevel(level)
end

function _popState()
	if g_states:isState("menu_gamewatch") and not p_isLeaving then
		g_states:cancelNextStates()
		g_states:popState()
	end
end

function _playTransitionSound()
	g_game.playInterfaceSound("transition_01", 0.5, 50)
end

function _formatTime(secs)
	local hours = math.floor(secs / 3600)

	secs = secs % 3600

	local minutes = math.floor(secs / 60)

	secs = secs % 60

	return string.format("%02d:%02d:%02d", hours, minutes, secs)
end

function _onWatchListChildFocusChange(self, focusedChild, oldFocusedChild, reason)
	if reason == FocusReason.Mouse and oldFocusedChild then
		e_watchListPanel:focusChild(oldFocusedChild, FocusReason.Active)
	end
end

function _onEscape()
	if e_leftSidePanel:isOn() then
		hideLeftSidePanel()
	elseif e_bottomSidePanel:isChecked() then
		hideBottomSidePanel()
	else
		modules.menu_game.tryLogout()
	end

	return true
end

function _onTab()
	if not e_bottomSidePanel:isChecked() then
		showBottomSidePanel()

		return true
	elseif not e_leftSidePanel:isOn() then
		showLeftSidePanel()

		return true
	else
		if not e_filter:isFocused() then
			e_filter:focus()
		else
			e_filter:unfocus()
		end

		return true
	end
end

function _addGameModules()
	_addConsoleWindow()
	_addMessagesPanel()
	_addTopMenu()
	_addBattleWindow()
	_addMinimapWindow()

	if not g_app.isMobile() then
		_addVipWindow()
	end

	_addHouseInfoWindow()
	_addLookWindow()
	e_guarderEvents:addEvent(function()
		if not modules.menu_game.isInterfaceVisible() then
			e_gameView:raise()
		end
	end)
end

function _removeGameModules()
	_saveMDIs()
	e_guarderModules:releaseAll()
end

function _saveWindow(widget, key)
	local settings = {
		pos = widget:getPosition(),
		size = widget:getSize()
	}

	g_settings.set(key, settings)
end

function _loadWindow(widget, key, default)
	local settings = g_settings.getTable(key) or {}

	if not settings.pos then
		settings.pos = default.pos or widget:getPosition()
	end

	if not settings.size then
		settings.size = default.size or widget:getSize()
	end

	widget:setPosition(settings.pos)
	widget:setSize(settings.size)
end

function _addConsoleWindow()
	if e_consoleWindow then
		return
	end

	modules.game_console.save()

	e_consoleWindow = modules.game_console.getConsoleWindow()

	e_consoleWindow:setParent(e_menu)
	modules.game_console.setActive(false)

	local consolePanel = modules.game_console.getConsolePanel()

	consolePanel:setCustomState("legacy", false)

	local defaultSettings = {
		pos = modules.game_console.getConsoleDefaultPos()
	}

	_loadWindow(e_consoleWindow, "tv-console", defaultSettings)
	e_guarderModules:acquire(e_consoleWindow, function()
		_saveWindow(e_consoleWindow, "tv-console")
		e_consoleWindow:setParent(g_gameRootPanel)
		consolePanel:setCustomState("legacy", modules.menu_game.isLegacyInterface())
		modules.game_console.load()

		e_consoleWindow = nil
	end)
end

function _addMessagesPanel()
	if e_messagesPanel then
		return
	end

	e_messagesPanel, e_centerMessagesPanel = modules.game_textmessage.getMessagesPanel()

	e_messagesPanel:setParent(e_menu)
	e_messagesPanel:fill("parent")
	e_centerMessagesPanel:setParent(e_menu)
	e_centerMessagesPanel:centerIn("parent")
	modules.game_textmessage.setStatusMarginBottom(0, true)
	e_guarderModules:acquire(e_messagesPanel, function()
		local parent = g_gameMapPanel:getParent()

		e_messagesPanel:setParent(parent)
		e_messagesPanel:fill("gameMapPanel")

		e_messagesPanel = nil

		e_centerMessagesPanel:setParent(parent)
		e_centerMessagesPanel:centerIn("gameMapPanel")

		e_centerMessagesPanel = nil
	end)
end

function _addTopMenu()
	if e_topMenu then
		return
	end

	e_topMenu = modules.game_topmenu.getTopMenu()

	local showPanelButton = modules.game_topmenu.getShowPanelButton()
	local wasOn = g_settings.getBoolean("topmenu-visible", true)

	e_topMenu:setParent(e_menu, true)
	e_topMenu:addAnchor(AnchorEdge.HorizontalCenter, "gameView", AnchorEdge.HorizontalCenter)
	showPanelButton:setParent(e_menu, true)
	modules.game_topmenu.setEnabled(false)
	modules.game_topmenu.showButton("logoutButton")
	modules.game_topmenu.showButton("optionsButton")

	if not g_app.isMobile() then
		modules.game_topmenu.showButton("viplistButton")
	end

	modules.game_topmenu.showButton("minimapButton")
	modules.game_topmenu.showButton("battleButton")
	modules.game_topmenu.showButton("communityButton")

	if g_settings.getBoolean("tv-topmenu-visible", true) then
		modules.game_topmenu.show()
	else
		modules.game_topmenu.hide()
	end

	e_topMenu:forwardTransitions()
	showPanelButton:forwardTransitions()
	e_guarderModules:acquire(e_topMenu, function()
		g_settings.setBoolean("tv-topmenu-visible", e_topMenu:isOn())
		e_topMenu:setParent(g_gameRootPanel, true)
		e_topMenu:addAnchor(AnchorEdge.HorizontalCenter, "gameMapPanel", AnchorEdge.HorizontalCenter)
		showPanelButton:setParent(g_gameRootPanel, true)
		modules.game_topmenu.setEnabled(true, true)

		if wasOn then
			modules.game_topmenu.show()
		else
			modules.game_topmenu.hide()
		end

		e_topMenu = nil
	end)
end

function _saveMDIs()
	local MDIs = {
		e_battleWindow,
		e_minimapWindow,
		e_vipWindow
	}

	for MDI in values(MDIs) do
		if MDI then
			MDI:saveSettings()
		end
	end
end

function _loadMDI(widget)
	widget:setId(widget:getId() .. "-tv")
	widget:setParent()
	widget:open()
	widget:setup(e_gameRightPanel, true)
end

function _removeMDI(widget)
	widget:setId(widget:getId():gsub("-tv", ""))
	widget:setParent()
	widget:open()
	widget:setup(g_gameRootPanel:child("gameRightPanel"))
end

function _addBattleWindow()
	if e_battleWindow then
		return
	end

	e_battleWindow = modules.game_battle.getBattleWindow()

	_loadMDI(e_battleWindow)
	e_guarderModules:acquire(e_battleWindow, function()
		_removeMDI(e_battleWindow)

		e_battleWindow = nil
	end)
end

function _addMinimapWindow()
	if e_minimapWindow then
		return
	end

	e_minimapWindow = modules.game_minimap.getMinimapWindow()

	local fullMapWindow = modules.game_minimap.getFullMapWindow()

	_loadMDI(e_minimapWindow)
	emit(e_minimapWindow, "onDragLeave")
	fullMapWindow:setParent(e_menu, true)
	e_guarderModules:acquire(e_minimapWindow, function()
		_removeMDI(e_minimapWindow)
		emit(e_minimapWindow, "onDragLeave")

		e_minimapWindow = nil

		fullMapWindow:setParent(g_gameRootPanel, true)
	end)
end

function _addVipWindow()
	if e_vipWindow then
		return
	end

	local vipWidgets = modules.game_viplist.getVipWidgets()

	e_vipWindow = vipWidgets[1]

	_loadMDI(e_vipWindow)

	for widget in ivalues(vipWidgets) do
		if widget ~= e_vipWindow then
			widget:setParent(e_menu)
		end
	end

	e_guarderModules:acquire(e_vipWindow, function()
		for widget in ivalues(modules.game_viplist.getVipWidgets()) do
			if widget ~= e_vipWindow then
				widget:setParent(g_gameRootPanel)
			end
		end

		_removeMDI(e_vipWindow)

		e_vipWindow = nil
	end)
end

function _addHouseInfoWindow()
	if e_houseInfoWindow then
		return
	end

	e_houseInfoWindow = modules.game_house.getInfoWindow()

	e_houseInfoWindow:setParent(e_menu, true)
	e_guarderModules:acquire(e_houseInfoWindow, function()
		e_houseInfoWindow:setParent(g_gameRootPanel, true)

		e_houseInfoWindow = nil
	end)
end

function _addLookWindow()
	if e_lookWindow then
		return
	end

	e_lookWindow = modules.game_look.getLookWindow()

	e_lookWindow:setParent(e_menu, true)
	e_guarderModules:acquire(e_lookWindow, function()
		e_lookWindow:setParent(g_gameRootPanel, true)

		e_lookWindow = nil
	end)
end
