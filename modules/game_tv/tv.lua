-- chunkname: @/assets/modules/game_tv/tv.klua

local p_channelsWindow, p_controlHostWindow, p_controlHostTimerEvent, p_controlSpectatorWindow, p_controlSpectatorTimerEvent, p_banWindow, p_createWindow
local p_opCode = AdditionalExtendedIds.Tv
local p_channels = {}
local p_receivedChannels = {}
local p_channelFilter = {}
local p_receiveFirst = false
local p_setFilterToData
local p_tabs = {}
local p_channelPokemons = {}
local p_lastChannelName, p_lastChannelPassword
local p_temporaryKeysBound = false
local p_watching
local p_hosting = false
local p_const = {
	HACKER = 6,
	ARENA = 5,
	TOURNAMENT = 4,
	RANKED = 3,
	PLAYER = 2,
	ALL = 1
}
local p_comboConfig = {
	{
		id = p_const.ALL,
		name = tr("All")
	},
	{
		id = p_const.PLAYER,
		name = tr("Players")
	},
	{
		hostName = "Ranked",
		id = p_const.RANKED,
		name = tr("Ranked")
	},
	{
		hostName = "Tournament",
		id = p_const.TOURNAMENT,
		name = tr("Tournaments")
	},
	{
		hostName = "Arena",
		id = p_const.ARENA,
		name = tr("Arenas")
	},
	{
		hostName = "Nightmare Camera (%d+) (%d+)",
		id = p_const.HACKER,
		name = tr("Hacker")
	}
}
local p_comboBox = {}

function init()
	e_styler = g_styler:fork("control")

	e_styler:import("channels")
	e_styler:import("ban_list")

	p_channelsWindow = e_styler:createWidget("ChannelsWindow", g_gameRootPanel)
	p_banWindow = e_styler:createWidget("BanListWindow", g_gameRootPanel)
	p_controlHostWindow = e_styler:createWidget("ControlWindow")

	p_controlHostWindow:setId("tvHostWindow")
	p_controlHostWindow:rchild("hostPanel"):setVisible(true)
	p_controlHostWindow:setup(g_gameRootPanel:child("gameRightPanel"))
	p_controlHostWindow:setContentMinimumHeight(dpunittopixels("95sp"))
	p_controlHostWindow:close(true)

	p_controlSpectatorWindow = e_styler:createWidget("ControlWindow")

	p_controlSpectatorWindow:setId("tvSpectatorWindow")
	p_controlSpectatorWindow:rchild("spectatorPanel"):setVisible(true)
	p_controlSpectatorWindow:setup(g_gameRootPanel:child("gameRightPanel"))
	p_controlSpectatorWindow:setContentMinimumHeight(dpunittopixels("105sp"))
	p_controlSpectatorWindow:close(true)

	local hostScrollbar = p_controlHostWindow:getChildById("contentsScrollBar")

	hostScrollbar:mergeStyle(OTMLNode.fromTable({
		["$!on"] = {
			opacity = 1,
			width = "10sp"
		}
	}))

	local spectatorScrollbar = p_controlSpectatorWindow:getChildById("contentsScrollBar")

	spectatorScrollbar:mergeStyle(OTMLNode.fromTable({
		["$!on"] = {
			opacity = 1,
			width = "10sp"
		}
	}))

	p_lastChannelName = g_settings.getString("tv-channel-name")
	p_lastChannelPassword = g_settings.getString("tv-channel-password")
	e_guarder = guarder.new(p_channelsWindow, p_controlHostWindow, p_controlSpectatorWindow, p_banWindow)

	e_guarder:connect(g_game, "onGameStart", online)
	e_guarder:connect(g_game, "onGameEnd", offline)
	connect(p_controlSpectatorWindow, "onClose", _onCloseSpectatorWindow)
	connect(p_controlHostWindow, "onClose", _onCloseHostWindow)

	if g_game.isOnline() then
		g_game.handleExtended(p_opCode, onReceiveOpCode)
	end
end

function terminate()
	if g_game.isOnline() then
		g_game.unhandleExtended(p_opCode, onReceiveOpCode)
	end

	g_settings.set("tv-channel-name", p_lastChannelName)
	g_settings.set("tv-channel-password", p_lastChannelPassword)
	closeAll()
	stopHost()
	stopWatch()
	e_guarder:destroy()
end

function online()
	g_game.handleExtended(p_opCode, onReceiveOpCode)
end

function offline()
	g_game.unhandleExtended(p_opCode, onReceiveOpCode)
	closeAll()
