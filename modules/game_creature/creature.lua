-- chunkname: @/assets/modules/game_creature/creature.klua

local _onReceiveOpCode, _resetMove, _startMove, _endMove, _endMoveTransition, _resetOpacity, _startOpacity, _endOpacity, _endOpacityTransition, _startHealthBar, _removeHealthBar, _setElements, _updateElement, _updatePokemonImage, _setPokemonName, _onChangeHealth, _getHealthColorByPercent, _scheduleRemoveBar, _updateFakeInvisible, _addAttachedEffects, _removeAttachedEffects
local moveEffects = {}
local opacityEffects = {}
local p_healthBars = {}
local p_topMenu = modules.game_topmenu.getTopMenu()
local p_rightPanel = g_gameRootPanel:rchild("gameRightPanel")
local p_pokemonPanel = modules.game_pokemon.getPokemonPanel()
local p_conditionBar = modules.game_actionbar.getConditionBar()

s_interfacePosition = InterfacePosition.TopCenter

function init()
	e_styler = g_styler:fork("creature")
	e_pokemonHealthBarPanel = e_styler:createWidget("PokemonHealthBar", g_gameRootPanel)
	e_pokemonHealthBar = e_pokemonHealthBarPanel:child("healthBar")
	e_pokemonSlotPanel = e_pokemonHealthBarPanel:child("pokemonSlot")
	e_guarder = guarder.new(e_pokemonHealthBarPanel)

	e_guarder:connect(g_game, "onGameEnd", offline)
	g_game.handleExtended(AdditionalExtendedIds.Creature, _onReceiveOpCode)

	if not g_app.isMobile() then
		modules.menu_options.registerOptions(tr("General"), tr("Interface"), e_settings)
	end

	if s_interfacePosition ~= InterfacePosition.TopCenter then
		changeHealthBarPosition()
	end

	e_guarder:connect(g_game, "onLegacyInterfaceChange", updateLegacyStatus)
	e_guarder:connect(g_game, "onChangePokemonInterfacePosition", function()
		changeHealthBarPosition()
	end)
	e_guarder:connect(Creature, "onAppear", onAppear)
end

function terminate()
	for _, creatureEffects in pairs(moveEffects) do
		for _, transationEffect in pairs(creatureEffects) do
			transationEffect:cancel()
		end
	end

	p_healthBars = {}
	moveEffects = {}

	e_guarder:destroy()
	g_game.unhandleExtended(AdditionalExtendedIds.Creature, _onReceiveOpCode)

	if not g_app.isMobile() then
		modules.menu_options.unregisterOptions(tr("General"), tr("Interface"), e_settings)
	end
end

function offline()
	clearHealthBars()
end

function _onReceiveOpCode(params)
	local creatureId = params.creatureId
	local creature = g_map.getCreatureById(creatureId)
	local action = params.action

	if action == "move" then
		local config = params.config

		_startMove(creatureId, config)
	elseif action == "opacity" then
		local config = params.config

		_startOpacity(creatureId, config)
	elseif action == "resetOpacity" then
		_endOpacity(creatureId, nil, true)
	elseif action == "healthBar" then
		local config = params.config

		_startHealthBar(creatureId, config)
	elseif action == "removeHealthBar" then
		_removeHealthBar(creatureId)
	elseif action == "fakeInvisible" then
		_updateFakeInvisible(creatureId, params.canSee)
	elseif action == "addAttachedEffect" then
		local effects = params.effects or {
			params.effect
		}

		_addAttachedEffects(creature, effects)
	elseif action == "removeAttachedEffect" then
		local masks = params.masks or {
			params.mask
		}

		_removeAttachedEffects(creature, masks)
	else
		print("Not found action with name: " .. action)
	end
end

function _resetMove(creatureId)
	moveEffects[creatureId] = nil

	local creature = g_map.getCreatureById(creatureId)

	if not creature then
		return
	end

	creature:setJumpOffset(0, 0)
	creature:setJumpSink(true)
end

