-- chunkname: @/assets/modules/game_tg/public_resets.klua

local _getResetList, _setupClansComboBox, _setupCategoriesComboBox, _populatePokemons, _requestPublicResetsList, p_publicResetsTable, p_publicResetsTableScroll, p_publicResetsSearchEdit, p_clansComboBoxFilter, p_pageNavPanel
local p_publicResetList = {}
local p_currentList = {}
local p_resetsPerPage = 40
local p_currentPage = 1
local p_clans = {
	{
		showAllClans = true,
		name = tr("All Clans"),
		image = gameutil.getClanImage()
	},
	{
		name = "Gardestrike",
		image = gameutil.getClanImage("Gardestrike")
	},
	{
		name = "Ironhard",
		image = gameutil.getClanImage("Ironhard")
	},
	{
		name = "Malefic",
		image = gameutil.getClanImage("Malefic")
	},
	{
		name = "Naturia",
		image = gameutil.getClanImage("Naturia")
	},
	{
		name = "Orebound",
		image = gameutil.getClanImage("Orebound")
	},
	{
		name = "Psycraft",
		image = gameutil.getClanImage("Psycraft")
	},
	{
		name = "Raibolt",
		image = gameutil.getClanImage("Raibolt")
	},
	{
		name = "Seavell",
		image = gameutil.getClanImage("Seavell")
	},
	{
		name = "Volcanic",
		image = gameutil.getClanImage("Volcanic")
	},
	{
		name = "Wingeon",
		image = gameutil.getClanImage("Wingeon")
	}
}

function initPublicResets()
	p_publicResetsTable = e_publicResetsWindow:rchild("newPublicResetsTable")
	p_publicResetsTableScroll = e_publicResetsWindow:rchild("newPublicResetsTableScrollBar")
	p_pageNavPanel = e_publicResetsWindow:rchild("pageNavPanel")
	p_publicResetsSearchEdit = e_publicResetsWindow:rchild("searchPublicResets")
	p_clansComboBoxFilter = e_publicResetsWindow:rchild("clansBox")

	_setupClansComboBox()

	local function onClickHeader()
		changePage("first")
	end

	e_guarder:addEvent(function()
		p_publicResetsTable:addHeader({
			{
				width = "22%",
				name = "popularity",
				text = tr("Popularity"),
				onClick = onClickHeader
			},
			{
				width = "38%",
				name = "name",
				text = tr("Reset Name"),
				onClick = onClickHeader
			},
			{
				width = "20%",
				name = "owner",
				text = tr("Creator"),
				onClick = onClickHeader
			},
			{
				width = "20%",
				name = "category",
				text = tr("Category"),
				onClick = onClickHeader
			}
		})
		p_publicResetsTable:toggleHeaderSorting(false)
		p_publicResetsTable:setSorting(1)
	end)
	e_publicResetsWindow:bindKeyPress("Up", function()
		p_publicResetsTable:getTableData():focusPreviousChild(FocusReason.Keyboard)
	end)
	e_publicResetsWindow:bindKeyPress("Down", function()
		p_publicResetsTable:getTableData():focusNextChild(FocusReason.Keyboard)
	end)
	e_publicResetsWindow:bindKeyPress("Home", function()
		p_publicResetsTable:getTableData():focusChild(p_publicResetsTable:getTableData():getFirstChild())
	end)
	e_publicResetsWindow:bindKeyPress("End", function()
		p_publicResetsTable:getTableData():focusChild(p_publicResetsTable:getTableData():getLastChild())
	end)
	p_publicResetsSearchEdit:focus()
	e_publicResetsWindow:bindKeyPress("Tab", function()
		if not p_publicResetsSearchEdit:isFocused() then
			p_publicResetsSearchEdit:focus()
		end
	end)
end

function cleanPublicResetsVariables()
	p_publicResetList = {}
	p_currentList = nil
	p_currentPage = 1
end

function onNewPublicResetVisibilityChange(visible)
	if visible then
		_requestPublicResetsList()
	end
end

function _requestPublicResetsList()
	g_game.sendExtended(e_opcode, "request-public-resets-list")
end

function startReceivePublicResetsList()
	p_publicResetList = {}
	p_currentList = nil
