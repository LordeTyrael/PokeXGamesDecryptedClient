-- chunkname: @/assets/modules/game_groupcooldown/groupcooldown.klua

local p_window, p_mainPanel
local p_cachedInfos = {}
local p_cooldowns = {}
local p_friendlyCreatures = {}
local p_opcode = AdditionalExtendedIds.GroupCooldown
local _onReceiveOpCode, _addPokeCooldown, _updatePokeCooldown, _deleteCooldown, _deleteAll, _updateWidgets, _addInfo, _organizeCache, _updatePlayerWidget, _setNonePokemon, _addMoves

function init()
	e_styler = g_styler:fork("groupcooldown")
	p_window = e_styler:createWidget("GroupCooldownWindow")

	p_window:setup(g_gameRootPanel:getChildById("gameRightPanel"))
	p_window:rchild("contentsScrollBar"):mergeStyle(OTMLNode.fromTable({
		["$!on"] = {
			width = "10sp",
			opacity = 1
		}
	}))

	p_mainPanel = p_window:recursiveGetChildById("contentsPanel")
	e_guarder = guarder.new(p_window)

	e_guarder:connect(g_game, "onGameEnd", offline)
	g_game.handleExtended(p_opcode, _onReceiveOpCode)
	p_window:close(true)
end

function terminate()
	g_game.unhandleExtended(p_opcode, _onReceiveOpCode)
	e_guarder:destroy()
end

function offline()
	p_window:saveSettings()
	_deleteAll()
end

function minimize(widget)
	local parent = widget:getParent()
	local moveContainer = parent:recursiveGetChildById("moves")
	local pokeHealthBar = parent:recursiveGetChildById("creaturePanel")

	if not widget:isOn() then
		moveContainer:hide()
		pokeHealthBar:hide()
		widget:setOn(true)

		return
	end

	moveContainer:show()
	pokeHealthBar:show()
	widget:setOn(false)
end

function _organizeCache()
	table.sort(p_cachedInfos, function(a, b)
		if a.pokeName == "none" then
			return false
		elseif b.pokeName == "none" then
			return true
		end

		local aName = a.showName or a.playerName
		local bName = b.showName or b.playerName

		return aName < bName
	end)
end

function _updateWidget(playerName)
	for _, info in ipairs(p_cachedInfos) do
		if info.playerName == playerName then
			_addPokeCooldown(info)

			break
		end
	end
end

function _updateWidgets()
	for _, info in ipairs(p_cachedInfos) do
		_addPokeCooldown(info)
	end
end

function _setInMountary(widget)
	local minimizeButton = widget:getChildById("minimize")

	minimizeButton:setVisible(false)
end

function _setNonePokemon(widget, playerName, canLoop)
	local pokemonIcon = widget:getChildById("pokemonIcon")

	pokemonIcon:setVisible(false)

	local minimizeButton = widget:getChildById("minimize")

	if minimizeButton then
		minimizeButton:setVisible(false)
	end

	if canLoop and not widget:isDestroyed() then
		local parent = widget:getParent()
		local index = parent:getChildCount()

		if index <= 0 then
			index = 1
		end

		parent:moveChildToIndex(widget, index)
	end

	widget:child("playerName"):setText(playerName)
	widget:child("pokemonName"):setText(tr("No Pokémon"))
end

function _updatePlayerWidget(widget, info)
	local moveContainer = widget:getChildById("moves")

	if moveContainer then
		moveContainer:destroyChildren()
	end

	if info.pokeName == "none" then
		_setNonePokemon(widget, info.showName, info.canLoop)

		return
	end

	_organizeCache()

	if info.canLoop then
		for i, v in ipairs(p_cachedInfos) do
			if v.showName == info.showName then
				widget:getParent():moveChildToIndex(widget, i)

				break
			end
		end
	end

	local pokemonIcon = widget:getChildById("pokemonIcon")

	if info.pokemonId then
		pokemonIcon:setImageSource(gameutil.getPokeImage(info.pokemonId, info.shinyId))
	else
		pokemonIcon:setItemId(info.portrait)
	end

	pokemonIcon:setVisible(true)
	widget:child("playerName"):setText(info.showName)
	widget:child("pokemonName"):setText(info.pokeName)

	p_cooldowns[info.playerName] = {
		pokeName = pokeName,
		widget = widget
	}

	if info.isInMountary then
		_setInMountary(widget)

		return
	end

	widget:setId(info.pokemonCid)

	local creaturePanel = widget:rchild("creaturePanel")

	creaturePanel:destroyChildren()

	local groupsCooldownButton = modules.game_battle.getGroupsCooldownButton(info.pokemonCid)

	if groupsCooldownButton then
		creaturePanel:addChild(groupsCooldownButton)
	end

	_addMoves(widget, info)
end

function _addMoves(widget, info)
	local moveContainer = widget:getChildById("moves")

	for _, move in pairs(info.moves) do
		local moveItem = e_styler:createWidget("CooldownItem", moveContainer)

		moveItem:setItemId(move.activeItem)
		moveItem:setVirtual(true)
		moveItem:setTooltip(move.name)

		p_cooldowns[info.playerName][move.id] = {
			widget = moveItem,
			ticks = move.ticks or nil,
			cd = move.time
		}

		if move.ticks and move.ticks > 0 then
			_updatePokeCooldown(info.playerName, move.id, move.time, g_clock.seconds() + (move.ticks - move.time) / 1000, g_clock.seconds() + (move.ticks - 1000) / 1000)
		end
	end

	local lines = moveContainer:getLayout():getNumRows()
	local minimizeButton = widget:getChildById("minimize")

	minimizeButton:setVisible(lines >= 1)
