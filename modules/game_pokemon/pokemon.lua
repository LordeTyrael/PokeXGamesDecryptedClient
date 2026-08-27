-- chunkname: @/assets/modules/game_pokemon/pokemon.klua

local p_opcode = AdditionalExtendedIds.Pokemon
local p_activePokeId, p_lastActivePokeId, p_lastCalledPokeId, p_lastFocusedPanelId, p_happiness, p_unfocusEvent, p_regenFactor
local p_isPokemonHungry = false
local p_isTeleportEnabled = true
local p_isInFight = false
local p_callHotkeys = {}
local p_pokeStopHotkey
local p_pokemonInfo = {}
local p_pokemonNameByItemId = {}
local p_isPokeviewActive = false
local s_teamDisplayOrder = {}

s_interfacePosition = InterfacePosition.Default
s_unfocusData = PokemonUnfocusData.Default
s_showFocusFirst = true
s_showHotkeys = false
s_showHealthPercentage = false
s_showInFight = false
s_blockLeftClick = false
s_blockDefaultDrag = false
s_keepSizeAtMaximum = false
s_orderWithCrosshairs = false
s_legacy = false
s_showFps = false

function init()
	e_styler = g_styler:fork("pokemon")
	e_pokemonTeamPanel = e_styler:createWidget("PokemonTeamPanel", g_gameRootPanel)
	e_fightControlPanel = e_styler:createWidget("FightControlPanel", g_gameRootPanel)
	e_preferredPokeballSelector = e_styler:createWidget("PreferredPokeballSelector", g_gameRootPanel)
	e_fightModeRadioGroup = UIRadioGroup.create()

	e_fightModeRadioGroup:addWidget(e_fightOffensiveBox)
	e_fightModeRadioGroup:addWidget(e_fightBalancedBox)
	e_fightModeRadioGroup:addWidget(e_fightDefensiveBox)
	connect(e_preferredPokeballSelector, "onDragEnter", _onPreferredPokeballSelectorDragEnter)
	connect(e_preferredPokeballSelector, "onDragMove", _onPreferredPokeballSelectorDragMove)
	connect(e_preferredPokeballSelector, "onDragLeave", _onPreferredPokeballSelectorDragLeave)

	e_guarder = guarder.new(e_fightModeRadioGroup, e_fightControlPanel, e_pokemonTeamPanel, e_preferredPokeballSelector)

	e_guarder:connect(g_game, "onGameStart", online)
	e_guarder:connect(g_game, "onGameEnd", offline)
	e_guarder:connect(g_game, "onGameOwnSummon", onGameOwnSummon)
	e_guarder:connect(g_game, "onFightModeChange", onFightModeChange)
	e_guarder:connect(LocalPlayer, "onConditionStart", onConditionStart)
	e_guarder:connect(LocalPlayer, "onConditionEnd", onConditionEnd)
	e_guarder:connect(LocalPlayer, "onStatesChange", onStatesChange)
	e_guarder:connect(LocalPlayer, "onManaChange", _onPokemonHealthChange)
	e_guarder:connect(g_settings, "onToggleShowFps", _onToggleShowFps)

	e_guarderEvents = guarder.new()

	g_game.handleExtended(p_opcode, onReceiveOpCode)

	s_showFocusFirst = g_settings.getBoolean("pokemon-show-focus-first", true)
	s_showHotkeys = g_settings.getBoolean("pokemon-show-hotkeys", false)
	s_showHealthPercentage = g_settings.getBoolean("pokemon-show-heath-percentage", false)
	s_legacy = g_settings.getBoolean("pokemon-legacy", false)
	s_teamDisplayOrder = g_settings.getTable("pokemon-team-display-order") or {}

	if not g_app.isMobile() then
		modules.menu_options.registerOptions(tr("Pokémon"), tr("Interface"), e_settings)
		modules.menu_options.registerOptions(tr("Gameplay"), tr("Game"), e_settingsGame)
	end

	g_sounds.preloadSound("abilities/ride")
	g_sounds.preloadSound("abilities/surf")
	Ditto.init()

	s_showFps = g_settings.getBoolean("showFps")

	_onToggleShowFps(s_showFps)

	if s_interfacePosition ~= InterfacePosition.Default then
		changeInterfacePosition(s_interfacePosition)
	else
		modules.menu_game.updateSidePanelsAnchors(s_showFps)
	end

	if g_game.isOnline() then
		online()
		_updateTeamPanelSize()
	end
end

function terminate()
	p_lastFocusedPanelId = nil

	g_game.unhandleExtended(p_opcode, onReceiveOpCode)

	if not g_app.isMobile() then
		modules.menu_options.unregisterOptions(tr("Pokémon"), tr("Interface"), e_settings)
		modules.menu_options.unregisterOptions(tr("Gameplay"), tr("Game"), e_settingsGame)
	end

	e_fightControlPanel:setParent(g_gameRootPanel)
	e_preferredPokeballSelector:setParent(g_gameRootPanel)
	e_guarder:destroy()
	e_guarderEvents:destroy()
	Ditto.terminate()
end

function online()
	p_isPokemonHungry = false
	p_lastFocusedPanelId = nil

	_toggleTeleportButton(true)
	_onPokemonHealthChange(g_localPlayer, g_localPlayer:getMana(), g_localPlayer:getMaxMana())
	onStatesChange(g_localPlayer, g_localPlayer:getStates(), 0)
	changePokemonLegacy()

	if not s_legacy then
		toggleVisibility(g_settings.getBoolean("pokemon-show-interface", true))
	end

	local char = g_game.getCharacterName()
	local lastFightModes = g_settings.getTable("fight-modes")
	local fightMode = FightModes.FightBalanced

	if not table.empty(lastFightModes) then
		local _fightMode = tonumber(lastFightModes[char])

		if _fightMode then
			fightMode = math.clamp(_fightMode, FightModes.FightOffensive, FightModes.FightDefensive)
		end
	end

	if fightMode == g_game.getFightMode() then
		emit(g_game, "onFightModeChange", fightMode)
	else
		g_game.setFightMode(fightMode)
	end
end

function offline()
	e_guarderEvents:releaseAll()
	selectPreferredPokeball(nil)

	for index, child in ipairs(e_pokemonTeamPanel:getChildren()) do
		if child.removeEvent or child.destroyEvent then
			child:destroy()
		end
	end

	saveOrder()
	e_pokemonTeamPanel:destroyChildren()
	_updateTeamPanelSize()

	p_activePokeId = nil
	p_unfocusEvent = nil
	p_regenFactor = nil
	p_pokemonInfo = {}
end

function onReceiveOpCode(params)
	local action = params.action

	if action == "add-pokemon" then
		addPokemon(params.id, params.info)

		local movesCount = params.spells or 0

		updatePokemonSpells(params.id, params.parsedSpellsPve, params.parsedSpellsPvp)
		updatePokemonCooldowns(params.id, params.cooldowns, movesCount, params.timeElapsed)

		if p_selectNextPokemonAsPreferred then
			p_selectNextPokemonAsPreferred = false

			selectPreferredPokeball(params.id, nil, true)
		end
	elseif action == "remove-pokemon" then
		_onRemovePokemon(params.id)
	elseif action == "update-focus" then
		if not params.focus then
			_onStopMountary(params.id)
		end

		updatePokemonFocus(params.id, params.focus)
	elseif action == "update-image" then
		updatePokemonImage(params.id, params.info)
	elseif action == "update-elements" then
		_setElements(params.id, params.info.element, params.info.secondElement)
	elseif action == "update-bars" then
		if params.health then
			_onChangeHealth(params.id, params.health, true)
		end

		if params.cooldownPercent then
			_onChangeCooldown(params.id, params.cooldownPercent)
		end

		if params.cooldowns then
			updatePokemonCooldowns(params.id, params.cooldowns, params.spells)
		end
	elseif action == "start-mountary" then
		_onStartMountary(params)
	elseif action == "stop-mountary" then
		_onStopMountary(params.id)
	elseif action == "happiness" then
		p_happiness = params.happiness

		_onChangeHappiness()
	elseif action == "teleport" or action == "custom-locations" or action == "remove-custom-locations" then
		-- block empty
	elseif action == "auto-call" then
		selectPreferredPokeball(params.id, params.delay, false, params.onlyCountdown)
	elseif action == "moveset" then
		g_localPlayer:setOnPvp(params.isOnPvp)
	elseif action == "legacy" then
		if s_legacy ~= params.enabled then
			g_settings.set("pokemon-legacy", params.enabled)

			local position = {
				x = g_rootWidget:getWidth() / 2,
				y = g_rootWidget:getHeight() / 2
			}

			displayFadeMessage(tr("Pokémon legacy mode could not be changed. Check the \"Default\" chat tab to see the reason."), position, 4000, true)
		end
	elseif action == "update-memory" then
		updateDittoMemory(params.id, params.hasMemory)
	elseif action == "update-device" then
		updateDevice(params.id, params.hasDevice)
	elseif action == "update-spell" then
		updateSpell(params.id, params.spell, params.spellCounter, params.isPve)
	elseif action == "pokeview" then
		setPokeviewActive(params.pokeview)
	elseif action == "update-cooldown-reduction" then
		onCooldownReductionChange(params.cooldownReduction)
	else
		print("unhandled opcode " .. action)
	end