end

function onReceiveOpCode(params)
	if params.action == "create" then
		showCreate()
	elseif params.action == "channels" then
		p_receiveFirst = false
		p_receivedChannels = {}

		showChannels(params.channels)
		getCategories(params.channels)

		p_channelFilter = p_receivedChannels
	elseif params.action == "host" then
		showControlHost(params.name, params.spectators, params.icon, params.showPokemon)
	elseif params.action == "host-name" then
		updateControlHostChannelName(params.name)
	elseif params.action == "host-spec" then
		updateControlHostSpectators(params.spectators)
	elseif params.action == "host-close" then
		closeControlHost()
	elseif params.action == "spectator" then
		showControlSpectator(params.name, params.uptime, params.spectators, params.icon, params.pokemons, params.cameraman)
	elseif params.action == "spectator-name" then
		updateControlSpectatorChannelName(params.name)
	elseif params.action == "spectator-spectators" then
		updateControlSpectatorSpectators(params.spectators)
	elseif params.action == "spectator-close" then
		closeControlSpectator()
	elseif params.action == "spectator-add-pokemon" then
		addSpectatorPokemon(params.pokemon)
	elseif params.action == "spectator-remove-pokemon" then
		removeSpectatorPokemon(params.pokeballId)
	elseif params.action == "ban" then
		showBanList(params.players)
	end
end

function watchChannel()
	local focused = p_channelsWindow:child("channels"):getFocusedChild()

	if not focused then
		return
	end

	local channel = focused.channel

	if not channel.hasPassword then
		if modules.game_containers then
			modules.game_containers.saveSettings()
		end

		g_game.sendExtended(p_opCode, "watch", channel.id, "")
	else
		showPrivateChannel(channel)
	end

	closeChannels()
end

function changeName()
	local nameWindow

	local function okCallback(channelName)
		p_lastChannelName = channelName

		g_game.sendExtended(p_opCode, "change-name", channelName)
		e_guarder:remove(nameWindow)
	end

	local function cancelCallback()
		e_guarder:remove(nameWindow)
	end

	nameWindow = UIInputBox.displayTextInputBox("InputBox", tr("Change Channel Name"), tr("Channel name") .. "...", okCallback, cancelCallback, p_controlHostWindow:rchild("name"):getText(), 30)

	nameWindow:setDestroyOnLoseFocus(true)
	e_guarder:acquire(nameWindow)
end

function changePassword()
	local passwordWindow

	local function okCallback(channelPassword)
		p_lastChannelPassword = channelPassword

		g_game.sendExtended(p_opCode, "change-password", channelPassword)
		e_guarder:remove(passwordWindow)
	end

	local function cancelCallback()
		e_guarder:remove(passwordWindow)
	end

	passwordWindow = UIInputBox.displayTextInputBox("InputBox", tr("Change Channel Password"), tr("Channel password") .. "...", okCallback, cancelCallback)

	passwordWindow:setDestroyOnLoseFocus(true)
	e_guarder:acquire(passwordWindow)
end

function changeShowPokemon()
	if p_controlHostWindow.showPokemon then
		g_game.sendExtended(p_opCode, "show-pokemon", false)
		updateControlHostShowPokemon(false)
	else
		g_game.sendExtended(p_opCode, "show-pokemon", true)
		updateControlHostShowPokemon(true)
	end
end

function requestBanList()
	g_game.sendExtended(p_opCode, "ban")
end

function previousChannel()
	g_game.sendExtended(p_opCode, "prev-channel")
end

function nextChannel()
	g_game.sendExtended(p_opCode, "next-channel")
end

function stopWatch()
	g_game.sendExtended(p_opCode, "stop-watch")
end

function stopHost()
	g_game.sendExtended(p_opCode, "stop-host")
end

function addBan()
	local name = p_banWindow:child("name"):getText()

	g_game.sendExtended(p_opCode, "ban-add", name)
end

function removeBan(widget)
	if widget then
		g_game.sendExtended(p_opCode, "ban-remove", widget:getText())
	end
end

