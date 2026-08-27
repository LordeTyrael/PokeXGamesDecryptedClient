-- chunkname: @/assets/modules/gamelib/gamewalk.klua

local p_walkKeys = {}
local p_lastWalkKeys = {}
local p_nextWalkDir
local p_walkMode = WalkModes.Normal
local p_walkGuarder = guarder.new()
local _updateWalkKey, _updateWalkKeys, _getWalkKeys, _getSmartWalkDir
local p_walkFunctionByMode = {
	[WalkModes.Normal] = g_game.walk,
	[WalkModes.Turn] = function(dir)
		return g_game.turn(dir)
	end,
	[WalkModes.NoWalk] = function(dir)
		return
	end,
	[WalkModes.DashWalk] = function(dir)
		return g_game.dashWalk(dir, true)
	end,
	[WalkModes.NormalDash] = function(dir)
		return g_game.dashWalk(dir)
	end
}
local p_blockWalkConditions = {
	11,
	43,
	45,
	8388608,
	67108864
}
local p_swimmerOutfits = {
	563,
	562,
	2307,
	2308,
	8520,
	8521
}

local function getWalkModeBySpeed(speed, mode, outfit)
	mode = mode or p_walkMode

	if mode == WalkModes.Normal or mode == WalkModes.NormalDash then
		if speed >= 600 and not table.contains(p_swimmerOutfits, outfit) then
			return WalkModes.NormalDash
		else
			return WalkModes.Normal
		end
	end

	return mode
end

function g_game.setWalkMode(mode, walkOnWater, swapMovements)
	if mode == WalkModes.DashWalk then
		g_localPlayer.autoWalk = nil
	elseif mode == WalkModes.NoWalk then
		function g_localPlayer.autoWalk()
			return
		end
	elseif mode == WalkModes.Turn then
		function g_localPlayer.autoWalk()
			return
		end
	elseif mode == WalkModes.NoChange then
		mode = p_walkMode
		g_localPlayer.autoWalk = nil
	elseif mode == WalkModes.Normal or mode == WalkModes.NormalDash then
		g_localPlayer.autoWalk = nil

		local speed = g_localPlayer:getSpeed()
		local outfit = g_localPlayer:getOutfit().type
		local controllingCreature = g_game.getControllingCreature()

		if controllingCreature then
			speed = controllingCreature:getSpeed()
			outfit = controllingCreature:getOutfit().type
		end

		mode = getWalkModeBySpeed(speed, mode, outfit)
	end

	if walkOnWater ~= nil then
		g_game.setWaterWalkable(walkOnWater)
	end

	if swapMovements ~= nil then
		g_localPlayer:setMovementSwapped(swapMovements)
	end

	p_walkMode = mode
end

function g_game.changeWalkBySpeed(speed)
	local outfit = g_localPlayer:getOutfit().type
	local controllingCreature = g_game.getControllingCreature()

	if controllingCreature then
		outfit = controllingCreature:getOutfit().type
	end

	p_walkMode = getWalkModeBySpeed(speed, nil, outfit)
end

function g_game.resetWalkMode()
	p_walkMode = WalkModes.Normal
end

function _updateWalkKey(key, dir)
	_updateWalkKeys()

	if not moses.findWhere(p_walkKeys, {
		key = key
	}) then
		table.insert(p_walkKeys, 1, {
			key = key,
			dir = dir
		})
	end
end

function _updateWalkKeys()
	p_walkKeys = moses.select(p_walkKeys, function(i, v)
		return g_keyboard.isKeyPressed(v.key)
	end)
end

function _getWalkKeys()
	_updateWalkKeys()

	return p_walkKeys
end

function _getSmartWalkDir(dir)
	if not p_walkKeys[1] then
		return dir
	end

	local choosenDir = p_walkKeys[1].dir

	if g_settings.getBoolean("smartWalk") then
		local walkDirs = {}

		for k, v in pairs(p_walkKeys) do
			walkDirs[v.dir] = true
		end

		if walkDirs[Directions.North] and walkDirs[Directions.West] then
			choosenDir = Directions.NorthWest
		elseif walkDirs[Directions.North] and walkDirs[Directions.East] then
			choosenDir = Directions.NorthEast
		elseif walkDirs[Directions.South] and walkDirs[Directions.West] then
			choosenDir = Directions.SouthWest
		elseif walkDirs[Directions.South] and walkDirs[Directions.East] then
			choosenDir = Directions.SouthEast
		end
	end

	return choosenDir
end

