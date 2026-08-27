-- chunkname: @/assets/modules/game_pokemoves/pokemoves.klua

local p_flipConditionsPosition, p_isTrackingMouse
local p_legacy = false
local p_hotkeyList = {}
local p_lastActiveUseItem, p_lastClickedUseItem, p_lastDroppedPokeballSlotItem, s_horizontal, s_labelType, s_isLockedPosition, s_detailsDisplay, s_showOrder, s_showPassives, s_showTooltips, s_mergedWith
local s_movesOrder = {}
local s_lockedMoves = {}

function init()
	e_styler = g_styler:fork("pokemoves")
	e_movesWindow = e_styler:createWidget("MovesWindow", g_gameRootPanel)
	e_buttonsPanel = e_styler:createWidget("ButtonsPanel", g_gameRootPanel)
	e_conditionBar = e_styler:createWidget("ConditionBar", g_gameRootPanel)

	e_conditionBar:addAnchor(AnchorEdge.Left, "movesWindow", AnchorEdge.Left)
	e_conditionBar:addAnchor(AnchorEdge.Right, "movesWindow", AnchorEdge.Right)
	e_conditionBar:addAnchor(AnchorEdge.Bottom, "movesWindow", AnchorEdge.Top)

	e_movePopup = g_styler:createWidget("MovePopup", g_gameRootPanel)

	e_movePopup:setInverted(true)
	connect(e_movePopup, "onVisibilityChange", function(self, visible)
		refreshTooltips(visible or nil)
	end)

	e_guarderEvents = guarder.new()
	e_guarderState = guarder.new()
	e_guarderTrack = guarder.new()
	e_guarder = guarder.new(e_guarderEvents, e_guarderTrack, e_movesWindow, e_buttonsPanel, e_conditionBar, e_movePopup)

	e_guarder:connect(g_game, "onGameStart", online)
	e_guarder:connect(g_game, "onGameEnd", offline)
	e_guarder:connect(g_game, "onGameOwnSummon", onGameOwnSummon)
	e_guarder:connect(g_game, "onPokemonMovesInfo", onPokemonMovesInfo)
	e_guarder:connect(g_game, "onPokemonMovesCooldown", onPokemonMovesCooldown)
	e_guarder:connect(g_game, "onPokemonMovesClear", onPokemonMovesClear)
	e_guarder:connect(g_game, "onClickUseThing", onClickUseThing)
	e_guarder:connect(g_game, "onLegacyInterfaceChange", onLegacyInterfaceChange)
	e_guarder:connect(LocalPlayer, "onLevelChange", onLevelChange)
	e_guarder:connect(e_movesBar, "onOrderChange", onPokemonMovesOrderChange)

	local legacyPokeballSlot = modules.game_pokemon_legacy.getPokeballSlot()

	e_guarder:connect(legacyPokeballSlot, "onDropItem", onDropItemPokeballSlot)

	local extraPokeballSlot = modules.game_pokemon_legacy.getExtraSlot()

	e_guarder:connect(extraPokeballSlot, "onDropItem", onDropItemExtraSlot)

	p_legacy = modules.menu_game.isLegacyInterface()
	s_horizontal = g_settings.getBoolean("moves-horizontal", true)
	s_isLockedPosition = g_settings.getBoolean("moves-lock-position")
	s_labelType = g_settings.getInteger("moves-label-type", 1)
	s_showOrder = g_settings.getBoolean("moves-order-button", true)
	s_showPassives = g_settings.getBoolean("moves-passives")

	switchOrientation(s_horizontal)
	toggleOrder(s_showOrder)
	e_movesBar:setLabelType(s_labelType)
	e_movesWindow:bindMouseDown(MouseButton.Right, onWindowMouseDown)

	e_movesWindow.setupDone = false

	if not g_app.isMobile() then
		modules.menu_options.registerOptions(tr("Moves"), tr("Interface"), e_settings)
	end

	if g_game.isOnline() and g_localPlayer.pokemonMoves then
		loadMovesOrder()
		loadLockedMoves()
		onPokemonMovesInfo(g_localPlayer.pokemonMoves, g_localPlayer.pokemonName)
	end
end

function terminate()
	if e_movesWindow.setupDone then
		g_settings.set("moves-pos", e_movesWindow:getPosition())

		if s_mergedWith then
			g_settings.set("moves-merged-with", s_mergedWith)
		else
			g_settings.remove("moves-merged-with")
		end
	end

	e_guarderState.objs = {}

	e_guarder:destroy()

	if not g_app.isMobile() then
		modules.menu_options.unregisterOptions(tr("Moves"), tr("Interface"), e_settings)
	end
end

