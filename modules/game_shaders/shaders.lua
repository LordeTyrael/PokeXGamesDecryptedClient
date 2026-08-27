-- chunkname: @/assets/modules/game_shaders/shaders.klua

local p_oldInterval = 0
local p_shaderEvent
local p_shaderReset = false
local p_showShader = true
local p_optionsRegistered = false

function init()
	e_styler = g_rootStyler:fork("shaders")
	e_shadersPanel = e_styler:createWidget("ShadersPanel", g_gameMapPanel)
	e_particlesPanel = e_styler:createWidget("ShaderParticles", g_gameMapPanel)
	e_imagesPanel = e_styler:createWidget("ShaderImages", g_gameMapPanel)

	e_shadersPanel:hide()

	e_guarder = guarder.new(e_shadersPanel, e_particlesPanel, e_imagesPanel)

	if not g_painter.canUseShaders() then
		return
	end

	local mapComboBox = e_shadersPanel:getChildById("mapComboBox")

	for _i, opts in pairs(MAP_SHADERS) do
		mapComboBox:addOption(opts.name, opts)
	end

	local creatureComboBox = e_shadersPanel:getChildById("creatureComboBox")

	creatureComboBox:addOption("default")

	for _i, opts in ipairs(OUTFIT_SHADERS) do
		creatureComboBox:addOption(opts.name, opts)
	end

	e_guarder:connect(mapComboBox, "onOptionChange", function(combobox, option, frag)
		setMapShader(option)
	end)
	e_guarder:connect(creatureComboBox, "onOptionChange", function(combobox, option, shader)
		local creature = g_localPlayer

		if creature then
			applyCreatureShader(creature, shader)
		end
	end)
	e_guarder:connect(g_game, "onMapShader", _onMapShader)
	e_guarder:connect(g_game, "onGameStart", online)
	e_guarder:connect(g_game, "onGameEnd", offline)
	g_game.registerCreatureExtendedState(CreatureExtendedStates.Shader, _onChangeCreatureShader, _onRemoveCreatureShader)

	if g_game.isOnline() then
		online()
	end

	modules.menu_options.registerOptions(tr("Rendering"), tr("Graphics"), e_settings)

	p_optionsRegistered = true
end

function terminate()
	e_guarder:destroy()
	offline()

	if p_optionsRegistered then
		modules.menu_options.unregisterOptions(tr("Rendering"), tr("Graphics"), e_settings)
	end

	g_game.unregisterCreatureExtendedState(CreatureExtendedStates.Shader)
end

function online()
	return
end

function offline()
	resetMapShader()
end

function onWatchStart()
	g_gameWatchMapPanel:addChild(e_particlesPanel)
	g_gameWatchMapPanel:addChild(e_imagesPanel)
end

function onWatchEnd()
	resetMapShader()
	g_gameMapPanel:addChild(e_particlesPanel)
	g_gameMapPanel:addChild(e_imagesPanel)
end

function toggle()
	e_shadersPanel:setVisible(not e_shadersPanel:isVisible())
end

function setMapShader(name, reset)
	if not p_shaderReset and e_currentShader == name then
		return
	end

	if g_game.isWatching() then
		return
	end

	if reset then
		p_shaderReset = true
	else
		e_currentShader = name
		p_shaderReset = false
	end

	if not e_shadersEnabled or not p_showShader then
		return
	end

	e_particlesPanel:removeEffects()
	e_particlesPanel:hide()

	if p_shaderEvent then
		p_shaderEvent:cancel()

		p_shaderEvent = nil
	end

	local shader, shaderConf
	local transitionInterval = 0.75

	if name then
		shaderConf = table.findbyfield(MAP_SHADERS, "name", name)

		if shaderConf then
			shader = g_programs.getFragmentProgram(shaderConf.frag)

			if shaderConf.transitionInterval then
				transitionInterval = shaderConf.transitionInterval
			end

			if shaderConf.event then
				p_shaderEvent = shaderConf.event()
			end

			if shaderConf.particles then
				e_particlesPanel:addEffect(shaderConf.particles)
				e_particlesPanel:show()
			end

			if shader and not shader.loaded then
				if shaderConf.tex1 then
					shader:addMultiTexture("/assets/images/shaders/" .. shaderConf.tex1)
				end

				if shaderConf.tex2 then
					shader:addMultiTexture("/assets/images/shaders/" .. shaderConf.tex2)
				end

				shader.loaded = true
			end
		end
	end

	g_game.getMapPanel():setMapShader(shader, p_oldInterval, transitionInterval)

	p_oldInterval = transitionInterval
end

function nextMapShader()
	local nextshader = getMapShader() + 1

	if nextshader > #MAP_SHADERS then
		nextshader = 1
	end

	local shader = MAP_SHADERS[nextshader].name

	modules.game_textmessage.displayTitle(shader)
	setMapShader(shader)
end

function previousMapShader()
	local prevshader = getMapShader() - 1

	if prevshader < 1 then
		prevshader = #MAP_SHADERS
	end

	local shader = MAP_SHADERS[prevshader].name

	modules.game_textmessage.displayTitle(shader)
	setMapShader(shader)
end

function getMapShader()
	local shader = table.findbyfield(MAP_SHADERS, "name", e_currentShader)

	return table.find(MAP_SHADERS, shader) or 1
end

function resetMapShader()
	setMapShader(nil, true)
end

function _onMapShader(params)
	if params.name then
		setMapShader(params.name)
	else
		setMapShader(nil)
	end
end

function _setShowShader(show)
	if show then
		p_showShader = true

		setMapShader(e_currentShader, true)
	else
		resetMapShader()

		p_showShader = false
	end
end

function applyCreatureShader(creature, shader)
	local pause = false

	if not shader then
		creature:setOutfitShader(nil)
	else
		pause = shader.pause

		if shader.frag then
			local frag = g_programs.getFragmentProgram(shader.frag)

			if shader.size then
				frag:setSize(shader.size)
			end

			creature:setOutfitShader(frag)
		else
			creature:setOutfitShader(nil)
		end
	end

	if pause then
		creature:pauseAnimation()
	else
		creature:unpauseAnimation()
	end
end

function _onChangeCreatureShader(creature, params)
	local name = params.name
	local shader = table.findbyfield(OUTFIT_SHADERS, "name", name)

	if not shader then
		creature:setOutfitShader(nil)
	elseif shader.frag then
		local frag = g_programs.getFragmentProgram(shader.frag)

		if shader.size then
			frag:setSize(shader.size)
		end

		creature:setOutfitShader(frag)
	else
		creature:setOutfitShader(nil)
	end
end

function _onRemoveCreatureShader(creature)
	creature:setOutfitShader(nil)
end

g_game.showShader = _setShowShader