function g_game.scheduleWalk(dir, key, data)
	if g_keyboard.isAnyModifierPressed() then
		return false
	end

	if not g_game.canControlCreature() then
		return false
	end

	_updateWalkKey(key, dir)

	local chosenDir = _getSmartWalkDir(dir)
	local checkModifier = false
	local walkCreature = g_localPlayer
	local controllingCreature = g_game.getControllingCreature()

	if controllingCreature then
		walkCreature = controllingCreature
	end

	local pressedKeyStr = string.format("pressed-%s", key)

	p_walkGuarder:release("walk")
	p_walkGuarder:hold(pressedKeyStr, math.min(walkCreature:getStepDuration() * 0.5, 100))

	local delay = 0
	local stepTicksLeft = walkCreature:getStepTicksLeft()
	local ping = math.round(g_game.getPing())
	local lastServerResponseDelay = g_game.getLastServerWalkResponseDelay()

	if stepTicksLeft < 40 and ping > 0 and lastServerResponseDelay > 0 and lastServerResponseDelay >= ping + 20 then
		local serverDelay = lastServerResponseDelay - ping

		stepTicksLeft = math.min(stepTicksLeft + math.min(serverDelay - 5, 25), 40)
	end

	if p_walkMode ~= WalkModes.Turn then
		if stepTicksLeft > 0 and p_walkMode ~= WalkModes.DashWalk and p_walkMode ~= WalkModes.NormalDash then
			local diagonal = chosenDir >= Directions.NorthEast
			local lastDiagonal = p_lastDir and p_lastDir >= Directions.NorthEast

			if g_settings.getBoolean("smartWalk") and lastDiagonal and not diagonal and #p_lastWalkKeys > 1 then
				local skip = true

				for k, v in pairs(p_lastWalkKeys) do
					if v.key and not p_walkGuarder:isAcquired(string.format("pressed-%s", v.key)) then
						skip = false

						break
					end
				end

				if skip then
					return
				end
			end

			delay = stepTicksLeft
		elseif g_settings.getBoolean("smartWalk") and #p_walkKeys == 1 and data and data.lastPressDownTicks and g_clock.ticks() - data.lastPressDownTicks == 0 then
			local msToActive = g_settings.getInteger("smartWalkDelay") or 0

			if msToActive > 0 then
				checkModifier = true
				delay = msToActive
			end
		end
	end

	if delay > 0 then
		if not p_nextWalkDir or chosenDir ~= g_game.getLastWalkDir() then
			p_nextWalkDir = chosenDir
		end

		local canWalk

		if not g_game.canWalk then
			canWalk = g_localPlayer:canWalk(p_nextWalkDir)
		else
			canWalk = g_game.canWalk(p_nextWalkDir)
		end

		if p_walkMode ~= WalkModes.Turn and not canWalk and walkCreature:getDirection() ~= p_nextWalkDir then
			g_game.turn(p_nextWalkDir)
		end

		p_walkGuarder:rescheduleEvent("walk", function()
			local walkDir = p_nextWalkDir

			p_nextWalkDir = nil

			if walkDir == g_game.getLastWalkDir() and not g_keyboard.isKeyPressed(key) then
				return
			end

			if checkModifier and g_keyboard.isAnyModifierPressed() then
				return
			end

			g_game.smartWalk(walkDir, data)
		end, delay)
	elseif p_nextWalkDir and stepTicksLeft >= -5 then
		g_game.smartWalk(p_nextWalkDir, data)

		p_nextWalkDir = nil
	else
		p_nextWalkDir = nil

		g_game.smartWalk(chosenDir, data)
	end
end

function g_game.smartWalk(dir, data)
	p_lastDir = dir
	p_lastWalkKeys = p_walkKeys

	local walkFunction = p_walkFunctionByMode[p_walkMode]
	local walkCreature = g_localPlayer
	local controllingCreature = g_game.getControllingCreature()

	if controllingCreature and controllingCreature:getId() == g_localSummonId then
		local walkMode = getWalkModeBySpeed(controllingCreature:getSpeed(), WalkModes.Normal)

		walkFunction = p_walkFunctionByMode[walkMode]
		walkCreature = controllingCreature
	end

	local canWalk = true

	for _, condition in ipairs(p_blockWalkConditions) do
		if walkCreature:getConditionByType(condition) then
			canWalk = false

			break
		end
	end

	if canWalk and walkCreature and walkCreature == g_localPlayer and g_localPlayer:isWalking() and g_localPlayer:getStepTicksLeft() <= 0 then
		g_localPlayer:updateWalk()
	end

	if not canWalk or not walkFunction(dir) then
		if g_localPlayer:isMovementSwapped() then
			dir = InverseDirections[dir]
		end

		if walkCreature and walkCreature:getDirection() ~= dir then
			g_game.turn(dir)
		end
	end

	return true
end
