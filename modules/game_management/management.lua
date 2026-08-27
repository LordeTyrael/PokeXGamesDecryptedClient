-- chunkname: @/assets/modules/game_management/management.klua

local p_opCode = AdditionalExtendedIds.Management
local p_mainWindow
local p_commandsPerPage = 25
local p_totalPages
local p_currentPage = 1
local p_commandsSearch = {}
local p_allCommands = {}
local p_text = ""
local p_blockedPokemonsLineEdit, p_blockedPokemons, p_addPokemonButton, p_isTester
local p_pokemons = {}

function init()
	e_styler = g_styler:fork("management")

	e_styler:import("animations")
	e_styler:import("analyzer")

	p_mainWindow = e_styler:createWidget("ManagementWindow", g_gameRootPanel)
	e_tabBar = p_mainWindow:rchild("tabBar")
	p_blockedPokemonsLineEdit = p_mainWindow:rchild("value")
	p_blockedPokemons = p_mainWindow:rchild("actionsPanel")
	p_addPokemonButton = p_mainWindow:rchild("addPokemon")

	p_blockedPokemonsLineEdit:bindKeyPress("Enter", addPokemon)
	p_blockedPokemonsLineEdit:bindKeyPress("NumpadEnter", addPokemon)

	e_pageLabel = e_pageNavPanel:child("page")

	e_commandsTable:setTableContainer(e_commandsTableContainer)
	e_commandsTable:addHeader({
		{
			name = "command",
			width = "180sp",
			text = tr("Command")
		},
		{
			name = "description",
			width = "300sp",
			text = tr("Description")
		},
		{
			name = "example",
			width = "180sp",
			text = tr("Example")
		}
	})
	e_achievementsTable:setTableContainer(e_achievementsTableContainer)
	e_achievementsTable:addHeader({
		{
			width = "140sp",
			text = tr("Classification")
		},
		{
			width = "260sp",
			text = tr("Name")
		},
		{
			width = "260sp",
			text = tr("Date")
		}
	})
	g_game.handleExtended(p_opCode, onReceiveOpCode)

	e_eventGuarder = guarder.new()
	e_guarder = guarder.new(p_mainWindow, e_eventGuarder)

	e_guarder:connect(g_game, "onGameEnd", close)

	e_animationsButton = e_tabBar:rchild("animationsTabBarPanel")
end

function terminate()
	g_game.unhandleExtended(p_opCode, onReceiveOpCode)
	e_guarder:destroy()
end

function onReceiveOpCode(params)
	local action = params.action

	if action == "open-help" then
		p_isTester = params.isTester

		updatePokemonList(params.alreadyBlockedPokemon)
		populateAchievementsComboBox(params.achievements)
		updateAnimationTab()
		updateAnalyzerTab()
	elseif action == "update-blocked-pokemon" then
		updatePokemonList(params.alreadyBlockedPokemon)
	elseif action == "commands-startdata" then
		p_allCommands = {}
	elseif action == "commands-data" then
		setupCommandsList(params.commands)
	elseif action == "commands-finishdata" then
		setupCommandsList(params.commands)
		showManagementWindow()
	elseif action == "send-console" then
		sendConsoleCommand(params.command)
	end
end

function setupCommandsList(commands)
	for command in ivalues(commands) do
		table.insert(p_allCommands, command)
	end
end

function showManagementWindow()
	for i, command in ipairs(p_allCommands) do
		command.searchText = string.format("%s-%s-%s-%s", command.command, command.description, command.example, command.tag and command.tag or "")
	end

	loadCommands(p_allCommands, p_currentPage)
	p_mainWindow:raiseActivate()
end

