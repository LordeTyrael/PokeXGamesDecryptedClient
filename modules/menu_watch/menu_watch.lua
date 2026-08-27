-- chunkname: @/assets/modules/menu_watch/menu_watch.klua

local p_channels = {}
local p_channelsMapInfo = {}
local p_totalChannels, p_currentChannel, p_loadTries
local p_currentStart = 0
local p_lastRequestId = 0
local p_refreshIntervalEndTime = 0
local p_worlds = {}

function init()
	e_styler = g_styler:fork("menu_watch")
	e_menu = e_styler:createWidget("MenuWatch", g_rootWidget)

	e_channelsPanel:bindKeyPress("Left", prevChannels)
	e_channelsPanel:bindKeyPress("Right", nextChannels)

	for i = 1, MAX_CHANNELS_PREVIEW do
		local tvChannel = e_styler:createWidget("TVChannel", e_channelsPanel)
		local mapView = tvChannel:rchild("mapView")

		mapView:setViewMode(0)
		mapView:setMultifloor(true)
		mapView:setAutoViewMode(false)
		mapView:setDrawEffects(false)
		mapView:setDrawMissiles(false)
		mapView:setDrawNames(false)
		mapView:setDrawHealthBars(false)
		mapView:setDrawTexts(false)
		mapView:setPlaySounds(false)
		mapView:setVisibleDimension({
			height = 11,
			width = 15
		})
		mapView:setKeepAspectRatio(true)
		mapView:setDrawLights(true)
		mapView:setMinimumAmbientLight(0.75)
	end

	e_guarderEvents = guarder.new()
	e_guarder = guarder.new(e_guarderEvents, e_menu)

	initStreams()
	g_states:refreshState("menu_watch")
end

function terminate()
	p_channels = {}

	e_guarder:destroy()
end

function enter()
	if g_app.isMobile() and not g_settings.get("show-tv-on-login") then
		g_settings.set("show-tv-on-login", true)
	end

	p_currentChannel = nil

	updateWorlds()
	modules.menu_navbar.show()
	modules.menu_background.show()
	modules.menu_background.displayLoadMessage(tr("Trying to load your Twitch account..."))
	e_menu:on()

	for i, channelPanel in ipairs(e_menu:child("channelsPanel"):getChildren()) do
		channelPanel:off()
	end

	e_navBar:hide()
	e_prevButton:hide()
	e_nextButton:hide()
	e_guarder:reacquire(e_navBar, function()
		e_navBar:show()
		e_prevButton:show()
		e_nextButton:show()
	end)
	e_streamsContent:setText(tr("Loading streams..."))
	e_channelsPanel:setText(tr("Loading channels..."))
	enterStreams()
	requestChannelList()

	return 500
end

function leave()
	e_guarderEvents:releaseAll()

	if g_app.isMobile() then
		e_menu:focus()
	end

	e_menu:off()
	e_menu:child("prevChannels"):disable()
	e_menu:child("nextChannels"):disable()

	p_channelsMapInfo = {}

	for channelPanel in ivalues(e_channelsPanel:getChildren()) do
		channelPanel:off()

		if channelPanel.requestId then
			g_http:cancel(channelPanel.requestId)
		end
	end

	if e_requestId then
		g_http:cancel(e_requestId)
	end

	leaveStreams()

	return 500
end

function requestChannelList(refresh, auto, retry)
	if not refresh and not auto then
		if not retry then
			p_loadTries = 1
		else
			p_loadTries = p_loadTries + 1
		end
	end

	if refresh then
		if g_clock.seconds() < p_refreshIntervalEndTime then
			filterChannels()

			return
		else
			p_refreshIntervalEndTime = g_clock.seconds() + REFRESH_REQUEST_INTERVAL

			if not auto then
				stopAutoRefresh()
			end
		end
	end

	if e_requestId then
		g_http:cancel(e_requestId)
	end

	e_requestId = g_http:get("/api/community/tvs", function(status)
		if status == HttpStatus.OperationAborted then
			return
		end

		if status == HttpStatus.Ok then
			local body = g_http:getBodyFromReceivedRequest(e_requestId)

			refreshChannelList(cjson.decode(body).tvs)
			e_guarder:release(e_navBar)
		elseif refresh then
			e_guarder:release(e_navBar)

			e_requestId = nil

			return
		elseif p_loadTries < MAX_LOAD_TRIES then
			e_guarderEvents:rescheduleEvent("load-tvs", function()
				requestChannelList(nil, nil, true)
			end, LOAD_REQUEST_INTERVAL)
		else
			e_channelsPanel:setText(tr("Could not load TV channels. (Error %d)", status))
		end

		e_guarder:release(e_navBar)

		e_requestId = nil
	end)
