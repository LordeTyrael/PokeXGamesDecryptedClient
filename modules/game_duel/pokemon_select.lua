-- chunkname: @/assets/modules/game_duel/pokemon_select.klua

function changeDuelState(state)
	e_duelState = state

	e_findDuelPanel:setVisible(state == DuelState.Queue)
	e_currentDuelPanel:setVisible(state == DuelState.Select)
end

function startPokemonSelect(duel, playerTeam, legacy)
	if not e_confirmedAutomatically then
		hideRankedDuelConfirmation()
	end

	cleanPokemonSelect()
	changeDuelState(DuelState.Select)

	local duelTeamsPanel = e_currentDuelPanel:rchild("duelTeams")

	duelTeamsPanel:destroyChildren()

	for teamIndex, team in ipairs(duel.teams) do
		local teamPanel = e_styler:createWidget("DuelTeam", duelTeamsPanel)
		local teamNameWidget = teamPanel:rchild("teamName")

		teamNameWidget:setChecked(teamIndex == playerTeam)

		if teamIndex == playerTeam then
			teamPanel:lower()
		end

		local teamMembersPanel = teamPanel:rchild("teamMembers")

		for playerIndex, player in ipairs(team) do
			local teamMember = e_styler:createWidget("DuelTeamMember", teamMembersPanel)
			local clanWidget = teamMember:rchild("clan")

			clanWidget:setImageSource(gameutil.getClanImage(player.clan))

			local nameWidget = teamMember:rchild("name")

			nameWidget:setText(string.format("%s (%s)", player.name, player.level))
		end
	end

	local pokemonsTeamPanel = e_currentDuelPanel:rchild("pokemonsTeam")

	pokemonsTeamPanel:destroyChildren()

	for i = 1, duel.pokemonAmount do
		local pokemonWidget = e_styler:createWidget("DuelPokemon", pokemonsTeamPanel, string.format("pokemonTeam-%s", i))

		pokemonWidget:setMouseButton({
			MouseButton.Left,
			MouseButton.Right
		})
		pokemonWidget:setCustomState("team", true)
		connect(pokemonWidget, "onClick", onClickTeamPokemon)
		resetPokemonWidget(pokemonWidget)
	end

	local hasAlly = duel.teamSize > 1
	local allyTeamLabel = e_currentDuelPanel:rchild("allyTeamLabel")

	allyTeamLabel:setVisible(hasAlly)

	local allyPokemonsListPanel = e_currentDuelPanel:rchild("allyPokemonsTeam")

	allyPokemonsListPanel:setVisible(hasAlly)

	if hasAlly then
		allyPokemonsListPanel:destroyChildren()

		for i = 1, duel.pokemonAmount do
			local pokemonWidget = e_styler:createWidget("DuelPokemon", allyPokemonsListPanel, string.format("allyPokemonTeam-%s", i))

			pokemonWidget:setCustomState("team", true)
			pokemonWidget:setCustomState("ally", true)
			resetPokemonWidget(pokemonWidget)
		end
	end

	local duration = duel.selectionDuration

	startPokemonSelectTimer(duration)
	setPokemonSelectLegacyMode(legacy)
	checkTeamReady()
	changeTab("duel")

	if not legacy and not e_confirmedAutomatically then
		showManagement()
	end
end

function finishPokemonSelect()
	hideManagement()
	changeDuelState(DuelState.Queue)
	cleanPokemonSelect()
end

function cleanPokemonSelect()
	changeTeamLock(false)

	local pokemonsListPanel = e_currentDuelPanel:rchild("pokemonsList")

	for index, pokemonListWidget in ipairs(pokemonsListPanel:getChildren()) do
		resetPokemonWidget(pokemonListWidget)
		pokemonListWidget:setId(string.format("pokemonlist%s", index))
		pokemonListWidget:hide()
	end

	resetFilters()
	closePokemonSelectListFilter(false)
end