end

function orderPokemon()
	local func

	if modules.game_battle.isIgnoringPokemonOrder() then
		func = g_gameActions.getMapThingByMousePosition
	else
		func = g_gameActions.getCreatureOrMapThingByMousePosition
	end

	if not s_orderWithCrosshairs then
		local atThing = func(g_mouse.getCursorPosition())

		modules.game_actionbar.queueAction(g_localPlayer:getInventoryItem(Slots.Order), atThing, nil, true)
	else
		g_gameActions.startsSelectThing(function(atThing)
			modules.game_actionbar.queueAction(g_localPlayer:getInventoryItem(Slots.Order), atThing, true, true)
		end, nil, func)
	end
end

function orderPokemonOnSelf()
	g_game.useWith(g_localPlayer:getInventoryItem(Slots.Order), g_localPlayer)
end

function openDittoMemory()
	Ditto.open()
end

function setShowFocusFirst(show)
	s_showFocusFirst = show

	g_settings.set("pokemon-show-focus-first", show)
end

function setPokeviewActive(pokeview, fromClient)
	p_isPokeviewActive = pokeview

	if fromClient then
		g_game.sendExtended(p_opcode, "pokeview", pokeview)
	end
end

function saveOrder()
	local char = g_game.getCharacterName()

	s_teamDisplayOrder[char] = {}

	local changed

	for index, child in ipairs(e_pokemonTeamPanel:getChildren()) do
		s_teamDisplayOrder[char][index] = child.pokeId
		child.orderId = index
		changed = true
	end

	if not changed then
		s_teamDisplayOrder[char] = nil
	end

	if table.empty(s_teamDisplayOrder) then
		g_settings.remove("pokemon-team-display-order")
	else
		g_settings.set("pokemon-team-display-order", s_teamDisplayOrder)
	end
end

function toggleVisibility(enabled)
	if s_legacy then
		return modules.game_pokemon_legacy.toggle()
	end

	if enabled == nil then
		enabled = not e_pokemonTeamPanel:isEnabled()

		g_settings.set("pokemon-show-interface", enabled)
	end

	e_pokemonTeamPanel:setEnabled(enabled)
end

function toggleHotkeysVisibility(show)
	for _, panel in ipairs(e_pokemonTeamPanel:getChildren()) do
		panel:child("hotkey"):setVisible(show)
	end
end

function toggleHealthDisplay()
	for _, panel in ipairs(e_pokemonTeamPanel:getChildren()) do
		local healthBar = panel:rchild("healthBar")

		healthBar:child("text"):setText(_formatHealth(healthBar.health))
	end
end

function toggleShowInFight()
	local pokemonPanel = e_pokemonTeamPanel:getFocusedChild()

	if pokemonPanel then
		_setInFight(pokemonPanel:child("pokemonSlot"), s_showInFight and p_isInFight)
	end
end

function togglePokemonLegacy()
	g_settings.set("pokemon-legacy", not s_legacy)
end

function changeFightMode(fightMode)
	g_game.setFightMode(fightMode)

	local lastFightModes = g_settings.getTable("fight-modes")

	lastFightModes = lastFightModes or {}

	local char = g_game.getCharacterName()

	lastFightModes[char] = fightMode

	g_settings.set("fight-modes", lastFightModes)
end

function changeInterfacePosition(interfacePosition)
	if interfacePosition == s_interfacePosition then
		return
	end

	local focusedChild = e_pokemonTeamPanel:getFocusedChild()

	if focusedChild then
		focusedChild:unfocus()
	end

	local flipped = _.contains({
		InterfacePosition.TopRight,
		InterfacePosition.BottomRight
	}, interfacePosition)
	local lowered = _.contains({
		InterfacePosition.BottomLeft,
		InterfacePosition.BottomRight
	}, interfacePosition)
	local anchorEdgeHorizontal = flipped and AnchorEdge.Right or AnchorEdge.Left
	local anchorEdgeVertical = lowered and AnchorEdge.Bottom or AnchorEdge.Top

	e_pokemonTeamPanel:breakAnchors()
	e_pokemonTeamPanel:addAnchor(anchorEdgeHorizontal, "parent", anchorEdgeHorizontal)
	e_pokemonTeamPanel:addAnchor(anchorEdgeVertical, "parent", anchorEdgeVertical)

	for child in ivalues(e_pokemonTeamPanel:getChildren()) do
		_setupAnchors(child, flipped)
	end

	e_pokemonTeamPanel:setCustomState("flipped", flipped)

	if focusedChild then
		focusedChild:focus()
	end

	e_pokemonTeamPanel:recursiveForwardTransitions()

	s_interfacePosition = interfacePosition

	_onToggleShowFps(s_showFps)
	_updatePokemonPanelsMargin(true)
	modules.menu_game.updateSidePanelsAnchors(s_showFps)

	for child in ivalues(e_pokemonTeamPanel:getChildren()) do
		_updatePokemonPanelGeometry(child, child:isFocused() and 1 or 0, true)
	end

	emit(g_game, "onChangePokemonInterfacePosition", getInterfacePositionText(interfacePosition))
end

function changePokemonLegacy()
	if g_game.isOnline() then
		g_game.sendExtended(p_opcode, "legacy", s_legacy)
	end

	if not s_legacy and not e_pokemonTeamPanel:isEnabled() then
		g_settings.set("pokemon-show-interface", true)
	end

	e_pokemonTeamPanel:setEnabled(not s_legacy)

	if modules.game_topmenu then
		modules.game_topmenu.getButton("pokemonButton"):mergeStyle(OTMLNode.fromTable({
			visible = s_legacy
		}))
	end

	if modules.game_pokemon_legacy and g_game.isOnline() then
		if s_legacy then
			modules.game_pokemon_legacy.open()
		else
			local legacyWindow = modules.game_pokemon_legacy.getPokemonWindow()

			legacyWindow:unlock()
			modules.game_pokemon_legacy.close()
		end
	end

	_updateTeamPanelSize()
	_onToggleShowFps(s_showFps)
	modules.menu_game.updateSidePanelsAnchors(s_showFps)
end

function addPokemon(pokeId, info)
	p_pokemonInfo[pokeId] = info

	if info.fullItemId then
		p_pokemonNameByItemId[info.fullItemId] = info.name
	end

	if info.emptyItemId then
		p_pokemonNameByItemId[info.emptyItemId] = info.name
	end

	local widgetId = "pokePanel-" .. pokeId
	local pokemonPanel = e_pokemonTeamPanel:child(widgetId)

	if pokemonPanel then
		if pokemonPanel.destroyEvent then
			local panelIndex = pokemonPanel:getIndex()

			pokemonPanel:destroy()

			pokemonPanel = nil

			saveOrder()
			_onTeamChildRemove(e_pokemonTeamPanel, panelIndex)
		elseif pokemonPanel.removeEvent then
			e_guarderEvents:release(pokemonPanel.removeEvent)

			pokemonPanel.removeEvent = nil
		end
	end

	local setupDone = true

	if not pokemonPanel then
		setupDone = false
		pokemonPanel = e_styler:createWidget("PokemonPanel", e_pokemonTeamPanel)

		pokemonPanel:setId(widgetId)
		_updatePokemonPanelGeometry(pokemonPanel, 0, true)
		connect(pokemonPanel, "onFocusChange", _onPokemonPanelFocusChange)
		connect(pokemonPanel, "onDestroy", _onPokemonPanelDestroy)

		local pokemonSlot = pokemonPanel:child("pokemonSlot")

		pokemonSlot.onDragEnter = _onPokemonSlotDragEnter
		pokemonSlot.onDragLeave = _onPokemonSlotDragLeave
		pokemonSlot.pokeId = pokeId

		connect(pokemonSlot, "onHoverChange", _onPokemonSlotHoverChange)

		local pokemonHotkey = pokemonPanel:child("hotkey")

		pokemonHotkey:setVisible(s_showHotkeys)

		local callHotkey = p_callHotkeys[pokemonPanel:getIndex()]

		pokemonHotkey:setText(callHotkey and callHotkey.text or "")
		emit(g_game, "onAddPokemon", info.name)
	end

	local statsPanel = pokemonPanel:rchild("statsPanel")
	local teleport = statsPanel:child("teleport")

	if info.hasTeleport then
		teleport = teleport or e_styler:createWidget("PokemonStatusTeleport", statsPanel)

		teleport:setEnabled(p_isTeleportEnabled)

		if pokeId == p_activePokeId then
			e_fightControlPanel:raise()
		end
	elseif teleport then
		teleport:destroy()
	end

	if info.itemId then
		pokemonPanel.itemId = info.itemId
	end

	_setElements(pokemonPanel, info.firstElement, info.secondElement)
	updatePokemonImage(pokemonPanel, info)
	updateMoreActions(pokeId)

	local healthBar = pokemonPanel:rchild("healthBar")
	local currentHealth = healthBar and healthBar.health

	if p_activePokeId ~= pokeId or not currentHealth or not table.compare(info.health, currentHealth) then
		_onChangeHealth(pokemonPanel, info.health)
	end

	pokemonPanel.timeStamp = g_clock.seconds()
	pokemonPanel.pokeId = pokeId

	pokemonPanel:on()

	if not setupDone then
		pokemonPanel.orderId = nil

		local displayOrder = s_teamDisplayOrder[g_game.getCharacterName()]

		if displayOrder then
			for index, pokeId in ipairs(displayOrder) do
				if pokeId == pokemonPanel.pokeId then
					pokemonPanel.orderId = index
				end
			end
		end

		_onAddPokemon(pokemonPanel)
	end