end

function parsePublicResetsList(resets)
	for _, reset in ipairs(resets) do
		table.insert(p_publicResetList, reset)
	end
end

function finishReceivePublicResetsList()
	table.sort(p_publicResetList, function(a, b)
		return a.popularity > b.popularity
	end)

	for i, reset in ipairs(p_publicResetList) do
		reset.popularity = i
		reset.searchText = (reset.clan .. "-" .. reset.name .. "-" .. reset.owner .. "-" .. reset.category):utf8lower()
	end

	updatePublicResetsTableRows()
	changePage("", true)
end

function changePage(changeTo, dontNeedUpdateRows)
	local rowsLength = p_currentList and #p_currentList or #p_publicResetList
	local totalPages = math.max(math.ceil(rowsLength / p_resetsPerPage), 1)

	p_currentPage = math.clamp(p_currentPage, 1, totalPages)

	if changeTo == "first" then
		p_currentPage = 1
	elseif changeTo == "last" then
		p_currentPage = totalPages
	elseif changeTo == "next" then
		p_currentPage = p_currentPage + 1
	elseif changeTo == "prev" then
		p_currentPage = p_currentPage - 1
	end

	local pageWidget = p_pageNavPanel:rchild("page")

	pageWidget:setText(string.format(pageWidget.baseText, p_currentPage, totalPages))
	pageWidget:getSiblingWidget("firstPage"):setEnabled(p_currentPage > 1)
	pageWidget:getSiblingWidget("prevPage"):setEnabled(p_currentPage > 1)
	pageWidget:getSiblingWidget("nextPage"):setEnabled(totalPages > 1 and totalPages > p_currentPage)
	pageWidget:getSiblingWidget("lastPage"):setEnabled(totalPages > 1 and totalPages > p_currentPage)

	p_pageNavPanel.page = p_currentPage

	p_publicResetsTableScroll:reset()

	if not dontNeedUpdateRows then
		updatePublicResetsTableRows()
	end
end