function loadPokemonSelectList(pokemons, first, last, limits)
	if first then
		e_pokemonSelectPokemons = {}
	end

	for pokeballId, pokemon in pairs(pokemons) do
		if pokemon.tier then
			local tier = PokemonTiers[pokemon.tier]

			if tier then
				pokemon.tierPriority = tier.priority
			else
				pokemon.tierPriority = 0
			end
		end

		if pokemon.invalidReason then
			pokemon.invalid = true
		end

		table.insert(e_pokemonSelectPokemons, pokemon)
	end

	if limits then
		e_pokemonSelectLimits = limits
	end

	if not last then
		return
	end

	pokemons = e_pokemonSelectPokemons
	e_pokemonSelectPokemons = nil
	e_pokemonSelectCurrentLimits = {}

	table.sort(pokemons, function(a, b)
		if a.invalid ~= b.invalid then
			return not a.invalid and b.invalid
		elseif a.tierPriority ~= b.tierPriority then
			return a.tierPriority > b.tierPriority
		elseif a.boost ~= b.boost then
			return (a.boost or 0) > (b.boost or 0)
		elseif a.level ~= b.level then
			return a.level > b.level
		elseif a.name ~= b.name then
			return a.name < b.name
		else
			return a.pokeballId < b.pokeballId
		end
	end)

	local pokemonsListPanel = e_currentDuelPanel:rchild("pokemonsList")

	for index, pokemon in ipairs(pokemons) do
		local pokemonWidget = pokemonsListPanel:getChildByIndex(index)

		if pokemonWidget then
			pokemonWidget:setId(string.format("pokemonSelect-%s", pokemon.pokeballId))
			pokemonWidget:show()
		else
			pokemonWidget = e_styler:createWidget("DuelPokemon", pokemonsListPanel, string.format("pokemonSelect-%s", pokemon.pokeballId))

			pokemonWidget:setMouseButton({
				MouseButton.Left,
				MouseButton.Right
			})
			connect(pokemonWidget, "onClick", onClickListPokemon)
		end

		setupPokemonWidget(pokemonWidget, pokemon, pokemon.pokeballId)
	end

	clearEditPokemonDetails()
	setupAutomaticFilters()
end

function updatePokemonSelectionCurrentTeam(pokemons)
	local pokemonsTeamPanel = e_currentDuelPanel:rchild("pokemonsTeam")

	for pokemonTeamWidget in ivalues(pokemonsTeamPanel:getChildren()) do
		if pokemonTeamWidget.listPokemon then
			removePokemonFromTeam(pokemonTeamWidget, false)
		end
	end

	local pokemonsListPanel = e_currentDuelPanel:rchild("pokemonsList")

	for pokeballId in ivalues(pokemons) do
		local pokemonListWidget = pokemonsListPanel:rchild(string.format("pokemonSelect-%s", pokeballId))

		if pokemonListWidget then
			addPokemonToTeam(pokemonListWidget, false)
		end
	end
end

function updatePokemonSelectPokemon(pokemon)
	local pokemonsListPanel = e_currentDuelPanel:rchild("pokemonsList")
	local pokemonListWidget = pokemonsListPanel:child(string.format("pokemonSelect-%s", pokemon.pokeballId))

	if pokemonListWidget then
		setupPokemonWidget(pokemonListWidget, pokemon, pokemon.pokeballId)
	end

	local pokemonsTeamPanel = e_currentDuelPanel:rchild("pokemonsTeam")

	for pokemonTeamWidget in ivalues(pokemonsTeamPanel:getChildren()) do
		if pokemonTeamWidget.pokeballId == pokemon.pokeballId then
			setupPokemonWidget(pokemonTeamWidget, pokemon, pokemon.pokeballId)
			checkTeamReady()

			break
		end
	end

	local pokemonDetailsPanel = e_currentDuelPanel:rchild("pokemonDetails")

	if pokemonDetailsPanel.pokeballId == pokemon.pokeballId then
		setupEditPokemonDetails(pokemon, pokemon.pokeballId)
	end
end

function resetPokemonWidget(widget)
	widget:setLayoutUpdatesEnabled(false)

	widget.pokemon = nil
	widget.pokeballId = nil
	widget.listPokemon = nil
	widget.searchText = nil

	widget:uncheck()
	widget:setCustomState("invalid", false)
	widget:setTooltip()

	local imageWidget = widget:rchild("image")

	imageWidget:setImageSource("")

	local elementsPanel = widget:rchild("elements")

	elementsPanel:hide()
	elementsPanel:unchange()

	for element in ivalues(elementsPanel:getChildren()) do
		element:hide()
	end

	local heldsPanel = widget:rchild("helds")

	heldsPanel:hide()
	heldsPanel:unchange()

	for held in ivalues(heldsPanel:getChildren()) do
		held:hide()
	end

	local boostLabel = widget:rchild("boost")

	boostLabel:hide()
	boostLabel:clearText()
	widget:setLayoutUpdatesEnabled(true)
end

