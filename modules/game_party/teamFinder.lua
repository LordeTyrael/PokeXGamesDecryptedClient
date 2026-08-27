-- chunkname: @/assets/modules/game_party/teamFinder.klua

TeamFinder = {}

local p_teamFinderWindow, p_teamFinderDetailsTable, p_teamFinderPageNavPanel, p_teamFinderSearchPlayerName, p_teamFinderSearchFromLevel, p_teamFinderSearchToLevel, p_teamFinderSearchType, p_teamFinderSearchOptionsClan, p_teamFinderOptions
local p_teams = {}
local p_currentTeamFinderPage = 1
local p_lastTeamFinderPage = 1
local p_createPageState = 1
local p_createOptions = {}
local p_panelsByState = {}
local p_findOptions = {
	type = "all"
}
local p_typeNames = {
	dimensionalZone = "Dimensional Zone"
}
local p_teamWidgets = {}

function TeamFinder.init()
	e_styler:import("widgets/teamFinder")

	p_teamFinderWindow = e_styler:createWidget("TeamFinderWindow", g_gameRootPanel)
	p_teamFinderOptions = e_styler:createWidget("TeamFinderOptionsWindow", g_gameRootPanel)
	p_createTeamWindow = e_styler:createWidget("TeamFinderCreateWindow", g_gameRootPanel)
	p_teamFinderPageNavPanel = p_teamFinderWindow:rchild("pageNavPanel")
	p_teamsPanel = p_teamFinderWindow:rchild("contentPanel")
	p_generalFinderComboBox = p_teamFinderWindow:rchild("type")
	p_moreOptionsComboBox = p_teamFinderOptions:rchild("typeInput")
	p_panelsByState = {
		p_createTeamWindow:rchild("firstStagePanel"),
		p_createTeamWindow:rchild("secondStagePanel"),
		p_createTeamWindow:rchild("thirdStagePanel"),
		(p_createTeamWindow:rchild("secondStagePanel"))
	}

	e_guarder:acquireMany(p_teamFinderWindow, p_teamFinderOptions, p_createTeamWindow)
end

function TeamFinder.terminate()
	e_guarder:release(p_teamFinderWindow)
	e_guarder:release(p_teamFinderOptions)
	e_guarder:release(p_createTeamWindow)
end

function TeamFinder.onClickMoreOptions()
	p_teamFinderOptions:raiseActivate()
	p_moreOptionsComboBox:setCurrentOptionByData(p_generalFinderComboBox:getCurrentOption().data)
end

function TeamFinder.hideMoreOptions()
	p_teamFinderOptions:hide()
end

function TeamFinder.confirmMoreOptions()
	p_findOptions.showAllLevels = p_teamFinderOptions:rchild("levelRange"):isChecked()
	p_findOptions.showMyParties = p_teamFinderOptions:rchild("showMyParties"):isChecked()

	local size = p_teamFinderOptions:rchild("teamSize"):getValue()

	p_findOptions.size = size > 1 and size

	local type = p_teamFinderOptions:rchild("typeInput"):getCurrentOption().data

	p_findOptions.type = type

	if type == "dimensionalZone" then
		p_findOptions.dungeonName = p_teamFinderOptions:rchild("dungeon"):getCurrentOption().text
	else
		p_findOptions.dungeonName = nil
	end

	local textToSearch = p_teamFinderWindow:rchild("searchName"):getText()

	p_findOptions.name = textToSearch ~= "" and textToSearch

	local voiceOff = p_teamFinderOptions:rchild("voiceOff"):isChecked()
	local voiceOn = p_teamFinderOptions:rchild("voiceOn"):isChecked()

	if voiceOn and voiceOff then
		p_findOptions.voice = nil
	elseif voiceOn and not voiceOff then
		p_findOptions.voice = true
	else
		p_findOptions.voice = false
	end

	submitTeamFinderFilter()
	TeamFinder.hideMoreOptions()
end

function TeamFinder.openCreateTeamWindow()
	_resetCreatePage()
	_changeCreatePageStage(1, nil, true)

	local actualType = p_generalFinderComboBox:getCurrentOption().data

	if actualType ~= "all" then
		p_createTeamWindow:rchild("createInput"):setCurrentOptionByData(actualType)
	end

	p_createTeamWindow:raiseActivate()
end

function TeamFinder.onClickNext()
	_changeCreatePageStage(p_createPageState + 1)
end

function TeamFinder.confirmCreate()
	g_game.sendExtended(e_opCode, "team-finder-create", p_createOptions)
end

function TeamFinder.closeCreate()
	p_createTeamWindow:hide()
	_resetCreatePage()
end