function migratePokemoves()
	local accountHash = g_account:getSettingsHash()

	if g_settings.getBoolean("already-migrated-pokemoves-" .. accountHash, false) then
		return
	end

	local pokemovesList = g_settings.getTable("moves-order-" .. accountHash) or {}
	local parsedMovesList = {}

	for x = #pokemovesList, 1, -1 do
		local currentMovesList = pokemovesList[x]
		local correctPokemonName = currentMovesList.pokemon:utf8lower()
		local isInList = _.findWhere(pokemovesList, {
			pokemon = correctPokemonName
		})

		if isInList then
			_.pull(pokemovesList, isInList)
		end

		parsedMovesList[correctPokemonName] = currentMovesList
		parsedMovesList[correctPokemonName].pokemon = correctPokemonName
	end

	local migratedMovesList = {}

	for _, moves in pairs(parsedMovesList) do
		table.insert(migratedMovesList, moves)
	end

	g_settings.set("moves-order-" .. accountHash, migratedMovesList)
	g_settings.setBoolean("already-migrated-pokemoves-" .. accountHash, true)
end

function online()
	migratePokemoves()
	loadMovesOrder()
	loadLockedMoves()
	onPokemonMovesClear(true)
end

function offline()
	if not table.empty(s_movesOrder) then
		g_settings.set("moves-order-" .. g_account:getSettingsHash(), s_movesOrder)
	else
		g_settings.remove("moves-order-" .. g_account:getSettingsHash())
	end

	if not table.empty(s_lockedMoves) then
		g_settings.set("locked-moves-" .. g_account:getSettingsHash(), s_lockedMoves)
	else
		g_settings.remove("locked-moves-" .. g_account:getSettingsHash())
	end

	e_guarderEvents:releaseAll()
end

function loadMovesOrder()
	s_movesOrder = g_settings.getTable("moves-order-" .. g_account:getSettingsHash()) or {}
end

function loadLockedMoves()
	s_lockedMoves = g_settings.getTable("locked-moves-" .. g_account:getSettingsHash()) or {}
end

function loadMove(move, movesOrder, pushBack)
	local moveItem
	local id = move.id
	local isPassive = move.word == "passive"

	if isPassive and not s_showPassives then
		moveItem = loadPassive(id, move.activeItem)
		moveItem:child("progressRect").onHoverChange = onMoveHoverChange
	else
		moveItem = e_movesBar:getChildByIndex(not pushBack and id or e_movesBar:getChildCount())

		if not moveItem then
			moveItem = e_styler:createWidget("MoveItem", e_movesBar)

			moveItem:child("moveHotkey"):setOn(not s_horizontal)
		else
			moveItem:reset()
		end

		moveItem:setCastIndex(id)
		moveItem:child("displayedItem"):setItemId(move.activeItem)

		if not isPassive then
			local idStr = tostring(id)

			if movesOrder and movesOrder[idStr] then
				moveItem:setOrderIndex(movesOrder[idStr])
			else
				moveItem:setOrderIndex(id)
			end
		end

		moveItem:setIsPassive(isPassive)

		if isPassive then
			moveItem:setIsLocked(false)
		else
			moveItem:setIsLocked(move.isLocked)
		end

		moveItem:setRequiredLevel(move.requiredLevel)
		moveItem:show()

		moveItem.onHoverChange = onMoveHoverChange
		moveItem.name = move.name
	end

	if moveItem then
		local tooltip = move.name

		if g_localPlayer:getLevel() < move.requiredLevel then
			moveItem:setChecked(true)

			tooltip = string.format("%s\n%s", tooltip, tr("Lv. %s", move.requiredLevel))
		end

		moveItem.tooltipText = tooltip
		moveItem.moveInfo = move
	end

	return moveItem
end

function loadPassive(id, itemId)
	local icon = e_conditionBar:child(id)

	if not icon then
		icon = e_styler:createWidget("PassiveSquare", e_conditionBar)

		icon:setId(id)

		icon.isPassive = true
		icon:child("progressRect").isPassive = true
	end

	icon:child("displayedItem"):setItemId(itemId)

	return icon
end

function castMove(index, scheduled)
	if isRecalling() or g_localPlayer.pokemonMoves then
		e_guarderEvents:release("cast-move")
	else
		if not scheduled then
			local tries = 0

			e_guarderEvents:recycleEvent("cast-move", function()
				tries = tries + 1

				if not castMove(index, true) and tries >= 6 then
					e_guarderEvents:release("cast-move")
				end
			end, 50)
		end

		return false
	end

	local move = e_movesBar:getChildByIndex(index)

	if move and not move:isPassive() then
		move:cast()
	end

	return true
end

function toggleLock(locked)
	if locked == nil then
		locked = not s_isLockedPosition
	end

	e_buttonsPanel:setChecked(locked)
	e_movesBar:setLocked(locked)
	e_movesWindow:setDraggable(not locked)

	s_isLockedPosition = locked

	g_settings.set("moves-lock-position", locked)

	if not locked and isMerged() then
		unmerge()
	end
end

function toggleOrder(show)
	e_orderPanel:setVisible(show)

	s_showOrder = show

	g_settings.set("moves-order-button", show)
end

