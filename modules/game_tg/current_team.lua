-- chunkname: @/assets/modules/game_tg/current_team.klua

local _setupPokemonWidgetHelds, _setupPokemonWidget, _getHeldButton, _getHeldsButtonByType, _addPokemonToSelection, _removePokemonFromSelection, _clearSelection, _hideEditView, _showEditView, _canConfirmChangeHelds, _setupOffClanWidget, _setupClansComboBox, p_editPanel, p_heldsToChoosePanel, p_changeOffClanPanel, p_currentTeam
local p_pokemonsIndexInSelection = {}
local p_extraShops = {}
local p_editHelds = {
	active = {},
	inactive = {}
}
local p_tierImageNames = {
	T3 = "tier3",
	T2 = "tier2",
	T1C = "tier1",
	T1B = "tier1",
	T1A = "tier1"
}

function onCurrentTeamVisibilityChange(visible)
	if visible then
		if not p_currentTeam then
			e_teamContent:destroyChildren()
			g_game.sendExtended(e_opcode, "get-current-team")
		else
			getResetsInfo()
		end
	end
end

function initCurrentTeam()
	p_editPanel = e_currentTeam:rchild("rightPanel")
	p_heldsToChoosePanel = e_currentTeam:rchild("heldsToChoosePanel")
end

function cleanCurrentTeamVariables()
	p_currentTeam = nil
	p_extraShops = {}
	p_pokemonsIndexInSelection = {}
	p_editHelds = {
		active = {},
		inactive = {}
	}

	cleanChangeOffClanAndBackground()
end

function _getHeldButton(type, slot)
	return p_editPanel:rchild(type .. slot)
end

function _getHeldsButtonByType(type)
	local content = p_editPanel:rchild(type .. "Content")

	return content and content:getChildren()
end

function onPokemonWidgetFirstDraw(self)
	self:setLayoutUpdatesEnabled(false)
	self:mergeStyle(e_styler:getStyle("PokemonWidget"))

	local dummy = e_styler:createWidget("PokemonWidget")

	dummy:getLayout():disableUpdates()

	for child in ivalues(dummy:getChildren()) do
		child:setParent(self, true)
	end

	dummy:destroy()
	disconnect(self, "onFirstDraw")
	_setupPokemonWidget(self)
	self:setLayoutUpdatesEnabled(true)
end

function _setupPokemonWidgetHelds(pokemonWidget, config)
	local heldsPanel = pokemonWidget:rchild("helds")

	heldsPanel:destroyChildren()

	if config.helds then
		for held in ivalues(config.helds) do
			local widget = e_styler:createWidget("PokemonHeldItem", heldsPanel)

			widget:setItemId(held.itemId)
			widget:setTooltip(held.name)
			widget:change()
		end
	end

	if config.inactiveHelds then
		for held in ivalues(config.inactiveHelds) do
			local widget = e_styler:createWidget("PokemonHeldItem", heldsPanel)

			widget:setItemId(held.itemId)
			widget:setTooltip(held.name)
			widget:change()
		end
	end
end

function _setupPokemonWidget(self)
	self:rchild("chooseOffClanButton"):setVisible(self.extraPokemon and hasInfiniteResets())

	if self.extraPokemon and p_tierImageNames[self.tier] then
		local tierWidget = self:rchild("tier")

		tierWidget:show()
		tierWidget:setIconSource("/assets/modules/game_duel/images/" .. p_tierImageNames[self.tier])
		tierWidget:setTooltip(tr("%s Off-Clan", self.tier))
	end

	if self.config then
		local config = self.config

		self.alreadySetup = true

		self:rchild("name"):setText(config.name:ucnonspaces())
		self:rchild("pokemon"):setImageSource(gameutil.getPokeImage(config.pokeId, config.shinyId))
		_setupPokemonWidgetHelds(self, config)
	elseif self.extraPokemon then
		self:rchild("name"):setText("Off-Clan " .. self.tier)
		self:rchild("pokemon"):setImageSource(gameutil.getPokeImage(0, 0))
	end
end

