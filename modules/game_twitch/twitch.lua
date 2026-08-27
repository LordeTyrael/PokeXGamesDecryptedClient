-- chunkname: @/assets/modules/game_twitch/twitch.klua

local p_twitchWindow, p_messageWindow
local p_opCode = AdditionalExtendedIds.Twitch
local p_title, p_message

function init()
	e_styler = g_styler:fork("twitch")

	g_game.handleExtended(p_opCode, _onReceiveOpCode)

	p_twitchWindow = e_styler:createWidget("TwitchWindow", g_gameRootPanel)
	e_guarder = guarder.new(p_twitchWindow)

	e_guarder:connect(g_game, "onGameEnd", _hideAll)
end

function terminate()
	g_game.unhandleExtended(p_opCode, _onReceiveOpCode)
	_clear()
	e_guarder:destroy()
end

function _showWindow(servers)
	local serversCombobox = p_twitchWindow:rchild("server")

	serversCombobox:clearOptions()
	serversCombobox:addOption(tr("all"), "all")

	for _, server in ipairs(servers) do
		serversCombobox:addOption(server, server)
	end

	p_twitchWindow:show()
	p_twitchWindow:raise()
	p_twitchWindow:focus()
end

function hideWindow()
	p_twitchWindow:hide()
end

function _hideAll()
	hideWindow()
	_clear()
end

function _onReceiveOpCode(params)
	if params.action == "open_gamemaster" then
		_showWindow(params.servers)
	elseif params.action == "clear" then
		_clear()
	elseif params.action == "twitch" then
		p_message = params.message
		p_url = params.url

		getTopMenuButton():show()
	end
end

function openTwitch()
	local inFight = bit32.band(g_localPlayer:getStates(), 128) ~= 0

	if g_game.isAttacking() or inFight then
		modules.game_textmessage.displayStatusMessage(tr("For your safety, please stop attacking."))

		return
	end

	local function yesFunc()
		g_platform.openUrl(p_url)

		p_messageWindow = nil
	end

	local function noFunc()
		p_messageWindow = nil
	end

	p_messageWindow = UIMessageBox.displayYesNoBox("MessageBox", "xf128", p_message, yesFunc, noFunc)
end

function _clear()
	if p_messageWindow then
		emit(p_messageWindow, "onEscape")
	end

	getTopMenuButton():hide()
end

function getTopMenuButton()
	return modules.game_topmenu.getButton("twitchButton")
end

function send()
	local titlePt = p_twitchWindow:rchild("textTitlePt"):getText()
	local titleEn = p_twitchWindow:rchild("textTitleEn"):getText()
	local titleEs = p_twitchWindow:rchild("textTitleEs"):getText()
	local titlePl = p_twitchWindow:rchild("textTitlePl"):getText()
	local twitchURL = p_twitchWindow:rchild("twitchURL"):getText()

	if titlePt:len() == 0 or titleEn:len() == 0 or titleEs:len() == 0 or titlePl:len() == 0 or twitchURL:len() == 0 then
		g_game.displayErrorBox(tr("You must fill all fields before sending a twitch channel."))

		return
	end

	local server = p_twitchWindow:rchild("server"):getCurrentOption().data

	g_game.sendExtended(p_opCode, "send", server, titlePt, titleEn, titleEs, titlePl, twitchURL)
	hideWindow()
end

function sendClear()
	local server = p_twitchWindow:rchild("server"):getCurrentOption().data

	g_game.sendExtended(p_opCode, "clear", server)
	hideWindow()
end