function cancelMove(creatureId)
	local creatureEffects = moveEffects[creatureId]

	if not creatureEffects then
		return
	end

	for _, transationEffect in pairs(creatureEffects) do
		transationEffect:cancel()
	end

	_resetMove(creatureId)
end

function _startMove(creatureId, params)
	local creature = g_map.getCreatureById(creatureId)

	if not creature then
		lWarning("Not found creature with id to move: " .. creatureId)

		return
	end

	local creatureEffects = moveEffects[creatureId]

	if creatureEffects then
		for _, transationEffect in pairs(creatureEffects) do
			transationEffect:cancel()
		end
	else
		creature:jump(0, 0)
	end

	moveEffects[creatureId] = {}

	local function backCallback()
		_endMove(creatureId, params)
	end

	local sink = params.sink

	if sink ~= nil then
		creature:setJumpSink(sink)
	end

	local startDuration = params.startDuration

	if not startDuration then
		local x = params.x or 0
		local y = params.y or 0

		creature:setJumpOffset(x, y)
		backCallback()

		return
	end

	local x = params.x

	if x then
		local xEquation = EaseEquation.Linear
		local xFunction = EaseFunction.In
		local xStartEquation = params.xStartEquation
		local xStartFunction = params.xStartFunction

		if xStartEquation then
			xEquation = EaseEquation[xStartEquation:ucwords()]
		end

		if xStartFunction then
			xFunction = EaseFunction[xStartFunction:ucwords()]
		end

		local transitionEffect = TransitionEffectFloat.spawn(creature, function(_, value)
			local jumpOffset = creature:getJumpOffset()

			creature:setJumpOffset(value, jumpOffset.y)
		end, 0, x, startDuration / 1000, xEquation, xFunction)

		transitionEffect:getFirstTransitionEffect():setFinishedCallback(backCallback)

		moveEffects[creatureId].startX = transitionEffect
	end

	local y = params.y

	if y then
		local yEquation = EaseEquation.Linear
		local yFunction = EaseFunction.In
		local yStartEquation = params.yStartEquation
		local yStartFunction = params.yStartFunction

		if yStartEquation then
			yEquation = EaseEquation[yStartEquation:ucwords()]
		end

		if yStartFunction then
			yFunction = EaseFunction[yStartFunction:ucwords()]
		end

		local transitionEffect = TransitionEffectFloat.spawn(creature, function(_, value)
			local jumpOffset = creature:getJumpOffset()

			creature:setJumpOffset(jumpOffset.x, value)
		end, 0, y, startDuration / 1000, yEquation, yFunction)

		transitionEffect:getFirstTransitionEffect():setFinishedCallback(backCallback)

		moveEffects[creatureId].startY = transitionEffect
	end
end

function _endMove(creatureId, params)
	local creature = g_map.getCreatureById(creatureId)

	if not creature then
		return
	end

	local keepOnTop = params.keepOnTop

	if keepOnTop then
		return
	end

	if moveEffects[creatureId] then
		local startXEffect = moveEffects[creatureId].startX
		local startYEffect = moveEffects[creatureId].startY

		if startXEffect and not startXEffect:getFirstTransitionEffect():isFinished() then
			return
		elseif startYEffect and not startYEffect:getFirstTransitionEffect():isFinished() then
			return
		end
	end

	local intervalBeforeEnd = params.intervalBeforeEnd

	if not intervalBeforeEnd then
		_endMoveTransition(creatureId, params)

		return
	end

	e_guarder:scheduleEvent(function()
		_endMoveTransition(creatureId, params)
	end, intervalBeforeEnd)
end

