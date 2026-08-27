-- chunkname: @/assets/modules/game_pokedex/pokedex.klua

local p_opCode = AdditionalExtendedIds.Pokedex
local p_showAnimation, p_isTrackingMouse, p_currentPokemonInfo
local p_currentMoves = {}
local p_locationsToRemove = {}
local p_list
local p_listWidgetStyle = "PokemonListWidget"
local p_setupDone = false
local s_showUnknowns = true
local s_sortByName = false
local s_showImage = true
local s_filterByCatch = CatchFilters.All
local p_drops = {}
local p_currentDropIndex = 1
local p_currentDropTitle = "default"

function init()
	e_styler = g_styler:fork("pokedex")
	e_pokedexWindow = e_styler:createWidget("PokedexWindow", g_gameRootPanel)

	e_tabBar:setContentWidget(e_tabBarContent)
	e_tabBar:setStyler(e_styler)

	e_infoButton = e_tabBar:addTab(tr("Information"), nil, "@FontAwesome-blackglowed-28sp-xf03a")
	e_infoPanel = e_infoButton.tabPanel:child("scrollArea")
	e_movesButton = e_tabBar:addTab(tr("Moves"), e_styler:createWidget("PokemonMoves"), "@FontAwesome-blackglowed-26sp-xf7e4")
	e_movesPanel = e_movesButton.tabPanel:child("moveList")
	e_statsButton = e_tabBar:addTab(tr("Stats"), e_styler:createWidget("PokemonStats"), "@FontAwesome-regularblackglowed-30sp-xf080")
	e_statsPanel = e_statsButton.tabPanel:rchild("statsContainer")
	e_effPanel = e_tabBar:addTab(tr("Effectiveness"), e_styler:createWidget("PokemonEffectiveness"), "@FontAwesome-blackglowed-26sp-xf24e").tabPanel:child("scrollArea")
	e_dropButton = e_tabBar:addTab(tr("Drops"), e_styler:createWidget("PokemonDrops"), "/assets/images_ui/game/bag")
	e_dropPanel = e_dropButton.tabPanel:rchild("dropList")

	connect(e_tabBar, "onSelectionChange", onSelectionChange)
	addStatsWidgets()
	bindNavKeys(e_pokedexWindow, e_searchEdit, e_infoPanel, e_effPanel)

	e_movePopup = g_styler:createWidget("MovePopup", g_gameRootPanel)
	e_guarderEvents = guarder.new()
	e_guarderTrack = guarder.new()
	e_guarderLocations = guarder.new()
	e_guarder = guarder.new(e_guarderEvents, e_guarderTrack, e_guarderLocations, e_pokedexWindow, e_movePopup)

	e_guarder:connect(g_game, "onGameEnd", hide)
	e_guarder:connect(g_game, "onToggleFullMap", onToggleFullMap)
	e_guarder:connect(e_pokemonList, "onChildFocusChange", onPokemonChanged)
	e_guarder:connect(e_movePopup, "onVisibilityChange", function(self, visible)
		if not visible then
			_stopTrackingMouse()
		end
	end)

	if modules.game_minimap then
		e_guarder:connect(modules.game_minimap.getMinimapWidget(), "onCameraFloorChange", onCameraFloorChange)
	end

	g_game.handleExtended(p_opCode, parsePokedex)

	s_showUnknowns = g_settings.getBoolean("pokedex-show-unkowns", s_showUnknowns)
	s_sortByName = g_settings.getBoolean("pokedex-sort-by-name", s_sortByName)
	s_showImage = g_settings.getBoolean("pokedex-show-image", s_showImage)
	s_filterByCatch = g_settings.getNumber("pokedex-filter-catch", s_filterByCatch)

	toggleImage(e_toggleImage, s_showImage)

	for i = 1, MAX_POKEMON do
		e_styler:createWidget(p_listWidgetStyle .. "Placeholder", e_pokemonList)
	end
end

function terminate()
	g_settings.set("pokedex-show-unkowns", s_showUnknowns)
	g_settings.set("pokedex-sort-by-name", s_sortByName)
	g_settings.set("pokedex-show-image", s_showImage)
	g_settings.set("pokedex-filter-catch", s_filterByCatch)

	if modules.game_minimap then
		clearMinimap()
	end

	g_game.unhandleExtended(p_opCode)
	e_guarder:destroy()
end