function togglePassives(show)
	if show == nil then
		show = not s_showPassives
	end

	s_showPassives = show

	g_settings.set("moves-passives", show)

	if show then
		for child in ivalues(e_conditionBar:getChildren()) do
			if child.isPassive then
				local reset
				local currentMove = e_movesBar:getChildByIndex(child.moveInfo.id)

				if currentMove and currentMove:isExplicitlyVisible() then
					reset = true
				end

				local timeLeft = child:getCooldownTimeLeft()
				local moveItem = loadMove(child.moveInfo, nil, reset)

				child:destroy()

				if timeLeft > 0 and moveItem then
					moveItem:animateCooldown(timeLeft)
				end

				if reset then
					resetMovesOrder()

					for child in ivalues(e_movesBar:getChildren()) do
						if not child:isExplicitlyVisible() then
							child:reset()
						end
					end
				end
			end
		end
	else
		for child in ivalues(e_movesBar:getChildren()) do
			if child:isPassive() then
				local timeLeft = child:getCooldownTimeLeft()
				local moveItem = loadMove(child.moveInfo)

				child:reset()
				child:hide()

				if timeLeft > 0 and moveItem then
					moveItem:animateCooldown(timeLeft)
				end
			end
		end
	end

	e_movesBar:resort()
end

function switchOrientation(horizontal, fromMerge)
	if e_guarder:isAcquired("switch-orientation") then
		return
	end

	if not horizontal and isMerged() then
		e_guarder:readdEvent("switch-orientation", function()
			switchOrientation(horizontal)
		end)
		toggleLock(false)

		return
	end

	local moveList = e_movesBar:getChildren()

	for moveItem in ivalues(moveList) do
		moveItem:child("moveHotkey"):setOn(not horizontal)
	end

	local widgets = {
		e_orderPanel,
		e_pokemonOrder,
		e_pokemonOrderSeparator,
		e_movesBar
	}

	for widget in ivalues(widgets) do
		widget:breakAnchors()
	end

	e_movesWindow:setChecked(not horizontal)
	e_orderPanel:setChecked(not horizontal)
	e_movesBar:setLayoutType(horizontal and "horizontalBox" or "verticalBox")
	e_movesBar:resize(MOVE_SLOT_SIZE, MOVE_SLOT_SIZE)
	e_movesBar:getLayout():setFitChildren(true)

	if horizontal then
		for i, widget in ipairs(widgets) do
			local isFirst = widget:getIndex() == 1

			widget:addAnchor(AnchorEdge.Left, isFirst and "parent" or "prev", isFirst and AnchorEdge.Left or AnchorEdge.Right)
			widget:addAnchor(AnchorEdge.VerticalCenter, "parent", AnchorEdge.VerticalCenter)
		end
	else
		for i, widget in ipairs(widgets) do
			local isFirst = widget:getIndex() == 1

			widget:addAnchor(AnchorEdge.Top, isFirst and "parent" or "prev", isFirst and AnchorEdge.Top or AnchorEdge.Bottom)
			widget:addAnchor(AnchorEdge.HorizontalCenter, "parent", AnchorEdge.HorizontalCenter)
		end
	end

	if horizontal ~= s_horizontal then
		s_horizontal = horizontal

		g_settings.set("moves-horizontal", horizontal)
	end

	if not fromMerge and not isMerged() then
		local windowX, windowY = e_movesWindow:getX(), e_movesWindow:getY()

		if horizontal then
			p_flipConditionsPosition = windowY < g_gameMapPanel:getHeight() / 2
		else
			p_flipConditionsPosition = windowX > g_gameMapPanel:getWidth() / 2
		end

		updateConditionBar(nil, nil, true)
	end
end

function mergeWith(anchoredWidget, align)
	if e_movesWindow:isChecked() then
		return
	end

	if type(anchoredWidget) == "string" then
		if anchoredWidget == "gameMapPanel" then
			anchoredWidget = g_gameMapPanel
		else
			anchoredWidget = nil
		end
	end

	if not anchoredWidget or type(anchoredWidget) ~= "userdata" then
		anchoredWidget = getBestWidgetToMerge()
	end

	align = align or "bottom"
	p_flipConditionsPosition = false

	switchOrientation(true, true)
	toggleLock(true)

	local parent = anchoredWidget:getParent()

	e_movesWindow:setParent(parent)

	local anchoredId = anchoredWidget:getId()

	s_mergedWith = anchoredId

	e_movesWindow:breakAnchors()
	e_movesWindow:setParent(anchoredWidget:getParent())

	local isGameMap = anchoredWidget:getClassName() == "UIGameMap"

	if align == "left" then
		-- block empty
	else
		e_movesWindow:addAnchor(AnchorEdge.Bottom, anchoredId, isGameMap and AnchorEdge.Bottom or AnchorEdge.Top)
		e_movesWindow:addAnchor(AnchorEdge.HorizontalCenter, anchoredId, AnchorEdge.HorizontalCenter)
	end

	e_movesWindow:change()
	e_buttonsPanel:setParent(parent, true)
	e_buttonsPanel:change()
	e_orderPanel:change()
	e_conditionBar:setParent(parent, true)

	local style = {}

	style["$changed"] = {
		["margin-bottom"] = anchoredId ~= "actionBarWindow" and 0 or 1
	}

	e_movesWindow:mergeStyle(OTMLNode.fromTable(style))

	if anchoredId == "actionBarWindow" then
		modules.game_actionbar.setIsMerged(true)
	else
		modules.game_actionbar.setIsMerged(false)
	end

	updateConditionBar(anchoredWidget, align)
	e_guarderState:remove("unmerge")
	e_guarderState:acquire("unmerge", function()
		s_mergedWith = nil

		e_movesWindow:setParent(g_gameRootPanel)
		e_movesWindow:unchange()
		e_buttonsPanel:setParent(g_gameRootPanel, true)
		e_buttonsPanel:unchange()
		e_orderPanel:unchange()
		e_conditionBar:setParent(g_gameRootPanel, true)

		if anchoredId == "actionBarWindow" then
			modules.game_actionbar.setIsMerged(false)
		else
			modules.game_actionbar.updateStatusMargin()
		end

		switchOrientation(s_horizontal, true)
		updateConditionBar(nil, nil, true)
	end)