function setupPokemonWidget(widget, pokemon, pokeballId)
	widget.pokemon = pokemon
	widget.pokeballId = pokeballId

	if pokemon.name then
		widget.searchText = pokemon.name:utf8lower()
	end

	widget:setLayoutUpdatesEnabled(false)

	local imageWidget = widget:rchild("image")

	imageWidget:setImageSource(gameutil.getPokeImage(pokemon.pokemonId, pokemon.shinyId))

	local elementsPanel = widget:rchild("elements")

	elementsPanel:setVisible(pokemon.elements)

	if pokemon.elements then
		elementsPanel:setChanged(table.size(pokemon.elements) > 1)

		for elementIndex, element in ipairs(pokemon.elements) do
			local elementWidget = elementsPanel:getChildByIndex(elementIndex)

			if elementWidget then
				elementWidget:show()
			else
				elementWidget = e_styler:createWidget("DuelPokemonElement", elementsPanel, string.format("pokemonElement-%s", elementIndex))
			end

			gameutil.updateMoveElement(elementWidget, element)
		end
	end

	local heldsPanel = widget:rchild("helds")

	heldsPanel:setVisible(pokemon.helds)

	if pokemon.helds then
		heldsPanel:setChanged(pokemon.helds.active.x and pokemon.helds.active.y)

		for slot, held in pairs(pokemon.helds.active) do
			local heldOrder = DuelSelectHeldOrder[slot]

			if heldOrder then
				local heldWidgetId = string.format("pokemonHeld-%s", slot)
				local heldWidget = heldsPanel:rchild(heldWidgetId)

				if heldWidget then
					heldWidget:show()
				else
					heldWidget = e_styler:createWidget("DuelPokemonHeld", heldsPanel, heldWidgetId)
				end

				heldWidget:setItemId(held.itemId)

				heldWidget.heldOrder = heldOrder
			end
		end

		heldsPanel:sort(SortOrder.Ascending, sortHelds)
	end

	local boostLabel = widget:rchild("boost")

	boostLabel:setVisible(pokemon.boost)

	if pokemon.boost then
		boostLabel:setText(string.format("+%s", pokemon.boost))
	end

	local actionId = pokemon.emptyActionId
	local limitReached = false

	if not widget:isChecked() and e_pokemonSelectCurrentLimits[actionId] then
		limitReached = e_pokemonSelectCurrentLimits[actionId] >= e_pokemonSelectLimits[actionId]
	end

	local invalid = pokemon.invalidReason or limitReached

	widget:setCustomState("invalid", invalid)

	if invalid then
		widget:setTooltip(pokemon.invalidReason or tr("Your team already has the maximum amount for this kind of Pokémon."))
	else
		widget:setTooltip()
	end

	widget:setLayoutUpdatesEnabled(true)
end

function sortHelds(a, b)
	return a.heldOrder < b.heldOrder
end

function addPokemonToTeam(pokemonListSlot, fromUser)
	if pokemonListSlot:hasCustomState("invalid") then
		local message = string.format("%s %s", pokemonListSlot:getTooltip(), tr("If you want to customize this Pokémon, right-click it to view its details."))

		displayFadeMessage(message, g_mouse.getCursorPosition())

		return
	end

	local pokemonTeamSlot
	local pokemonsTeamPanel = e_currentDuelPanel:rchild("pokemonsTeam")

	for child in ivalues(pokemonsTeamPanel:getChildren()) do
		if not child.listPokemon then
			pokemonTeamSlot = child

			break
		end
	end

	if not pokemonTeamSlot then
		displayFadeMessage(tr("Your team is already full."), g_mouse.getCursorPosition())

		return
	end

	local slot = pokemonTeamSlot:getIndex()

	pokemonListSlot.slot = slot

	pokemonListSlot:check()

	pokemonTeamSlot.listPokemon = pokemonListSlot:getId()

	pokemonTeamSlot:check()
	setupPokemonWidget(pokemonTeamSlot, pokemonListSlot.pokemon, pokemonListSlot.pokeballId)

	if fromUser then
		setupEditPokemonDetails(pokemonListSlot.pokemon, pokemonListSlot.pokeballId)
		sendAddPokemonToTeam(pokemonListSlot.pokeballId)
	end

	local actionId = pokemonListSlot.pokemon.emptyActionId

	e_pokemonSelectCurrentLimits[actionId] = (e_pokemonSelectCurrentLimits[actionId] or 0) + 1

	refreshRepeatedPokemon(actionId)
	checkTeamReady()
end

