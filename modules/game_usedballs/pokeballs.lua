-- chunkname: @/assets/modules/game_usedballs/pokeballs.klua

local BALLS_OPCODE = AdditionalExtendedIds.Balls
local p_receivedPokemonList = {}
local p_pokemonsInfo = {}
local p_currentPage = 1
local p_totalPages = 1
local p_pokemonsList
local p_alreadyCaughtPokemon = {}
local p_dailyCatchPerDay = 0
local s_favorites = {}

function init()
	e_styler = g_styler:fork("pokeballs")
	e_pokeballsWindow = e_styler:createWidget("UsedPokeballsWindow", g_gameRootPanel)
	e_pokeballsWindowBody = e_pokeballsWindow:getChildById("windowBody")
	e_dailyCatchWindowBody = e_pokeballsWindowBody:rchild("borderedPanelDaily")
	e_dailyCatchWindow = e_pokeballsWindow:rchild("dailyCatchButton")
	e_pageLabel = e_pageNavPanel:child("page")

	e_pokeballsWindow:bindKeyPress("Tab", function()
		if e_searchEdit:isVisible() then
			if not e_searchEdit:isFocused() then
				e_searchEdit:focus()
			else
				e_searchEdit:unfocus()
			end
		elseif e_searchEditDailyCatch:isVisible() then
			if not e_searchEditDailyCatch:isFocused() then
				e_searchEditDailyCatch:focus()
			else
				e_searchEditDailyCatch:unfocus()
			end
		end
	end)

	e_guarder = guarder.new(e_pokeballsWindow)

	e_guarder:connect(g_game, "onGameEnd", hide)

	e_guarderEvents = guarder.new()

	g_game.handleExtended(BALLS_OPCODE, receiveData)

	for ballID = 1, POKEBALLS_COUNT do
		local img = "images/pb" .. ballID

		if gameutil.hasImage(img) then
			g_textures.preload(img)
		end
	end

	for i = 1, POKEMONS_PER_PAGE do
		e_styler:createWidget("PokemonDataPlaceholder", e_pokemonsList)
	end

	load()
end

function terminate()
	save()
	g_game.unhandleExtended(BALLS_OPCODE, receiveData)
	e_guarder:destroy()
	e_guarderEvents:destroy()
end

function save()
	local settings = {}

	settings.showAll = e_pokeballsWindowBody:rchild("showAllCheckBox"):isChecked()
	settings.favorites = not table.empty(s_favorites) and s_favorites or nil
	settings.hideCaughtPokemon = e_uncaughtCheckBox:isChecked()

	g_settings.setNode("game_usedballs", OTMLNode.fromValue(settings))
end

function load()
	local settings = g_settings.get("game_usedballs")

	if settings then
		e_pokeballsWindowBody:rchild("showAllCheckBox"):setChecked(settings.showAll)
		e_uncaughtCheckBox:setChecked(settings.hideCaughtPokemon)

		s_favorites = settings.favorites or {}
	end
end

function show()
	e_searchEdit:unfocus()
	e_searchEditDailyCatch:unfocus()
	e_pokeballsWindow:show()
	e_pokeballsWindow:raise()
	e_pokeballsWindow:focus()
	getTopMenuButton():setOn(true)
end

function hide()
	e_pokeballsWindow:hide()
	getTopMenuButton():setOn(false)
	e_guarderEvents:releaseAll()
end

function toggle()
	if e_pokeballsWindow:isVisible() then
		hide()
	else
		toggleLoading(true)
		togglePlaceholder(false)
		show()
		g_game.sendExtended(BALLS_OPCODE, "open")
	end
end

function getTopMenuButton()
	return modules.game_topmenu.getButton("usedballsButton")
end