end

function _addPokeCooldown(info)
	if not info.showName then
		return
	end

	if p_cooldowns[info.playerName] then
		local widget = p_cooldowns[info.playerName].widget

		if widget and not widget:isDestroyed() then
			_updatePlayerWidget(widget, info)

			return
		end
	end

	local cooldown = e_styler:createWidget("PlayerMovesCooldown", p_mainPanel)

	cooldown.id = info.playerName .. "cooldown"
	p_cooldowns[info.playerName] = {
		widget = cooldown
	}

	_updatePlayerWidget(cooldown, info)
end

function _addInfo(info, canLoop)
	for i = #p_cachedInfos, 1, -1 do
		local cachedInfo = p_cachedInfos[i]

		if cachedInfo and info.playerName == cachedInfo.playerName then
			table.remove(p_cachedInfos, i)

			if cachedInfo.pokemonCid then
				p_friendlyCreatures[cachedInfo.pokemonCid] = nil

				emit(g_game, "onFriendlyCreatureChange", cachedInfo.pokemonCid, false)
			end

			break
		end
	end

	info.canLoop = canLoop

	table.insert(p_cachedInfos, info)

	if info.pokemonCid then
		p_friendlyCreatures[info.pokemonCid] = true

		emit(g_game, "onFriendlyCreatureChange", info.pokemonCid, true)
	end
end

function _updatePokeCooldown(playerName, moveId, cd, timeStart, timeEnd)
	if not p_cooldowns or not p_cooldowns[playerName] then
		return
	end

	local itemInfo = p_cooldowns[playerName][moveId]

	if not itemInfo then
		return
	end

	local cooldownItem = itemInfo.widget

	if not cooldownItem then
		return
	end

	local progressRect = cooldownItem:getChildById("progressRect")

	if not progressRect then
		return
	end

	local time = g_clock.seconds()
	local percent = (time - timeStart) / (cd / 1000) * 100

	if cooldownItem.cooldownEvent then
		cooldownItem.cooldownEvent:cancel()

		cooldownItem.cooldownEvent = nil
	end

	local text = timeEnd - time

	if percent < 100 and text > 0 then
		progressRect:setPercent(percent)
		progressRect:setText(math.ceil(text))

		cooldownItem.cooldownEvent = e_guarder:scheduleEvent(function()
			_updatePokeCooldown(playerName, moveId, cd, timeStart, timeEnd)
		end, 100)
	else
		progressRect:setPercent(100)
		progressRect:setText("")
	end
end

function open(onlyOpen)
	if not p_window:isVisible() or onlyOpen then
		p_window:open()
	else
		p_window:close()
	end
end

function _onReceiveOpCode(params)
	local action = params.action

	if action == "update" then
		local playerName = params.playerName
		local moveId = params.moveId

		_updatePokeCooldown(playerName, moveId, params.cd, g_clock.seconds() + (params.ticks - params.cd) / 1000, g_clock.seconds() + params.ticks / 1000)
	elseif action == "add-group" then
		for _, pokeInfo in ipairs(params.cooldowns) do
			_addInfo(pokeInfo)
		end

		_organizeCache()
		_updateWidgets()
	elseif action == "add-player" then
		_addInfo(params.cooldowns, true)
		_organizeCache()
		_updateWidget(params.cooldowns.playerName)
	elseif action == "delete" then
		_deleteCooldown(params.playerName)
	elseif action == "delete-all" then
		_deleteAll()
	elseif action == "open" then
		open(true)
	end
end

function _deleteCooldown(playerName)
	for i = #p_cachedInfos, 1, -1 do
		local cachedInfo = p_cachedInfos[i]

		if playerName == cachedInfo.playerName then
			table.remove(p_cachedInfos, i)

			if cachedInfo.pokemonCid then
				p_friendlyCreatures[cachedInfo.pokemonCid] = nil

				emit(g_game, "onFriendlyCreatureChange", cachedInfo.pokemonCid, false)
			end

			if p_cooldowns[playerName] then
				local widget = p_cooldowns[playerName].widget

				if widget and not widget:isDestroyed() then
					widget:destroy()
				end
			end

			break
		end
	end
end

function _deleteAll()
	for info in ivalues(p_cachedInfos) do
		if info.pokemonCid then
			p_friendlyCreatures[info.pokemonCid] = nil

			emit(g_game, "onFriendlyCreatureChange", info.pokemonCid, false)
		end
	end

	p_mainPanel:destroyChildren()
	p_window:close(true)

	p_cachedInfos = {}
	p_cooldowns = {}
end

function isFriendlyCreature(id)
	return p_friendlyCreatures[id]
end

function addPokemonHealthBar(button, creatureId)
	local widget = p_mainPanel:getChildById(creatureId)

	if widget then
		local creaturePanel = widget:rchild("creaturePanel")

		creaturePanel:destroyChildren()
		creaturePanel:addChild(button)
	end
end