function populateCurrentTeam(team, extraPokemonsByTier)
	p_currentTeam = team

	_clearSelection()
	e_teamContent:destroyChildren()

	local playerExtraPokemonsByTier = p_currentTeam.extraPokemonsByTier

	p_currentTeam.extraPokemonsIdentifierMap = {}

	for _, pokemons in pairs(playerExtraPokemonsByTier) do
		for pokemon in ivalues(pokemons) do
			p_currentTeam.extraPokemonsIdentifierMap[pokemon.name:lower()] = true
		end
	end

	for tierConfig in ivalues(extraPokemonsByTier) do
		for i = 1, tierConfig.amount do
			local widget = e_styler:createWidget("PokemonPlaceholder", e_teamContent)

			widget.extraPokemon = true
			widget.tier = tierConfig.tier

			local extraPokemon = playerExtraPokemonsByTier[widget.tier] and playerExtraPokemonsByTier[widget.tier][i]

			if extraPokemon then
				widget.config = extraPokemon
				widget.findName = (extraPokemon.name .. " - " .. extraPokemon.tier):utf8lower()

				widget:setId("pokemon" .. extraPokemon.index)
			else
				widget.findName = ("off-clan" .. " - " .. tierConfig.tier):utf8lower()
			end
		end
	end

	for i, pokemon in ipairs(p_currentTeam.pokemons) do
		if not pokemon.extraPokemon then
			local widget = e_styler:createWidget("PokemonPlaceholder", e_teamContent)

			widget.tier = pokemon.tier
			widget.config = pokemon
			widget.findName = (pokemon.name .. " - " .. pokemon.tier):utf8lower()

			widget:setId("pokemon" .. pokemon.index)
		end
	end
end

function setExtraShop(items, category)
	p_extraShops[category] = items
end

function updatePokemonsByIndex(pokemons)
	local box = UIMessageBox.displayOkBox("MessageBox", "xf00c", tr("Successfully executed changes!"))

	box:setDestroyOnLoseFocus(true)
	_clearSelection(true)

	for pokemon in ivalues(pokemons) do
		local child = e_teamContent:getChildById("pokemon" .. pokemon.index)
		local config = child and child.config

		if config then
			config.helds = pokemon.helds
			config.inactiveHelds = pokemon.inactiveHelds

			if child.alreadySetup then
				_setupPokemonWidgetHelds(child, config)
			end
		end
	end
end

function selectPokemon(self)
	if p_heldsToChoosePanel:isVisible() then
		hideHeldsToChoose()
	end

	local config = self.config

	if not config and self.extraPokemon then
		changeOffClan(self)

		return
	end

	local wasSelected = self:isChecked()

	self:setChecked(not wasSelected)

	if wasSelected then
		_removePokemonFromSelection(config)
	else
		_addPokemonToSelection(config)
	end
end

function _addPokemonToSelection(config)
	p_editPanel:change()
	e_confirmSelectionButton:enable()
	e_clearSelectionButton:enable()

	local pokemonsPanel = p_editPanel:rchild("pokemons")
	local widget = e_styler:createWidget("EditPokemonImage", pokemonsPanel)

	widget:setImageSource(gameutil.getPokeImage(config.pokeId, config.shinyId))

	widget.internalIndex = config.index

	if table.empty(p_pokemonsIndexInSelection) then
		for _, heldConfig in ipairs(config.helds) do
			local button = _getHeldButton("active", heldConfig.slot)

			button:rchild("heldItem"):setItemId(heldConfig.itemId)
			button:change()

			p_editHelds.active[heldConfig.slot] = heldConfig
		end

		if hasInfiniteResets() then
			for _, heldConfig in ipairs(config.inactiveHelds) do
				local button = _getHeldButton("inactive", heldConfig.slot)

				button:rchild("heldItem"):setItemId(heldConfig.itemId)
				button:change()

				p_editHelds.inactive[heldConfig.slot] = heldConfig
			end
		end

		p_editPanel:rchild("warningDifferentHelds"):hide()
	else
		p_editPanel:rchild("warningDifferentHelds"):show()
	end

	table.insert(p_pokemonsIndexInSelection, config.index)
end

function _removePokemonFromSelection(config)
	local pokemonsPanel = p_editPanel:rchild("pokemons")

	for i, child in ipairs(pokemonsPanel:getChildren()) do
		if child.internalIndex == config.index then
			child:destroy()
			table.remove(p_pokemonsIndexInSelection, i)

			break
		end
	end

	if table.empty(p_pokemonsIndexInSelection) then
		_clearSelection()
	end

	p_editPanel:rchild("warningDifferentHelds"):setVisible(table.size(p_pokemonsIndexInSelection) > 1)
end

function onSearchTextChange(text)
	text = text:utf8lower()

	for child in ivalues(e_teamContent:getChildren()) do
		child:setVisible(string.find(child.findName, text, 1, true))
	end
end

function askClearSelection()
	g_game.displayYesNoBox(tr("Are you sure you want to clear your selection?"), function()
		_clearSelection(true)
	end, nil, true)
end