end

function removePokemon(pokeId)
	local info = p_pokemonInfo[pokeId]

	p_pokemonInfo[pokeId] = nil

	local pokemonPanel = getPokemonWidgetById(pokeId)

	if not pokemonPanel or pokemonPanel.destroyEvent then
		return
	end

	if e_preferredPokeballSelector.pokeId == pokeId then
		selectPreferredPokeball(getAnyOtherPokemonId(pokeId), nil, true)
	end

	if pokemonPanel:isFocused() then
		pokemonPanel:unfocus()

		p_lastFocusedPanelId = nil
	end

	pokemonPanel:off()

	pokemonPanel.destroyEvent = e_guarderEvents:scheduleEvent(function()
		local panelIndex = pokemonPanel:getIndex()

		pokemonPanel.destroyEvent = nil

		pokemonPanel:destroy()
		saveOrder()
		_onTeamChildRemove(e_pokemonTeamPanel, panelIndex)
	end, POKEMON_CALL_DELAY * 1.5)

	emit(g_game, "onRemovePokemon", info.name)
end

function updatePokemonFocus(pokeId, focus, now)
	local lastActivePokeId = p_activePokeId

	if focus then
		p_activePokeId = pokeId
		p_lastActivePokeId = pokeId
	elseif p_activePokeId == pokeId then
		p_activePokeId = nil
	end

	local pokemonPanel = getPokemonWidgetById(pokeId)

	if not pokemonPanel then
		return
	end

	focus = focus == true

	if focus then
		selectPreferredPokeball(nil)
		e_guarderEvents:release(pokemonPanel.pokeId)

		if e_guarderEvents:isAcquired("pokestop") then
			e_guarderEvents:release("pokestop")
			pokeStop()
		end

		if p_unfocusEvent then
			if p_lastFocusedPanelId == pokemonPanel:getId() then
				p_unfocusEvent:cancel()

				p_unfocusEvent = nil
			else
				p_unfocusEvent:execute()
			end
		elseif lastActivePokeId and lastActivePokeId ~= p_activePokeId then
			updatePokemonFocus(lastActivePokeId, false, true)
		end

		pokemonPanel:rchild("pokeballIcon"):check()

		if pokemonPanel:isFocused() then
			return
		end

		pokemonPanel:focus()
		e_fightControlPanel:setParent(pokemonPanel:rchild("statsPanel"))
		e_fightControlPanel:show()
		_onChangeHappiness(pokemonPanel)
		_setPokemonIsHungry(p_isPokemonHungry, pokemonPanel)
		_applyPokemonPanelTransitions(pokemonPanel, true)
		_onTeamFocusChange(e_pokemonTeamPanel, pokemonPanel, focus)
	else
		if p_unfocusEvent and p_lastFocusedPanelId == pokemonPanel:getId() then
			p_unfocusEvent:cancel()

			p_unfocusEvent = nil
		elseif not pokemonPanel:isFocused() then
			return
		end

		pokemonPanel:rchild("pokeballIcon"):uncheck()

		pokemonPanel.timeStamp = g_clock.seconds()
		pokemonPanel.timeElapsed = 0

		modules.game_pokemon_legacy.setPokemonIsHungry(false)

		local panelId = pokemonPanel:getId()

		local function func()
			p_unfocusEvent = nil

			local pokemonPanel = e_pokemonTeamPanel:child(panelId)

			if not pokemonPanel then
				return
			end

			pokemonPanel:unfocus()

			p_lastFocusedPanelId = nil

			_applyPokemonPanelTransitions(pokemonPanel, false)
			_onTeamFocusChange(e_pokemonTeamPanel, pokemonPanel, focus)
		end

		if now or s_unfocusData == PokemonUnfocusData.Instant then
			func()
		else
			p_unfocusEvent = e_guarderEvents:scheduleEvent(func, PokemonUnfocusDelay[s_unfocusData])
		end
	end
end

function updatePokemonImage(pokeId, info)
	local pokemonPanel = getPokemonWidgetById(pokeId)

	if not pokemonPanel then
		return
	end

	local path, isRare, imageName = gameutil.getPokeImage(info.pokedexId, info.shinyId)
	local pImage = pokemonPanel:child("pokemonSlot"):child("pokeImage")
	local pokeballIcon = pokemonPanel:child("pokemonSlot"):child("pokeballIcon")

	pImage:setImageSource(path)
	pokeballIcon:mergeStyle(e_styler:getStyle(isRare and "RarePokeballIcon" or "NormalPokeballIcon"))

	if pImage.lastImageRect then
		local offX, offY = 0, 0
		local offset = PokemonOffsets[imageName]

		if offset then
			offX = offset.x and dpunittopixels(offset.x .. "sp") or 0
			offY = offset.y and dpunittopixels(offset.y .. "sp") or 0
		end

		pImage.offset = {
			offX,
			offY
		}

		local newRect = _.clone(pImage.lastImageRect)

		_updateImageRectOffset(pImage, newRect, pImage.lastProgress)
		pImage:setImageRect(newRect)
	end
end

function updatePokemonCooldowns(pokeId, cooldowns, movesCount, timeElapsed)
	local pokemonPanel = getPokemonWidgetById(pokeId)

	if not pokemonPanel then
		return
	end

	if movesCount then
		pokemonPanel.movesCount = movesCount
	else
		if not pokemonPanel.movesCount then
			local info = p_pokemonInfo[pokeId]

			lError(string.format("pokemon has no movesCount. pokedexId %d, shinyId %d", info.pokedexId, info.shinyId))
		end

		movesCount = pokemonPanel.movesCount or 0
	end

	if not _isPokemonAlive(pokemonPanel) then
		return
	end

	local usedSpellIds = p_pokemonInfo[pokeId].usedSpellIds

	for i = #cooldowns, 1, -1 do
		local cooldown = cooldowns[i]

		if not usedSpellIds[cooldown.spellId] then
			table.remove(cooldowns, i)
		elseif cooldown.spellSecs == 0 then
			table.remove(cooldowns, i)
		end
	end

	pokemonPanel.timeElapsed = timeElapsed or 0
	pokemonPanel.cooldowns = cooldowns
	pokemonPanel.timeStamp = g_clock.seconds()

	if p_regenFactor then
		_pollCooldowns(table.copy(cooldowns), pokeId, movesCount, pokemonPanel.timeElapsed / p_regenFactor)
	else
		local percent = movesCount <= 0 and 100 or 100 - 100 * #cooldowns / movesCount

		_onChangeCooldown(pokemonPanel, percent, {
			movesCount - #cooldowns,
			movesCount
		})
	end
end

function updatePokemonSpells(pokeId, spellsPve, spellsPvp)
	if not p_pokemonInfo[pokeId] then
		p_pokemonInfo[pokeId] = {}
	end

	local usedSpellIds = {}

	for movePve in ivalues(spellsPve) do
		usedSpellIds[movePve.id] = true
	end

	if spellsPvp then
		for i, movePvp in ipairs(spellsPvp) do
			usedSpellIds[movePvp.id] = true

			local movePve = spellsPve[i]

			if movePve and movePve.cooldown and movePve.cooldown ~= movePvp.cooldown then
				movePve.cooldownPvp = movePvp.cooldown
			end
		end
	end

	p_pokemonInfo[pokeId].spells = {
		pve = spellsPve,
		pvp = spellsPvp
	}
	p_pokemonInfo[pokeId].usedSpellIds = usedSpellIds

	if p_activePokeId == pokeId then
		modules.game_pokemoves.updatePokemonSpells(p_pokemonInfo[pokeId].spells)
	end
