-- chunkname: @/assets/modules/gamelib/states.klua

CreatureExtendedStates = {
	CustomNameColor = 5,
	ParticleAura = 4,
	AddonOverlays = 3,
	PokemonColor = 2,
	FloatingIcon = 1,
	DelayBar = 14,
	Chain = 13,
	GhostOpacity = 12,
	LockAnimation = 11,
	Shader = 10,
	SubName = 9,
	WalkAnimation = 8,
	BannerOwner = 7
}
FloatingIconStyles = {
	miniball = {
		path = "/assets/images/floating_icons/miniball",
		rect = {
			height = 11,
			width = 10,
			y = 0,
			x = 1
		},
		emptyRect = {
			height = 11,
			width = 10,
			y = 11,
			x = 1
		},
		activeRect = {
			height = 11,
			width = 10,
			y = 22,
			x = 1
		}
	},
	stockpile = {
		path = "/assets/images/floating_icons/stockpile",
		rect = {
			height = 16,
			width = 16,
			y = 0,
			x = 0
		},
		emptyRect = {
			height = 0,
			width = 0,
			y = 0,
			x = 0
		},
		activeRect = {
			height = 0,
			width = 0,
			y = 0,
			x = 0
		}
	},
	kunai = {
		path = "/assets/images/floating_icons/kunai",
		rect = {
			height = 15,
			width = 9,
			y = 0,
			x = 0
		},
		emptyRect = {
			height = 0,
			width = 0,
			y = 0,
			x = 0
		},
		activeRect = {
			height = 0,
			width = 0,
			y = 0,
			x = 0
		}
	}
}

local p_creatureExtendedStates = {}
local p_creaturesStates = {}
local _onDisappear, _onChangeFloatingIcon, _onChangePokemonColor, _onChangeAddonOverlay, _onChangeParticleAura, _onChangeCustomNameColor, _onChangeBannerOwner, _onChangeSubName, _onChangeWalkAnimation, _onChangeLockAnimation, _onChangeGhostOpacity, _onChangeCreatureChain, _onChangeDelayBar, _onRemoveFloatingIcon, _onRemovePokemonColor, _onRemoveAddonOverlay, _onRemoveParticleAura, _onRemoveCustomNameColor, _onRemoveBannerOwner, _onRemoveSubName, _onRemoveWalkAnimation, _onRemoveLockAnimation, _onRemoveGhostOpacity, _onRemoveCreatureChain, _onRemoveDelayBar
local p_defaultSubNameColor = "#cecedf"
local particleEffectByName = {
	["heart2-effect"] = "heart-effect",
	["nova3-effect"] = "nova-effect",
	["nova2-effect"] = "nova-effect",
	["premier-effect"] = "aura-effect"
}

local function parseCreatureExtendedState(protocol, opcode, buffer)
	local msg = InputMessage.create()

	msg:setBuffer(buffer)

	local action = msg:getString()
	local cid = msg:getU32()
	local creature = g_map.getCreatureById(cid)

	if not creature then
		return
	end

	local codeId = msg:getU16()
	local state = p_creatureExtendedStates[codeId]

	if not state then
		return
	end

	local creatureStates = p_creaturesStates[cid] or {}
	local needParams = msg:getU8() == 1
	local event

	if action == "update-state" then
		event = state.updateFunction
		creatureStates[codeId] = true
	elseif action == "remove-state" then
		event = state.removeFunction
		creatureStates[codeId] = nil
	else
		lError("parseCreatureExtendedState: invalid action " .. action)

		return
	end

	local params

	if needParams then
		params = msg:getData()
	end

	p_creaturesStates[cid] = creatureStates

	event(creature, params)
end