function _clearSelection(clearTeamContent)
	if clearTeamContent then
		for child in ivalues(e_teamContent:getChildren()) do
			child:uncheck()
		end
	end

	local pokemonsPanel = p_editPanel:rchild("pokemons")

	pokemonsPanel:destroyChildren()

	p_pokemonsIndexInSelection = {}

	p_editPanel:unchange()
	p_editPanel:rchild("warningDifferentHelds"):hide()
	e_confirmSelectionButton:disable()
	e_clearSelectionButton:disable()

	local activeButtons = _getHeldsButtonByType("active")

	for button in ivalues(activeButtons) do
		button:rchild("heldItem"):clearItem()
		button:unchange()
	end

	local inactiveButtons = _getHeldsButtonByType("inactive")
	local mustLock = not hasInfiniteResets()

	for button in ivalues(inactiveButtons) do
		button:rchild("heldItem"):clearItem()
		button:unchange()
		button:setCustomState("locked", mustLock)
	end

	p_editHelds.active = {}
	p_editHelds.inactive = {}
end

function _hideEditView()
	e_confirmSelectionButton:hide()
	e_clearSelectionButton:hide()
	p_editPanel:hide()
end

function _showEditView()
	e_confirmSelectionButton:show()
	e_clearSelectionButton:show()
	p_editPanel:show()
end

function showHeldsToChoose(self)
	local items = p_extraShops.helds

	if not items or table.empty(items) then
		local box = UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", ShopErrorsMessages.loadingCategory)

		box:setDestroyOnLoseFocus(true)

		return
	end

	p_heldsToChoosePanel:show()
	e_backChooseHeldsButton:show()
	_hideEditView()

	local heldsPanel = p_heldsToChoosePanel:rchild("helds")

	heldsPanel:destroyChildren()

	local clearHeld = e_styler:createWidget("HeldEditItem", heldsPanel)

	clearHeld:rchild("name"):setText(tr("Clear held"))
	clearHeld:change()

	clearHeld.clear = true
	clearHeld.type = self.type
	clearHeld.slot = self.slot

	local otherType = "active"

	if self.type == otherType then
		otherType = "inactive"
	end

	for item in ivalues(items) do
		if item.slot == self.slot and (not p_editHelds[otherType][self.slot] or p_editHelds[otherType][self.slot].itemId ~= item.itemId) then
			local widget = e_styler:createWidget("HeldEditItem", heldsPanel)

			widget:rchild("item"):setItemId(item.itemId)
			widget:rchild("name"):setText(item.name)

			widget.config = item
			widget.type = self.type
			widget.slot = self.slot
		end
	end
end

function hideHeldsToChoose()
	p_heldsToChoosePanel:hide()
	e_backChooseHeldsButton:hide()
	_showEditView()
end

function setHeldEditItem(self)
	hideHeldsToChoose()

	local button = _getHeldButton(self.type, self.slot)

	if self.clear then
		button:rchild("heldItem"):clearItem()
		button:unchange()

		p_editHelds[self.type][self.slot] = nil

		return
	end

	button:change()
	button:rchild("heldItem"):setItemId(self.config.itemId)

	p_editHelds[self.type][self.slot] = self.config
end

function _canConfirmChangeHelds()
	if table.empty(p_pokemonsIndexInSelection) then
		return false, ShopErrorsMessages.emptyList
	end

	if table.empty(p_editHelds.active) and not table.empty(p_editHelds.inactive) then
		return false, ShopErrorsMessages.needActive
	end

	local usedHelds = {}
	local activeHeldsBySlot = {}

	for _, held in pairs(p_editHelds.active) do
		if usedHelds[held.itemId] then
			return false, ShopErrorsMessages.identicalHelds
		end

		usedHelds[held.itemId] = true
		activeHeldsBySlot[held.slot] = true
	end

	for _, held in pairs(p_editHelds.inactive) do
		if usedHelds[held.itemId] then
			return false, ShopErrorsMessages.identicalHelds
		elseif not activeHeldsBySlot[held.slot] then
			return false, ShopErrorsMessages.needActive
		end

		usedHelds[held.itemId] = true
	end

	return true
end

function confirmChangeHelds()
	local canConfirm, errorMsg = _canConfirmChangeHelds()

	if not canConfirm then
		local box = UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", errorMsg)

		box:setDestroyOnLoseFocus(true)

		return
	end

	g_game.displayYesNoBox(tr("Are you sure you want to confirm these changes?"), function()
		g_game.sendExtended(e_opcode, "execute-changes", p_pokemonsIndexInSelection, p_editHelds)
	end, nil, true)
end

function changeOffClan(self)
	local widget = self
	local tier = self.tier

	if not tier then
		widget = self:getParent()
		tier = widget.tier

		if not tier then
			return
		end
	end

	showOffClansToChoose(widget, tier)
end

function cleanChangeOffClanAndBackground()
	if p_changeOffClanPanel then
		modules.menu_background.unlock(true)
	end
end