function removePokemonFromTeam(widget, fromUser)
	local pokemonTeamSlot, pokemonListSlot

	if widget.listPokemon then
		pokemonTeamSlot = widget

		local pokemonsListPanel = e_currentDuelPanel:rchild("pokemonsList")

		pokemonListSlot = pokemonsListPanel:rchild(widget.listPokemon)
	elseif widget.slot then
		local pokemonsTeamPanel = e_currentDuelPanel:rchild("pokemonsTeam")

		pokemonTeamSlot = pokemonsTeamPanel:getChildByIndex(widget.slot)
		pokemonListSlot = widget
	end

	if not pokemonTeamSlot or not pokemonListSlot then
		return
	end

	pokemonListSlot.slot = nil

	pokemonListSlot:uncheck()

	pokemonTeamSlot.listPokemon = nil

	resetPokemonWidget(pokemonTeamSlot)

	if fromUser then
		sendRemovePokemonFromTeam(pokemonListSlot.pokeballId)
	end

	local actionId = pokemonListSlot.pokemon.emptyActionId

	e_pokemonSelectCurrentLimits[actionId] = e_pokemonSelectCurrentLimits[actionId] - 1

	refreshRepeatedPokemon(actionId)
	checkTeamReady()
end

function addPokemonSelectAllyPokemon(ally, pokemon)
	local allyPokemonsListPanel = e_currentDuelPanel:rchild("allyPokemonsTeam")
	local pokemonTeamSlot

	for child in ivalues(allyPokemonsListPanel:getChildren()) do
		if child.pokemon and child.pokemon.pokeballId == pokemon.pokeballId then
			pokemonTeamSlot = child

			break
		elseif not child.pokemon then
			pokemonTeamSlot = pokemonTeamSlot or child
		end
	end

	if not pokemonTeamSlot then
		return
	end

	pokemonTeamSlot:check()
	setupPokemonWidget(pokemonTeamSlot, pokemon, pokemon.pokeballId)
end

function removePokemonSelectAllyPokemon(ally, pokeballId)
	local allyPokemonsListPanel = e_currentDuelPanel:rchild("allyPokemonsTeam")
	local pokemonTeamSlot

	for child in ivalues(allyPokemonsListPanel:getChildren()) do
		if child.pokeballId == pokeballId then
			pokemonTeamSlot = child

			break
		end
	end

	if not pokemonTeamSlot then
		return
	end

	resetPokemonWidget(pokemonTeamSlot)
end

function setupEditPokemonDetails(pokemon, pokeballId)
	local emptyPokemonDetailsPanel = e_currentDuelPanel:rchild("emptyPokemonDetails")

	emptyPokemonDetailsPanel:hide()

	local pokemonDetailsPanel = e_currentDuelPanel:rchild("pokemonDetails")

	pokemonDetailsPanel.pokemon = pokemon
	pokemonDetailsPanel.pokeballId = pokeballId

	pokemonDetailsPanel:show()

	local nameWidget = pokemonDetailsPanel:rchild("name")

	nameWidget:setText(pokemon.name)

	local pokedexIdWidget = pokemonDetailsPanel:rchild("pokedexId")

	pokedexIdWidget:setText("#" .. pokemon.pokemonId)

	local tierWidget = pokemonDetailsPanel:rchild("tier")
	local tierConfig = PokemonTiers[pokemon.tier]

	if tierConfig then
		tierWidget:setText(tierConfig.name)
	else
		tierWidget:clearText()
	end

	local clansPanel = pokemonDetailsPanel:rchild("clans")

	clansPanel:destroyChildren()
	clansPanel:setVisible(pokemon.clans)

	if pokemon.clans then
		for clan in ivalues(pokemon.clans) do
			local widget = e_styler:createWidget("PokemonClan", clansPanel)

			widget:setIconSource(gameutil.getClanImage(clan))
			widget:setTooltip(clan:ucnonspaces())
		end
	end

	local imageWidget = pokemonDetailsPanel:rchild("pokemonImage")

	imageWidget:setImageSource(gameutil.getPokeImage(pokemon.pokemonId, pokemon.shinyId))

	local elementsPanel = pokemonDetailsPanel:rchild("elements")

	elementsPanel:destroyChildren()

	for element in ivalues(pokemon.elements) do
		local elementWidget = e_styler:createWidget("PokemonElement", elementsPanel)

		gameutil.updateMoveElement(elementWidget, element)
	end

	local flagsPanel = pokemonDetailsPanel:rchild("flags")

	flagsPanel:destroyChildren()
	flagsPanel:setVisible(pokemon.flags)

	if pokemon.flags then
		for flag in ivalues(pokemon.flags) do
			local flagWidget = e_styler:createWidget("PokemonFlag", flagsPanel)

			gameutil.updatePokemonFlag(flagWidget, flag)
		end
	end

	local rolesPanel = pokemonDetailsPanel:rchild("roles")

	rolesPanel:destroyChildren()
	rolesPanel:setVisible(pokemon.roles)

	if pokemon.roles then
		for role in pairs(pokemon.roles) do
			local roleWidget = e_styler:createWidget("PokemonRole", rolesPanel)
			local roleConfig = PokemonRoles[role]

			roleWidget:setImageSource(roleConfig.PvP)
			roleWidget:setTooltip(roleConfig.tooltip)
		end
	end

	local heldsXPanel = pokemonDetailsPanel:rchild("heldsX")

	for child in ivalues(heldsXPanel:getChildren()) do
		local heldSlot = child.heldSlot
		local itemId, itemName

		if pokemon.helds and pokemon.helds[heldSlot] and pokemon.helds[heldSlot].x then
			itemId = pokemon.helds[heldSlot].x.itemId
			itemName = pokemon.helds[heldSlot].x.name
		end

		gameutil.updateHeldSelectButton(child, itemId, itemName, "x", false)

		if heldSlot == "active" then
			child:focus()
		end
	end

	local heldsYPanel = pokemonDetailsPanel:rchild("heldsY")

	for child in ivalues(heldsYPanel:getChildren()) do
		local heldSlot = child.heldSlot
		local itemId, itemName

		if pokemon.helds and pokemon.helds[heldSlot] and pokemon.helds[heldSlot].y then
			itemId = pokemon.helds[heldSlot].y.itemId
			itemName = pokemon.helds[heldSlot].y.name
		end

		gameutil.updateHeldSelectButton(child, itemId, itemName, "y", false)

		if heldSlot == "active" then
			child:focus()
		end
	end

	local transformButton = pokemonDetailsPanel:rchild("transformButton")

	transformButton:setVisible(pokemon.transformations)