end

function updateDittoMemory(pokeId, hasMemory)
	local pokeInfo = p_pokemonInfo[pokeId]

	if not pokeInfo then
		return
	end

	pokeInfo.dittoMemory = hasMemory

	updateMoreActions(pokeId)
end

function updateDevice(pokeId, hasDevice)
	local pokeInfo = p_pokemonInfo[pokeId]

	if not pokeInfo then
		return
	end

	pokeInfo.hasDevice = hasDevice

	updateMoreActions(pokeId)
end

function updateSpell(pokeId, spell, spellCounter, isPve)
	local pokeInfo = p_pokemonInfo[pokeId]

	if not pokeInfo then
		return
	end

	local spells

	if isPve then
		spells = pokeInfo.spells.pve
	else
		spells = pokeInfo.spells.pvp
	end

	local previousSpell = spells[spellCounter]

	if previousSpell then
		pokeInfo.usedSpellIds[previousSpell.id] = nil
	end

	if spell then
		pokeInfo.usedSpellIds[spell.id] = true
	end

	spells[spellCounter] = spell
end

function updateMoreActions(pokeId)
	local pokemonWidget = getPokemonWidgetById(pokeId)

	if not pokemonWidget then
		return
	end

	local moreActions = hasMoreActions(pokeId)
	local moreActionsWidget = pokemonWidget:rchild("statsPanel"):child("moreActions")

	moreActionsWidget:setOn(moreActions)

	if not moreActions then
		moreActionsWidget:setTooltip(string.format("%s%s", tr("Stand still"), p_pokeStopHotkey and " (" .. p_pokeStopHotkey .. ")" or ""))
	end
end

function selectPreferredPokeball(pokeId, delay, fromUser, onlyCountdown)
	if s_legacy then
		return
	end

	if modules.game_hints then
		modules.game_hints.removeHints("preferredPokeball")
	end

	local countdownTextWidget = e_preferredPokeballSelector:child("text")

	if not pokeId then
		e_preferredPokeballSelector.pokeId = nil

		e_preferredPokeballSelector:hide()
		e_preferredPokeballSelector:setParent(g_gameRootPanel)

		e_preferredPokeballSelector.selectedPanel = nil

		e_preferredPokeballSelector:forwardTransitions()
		countdownTextWidget:createOrGetGuarder():releaseAll()
		countdownTextWidget:clearText()

		return
	end

	e_preferredPokeballSelector.pokeId = pokeId

	if onlyCountdown == nil then
		onlyCountdown = e_preferredPokeballSelector.onlyCountdown
	end

	e_preferredPokeballSelector.onlyCountdown = onlyCountdown

	e_preferredPokeballSelector:setChanged(onlyCountdown)

	local pokemonPanel = getPokemonWidgetById(pokeId)

	if onlyCountdown and pokemonPanel:isFocused() then
		local otherPokemonId = getAnyOtherPokemonId(pokeId)

		if otherPokemonId ~= 0 then
			pokemonPanel = getPokemonWidgetById(otherPokemonId)
		end
	end

	if pokemonPanel and e_preferredPokeballSelector.selectedPanel ~= pokemonPanel then
		e_preferredPokeballSelector.selectedPanel = pokemonPanel

		if not fromUser and not onlyCountdown then
			_applyPokeballSelectorTransition(pokemonPanel)
		else
			pokemonPanel:addChild(e_preferredPokeballSelector)
			_setupPreferredSelectorAnchor(isFlipped(), onlyCountdown)
		end

		e_preferredPokeballSelector:show()

		if modules.game_hints then
			modules.game_hints.animateWidget("preferredPokeball", pokemonPanel:child("pokemonSlot"), "image-color", {
				"1s -1 alternate",
				OTMLNode.fromTable({
					"#111",
					"#888",
					"#111"
				})
			}, "#111")
		end
	elseif e_preferredPokeballSelector.selectedPanel == pokemonPanel then
		pokemonPanel:addChild(e_preferredPokeballSelector)
		_setupPreferredSelectorAnchor(isFlipped())
	else
		p_selectNextPokemonAsPreferred = true

		e_preferredPokeballSelector:hide()
		e_preferredPokeballSelector:setParent(g_gameRootPanel)
	end

	if delay then
		local guarder = countdownTextWidget:createOrGetGuarder()

		guarder:releaseAll()
		countdownTextWidget:setText(string.format("%ds", delay))
		guarder:cycleEvent(function()
			local countdown = tonumber(countdownTextWidget:getText():sub(1, -2))

			if not countdown or countdown <= 1 then
				selectPreferredPokeball(nil)

				return
			end

			countdownTextWidget:setText(string.format("%ds", countdown - 1))
		end, 1000, false)
	end

	if fromUser then
		g_game.sendExtended(p_opcode, "preferred-pokeball", pokeId)
	end
end

function callPokemon(pokeId)
	g_game.sendExtended(p_opcode, "call", pokeId)

	p_lastCalledPokeId = pokeId

	e_guarder:rescheduleEvent("reset-last-called-poke", function()
		p_lastCalledPokeId = nil
	end, 1000)
end

function callPokemonByIndex(index)
	if s_legacy then
		return
	end

	local pokemonPanel = e_pokemonTeamPanel:getChildByIndex(index)

	if pokemonPanel and pokemonPanel.pokeId then
		callPokemon(pokemonPanel.pokeId)
	end
end

function pokeStop()
	local function func()
		modules.game_actionbar.unqueueAction(g_localPlayer:getInventoryItem(Slots.Order))
		g_game.talk("!pokestop")
	end

	if p_activePokeId then
		func()
	else
		e_guarderEvents:rescheduleEvent("pokestop", func, POKEMON_CALL_DELAY)
	end
end

function canUseTeleport()
	if not p_activePokeId or not p_pokemonInfo[p_activePokeId] then
		return false
	end

	return p_pokemonInfo[p_activePokeId].hasTeleport == true
end

function hasPokemonWithTeleport()
	for info in values(p_pokemonInfo) do
		if info.hasTeleport then
			return true
		end
	end

	return false
end

function hasMoreActions(pokeId)
	local pokeInfo = p_pokemonInfo[pokeId]

	if not pokeInfo then
		return false
	end

	for action in ivalues(MoreActions) do
		if action.condition(pokeInfo) then
			return true
		end
	end

	return false
end

function isFlipped()
	return _.contains({
		InterfacePosition.TopRight,
		InterfacePosition.BottomRight
	}, s_interfacePosition)
end

function isLowered()
	return _.contains({
		InterfacePosition.BottomLeft,
		InterfacePosition.BottomRight
	}, s_interfacePosition)
end

function isTopLeft()
	return s_interfacePosition == InterfacePosition.TopLeft
end

function getInterfacePositionText(interfacePosition)
	interfacePosition = interfacePosition or s_interfacePosition

	local interfacePositionText = "topLeft"

	if interfacePosition == InterfacePosition.TopRight then
		interfacePositionText = "topRight"
	elseif interfacePosition == InterfacePosition.BottomLeft then
		interfacePositionText = "bottomLeft"
	elseif interfacePosition == InterfacePosition.BottomRight then
		interfacePositionText = "bottomRight"
	end

	return interfacePositionText
end

function isPokemonActive(pokeId)
	return p_activePokeId and p_activePokeId == pokeId
end

function isCalling()
	return p_lastCalledPokeId ~= nil
end

function isRecalling()
	return p_lastCalledPokeId and p_lastCalledPokeId == p_lastActivePokeId
end

function isPokeviewActive()
	return p_isPokeviewActive
end

function getActivePokemonInfo()
	if not p_activePokeId then
		return
	end

	return p_pokemonInfo[p_activePokeId]
end

function getActivePokemonSpells()
	local activePokemonInfo = getActivePokemonInfo()

	if not activePokemonInfo then
		return
	end

	return activePokemonInfo.spells
end

function getPokemonPanel()
	return e_pokemonTeamPanel
end

function getPokemonWidgetById(pokeId)
	return type(pokeId) ~= "number" and pokeId or e_pokemonTeamPanel:child("pokePanel-" .. pokeId)
end

function getPokemonWidgetByIndex(index)
	return e_pokemonTeamPanel:getChildByIndex(index)
end

function getAnyOtherPokemonId(pokeId)
	for child in ivalues(e_pokemonTeamPanel:getChildren()) do
		local slot = child:child("pokemonSlot")

		if slot.pokeId ~= pokeId then
			return slot.pokeId
		end
	end

	return 0
end