function TeamFinder.onReceiveOpCode(params)
	local action = params.action

	if action == "hide-team-finder" then
		p_teamFinderWindow:hide()
	elseif action == "update-team-finder" then
		_parseUpdateTeam(params.team)
	elseif action == "update-team-finder-window" then
		_updateTeamFinderPage(params.currentPage, params.lastPage)
		_parseTeams(params.teams, params.findOpts)
	elseif action == "open-team-finder-window" then
		_updateTeamFinderPage(params.currentPage, params.lastPage)
		_parseTeams(params.teams, params.findOpts)
		p_teamFinderWindow:raiseActivate()
	elseif action == "remove-team-finder" then
		_removeTeam(params.partyId)
	elseif action == "team-finder-information" then
		if params.filter then
			_parseFilterInfos(params.infos)

			return true
		end

		_changeCreatePageStage(3, params.infos)
	elseif action == "team-finder-finish-create" then
		_changeCreatePageStage(5)
	else
		return false
	end

	return true
end

function onChangeGeneralType(data)
	if not p_moreOptionsComboBox then
		return
	end

	p_moreOptionsComboBox:setCurrentOptionByData(data)

	p_findOptions.type = data

	submitTeamFinderFilter()
end

function onChangeFilterType(widget, data)
	if not p_teamFinderOptions then
		return
	end

	local state = data == "dimensionalZone"

	if state then
		g_game.sendExtended(e_opCode, "team-finder-filter-information", data)
	end

	p_teamFinderOptions:rchild("dungeonLabel"):setVisible(state)
	p_teamFinderOptions:rchild("dungeon"):setVisible(state)
end

function changeDungeonOption(data)
	p_teamFinderOptions:rchild("teamSize"):setValue(data)
end

function openTeamFinderWindow()
	p_teamFinderWindow:raiseActivate()
	submitTeamFinderFilter()
end

function hideTeamFinderWindow()
	p_teamFinderWindow:hide()
	TeamFinder.closeCreate()
	TeamFinder.hideMoreOptions()
	getTopMenuButton():setOn(false)
	p_teamsPanel:destroyChildren()
end

function _updateTeamFinderPage(currentPage, lastPage)
	p_currentTeamFinderPage = currentPage
	p_lastTeamFinderPage = lastPage

	local pageWidget = p_teamFinderPageNavPanel:rchild("page")

	pageWidget:setText(string.format(pageWidget.baseText, currentPage, lastPage))
	pageWidget:getSiblingWidget("firstPage"):setEnabled(currentPage > 1)
	pageWidget:getSiblingWidget("prevPage"):setEnabled(currentPage > 1)
	pageWidget:getSiblingWidget("nextPage"):setEnabled(lastPage > 1 and currentPage < lastPage)
	pageWidget:getSiblingWidget("lastPage"):setEnabled(lastPage > 1 and currentPage < lastPage)
end

function _parseFilterInfos(infos)
	if infos.dungeons then
		local input = p_teamFinderOptions:rchild("dungeon")

		input:clearOptions()
		input:addOption(tr("All Dungeons"), 12)

		for _, dungeon in ipairs(infos.dungeons) do
			input:addOption(dungeon.title, dungeon.size)
		end
	end
end

function _startLoadCreateWindow()
	p_createTeamWindow:rchild("load"):show()
end

function _finishLoadCreateWindow()
	p_createTeamWindow:rchild("load"):hide()
end

function _resetCreatePage()
	for _, panel in ipairs(p_panelsByState) do
		panel:hide()
	end

	p_createTeamWindow:rchild("dungeonNameInput"):hide()
	p_createTeamWindow:rchild("dungeonNameLabel"):hide()
end

function _parseCreateOptions(stage)
	if stage == 1 then
		p_createOptions.name = p_createTeamWindow:rchild("titleInput"):getText()
		p_createOptions.description = p_createTeamWindow:rchild("descriptionInput"):getText()
		p_createOptions.type = p_createTeamWindow:rchild("createInput"):getCurrentOption().data
	elseif stage == 3 then
		p_createOptions.size = p_createTeamWindow:rchild("sizeInput").value

		if p_createOptions.type == "dimensionalZone" then
			p_createOptions.dungeonName = p_createTeamWindow:rchild("dungeonNameInput"):getText()
		else
			p_createOptions.dungeonName = nil
		end

		p_createOptions.voice = not p_createTeamWindow:rchild("voiceOff"):isChecked()
		p_createOptions.levelMin = p_createTeamWindow:rchild("levelMinInput").value
		p_createOptions.levelMax = p_createTeamWindow:rchild("levelMaxInput").value
	end
end