function show()
	if g_game.isOnline() then
		p_showAnimation = false

		e_tabBar:selectTab(e_tabBar:getTabs()[1])
		e_searchEdit:setText("")
		e_searchEdit:recursiveFocus()
		e_pokedexWindow:show()
		e_pokedexWindow:raise()
		e_pokedexWindow:focus()
		g_game.playInterfaceSound("pokedex")
	end
end

function hide()
	e_pokedexWindow:hide()
end

function toggle()
	if e_pokedexWindow:isVisible() then
		hide()
	else
		open()
	end
end

function open()
	local pokedex = g_localPlayer:getInventoryItem(Slots.Pokedex)

	if pokedex then
		g_game.useWith(pokedex, g_localPlayer)
	end
end

function bindNavKeys(...)
	for widget in ivalues({
		...
	}) do
		widget:bindKeyPress("Up", function()
			e_pokemonList:focusPreviousChild(FocusReason.Keyboard)
		end)
		widget:bindKeyPress("Down", function()
			e_pokemonList:focusNextChild(FocusReason.Keyboard)
		end)
		widget:bindKeyPress("Tab", function()
			if not e_searchEdit:isActive() then
				e_searchEdit:recursiveFocus()
			else
				e_searchEdit:unfocus()
			end
		end)
	end
end

function parsePokedex(kind, ...)
	if kind == "list" then
		show()
		parsePokemonList(...)
	elseif kind == "request" then
		parsePokemonInfo(...)
	end
end

function parsePokemonList(list, id, info)
	if p_setupDone then
		toggleSort(e_toggleSort, false)
	end

	p_list = list

	parsePokemonInfo(info, true)

	local oldList = _.clone(list)

	list = {}

	for poke in ivalues(oldList) do
		list[poke[2]] = poke
	end

	for i = 1, MAX_POKEMON do
		local widget

		if not list[i] then
			widget = addFakePokemon(i)
		else
			widget = addPokemon({
				id = list[i][2],
				name = list[i][1]:ucnonspaces(),
				caught = list[i][3]
			})

			widget:on()
		end

		if i == id and p_currentPokemonInfo.id == id and widget then
			widget:focus()

			widget.info = info
		end
	end

	toggleUnknowns(e_toggleUnkowns, s_showUnknowns)
	toggleSort(e_toggleSort, s_sortByName, true)
	toggleCatch(e_toggleCatch, s_filterByCatch)

	p_setupDone = true
end