function receiveData(params)
	if not e_pokeballsWindow:isExplicitlyVisible() then
		return
	end

	if params == 1 then
		_parseStartReceiveData()
	elseif params == 2 then
		_parseFinishReceiveData()
	elseif params.action == "daily-catch-startdata" then
		p_pokemonsList = {}
	elseif params.action == "daily-catch-data" then
		_parseReceiveDailyCatchData(params.tierPokemonsList)
	elseif params.action == "daily-catch-finishdata" then
		local info = params.info

		p_dailyCatchPerDay = info.dailyCatchPerDay

		_updatePlayerDailyCatch(params.storages, info.dailyRewardItems, info.tiersDailyString, info.tiersExtraString)
		_updateShowDailyCatch(info.playerRewards)
	else
		_parseReceiveData(params)
	end
end

function _parseReceiveDailyCatchData(data)
	table.insert(p_pokemonsList, data)
end

function _parseStartReceiveData()
	p_receivedPokemonList = {}
end

function _parseReceiveData(t)
	for info in ivalues(t) do
		local pokeInfo = {}

		pokeInfo.id = info[1]
		pokeInfo.balls = info[2]
		pokeInfo.shinyId = info[3] or 0
		pokeInfo.name = info[4]
		pokeInfo.price = info[5]
		pokeInfo.waste = info[6]
		pokeInfo.total = 0

		for value in values(pokeInfo.balls) do
			pokeInfo.total = pokeInfo.total + value
		end

		table.insert(p_receivedPokemonList, pokeInfo)
	end
end

function _parseFinishReceiveData()
	toggleLoading(false)

	p_pokemonsInfo = p_receivedPokemonList
	p_currentPage = 1

	if e_searchEdit:getText() ~= "" then
		onSearchTextChange(e_searchEdit:getText())
	else
		refreshData("id", "asc")
	end
end

function toggleLoading(show)
	e_pokemonsList:setVisible(not show)
	e_pokemonsScrollBar:setEnabled(not show)
	e_loadingLabel:setOn(show)
end

function togglePlaceholder(show)
	e_loadingLabel:setChanged(show)
end

