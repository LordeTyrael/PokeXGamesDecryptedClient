-- chunkname: @/assets/modules/game_battlegrounds/battlegrounds.klua

local _onReceiveOpCode, _parseMaps, _parseGameScore, _parseGameInfo, _parseRank, _checkMapArrows, _resetMapSelection, _selectMap, _onSelectCategory, _populateTableRank, p_mainWindow, p_chooseMapPanel, p_prevMap, p_nextMap, p_previewMap, p_mapScreenshot, p_mapName, p_joinButton, p_leaveButton, p_gameWindow, p_safezoneLabel, p_survivorsLabel, p_nextSafezoneLabel, p_scoreTable, p_mapInfosPanel, p_maxDurationTime, p_playersOnLobby, p_mapSize
local p_opCode = AdditionalExtendedIds.Battlegrounds
local p_colorSafe = Color.fromAlias("pallet-green-idle")
local p_colorDanger = Color.fromAlias("pallet-red-idle")
local p_mapList = {}
local p_currentMap
local p_openGameInfo = false
local p_timerEventCancel, p_rankData
local p_gameData = {}

function init()
	e_styler = g_styler:fork("battlegrounds"):import("game"):import("rank")
	p_mainWindow = e_styler:createWidget("BattlegroundsWindow", g_gameRootPanel)
	p_chooseMapPanel = p_mainWindow:recursiveGetChildById("chooseMapPanel")
	p_prevMap = p_chooseMapPanel:getChildById("prevMap")
	p_nextMap = p_chooseMapPanel:getChildById("nextMap")
	p_previewMap = p_chooseMapPanel:getChildById("previewMap")
	p_mapScreenshot = p_previewMap:getChildById("screenshot")
	p_mapName = p_previewMap:getChildById("mapName")
	p_mapInfosPanel = p_mainWindow:recursiveGetChildById("mapInfos")
	p_maxDurationTime = p_mapInfosPanel:recursiveGetChildById("maxDurationTime")
	p_playersOnLobby = p_mapInfosPanel:recursiveGetChildById("playersOnLobby")
	p_mapSize = p_mapInfosPanel:recursiveGetChildById("mapSize")
	p_joinButton = p_mainWindow:recursiveGetChildById("joinButton")
	p_leaveButton = p_mainWindow:recursiveGetChildById("leaveButton")
	p_gameWindow = e_styler:createWidget("BattlegroundsGameInfo")

	p_gameWindow:setup(g_gameRootPanel:getChildById("gameRightPanel"))
	p_gameWindow:child("contentsScrollBar"):mergeStyle(OTMLNode.fromValue({
		["$on"] = {
			width = 0
		}
	}))
	p_gameWindow:close(true)

	p_safezoneLabel = p_gameWindow:recursiveGetChildById("safezoneLabel")
	p_survivorsLabel = p_gameWindow:recursiveGetChildById("survivorsLabel")
	p_nextSafezoneLabel = p_gameWindow:recursiveGetChildById("nextSafezoneLabel")
	p_scoreTable = p_gameWindow:recursiveGetChildById("scoreTable")
	p_rankWindow = e_styler:createWidget("BattlegroundsRank", g_gameRootPanel)
	p_categoryKills = p_rankWindow:recursiveGetChildById("categoryKills")
	p_categoryKDR = p_rankWindow:recursiveGetChildById("categoryKDR")
	p_categoryVictories = p_rankWindow:recursiveGetChildById("categoryVictories")
	p_categoryMatches = p_rankWindow:recursiveGetChildById("categoryMatches")
	p_rankTable = p_rankWindow:recursiveGetChildById("rankTable")
	p_rankHeader = p_rankWindow:recursiveGetChildById("rankHeader")
	p_categoriesRadioGroup = UIRadioGroup.create()

	p_categoriesRadioGroup:addWidget(p_categoryKills)
	p_categoriesRadioGroup:addWidget(p_categoryKDR)
	p_categoriesRadioGroup:addWidget(p_categoryVictories)
	p_categoriesRadioGroup:addWidget(p_categoryMatches)
	g_game.handleExtended(p_opCode, _onReceiveOpCode)

	e_guarder = guarder.new(p_mainWindow, p_gameWindow, p_rankWindow, p_categoriesRadioGroup)
	e_guarderEvents = guarder.new()

	e_guarder:connect(g_game, "onGameEnd", offline)
	e_guarder:connect(p_categoriesRadioGroup, "onSelectionChange", _onSelectCategory)
	p_categoriesRadioGroup:selectWidget(p_categoryKills)
