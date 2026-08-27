-- chunkname: @/assets/modules/profiler/profilercall.klua

ProfilerCall = newclass("ProfilerCall")

function ProfilerCall.create(profilerFunction)
	local profilerCall = ProfilerCall.internalCreate()

	profilerCall.m_profilerFunction = profilerFunction
	profilerCall.m_line = 0
	profilerCall.m_startCycles = 0
	profilerCall.m_endCycles = 0
	profilerCall.m_callsCycles = 0

	return profilerCall
end

function ProfilerCall:setProfilerFunction(profilerFunction)
	self.m_profilerFunction = profilerFunction
end

function ProfilerCall:setLine(line)
	self.m_line = line
end

function ProfilerCall:setStartCycles(cycles)
	self.m_startCycles = cycles
end

function ProfilerCall:setEndCycles(cycles)
	self.m_endCycles = cycles
end

function ProfilerCall:addCallCycles(cycles)
	self.m_callsCycles = self.m_callsCycles + cycles
end

function ProfilerCall:getLine()
	return self.m_line
end

function ProfilerCall:getProfilerFunction()
	return self.m_profilerFunction
end

function ProfilerCall:getSelfCycles()
	return self.m_endCycles - self.m_startCycles - self.m_callsCycles
end

function ProfilerCall:getInclusiveCycles()
	return self.m_endCycles - self.m_startCycles
end