end

function unmerge()
	e_guarderState:release("unmerge")
end

function mergeWithActionbar()
	if s_horizontal then
		mergeWith(getBestWidgetToMerge(), "bottom")

		return true
	end

	return false
end

function getBestWidgetToMerge()
	return modules.game_actionbar.isMergedWithConsole() and g_gameMapPanel or modules.game_actionbar.getActionBarWindow()
end

function updateConditionBar(anchoredWidget, anchoredAlign, updateOrientation)
	if updateOrientation then
		if s_horizontal then
			anchoredAlign = p_flipConditionsPosition and "top" or "bottom"
		else
			anchoredAlign = p_flipConditionsPosition and "topRight" or "topLeft"
		end

		e_conditionBar:setAnchoredAlign(anchoredAlign)
	else
		anchoredAlign = anchoredAlign or e_conditionBar:getAnchoredAlign()
	end

	local size = "25sp 32sp"
	local margin = {
		"23sp",
		"23sp",
		"23sp",
		"23sp"
	}
	local changed, flipped = false, false
	local layout, layoutAlign = e_conditionBar:getLayout(), AlignmentFlag.TopLeft
	local sortInverted = false

	e_conditionBar:breakAnchors()

	if not anchoredWidget then
		if anchoredAlign == "topLeft" or anchoredAlign == "topRight" then
			e_conditionBar:addAnchor(AnchorEdge.Top, "movesWindow", AnchorEdge.Top)
			e_conditionBar:addAnchor(AnchorEdge.Bottom, "movesWindow", AnchorEdge.Bottom)

			if anchoredAlign == "topLeft" then
				margin[4] = "2sp"

				e_conditionBar:addAnchor(AnchorEdge.Left, "movesWindow", AnchorEdge.Right)
			else
				margin[2] = 0

				e_conditionBar:addAnchor(AnchorEdge.Right, "movesWindow", AnchorEdge.Left)

				flipped = true
			end

			size = "48sp 24sp"
			changed = true
		else
			e_conditionBar:addAnchor(AnchorEdge.Left, "movesWindow", AnchorEdge.Left)
			e_conditionBar:addAnchor(AnchorEdge.Right, "movesWindow", AnchorEdge.Right)

			if anchoredAlign == "top" then
				margin[1] = "2sp"

				e_conditionBar:addAnchor(AnchorEdge.Top, "movesWindow", AnchorEdge.Bottom)

				flipped = true
			else
				margin[3] = "2sp"

				e_conditionBar:addAnchor(AnchorEdge.Bottom, "movesWindow", AnchorEdge.Top)
			end
		end
	else
		local anchoredId = anchoredWidget:getId()

		if anchoredWidget:getClassName() == "UIGameMap" then
			if anchoredAlign == "bottom" then
				margin = {
					0,
					0,
					"3sp",
					"23sp"
				}
				layoutAlign = AlignmentFlag.BottomRight
				sortInverted = true

				e_conditionBar:addAnchor(AnchorEdge.Bottom, anchoredId, AnchorEdge.Bottom)
				e_conditionBar:addAnchor(AnchorEdge.Left, anchoredId, AnchorEdge.Left)
				e_conditionBar:addAnchor(AnchorEdge.Right, "movesWindow", AnchorEdge.Left)
			end
		elseif anchoredId == "actionBarWindow" and anchoredAlign == "bottom" then
			margin = {
				0,
				0,
				"4sp",
				"0"
			}

			e_conditionBar:addAnchor(AnchorEdge.Bottom, anchoredId, AnchorEdge.Top)
			e_conditionBar:addAnchor(AnchorEdge.Left, "movesWindow", AnchorEdge.Right)
			e_conditionBar:addAnchor(AnchorEdge.Right, anchoredId, AnchorEdge.Right)
		end
	end

	e_conditionBar:setSize(size)
	e_conditionBar:setMarginTop(margin[1])
	e_conditionBar:setMarginRight(margin[2])
	e_conditionBar:setMarginBottom(margin[3])
	e_conditionBar:setMarginLeft(margin[4])
	e_conditionBar:setChanged(changed)
	e_conditionBar:setCustomState("flipped", flipped)
	e_conditionBar:setSortInverted(sortInverted)
	e_conditionBar:resort()
	layout:setAlign(layoutAlign)