function initStates()
	ProtocolGame.registerExtendedOpcode(AdditionalExtendedIds.CreatureExtendedState, parseCreatureExtendedState)
	g_game.registerCreatureExtendedState(CreatureExtendedStates.FloatingIcon, _onChangeFloatingIcon, _onRemoveFloatingIcon)
	g_game.registerCreatureExtendedState(CreatureExtendedStates.PokemonColor, _onChangePokemonColor, _onRemovePokemonColor)
	g_game.registerCreatureExtendedState(CreatureExtendedStates.AddonOverlays, _onChangeAddonOverlay, _onRemoveAddonOverlay)
	g_game.registerCreatureExtendedState(CreatureExtendedStates.ParticleAura, _onChangeParticleAura, _onRemoveParticleAura)
	g_game.registerCreatureExtendedState(CreatureExtendedStates.CustomNameColor, _onChangeCustomNameColor, _onRemoveCustomNameColor)
	g_game.registerCreatureExtendedState(CreatureExtendedStates.BannerOwner, _onChangeBannerOwner, _onRemoveBannerOwner)
	g_game.registerCreatureExtendedState(CreatureExtendedStates.SubName, _onChangeSubName, _onRemoveSubName)
	g_game.registerCreatureExtendedState(CreatureExtendedStates.WalkAnimation, _onChangeWalkAnimation, _onRemoveWalkAnimation)
	g_game.registerCreatureExtendedState(CreatureExtendedStates.LockAnimation, _onChangeLockAnimation, _onRemoveLockAnimation)
	g_game.registerCreatureExtendedState(CreatureExtendedStates.GhostOpacity, _onChangeGhostOpacity, _onRemoveGhostOpacity)
	g_game.registerCreatureExtendedState(CreatureExtendedStates.Chain, _onChangeCreatureChain, _onRemoveCreatureChain)
	g_game.registerCreatureExtendedState(CreatureExtendedStates.DelayBar, _onChangeDelayBar, _onRemoveDelayBar)
	connect(Creature, "onDisappear", _onDisappear)
end

function terminateStates()
	ProtocolGame.unregisterExtendedOpcode(AdditionalExtendedIds.CreatureExtendedState, parseCreatureExtendedState)
	g_game.unregisterCreatureExtendedState(CreatureExtendedStates.PokemonColor)
	g_game.unregisterCreatureExtendedState(CreatureExtendedStates.AddonOverlays)
	g_game.unregisterCreatureExtendedState(CreatureExtendedStates.ParticleAura)
	g_game.unregisterCreatureExtendedState(CreatureExtendedStates.CustomNameColor)
	g_game.unregisterCreatureExtendedState(CreatureExtendedStates.BannerOwner)
	g_game.unregisterCreatureExtendedState(CreatureExtendedStates.SubName)
	g_game.unregisterCreatureExtendedState(CreatureExtendedStates.WalkAnimation)
	g_game.unregisterCreatureExtendedState(CreatureExtendedStates.LockAnimation)
	g_game.unregisterCreatureExtendedState(CreatureExtendedStates.GhostOpacity)
	g_game.unregisterCreatureExtendedState(CreatureExtendedStates.Chain)
	g_game.unregisterCreatureExtendedState(CreatureExtendedStates.DelayBar)
	disconnect(Creature, "onDisappear", _onDisappear)
end

function g_game.registerCreatureExtendedState(id, updateFunction, removeFunction)
	if p_creatureExtendedStates[id] then
		lError("Duplicated Creature Extended State with id: " .. id)

		return
	end

	p_creatureExtendedStates[id] = {
		updateFunction = updateFunction,
		removeFunction = removeFunction
	}
end

function g_game.unregisterCreatureExtendedState(id)
	p_creatureExtendedStates[id] = nil
end

function _onDisappear(creature)
	local cid = creature:getId()
	local creatureStates = p_creaturesStates[cid]

	if not creatureStates then
		return
	end

	for stateId in pairs(creatureStates) do
		local state = p_creatureExtendedStates[stateId]

		if state and state.removeFunction then
			state.removeFunction(creature)
		end
	end

	p_creaturesStates[cid] = nil
end

function _onChangeFloatingIcon(creature, params)
	local styleName = params.style
	local style = FloatingIconStyles[styleName]

	if not style then
		lWarning(string.format("unknown floating icon style %s", styleName))

		return
	end

	creature:setFloatingIcons(params.full, params.empty, params.showActive, style.path, style.rect, style.emptyRect, style.activeRect)
end

function _onChangeAddonOverlay(creature, params)
	creature:setOverlays(params.overlays)
end