function refreshData(orderType, sortOrder)
	if not orderType then
		orderType = e_pokemonsList.orderType or "id"
		sortOrder = e_pokemonsList.sortOrder
	end

	if not sortOrder then
		if e_pokemonsList.orderType == orderType then
			sortOrder = e_pokemonsList.sortOrder == "asc" and "desc" or "asc"
		else
			sortOrder = "asc"
		end
	end

	if sortOrder == "desc" then
		table.sort(p_pokemonsInfo, function(a, b)
			local aFav, bFav = isFavorited(a.name), isFavorited(b.name)

			if aFav ~= bFav then
				return aFav and not bFav
			end

			if a[orderType] > b[orderType] then
				return true
			elseif a[orderType] == b[orderType] then
				return a.name > b.name
			else
				return false
			end
		end)
	else
		table.sort(p_pokemonsInfo, function(a, b)
			local aFav, bFav = isFavorited(a.name), isFavorited(b.name)

			if aFav ~= bFav then
				return aFav and not bFav
			end

			if a[orderType] < b[orderType] then
				return true
			elseif a[orderType] == b[orderType] then
				return a.name < b.name
			else
				return false
			end
		end)
	end

	p_totalPages = math.max(math.ceil(#p_pokemonsInfo / POKEMONS_PER_PAGE), 1)

	local firstIndex = 1 + (p_currentPage - 1) * POKEMONS_PER_PAGE
	local lastIndex = firstIndex + (POKEMONS_PER_PAGE - 1)

	for i = firstIndex, lastIndex do
		local currentPokemon = e_pokemonsList:getChildByIndex(i - firstIndex + 1)

		if p_pokemonsInfo[i] then
			currentPokemon.data = p_pokemonsInfo[i]

			currentPokemon:resetFirstDraw()
		end

		currentPokemon:setVisible(p_pokemonsInfo[i] ~= nil)
	end

	togglePlaceholder(table.empty(p_pokemonsInfo))

	e_pokemonsList.orderType = orderType
	e_pokemonsList.sortOrder = sortOrder

	_toggleNavButtons(p_currentPage, p_totalPages)
end

function addData(currentPokemon, data)
	local id = string.format("%03d", data.id)

	if data.shinyId > 0 then
		id = id .. "." .. data.shinyId
	end

	local dataImage = currentPokemon:rchild("dataImage")

	dataImage:setImageSource("/assets/images/pokemons/" .. id)
	dataImage:setTooltip(tr("Npc Price: $%d\nTotal Spent: $%d", data.price, data.waste))

	local dataName = currentPokemon:rchild("dataName")

	dataName:setText(data.name)
	dataName:resizeFontToFit("1em")

	local dataFavorite = currentPokemon:rchild("dataFavorite")

	dataFavorite:setChecked(isFavorited(data.name))

	function dataFavorite:onClick()
		toggleFavorite(self, not self:isChecked(), data.name)
	end

	currentPokemon:child("dataNumber"):setText("#" .. string.format("%03d", data.id))
	currentPokemon:child("dataTotal"):setText(data.total)

	local pokeballsPanel = currentPokemon:rchild("dataPokeballs")
	local showAllCheckBox = e_pokeballsWindowBody:rchild("showAllCheckBox")

	for ballID = 1, POKEBALLS_COUNT do
		local currentPokeball = pokeballsPanel:getChildByIndex(ballID)

		currentPokeball:setImageSource("images/pb" .. ballID)
		currentPokeball:setChecked(ballID == 10)

		local balls = data.balls[ballID] or 0

		currentPokeball:setText(balls)
		currentPokeball:setVisible(showAllCheckBox:isChecked() or balls > 0)
	end
end

function copyUsedBalls(widget)
	local data = widget.data

	if data and data.balls then
		local pokeballs = {}

		for index, count in pairs(data.balls) do
			if count ~= 0 then
				if PokeballNames[index] then
					table.insert(pokeballs, {
						id = index,
						name = PokeballNames[index],
						count = count
					})
				else
					lError("Missing pokeball name for id:", index)
				end
			end
		end

		table.sort(pokeballs, function(a, b)
			return a.id < b.id
		end)

		local text = data.name .. ": "

		for index, pokeball in ipairs(pokeballs) do
			text = text .. string.format("%s %s %s", pokeball.count, pokeball.name, pokeball.count == 1 and "Ball" or "Balls")

			if index ~= #pokeballs then
				text = text .. (index + 1 == #pokeballs and string.format(" %s ", tr("and")) or ", ")
			end
		end

		g_window.setClipboardText(text)
	end
end

function toggleFavorite(self, favorite, name)
	local char = g_game.getCharacterName()

	if not s_favorites[char] then
		s_favorites[char] = {}
	end

	self:setChecked(favorite)

	if favorite and _.contains(s_favorites[char], name) then
		return
	end

	local func = favorite and _.push or _.pull

	func(s_favorites[char], name)
	refreshData()
end

function isFavorited(name)
	local char = g_game.getCharacterName()

	if not s_favorites[char] then
		return false
	end

	return _.contains(s_favorites[char], name)
end

function isLoading()
	return e_loadingLabel:isOn()
end

function onPokemonDataFirstDraw(self)
	if not p_loadStartTime then
		p_loadStartTime = math.millis()

		e_guarder:addEvent(function()
			p_loadStartTime = nil
		end)
	elseif math.millis() - p_loadStartTime >= 200 then
		e_guarder:addEvent(function()
			self:resetFirstDraw()
		end)

		return
	end

	self:setLayoutUpdatesEnabled(false)
	self:mergeStyle(e_styler:getStyle("PokemonData"))

	local dummyPokemonData = e_styler:createWidget("PokemonData")

	dummyPokemonData:getLayout():disableUpdates()

	for child in ivalues(dummyPokemonData:getChildren()) do
		child:setParent(self, true)
	end

	dummyPokemonData:destroy()
	disconnect(self, "onFirstDraw")
	connect(self, "onFirstDraw", onPokemonDataRedraw)

	local pokeballsPanel = self:child("dataPokeballs")
	local pokeballsVisible = e_pokeballsWindowBody:rchild("showAllCheckBox"):isChecked()

	for index = 1, POKEBALLS_COUNT do
		local pokeball = e_styler:createWidget("PokeballWidget", pokeballsPanel)

		pokeball:setVisible(pokeballsVisible)
	end

	if self.data then
		addData(self, self.data)
	end

	self:setLayoutUpdatesEnabled(true)
end

function onPokemonDataRedraw(self)
	if self.data then
		addData(self, self.data)
	end
end

function onSearchTextChange(text)
	if isLoading() then
		return
	end

	text = string.utf8lower(text)

	if text == "" then
		p_pokemonsInfo = p_receivedPokemonList

		refreshData()

		return
	end

	p_pokemonsInfo = {}

	for poke in ivalues(p_receivedPokemonList) do
		local pokemonText = poke.name:utf8lower() .. string.format("#%03d", poke.id)

		if string.find(pokemonText, text, 1, true) then
			table.insert(p_pokemonsInfo, poke)
		end
	end

	p_currentPage = 1

	refreshData()
end

function onShowAllChecked(showAll)
	if not e_pokemonsList then
		return
	end

	for pokemonWidget in ivalues(e_pokemonsList:getChildren()) do
		local pokeballsPanel = pokemonWidget:child("dataPokeballs")

		if pokeballsPanel then
			for pokeballWidget in ivalues(pokeballsPanel:getChildren()) do
				local count = tonumber(pokeballWidget:getText()) or 0

				pokeballWidget:setVisible(showAll or count > 0)
			end
		end
	end
end

function _toggleNavButtons(currentPage, pages)
	e_pageNavPanel:setVisible(pages > 1)
	e_pageNavPanel:rchild("firstPage"):setEnabled(currentPage > 1)
	e_pageNavPanel:rchild("prevPage"):setEnabled(currentPage > 1)
	e_pageNavPanel:rchild("nextPage"):setEnabled(pages > 1 and currentPage < pages)
	e_pageNavPanel:rchild("lastPage"):setEnabled(pages > 1 and currentPage < pages)
	e_pageLabel:setText(string.format(e_pageLabel.baseText, currentPage, pages))
end

function _onChangeWindowPage(changeTo)
	local page = p_currentTour

	if changeTo == "first" then
		p_currentPage = 1
	elseif changeTo == "last" then
		p_currentPage = p_totalPages
	elseif changeTo == "prev" then
		p_currentPage = p_currentPage - 1
	elseif changeTo == "next" then
		p_currentPage = p_currentPage + 1
	end

	refreshData()
end

function _updatePlayerDailyCatch(storages, dailyRewardItems, tiersDailyString, tiersExtraString)
	p_alreadyCaughtPokemon = {}

	local catchAmount = e_pokeballsWindowBody:rchild("catchAmountPanel")
	local dailyAmount = e_pokeballsWindowBody:rchild("dailyAmountPanel")
	local chestIcon = e_pokeballsWindowBody:rchild("chestIcon")

	e_searchEditDailyCatch:clearText()
	dailyAmount:destroyChildren()
	catchAmount:destroyChildren()

	if p_dailyCatchPerDay then
		for i = 1, p_dailyCatchPerDay do
			local pokeballWidget = e_styler:createWidget("DailyPokeballWidget", catchAmount)

			pokeballWidget:setChecked(i <= storages.extraCatchAmount)
		end
	end

	if dailyRewardItems then
		for _, item in ipairs(dailyRewardItems) do
			local itemImage = e_styler:createWidget("RewardItem", dailyAmount)

			itemImage:setItemId(item.clientItemId)

			local realItem = itemImage:getItem()

			if realItem:isStackable() then
				itemImage:setItemCount(item.amount)
			elseif item.amount > 1 then
				itemImage:setOwnCount(item.amount)
			end

			local tooltip = string.format("%sx %s", item.amount, gameutil.formatItemName(item.itemName))

			itemImage:setTooltip(tooltip)
		end
	end

	for name in pairs(storages.capturedPokes) do
		p_alreadyCaughtPokemon[name] = true
	end

	local availableExtraDailyCatchs = p_dailyCatchPerDay - storages.extraCatchAmount

	availableExtraDailyCatchs = availableExtraDailyCatchs >= 0 and availableExtraDailyCatchs or 0

	local stringExtraAmount = p_dailyCatchPerDay - availableExtraDailyCatchs .. "/" .. p_dailyCatchPerDay

	catchAmount:setTooltip(tr("Extra Reward\nThe extra reward is a reward you can earn up to %sx a day when catching a Pokémon of a certain difficulty for the first time. Extra rewards are available for the following difficulties: %s.\nExtra rewards used: %s", p_dailyCatchPerDay, tiersExtraString, stringExtraAmount))

	local availableDailyCatchs = p_dailyCatchPerDay - storages.dailyCatchRewards

	availableDailyCatchs = availableDailyCatchs >= 0 and availableDailyCatchs or 0

	local stringDailyAmount = p_dailyCatchPerDay - availableDailyCatchs .. "/" .. p_dailyCatchPerDay

	chestIcon:setTooltip(tr("Daily Reward\nThe daily reward is a reward you can earn up to %sx a day when catching a Pokémon of a certain difficulty for the first time. Daily rewards are available for the following difficulties: %s.\nDaily rewards used: %s", p_dailyCatchPerDay, tiersDailyString, stringDailyAmount))
	chestIcon:setChecked(p_dailyCatchPerDay - availableDailyCatchs == p_dailyCatchPerDay)
end

function _updateShowDailyCatch(playerRewards)
	e_dailyCatchWindowBody:destroyChildren()

	for id, config in ipairs(p_pokemonsList) do
		e_guarderEvents:scheduleEvent(function()
			local panel = e_styler:createWidget("DailyCatchPlaceHolder", e_dailyCatchWindowBody)

			panel.config = config
			panel.playerRewards = playerRewards[id]
			panel.searchText = ""

			for info in ivalues(config.sortedPokemonList) do
				panel.searchText = panel.searchText .. "-" .. string.utf8lower(info.name)
			end
		end, id * 200)
	end

	_toggleDailyCatch()
end

function onDailyCatchPanelFirstDraw(self)
	self:setLayoutUpdatesEnabled(false)
	self:mergeStyle(e_styler:getStyle("DailyCatchPanel"))

	local dummy = e_styler:createWidget("DailyCatchPanel")

	dummy:getLayout():disableUpdates()

	for child in ivalues(dummy:getChildren()) do
		child:setParent(self, true)
	end

	dummy:destroy()
	_setupPanel(self)
	self:setLayoutUpdatesEnabled(true)
end

function _setupPanel(panel)
	local config = panel.config
	local pokemonPanel = panel:rchild("pokemonPanel")
	local rewardsPanel = panel:rchild("rewardPanel")
	local normalRewardPanel = panel:rchild("normalRewardPanel")
	local extraRewardLabel = panel:rchild("extraRewardLabel")
	local extraRewardPanel = panel:rchild("extraRewardPanel")

	panel:rchild("dificultyLabel"):setText(config.title)
	rewardsPanel:rchild("starIcon"):setVisible(config.dailyRewardAvailable)

	local playerRewards = panel.playerRewards

	if playerRewards.normalExp then
		local experienceImage = e_styler:createWidget("RewardItem", normalRewardPanel)

		experienceImage:setImageSource("/assets/images_ui/game/exp.png")
		experienceImage:setTooltip(tr(playerRewards.normalExp) .. " XP")

		if playerRewards.normalItems then
			for item in ivalues(playerRewards.normalItems) do
				local itemImage = e_styler:createWidget("RewardItem", normalRewardPanel)

				itemImage:setItemId(item.clientItemId)

				local realItem = itemImage:getItem()

				if realItem:isStackable() then
					itemImage:setItemCount(item.amount)
				elseif item.amount > 1 then
					itemImage:setOwnCount(item.amount)
				end

				local tooltip = string.format("%sx %s", item.amount, gameutil.formatItemName(item.itemName))

				itemImage:setTooltip(tooltip)
			end
		end
	end

	if playerRewards.extraExp or playerRewards.extraItems then
		extraRewardLabel:setVisible(true)
		extraRewardLabel:setTooltip(tr("You can earn this extra reward up to %sx a day when catching a Pokémon of a certain difficulty for the first time.", p_dailyCatchPerDay))

		if playerRewards.extraExp then
			local extraExperienceImage = e_styler:createWidget("RewardItem", extraRewardPanel)

			extraExperienceImage:setImageSource("/assets/images_ui/game/exp.png")
			extraExperienceImage:setTooltip(tr(playerRewards.extraExp) .. " XP")
		end

		if playerRewards.extraItems then
			for item in ivalues(playerRewards.extraItems) do
				local itemImage = e_styler:createWidget("RewardItem", extraRewardPanel)

				itemImage:setItemId(item.clientItemId)

				local realItem = itemImage:getItem()

				if realItem:isStackable() then
					itemImage:setItemCount(item.amount)
				elseif item.amount > 1 then
					itemImage:setOwnCount(item.amount)
				end

				local tooltip = string.format("%sx %s", item.amount, gameutil.formatItemName(item.itemName))

				itemImage:setTooltip(tooltip)
			end
		end
	end

	for info in ivalues(config.sortedPokemonList) do
		local pokemonImage = e_styler:createWidget("PokemonWidget", pokemonPanel)
		local image = gameutil.getPokeImage(info.pokedexId, info.shinyId)

		pokemonImage:setImageSource(image)

		pokemonImage.name = info.name
		pokemonImage.alreadyCaught = info.alreadyCaught

		local pokemonName = gameutil.formatItemName(info.name)
		local pokemonTooltip = info.isEventExclusive and pokemonName .. " - " .. tr("Event exclusive") or pokemonName

		if p_alreadyCaughtPokemon[info.name] then
			pokemonImage:setChecked(true)
			pokemonImage:setTooltip(pokemonTooltip .. "\n" .. tr("Already caught"))
		else
			pokemonImage:setTooltip(pokemonTooltip)
		end
	end

	pokemonPanel:sort(SortOrder.Ascending, function(a, b)
		if a:isChecked() and not b:isChecked() then
			return false
		elseif not a:isChecked() and b:isChecked() then
			return true
		else
			return false
		end
	end)
	filterDailyCatch()
end

function _toggleDailyCatch()
	e_loadingDailyCatchLabel:hide()
end

function filterDailyCatch()
	local searchTextFilter = string.utf8lower(string.trim(e_searchEditDailyCatch:getText()))
	local uncaughtFilter = e_uncaughtCheckBox:isChecked()

	for panel in ivalues(e_dailyCatchWindowBody:getChildren()) do
		local pokemonsPanel = panel:rchild("pokemonPanel")

		if pokemonsPanel then
			local panelNeedToBeVisible = false

			if #searchTextFilter:gsub("%s+", "") == 0 then
				for pokemon in ivalues(pokemonsPanel:getChildren()) do
					local pokemonNeedToBeVisible = not uncaughtFilter or not pokemon.alreadyCaught

					pokemon:setVisible(pokemonNeedToBeVisible)

					if not panelNeedToBeVisible and pokemonNeedToBeVisible then
						panelNeedToBeVisible = true
					end
				end
			else
				for pokemon in ivalues(pokemonsPanel:getChildren()) do
					local pokemonNeedToBeVisible = string.find(pokemon.name, searchTextFilter, 1, true) and (not uncaughtFilter or not pokemon.alreadyCaught)

					pokemon:setVisible(pokemonNeedToBeVisible)

					if not panelNeedToBeVisible and pokemonNeedToBeVisible then
						panelNeedToBeVisible = true
					end
				end
			end

			panel:setVisible(panelNeedToBeVisible)
		end
	end
end