end

function clearEditPokemonDetails()
	local emptyPokemonDetailsPanel = e_currentDuelPanel:rchild("emptyPokemonDetails")

	emptyPokemonDetailsPanel:show()

	local pokemonDetailsPanel = e_currentDuelPanel:rchild("pokemonDetails")

	pokemonDetailsPanel.pokemon = nil
	pokemonDetailsPanel.pokeballId = nil

	pokemonDetailsPanel:hide()
end

function changeTeamLock(locked, fromUser)
	local finishSelectionButton = e_currentDuelPanel:rchild("finishSelectionButton")

	finishSelectionButton:setChecked(locked)
	updateDetailsHeldsPanelEnabled()

	if fromUser then
		g_game.sendExtended(e_opcode, "pokemon-select-lock-team", locked)

		if locked then
			g_game.playInterfaceSound("success_03")
		else
			g_game.playInterfaceSound("button_02")
		end
	end
end

function setPokemonSelectLegacyMode(legacy, fromUser)
	local legacySelectionButton = e_currentDuelPanel:rchild("legacySelectionButton")

	legacySelectionButton:setChecked(legacy)
	updateDetailsHeldsPanelEnabled()

	if fromUser then
		s_pokemonSelectLegacyMode = legacy

		g_game.sendExtended(e_opcode, "pokemon-select-mode", legacy)
	end
end

function updateDetailsHeldsPanelEnabled()
	local finishSelectionButton = e_currentDuelPanel:rchild("finishSelectionButton")
	local locked = finishSelectionButton:isChecked()
	local legacySelectionButton = e_currentDuelPanel:rchild("legacySelectionButton")
	local legacy = legacySelectionButton:isChecked()
	local heldsPanelEnabled = not locked and not legacy
	local pokemonDetailsPanel = e_currentDuelPanel:rchild("pokemonDetails")
	local heldsXPanel = pokemonDetailsPanel:rchild("heldsX")

	heldsXPanel:setEnabled(heldsPanelEnabled)

	local heldsYPanel = pokemonDetailsPanel:rchild("heldsY")

	heldsYPanel:setEnabled(heldsPanelEnabled)
end

function sendAddPokemonToTeam(pokeballId)
	g_game.sendExtended(e_opcode, "pokemon-select-team-add", pokeballId)
end

function sendRemovePokemonFromTeam(pokeballId)
	g_game.sendExtended(e_opcode, "pokemon-select-team-remove", pokeballId)
end