end

function startTrackingMouse()
	if p_isTrackingMouse or not isPokemovesOn() then
		return false
	end

	e_buttonsPanel:on()

	p_isTrackingMouse = true

	e_guarderTrack:connect(g_mouse, "onMouseMove", onWindowMouseMove)

	return true
end

function stopTrackingMouse()
	e_buttonsPanel:off()
	e_movePopup:hide()
	e_guarderTrack:releaseAll()

	p_isTrackingMouse = nil
	p_shiftPressed = nil
end

function refreshTooltips(hide)
	for child in ivalues(e_movesBar:getChildren()) do
		local tooltip = not hide and s_showTooltips and child.tooltipText or ""

		child:setTooltip(tooltip)
	end
end

function resetMovesOrder()
	local pokemonOrderInfo = _.findWhere(s_movesOrder, {
		pokemon = g_localPlayer.pokemonName
	})

	if pokemonOrderInfo then
		_.pull(s_movesOrder, pokemonOrderInfo)
	end

	e_movesBar:resetOrder()
end

function updatePokemonSpells(spells)
	g_localPlayer.pokemonSpells = spells
end

function setMovesLabelType(labelType)
	s_labelType = labelType

	g_settings.set("moves-label-type", labelType)
	e_movesBar:setLabelType(labelType)
end

function isMerged()
	return e_movesWindow:isChanged()
end

function isPokemovesOn()
	return e_movesWindow:isOn()
end

function isRecalling()
	return not p_legacy and modules.game_pokemon.isRecalling() or p_lastActiveUseItem and p_lastActiveUseItem == p_lastClickedUseItem
end

function getMovesWindow()
	return e_movesWindow
end

function getConditionBar()
	return e_conditionBar
end

function onClickUseThing(thing)
	if thing:isAskMove() then
		p_lastClickedUseItem = p_lastDroppedPokeballSlotItem and p_lastDroppedPokeballSlotItem:getId() or thing:getId()

		e_guarder:rescheduleEvent("reset-last-clicked-item", function()
			p_lastClickedUseItem = nil
		end, 1000)
	end
end

function onDropItemPokeballSlot(slot, item)
	p_lastDroppedPokeballSlotItem = item

	e_guarder:rescheduleEvent("reset-last-drop-item", function()
		p_lastDroppedPokeballSlotItem = nil
	end, 300)
end

function onDropItemExtraSlot(slot, item)
	p_lastDroppedPokeballSlotItem = slot:getItem()

	e_guarder:rescheduleEvent("reset-last-drop-item", function()
		p_lastDroppedPokeballSlotItem = nil
	end, 300)
end

function onDetailsDisplayChange(display)
	s_detailsDisplay = display
end

function onToggleTooltips(show)
	s_showTooltips = show

	if e_movesWindow:isOn() then
		refreshTooltips()
	end
end

function onToggleActionBar(hidden)
	e_buttonsPanel:child("showActionsButton"):setVisible(hidden)
end

function onToggleActionsBarsMinimized(showMinimized)
	e_buttonsPanel:child("showActionsButton"):setEnabled(not showMinimized)
end

function onToggleActionsAssignKey(combo)
	local toggleBtn = e_buttonsPanel:child("showActionsButton")
	local comboStr = combo and string.format(" (%s)", combo) or ""
	local tooltip = string.format("%s%s", toggleBtn.baseTooltip, comboStr)

	toggleBtn:setTooltip(tooltip)
end

function onGameOwnSummon(summonId)
	if not summonId then
		return
	end

	e_guarder:release("destroy-conditions")
	e_conditionBar:destroyChildren()

	local summon = g_map.getCreatureById(summonId)

	if summon then
		modules.game_actionbar.addFoodIcon(false)
		e_guarder:connect(summon, "onConditionStart", modules.game_actionbar.onConditionStart)
		e_guarder:connect(summon, "onConditionEnd", modules.game_actionbar.onConditionEnd)
		e_guarder:connect(summon, "onConditionAdd", modules.game_actionbar.onConditionAdd)
		e_guarder:connect(summon, "onConditionUpdate", modules.game_actionbar.onConditionUpdate)
		e_guarder:connect(summon, "onConditionRemove", modules.game_actionbar.onConditionRemove)
		summon:checkConditionStart(modules.game_actionbar.onConditionStart)
		summon:checkConditionAdd(modules.game_actionbar.onConditionAdd)
	end
end