function _endMoveTransition(creatureId, params)
	local creature = g_map.getCreatureById(creatureId)

	if not creature then
		return
	end

	local function resetCallback()
		if moveEffects[creatureId] then
			local endXEffect = moveEffects[creatureId].endX
			local endYEffect = moveEffects[creatureId].endY

			if endXEffect and not endXEffect:getFirstTransitionEffect():isFinished() then
				return
			elseif endYEffect and not endYEffect:getFirstTransitionEffect():isFinished() then
				return
			end
		end

		_resetMove(creatureId)
	end

	local endDuration = params.endDuration

	if not endDuration then
		resetCallback()

		return
	end

	if not moveEffects[creatureId] then
		moveEffects[creatureId] = {}
	end

	local currentOffset = creature:getJumpOffset()
	local x = params.x

	if x then
		local xEquation = EaseEquation.Linear
		local xFunction = EaseFunction.Out
		local xEndEquation = params.xEndEquation
		local xEndFunction = params.xEndFunction

		if xEndEquation then
			xEquation = EaseEquation[xEndEquation:ucwords()]
		end

		if xEndFunction then
			xFunction = EaseFunction[xEndFunction:ucwords()]
		end

		local transitionEffect = TransitionEffectFloat.spawn(creature, function(_, value)
			local jumpOffset = creature:getJumpOffset()

			creature:setJumpOffset(value, jumpOffset.y)
		end, currentOffset.x, 0, endDuration / 1000, xEquation, xFunction)

		transitionEffect:getFirstTransitionEffect():setFinishedCallback(resetCallback)

		moveEffects[creatureId].endX = transitionEffect
	end

	local y = params.y

	if y then
		local yEquation = EaseEquation.Linear
		local yFunction = EaseFunction.Out
		local yEndEquation = params.yEndEquation
		local yEndFunction = params.yEndFunction

		if yEndEquation then
			yEquation = EaseEquation[yEndEquation:ucwords()]
		end

		if yEndFunction then
			yFunction = EaseFunction[yEndFunction:ucwords()]
		end

		local transitionEffect = TransitionEffectFloat.spawn(creature, function(_, value)
			local jumpOffset = creature:getJumpOffset()

			creature:setJumpOffset(jumpOffset.x, value)
		end, currentOffset.y, 0, endDuration / 1000, yEquation, yFunction)

		transitionEffect:getFirstTransitionEffect():setFinishedCallback(resetCallback)

		moveEffects[creatureId].endY = transitionEffect
	end
end

function _resetOpacity(creatureId)
	local opacityEffect = opacityEffects[creatureId]
	local initialOpacity = opacityEffect and opacityEffect.initialOpacity or 255

	opacityEffects[creatureId] = nil

	local creature = g_map.getCreatureById(creatureId)

	if not creature then
		return
	end

	local outfitColor = creature:getOutfitColor()

	outfitColor.a = initialOpacity

	creature:setOutfitColor(outfitColor)
end

function _startOpacity(creatureId, params)
	local creature = g_map.getCreatureById(creatureId)

	if not creature then
		lWarning("Not found creature with id to fade: " .. creatureId)

		return
	end

	local creatureEffects = opacityEffects[creatureId]

	if creatureEffects then
		return
	end

	opacityEffects[creatureId] = {}

	local currentOutfitColor = creature:getOutfitColor()

	opacityEffects[creatureId].initialOpacity = currentOutfitColor.a

	local function backCallback()
		_endOpacity(creatureId, params)
	end

	local startDuration = params.startDuration

	if not startDuration then
		local startOpacity = params.startOpacity or 255

		currentOutfitColor.a = startOpacity

		creature:setOutfitColor(currentOutfitColor)
		backCallback()

		return
	end

	local opacity = params.opacity

	if opacity then
		local equation = EaseEquation.Linear
		local startEquation = params.startEquation

		if startEquation then
			equation = EaseEquation[startEquation:ucwords()]
		end

		local transitionEffect = TransitionEffectFloat.spawn(creature, function(_, value)
			local outfitColor = creature:getOutfitColor()

			outfitColor.a = value

			creature:setOutfitColor(outfitColor)
		end, currentOutfitColor.a, opacity, startDuration / 1000, equation, EaseFunction.In)

		transitionEffect:getFirstTransitionEffect():setFinishedCallback(backCallback)

		opacityEffects[creatureId].start = transitionEffect
	end
end