function getLastCalledPokemonName()
	if not p_lastCalledPokeId then
		return
	end

	local info = p_pokemonInfo[p_lastCalledPokeId]

	return info.name
end

function getPokemonNameByItemId(id)
	return p_pokemonNameByItemId[id]
end

function hasPokemon(name)
	name = name:utf8lower()

	for info in values(p_pokemonInfo) do
		if info.name:utf8lower() == name then
			return true
		end
	end

	return false
end

function isLegacy()
	return s_legacy
end

function onFightModeClickChecked(self, checked)
	if not checked then
		return
	end

	local fightMode
	local buttonId = self:getId()

	if buttonId == "fightOffensiveBox" then
		fightMode = FightModes.FightOffensive
	elseif buttonId == "fightBalancedBox" then
		fightMode = FightModes.FightBalanced
	else
		fightMode = FightModes.FightDefensive
	end

	changeFightMode(fightMode)
end

function onFightModeChange(fightMode)
	if fightMode == FightModes.FightOffensive then
		e_fightModeRadioGroup:selectWidget(e_fightOffensiveBox)
	elseif fightMode == FightModes.FightBalanced then
		e_fightModeRadioGroup:selectWidget(e_fightBalancedBox)
	else
		e_fightModeRadioGroup:selectWidget(e_fightDefensiveBox)
	end
end

function onFightModeAssignKey(fightMode, key)
	local keyString = key and string.format(" (%s)", key) or ""

	if fightMode == FightModes.FightOffensive then
		e_fightOffensiveBox:setTooltip(tr("Offensive") .. keyString)
	elseif fightMode == FightModes.FightBalanced then
		e_fightBalancedBox:setTooltip(tr("Balanced") .. keyString)
	else
		e_fightDefensiveBox:setTooltip(tr("Defensive") .. keyString)
	end
end

function onPokemonCallAssignKey(pokemonIndex, key)
	key = key or ""

	local text = gameutil.formatHotkey(key)

	p_callHotkeys[pokemonIndex] = {
		key = key,
		text = text
	}

	local pokemonPanel = e_pokemonTeamPanel:getChildByIndex(pokemonIndex)

	if pokemonPanel then
		pokemonPanel:child("hotkey"):setText(text)
	end
end

function onMoreActionsAssignKey(actionId, key)
	if actionId == "pokestop" then
		p_pokeStopHotkey = key

		for pokeId, _ in pairs(p_pokemonInfo) do
			updateMoreActions(pokeId)
		end
	else
		local action = _.findWhere(MoreActions, {
			id = actionId
		})

		if action then
			action.combo = key
		end
	end
end

function onConditionStart(self, id, type)
	if type == 33 then
		_toggleTeleportButton(false)
	end
end

function onConditionEnd(self, id, type)
	if type == 33 then
		_toggleTeleportButton(true)
	end
end

function onStatesChange(localPlayer, now, old)
	local isInFight = bit32.band(now, STATE_FIGHT) ~= 0

	p_isInFight = isInFight

	if not s_showInFight then
		return
	end

	local pokemonPanel = e_pokemonTeamPanel:getFocusedChild()

	if pokemonPanel then
		_setInFight(pokemonPanel:child("pokemonSlot"), isInFight)
	end
end

function onClickTeleport()
	modules.game_minimap.showTeleports()
end

function onClickMoreActions(self)
	if not self:isOn() then
		g_game.talk("!pokestop")

		return
	end

	local pokeInfo = p_pokemonInfo[p_activePokeId]

	if not pokeInfo then
		return
	end

	local menu = g_styler:createWidget("PopupMenu", g_rootWidget)

	menu:addOption(string.format("%s%s", tr("Stand still"), p_pokeStopHotkey and " (" .. p_pokeStopHotkey .. ")" or ""), function()
		g_game.talk("!pokestop")
	end)

	for action in ivalues(MoreActions) do
		if action.condition(pokeInfo) then
			if action.separator then
				menu:addSeparator()
			end

			local text = action.name

			if action.combo then
				text = string.format("%s (%s)", text, action.combo)
			end

			local widget = menu:addOption(text, action.action)

			widget:setTooltip(action.tooltip)
		end
	end

	menu:display(g_mouse.getCursorPosition())
end

function onGameOwnSummon(summonId)
	if not summonId then
		return
	end

	local summon = g_map.getCreatureById(summonId)

	if summon then
		_setPokemonIsHungry(true)

		local function startCb(self, id, type)
			if type == 19 then
				_setPokemonIsHungry(false)
			end
		end

		local function endCb(self, id, type)
			if type == 19 then
				_setPokemonIsHungry(true)
			end
		end

		e_guarder:connect(summon, "onConditionStart", startCb)
		e_guarder:connect(summon, "onConditionEnd", endCb)
		summon:checkConditionStart(startCb)
	end
end

function onCooldownReductionChange(factor)
	p_regenFactor = factor

	emit(LocalPlayer, "onCooldownReductionChange", p_regenFactor)

	local now = g_clock.seconds()

	for child in ivalues(e_pokemonTeamPanel:getChildren()) do
		if child.cooldowns and child.movesCount then
			e_guarderEvents:release(child.pokeId)

			if p_regenFactor then
				local elapsedTime = now - child.timeStamp + child.timeElapsed

				_pollCooldowns(table.copy(child.cooldowns), child.pokeId, child.movesCount, elapsedTime / p_regenFactor)
			end

			child.timeStamp = now
		end
	end
end

function _toggleTeleportButton(enabled)
	p_isTeleportEnabled = enabled

	for panel in ivalues(e_pokemonTeamPanel:getChildren()) do
		local teleport = panel:rchild("teleport")

		if teleport then
			teleport:setEnabled(enabled)
		end
	end
end

function _pollCooldowns(cooldowns, pokeId, movesCount, timeElapsed)
	local pokemonPanel = getPokemonWidgetById(pokeId)

	if not pokemonPanel then
		return
	end

	if not _isPokemonAlive(pokemonPanel) then
		return
	end

	local lowestCooldown

	for i, cooldown in ipairs(cooldowns) do
		cooldown.spellSecs = timeElapsed and cooldown.spellSecs - timeElapsed or cooldown.spellSecs

		if cooldown.spellSecs >= 1 then
			lowestCooldown = lowestCooldown and math.min(lowestCooldown, cooldown.spellSecs) or cooldown.spellSecs
		end
	end

	table.sort(cooldowns, function(a, b)
		return a.spellSecs < b.spellSecs
	end)

	cooldowns = _.dropWhile(cooldowns, function(i, v)
		return v.spellSecs < 1
	end)

	local percent = movesCount <= 0 and 100 or 100 - 100 * #cooldowns / movesCount

	_onChangeCooldown(pokemonPanel, percent, {
		movesCount - #cooldowns,
		movesCount
	}, true)

	if lowestCooldown and p_regenFactor then
		pokemonPanel.timeStamp = g_clock.seconds()

		e_guarderEvents:rescheduleEvent(pokeId, function()
			_pollCooldowns(cooldowns, pokeId, movesCount, lowestCooldown)
		end, lowestCooldown * p_regenFactor * 1000)
	end
end

function _setupAnchors(panel, flipped)
	for child in ivalues(panel:recursiveGetChildren()) do
		if child.flipRight then
			local anchorEdge = flipped and AnchorEdge.Right or AnchorEdge.Left

			child:removeAnchor(flipped and AnchorEdge.Left or AnchorEdge.Right)
			child:addAnchor(anchorEdge, child.flipRight, anchorEdge)
		elseif child.flipLeft then
			local anchorEdge = flipped and AnchorEdge.Left or AnchorEdge.Right

			child:removeAnchor(flipped and AnchorEdge.Right or AnchorEdge.Left)
			child:addAnchor(anchorEdge, child.flipLeft, anchorEdge)
		elseif child == e_preferredPokeballSelector then
			_setupPreferredSelectorAnchor(flipped)
		end
	end
end