function showCreate()
	if p_createWindow then
		e_guarder:release(p_createWindow)
	end

	local function okCallback(name, password)
		g_game.sendExtended(p_opCode, "create", name, password)

		p_lastChannelName = name
		p_lastChannelPassword = password

		e_guarder:remove(p_createWindow)
	end

	local function cancelCallback()
		e_guarder:remove(p_createWindow)
	end

	p_createWindow = e_styler:createRootWidget("InputBox")

	p_createWindow:setText(tr("TV Camera"))
	p_createWindow:setCallbacks(okCallback, cancelCallback)

	local nameLineEdit = p_createWindow:addLineEdit(nil, p_lastChannelName, 30)

	nameLineEdit:setPlaceholder(tr("Channel name") .. "...")

	local passwordLineEdit = p_createWindow:addLineEdit(nil, p_lastChannelPassword)

	passwordLineEdit:setPlaceholder(tr("Password") .. "... (" .. tr("optional") .. ")")
	p_createWindow:display()
	e_guarder:acquire(p_createWindow)
end

function showChannels(channels)
	local channelsPanel = p_channelsWindow:child("channels")

	channelsPanel:destroyChildren()
	channelsPanel.verticalScrollBar:reset()

	for _, channel in ipairs(channels) do
		local label = e_styler:createWidget("TVChannelPanel", channelsPanel)

		label.channel = channel
		channel.text = channel.hostName .. " - " .. channel.name

		local icon = channel.icon

		if channel.hasPassword then
			label:setChanged(true)
		elseif icon then
			local itemIcon = label:rchild("camera")

			itemIcon:setItemId(icon)
		end

		local viewers = label:child("viewers")

		viewers:setText(channel.spectators)

		if not channel.isNonPlayer then
			local name = label:child("hostName")

			name:setText(string.format(name.baseText, channel.hostName))
		end

		local title = label:child("title")

		local function adjustText()
			gameutil.formatWidgetTextWithDots(title, channel.name, nil, true)
		end

		connect(title, "onGeometryChange", adjustText)
		connect(title, "onFocusChange", adjustText)
		title:setText(channel.name)

		local detailsLabel = label:child("details")

		if not channel.isSpecial and not channel.hasPassword then
			local details = getChannelDetail(channel) or tr("No details available")

			channel.text = channel.text .. " - " .. details

			detailsLabel:setText(details)
		else
			detailsLabel:setText(tr("No details available"))
		end

		if not p_receiveFirst then
			table.insert(p_receivedChannels, channel)
		end
	end

	channelsPanel:focusChild(channelsPanel:getFirstChild())

	p_receiveFirst = true

	p_channelsWindow:show()
	p_channelsWindow:raise()
	p_channelsWindow:focus()
end

function showPrivateChannel(channel)
	local passwordWindow

	local function okCallback(password)
		if modules.game_containers then
			modules.game_containers.saveSettings()
		end

		g_game.sendExtended(p_opCode, "watch", channel.id, password)
		e_guarder:remove(passwordWindow)
	end

	local function cancelCallback()
		e_guarder:remove(passwordWindow)
	end

	passwordWindow = UIInputBox.displayTextInputBox("InputBox", tr("Private Channel"), tr("Channel password") .. "...", okCallback, cancelCallback)

	passwordWindow:setDestroyOnLoseFocus(true)
	e_guarder:acquire(passwordWindow)
end

function showControlHost(channelName, spectators, icon, showPokemon)
	p_hosting = true

	if e_guarder:isAcquired("close-host") then
		e_guarder:release("close-host")
	end

	p_controlHostWindow.startTime = g_clock.seconds()

	updateControlHostChannelName(channelName)
	updateControlHostChannelInfo()
	updateControlHostSpectators(spectators)
	updateControlHostIcon(icon)
	updateControlHostShowPokemon(showPokemon)
	p_controlHostWindow:open()
	p_controlHostWindow:raise()

	p_controlHostTimerEvent = e_guarder:cycleEvent(function()
		updateControlHostChannelInfo()
	end, 1000)
end

function updateControlHostChannelName(channelName)
	p_controlHostWindow.channelName = channelName

	local nameLabel = p_controlHostWindow:rchild("name")

	nameLabel:setText(channelName)
end

function updateControlHostChannelInfo()
	local elapsed = g_clock.seconds() - (p_controlHostWindow.startTime or g_clock.seconds())
	local infoLabel = p_controlHostWindow:rchild("info")

	infoLabel:setText(_formatTime(elapsed))
end

function updateControlHostSpectators(spectators)
	local spectatorsButton = p_controlHostWindow:rchild("spectators")

	spectatorsButton:setText(spectators)
end

function updateControlHostIcon(icon)
	local itemIcon = p_controlHostWindow:rchild("itemId")

	itemIcon:setItemId(icon)
end