function _endOpacity(creatureId, params, forceEnd)
	local creature = g_map.getCreatureById(creatureId)

	if not creature then
		return
	end

	local keep = params and params.keep

	if keep and not forceEnd then
		return
	end

	if opacityEffects[creatureId] then
		local startEffect = opacityEffects[creatureId].start

		if startEffect and not startEffect:getFirstTransitionEffect():isFinished() then
			return
		end
	end

	local intervalBeforeEnd = params and params.intervalBeforeEnd

	if not intervalBeforeEnd then
		_endOpacityTransition(creatureId, params)

		return
	end

	e_guarder:scheduleEvent(function()
		_endOpacityTransition(creatureId, params)
	end, intervalBeforeEnd)
end

function _endOpacityTransition(creatureId, params)
	local creature = g_map.getCreatureById(creatureId)

	if not creature then
		return
	end

	local function resetCallback()
		if opacityEffects[creatureId] then
			local endEffect = opacityEffects[creatureId].finish

			if endEffect and not endEffect:getFirstTransitionEffect():isFinished() then
				return
			end
		end

		_resetOpacity(creatureId)
	end

	local endDuration = params and params.endDuration

	if not endDuration then
		resetCallback()

		return
	end

	if not opacityEffects[creatureId] then
		opacityEffects[creatureId] = {}
	end

	local currentOutfitColor = creature:getOutfitColor()
	local opacity = params and params.opacity

	if opacity then
		local equation = EaseEquation.Linear
		local endEquation = params and params.endEquation

		if endEquation then
			equation = EaseEquation[endEquation:ucwords()]
		end

		local startOpacity = opacityEffects[creatureId].initialOpacity or 255
		local transitionEffect = TransitionEffectFloat.spawn(creature, function(_, value)
			local outfitColor = creature:getOutfitColor()

			outfitColor.a = value

			creature:setOutfitColor(outfitColor)
		end, currentOutfitColor.a, startOpacity, endDuration / 1000, equation, EaseFunction.Out)

		transitionEffect:getFirstTransitionEffect():setFinishedCallback(resetCallback)

		opacityEffects[creatureId].finish = transitionEffect
	end
end

function _startHealthBar(creatureId, params)
	if _isHealthBarDisabled() then
		return
	end

	if p_healthBars[creatureId] then
		_onChangeHealth(creatureId, params.currentHealth)

		return
	end

	p_healthBars[creatureId] = true

	_setElements(params.firstElement, params.secondElement)
	_updatePokemonImage(params, params.image)
	_setPokemonName(params.name:ucnonspaces())
	_onChangeHealth(creatureId, params.currentHealth)
	_scheduleRemoveBar(creatureId)
	e_pokemonHealthBarPanel:show()
end

function _setElements(firstElement, secondElement)
	local firstElementWidget = e_pokemonSlotPanel:child("firstElement")
	local secondElementWidget = e_pokemonSlotPanel:child("secondElement")
	local hasTwoElements = _updateElement(firstElementWidget, firstElement)

	hasTwoElements = _updateElement(secondElementWidget, secondElement) and hasTwoElements

	firstElementWidget:setChecked(hasTwoElements)
	secondElementWidget:setChecked(hasTwoElements)

	local backgroundColor = firstElement and BackgroundColorByElement[firstElement] or secondElement and BackgroundColorByElement[secondElement]
	local bgColor = backgroundColor or "alpha"

	e_pokemonSlotPanel:child("elementCircle"):setImageColor(bgColor)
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

function _updatePokemonImage(info, customImage)
	local path, imageName

	if customImage then
		imageName = customImage
		path = "/assets/images/portrait_images/" .. customImage
	else
		path, isRare, imageName = gameutil.getPokeImage(info.pokedexId, info.shinyId)
	end

	local pImage = e_pokemonSlotPanel:child("pokeImage")

	pImage:setChanged(customImage ~= nil)
	pImage:setImageSource(path)
end

function _setPokemonName(name)
	e_pokemonHealthBarPanel:child("pokemonName"):setText(name)
end