function _setupPreferredSelectorAnchor(flipped, dontAnimate)
	local anchorEdges = {
		flipped and AnchorEdge.Right or AnchorEdge.Left,
		flipped and AnchorEdge.Left or AnchorEdge.Right
	}

	e_preferredPokeballSelector:breakAnchors()
	e_preferredPokeballSelector:addAnchor(AnchorEdge.VerticalCenter, "sidePanel", AnchorEdge.VerticalCenter)
	e_preferredPokeballSelector:addAnchor(anchorEdges[1], "sidePanel", anchorEdges[2])

	local countdownTextWidget = e_preferredPokeballSelector:child("text")

	countdownTextWidget:breakAnchors()
	countdownTextWidget:addAnchor(AnchorEdge.VerticalCenter, "parent", AnchorEdge.VerticalCenter)
	countdownTextWidget:addAnchor(anchorEdges[1], "parent", anchorEdges[1])

	local clockIconWidget = e_preferredPokeballSelector:child("clockIcon")

	clockIconWidget:breakAnchors()
	clockIconWidget:addAnchor(AnchorEdge.VerticalCenter, "parent", AnchorEdge.VerticalCenter)
	clockIconWidget:addAnchor(anchorEdges[1], countdownTextWidget:getId(), anchorEdges[2])

	if not dontAnimate then
		local guarder = e_preferredPokeballSelector:createOrGetGuarder()

		guarder:addEvent(function()
			e_preferredPokeballSelector:applyAnimation(flipped and "margin-right" or "margin-left", "0.5s -1 alternate", OTMLNode.fromTable({
				"15sp",
				"23sp",
				"15sp"
			}))
			countdownTextWidget:applyAnimation("color", "0.5s -1 alternate", OTMLNode.fromTable({
				"white",
				"danger-lighter",
				"white"
			}))
		end)
	end
end

function _setPokemonIsHungry(isHungry, pokemonPanel)
	if g_localPlayer:getLevel() < FOOD_MIN_LEVEL then
		isHungry = false
	end

	p_isPokemonHungry = isHungry
	pokemonPanel = pokemonPanel or e_pokemonTeamPanel:getFocusedChild()

	if pokemonPanel then
		pokemonPanel:rchild("hungerIcon"):setChecked(isHungry)
	end

	modules.game_pokemon_legacy.setPokemonIsHungry(isHungry)
end

function _setElements(pokeId, firstElement, secondElement)
	local pokemonPanel = getPokemonWidgetById(pokeId)

	if not pokemonPanel then
		return
	end

	local pokemonSlot = pokemonPanel:child("pokemonSlot")
	local firstElementWidget = pokemonSlot:child("firstElement")
	local secondElementWidget = pokemonSlot:child("secondElement")
	local hasTwoElements = _updateElement(firstElementWidget, firstElement)

	hasTwoElements = _updateElement(secondElementWidget, secondElement) and hasTwoElements

	firstElementWidget:setChecked(hasTwoElements)
	secondElementWidget:setChecked(hasTwoElements)

	local backgroundColorId

	if firstElement and BackgroundColorByElement[firstElement] then
		backgroundColorId = firstElement
	elseif secondElement and BackgroundColorByElement[secondElement] then
		backgroundColorId = secondElement
	end

	local backgroundColor = backgroundColorId and BackgroundColorByElement[backgroundColorId] or "alpha"

	pokemonSlot:child("elementCircle"):setImageColor(backgroundColor)

	pokemonPanel.backgroundColor = backgroundColor
end

function _setInFight(pokemonSlot, inFight)
	if not pokemonSlot then
		return
	end

	pokemonSlot:getChildByIndex(1):setChecked(inFight)
end

function _updateElement(widget, elementId)
	elementId = elementId or 0

	local show = false

	if elementId ~= 0 and not table.contains({
		16,
		17
	}, elementId) then
		show = true

		widget:child("icon"):setImageSource(gameutil.getElementImage(elementId))
	end

	widget:setVisible(show)

	return show
end

function _updatePokemonPanelMargin(self, skipTransition)
	local selfIndex = self:getIndex()
	local margin = (selfIndex - 1) * POKEMON_PANEL_HEIGHT
	local focusedChild = e_pokemonTeamPanel:getFocusedChild()

	if focusedChild and focusedChild ~= self and selfIndex > focusedChild:getIndex() then
		margin = margin + (POKEMON_PANEL_HEIGHT_FOCUSED - POKEMON_PANEL_HEIGHT)
	end

	self:child("hotkey"):setText(p_callHotkeys[selfIndex] and p_callHotkeys[selfIndex].text or "")

	if skipTransition then
		self:setMarginTop(margin)
	else
		self:applyTransition("margin-top", margin, POKEMON_TRANSITION_STRINGS[1])
	end
end

function _updatePokemonPanelsMargin(skipTransition)
	for child in ivalues(e_pokemonTeamPanel:getChildren()) do
		_updatePokemonPanelMargin(child, skipTransition)
	end
end

function _updateTeamPanelSize()
	local childCount = e_pokemonTeamPanel:getChildCount()

	if not s_legacy and s_keepSizeAtMaximum then
		childCount = math.max(childCount, 6)
	elseif childCount == 0 or s_legacy then
		childCount = -1
	end

	e_pokemonTeamPanel:mergeStyle(OTMLNode.fromValue({
		height = (childCount + 1) * POKEMON_PANEL_HEIGHT
	}))
end

function _togglePokemonState(pokeId, isAlive)
	local pokemonPanel = getPokemonWidgetById(pokeId)

	if not pokemonPanel then
		return
	end

	pokemonPanel:child("pokemonSlot"):setOn(isAlive)

	local backgroundCircle = pokemonPanel:rchild("elementCircle")
	local cooldownBar = pokemonPanel:rchild("cooldownBar")

	if cooldownBar.transition then
		cooldownBar.transition:cancel()
	end

	if isAlive then
		backgroundCircle:setImageColor(pokemonPanel.backgroundColor)

		cooldownBar.transition = cooldownBar:applyTransition("percent", 100, "100ms cubic")
	else
		backgroundCircle:setImageColor("#222")
		cooldownBar:setPercent(0)
	end
end

function _isPokemonAlive(pokeId)
	local pokemonPanel = getPokemonWidgetById(pokeId)

	if pokemonPanel then
		return pokemonPanel:child("pokemonSlot"):isOn()
	end
end

function _onChangeHealth(pokeId, newHealth, percent)
	local pokemonPanel = getPokemonWidgetById(pokeId)

	if not pokemonPanel then
		return
	end

	local healthBar = pokemonPanel:rchild("healthBar")

	if percent then
		newHealth = {
			healthBar.health[2] * newHealth[1] / 100,
			healthBar.health[2] * newHealth[2] / 100
		}
	end

	healthBar.health = newHealth

	local percent = newHealth[1] > 0 and math.ceil(newHealth[1] / newHealth[2] * 100) or 0

	healthBar:applyTransition("percent", percent, "100ms cubic")

	local healthColor = _getHealthColorByPercent(percent)
	local barOverlay = healthBar:child("overlay")

	if not barOverlay.transitionColor or barOverlay.transitionColor ~= healthColor then
		barOverlay:applyTransition("image-color", healthColor, "100ms cubic")

		barOverlay.transitionColor = healthColor
	end

	healthBar:child("text"):setText(_formatHealth(newHealth, percent))

	if newHealth[1] <= 0 then
		_togglePokemonState(pokemonPanel, false)
	elseif not _isPokemonAlive(pokemonPanel) then
		_togglePokemonState(pokemonPanel, true)
	end
end

function _onChangeCooldown(pokeId, cooldownPercent, movesOnCooldown, showTransition)
	local pokemonPanel = getPokemonWidgetById(pokeId)

	if not pokemonPanel or not _isPokemonAlive(pokemonPanel) then
		return
	end

	local cooldownBar = pokemonPanel:rchild("cooldownBar")

	if cooldownBar.transition then
		cooldownBar.transition:cancel()
	end

	cooldownBar:setChecked(cooldownPercent == 100)

	if movesOnCooldown and cooldownPercent < 100 then
		cooldownBar:setTooltip(string.format(tr("%d of %d moves are ready"), movesOnCooldown[1], movesOnCooldown[2]))
	else
		showTransition = true
	end

	if showTransition then
		cooldownBar:applyTransition("percent", cooldownPercent, "100ms cubic")
	else
		cooldownBar:setPercent(cooldownPercent)
	end

	if cooldownPercent == 100 then
		e_guarderEvents:release(pokemonPanel.pokeId)
	end
end