function startPokemonSelectTimer(duration)
	local selectionTimer = e_currentDuelPanel:rchild("selectionTimer")
	local start = os.time()

	e_guarderEvents:recycleEvent("selection-timer", function()
		local now = os.time()
		local elapsed = now - start
		local remaining = duration - elapsed
		local days, hours, minutes, seconds = gameutil.getTimeSplit(remaining)

		selectionTimer:setText(string.format("%02d:%02d", minutes, seconds))

		if remaining < 1 then
			e_guarderEvents:release("selection-timer")
		end
	end, 100, true)
end

function getPokemonSelectListCurrentFilters()
	local filters = {}
	local heldFilter = e_duelFiltersWindow:rchild("heldFilter")

	filters.held = heldFilter:isChecked()

	local levelFilter = e_duelFiltersWindow:rchild("levelFilter")

	filters.level = levelFilter:getValue()

	local boostFilter = e_duelFiltersWindow:rchild("boostFilter")

	filters.boost = boostFilter:getValue()

	return filters
end

function openPokemonSelectListFilter()
	local listFilterButton = e_currentDuelPanel:rchild("listFilterButton")

	listFilterButton:uncheck()
	e_guarderEvents:executeEvent("automatic-filter-warning")

	e_duelFiltersWindow.previousFilterValues = getPokemonSelectListCurrentFilters()

	e_duelFiltersWindow:raiseActivate()
end

function closePokemonSelectListFilter(apply)
	local previousFilterValues = e_duelFiltersWindow.previousFilterValues

	if apply then
		local newFilters = getPokemonSelectListCurrentFilters()

		applyPokemonSelectListFilter(newFilters, true)
	elseif previousFilterValues then
		applyPokemonSelectListFilter(previousFilterValues)
	end

	e_duelFiltersWindow.previousFilterValues = nil

	e_duelFiltersWindow:hide()
end

function applyPokemonSelectListFilter(filters, updateList)
	local heldFilter = e_duelFiltersWindow:rchild("heldFilter")

	heldFilter:setChecked(filters.held)

	local levelFilter = e_duelFiltersWindow:rchild("levelFilter")

	levelFilter:setValue(filters.level)

	local boostFilter = e_duelFiltersWindow:rchild("boostFilter")

	boostFilter:setValue(filters.boost)

	if updateList then
		updatePokemonSelectSearch()
	end
end

function resetFilters()
	local filterHeader = e_currentDuelPanel:rchild("filterHeader")
	local tierFilterPanel = filterHeader:rchild("tierFilter")

	for child in ivalues(tierFilterPanel:getChildren()) do
		child:uncheck()
	end

	local clanFilterPanel = filterHeader:rchild("clanFilter")

	for child in ivalues(clanFilterPanel:getChildren()) do
		child:uncheck()
	end

	local searchEditWidget = filterHeader:rchild("searchPokemonEdit")

	searchEditWidget:clearText()

	local heldFilter = e_duelFiltersWindow:rchild("heldFilter")

	heldFilter:setChecked(heldFilter.defaultValue)

	local levelFilter = e_duelFiltersWindow:rchild("levelFilter")

	levelFilter:setValue(levelFilter.defaultValue)

	local boostFilter = e_duelFiltersWindow:rchild("boostFilter")

	boostFilter:setValue(boostFilter.defaultValue)
end

function setupAutomaticFilters()
	local pokemonWithHeldCount = 0
	local strongPokemonCount = 0
	local pokemonsListPanel = e_currentDuelPanel:rchild("pokemonsList")

	for child in ivalues(pokemonsListPanel:getChildren()) do
		if child.pokemon and not child.pokemon.invalid then
			if child.pokemon.helds then
				pokemonWithHeldCount = pokemonWithHeldCount + 1
			end

			if child.pokemon.level >= AUTOMATIC_FILTER_LEVEL then
				strongPokemonCount = strongPokemonCount + 1
			end
		end
	end

	local hidePokemonWithoutHeld = pokemonWithHeldCount >= AUTOMATIC_FILTER_POKEMON_COUNT
	local hideWeakPokemon = strongPokemonCount >= AUTOMATIC_FILTER_POKEMON_COUNT
	local automaticFilterActivated = hidePokemonWithoutHeld or hideWeakPokemon
	local heldFilter = e_duelFiltersWindow:rchild("heldFilter")

	heldFilter:setChecked(hidePokemonWithoutHeld)

	if hideWeakPokemon then
		local levelFilter = e_duelFiltersWindow:rchild("levelFilter")

		levelFilter:setValue(AUTOMATIC_FILTER_LEVEL)
	end

	local automaticFilters = getPokemonSelectListCurrentFilters()

	applyPokemonSelectListFilter(automaticFilters, true)

	local listFilterButton = e_currentDuelPanel:rchild("listFilterButton")

	listFilterButton:setChecked(automaticFilterActivated)

	if automaticFilterActivated then
		local settingsKey = string.format("pokemon-select-warning-count-%s", g_account:getSettingsHash())
		local viewCount = g_settings.get(settingsKey, 0)

		if viewCount < AUTOMATIC_FILTER_WARNINGS then
			local automaticFiltersWarning = e_currentDuelPanel:rchild("automaticFiltersWarning")

			automaticFiltersWarning:show()
			e_guarderEvents:rescheduleEvent("automatic-filter-warning", function()
				automaticFiltersWarning:hide()
			end, 8000)
			g_settings.set(settingsKey, viewCount + 1)
		end
	end