function _canGoToNextPage(page)
	if page == 2 then
		local text = p_createTeamWindow:rchild("titleInput"):getText()
		local textSize = #text

		if textSize <= 0 then
			UIMessageBox.displayOkBox("MessageBox", "xf071", tr("Your team needs a title."))

			return false
		end
	end

	return true
end

function _changeCreatePageStage(id, parseInfos, ignoreCheck)
	if not ignoreCheck and not _canGoToNextPage(id) then
		return
	end

	local nextButton = p_createTeamWindow:rchild("nextBtn")

	nextButton:show()
	nextButton:setOn(false)
	nextButton:setCustomState("loading", false)

	if id == 2 then
		_parseCreateOptions(p_createPageState)
		_startLoadCreateWindow()
		g_game.sendExtended(e_opCode, "team-finder-information", p_createOptions.type)
		nextButton:hide()
		nextButton:setCustomState("loading", true)
		p_panelsByState[1]:hide()
	elseif id == 3 then
		if _parseState(parseInfos) then
			p_panelsByState[2]:hide()
			nextButton:setOn(true)
		else
			TeamFinder.closeCreate()
			UIMessageBox.displayOkBox("MessageBox", "xf071", tr("There are no Dimensional Zones available on this server."))
		end
	elseif id == 4 then
		_parseCreateOptions(p_createPageState)
		nextButton:setCustomState("loading", true)
		nextButton:hide()
		TeamFinder.confirmCreate()
		p_panelsByState[3]:hide()
		TeamFinder.closeCreate()
	elseif id == 5 then
		UIMessageBox.displayOkBox("MessageBox", "xf129", tr("The team was successfully created."))
		openTeamFinderWindow()

		return
	end

	p_panelsByState[id]:show()

	p_createPageState = id
end

function _parseState(infos)
	local sizeInput = p_createTeamWindow:rchild("sizeInput")

	sizeInput:setOn(false)

	local size = infos.size

	if size then
		sizeInput:setMaximum(size)
		sizeInput:setValue(size)
	end

	local dungeons = infos.dungeons

	if dungeons then
		if table.empty(dungeons) then
			return false
		end

		sizeInput:setMinimum(size)
		sizeInput:setOn(true)

		for _, name in ipairs(infos.extraInputs) do
			p_createTeamWindow:rchild(name .. "Label"):show()
			p_createTeamWindow:rchild(name .. "Input"):show()
		end

		local input = p_createTeamWindow:rchild("dungeonNameInput")

		input:clearOptions()

		for _, dungeon in ipairs(dungeons) do
			input:addOption(dungeon.title, dungeon.size)
		end
	end

	return true
end

function TeamFinder:onSelectDungeon()
	local size = self:getParent():rchild("sizeInput")
	local data = self:getCurrentOption().data

	size:setMaximum(data)
	size:setMinimum(data)
	size:setValue(data)
end

function _parseUpdateTeam(team)
	local widget = p_teamWidgets[team.id]

	if not widget then
		_addTeamToFinderWindow(team)

		return
	end

	_updateTeamWidget(widget, team)
end

function _parseTeams(teams, findOpts)
	for _, team in ipairs(teams) do
		_addTeamToFinderWindow(team)
	end
end

function _updateTeamWidget(widget, team)
	_setWidgetOptions(widget, team)
	_setupTeamWidget(widget)
end

function _setWidgetOptions(widget, team)
	widget.playerCount = #team.members
	widget.maxPlayers = team.maxPlayers

	local options = team.options

	if options.dungeonName then
		widget.title = string.format("(%s)", tr(p_typeNames[options.type] or options.type:ucwords()) .. " - " .. options.dungeonName) .. " " .. options.name
	else
		widget.title = string.format("(%s)", tr(p_typeNames[options.type] or options.type:ucwords())) .. " " .. options.name
	end

	local ownerName, ownerClan, ownerLevel

	for _, member in ipairs(team.members) do
		if member.isLeader then
			ownerName = member.name
			ownerClan = member.clan
			ownerLevel = member.level
		end
	end

	local desc = string.format("%s - %s (%s)", ownerName, ownerClan, ownerLevel)

	widget.description = desc .. " " .. options.description
	widget.minLevel = options.levelMin
	widget.maxLevel = options.levelMax
	widget.needVoice = options.voice
	widget.ownerName = ownerName
	widget.hasIntent = team.hasIntent
	widget.partyId = team.id
end

function _addTeamToFinderWindow(team)
	if p_teamWidgets[team.id] then
		local oldWidget = p_teamWidgets[team.id]

		if not oldWidget:isDestroyed() then
			p_teamWidgets[team.id]:destroy()
		end

		p_teamWidgets[team.id] = nil
	end

	local widget = e_styler:createWidget("TeamFinderInfos", p_teamsPanel)

	p_teamWidgets[team.id] = widget

	_setWidgetOptions(widget, team)
	_setupTeamWidget(widget)