end

function terminate()
	e_guarderEvents:destroy()
	e_guarder:destroy()
	g_game.unhandleExtended(p_opCode, _onReceiveOpCode)
end

function toggle()
	if getTopMenuButton():isOn() then
		close()
	elseif not p_openGameInfo then
		requestMapInfos()
	else
		open()
	end
end

function getTopMenuButton()
	return modules.game_topmenu.getButton("battlegroundsButton")
end

function close()
	p_mainWindow:hide()
	p_gameWindow:close(true)
	getTopMenuButton():setOn(false)
end

function open()
	if not p_openGameInfo then
		p_mainWindow:show()
		p_mainWindow:raise()
		p_mainWindow:focus()
	else
		p_gameWindow:open()
	end

	getTopMenuButton():setOn(true)
end

function offline()
	closeAll()
	getTopMenuButton():hide()

	p_openGameInfo = false
end

function closeAll()
	close()
	p_rankWindow:hide()
	p_gameWindow:close(true)
end

function _onReceiveOpCode(params)
	local action = params.action

	if action == "show-battlegrounds-button" then
		getTopMenuButton():mergeStyle(OTMLNode.fromTable({
			visible = true
		}))
	elseif action == "maps-info" then
		_parseMaps(params)
	elseif action == "game-score" then
		_parseGameScore(params)
	elseif action == "game-zone" then
		_parseGameZone(params)
	elseif action == "open-game-window" then
		_parseOpenGameWindow()
	elseif action == "general-rank" then
		_parseRank(params)
	end
end

function _parseOpenGameWindow()
	p_openGameInfo = true

	close()
	open()
end