function loadCommands(commandsList, currentPage)
	e_commandsTable:removeRows()

	p_totalPages = math.max(math.ceil(#commandsList / p_commandsPerPage), 1)

	local firstIndex = 1 + (currentPage - 1) * p_commandsPerPage
	local lastIndex = firstIndex + (p_commandsPerPage - 1)

	for i = firstIndex, lastIndex do
		local currentCommand = commandsList[i]

		if currentCommand then
			local data

			data = {
				{
					text = currentCommand.command,
					click = writeCommand
				},
				{
					text = currentCommand.description,
					click = writeCommand
				},
				{
					text = currentCommand.example,
					click = writeCommand
				}
			}

			local row = e_commandsTable:addRow(data)

			row.command = currentCommand.command
		else
			break
		end
	end

	_toggleNavButtons(p_currentPage, p_totalPages)
end

function close()
	p_mainWindow:hide()

	p_commandsSearch = {}
end

function onSearchTextChange(text)
	text = string.utf8lower(text)
	p_text = text

	if text == "" then
		loadCommands(p_allCommands, p_currentPage)

		return
	end

	p_commandsSearch = {}

	for command in ivalues(p_allCommands) do
		local commandSearchText = command.searchText and command.searchText:utf8lower() or ""

		if string.find(commandSearchText, text, 1, true) then
			table.insert(p_commandsSearch, command)
		end
	end

	p_currentPage = 1

	loadCommands(p_commandsSearch, p_currentPage)
end

function _toggleNavButtons(currentPage, pages)
	e_pageNavPanel:setVisible(pages > 1)
	e_pageNavPanel:child("firstPage"):setEnabled(currentPage > 1)
	e_pageNavPanel:child("prevPage"):setEnabled(currentPage > 1)
	e_pageNavPanel:child("nextPage"):setEnabled(pages > 1 and currentPage < pages)
	e_pageNavPanel:child("lastPage"):setEnabled(pages > 1 and currentPage < pages)
	e_pageLabel:setText(string.format(e_pageLabel.baseText, currentPage, pages))
end

function _onChangeWindowPage(changeTo)
	if changeTo == "first" then
		p_currentPage = 1
	elseif changeTo == "last" then
		p_currentPage = p_totalPages
	elseif changeTo == "prev" then
		p_currentPage = p_currentPage - 1
	elseif changeTo == "next" then
		p_currentPage = p_currentPage + 1
	end

	if p_text == "" then
		loadCommands(p_allCommands, p_currentPage)
	else
		loadCommands(p_commandsSearch, p_currentPage)
	end
end

function writeCommand(row, col, force)
	row = row or e_commandsTable:getSelectedRow()

	if not row then
		return
	end

	local textToSent = row.command

	modules.game_console.setActive(true)
	modules.game_console.setTextEditText(textToSent)
end

function removeAction(self)
	local index = self:getText():utf8lower()

	p_pokemons[index] = nil

	updatePokemonList()
end

function updatePokemonList(alreadyBlockedPokemon)
	local blockBoostTabBar = p_mainWindow:rchild("blockBoostTabBarPanel")

	if p_isTester then
		blockBoostTabBar:setVisible(false)

		return
	end

	blockBoostTabBar:setVisible(true)
	p_blockedPokemons:destroyChildren()

	if alreadyBlockedPokemon then
		p_pokemons = alreadyBlockedPokemon
	end

	for pokemon, _ in pairs(p_pokemons) do
		local pokemonLabel = e_styler:createWidget("BlockedPokemonsListLabel", p_blockedPokemons)

		pokemonLabel:setText(string.format("%s", pokemon):ucnonspaces())
	end
end

function addPokemon()
	local value = p_blockedPokemonsLineEdit:getText():utf8lower()

	p_blockedPokemonsLineEdit:clearText()

	if value then
		p_pokemons[value] = true

		updatePokemonList()
	end
end

function sendPokemonBlockedList()
	p_blockedPokemonsLineEdit:unfocus()
	g_game.sendExtended(p_opCode, "update-blocked-pokemon", p_pokemons)
end

function updateAnimationTab()
	e_animationsButton:setVisible(gameutil.isDevServer() and not p_isTester)
end

function updateAnalyzerTab()
	e_animationsButton:setVisible(g_game.isGM() and not p_isTester)
end

function populateAchievementsComboBox(achievements)
	e_achievementsComboBox:clearOptions()
	e_valueComboBox:clearOptions()
	e_achievementsTable:removeRows()

	if not achievements or table.empty(achievements) then
		return
	end

	for achieve, config in pairs(achievements) do
		e_achievementsComboBox:addOption(tr(achieve:ucnonspaces()), config)
	end
end

function populateAchievementsValueComboBox(data)
	e_valueComboBox:clearOptions()
	e_achievementsTable:removeRows()

	if not data then
		return
	end

	for value, config in pairs(data) do
		e_valueComboBox:addOption(tr(tostring(value):ucnonspaces()), config)
	end
end

function updateAchievements(data)
	e_achievementsTable:removeRows()

	if not data then
		return
	end

	for i, playerConfig in pairs(data) do
		local date = os.date("*t", playerConfig.timestamp)

		e_achievementsTable:addRow({
			{
				text = i
			},
			{
				text = playerConfig.name
			},
			{
				text = string.format("%02d/%02d/%04d - %02d:%02d:%02d", date.day, date.month, date.year, date.hour, date.min, date.sec)
			}
		})
	end
end

function copyPlayers()
	local children = e_achievementsTableContainer:getChildren()
	local textTable = {}

	for _, child in ipairs(children) do
		table.insert(textTable, child:getChildByIndex(2):getText())
	end

	local clipboardText = table.concat(textTable, ";")

	g_window.setClipboardText(clipboardText)
end

function sendConsoleCommand(text)
	if not modules.terminal then
		return
	end

	modules.terminal.writeCommand(text)
	modules.terminal.doCommand()
end