end

function _setupTeamWidget(widget)
	local playerCount = widget.playerCount
	local maxPlayers = widget.maxPlayers

	if playerCount == maxPlayers then
		widget:rchild("playersCountIcon"):setIconColor("#ab0f0f")
	elseif playerCount > maxPlayers / 2 then
		widget:rchild("playersCountIcon"):setIconColor("#ab920f")
	else
		widget:rchild("playersCountIcon"):setIconColor("#19e212")
	end

	if widget.title then
		widget:rchild("title"):setText(widget.title)
	end

	if widget.description then
		widget:rchild("details"):setText(widget.description)
	end

	widget:rchild("playersCount"):setText(string.format("%d/%d", playerCount, maxPlayers))
	widget:rchild("arrow"):setOn(widget.hasIntent)
end

function _onRightClick(widget, mousePos)
	local ownerName = widget.ownerName

	if ownerName ~= g_game.getCharacterName() then
		local menu = e_styler:createWidget("PopupMenu")

		menu:addOption(tr("Add %s to friends list", ownerName), function()
			g_game.addVip(ownerName)
		end)
		menu:addOption(tr("Message to %s", ownerName), function()
			g_game.openPrivateChannel(ownerName)
		end)
		menu:display(mousePos)
	end
end

function TeamFinder.onClickInfo(widget, mousePos, button)
	if button == MouseButton.Right then
		_onRightClick(widget, mousePos)

		return
	end

	local widgetState = not widget:isOn()

	widget:setOn(widgetState)

	local sizeValue = widget:rchild("teamSizeValue")

	widget:rchild("teamSize"):setOn(widgetState)
	sizeValue:setOn(widgetState)
	sizeValue:setText(widget.maxPlayers)

	local minLevelValue = widget:rchild("minLevelValue")

	widget:rchild("minLevel"):setOn(widgetState and widget.minLevel)
	minLevelValue:setOn(widgetState)
	minLevelValue:setText(widget.minLevel)

	local maxLevelValue = widget:rchild("maxLevelValue")

	widget:rchild("maxLevel"):setOn(widgetState)
	maxLevelValue:setOn(widgetState)
	maxLevelValue:setText(widget.maxLevel)

	local voiceIcon = widget:rchild("voiceIcon")

	widget:rchild("needVoice"):setOn(widgetState)
	voiceIcon:setOn(widgetState)

	if not widget.needVoice then
		voiceIcon:setIconColor("#ab0f0f")
	else
		voiceIcon:setIconColor("#19e212")
	end
end

function onClickJoinButton(widget)
	local parent = widget:getParent()

	if widget:isOn() then
		_sendRevokeJoinParty(parent.partyId)

		return
	end

	if parent.needVoice then
		local function yesCb()
			g_platform.openUrl(DISCORD_URL)
		end

		g_game.displayYesNoBox(tr("This party needs a voice chat. Do you want to join our Discord server?"), yesCb, nil, true)
	end

	_sendJoinParty(parent.partyId)
end

function submitTeamFinderFilter(page)
	local page = page or p_currentTeamFinderPage

	p_teamsPanel:destroyChildren()
	g_game.sendExtended(e_opCode, "team-finder-filter", page, p_findOptions)
end

function changeFinderPage(str)
	local page = 1

	if str == "next" then
		page = p_currentTeamFinderPage + 1
	elseif str == "prev" then
		page = p_currentTeamFinderPage - 1
	elseif str == "last" then
		page = p_lastTeamFinderPage
	end

	page = math.clamp(page, 1, p_lastTeamFinderPage)

	submitTeamFinderFilter(page)
end

function refresh()
	e_guarder:rescheduleEvent("search-playername", function()
		submitTeamFinderFilter()
	end, 500)
end

function _removeTeam(partyId)
	local party = p_teamWidgets[partyId]

	if party then
		party:destroy()

		p_teamWidgets[partyId] = nil
	end
end

function _sendJoinParty(partyId)
	g_game.sendExtended(e_opCode, "team-finder-join", partyId)
end

function _sendRevokeJoinParty(partyId)
	g_game.sendExtended(e_opCode, "team-finder-revoke", partyId)
end

function _sendAcceptIntent(name)
	g_game.sendExtended(e_opCode, "team-finder-accept-intent", name)
end

function _sendRejectIntent(name)
	g_game.sendExtended(e_opCode, "team-finder-reject-intent", name)
end