function onPokemonMovesInfo(moves, pokemonName)
	e_guarder:release("destroy-conditions")

	p_lastActiveUseItem = p_lastClickedUseItem

	local calledName

	if modules.game_pokemon.isCalling() then
		calledName = modules.game_pokemon.getLastCalledPokemonName()
	elseif p_lastClickedUseItem then
		calledName = modules.game_pokemon.getPokemonNameByItemId(p_lastClickedUseItem)
	end

	if calledName and calledName:find(pokemonName:utf8lower()) then
		pokemonName = calledName
	end

	pokemonName = pokemonName:utf8lower()
	g_localPlayer.pokemonMoves = moves
	g_localPlayer.pokemonName = pokemonName
	g_localPlayer.pokemonSpells = modules.game_pokemon.getActivePokemonSpells()

	e_movesBar:setLayoutUpdatesEnabled(false)

	for i, child in ipairs(e_movesBar:getChildren()) do
		child:reset()
		child:setOrderIndex(i)
		child:hide()
	end

	for child in ivalues(e_conditionBar:getChildren()) do
		if child.isPassive then
			child:destroy()
		end
	end

	local movesOrder

	if s_movesOrder then
		local pokemonInfo = _.findWhere(s_movesOrder, {
			pokemon = pokemonName
		})

		if pokemonInfo then
			movesOrder = pokemonInfo.order
		end
	end

	local lockedMoves = s_lockedMoves[pokemonName] or {}
	local castableCount, lastOrderIndex = 0, 0

	for id, move in pairs(moves) do
		move.id = id
		move.isLocked = lockedMoves[move.name]

		local moveItem = loadMove(move, movesOrder)

		if move.word ~= "passive" then
			castableCount = castableCount + 1
			lastOrderIndex = math.max(lastOrderIndex, moveItem:getOrderIndex())
		end
	end

	e_movesBar:setLayoutUpdatesEnabled(true)
	e_movesBar:resort()
	toggleLock(s_isLockedPosition)
	refreshTooltips()

	if e_movesWindow:isChecked() ~= not s_horizontal then
		switchOrientation(s_horizontal)
	end

	if not e_movesWindow.setupDone then
		local oldMerged = g_settings.get("moves-merged")
		local mergedId

		if oldMerged ~= nil then
			if oldMerged then
				mergedId = getBestWidgetToMerge()
			end

			g_settings.remove("moves-merged")

			if mergedId then
				g_settings.set("moves-merged-with", mergedId:getId())
			end

			g_settings.save()
		else
			mergedId = g_settings.get("moves-merged-with")
		end

		if mergedId and s_horizontal then
			mergeWith(mergedId)
		else
			local lastPosition = g_settings.getTable("moves-pos")

			if lastPosition then
				e_movesWindow:setPosition(lastPosition)
			elseif not modules.game_actionbar or not mergeWithActionbar() then
				e_movesWindow:centerIn("parent")
				e_movesWindow:breakAnchors()
			end
		end

		e_movesWindow.setupDone = true
	end

	e_guarder:release("hide-moves")
	e_movesWindow:on()
	e_movesWindow:show()
	e_conditionBar:show()
	modules.game_actionbar.onPokemovesVisibilityChange(true)
	e_guarderEvents:readdEvent("cast-move-on-info", function()
		e_guarderEvents:executeEvent("cast-move", true)
	end)
	e_guarder:addEvent(function()
		emit(e_movesWindow, "onDragLeave")
	end)
	e_guarderState:remove(e_movesWindow)
	e_guarderState:acquire(e_movesWindow, function()
		e_movesWindow:off()
		e_conditionBar:hide()
		modules.game_actionbar.onPokemovesVisibilityChange(false)
		e_guarder:readdEvent("destroy-conditions", function()
			e_conditionBar:destroyChildren()
		end)
		e_guarder:rescheduleEvent("hide-moves", function()
			e_movesWindow:hide()
		end, 200)
	end)
end

function onPokemonMovesClear(skipTransition)
	g_localPlayer.pokemonCooldowns = nil
	g_localPlayer.pokemonMoves = nil
	g_localPlayer.pokemonSpells = nil

	e_guarderState:release(e_movesWindow)

	if skipTransition then
		e_guarder:release("hide-moves")
		e_movesWindow:recursiveForwardTransitions()
		e_movesWindow:hide()
	end

	if p_isTrackingMouse then
		stopTrackingMouse()
	end
end

function onPokemonMovesCooldown(cooldowns)
	for id, cooldown in pairs(cooldowns) do
		local moveItem = e_movesBar:getMoveByCastIndex(cooldown.moveId)

		if not moveItem or not moveItem:isExplicitlyVisible() then
			moveItem = e_conditionBar:child(cooldown.moveId)
		end

		if moveItem then
			if cooldown.delay > 0 then
				moveItem:animateCooldown(cooldown.delay)
			else
				moveItem:recursiveForwardTransitions()
			end
		end
	end
end