end

function checkTeamReady()
	local invalid = false
	local ready = true
	local legacySelectionButton = e_currentDuelPanel:rchild("legacySelectionButton")
	local legacy = legacySelectionButton:isChecked()

	if not legacy then
		local pokemonsTeamPanel = e_currentDuelPanel:rchild("pokemonsTeam")

		for child in ivalues(pokemonsTeamPanel:getChildren()) do
			if child.pokemon then
				if child.pokemon.invalidReason then
					invalid = true
				end
			else
				ready = false
			end
		end
	end

	local warningLabel = e_currentDuelPanel:rchild("teamWarningLabel")

	warningLabel:setVisible(invalid)

	local finishSelectionButton = e_currentDuelPanel:rchild("finishSelectionButton")

	finishSelectionButton:setEnabled(ready and not invalid)
end

function refreshRepeatedPokemon(actionId)
	local pokemonsListPanel = e_currentDuelPanel:rchild("pokemonsList")
	local limitReached = e_pokemonSelectCurrentLimits[actionId] >= e_pokemonSelectLimits[actionId]

	for child in ivalues(pokemonsListPanel:getChildren()) do
		if child.pokemon and child.pokemon.emptyActionId == actionId and not child:isChecked() then
			local invalid = child.pokemon.invalidReason or limitReached

			child:setCustomState("invalid", invalid)

			if invalid then
				child:setTooltip(child.pokemon.invalidReason or tr("Your team already has the maximum amount for this kind of Pokémon."))
			else
				child:setTooltip()
			end
		end
	end
end

function canEditTeam()
	local finishSelectionButton = e_currentDuelPanel:rchild("finishSelectionButton")

	if finishSelectionButton:isChecked() then
		displayFadeMessage(tr("Your team is currently locked. To change your Pokémon, remove your ready status by clicking the \"Change Team\" button."), g_mouse.getCursorPosition())

		return false
	end

	local legacySelectionButton = e_currentDuelPanel:rchild("legacySelectionButton")

	if legacySelectionButton:isChecked() then
		displayFadeMessage(tr("You are currently in manual mode. To edit your team through the interface, enable Pokémon selection again."), g_mouse.getCursorPosition())

		return false
	end

	return true
end

function canEditPokemon(pokeballId)
	if modules.game_pokemon and modules.game_pokemon.isPokemonActive(pokeballId) then
		displayFadeMessage(tr("You can't edit your current Pokémon. Call it back to its Poké Ball to be able to change its details."), g_mouse.getCursorPosition())

		return false
	end

	return true
end

function onClickTeamPokemon(widget, mousePos, button)
	if not canEditTeam() then
		return
	end

	if button == MouseButton.Left then
		removePokemonFromTeam(widget, true)
	elseif button == MouseButton.Right then
		setupEditPokemonDetails(widget.pokemon, widget.pokeballId)
	end
end

function onClickListPokemon(widget, mousePos, button)
	if not canEditTeam() then
		return
	end

	if button == MouseButton.Left then
		if widget:isChecked() then
			removePokemonFromTeam(widget, true)
		else
			addPokemonToTeam(widget, true)
		end
	elseif button == MouseButton.Right then
		setupEditPokemonDetails(widget.pokemon, widget.pokeballId)
	end
end