function _onChangeHappiness(activePokemon)
	if not p_happiness then
		return
	end

	local moodValues = {
		40,
		60,
		80,
		100
	}
	local newTooltip, newIcon, newColor

	for i, value in ipairs(moodValues) do
		if value > p_happiness then
			newTooltip = POKEMON_MOOD_INFO[i].tooltip
			newIcon = POKEMON_MOOD_INFO[i].icon
			newColor = POKEMON_MOOD_INFO[i].color

			break
		elseif i == #moodValues then
			newTooltip = POKEMON_MOOD_INFO[#moodValues + 1].tooltip
			newIcon = POKEMON_MOOD_INFO[#moodValues + 1].icon
			newColor = POKEMON_MOOD_INFO[#moodValues + 1].color
		end
	end

	modules.game_pokemon_legacy.onChangeMood(newIcon, newColor)

	activePokemon = activePokemon or e_pokemonTeamPanel:getFocusedChild()

	if not activePokemon then
		return
	end

	local moodIcon = activePokemon:rchild("moodIcon")

	moodIcon:setTooltip(newTooltip)
	moodIcon:setIconSource(gameutil.formatIcon(newIcon))
	moodIcon:setIconColor(newColor)

	moodIcon.color = newColor
end

function _onStartMountary(info)
	if not info.id then
		return
	end

	local pokemonPanel = getPokemonWidgetById(info.id)

	if not pokemonPanel then
		return
	elseif not pokemonPanel:isFocused() then
		updatePokemonFocus(info.id, true)
	end

	pokemonPanel.isMounted = true

	local mountId = info.flying and 1 or info.riding and 2 or 4
	local statsPanel = pokemonPanel:rchild("statsPanel")

	for child in values(statsPanel:getChildren()) do
		child:setVisible(child.mountBits and bit32.band(child.mountBits, mountId) ~= 0)
	end

	if not info.riding then
		local layout = statsPanel:getLayout()

		layout:setSpacing(dpunittopixels("8sp"))
	end
end

function _onStopMountary(id)
	local pokemonPanel = getPokemonWidgetById(id)

	if not pokemonPanel or not pokemonPanel.isMounted then
		return
	end

	pokemonPanel.isMounted = nil

	local statsPanel = pokemonPanel:rchild("statsPanel")

	for _, child in ipairs(statsPanel:getChildren()) do
		child:setVisible(not child.mountBits)
	end

	local layout = statsPanel:getLayout()

	layout:setSpacing(dpunittopixels("4sp"))
end

function _onAddPokemon(panel)
	_setupAnchors(panel, isFlipped())
	_updateTeamPanelSize()

	return _loadPokemonOrder(panel) or _updatePokemonPanelMargin(panel, true)
end

function _onRemovePokemon(pokeId)
	local pokemonPanel = getPokemonWidgetById(pokeId)

	if not pokemonPanel or pokemonPanel.destroyEvent then
		return
	end

	if pokemonPanel.removeEvent then
		e_guarderEvents:release(pokemonPanel.removeEvent)

		pokemonPanel.removeEvent = nil

		removePokemon(pokeId)
	else
		pokemonPanel.removeEvent = e_guarderEvents:scheduleEvent(function()
			pokemonPanel.removeEvent = nil

			removePokemon(pokeId)
		end, POKEMON_REMOVE_DELAY)
	end
end

function _movePokemonToIndex(panel, index, skipTransition, ignoreFocus)
	local oldIndex = panel:getIndex()

	if not ignoreFocus and s_showFocusFirst and (oldIndex == 1 or index == 1) then
		local destChild = e_pokemonTeamPanel:getChildByIndex(index)

		if destChild and (panel:isFocused() or destChild:isFocused()) then
			return
		end
	end

	e_pokemonTeamPanel:moveChildToIndex(panel, index)
	_onTeamChildMove(e_pokemonTeamPanel, index, oldIndex, skipTransition)
end

function _loadPokemonOrder(panel)
	if not panel.orderId then
		return false
	end

	for index, child in ipairs(e_pokemonTeamPanel:getChildren()) do
		if not child.orderId or panel.orderId < child.orderId then
			_movePokemonToIndex(panel, index, true)
			_updatePokemonPanelsMargin()

			return true
		end
	end

	return false
end

function _onPokemonHealthChange(localPlayer, health, maxHealth)
	if p_unfocusEvent or maxHealth <= 0 then
		return
	end

	local activePokemon = e_pokemonTeamPanel:getFocusedChild()

	if not activePokemon then
		return
	end

	_onChangeHealth(activePokemon, {
		health,
		maxHealth
	})
end

function _onTeamFocusChange(self, child, focus)
	if focus and s_showFocusFirst then
		_movePokemonToIndex(child, 1, false, true)
	end

	_updatePokemonPanelsMargin()
end

function _onTeamChildMove(self, oldIndex, newIndex, skipTransition)
	local lowestIndex = math.min(oldIndex, newIndex)
	local highestIndex = math.max(oldIndex, newIndex)

	for index = lowestIndex, highestIndex do
		local child = self:getChildByIndex(index)

		_updatePokemonPanelMargin(child, skipTransition)
	end
end

function _onTeamChildRemove(self, removedIndex)
	for index = removedIndex, self:getChildCount() do
		local child = self:getChildByIndex(index)

		_updatePokemonPanelMargin(child)
	end

	_updateTeamPanelSize()
end

function _onPokemonSlotClick(self, mousePos, mouseButton)
	local classic = g_settings.getBoolean("classicControl")

	if s_legacy or _.contains({
		MouseButton.Mid,
		MouseButton.X1,
		MouseButton.X2
	}, mouseButton) or s_blockLeftClick and mouseButton == MouseButton.Left and (classic or not g_keyboard.isOnlyCtrlPressed()) then
		return
	end

	local panel = self:getParent()

	callPokemon(panel.pokeId)

	if g_game.getSoundsVolume() == 0 then
		g_game.playInterfaceSound(isPokemonActive(panel.pokeId) and "pokemon_focus" or "pokemon_unfocus")
	end
end

function _onPokemonSlotDragEnter(self)
	local panel = self:getParent()

	if s_showFocusFirst and panel:isFocused() or s_blockDefaultDrag and not g_keyboard.isShiftPressed() then
		return false
	end

	panel:change()

	return true
end

function _onPokemonSlotDragLeave(self, droppedWidget, mousePos)
	mousePos = mousePos or g_mouse.getCursorPosition()

	local panel = self:getParent()

	panel:unchange()

	if s_blockDefaultDrag and not g_keyboard.isShiftPressed() then
		return true
	end

	local children = e_pokemonTeamPanel:recursiveGetChildrenByPos(mousePos)

	for child in ivalues(children) do
		if child.isPokemonPanel and child ~= panel then
			_movePokemonToIndex(panel, child:getIndex())

			return true
		end
	end

	return true
end

function _onPokemonSlotHoverChange(self, hovered)
	local pokeball = self:child("pokeballIcon")

	if pokeball.transition then
		pokeball.transition:cancel()
	end

	if not self:isFocused() and (not hovered or _isPokemonAlive(self:getParent())) then
		local rotation = hovered and "0" or isFlipped() and "-45" or "45"

		pokeball.transition = pokeball:applyTransition("rotation", rotation, POKEMON_TRANSITION_STRINGS[1])
	end

	if not hovered then
		return
	end

	if s_showHotkeys then
		self:setTooltip("")
	else
		local panelIndex = self:getParent():getIndex()
		local key = p_callHotkeys[panelIndex] and p_callHotkeys[panelIndex].key

		key = gameutil.formatHotkey(key)

		local tooltip = tr("Call Pokémon")

		if key ~= "" then
			tooltip = tooltip .. string.format(" (%s)", key)
		end

		self:setTooltip(tooltip)
	end
end

function _onPokemonPanelFocusChange(self, focused, reason)
	local pokemonSlot = self:child("pokemonSlot")

	if focused then
		p_lastFocusedPanelId = self:getId()

		if s_showInFight then
			_setInFight(pokemonSlot, p_isInFight)
		end
	elseif s_showInFight then
		_setInFight(pokemonSlot, false)
	end
end

function _onPokemonPanelDestroy(self)
	local controlPanel = self:rchild("fightControlPanel")

	if controlPanel then
		controlPanel:hide()
		controlPanel:setParent(g_gameRootPanel)
	end

	if self.removeEvent then
		e_guarderEvents:release(self.removeEvent)
	end

	if self.destroyEvent then
		e_guarderEvents:release(self.destroyEvent)
	end
end

function _onPreferredPokeballSelectorDragEnter(self)
	e_preferredPokeballSelector:breakAnchors()
	e_preferredPokeballSelector:setFreePosition(true)
	g_gameRootPanel:addChild(e_preferredPokeballSelector)

	return true
end

function _onPreferredPokeballSelectorDragMove(self, mousePos)
	e_preferredPokeballSelector:setPosition(mousePos)
end

function _onPreferredPokeballSelectorDragLeave(self, droppedWidget, mousePos)
	mousePos = mousePos or g_mouse.getCursorPosition()

	if not e_preferredPokeballSelector:isVisible() then
		selectPreferredPokeball(nil)

		return
	end

	e_preferredPokeballSelector:setFreePosition(false)

	local children = e_pokemonTeamPanel:recursiveGetChildrenByPos(mousePos)

	for _, child in ipairs(children) do
		if child.isPokemonPanel then
			selectPreferredPokeball(child:child("pokemonSlot").pokeId, nil, true)

			return true
		end
	end

	selectPreferredPokeball(e_preferredPokeballSelector.pokeId)

	return true
end

function _onToggleShowFps(show)
	s_showFps = show

	local margin = isLowered() and 0 or "5sp"

	if isTopLeft() and show then
		margin = "25sp"
	end

	e_pokemonTeamPanel:setMarginTop(margin)
end

function _formatHealth(health, percent)
	percent = percent or health[1] > 0 and math.max(1, math.floor(health[1] / health[2] * 100)) or 0

	if s_showHealthPercentage then
		return string.format("%d (%2d%%)", health[1], percent)
	else
		return string.format("%d/%d", health[1], health[2])
	end
end

function _getHealthColorByPercent(percent)
	for _, healthStage in ipairs(HealthColorByPercent) do
		if not healthStage.percent or percent > healthStage.percent then
			return healthStage.color
		end
	end
end

function _applyPokemonPanelTransitions(pokemonPanel, focused)
	local width = not focused and POKEMON_SIDE_PANEL_WIDTH or POKEMON_SIDE_PANEL_WIDTH_FOCUSED
	local height = not focused and POKEMON_SIDE_PANEL_HEIGHT or POKEMON_SIDE_PANEL_HEIGHT_FOCUSED
	local newSize = string.format("%s %s", width, height)
	local transition = pokemonPanel:child("sidePanel"):applyTransition("size", newSize, POKEMON_TRANSITION_STRINGS[1])

	transition:setValueCallback(function(self, size)
		local parent = self:getParent()
		local widgets = {
			parent,
			self,
			parent:child("pokemonSlot")
		}

		for widget in ivalues(widgets) do
			widget:setLayoutUpdatesEnabled(false)
		end

		local progress = (size.width - POKEMON_SIDE_PANEL_WIDTH) / (POKEMON_SIDE_PANEL_WIDTH_FOCUSED - POKEMON_SIDE_PANEL_WIDTH)

		self:setSize(size)
		_updatePokemonPanelGeometry(parent, progress)

		for widget in ivalues(widgets) do
			widget:setLayoutUpdatesEnabled(true)
		end
	end)
end

function _applyPokeballSelectorTransition(pokemonPanel)
	e_preferredPokeballSelector:setPhantom(true)
	e_preferredPokeballSelector:setCustomState("flipped", isFlipped())
	_setupPreferredSelectorAnchor(isFlipped(), true)

	local center = g_gameMapPanel:getRect()

	center.x = center.x + center.width / 2
	center.y = center.y + center.height / 2

	e_preferredPokeballSelector:setPosition(center)
	e_preferredPokeballSelector:setOpacity(0.01)

	local opacityTransition = e_preferredPokeballSelector:applyTransition("opacity", 1, "0.5s")

	opacityTransition:setFinishedCallback(function()
		local destination = pokemonPanel:rchild("sidePanel"):getPosition()

		if isFlipped() then
			destination.x = destination.x - e_preferredPokeballSelector:getWidth() - e_preferredPokeballSelector:getMarginRight()
		else
			destination.x = destination.x + pokemonPanel:rchild("sidePanel"):getWidth() + e_preferredPokeballSelector:getMarginLeft()
		end

		local xTransition = e_preferredPokeballSelector:applyTransition("x", destination.x, "1.5s cubic ease-out")
		local yTransition = e_preferredPokeballSelector:applyTransition("y", destination.y, "1.5s cubic ease-out")

		local function transitionCallback()
			if xTransition:isFinished() and yTransition:isFinished() then
				pokemonPanel:addChild(e_preferredPokeballSelector)
				_setupPreferredSelectorAnchor(isFlipped())
				e_preferredPokeballSelector:setPhantom(false)
			end
		end

		xTransition:setFinishedCallback(transitionCallback)
		yTransition:setFinishedCallback(transitionCallback)
	end)
end

function _updatePokemonPanelGeometry(self, progress, refresh)
	local sidePanel, pokemonSlot = self:child("sidePanel"), self:child("pokemonSlot")

	if refresh then
		local width = progress == 0 and POKEMON_SIDE_PANEL_WIDTH or POKEMON_SIDE_PANEL_WIDTH_FOCUSED
		local height = progress == 0 and POKEMON_SIDE_PANEL_HEIGHT or POKEMON_SIDE_PANEL_HEIGHT_FOCUSED
		local newSize = string.format("%s %s", width, height)

		sidePanel:setSize(newSize)
	end

	_updateBarsSizes(sidePanel, progress)
	_updateSidePanelRect(sidePanel, progress)
	_updatePokemonSlot(pokemonSlot, progress)
end

function _updateBarsSizes(self, progress)
	local width = _roundLerp(POKEMON_BARS_WIDTH, POKEMON_BARS_WIDTH_FOCUSED, progress)
	local height = _roundLerp(POKEMON_BARS_HEIGHT, POKEMON_BARS_HEIGHT_FOCUSED, progress)
	local newSize = string.format("%d %d", width, height)
	local healthBar, cooldownBar = self:rchild("healthBar"), self:rchild("cooldownBar")

	healthBar:setSize(newSize)
	healthBar:updateImage()
	cooldownBar:setSize(newSize)
	cooldownBar:updateImage()
end

function _updateSidePanelRect(self, progress)
	local bgRect, imgRect

	if not isFlipped() then
		bgRect = {
			y = 0,
			x = _roundLerp(POKEMON_SIDE_PANEL_BG_X, POKEMON_SIDE_PANEL_BG_X_FOCUSED, progress),
			height = _roundLerp(POKEMON_SIDE_PANEL_HEIGHT, POKEMON_SIDE_PANEL_HEIGHT_FOCUSED, progress)
		}
		imgRect = {
			y = 0,
			width = _roundLerp(POKEMON_SIDE_PANEL_IMG_WIDTH, POKEMON_SIDE_PANEL_IMG_WIDTH_FOCUSED, progress),
			height = bgRect.height
		}
		bgRect.width = _roundLerp(POKEMON_SIDE_PANEL_WIDTH, POKEMON_SIDE_PANEL_WIDTH_FOCUSED, progress) - bgRect.x - imgRect.width
		imgRect.x = bgRect.x + bgRect.width
	else
		bgRect = {
			y = 0,
			height = _roundLerp(POKEMON_SIDE_PANEL_HEIGHT, POKEMON_SIDE_PANEL_HEIGHT_FOCUSED, progress)
		}
		imgRect = {
			x = 0,
			y = 0,
			width = _roundLerp(POKEMON_SIDE_PANEL_IMG_WIDTH, POKEMON_SIDE_PANEL_IMG_WIDTH_FOCUSED, progress),
			height = bgRect.height
		}
		bgRect.x = imgRect.width
		bgRect.width = _roundLerp(POKEMON_SIDE_PANEL_WIDTH, POKEMON_SIDE_PANEL_WIDTH_FOCUSED, progress) - bgRect.x
		bgRect.width = bgRect.width - _roundLerp(POKEMON_SIDE_PANEL_BG_X, POKEMON_SIDE_PANEL_BG_X_FOCUSED, progress)
	end

	self:setBackgroundRect(bgRect)
	self:setImageRect(imgRect)
	self:setMarginTop(_roundLerp(POKEMON_SIDE_PANEL_MARGIN_TOP, POKEMON_SIDE_PANEL_MARGIN_TOP_FOCUSED, progress))
end

function _updatePokemonSlot(self, progress)
	local size = _roundLerp(POKEMON_PANEL_HEIGHT, POKEMON_PANEL_HEIGHT_FOCUSED, progress)
	local sizeStr = string.format("%d %d", size, size)
	local panelBgSize = _floorToEven(math.lerp(self.imageSize, self.imageSizeFocus, progress))

	self:setSize(sizeStr)
	self:setImageSize(string.format("%d %d", panelBgSize, panelBgSize))

	for widget in ivalues(self:getChildren()) do
		if widget.imageSize then
			local imgSize = _floorToEven(math.lerp(widget.imageSize, widget.imageSizeFocus, progress))
			local imgRect = {
				x = (panelBgSize - imgSize) / 2,
				y = (panelBgSize - imgSize) / 2,
				width = imgSize,
				height = imgSize
			}

			if isFlipped() then
				imgRect.x = imgRect.x * -1
			end

			widget.lastImageRect = _.clone(imgRect)

			if widget.offset then
				_updateImageRectOffset(widget, imgRect, progress)
			end

			widget:setSize(sizeStr)
			widget:setImageRect(imgRect)

			widget.lastProgress = progress
		end
	end
end

function _updateImageRectOffset(widget, rect, progress)
	rect.x = rect.x + _roundLerp(math.floor(widget.offset[1] / 2), widget.offset[1], progress)
	rect.y = rect.y + _roundLerp(math.floor(widget.offset[2] / 2), widget.offset[2], progress)
end

function _floorToEven(num)
	num = math.floor(num)

	return num % 2 == 0 and num or num - 1
end

function _roundLerp(...)
	return math.round(math.lerp(...))
end