function _onChangePokemonColor(creature, params)
	creature:setOutfitColor(params.color)
end

function _onChangeParticleAura(creature, params)
	local particle = params.particle

	if particleEffectByName[params.effect] then
		params.effect = particleEffectByName[params.effect]
	end

	for colInfo in values(particle.colors) do
		if colInfo.colorId then
			local outfitColor = getOufitColor(colInfo.colorId)

			colInfo.color = colortostring(outfitColor)
			colInfo.colorId = nil
		end
	end

	if params.effect ~= "aura-effect" then
		for colInfo in values(particle.colors) do
			if colInfo.t > 0.3 then
				colInfo.t = math.clamp(colInfo.t - 0.4, 0.3, 1)
			end

			if colInfo.t == 1 then
				local color = stringtocolor(colInfo.color)

				color.a = 0
				colInfo.color = colortostring(color)
			end
		end
	end

	creature:setParticleEffect(params.effect, particle.name, particle.colors)
end

function _onChangeCustomNameColor(creature, params)
	creature:setCustomInformationColor(params.color)
end

function _onRemoveFloatingIcon(creature)
	creature:setFloatingIcons(0, 0, false)
end

function _onRemoveAddonOverlay(creature)
	creature:setOverlays({})
end

function _onRemovePokemonColor(creature)
	creature:setOutfitColor({
		b = 255,
		r = 255,
		g = 255,
		a = 255
	})
	creature:refreshGhostVisibility()
end

function _onRemoveParticleAura(creature)
	creature:removeParticleEffect()
end

function _onRemoveCustomNameColor(creature)
	creature:setCustomInformationColor({})
end

function _onChangeBannerOwner(creature, params)
	creature.owner = params.owner
	creature.isBannerNpc = true
end

function _onRemoveBannerOwner(creature)
	creature.owner = nil
	creature.isBannerNpc = nil
end

function _onChangeSubName(creature, params)
	creature:setSubName(params.subName)
	creature:setSubNameColor(params.color or p_defaultSubNameColor)

	creature.talkPriority = params.talkPriority
end

function _onRemoveSubName(creature)
	creature:setSubName("")
end

function _onChangeWalkAnimation(creature, params)
	creature:setForceAnimateWalkAlways(true, params.interval)
end

function _onRemoveWalkAnimation(creature)
	creature:setForceAnimateWalkAlways(false)
end

function _onChangeLockAnimation(creature, params)
	local animationPhase = params.animationPhase or 0

	creature:lockAnimationPhase(animationPhase)
end

function _onRemoveLockAnimation(creature)
	creature:unlockAnimation()
end

function _onChangeGhostOpacity(creature, params)
	creature:setGhostOpacity(params.opacity)
	creature:setGhostWalk(true)
end

function _onRemoveGhostOpacity(creature)
	creature:setGhostOpacity(nil)
	creature:setGhostWalk(false)
end

function _onChangeCreatureChain(creature, params)
	local mapChains = g_map.getChains()
	local creatureChainsByUid = {}

	for _, chain in ipairs(params) do
		creatureChainsByUid[chain.uid] = chain
	end

	for _, mapChain in ipairs(mapChains) do
		local fromCreature = mapChain:getFromCreature()

		if fromCreature and fromCreature == creature then
			local mapChainUid = mapChain:getUID()

			if creatureChainsByUid[mapChainUid] then
				creatureChainsByUid[mapChainUid] = nil
			else
				modules.game_creature.breakChainsByUID(mapChainUid)
			end
		end
	end

	for chainUid, chain in pairs(creatureChainsByUid) do
		modules.game_creature.addChain(chain)
	end
end

function _onRemoveCreatureChain(creature, params)
	local mapChains = g_map.getChains()

	for _, mapChain in ipairs(mapChains) do
		local fromCreature = mapChain:getFromCreature()

		if fromCreature and fromCreature == creature then
			g_map.breakChainsByUID(mapChain:getUID())
		end
	end
end

function _onChangeDelayBar(creature, params)
	creature:setProgressDuration(params.duration, params.startTime)
end

function _onRemoveDelayBar(creature)
	creature:setProgressDuration(0, 0)
end
