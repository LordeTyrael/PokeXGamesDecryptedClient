-- chunkname: @/assets/modules/game_nightmare/opcodes.klua

NightmareOpcode = {}
opcode = AdditionalExtendedIds.Nightmare

function NightmareOpcode.init()
	g_game.handleExtended(opcode, onReceiveOpCode)

	if g_localPlayer then
		NightmareOpcode.refresh(g_localPlayer.nightmare)
	end
end

function NightmareOpcode.terminate()
	g_game.unhandleExtended(opcode, onReceiveOpCode)
end

function NightmareOpcode.refresh(infos)
	if infos then
		for _, params in pairs(infos) do
			onReceiveOpCode(params)
		end
	end
end

function onReceiveOpCode(params)
	local stat = params.stat

	if stat == "level" then
		NightmareStats.setNightmareLevel(params.value, params.extraLevel)
	elseif stat == "experience" then
		NightmareStats.onNightmareExperienceChange(params.exp, params.expToAdvance, params.percent)
	elseif stat == "tokens" then
		NightmareStats.onNightmareTokensChange(params.value, params.max)
	elseif stat == "boost" then
		NightmareStats.onNightmareBoostChange(params.value)
	elseif stat == "floor" then
		NightmareStats.onNightmareFloorChange(params.value, params.max)
	elseif stat == "cooldown-reduction" then
		NightmareStats.onNightmareCooldownReductionChange(params.value)
	elseif stat == "brotherhood" then
		NightmareStats.onNightmareBrotherhoodChange(params.daily.current, params.daily.max, params.total, params.legendary, params.contractsDone, params.lunarFeatherContracts, params.lunarFeatherRatio)
	elseif stat == "transport" then
		NightmareStats.onNightmareTransportChange(params.value)
	elseif stat == "open" then
		NightmareStats.onOpenCloseStats(params.value)
	elseif stat == "contracts" then
		NightmareBrotherhood.parseContracts(params.contracts, params.action)
	end

	if stat ~= "contracts" and g_localPlayer then
		if not g_localPlayer.nightmare then
			g_localPlayer.nightmare = {}
		end

		g_localPlayer.nightmare[params.stat] = params
	end
end
