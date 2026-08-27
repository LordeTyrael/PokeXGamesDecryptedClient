-- chunkname: @/assets/modules/game_house/house.klua

opCode = AdditionalExtendedIds.House

function init()
	g_game.handleExtended(opCode, onReceiveOpCode)

	e_styler = g_styler:fork()
	e_guarder = guarder.new()

	e_guarder:connect(g_game, "onGameEnd", onGameEnd)
	initInfoWindow()
	initHouseInterface()
	initHouseInviteLogs()
	initHouseItemLogs()
end

function terminate()
	g_game.unhandleExtended(opCode, onReceiveOpCode)
	terminateInfoWindow()
	terminateHouseInterface()
	closeHouseFilters()
	e_guarder:destroy()
end

function onGameEnd()
	hideInfoWindow()
	closeHouseWindow()
	closeInviteLogsWindow()
	closeItemLogsWindow()
	cleanHouseInfo()
	closeHouseFilters()
end

function hideWindows()
	hideInfoWindow()
end

function onReceiveOpCode(params)
	local action = params.action

	if action == "showHouseInformation" then
		onShowHouseInformation(params.houseName, params.owner, params.town, params.size, params.price, params.houseStats, params.houseId, params.paidUntil, params.currentBid, params.playerBidLimit, params.bidTimeLeft, params.nextAuctionSecs)
	elseif action == "houseList" then
		setupHouses(params.houses, params.first, params.last)
	elseif action == "houseInfo" then
		setupHouseInfo(params)
	elseif action == "houseInviteLogs" then
		setupHouseInviteLogs(params.logs, params.first, params.last)
	elseif action == "houseAccessLogs" then
		setupHouseAccessLogs(params.logs, params.first, params.last)
	elseif action == "houseActionLogs" then
		parseActionLogs(params.logs, params.first, params.last)
	elseif action == "houseActionLogItems" then
		parseItemsByActionLog(params.items, params.houseId, params.logIndex, params.first, params.last)
	elseif action == "insideHouse" then
		g_localPlayer:setInHouse(params.isInside)
	end
end