function onClickTransformCustomizingPokemon()
	if not canEditTeam() then
		return
	end

	local pokemonDetailsPanel = e_currentDuelPanel:rchild("pokemonDetails")
	local pokemon = pokemonDetailsPanel.pokemon
	local pokeballId = pokemonDetailsPanel.pokeballId

	if not canEditPokemon(pokeballId) then
		return
	end

	if not pokemon.transformations then
		return
	end

	local nextTransformationIndex = pokemon.currentTransformation + 1

	if nextTransformationIndex > pokemon.transformations then
		nextTransformationIndex = 1
	end

	g_game.sendExtended(e_opcode, "pokemon-select-change-transformation", pokeballId, nextTransformationIndex)
end

function onChildFocusChangeHeldPanel(widget, focused, oldFocused, reason)
	if reason ~= FocusReason.Mouse then
		return
	end

	if not canEditTeam() then
		return
	end

	local pokeballId = widget:getParent().pokeballId

	if not canEditPokemon(pokeballId) then
		if oldFocused then
			e_guarderEvents:readdEvent("restore-held", function()
				oldFocused:focus()
			end)
		end

		return
	end

	local slot = widget.slot

	g_game.sendExtended(e_opcode, "pokemon-select-change-inactive-held", pokeballId, slot)
end

function onClickLockTeam(widget)
	local oldLocked = widget:isChecked()
	local locked = not oldLocked

	changeTeamLock(locked, true)
end

function onClickChooseTeamManually(widget)
	local oldLegacy = widget:isChecked()
	local legacy = not oldLegacy
	local text

	if legacy then
		text = tr("This will disable the usage of the Pokémon selection interface to choose your team for this and future duels. You will choose your team manually and will use the Pokémon in your inventory when the timer is up. Your team members won't be able to see the Pokémon you've chosen.\n\nWhen you finish choosing your Pokémon, you can open this interface again and click on the \"Ready\" button. Once all players are ready, the match starts.\n\nDo you want to proceed?")
	else
		text = tr("This will enable the usage of the Pokémon selection interface to choose your team for this and future duels. You can change back to manual mode at any time.\n\nDo you want to proceed?")
	end

	local function yesFunc()
		setPokemonSelectLegacyMode(legacy, true)

		if legacy then
			hideManagement()
		end

		checkTeamReady()
	end

	g_game.displayYesNoBox(text, yesFunc, nil, true)
end

function updatePokemonSelectSearch()
	local filterHeader = e_currentDuelPanel:rchild("filterHeader")
	local tiers = {}
	local tierFilterPanel = filterHeader:rchild("tierFilter")

	for child in ivalues(tierFilterPanel:getChildren()) do
		if child:isChecked() then
			table.insertTable(tiers, child.tiers)
		end
	end

	local clans = {}
	local elements = {}
	local clanFilterPanel = filterHeader:rchild("clanFilter")

	for child in ivalues(clanFilterPanel:getChildren()) do
		if child:isChecked() then
			table.insert(clans, child.clan)
			table.insertTable(elements, child.elements)
		end
	end

	local heldFilter = e_duelFiltersWindow:rchild("heldFilter")
	local mustHaveHeld = heldFilter:isChecked()
	local levelFilter = e_duelFiltersWindow:rchild("levelFilter")
	local minimumLevel = levelFilter:getValue()
	local boostFilter = e_duelFiltersWindow:rchild("boostFilter")
	local minimumBoost = boostFilter:getValue()
	local searchEditWidget = filterHeader:rchild("searchPokemonEdit")
	local text = searchEditWidget:getText():utf8lower()
	local pokemonsListPanel = e_currentDuelPanel:rchild("pokemonsList")

	for child in ivalues(pokemonsListPanel:getChildren()) do
		local visible = child.pokemon ~= nil

		if visible then
			if not table.empty(tiers) then
				local found = false

				for tier in ivalues(tiers) do
					if tier == child.pokemon.tier then
						found = true

						break
					end
				end

				if not found then
					visible = false
				end
			end

			if not table.empty(clans) then
				local found = false

				if child.pokemon.clans then
					for clan in ivalues(clans) do
						if table.find(child.pokemon.clans, clan) then
							found = true

							break
						end
					end
				else
					for element in ivalues(elements) do
						if table.find(child.pokemon.elements, element) then
							found = true

							break
						end
					end
				end

				if not found then
					visible = false
				end
			end

			if mustHaveHeld and not child.pokemon.helds then
				visible = false
			end

			if minimumLevel > child.pokemon.level then
				visible = false
			end

			if minimumBoost > 0 and (not child.pokemon.boost or minimumBoost > child.pokemon.boost) then
				visible = false
			end

			if not child.searchText:sequentialFind(text) then
				visible = false
			end
		end

		child:setVisible(visible)
	end
end
