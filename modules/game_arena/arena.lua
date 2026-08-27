-- chunkname: @/assets/modules/game_arena/arena.klua

local p_opcode = AdditionalExtendedIds.Arena
local _onReceiveOpcode, _changeServers, _showAvailableServers, _setPopulation, _getTopMenuButton
local p_populationStyles = {
	veryhigh = {
		color = "pallet-red-idle",
		disabledColor = "pallet-red-disabled",
		text = tr("Very high")
	},
	high = {
		color = "pallet-orange-idle",
		disabledColor = "pallet-orange-disabled",
		text = tr("High")
	},
	medium = {
		color = "pallet-yellow-idle",
		disabledColor = "pallet-yellow-disabled",
		text = tr("Medium")
	},
	low = {
		color = "pallet-green-idle",
		disabledColor = "pallet-green-disabled",
		text = tr("Low")
	}
}

function init()
	e_styler = g_styler:fork("arena")
	e_availableServers = e_styler:createWidget("AvailableServersWindow", g_gameRootPanel)
	e_guarder = guarder.new(e_availableServers)

	e_guarder:connect(g_game, "onGameEnd", closeTransferWindow)
	g_game.handleExtended(p_opcode, _onReceiveOpcode)
end

function terminate()
	g_game.unhandleExtended(p_opcode, _onReceiveOpcode)
	e_guarder:destroy()
end

function closeTransferWindow()
	_getTopMenuButton():off()
	e_availableServers:hide()
end

function requestArena()
	if e_availableServers:isVisible() then
		closeTransferWindow()
	else
		g_game.sendExtended(p_opcode, "request-servers")
	end
end

function _onReceiveOpcode(params)
	local action = params.action

	if action == "available-servers" then
		_showAvailableServers(params.servers)
	elseif action == "change-server" then
		_changeServers(params.port, params.encryptedIp)
	end
end

function _changeServers(port, encryptedIp)
	if port then
		g_loginCharacter.customPort = port
		g_loginCharacter.customEncryptedGameserverIp = g_crypt.base64Encode(encryptedIp)

		modules.menu_game.relogin()
	else
		g_loginCharacter.customPort = nil
		g_loginCharacter.customEncryptedGameserverIp = nil

		modules.menu_game.relogin()
	end
end

function _showAvailableServers(servers)
	local serversPanel = e_availableServers:rchild("serversPanel")

	serversPanel:destroyChildren()

	for server in ivalues(servers) do
		local widget = e_styler:createWidget("ServerButton", serversPanel)

		widget.serverId = server.serverId
		widget.serverName = server.serverName
		widget.serverType = server.serverType

		widget:rchild("name"):setText(server.serverName)
		widget:setEnabled(server.canTransfer)
		_setPopulation(widget, server.currentCapacity)
	end

	_getTopMenuButton():on()
	e_availableServers:raiseActivate()
end

function chooseServer(serverId, serverName, serverType)
	local function yesCallback()
		if serverType == "central" then
			g_game.sendExtended(p_opcode, "central-server")
		else
			g_game.sendExtended(p_opcode, "instant-transfer", serverId)
		end
	end

	g_game.displayYesNoBox(tr("Do you want to proceed to the %s server?", serverName), yesCallback, nil, true)
end

function _setPopulation(widget, currentCapacity)
	local capacityConfigs = p_populationStyles[currentCapacity]
	local lotationWidget = widget:rchild("lotation")

	if not capacityConfigs then
		lotationWidget:hide()

		return
	end

	lotationWidget:show()
	lotationWidget:setText(capacityConfigs.text)

	local color = lotationWidget:isEnabled() and capacityConfigs.color or capacityConfigs.disabledColor

	lotationWidget:setColor(color)
	lotationWidget:setIconColor(color)
end

function _getTopMenuButton()
	return modules.game_topmenu.getButton("arenaButton")
end
