-- chunkname: @/assets/modules/game_tg/reset.klua

local _setupClanInfos, _confirmClan, p_rightPanel, p_leftImage, p_rightImage, p_clanName, p_clanElements, p_description, p_pokemonPanel, p_featuredLabel
local p_hasTransitionRunning = false
local p_currentClan

function initResets()
	local panel = e_resetClanWindow:rchild("leftPanel")

	for config in ivalues(ClansConfig) do
		local widget = e_styler:createWidget("ClanWidget", panel)

		widget:setImageSource(gameutil.getClanImage(config.name))
		widget:setTooltip(config.name:ucnonspaces())

		widget.config = config
	end

	p_rightPanel = e_resetClanWindow:rchild("rightPanel")
	p_leftImage = e_resetClanWindow:rchild("leftImage")
	p_rightImage = e_resetClanWindow:rchild("rightImage")
	p_clanName = e_resetClanWindow:rchild("clanName")
	p_clanElements = e_resetClanWindow:rchild("clanElements")
	p_description = e_resetClanWindow:rchild("description")
	p_pokemonPanel = e_resetClanWindow:rchild("featuredPanel")
	p_featuredLabel = e_resetClanWindow:rchild("featuredLabel")
end

local p_hasInfiniteResets = false

function onResetVisibilityChange(visible)
	if visible then
		getResetsInfo()
	end
end

function cleanResetVariables()
	p_currentClan = nil
end

function hasInfiniteResets()
	return p_hasInfiniteResets
end

function setupResetsInfo(hasInfiniteResets, resetsAmount, clan)
	p_hasInfiniteResets = hasInfiniteResets

	e_remainingResets:setText(hasInfiniteResets and tr("Unlimited") or resetsAmount)
	e_currentClan:setImageSource(gameutil.getClanImage(clan))

	if not p_currentClan then
		changeClan(ClansConfig[1], true)
	else
		changeClan(ClansConfigMap[p_currentClan], true)
	end
end

function resetClan()
	if e_resetButton:isDisabled() then
		return
	end

	local message = tr("Are you sure you want to reset to %s?", p_currentClan:capitalize())
	local e_msgBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", message, function()
		_confirmClan()
	end)

	e_msgBox:setDestroyOnLoseFocus(true)
end

function _confirmClan()
	g_game.sendExtended(e_opcode, "reset", p_currentClan)
end

function changeClan(config, ignoreTransitions, forceChange)
	if p_hasTransitionRunning or config.name == p_currentClan and not forceChange then
		p_currentClan = config.name

		return
	elseif ignoreTransitions then
		_setupClanInfos(config)

		p_currentClan = config.name

		return
	end

	p_currentClan = config.name
	p_hasTransitionRunning = true

	local leftImageTransition = p_leftImage:applyTransition("margin-right", "200sp", "500ms cubic")

	p_rightImage:applyTransition("margin-left", "200sp", "500ms cubic")
	p_leftImage:applyTransition("opacity", "1e-12", "400ms cubic")
	p_rightImage:applyTransition("opacity", "1e-12", "400ms cubic")
	p_rightPanel:change()
	leftImageTransition:setFinishedCallback(function()
		_setupClanInfos(ClansConfigMap[p_currentClan])
	end)
end

function _setupClanInfos(config)
	p_clanName:setText(config.name:ucnonspaces())
	p_clanElements:destroyChildren()

	for element in ivalues(config.elements) do
		local widget = e_styler:createWidget("ClanElement", p_clanElements)

		gameutil.updateMoveElement(widget, element)
	end

	p_description:setText(config.description)
	p_leftImage:setImageSource(config.sideImages[1])
	p_rightImage:setImageSource(config.sideImages[2])

	for i, child in ipairs(p_pokemonPanel:getChildren()) do
		local pokemon = config.pokemons[i]

		if pokemon then
			child:rchild("pokeImage"):setImageSource(gameutil.getPokeImage(pokemon.pokedexId, pokemon.shinyId))
		end
	end

	local leftImageTransition = p_leftImage:applyTransition("margin-right", "0", "500ms cubic")

	p_rightImage:applyTransition("margin-left", "0", "500ms cubic")
	p_leftImage:applyTransition("opacity", "1", "400ms cubic")
	p_rightImage:applyTransition("opacity", "1", "400ms cubic")
	p_rightPanel:unchange()
	leftImageTransition:setFinishedCallback(function()
		p_hasTransitionRunning = false

		if p_currentClan ~= config.name then
			changeClan(ClansConfigMap[p_currentClan], nil, true)
		end
	end)
end
