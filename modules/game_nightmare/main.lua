-- chunkname: @/assets/modules/game_nightmare/main.klua

function init()
	e_guarderLocations = guarder.new()
	e_guarder = guarder.new(e_guarderLocations)

	NightmareBrotherhood.init()
	NightmareStats.init()
	NightmareOpcode.init()
end

function terminate()
	NightmareBrotherhood.terminate()
	NightmareStats.terminate()
	NightmareOpcode.terminate()
end

function isInNightmareWorld()
	return NightmareStats.isActive()
end