function _onChangeHealth(identifier, newHealth)
	local healthBarConfig = p_healthBars[identifier]

	if not healthBarConfig then
		return
	end

	newHealth = math.clamp(newHealth, 1, 100)

	e_pokemonHealthBarPanel:show()

	local healthBar = e_pokemonHealthBar

	healthBar:applyTransition("percent", newHealth, "100ms cubic")

	local healthColor = _getHealthColorByPercent(newHealth)
	local barOverlay = healthBar:child("overlay")

	if not barOverlay.transitionColor or barOverlay.transitionColor ~= healthColor then
		barOverlay:applyTransition("image-color", healthColor, "100ms cubic")

		barOverlay.transitionColor = healthColor
	end

	local healthPercentLabel = e_pokemonHealthBarPanel:child("healthPercentLabel")

	if not healthPercentLabel.transitionColor or healthPercentLabel.transitionColor ~= healthColor then
		healthPercentLabel:applyTransition("color", healthColor, "100ms cubic")

		healthPercentLabel.transitionColor = healthColor
	end

	healthPercentLabel:setText(string.format("%2d%%", newHealth))
	_scheduleRemoveBar(identifier, newHealth < 1 and RemoveBarDelays.CreatureDied)
end

function _getHealthColorByPercent(percent)
	for _, healthStage in ipairs(HealthColorByPercent) do
		if not healthStage.percent or percent > healthStage.percent then
			return healthStage.color
		end
	end
end

function _scheduleRemoveBar(identifier, delay)
	e_guarder:rescheduleEvent("removeBar" .. identifier, function()
		_removeHealthBar(identifier)
	end, delay or RemoveBarDelays.Default)
end

function _removeHealthBar(identifier)
	e_guarder:release("removeBar" .. identifier)
	e_pokemonHealthBarPanel:hide()

	p_healthBars[identifier] = nil
end

function clearHealthBars()
	for identifier in pairs(p_healthBars) do
		_removeHealthBar(identifier)
	end
end

function changeHealthBarPosition(healthBarPosition)
	healthBarPosition = healthBarPosition or s_interfacePosition

	if healthBarPosition == InterfacePosition.Hide then
		_disableHealthBar()

		return
	end

	local newAnchors = InterfaceAnchors[healthBarPosition]
	local newMargins = InterfaceMargins[healthBarPosition]
	local identifier = _getIdentifier(healthBarPosition)

	if newAnchors then
		_adjustAnchors(newAnchors, identifier)
		_adjustMargin(newMargins)

		s_interfacePosition = healthBarPosition
	end
end

function _adjustAnchors(newAnchors, identifier)
	e_pokemonHealthBarPanel:breakAnchors()

	local legacy = modules.menu_game.isLegacyInterface() and "legacy"

	for healthBarAnchor, config in pairs(newAnchors) do
		local anchorConfig = identifier and config[identifier] or legacy and config.legacy or config.default

		e_pokemonHealthBarPanel:addAnchor(anchorConfig.healthBarAnchor or healthBarAnchor, anchorConfig.widget, anchorConfig.anchorsIn)
	end
end

function _adjustMargin(newMargins)
	newMargins = newMargins or {}

	e_pokemonHealthBarPanel:setMarginTop(newMargins.marginTop or 0)
	e_pokemonHealthBarPanel:setMarginRight(newMargins.marginRight or 0)
	e_pokemonHealthBarPanel:setMarginBottom(newMargins.marginBottom or 0)
	e_pokemonHealthBarPanel:setMarginLeft(newMargins.marginLeft or 0)
end

function _getIdentifier(healthBarPosition)
	local pokemonPanelPosition = modules.game_pokemon.getInterfacePositionText()
	local mustUpdateOnHealthBarPos = PokemonPanelConst[pokemonPanelPosition]

	if mustUpdateOnHealthBarPos and healthBarPosition == mustUpdateOnHealthBarPos then
		return "pokemonPanel"
	end

	local questlogWindow = modules.game_questlog.getQuestlogTrackerPanel()

	if questlogWindow and questlogWindow:isVisible() and healthBarPosition == InterfacePosition.TopRight then
		return "questlog"
	end
end

function _disableHealthBar()
	s_interfacePosition = InterfacePosition.Hide

	if e_pokemonHealthBarPanel:isVisible() then
		e_pokemonHealthBarPanel:hide()
	end