function _parseGameScore(params)
	local score = params.score
	local survivors = params.survivors
	local survivorsTxt = p_survivorsLabel.baseText:format(survivors.cur, survivors.max)

	p_gameData.score = score
	p_gameData.survivors = survivors

	p_survivorsLabel:setText(survivorsTxt)
	p_scoreTable:destroyChildren()

	for i = 1, math.max(5, #score) do
		local player = score[i]
		local widget = e_styler:createWidget("ScoreTableRow", p_scoreTable)

		if player then
			local nameLabel = widget:recursiveGetChildById("name")

			nameLabel:setText(player.name)

			if player.dead then
				widget:check()
			elseif player.name:lower() == g_localPlayer:getName():lower() then
				widget:on()
			end

			widget:recursiveGetChildById("frag"):setText(player.kills)
		end
	end
end

function _parseGameZone(params)
	local zone = params.zone
	local safeZoneTxt = p_safezoneLabel.baseText:format(zone.cur, zone.max)

	p_safezoneLabel:setText(safeZoneTxt)
	_startTimer(zone.secsToSafe)
end

function _startTimer(secsToSafe)
	e_guarderEvents:releaseAll()

	local finishAtTime = os.time() + secsToSafe

	e_guarderEvents:cycleEvent(function()
		local secs = finishAtTime - os.time()

		if secs < 0 then
			e_guarderEvents:releaseAll()

			return
		end

		local nextSafeTxt = gameutil.convertTime(secs)
		local color = p_colorSafe

		if secs < 10 then
			color = p_colorDanger
		end

		p_nextSafezoneLabel:setText(nextSafeTxt)
		p_nextSafezoneLabel:setColor(color)
	end, 500)
end

function _resetMapSelection()
	p_currentMap = nil

	p_mapScreenshot:setImageSource(p_mapScreenshot.defaultImage)
	p_mapName:setText(p_mapName.defaultName)
	p_maxDurationTime:setText(p_maxDurationTime.defaultText)
	p_playersOnLobby:setText(p_playersOnLobby.defaultText)
	p_mapSize:setText(p_mapSize.defaultText)
end

function _checkMapArrows()
	local maxSize = #p_mapList

	if maxSize < p_currentMap + 1 then
		p_nextMap:disable()
	else
		p_nextMap:enable()
	end

	if p_currentMap == 1 then
		p_prevMap:disable()
	else
		p_prevMap:enable()
	end
end

function _selectMap(index)
	local info = p_mapList[index]

	if info then
		p_currentMap = index

		p_mapScreenshot:setImageSource("images/maps/" .. info.name)

		local name = info.name:capitalize()

		p_mapName:setText(name)
		p_maxDurationTime:setText(info.maxDurationTime)
		p_mapSize:setText(info.size)

		local playersOnLobby = p_playersOnLobby.baseText:format(info.playersOnLobby, info.maxPlayers)

		p_playersOnLobby:setText(playersOnLobby)
	end
end

function _parseGameInfo(zone, survivors, score)
	local safeZoneTxt = p_safezoneLabel.baseText:format(zone.cur, zone.max)
	local survivorsTxt = p_survivorsLabel.baseText:format(survivors.cur, survivors.max)
	local nextSafeTxt = gameutil.convertTime(zone.secsToSafe)

	p_safezoneLabel:setText(safeZoneTxt)
	p_survivorsLabel:setText(survivorsTxt)

	local color = p_colorSafe

	if zone.secsToSafe < 10 then
		color = p_colorDanger
	end

	p_nextSafezoneLabel:setText(nextSafeTxt)
	p_nextSafezoneLabel:setColor(color)
	p_scoreTable:destroyChildren()

	for i = 1, math.max(5, #score) do
		local player = score[i]
		local widget = e_styler:createWidget("ScoreTableRow", p_scoreTable)

		if player then
			local nameLabel = widget:recursiveGetChildById("name")

			nameLabel:setText(player.name)

			if player.dead then
				widget:check()
			elseif player.name:lower() == g_localPlayer:getName():lower() then
				widget:on()
			end

			widget:recursiveGetChildById("frag"):setText(player.kills)
		end
	end

	if not p_parsedGameInfo then
		close()

		p_parsedGameInfo = true

		open()
	end
end

function _parseMaps(params)
	p_mapList = params.maps

	_resetMapSelection()
	_selectMap(p_currentMap or 1)
	_checkMapArrows()
	close()

	p_openGameInfo = false

	p_joinButton:setVisible(not params.isInLobby)
	p_leaveButton:setVisible(params.isInLobby)
	open()
end

function _parseRank(params)
	p_rankData = params

	_populateTableRank()
	p_rankWindow:show()
	p_rankWindow:raise()
	p_rankWindow:focus()
end

function _onSelectCategory(self, widget)
	if p_rankData then
		_populateTableRank(widget.category)
	end
end

function _populateTableRank(category)
	category = category or "kills"

	local rank = p_rankData[category]

	p_rankTable:destroyChildren()
	p_rankHeader:getChildById("valueHeader"):setText(rank.header)

	local max = p_rankData and p_rankData.max or 50

	for i = 1, max do
		local player = rank.data[i]
		local widget = e_styler:createWidget("RankRow", p_rankTable)

		widget:recursiveGetChildById("position"):setText(i)

		if player then
			widget:recursiveGetChildById("name"):setText(player.name:capitalize())
			widget:recursiveGetChildById("value"):setText(player.value)
		end
	end
end

function gotoPrevMap()
	_selectMap(p_currentMap - 1)
	_checkMapArrows()
end

function gotoNextMap()
	_selectMap(p_currentMap + 1)
	_checkMapArrows()
end

function onMiniWindowClose()
	getTopMenuButton():setOn(false)
end

function onClickJoin()
	if p_currentMap then
		local map = p_mapList[p_currentMap]

		g_game.sendExtended(p_opCode, "join-map", map.name)
	end
end

function onClickLeave()
	if p_currentMap then
		g_game.sendExtended(p_opCode, "leave-map")
	end
end

function onClickRank()
	closeAll()
	requestRank()
end

function requestMapInfos()
	g_game.sendExtended(p_opCode, "request-maps-info")
end

function requestRank()
	g_game.sendExtended(p_opCode, "request-rank")
end

function isGameOpen()
	return p_openGameInfo
end