function _getResetList(needSetupPages)
	if p_publicResetsTable:getSortColumn() <= 0 then
		return p_publicResetList
	end

	local text = string.trim(string.utf8lower(p_publicResetsSearchEdit:getText()))
	local clanComboBox = p_clansComboBoxFilter:getCurrentOption().data

	p_clansComboBoxFilter:setIconSource(clanComboBox.image)

	local rows = {}

	for _, row in ipairs(p_publicResetList) do
		if (#text == 0 or string.find(row.searchText or "", text, 1, true)) and (clanComboBox.showAllClans or row.clan == clanComboBox.name:lower()) then
			table.insert(rows, row)
		end
	end

	local sortFunc
	local sortType = p_publicResetsTable:getSortType()
	local columnName = p_publicResetsTable:getSortColumnName()

	if sortType == TABLE_SORTING_ASC then
		function sortFunc(a, b)
			if type(a[columnName]) == "number" then
				return a[columnName] < b[columnName]
			else
				return a[columnName]:lower() < b[columnName]:lower()
			end
		end
	else
		function sortFunc(a, b)
			if type(a[columnName]) == "number" then
				return a[columnName] > b[columnName]
			else
				return a[columnName]:lower() > b[columnName]:lower()
			end
		end
	end

	table.sort(rows, sortFunc)

	p_currentList = rows

	if needSetupPages then
		changePage("first", true)
	end

	return rows
end

function updatePublicResetsTableRows(needSetupPages)
	local rows = _getResetList(needSetupPages)

	p_publicResetsTable:clearData()

	if table.empty(rows) then
		e_publicResetsContent:setText(tr("No public resets found."))
		e_publicResetInfo:rchild("infoContent"):destroyChildren()
		e_publicResetInfo:rchild("loadButton"):disable()
		e_publicResetInfo:rchild("deleteButton"):disable()
		e_guarder:release("request-public-reset-event")

		return
	end

	e_publicResetsContent:clearText()

	local first = (p_currentPage - 1) * p_resetsPerPage + 1
	local last = first + p_resetsPerPage - 1
	local firstRow

	for i = first, last do
		local row = rows[i]

		if not row then
			break
		end

		local data = {
			{
				text = row.popularity
			},
			{},
			{
				text = row.owner
			},
			{
				text = row.category
			}
		}
		local addedRow = p_publicResetsTable:addRow(data)

		for x = 1, #data do
			addedRow:getChildByIndex(x):setTextAlign(AlignmentFlag.Center)
		end

		local clan = row.clan
		local widget = e_styler:createWidget("ResetName", addedRow:getChildByIndex(2))
		local name = widget:rchild("name")

		widget:rchild("image"):setImageSource(gameutil.getClanImage(clan))

		addedRow.config = row
		addedRow.id = row.id

		connect(name, "onGeometryChange", function()
			local shortened = gameutil.formatWidgetTextWithDots(name, row.name, nil, true)

			name:setPhantom(not shortened)
		end)
		e_guarder:scheduleEvent(function()
			name:setText(row.name)
			name:setMaximumWidth(widget:getWidth() - 50)
		end, 100)
	end
end

function _setupClansComboBox()
	p_clansComboBoxFilter:clearOptions()

	for i, config in ipairs(p_clans) do
		p_clansComboBoxFilter:addOption(config.name, config)
	end

	if gameutil.hasImage(p_clans[1].image) then
		p_clansComboBoxFilter:setIconSource(p_clans[1].image)
	end
end

function requestNewDetails(id)
	if not id then
		e_guarder:rescheduleEvent("request-public-reset-event", function()
			local selectedRow = p_publicResetsTable:getSelectedRow()

			if selectedRow and selectedRow.id then
				g_game.sendExtended(e_opcode, "request-public-reset", selectedRow.id)
			end
		end, 200)

		return
	end

	e_guarder:rescheduleEvent("request-public-reset-event", function()
		g_game.sendExtended(e_opcode, "request-public-reset", id)
	end, 300)
end

function setupPublicResetDetails(list, currencies, isOwner)
	_populatePokemons(list)
	e_publicResetInfo:rchild("loadButton"):enable()
	e_publicResetInfo:rchild("deleteButton"):setEnabled(isOwner)
end

function _populatePokemons(pokemons)
	local panel = e_publicResetInfo:rchild("infoContent")

	panel:destroyChildren()

	for i, pokemon in ipairs(pokemons) do
		local widget = e_styler:createWidget("DetailsTableContentRow", panel)
		local image = widget:rchild("image")
		local pokemonName = pokemon.pokemonName:ucnonspaces()

		image:setImageSource(gameutil.getPokeImage(pokemon.pokeId, pokemon.shinyId))

		local imageTooltip = pokemonName

		if i <= 6 then
			image:change()

			imageTooltip = imageTooltip .. "\n" .. tr("This Pokémon will be delivered to your inventory.")
		end

		image:setTooltip(imageTooltip)

		local name = widget:rchild("name")

		name:setText(pokemonName)

		local activeHelds = widget:rchild("activeHelds")

		for _, held in ipairs(pokemon.helds) do
			local heldWidget = e_styler:createWidget("TGHeldItem", activeHelds)

			heldWidget:setItemId(held.itemId)
			heldWidget:setTooltip(held.name)
		end

		local inactiveHelds = widget:rchild("inactiveHelds")

		for _, held in ipairs(pokemon.inactiveHelds) do
			local heldWidget = e_styler:createWidget("TGHeldItem", inactiveHelds)

			heldWidget:setItemId(held.itemId)
			heldWidget:setTooltip(held.name)
		end
	end
end

function loadPublicReset()
	local row = p_publicResetsTable:getSelectedRow()

	if not row then
		UIMessageBox.displayOkBox("MessageBox", "xf128", tr("No public reset found!"))

		return
	end

	g_game.sendExtended(e_opcode, "load-public-reset", row.config.id)
end

function deletePublicReset()
	local function yes()
		local row = p_publicResetsTable:getSelectedRow()

		if not row then
			UIMessageBox.displayOkBox("MessageBox", "xf128", tr("No public reset found!"))

			return
		end

		g_game.sendExtended(e_opcode, "delete-public-reset", row.config.id)
		_requestPublicResetsList()
	end

	g_game.displayYesNoBox(tr("Are you sure you want to delete your public reset?"), yes, nil, true)
end
