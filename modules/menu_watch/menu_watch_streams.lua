-- chunkname: @/assets/modules/menu_watch/menu_watch_streams.klua

local _updateStreamsPreview, _rescheduleAutoRefreshStreamsList, _loadStream, _loginStreamAccount, p_loginStreamAccountTries
local p_refreshStreamAccountIntervalEndTime = 0
local p_refreshStreamPointsIntervalEndTime = 0
local p_streams, p_loadStreamsTries
local p_refreshStreamsIntervalEndTime = 0
local p_streamStartIndex = 0
local p_internalWeb

function initStreams()
	for i = 1, MAX_STREAMS_PREVIEW do
		local streamChannel = e_styler:createWidget("TVChannel", e_streamsContent)

		streamChannel:child("world"):hide()
	end

	p_internalWeb = g_internalGameWeb:newSession(e_guarder)
end

function enterStreams()
	p_internalWeb:connectProtocol()
	e_userPanel:hide()
	e_guarder:reacquire(e_userPanel, function()
		e_userPanel:show()
		modules.menu_background.hideMessage()
	end)
	_loginStreamAccount(true)
	requestStreamsList()
end

function leaveStreams()
	for streamPanel in ivalues(e_streamsContent:getChildren()) do
		streamPanel:off()
	end

	stopAutoRefreshStreamsList()
	stopAutoRefreshStreamAccount()
end

function requestStreamsList(retry)
	if retry then
		p_loadStreamsTries = p_loadStreamsTries + 1
	elseif g_clock.seconds() < p_refreshStreamsIntervalEndTime then
		_updateStreamsPreview(1)

		return
	else
		p_refreshStreamsIntervalEndTime = g_clock.seconds() + REFRESH_REQUEST_INTERVAL
		p_loadStreamsTries = 1

		e_guarderEvents:release("load-streams-list")
	end

	coroutine.try(function()
		local body, header = p_internalWeb:asyncGet("/api/twitch/linked/streams/online", true, {
			max_count = 100
		})
		local res = cjson.decode(body)

		p_streams = res.data

		_updateStreamsPreview(1)
	end, function(e)
		if p_loadStreamsTries < MAX_LOAD_TRIES then
			e_guarderEvents:rescheduleEvent("load-streams-list", function()
				requestStreamsList(true)
			end, LOAD_REQUEST_INTERVAL)
		else
			UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", tr("Error loading Stream channels: %s", getErrorMessage(e)))
			e_streamsContent:setText(tr("Could not load Stream channels."))
		end
	end)
end

function _rescheduleAutoRefreshStreamsList()
	e_guarderEvents:rescheduleEvent("refresh-streams-list", function()
		requestStreamsList()
	end, AUTO_REFRESH_INTERVAL * 1000)
end

function stopAutoRefreshStreamsList()
	e_guarderEvents:release("refresh-streams-list")
end