function updateControlHostShowPokemon(showPokemon)
	p_controlHostWindow.showPokemon = showPokemon

	local showPokemonButton = p_controlHostWindow:rchild("showPokemon")

	showPokemonButton:setOn(showPokemon)

	if showPokemon then
		showPokemonButton:setTooltip(tr("Hide Pokemon"))
	else
		showPokemonButton:setTooltip(tr("Show Pokemon"))
	end
end

function showControlSpectator(channelName, uptime, spectators, icon, pokemons, cameraman)
	p_watching = cameraman

	if e_guarder:isAcquired("close-spectator") then
		e_guarder:release("close-spectator")
	end

	p_controlSpectatorWindow.startTime = g_clock.seconds() - uptime
	p_controlSpectatorWindow.spectators = spectators

	updateControlSpectatorChannelName(channelName)
	updateControlSpectatorIcon(icon)
	updateControlSpectatorPokemons(pokemons)
	p_controlSpectatorWindow:open()
	p_controlSpectatorWindow:raise()

	p_controlSpectatorTimerEvent = e_guarder:cycleEvent(function()
		updateControlSpectatorsInfo()
	end, 1000)

	if not p_temporaryKeysBound and modules.game_hotkeys then
		modules.game_hotkeys.bindTemporaryKeyDown("Left", previousChannel)
		modules.game_hotkeys.bindTemporaryKeyDown("Right", nextChannel)
		modules.game_hotkeys.bindTemporaryKeyDown("Escape", stopWatch)

		p_temporaryKeysBound = true
	end

	emit(g_game, "onStartWatchingTv")
end

function updateControlSpectatorChannelName(channelName)
	p_controlSpectatorWindow.channelName = channelName

	local nameLabel = p_controlSpectatorWindow:rchild("name")

	nameLabel:setText(channelName)
end

function updateControlSpectatorSpectators(spectators)
	p_controlSpectatorWindow.spectators = spectators

	updateControlSpectatorsInfo()
end

function updateControlSpectatorsInfo()
	local elapsed = g_clock.seconds() - (p_controlSpectatorWindow.startTime or g_clock.seconds())
	local spectators = p_controlSpectatorWindow.spectators
	local spectatorsText = spectators and string.format(" (%d)", spectators) or ""
	local infoLabel = p_controlSpectatorWindow:rchild("info")

	infoLabel:setText(_formatTime(elapsed) .. spectatorsText)
end

function updateControlSpectatorIcon(icon)
	local itemIcon = p_controlSpectatorWindow:rchild("itemId")

	itemIcon:setVirtual(true)
	itemIcon:setItemId(icon)
end

function updateControlSpectatorPokemons(pokemons)
	local pokesContainer = p_controlSpectatorWindow:rchild("pokemons")

	pokesContainer:destroyChildren()

	if not pokemons or #pokemons == 0 then
		p_channelPokemons = {}

		return
	end

	table.sort(pokemons, function(a, b)
		if a.pokemonId == b.pokemonId then
			return a.shinyId > b.shinyId
		else
			return a.pokemonId < b.pokemonId
		end
	end)
	pokesContainer:setOn(true)

	for _, poke in ipairs(pokemons) do
		local container = e_styler:createWidget("PokemonSlot", pokesContainer)
		local pokemon = container:rchild("pokemon")

		pokemon:setImageSource(gameutil.getPokeImage(poke.pokemonId, poke.shinyId))
		pokemon:setTooltip(poke.description)
		table.bubblesort(poke.helds, function(a, b)
			return b.name:starts("X-") and not a.name:starts("X-") or false
		end)

		for i = 1, 2 do
			local heldItem = container:rchild("held" .. i)
			local held = poke.helds[i]

			if held then
				heldItem:setItemId(held.itemId)
			end
		end
	end

	p_channelPokemons = pokemons
end

function addSpectatorPokemon(pokemon)
	if #p_channelPokemons >= 6 then
		return
	end

	table.insert(p_channelPokemons, pokemon)
	updateControlSpectatorPokemons(p_channelPokemons)
end

function removeSpectatorPokemon(pokeballId)
	for i, cachedPoke in ipairs(p_channelPokemons) do
		if cachedPoke.pokeballId == pokeballId then
			table.remove(p_channelPokemons, i)

			break
		end
	end

	updateControlSpectatorPokemons(p_channelPokemons)
end

function showBanList(players)
	local playersPanel = p_banWindow:child("players")

	playersPanel:destroyChildren()

	for k, v in pairs(players) do
		local label = e_styler:createWidget("BanLabel", playersPanel)

		label:setText(v)
	end

	p_banWindow:child("name"):setText()
	p_banWindow:show()
	p_banWindow:raise()
	p_banWindow:focus()