function onPokemonMovesOrderChange(bar)
	local moveOrder = {}

	for index, child in ipairs(bar:getCurrentMoves()) do
		local castIndex = child:getCastIndex()

		if castIndex ~= index then
			moveOrder[tostring(castIndex)] = index
		end
	end

	local pokemonInfo = _.findWhere(s_movesOrder, {
		pokemon = g_localPlayer.pokemonName
	})

	if pokemonInfo then
		if table.empty(moveOrder) then
			_.pull(s_movesOrder, pokemonInfo)
		else
			pokemonInfo.order = moveOrder
		end
	elseif not table.empty(moveOrder) then
		_.push(s_movesOrder, {
			pokemon = g_localPlayer.pokemonName,
			order = moveOrder
		})
	end
end

function onMoveHoverChange(self, hovered)
	startTrackingMouse()

	if s_detailsDisplay == DetailsDisplay.CtrlOnly and not g_keyboard.isCtrlPressed() and not e_movePopup:isVisible() or g_keyboard.isShiftPressed() and e_movePopup:isVisible() or s_detailsDisplay == DetailsDisplay.Disabled then
		return
	end

	if hovered and not isPokemovesOn() then
		e_guarder:release("show-popup")
		e_movePopup:hide()

		return
	end

	if hovered and g_localPlayer.pokemonSpells then
		local pokemonSpells

		if g_localPlayer:isOnPvp() and g_localPlayer.pokemonSpells.pvp and not table.empty(g_localPlayer.pokemonSpells.pvp) then
			pokemonSpells = g_localPlayer.pokemonSpells.pvp
		else
			pokemonSpells = g_localPlayer.pokemonSpells.pve
		end

		local moveId = self.isPassive == true and tonumber(self:getParent():getId()) or self:getCastIndex()
		local move = pokemonSpells[moveId]

		if not move then
			return
		end

		e_movePopup:update(move)

		local function showFunc()
			if p_isTrackingMouse and self:isHovered() then
				e_movePopup:updatePosition()
				e_movePopup:show()
				e_movePopup:raise()
			end
		end

		e_guarder:release("hide-popup")

		if e_movePopup:isVisible() then
			return
		end

		if g_keyboard.isCtrlPressed() or s_detailsDisplay == DetailsDisplay.Instant then
			showFunc()
		elseif s_detailsDisplay ~= DetailsDisplay.CtrlOnly then
			local delay = DetailsDelay[s_detailsDisplay] or DetailsDelay[DetailsDisplay.Default]

			e_guarder:rescheduleEvent("show-popup", showFunc, delay)
		end
	else
		e_guarder:release("show-popup")
		e_guarder:readdEvent("hide-popup", function()
			e_movePopup:hide()
		end)
	end
end

function onMoveDragLocked()
	e_buttonsPanel:child("lockButton"):setCustomState("animated", true)
	e_guarder:rescheduleEvent("lock-finish-animation", function()
		e_buttonsPanel:child("lockButton"):setCustomState("animated", false)
	end, 400)
end

function onWindowDragLeave(self)
	local width, height = self:getWidth(), self:getHeight()
	local center = {
		x = self:getX() + width / 2,
		y = self:getY() + height / 2
	}

	if center.x < 0 or center.y < 0 or center.x >= g_window:getWidth() or center.y >= g_window:getHeight() then
		p_flipConditionsPosition = false

		if not modules.game_actionbar or not mergeWithActionbar() then
			e_movesWindow:centerIn("parent")
			e_movesWindow:breakAnchors()
		end

		return true
	else
		local wasReversed = p_flipConditionsPosition

		if s_horizontal then
			p_flipConditionsPosition = center.y < g_gameMapPanel:getY() + g_gameMapPanel:getHeight() / 2
		else
			p_flipConditionsPosition = center.x > g_gameMapPanel:getX() + g_gameMapPanel:getWidth() / 2
		end

		if wasReversed ~= p_flipConditionsPosition then
			updateConditionBar(nil, nil, true)
		end
	end

	if not s_horizontal or not modules.game_actionbar then
		return true
	end

	local mergedWithConsole = modules.game_actionbar.isMergedWithConsole()
	local actionBarWindow = modules.game_actionbar.getActionBarWindow()
	local actionBarX, actionBarY = actionBarWindow:getX(), actionBarWindow:getY()
	local actionBarCenter = {
		x = actionBarX + actionBarWindow:getWidth() / 2
	}

	if mergedWithConsole then
		actionBarCenter.y = actionBarY - height / 2
	else
		actionBarCenter.y = actionBarY + actionBarWindow:getHeight() / 2
	end

	local actionBarParent = actionBarWindow:getParent()
	local distance = mergedWithConsole and 0 or dpunittopixels("25sp")
	local distanceHeight = mergedWithConsole and height / 2 or actionBarWindow:getHeight() * 0.65

	if math.abs(center.x - actionBarCenter.x) <= width / 2 and math.abs(center.y - actionBarCenter.y) <= distanceHeight + distance and center.y <= actionBarParent:getY() + actionBarParent:getHeight() then
		mergeWithActionbar()
	end

	return true
end