function hideOffClanPanel()
	if p_changeOffClanPanel and not p_changeOffClanPanel:isDestroyed() then
		p_changeOffClanPanel:destroy()

		p_changeOffClanPanel = nil
	end
end

function onOffClanWidgetFirstDraw(self)
	self:setLayoutUpdatesEnabled(false)
	self:mergeStyle(e_styler:getStyle("OffClanWidget"))

	local dummy = e_styler:createWidget("OffClanWidget")

	dummy:getLayout():disableUpdates()

	for child in ivalues(dummy:getChildren()) do
		child:setParent(self, true)
	end

	dummy:destroy()
	disconnect(self, "onFirstDraw")
	_setupOffClanWidget(self)
	self:setLayoutUpdatesEnabled(true)
end

function _setupOffClanWidget(self)
	local config = self.config

	self:rchild("name"):setText(config.name:ucnonspaces())
	self:rchild("pokemon"):setImageSource(gameutil.getPokeImage(config.pokemonId, config.shinyId))
end

function _setupClansComboBox()
	local comboBox = p_changeOffClanPanel:rchild("clansBox")

	comboBox:addOption(tr("All Clans"), "all")

	for clan in ivalues(AvailableTgClans) do
		if clan:lower() ~= p_currentTeam.clan:lower() then
			comboBox:addOption(clan:ucnonspaces(), clan)
		end
	end

	comboBox:setIconSource(gameutil.getClanImage())
end

function showOffClansToChoose(masterWidiget, tier)
	hideOffClanPanel()

	local list = p_extraShops[tier]

	if not list or table.empty(list) then
		local box = UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", ShopErrorsMessages.loadingCategory)

		box:setDestroyOnLoseFocus(true)

		return
	end

	modules.menu_background.lock(hideOffClanPanel)

	p_changeOffClanPanel = e_styler:createWidget("ChangeOffClanPanel", g_rootWidget)

	p_changeOffClanPanel:raiseActivate()
	_setupClansComboBox()

	local contentPanel = p_changeOffClanPanel:rchild("content")

	for pokemon in ivalues(list) do
		if not p_currentTeam.extraPokemonsIdentifierMap[pokemon.name:lower()] then
			local widget = e_styler:createWidget("OffClanPlaceHolder", contentPanel)

			widget.config = pokemon
			widget.findName = (pokemon.name .. " - " .. tier):utf8lower()
			widget.masterWidget = masterWidiget

			for clan in ivalues(pokemon.clans) do
				widget.findName = (widget.findName .. " - " .. clan):utf8lower()
			end
		end
	end
end

function updateOffClanList()
	if not p_changeOffClanPanel or p_changeOffClanPanel:isDestroyed() then
		return
	end

	local text = p_changeOffClanPanel:rchild("searchEdit"):getText():utf8lower()
	local comboBox = p_changeOffClanPanel:rchild("clansBox")
	local clan = comboBox:getCurrentOption().data
	local image

	if clan == "all" then
		image = gameutil.getClanImage()
	else
		image = gameutil.getClanImage(clan)
	end

	comboBox:setIconSource(image)

	local content = p_changeOffClanPanel:rchild("content")

	for child in ivalues(content:getChildren()) do
		local findByText = string.find(child.findName, text, 1, true)
		local findByClan = clan == "all" or table.contains(child.config.clans, clan)

		child:setVisible(findByText and findByClan)
	end
end

function selectOffClan(self)
	local masterWidget = self.masterWidget
	local message = ""
	local config = self.config

	if config.isExclusive then
		local clansText = string.formatStrings(config.clans, tr("and"), string.ucnonspaces)

		if #config.clans == 1 then
			message = tr("You won't be able to use this Pokémon in PvP duels because it is exclusive to %s clan.", clansText)
		else
			message = tr("You won't be able to use this Pokémon in PvP duels because it is exclusive to %s clans.", clansText)
		end

		message = message .. " "
	end

	message = message .. tr("Are you sure you want to select %s as one of your Off-Clan %s?", config.name:ucnonspaces(), masterWidget.tier)

	local delay

	if not hasInfiniteResets() then
		message = message .. " " .. tr("Be careful, since you don't have infinite resets, you won't be able to switch this Off-Clan until you change your clan again.")
		delay = 3
	end

	local masterIndex = masterWidget.config and masterWidget.config.index
	local identifier = self.config.identifier

	g_game.displayYesNoBox(message, function()
		modules.menu_background.unlock(true)
		g_game.sendExtended(e_opcode, "change-off-clan", identifier, masterIndex)
	end, nil, true, nil, nil, nil, delay)
end

function changeOffClanSucess()
	local box = UIMessageBox.displayOkBox("MessageBox", "xf00c", tr("The Off-Clan has changed."))

	box:setDestroyOnLoseFocus(true)
end