end

function closeChannels()
	p_channelsWindow:child("searchTextTv"):clearText()
	p_channelsWindow:hide()
end

function closeControlHost()
	p_hosting = false

	e_guarder:release(p_controlHostTimerEvent)

	p_controlHostTimerEvent = nil

	p_controlHostWindow:close(true)
end

function closeControlSpectator()
	p_watching = nil

	e_guarder:release(p_controlSpectatorTimerEvent)

	p_controlSpectatorTimerEvent = nil

	p_controlSpectatorWindow:close(true)

	if p_temporaryKeysBound and modules.game_hotkeys then
		modules.game_hotkeys.unbindTemporaryKeyDown("Left", previousChannel)
		modules.game_hotkeys.unbindTemporaryKeyDown("Right", nextChannel)
		modules.game_hotkeys.unbindTemporaryKeyDown("Escape", stopWatch)

		p_temporaryKeysBound = false
	end

	emit(g_game, "onStopWatchingTv")
end

function closeBanList()
	p_banWindow:hide()
end

function closeAll()
	closeChannels()
	closeControlHost()
	closeControlSpectator()
	closeBanList()
end

function _formatTime(secs)
	local hours = math.floor(secs / 3600)

	secs = secs - hours * 3600

	local minutes = math.floor(secs / 60)

	secs = secs - minutes * 60

	return string.format("%02d:%02d:%02d", hours, minutes, secs)
end

function getChannelDetail(channel)
	local text = ""
	local level = tr("Level") .. ":"

	text = text .. level .. " " .. channel.level

	if channel.nwLevel then
		text = text .. " (+" .. channel.nwLevel .. ")"
	end

	if channel.profession:lower() ~= "none" then
		local profession = tr("Profession") .. ":"

		text = text .. " - " .. profession .. " " .. tr(channel.profession)
	end

	if channel.clan:lower() ~= "none" then
		local clan = tr("Clan") .. ":"

		text = text .. " - " .. clan .. " " .. channel.clan
	end

	return text
end

function channelList()
	g_game.sendExtended(p_opCode, "channel-list")
end

function onSearchChannel(text)
	text = text:utf8lower()

	local channels = p_channelsWindow:child("channels")
	local children = channels:getChildren()

	for _, child in ipairs(children) do
		local channelText = child.channel.text:utf8lower()
		local searchCondition = text == "" or string.find(channelText, text, 1, true) ~= nil

		child:setVisible(searchCondition)
	end
end

function getCategories(channels)
	p_comboBox = {}

	for _, channel in ipairs(channels) do
		if channel.isSpecial then
			local hostName = channel.hostName

			for _, combo in ipairs(p_comboConfig) do
				if combo.hostName and string.find(hostName:lower(), combo.hostName:lower()) then
					if not p_comboBox[combo.id] then
						p_comboBox[combo.id] = {}
					end

					table.insert(p_comboBox[combo.id], channel)

					break
				end
			end
		else
			if not p_comboBox[p_const.PLAYER] then
				p_comboBox[p_const.PLAYER] = {}
			end

			table.insert(p_comboBox[p_const.PLAYER], channel)
		end
	end

	local filterCombo = p_channelsWindow:child("filterBox")

	filterCombo:clearOptions()

	for _, combo in ipairs(p_comboConfig) do
		if combo.id == p_const.ALL then
			filterCombo:addOption(combo.name, combo.id)
		elseif p_comboBox[combo.id] then
			filterCombo:addOption(combo.name, combo.id)
		end
	end

	if #filterCombo.options > 2 then
		filterCombo:show()

		if p_setFilterToData then
			filterCombo:setCurrentOptionByData(p_setFilterToData, true)
		end
	else
		filterCombo:hide()
	end
end

function updateChannelComboBox(choice)
	local data = choice:getCurrentOption().data
	local filter = {}

	if data == p_const.ALL then
		filter = p_receivedChannels
	else
		filter = p_comboBox[data]
	end

	p_channelFilter = filter
	p_setFilterToData = data

	showChannels(p_channelFilter)
end

function isWatching()
	return p_watching ~= nil
end

function getCameramanName()
	return p_watching
end

function _onCloseSpectatorWindow()
	if not p_watching then
		return
	end

	stopWatch()
end

function _onCloseHostWindow()
	if not p_hosting then
		return
	end

	stopHost()
end