end

function _isHealthBarDisabled()
	return s_interfacePosition == InterfacePosition.Hide
end

function updateLegacyStatus(legacy)
	changeHealthBarPosition()
end

function _updateFakeInvisible(creatureId, canSee)
	local creature = g_map.getCreatureById(creatureId)

	if not creature then
		lWarning("Not found creature with id to update fake invisible: " .. creatureId)

		return
	end

	creature:setFakeInvisible(not canSee)
end

function onAppear(creature)
	if creature:isFakeInvisible() then
		creature:refreshFakeInvisibleOutfit()
	end
end

function _addAttachedEffects(creature, effects)
	if not creature or not creature:getPosition() then
		return
	end

	for effect in ivalues(effects) do
		creature:removeAttachedEffect(effect.mask)
		creature:addAttachedEffect(effect.effectId + 1, effect.offset.x, effect.offset.y, effect.loop, effect.mask, nil, nil, nil, nil, nil, nil, effect.ignoreCreatureOpacity)
	end
end

function _removeAttachedEffects(creature, masks)
	if not creature then
		return
	end

	for mask in ivalues(masks) do
		creature:removeAttachedEffect(mask)
	end
end

function addChain(config)
	local creatureId = config.creatureId
	local creature

	if creatureId then
		creature = g_map.getCreatureById(creatureId)

		if not creature then
			return
		end
	end

	local targetId = config.creatureTargetId
	local target

	if targetId then
		target = g_map.getCreatureById(targetId)

		if not target then
			return
		end
	end

	local uid = config.uid
	local chain = g_map.getChainByUID(uid)
	local created

	if not chain then
		chain = Chain.create()

		chain:setUID(uid)

		local reference = config.reference

		if reference then
			chain:setReference(reference)
		end

		local duration = config.duration

		chain:setDuration(duration)

		local delay = config.delay

		if delay then
			chain:setDelay(delay)
		end

		local startDuration = config.startDuration

		if startDuration then
			chain:setStartDuration(startDuration)
		end

		local endDuration = config.endDuration

		if endDuration then
			chain:setEndDuration(endDuration)
		end

		created = true
	end

	local effects = config.effects

	chain:setEffects(effects[1], effects[2], effects[3])

	if creature then
		chain:setFromCreature(creature)
	end

	if target then
		chain:setToCreature(target)
	end

	local fromPosition = config.fromPosition

	if fromPosition then
		chain:setFromPosition(fromPosition)
	end

	local toPosition = config.toPosition

	if toPosition then
		chain:setToPosition(toPosition)
	end

	local fromDisplacement = config.fromDisplacement

	if fromDisplacement then
		chain:setFromDisplacement(fromDisplacement)
	end

	local toDisplacement = config.toDisplacement

	if toDisplacement then
		chain:setToDisplacement(toDisplacement)
	end

	local hitEndId = config.hitEndId

	if hitEndId then
		chain:setHitEndId(hitEndId)
	end

	local staticPosition = config.staticPosition

	if staticPosition then
		chain:setStaticPosition(staticPosition)
	end

	local breakable = config.breakable
	local maxRange = config.maxRange

	if maxRange and maxRange > 0 and not breakable then
		chain:setMaxRange(maxRange)
	end

	if created then
		g_map.addChain(chain)
	end

	local endBreak = config.endBreak

	if endBreak then
		local breakParams = {
			staticPosition = true,
			id = config.reference,
			uid = string.format("%s:break", uid),
			creatureId = creatureId,
			creatureTargetId = targetId,
			fromPosition = fromPosition,
			toPosition = toPosition,
			fromDisplacement = fromDisplacement,
			toDisplacement = toDisplacement,
			duration = endBreak.duration,
			delay = config.duration,
			effects = endBreak.effects
		}

		addChain(breakParams)
	end
end

function breakChainsByUID(uid)
	g_map.breakChainsByUID(uid)
	g_map.breakChainsByUID(string.format("%s:break", uid))
end