end

function refreshChannelList(channels)
	if not channels then
		return
	end

	p_worlds = _.clone(WORLDS)

	for __, channel in ipairs(channels) do
		if not _.include(p_worlds, channel.world) then
			p_worlds[#p_worlds + 1] = channel.world
		end
	end

	modules.menu_gamewatch.sortChannelsByFavorite(channels)

	p_channels = channels
	p_totalChannels = channels
	p_channelsMapInfo = {}

	updateWorlds()

	if g_states:getState() == "menu_gamewatch" then
		modules.menu_gamewatch.updateChannelList(p_totalChannels)
	end
end

function updateWorlds()
	if #WORLDS > #p_worlds then
		p_worlds = _.clone(WORLDS)
	end

	local lastOption = getCurrentWorld()

	e_worldCombo:clearOptions()
	e_worldCombo:addOption(tr("All"), "all")
	table.sort(p_worlds, function(a, b)
		return a < b
	end)

	for world in values(p_worlds) do
		e_worldCombo:addOption(world:capitalize(), world)
	end

	modules.menu_gamewatch.updateWorlds(p_worlds)

	if lastOption then
		e_worldCombo:setCurrentOptionByData(lastOption, true)
	else
		filterChannels()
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
	modules.menu_gamewatch.setCurrentWorld(data)
	filterChannels()
end

function onClickRemoveFavorite(self)
	removeFavorite(self:getSiblingWidget("name"):getText())
end

function removeFavorite(name)
	local function yesCb()
		modules.menu_gamewatch.removeFavorite(name)
		modules.menu_gamewatch.sortChannelsByFavorite(p_totalChannels)
		filterChannels()
	end

	g_game.displayYesNoBox(tr("Are you sure you want to remove %s from your favorites?", name), yesCb, nil, true)
end

function filterChannels()
	if not p_totalChannels or g_game.isWatching() then
		return
	end

	local world = getCurrentWorld() or "all"
	local filteredList = {}
	local filterText = e_filter:getText():utf8lower()

	for channel in ivalues(p_totalChannels) do
		local visible = world == "all" or channel.world == world

		visible = visible and (channel.name:utf8lower():find(filterText, nil, true) or channel.desc:utf8lower():find(filterText, nil, true))

		if visible then
			filteredList[#filteredList + 1] = channel
		end
	end

	p_channels = filteredList

	updateChannelsPreview(0)
end

function rescheduleAutoRefresh()
	e_guarderEvents:rescheduleEvent("refresh-channel-list", function()
		requestChannelList(true, true)
	end, AUTO_REFRESH_INTERVAL * 1000)
end

function stopAutoRefresh()
	e_guarderEvents:release("refresh-channel-list")
end

function updateChannelsPreview(start)
	p_lastRequestId = p_lastRequestId + 1
	start = math.clamp(start or 0, 0, #p_channels)
	p_currentStart = start

	rescheduleAutoRefresh()

	if #p_channels == 0 then
		e_channelsPanel:setText(tr("No TV channels"))
		e_prevButton:disable()
		e_nextButton:disable()

		for i, channelPanel in ipairs(e_channelsPanel:getChildren()) do
			if channelPanel.requestId then
				g_http:cancel(channelPanel.requestId)
			end

			e_guarderEvents:release(string.format("load-panel-%d", i))
			channelPanel:off()
		end

		return
	end

	e_channelsPanel:setText("")
	e_prevButton:setEnabled(start > 0)
	e_nextButton:setEnabled(start + MAX_CHANNELS_PREVIEW < #p_channels)

	for i, channelPanel in ipairs(e_channelsPanel:getChildren()) do
		_loadChannel(channelPanel, i, start)
	end
end

function getChannels()
	return p_totalChannels
end

function nextChannels()
	if p_channels and p_currentStart + MAX_CHANNELS_PREVIEW < #p_channels then
		updateChannelsPreview(p_currentStart + MAX_CHANNELS_PREVIEW)
		rescheduleAutoRefresh()
	end
end

function prevChannels()
	if p_currentStart >= MAX_CHANNELS_PREVIEW then
		updateChannelsPreview(p_currentStart - MAX_CHANNELS_PREVIEW)
	end
end

function watchChannel(channel, reset)
	if channel.link then
		g_platform.openUrl(channel.link)

		return
	end

	if not g_states:isStateReady() or p_currentChannel and p_currentChannel.id == channel.id then
		return
	end

	G.watchPassword = ""

	if channel.has_password == 1 then
		local passwordWindow

		local function okCallback(channelPassword)
			G.watchPassword = channelPassword

			rescheduleAutoRefresh()
			_watchChannel(channel, reset)
		end

		local function cancelCallback()
			rescheduleAutoRefresh()
		end

		passwordWindow = UIInputBox.displayTextInputBox("InputBox", tr("Watch Channel"), tr("Channel password") .. "...", okCallback, cancelCallback, nil, nil, true)

		if g_app.isMobile() then
			e_guarderEvents:addEvent(function()
				passwordWindow:focus()
				passwordWindow:setDestroyOnLoseFocus(true)
			end)
		else
			passwordWindow:setDestroyOnLoseFocus(true)
		end

		stopAutoRefresh()
	else
		rescheduleAutoRefresh()
		_watchChannel(channel, reset)
	end
end

function nextChannel()
	if not p_currentChannel then
		return
	end

	local index = table.find(p_channels, p_currentChannel) + 1
	local channel = p_channels[index]

	if channel then
		watchChannel(channel, true)
	end
end

function prevChannel()
	if not p_currentChannel then
		return
	end

	local index = table.find(p_channels, p_currentChannel) - 1
	local channel = p_channels[index]

	if channel then
		watchChannel(channel, true)
	end
end

function _watchChannel(channel, reset)
	p_currentChannel = channel

	modules.menu_gamewatch.setWatchHoster(channel)

	if reset then
		modules.menu_gamewatch.setChangingChannel(true)
		g_states:resetState("menu_gamewatch")
	else
		g_states:pushState("menu_gamewatch")
	end
end

function _loadChannel(channelPanel, i, start)
	if channelPanel.requestId then
		g_http:cancel(channelPanel.requestId)
	end

	local channel = p_channels[i + start]

	if channel then
		channelPanel.channel = channel

		local channelName = channelPanel:child("name")

		channelName:setText(channel.name)
		gameutil.formatWidgetTextWithDots(channelPanel:child("desc"), channel.desc)
		channelPanel:child("favorite"):setVisible(modules.menu_gamewatch.isChannelFavorited(channel.name))
		channelPanel:child("viewers"):setText(channel.viewers)

		local world = channelPanel:child("world")

		if channel.world then
			world:setVisible(true)
			world:setText(channel.world:capitalize())
		else
			world:setVisible(false)
		end

		local previewMap = channelPanel:child("previewMap")
		local previewMapImage = previewMap:child("mapImage")
		local previewOverlay = channelPanel:child("previewOverlay")
		local previewOverlayLabel = previewOverlay:child("loading")

		previewMap:unchange()
		previewMap:uncheck()
		previewOverlay:uncheck()
		channelPanel:on()
		channelPanel:enable()

		if channel.has_password == 1 then
			if channelPanel.requestId then
				g_http:cancel(channelPanel.requestId)
			end

			e_guarderEvents:release(string.format("load-panel-%d", i))
			previewOverlay:check()
			previewMap:change()
			previewMap:forwardTransitions()
			previewMapImage:forwardTransitions()
		elseif p_channelsMapInfo[channel.id] then
			if channelPanel.lastChannelId and channelPanel.lastChannelId == channel.id then
				previewOverlay:check()
				previewMap:check()
			else
				local msg = InputMessage.create()

				msg:setBuffer(p_channelsMapInfo[channel.id])

				local restoreProtocolVersion = g_game.getProtocolVersion()
				local protocolVersion = msg:getU16()

				g_game.setProtocolVersion(protocolVersion)
				msg:getU8()

				local pos = msg:getPosition()

				g_map.clean()

				local ok, err = pcall(ProtocolGame.setMapDescription, msg, pos.x - 8, pos.y - 6, pos.z, 18, 14)

				g_game.setProtocolVersion(restoreProtocolVersion)

				if not ok then
					previewOverlayLabel:setCustomState("loading", false)
					previewOverlayLabel:setText(tr("Error loading map", 2))
					lError(err)
				else
					local mapView = previewMap:child("mapView")

					mapView:setCameraPosition(pos)
					mapView:renderToWidget(previewMapImage)
					previewOverlay:check()
					previewMap:check()
					g_map.clean()
				end
			end
		else
			previewMap:forwardTransitions()
			previewMapImage:forwardTransitions()
			previewOverlayLabel:setCustomState("loading", true)

			channel.loadTries = 0

			function channel.loadFunc()
				_loadChannelContent(channelPanel, i, channel)
			end

			e_guarderEvents:rescheduleEvent(string.format("load-panel-%d", i), channel.loadFunc, CHANNEL_LOAD_DELAY + CHANNEL_LOAD_INTERVAL * (i - 1))
		end

		channelPanel.lastChannelId = channel.id
	else
		channelPanel:off()
		e_guarderEvents:release(string.format("load-panel-%d", i))
	end
end

function _loadChannelContent(channelPanel, i, channel)
	local channelReq

	channelReq = g_http:get("/api/community/tvmap/" .. channel.id, function(status)
		local lastChannelReq = channelPanel.requestId

		channelPanel.requestId = nil

		if status == HttpStatus.ClientDisconnect or status == HttpStatus.OperationAborted or channelReq ~= lastChannelReq or channelPanel.channel.id ~= channel.id or g_game.isOnline() or not e_menu or not e_menu:isOn() then
			return
		end

		local pos
		local body = ""
		local received = status == HttpStatus.Ok

		if received then
			body = g_http:getBodyFromReceivedRequest(channelReq)
			pos = _loadChannelMap(body)
		end

		local previewOverlay = channelPanel:child("previewOverlay")

		if not pos then
			channel.loadTries = channel.loadTries + 1

			if not received or channel.loadTries > CHANNEL_LOAD_MAX_TRIES then
				local previewOverlayLabel = previewOverlay:child("loading")

				previewOverlayLabel:setCustomState("loading", false)

				local err

				if received then
					err = tr("Error loading map")
				elseif status == HttpStatus.InternalServerError then
					err = tr("Channel closed")

					channelPanel:disable()
				else
					err = string.format("%s (%d)", tr("No connection"), status)
				end

				previewOverlayLabel:setText(err)
			else
				e_guarderEvents:rescheduleEvent(string.format("load-panel-%d", i), channel.loadFunc, CHANNEL_LOAD_RETRY_DELAY)
			end

			return
		end

		p_channelsMapInfo[channel.id] = body

		e_guarderEvents:rescheduleEvent(string.format("clear-cache-channel-%d", channel.id), function()
			p_channelsMapInfo[channel.id] = nil
		end, CHANNEL_MAP_CACHE_TIME)

		local previewMap = channelPanel:child("previewMap")
		local mapView = previewMap:child("mapView")

		mapView:setCameraPosition(pos)
		mapView:renderToWidget(previewMap:child("mapImage"))
		previewOverlay:check()
		previewMap:check()
		g_map.clean()
	end)
	channelPanel.requestId = channelReq
end

function _loadChannelMap(body)
	if string.len(body) == 0 then
		return
	end

	local msg = InputMessage.create()

	msg:setBuffer(body)

	local restoreProtocolVersion = g_game.getProtocolVersion()
	local protocolVersion = msg:getU16()

	g_game.setProtocolVersion(protocolVersion)

	local opcode = msg:getU8()

	if opcode ~= 100 then
		lError("unknown tv map opcode " .. opcode)

		return
	end

	local pos = msg:getPosition()

	g_map.clean()

	local ok, err = pcall(ProtocolGame.setMapDescription, msg, pos.x - 8, pos.y - 6, pos.z, 18, 14)

	g_game.setProtocolVersion(restoreProtocolVersion)

	if not ok then
		lWarning(err)

		return
	end

	return pos
end