function _updateStreamsPreview(start)
	if not p_streams then
		return
	end

	start = math.clamp(start or 1, 1, #p_streams)
	p_streamStartIndex = start

	_rescheduleAutoRefreshStreamsList()

	if table.empty(p_streams) then
		e_streamsContent:setText(tr("No stream channels"))
		e_prevStreamsButton:disable()
		e_nextStreamsButton:disable()
	else
		e_streamsContent:setText("")
		e_prevStreamsButton:setEnabled(start > 1)
		e_nextStreamsButton:setEnabled(start + MAX_STREAMS_PREVIEW < #p_streams)
	end

	for i, streamPanel in ipairs(e_streamsContent:getChildren()) do
		_loadStream(streamPanel, i, start)
	end
end

function _loadStream(streamPanel, i, start)
	local stream = p_streams[i + start - 1]

	if stream then
		streamPanel.channel = stream

		streamPanel:child("name"):setText(stream.name)
		gameutil.formatWidgetTextWithDots(streamPanel:child("desc"), stream.desc)
		streamPanel:child("viewers"):setText(stream.viewers)

		local previewImage = streamPanel:child("previewMap")
		local image = previewImage:child("mapImage")
		local previewOverlay = streamPanel:child("previewOverlay")
		local previewOverlayLabel = streamPanel:rchild("loading")
		local highlightedImage = streamPanel:rchild("highlighted")

		previewOverlayLabel:setCustomState("loading", true)
		previewOverlay:uncheck()
		previewOverlay:unchange()
		highlightedImage:hide()
		previewImage:uncheck()
		previewImage:forwardTransitions()
		image:forwardTransitions()
		streamPanel:on()
		streamPanel:enable()
		e_guarder:rescheduleEvent("download-image-" .. i, function()
			local urlImage = stream.thumbnail_url:gsub("{width}", STREAM_IMAGE_WIDTH):gsub("{height}", STREAM_IMAGE_HEIGHT)

			downloadImage(urlImage, nil, function(filename, error)
				if filename then
					g_textures.updateTexture(filename)
					image:setImageSource(filename)
					previewOverlay:check()
					previewOverlay:setChanged(stream.highlighted)
					previewImage:check()
					highlightedImage:setVisible(stream.highlighted)
				elseif error then
					previewOverlayLabel:setText(tr("Error loading image..."))
				end

				previewOverlayLabel:setCustomState("loading", false)
			end, true)
		end, 100)
	else
		streamPanel:off()
	end
end

function nextStreams()
	if p_streams and p_streamStartIndex + MAX_STREAMS_PREVIEW < #p_streams then
		_updateStreamsPreview(p_streamStartIndex + MAX_STREAMS_PREVIEW)
		_rescheduleAutoRefreshStreamsList()
	end
end

function prevStreams()
	if p_streamStartIndex >= MAX_STREAMS_PREVIEW then
		_updateStreamsPreview(p_streamStartIndex - MAX_STREAMS_PREVIEW)
		_rescheduleAutoRefreshStreamsList()
	end
end

function _loginStreamAccount(force, retry)
	local streamAccount = g_account:getStreamAccount()

	if streamAccount then
		setupStreamAccount(streamAccount)
		rescheduleAutoRefreshStreamAccount()
		e_guarder:release(e_userPanel)

		return
	elseif retry then
		p_loginStreamAccountTries = p_loginStreamAccountTries + 1
	elseif not force and g_clock.seconds() < p_refreshStreamAccountIntervalEndTime then
		e_guarder:release(e_userPanel)

		return
	else
		p_loginStreamAccountTries = 1
		p_refreshStreamAccountIntervalEndTime = g_clock.seconds() + REFRESH_REQUEST_INTERVAL

		e_guarderEvents:release("load-stream-account")
	end

	coroutine.try(function()
		local body, header = p_internalWeb:asyncPost("/api/login", cjson.encode({
			username = tostring(g_account:getNumber()),
			password = g_account:getPassword()
		}))
		local res = cjson.decode(body)
		local twitchInfo = res.account and res.account.twitch

		if not twitchInfo or not twitchInfo.username or twitchInfo.username == "" then
			logoutStreamAccount()
			e_guarder:release(e_userPanel)

			return
		end

		local parsedAccount = {
			username = twitchInfo.username,
			points = twitchInfo.points,
			remainingWeeklyScore = twitchInfo.points_weekly_count_left
		}

		setupStreamAccount(parsedAccount)
		rescheduleAutoRefreshStreamAccount()
		e_guarder:release(e_userPanel)
	end, function(e)
		if p_loginStreamAccountTries < MAX_LOAD_TRIES then
			e_guarderEvents:rescheduleEvent("load-stream-account", function()
				_loginStreamAccount(nil, true)
			end, LOAD_REQUEST_INTERVAL)
		else
			e_guarder:release(e_userPanel)
			UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", tr("Error loading your Twitch account: %s", getErrorMessage(e)))
		end
	end)
end

function rescheduleAutoRefreshStreamAccount()
	if g_clock.seconds() >= p_refreshStreamPointsIntervalEndTime then
		refreshStreamAccount()
	end

	e_guarder:recycleEvent("refresh-stream-account", function()
		refreshStreamAccount()
	end, AUTO_REFRESH_INTERVAL * 1000)
end

function stopAutoRefreshStreamAccount()
	e_guarder:release("refresh-stream-account")
end

function refreshStreamAccount()
	p_refreshStreamPointsIntervalEndTime = g_clock.seconds() + AUTO_REFRESH_INTERVAL

	coroutine.try(function()
		local body, header = p_internalWeb:asyncGet("/api/twitch/points", true)
		local res = cjson.decode(body)
		local data = res.data

		setupStreamAccount({
			points = data.points,
			remainingWeeklyScore = data.points_weekly_count_left
		})
	end)
end

function setupStreamAccount(account)
	if not account then
		logoutStreamAccount()

		return
	end

	g_account:setStreamAccount(account)
	modules.menu_streamstore.setupUserProfile()
	modules.menu_streamstore.setupChestButtons()

	local streamAccount = g_account:getStreamAccount()

	e_streamsPanel:change()
	e_streamsPanel:rchild("userCoins"):setText(tr(streamAccount.points))
	e_streamsPanel:rchild("username"):setText(streamAccount.username)
end

function logoutStreamAccount()
	if g_states:getState() == "menu_streamstore" then
		g_states:setState("menu_watch")
	end

	e_streamsPanel:unchange()
	g_account:setStreamAccount(nil)
	stopAutoRefreshStreamAccount()
end

function onElementClickLoginLabel(widget, tag, id, url)
	if url == "loginTwitch" then
		showWaitingLinkAccountMessage()

		return true
	end
end

function showWaitingLinkAccountMessage()
	modules.menu_background.displayTextWindow(tr("Link your Twitch account"), WAITING_LINK_ACCOUNT_MESSAGE, function()
		_loginStreamAccount(true)
	end)
	g_platform.openUrl(LOGIN_SITE_LINK)
end

function getErrorMessage(e)
	local msg = ""

	if e:isError("HttpError", 400) then
		local body = cjson.decode(e:getMessage())

		if body.errors then
			for error in ivalues(body.errors) do
				msg = msg .. "\n" .. error
			end
		end
	else
		msg = tr("An internal error occurred.")
	end

	return msg
end