function onWindowHoverChange(self, hovered)
	if not p_isTrackingMouse and hovered then
		startTrackingMouse()
	end
end

function onWindowMouseDown(self, mousePos)
	local menu = e_styler:createWidget("PopupMenu")

	if s_horizontal then
		menu:addOption(tr("Set vertical"), function()
			switchOrientation(false)
		end)
	else
		menu:addOption(tr("Set horizontal"), function()
			switchOrientation(true)
		end)
	end

	if s_showOrder then
		menu:addOption(tr("Hide order button"), function()
			toggleOrder(false)
		end)
	else
		menu:addOption(tr("Show order button"), function()
			toggleOrder(true)
		end)
	end

	menu:addOption(tr("Change passives display"), function()
		togglePassives()
	end)
	menu:addSeparator()
	menu:addOption(tr("Reset moves order"), function()
		resetMovesOrder()
	end)
	menu:addOption(tr("More options..."), function()
		modules.menu_options.showIn(tr("Interface"), tr("Moves"))
	end)
	menu:display()
end

function onWindowMouseMove(mousePos)
	if g_keyboard.isShiftPressed() and e_movePopup:isVisible() then
		p_shiftPressed = true

		return
	end

	local windowX, windowY = e_movesWindow:getX(), e_movesWindow:getY()
	local maxRange = dpunittopixels("75sp")
	local rangeX = {
		windowX - maxRange,
		windowX + e_movesWindow:getWidth() + maxRange
	}
	local rangeY = {
		windowY - maxRange,
		windowY + e_movesWindow:getHeight() + maxRange
	}

	if not e_movesWindow:isVisible() or mousePos.x < rangeX[1] or mousePos.x > rangeX[2] or mousePos.y < rangeY[1] or mousePos.y > rangeY[2] then
		stopTrackingMouse()

		return
	end

	if s_detailsDisplay == DetailsDisplay.Disabled then
		if e_movePopup:isVisible() then
			e_movePopup:hide()

			p_shiftPressed = nil
		end

		return
	end

	if not g_keyboard.isShiftPressed() then
		local hoveredMove = e_movesBar:getChildByPos(mousePos)

		if not hoveredMove and not s_showPassives then
			hoveredMove = e_conditionBar:getChildByPos(mousePos)

			if hoveredMove and not hoveredMove.isPassive then
				hoveredMove = nil
			end
		end

		if p_shiftPressed or not hoveredMove then
			e_movePopup:hide()

			p_shiftPressed = nil

			if hoveredMove and hoveredMove:isHovered() then
				emit(hoveredMove.isPassive == true and hoveredMove:child("progressRect") or hoveredMove, "onHoverChange", true)
			end

			return
		else
			e_movePopup:updatePosition()

			if not e_movePopup:isVisible() and g_keyboard.isCtrlPressed() then
				if e_guarder:isAcquired("show-popup") then
					e_guarder:release("show-popup")
					e_movePopup:show()
					e_movePopup:raise()
				elseif s_detailsDisplay == DetailsDisplay.CtrlOnly and hoveredMove and hoveredMove:isHovered() then
					emit(hoveredMove.isPassive == true and hoveredMove:child("progressRect") or hoveredMove, "onHoverChange", true)
				end
			end
		end
	else
		p_shiftPressed = true
	end
end

function onLevelChange(localPlayer, level)
	for move in ivalues(e_movesBar:getCurrentMoves()) do
		move:setChecked(level < move:getRequiredLevel())
	end
end

function onAssignKey(moveIndex, combo)
	combo = combo and gameutil.formatHotkey(combo)

	e_movesBar:setMoveHotkey(moveIndex, combo)
end

function onOrderAssignKey(combo)
	combo = combo and string.format("\n(%s)", combo) or ""

	e_pokemonOrder:setTooltip(string.format(e_pokemonOrder.baseTooltip, combo))
end

function onLegacyInterfaceChange(legacy)
	p_legacy = legacy

	if isMerged() then
		mergeWithActionbar()
	else
		e_guarder:addEvent(function()
			emit(e_movesWindow, "onDragLeave")
		end)
	end
end

function onClickMoveItem(self, mousePos, mouseButton)
	if self:isPassive() then
		return
	end

	if mouseButton == MouseButton.Right then
		local menu = e_styler:createWidget("PopupMenu")
		local isLocked = self:isLocked()
		local moveName = self.name
		local pokemonName = g_localPlayer.pokemonName

		if isLocked then
			menu:addOption(tr("Unlock the use of this move"), function()
				self:setIsLocked(false)

				s_lockedMoves[pokemonName] = s_lockedMoves[pokemonName] or {}
				s_lockedMoves[pokemonName][moveName] = nil
			end)
		else
			menu:addOption(tr("Lock the use of this move"), function()
				self:setIsLocked(true)

				s_lockedMoves[pokemonName] = s_lockedMoves[pokemonName] or {}
				s_lockedMoves[pokemonName][moveName] = true
			end)
		end

		menu:display(mousePos)
	end
end
