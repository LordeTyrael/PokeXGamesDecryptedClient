-- chunkname: @/assets/modules/game_localplayer/effect.klua

local _setEffectAnimationLockAtPhase
local p_effectId = 0

function AddEffect(data)
	p_effectId = p_effectId + 1

	local effectId = data.effectId
	local position = data.position
	local effect = Effect.create()

	effect:setId(effectId)
	effect:setUID(p_effectId)
	g_map.addThing(effect, position)

	local duration = _setEffectAnimationLockAtPhase(p_effectId, position, data.config)

	effect:setDuration(duration)
	effect:unpauseAnimation()
end

function _setEffectAnimationLockAtPhase(effectId, position, config)
	local effect = g_map.getEffectByUID(position, effectId)

	if not effect then
		return
	end

	local frameConfig = config and config.frameConfig
	local elapsedTicks = config and config.elapsedTicks
	local phases = effect:getAnimationPhases()
	local ticksPerFrame = config and config.framesDelay or effect:getAnimationTicksPerFrame()
	local startPhase = 0
	local firstTimeout

	if elapsedTicks and elapsedTicks > 0 then
		local totalElapsedTime = 0

		for phase = 0, phases - 1 do
			local timeout = frameConfig and frameConfig[phase] or ticksPerFrame

			totalElapsedTime = totalElapsedTime + timeout

			if elapsedTicks < totalElapsedTime then
				startPhase = phase
				firstTimeout = totalElapsedTime - elapsedTicks

				break
			end
		end
	end

	local promises = promises.new()
	local duration = 0

	for phase = startPhase, phases - 1 do
		local timeout = frameConfig and frameConfig[phase] or ticksPerFrame

		if phase == startPhase and firstTimeout then
			timeout = firstTimeout
		end

		promises:add(function()
			local currentEffect = g_map.getEffectByUID(position, effectId)

			if not currentEffect then
				promises:stop()

				return false
			end

			currentEffect:setAnimationFrameLock(phase)
		end)
		promises:wait(timeout)

		duration = duration + timeout
	end

	promises:start()

	return duration
end