function parsePokemonInfo(info, load)
	if not load and info.id and p_currentPokemonInfo and p_currentPokemonInfo.id ~= info.id then
		local selectedLabel = e_pokemonList:getFocusedChild()

		if not selectedLabel or selectedLabel.listInfo.id ~= info.id and info.shinyId == 0 then
			return
		end

		selectedLabel.info = info
	end

	_stopTrackingMouse()

	local visualName = info.visualName or info.name

	if not info.id then
		info.name = UNKNOWN_POKEMON_NAME
		info.id = 0
		info.isUnknown = true
		visualName = info.name
	end

	p_currentPokemonInfo = table.recursivecopy(info)

	e_currentName:setText(visualName)
	e_currentNumber:setText(string.format("#%03d", info.id))

	local tierConfig
	local pokemonTier = info.tier

	if pokemonTier then
		tierConfig = PokemonTiers[pokemonTier]
	end

	if tierConfig then
		e_currentTier:show()
		e_currentTier:setText(tierConfig.name)
		e_currentTier:setIconSource(tierConfig.image)
	else
		e_currentTier:hide()
	end

	local firstCatchInfo = info.firstCatchInfo

	if firstCatchInfo and firstCatchInfo.expToWin then
		e_currentFirstCatch:show()
		e_currentFirstCatch:setTooltip(string.format("%s: %s", tr("First Catch XP"), tr(firstCatchInfo.expToWin)))
		e_currentFirstCatch:setChecked(firstCatchInfo.isCatched or firstCatchInfo.alreadyDidExp)
	else
		e_currentFirstCatch:hide()
	end

	e_masterBallBoost:setVisible(info.masterball and info.masterball.boost)

	if info.masterball and info.masterball.boost then
		e_masterBallBoost:setTooltip(string.format(e_masterBallBoost.baseText, info.masterball.boost))
	end

	local pokeImage = gameutil.getPokeImage(info.id)

	if pokeImage ~= "" and not gameutil.hasImage(pokeImage) then
		pokeImage = POKEMON_IMAGE_PLACEHOLDER
	else
		pokeImage = gameutil.getPokeImage(info.id, info.shinyId)
	end

	e_pokeImage:setImageSource(pokeImage)
	e_pokeImage:setOn(not info.isUnknown)
	e_pokeImage:forwardTransitions()

	if p_showAnimation then
		local animation = e_pokeImage:applyAnimation("rotation", "100ms 1", OTMLNode.fromTable({
			"0",
			"5",
			"-5",
			"0"
		}))

		e_pokeImage:applyAnimation("size", "100ms 2 alternate", OTMLNode.fromTable({
			PokemonImageSizes[1],
			PokemonImageSizes[2]
		}))
		e_guarder:rescheduleEvent("finish-animation", function()
			e_pokeImage:cancelTransitions()

			if e_pokeImage:getRotation() ~= 0 then
				e_pokeImage:setRotation(0)
				e_pokeImage:setSize(PokemonImageSizes[1])
			end
		end, 600)
	else
		p_showAnimation = true
	end

	local hasShiny = false

	if info.shinyIds then
		hasShiny = #info.shinyIds > 0
	end

	e_pokeBackground:setChecked(hasShiny)
	e_movesPanel:destroyChildren()
	e_allowedClansDuel:destroyChildren()
	e_pokemonRoles:destroyChildren()
	e_infoPanel:setText("")
	e_flags:off()
	e_allowedClansDuel:off()
	e_pokemonRoles:off()

	if info.info then
		e_infoPanel:setText(string.format("%s: %s\n%s", tr("Name"), visualName, info.info:sub(0, -2)))
	end

	e_movesetSwitch:unchange()
	e_movesetSwitch:off()
	e_dropsSwitch:unchange()
	e_dropsSwitch:off()
	e_dropsSwitch:hide()

	p_currentMoves = {}

	gameutil.updateMoveElement(e_firstElement, info.firstElement)
	gameutil.updateMoveElement(e_secondElement, info.secondElement)
	e_tabBar:setVisible(not info.isUnknown)
	e_tabBarContent:setVisible(not info.isUnknown)
	e_tabBarTitle:setVisible(not info.isUnknown)

	if info.isUnknown then
		e_locationButton:hide()
		e_pokelogButton:hide()

		return
	end

	if info.moves then
		parsePokemonMoveset(info.moves, info.movesPvp)
	end

	if info.stats then
		setStatValue(e_statsPanelHP, info.stats.healthLevel)
		setStatValue(e_statsPanelDEF, info.stats.def)
		setStatValue(e_statsPanelSPD, info.stats.speed)
		setStatValue(e_statsPanelDMG, info.stats.attack)
		setStatValue(e_statsPanelDPS, info.stats.dps)
		e_flagHeavy:setVisible(info.stats.isHeavy)
		e_flagFast:setVisible(info.stats.isFast)
		e_flagPVE:setVisible(info.stats.isOnlyPVE)
		e_flags:setOn(info.stats.isHeavy or info.stats.isFast or info.stats.isOnlyPVE)
	end

	if info.allowedClansDuel then
		e_allowedClansDuel:on()

		local tableSize = #info.allowedClansDuel

		for clan in ivalues(info.allowedClansDuel) do
			local widget = e_styler:createWidget("PokemonClan", e_allowedClansDuel)

			widget:setIconSource(gameutil.getClanImage(clan))

			if tableSize > 1 then
				widget:setTooltip(tr("Only members of %s clans can use this Pokémon in PvP matches", string.formatStrings(info.allowedClansDuel, tr("and"), string.ucnonspaces)))
			else
				widget:setTooltip(tr("Only members of %s clan can use this Pokémon in PvP matches", clan:ucnonspaces()))
			end
		end
	end

	if info.eff then
		e_effPanel.verticalScrollBar:reset()

		local effectivenesses = {
			superEffective = "Super effective",
			veryIneffective = "Very ineffective",
			ineffective = "Ineffective",
			null = "Null",
			normal = "Normal",
			effective = "Effective"
		}

		for k, v in pairs(effectivenesses) do
			local panel = e_effPanel:rchild(k .. "Panel")
			local text = e_effPanel:rchild(k)
			local elements = e_effPanel:rchild(k .. "Elements")
			local list = info.eff[v]

			panel:setVisible(list ~= nil)
			text:setText(string.format(text.baseText, visualName))
			elements:destroyChildren()

			if list then
				for _, element in ipairs(list) do
					local widget = e_styler:createWidget("PokemonElement", elements)

					gameutil.updateMoveElement(widget, element)
				end
			end
		end
	end

	e_dropPanel:destroyChildren()

	p_drops = {}

	e_dropButton.tabPanel:setChanged(info.drops and #info.drops > 0)

	if info.drops then
		local hasFoundDrops = false

		for _, dropsConfig in ipairs(info.drops) do
			local title = dropsConfig.title
			local drops = dropsConfig.drops

			table.sort(drops, function(a, b)
				return a.chance > b.chance
			end)
			table.insert(p_drops, {
				title = title,
				drops = drops
			})

			if not p_currentDropTitle or p_currentDropTitle == title then
				populateDropPanel(title, drops)

				hasFoundDrops = true
			end
		end

		if not hasFoundDrops then
			local dropsConfig = p_drops[1]

			p_currentDropIndex = 1

			populateDropPanel(dropsConfig.title, dropsConfig.drops, true)
		end
	end

	if info.roles then
		e_pokemonRoles:on()

		local pveRoles = info.roles.PvE
		local pvpRoles = info.roles.PvP

		if pveRoles then
			for role in pairs(pveRoles) do
				local roleIcon = e_styler:createWidget("RoleIcon", e_pokemonRoles)
				local config = PokemonRoles[role]

				roleIcon:setIconSource(config.PvE)
				roleIcon:setTooltip(config.tooltip .. " - " .. "PvE")
			end
		end

		if pvpRoles then
			for role in pairs(pvpRoles) do
				local roleIcon = e_styler:createWidget("RoleIcon", e_pokemonRoles)
				local config = PokemonRoles[role]

				roleIcon:setIconSource(config.PvP)
				roleIcon:setTooltip(config.tooltip .. " - " .. "PvP")
			end
		end
	end

	e_dropButton:setVisible(info.drops ~= nil)
	e_locationButton:setVisible(info.locations ~= nil)
	e_pokelogButton:setVisible(info.hasPokelog)
	e_pokelogButton:setChanged(not info.locations)

	if e_tabBar:getCurrentTab() == e_dropButton and not info.drops then
		e_tabBar:selectTab(e_infoButton)
	end

	if info.drops and table.size(info.drops) > 1 then
		e_dropsSwitch:on()
	end

	if e_tabBar:getCurrentTab() == e_dropButton then
		emit(e_tabBar, "onSelectionChange", e_dropButton)
	end
end

function changeSwitchDropName(title)
	local text = title:ucnonspaces()

	e_tabBarTitle:setText(text)
end

function changeDropVersion()
	local nextIndex = p_currentDropIndex + 1

	if not p_drops[nextIndex] then
		nextIndex = 1
	end

	p_currentDropIndex = nextIndex

	local config = p_drops[nextIndex]

	e_dropsSwitch:show()
	populateDropPanel(config.title, config.drops, true)
end

function populateDropPanel(title, drops, changeTitle)
	e_dropPanel:destroyChildren()

	p_currentDropTitle = title

	if changeTitle and e_dropButton:isFocused() then
		changeSwitchDropName(title)
	end

	for _, drop in ipairs(drops) do
		local e_dropPanel = e_styler:createWidget("PokemonDropInfo", e_dropPanel)

		e_dropPanel:child("item"):setItemId(drop.itemId)
		e_dropPanel:child("name"):setText(gameutil.formatItemName(drop.itemName))
		e_dropPanel:child("count"):setText(string.format("%d-%d", drop.countMin or 1, drop.countMax))

		local chanceLabel = e_dropPanel:child("chance")

		if drop.chance / 1000 > 1 then
			if drop.radius2 and drop.radius2 ~= 1 then
				e_dropPanel:child("radiusChance"):setText(string.format("%.1f%%", math.min(100, drop.radius2 * drop.chance / 1000)))
			elseif drop.radius3 and drop.radius3 ~= 1 then
				e_dropPanel:child("radiusChance"):setText(string.format("%.1f%%", math.min(100, drop.radius3 * drop.chance / 1000)))
				e_dropPanel:child("radiusChance"):change()
			end

			chanceLabel:uncheck()
			chanceLabel:setChanged(drop.radius2 ~= nil or drop.radius3 ~= nil)
			chanceLabel:setText(string.format("%.1f%%", drop.chance / 1000))
		else
			chanceLabel:check()
		end
	end
end

function parsePokemonMoveset(moves, movesPvp)
	p_currentMoves.pve = moves

	if movesPvp and type(movesPvp) == "table" and not table.empty(movesPvp) and not _.same(movesPvp, moves) then
		p_currentMoves.pvp = movesPvp

		local movesCopy = _.clone(moves)
		local movesPvpCopy = _.clone(movesPvp)

		for move in ivalues(movesCopy) do
			move.cooldown = nil
		end

		for move in ivalues(movesPvpCopy) do
			move.cooldown = nil
		end

		if _.same(movesCopy, movesPvpCopy) then
			for i, move in ipairs(movesPvp) do
				if moves[i].cooldown and moves[i].cooldown ~= move.cooldown then
					moves[i].cooldownPvp = move.cooldown
				end
			end
		else
			e_movesetSwitch:on()
		end
	end

	addPokemonMoves(moves)

	if e_tabBar:getCurrentTab() == e_movesButton then
		emit(e_tabBar, "onSelectionChange", e_movesButton)
	end
end

function addPokemonMoves(moves)
	if type(moves) == "table" then
		if table.empty(moves) then
			local label = e_styler:createWidget("ItalicLabel", e_movesPanel)

			label:setTextAutoResize(true)
			label:setText(tr("Empty"))
		else
			for _, move in pairs(moves) do
				local movePanel = e_styler:createWidget("PokemonMoveItem", e_movesPanel)

				movePanel.info = move

				movePanel:child("itemIcon"):setItemId(move.icon)

				if move.element and gameutil.isNoTypeElement(move.element) then
					move.element = Elements.Normal
				end

				if move.type and type(move.type) == "string" then
					move.type = string.explode(move.type, "/")
				end

				if move.effect and type(move.effect) == "string" then
					move.effect = string.explode(move.effect, "/")
				end
			end
		end
	elseif moves then
		local label = e_styler:createWidget("ResizableLabel", e_movesPanel)

		label:setText(moves)
	end
end

function addPokemon(info)
	local widget = createOrGetPokemonWidget(info.id)

	widget.listInfo = info

	if widget.replaced then
		widget:resetFirstDraw()
	end

	return widget
end

function addFakePokemon(id)
	local pokeImage = gameutil.getPokeImage(id)

	if pokeImage ~= "" and not gameutil.hasImage(pokeImage) then
		return
	end

	local widget = addPokemon({
		isUnknown = true,
		caught = false,
		id = id,
		name = UNKNOWN_POKEMON_NAME
	})

	widget:setOn(e_toggleUnkowns:isOn())

	return widget
end

function addStatWidget(text)
	local panel = e_styler:createWidget("PokemonStat", e_statsPanel)

	panel:child("text"):setText(text)

	return panel:child("percent")
end

function addStatsWidgets()
	e_statsPanelHP = addStatWidget(tr("Health"))
	e_statsPanelDEF = addStatWidget(tr("Defense"))
	e_statsPanelSPD = addStatWidget(tr("Speed"))
	e_statsPanelDMG = addStatWidget(tr("Damage"))
	e_statsPanelDPS = addStatWidget(tr("DPS"))
end

function createOrGetPokemonWidget(id)
	local widget = e_pokemonList:getChildByIndex(id)

	widget = widget or e_styler:createWidget(p_listWidgetStyle .. "Placeholder", e_pokemonList)

	return widget
end

function setStatValue(widget, value)
	if value > 0 then
		value = math.max(8, value)

		if widget:getPercent() < 8 then
			widget:setPercent(8)
		end

		widget:child("overlay"):show()
		widget:applyTransition("percent", value, "0.2s cubic")
		widget:setChecked(value > 100)
	else
		widget:child("overlay"):hide()
		widget:uncheck()
	end
end

function switchMoveset()
	e_movesPanel:destroyChildren()

	local isPVP = e_movesetSwitch:isChanged()

	if isPVP then
		addPokemonMoves(p_currentMoves.pve)
	else
		addPokemonMoves(p_currentMoves.pvp)
	end

	e_movesetSwitch:setChanged(not isPVP)
	changeMovesetName()
end

function changeMovesetName()
	e_tabBarTitle:setText(e_movesetSwitch:isChanged() and tr("Moves PVP") or tr("Moves PVE"))
end

function toggleUnknowns(self, showUnknowns)
	if showUnknowns == nil then
		showUnknowns = not self:isOn()
		s_showUnknowns = showUnknowns
	end

	e_pokemonList:setLayoutUpdatesEnabled(false)

	for child in ivalues(e_pokemonList:getChildren()) do
		if child.listInfo.name == UNKNOWN_POKEMON_NAME then
			child:setOn(showUnknowns)
		end
	end

	e_pokemonList:setLayoutUpdatesEnabled(true)
	self:setOn(showUnknowns)
end

function toggleSort(self, sortByName, showFocus)
	if sortByName == nil then
		sortByName = not self:isOn()
		s_sortByName = sortByName
	end

	if sortByName then
		sortFunction = sortPokemonsByName
	else
		sortFunction = sortPokemonsById
	end

	self:setOn(sortByName)
	e_pokemonList:setLayoutUpdatesEnabled(false)
	e_pokemonList:sort(SortOrder.Ascending, sortFunction)
	e_pokemonList:setLayoutUpdatesEnabled(true)

	if showFocus then
		_ensureChildVisible(e_pokemonList:getFocusedChild())
	end
end

function toggleImage(self, showImage)
	if showImage == nil then
		showImage = not self:isOn()
	end

	e_pokemonListScrollBar:setChanged(not showImage)

	p_listWidgetStyle = showImage and "PokemonListWidget" or "PokemonSmallListWidget"

	self:setOn(showImage)

	if p_list then
		p_setupDone = false

		e_guarderEvents:releaseAll()
		e_pokemonList:destroyChildren()

		s_showImage = showImage

		e_pokemonList:setLayoutUpdatesEnabled(false)

		for i = 1, MAX_POKEMON do
			e_styler:createWidget(p_listWidgetStyle .. "Placeholder", e_pokemonList)
		end

		e_pokemonList:setLayoutUpdatesEnabled(true)

		if e_pokedexWindow:isExplicitlyVisible() then
			parsePokemonList(p_list, p_currentPokemonInfo.id, p_currentPokemonInfo)
		end
	else
		s_showImage = showImage
	end
end

function toggleCatch(self, filter)
	if not filter then
		s_filterByCatch = s_filterByCatch + 1
	end

	if s_filterByCatch > CatchFilters.Last then
		s_filterByCatch = CatchFilters.All
	end

	self:setChecked(s_filterByCatch == CatchFilters.Caught)
	self:setOn(s_filterByCatch == CatchFilters.Uncaught)
	e_pokemonList:setLayoutUpdatesEnabled(false)

	local children = e_pokemonList:getChildren()

	for i, child in ipairs(children) do
		if s_filterByCatch == CatchFilters.Caught then
			child:setOn(child.listInfo.caught)
		elseif s_filterByCatch == CatchFilters.Uncaught then
			child:setOn(not child.listInfo.caught)
		else
			child:setOn(true)
		end
	end

	e_pokemonList:setLayoutUpdatesEnabled(true)
	toggleUnknowns(e_toggleUnkowns, s_showUnknowns)
end

function sortPokemonsByName(a, b)
	local nameA, nameB = a.listInfo.name, b.listInfo.name

	nameA = nameA == UNKNOWN_POKEMON_NAME and string.format("~#%03d", a.listInfo.id) or nameA
	nameB = nameB == UNKNOWN_POKEMON_NAME and string.format("~#%03d", b.listInfo.id) or nameB

	return nameA < nameB
end

function sortPokemonsById(a, b)
	return a.listInfo.id < b.listInfo.id
end

function clearMinimap(instant)
	e_guarderLocations:releaseAll()

	local minimap = modules.game_minimap.getMinimapWidget()

	for i, widget in ipairs(p_locationsToRemove) do
		if not widget:isDestroyed() then
			local function func()
				widget.pos = {
					z = -1,
					y = -1,
					x = -1
				}

				minimap:removeAlternativeWidget(widget.pos)
			end

			if instant then
				func()
			else
				e_guarder:scheduleEvent(func, i * 5)
			end
		end
	end

	p_locationsToRemove = {}
end

function formatPokemonInfoToWidgetHtml(widget)
	if not widget or not widget.listInfo then
		return
	end

	local info = widget.listInfo
	local color = "text-light-idle"

	if widget:isFocused() then
		color = "pallet-blue-focus"
	end

	widget:setHTML(string.format("#%03d - <b><font color=\"%s\">%s</font></b>", info.id, colortostring(Color.fromAlias(color)):sub(0, -3), info.name))
end

function getNextShinyId(info)
	local index = 0

	for i = 1, #info.shinyIds do
		if info.shinyId == info.shinyIds[i] then
			index = i

			break
		end
	end

	index = index + 1

	return index > #info.shinyIds and 0 or info.shinyIds[index]
end

function onPokemonChanged(self, focusedChild, unfocusedChild)
	if not s_showImage and unfocusedChild then
		formatPokemonInfoToWidgetHtml(unfocusedChild)
	end

	if not focusedChild or not focusedChild.listInfo then
		return
	end

	if not s_showImage then
		formatPokemonInfoToWidgetHtml(focusedChild)
	end

	local id = focusedChild.listInfo.id

	if p_currentPokemonInfo and p_currentPokemonInfo.id == id then
		return
	end

	if focusedChild.listInfo.name ~= UNKNOWN_POKEMON_NAME then
		g_game.sendExtended(p_opCode, "request", id, 0)
	else
		parsePokemonInfo({
			isUnknown = true,
			id = id,
			name = UNKNOWN_POKEMON_NAME
		})
	end
end

function onPokemonFirstDraw(self)
	local fps = math.max(1, g_painter.getFps())

	if fps < 100 and p_setupDone and s_showImage then
		_loadPlaceholderIcon(self)
		e_guarderEvents:scheduleEvent(function()
			_setupPlaceholder(self, true)
		end, math.clamp(2000 / fps, 20, 400))
	else
		_setupPlaceholder(self)
	end
end

function onPokemonRedraw(self)
	local info = self.listInfo

	if s_showImage then
		self:child("name"):setText(info.name)
		self:child("number"):setText(string.format("#%03d", info.id))
		self:child("caught"):setVisible(info.caught)

		local imageWidget = self:child("image")
		local pokeImage = gameutil.getPokeImage(info.id)

		if pokeImage ~= "" and not gameutil.hasImage(pokeImage) then
			pokeImage = POKEMON_IMAGE_PLACEHOLDER
		end

		imageWidget:setImageSource(pokeImage)
		imageWidget:setOn(info.isUnknown ~= true)
	else
		formatPokemonInfoToWidgetHtml(self)
		self:setImageColor(info.caught and "white" or "alpha")
	end
end

function onLocationButtonClicked()
	if not p_currentPokemonInfo then
		return
	end

	local info = p_currentPokemonInfo

	if info.name ~= UNKNOWN_POKEMON_NAME and info.locations then
		local minimap = modules.game_minimap.getMinimapWidget()

		clearMinimap(true)

		for i, position in ipairs(info.locations) do
			e_guarderLocations:scheduleEvent(function()
				local widget = e_styler:createWidget("LocationMark")
				local cameraPos = minimap:getCameraPosition()

				widget.sourcePos = _.clone(position)
				position.z = cameraPos.z

				minimap:addAlternativeWidget(widget, position, -10)
				_updateMinimapWidget(minimap, widget, cameraPos)
				_.push(p_locationsToRemove, widget)
			end, i * 2)
		end

		modules.game_minimap.showFullMap()
		hide()
	end
end

function onPokelogButtonClicked()
	if not p_currentPokemonInfo then
		return
	end

	local info = p_currentPokemonInfo

	if info.name ~= UNKNOWN_POKEMON_NAME and info.hasPokelog then
		modules.game_profile.Pokelog.openPokelog(0, info.name)
	end
end

function onChangeVersion()
	if not p_currentPokemonInfo then
		return
	end

	local info = p_currentPokemonInfo

	if info.name ~= UNKNOWN_POKEMON_NAME and info.shinyIds then
		local shinyId = getNextShinyId(info)

		g_game.sendExtended(p_opCode, "request", info.id, shinyId)
	end
end

function onSearchTextChange()
	local selected
	local search = e_searchEdit
	local searchText = search:getText():lower()

	for child in ivalues(e_pokemonList:getChildren()) do
		local text = string.format("%s#%03d", child.listInfo.name:lower(), child.listInfo.id)

		if (searchText:len() == 0 or string.find(text, searchText, 1, true) ~= nil) and child:isOn() then
			if not selected or child:isFocused() then
				selected = child
			end

			child:setVisible(true)
		else
			if not s_showImage and child:isFocused() then
				e_guarder:addEvent(function()
					formatPokemonInfoToWidgetHtml(child)
				end)
			end

			child:setVisible(false)
		end
	end

	if selected then
		if not selected:isFocused() then
			e_pokemonList:focusChild(selected, FocusReason.Mouse)
		else
			_ensureChildVisible(selected)
		end
	end
end

function onSelectionChange(self, tab)
	if tab == e_movesButton and e_movesetSwitch:isOn() then
		e_movesetSwitch:show()
		changeMovesetName()

		return
	end

	if tab == e_dropButton and e_dropsSwitch:isOn() then
		e_dropsSwitch:show()
		changeSwitchDropName(p_currentDropTitle)

		return
	end

	e_tabBarTitle:setText(tab:getText())
	e_movesetSwitch:hide()
	e_dropsSwitch:hide()
end

function onToggleFullMap(visible)
	if not visible then
		clearMinimap()
	end
end

function onCameraFloorChange(minimap, cameraPos)
	if table.empty(p_locationsToRemove) then
		return
	end

	for widget in ivalues(p_locationsToRemove) do
		_updateMinimapWidget(minimap, widget, cameraPos)
	end
end

function _updateMinimapWidget(minimap, widget, cameraPos)
	local pos = widget.sourcePos
	local floorDistance = pos.z - cameraPos.z

	if floorDistance == 0 then
		widget:check()
		widget:setOpacity(1)
	else
		widget:uncheck()
		widget:setChanged(floorDistance > 0)

		floorDistance = math.abs(floorDistance)

		widget:setOpacity(math.clamp(0.55 - floorDistance * 0.05, 0.25, 0.5))
	end

	minimap:centerInPosition(widget, {
		x = pos.x,
		y = pos.y,
		z = cameraPos.z
	})
end

function _loadPlaceholderIcon(self)
	if self.iconLoaded then
		return
	end

	local pokeImage = gameutil.getPokeImage(self.listInfo.id)

	if pokeImage ~= "" and not gameutil.hasImage(pokeImage) then
		pokeImage = POKEMON_IMAGE_PLACEHOLDER
	end

	self:setIconSource(pokeImage)

	if self.listInfo.isUnknown ~= true then
		self:change()
	end

	self.iconLoaded = true
end

function _setupPlaceholder(self, checkDrawing)
	if checkDrawing and not self:isDrawing() or not self.listInfo then
		self:resetFirstDraw()

		return
	end

	e_pokemonList:setLayoutUpdatesEnabled(false)
	self:mergeStyle(e_styler:getStyle(p_listWidgetStyle))

	self.replaced = true

	disconnect(self, "onFirstDraw")
	connect(self, "onFirstDraw", onPokemonRedraw)

	local info = self.listInfo

	if s_showImage then
		self:setLayoutType("anchor")
		self:setLayoutUpdatesEnabled(false)

		local children = {
			"Image",
			"Name",
			"Number",
			"Caught"
		}

		for child in ivalues(children) do
			e_styler:createWidget("PokemonListWidget" .. child, self)
		end

		self:child("name"):setText(info.name)
		self:child("number"):setText(string.format("#%03d", info.id))

		local imageWidget = self:child("image")
		local pokeImage = gameutil.getPokeImage(info.id)

		if pokeImage ~= "" and not gameutil.hasImage(pokeImage) then
			lWarning("missing pokedex image %s", pokeImage)

			pokeImage = POKEMON_IMAGE_PLACEHOLDER
		end

		imageWidget:setImageSource(pokeImage)
		imageWidget:setOn(info.isUnknown ~= true)

		if info.caught then
			self:child("caught"):setVisible(true)
		end

		self:setLayoutUpdatesEnabled(true)
	else
		formatPokemonInfoToWidgetHtml(self)

		if info.caught then
			self:setImageColor("white")
		end
	end

	e_pokemonList:setLayoutUpdatesEnabled(true)
end

function _ensureChildVisible(child)
	e_guarderEvents:scheduleEvent(function()
		if child and not child:isDestroyed() and child:isExplicitlyVisible() then
			e_pokemonList:ensureChildVisibleOnTop(child)
		end
	end, 50)
end

function _stopTrackingMouse()
	if e_movePopup:isVisible() then
		return e_movePopup:hide()
	end

	e_guarderTrack:releaseAll()

	p_isTrackingMouse = nil
	p_shiftPressed = nil
end

function _onHoverChange(self, hovered)
	if p_isTrackingMouse and g_keyboard.isShiftPressed() then
		return true
	end

	if hovered then
		if not self.info then
			return true
		end

		if not p_isTrackingMouse then
			p_isTrackingMouse = true

			e_guarderTrack:connect(g_mouse, "onMouseMove", _onMouseMove)
		end

		e_movePopup:update(self.info)
		e_movePopup:updatePosition()
		e_movePopup:show()
		e_movePopup:raise()
	else
		e_movePopup:hide()
	end

	return true
end

function _onMouseMove(mousePos)
	if not e_movePopup then
		return _stopTrackingMouse()
	end

	if not g_keyboard.isShiftPressed() then
		if p_shiftPressed then
			_stopTrackingMouse()

			local hoveredMove = e_movesPanel:getChildByPos(mousePos)

			if hoveredMove ~= nil and hoveredMove:isHovered() then
				emit(hoveredMove, "onHoverChange", true)
			end

			return
		else
			e_movePopup:updatePosition()
		end
	else
		p_shiftPressed = true
	end
end
