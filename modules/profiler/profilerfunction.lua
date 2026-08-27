-- chunkname: @/assets/modules/profiler/profilerfunction.klua

ProfilerFunction = newclass("ProfilerFunction")

local p_uniqueLine = 1

function ProfilerFunction.create(f)
	local pf = ProfilerFunction.internalCreate()

	pf.m_names = {}
	pf.m_info = debug.getinfo(f)
	pf.m_calls = {}
	pf.m_selfCycles = 0
	pf.m_linesCost = {}
	pf.m_line = pf.m_info.linedefined

	if pf.m_line == -1 then
		pf.m_line = p_uniqueLine
		p_uniqueLine = p_uniqueLine + 1
	end

	return pf
end

function ProfilerFunction:addName(name)
	table.insert(self.m_names, name)
	table.sort(self.m_names, function(a, b)
		if string.find(a, "__", 1, true) then
			return false
		end

		local aDotCount = string.countpattern(a, ".", true)
		local bDotCount = string.countpattern(b, ".", true)

		if aDotCount < bDotCount then
			return true
		elseif aDotCount == bDotCount then
			return a < b
		end

		return false
	end)
end

function ProfilerFunction:addSelfCycles(cycles)
	self.m_selfCycles = self.m_selfCycles + cycles
end

function ProfilerFunction:addLineCost(line, cost)
	local newCost = (self.m_linesCost[line] or 0) + cost

	self.m_linesCost[line] = newCost
end

function ProfilerFunction:addCall(stackCall)
	local f = stackCall:getProfilerFunction():getInfoFunction()
	local line = stackCall:getLine()
	local call = self.m_calls[f] or {}
	local callLine = call[line] or {}

	callLine.count = (callLine.count or 0) + 1
	callLine.inclusiveCycles = (callLine.inclusiveCycles or 0) + stackCall:getInclusiveCycles()
	call[line] = callLine
	self.m_calls[f] = call
end

function ProfilerFunction:getName()
	local name

	if #self.m_names > 0 then
		name = self.m_names[1]
	else
		name = self:getInfoName()
	end

	name = name or "local:" .. self:getInfoLineDefined()

	return name
end

function ProfilerFunction:getSelfCycles()
	return self.m_selfCycles
end

function ProfilerFunction:getLinesCost()
	return self.m_linesCost
end

function ProfilerFunction:getCalls()
	return self.m_calls
end

function ProfilerFunction:setInfoSource(source)
	self.m_info.source = source
end

function ProfilerFunction:setInfoShortSource(shortSource)
	self.m_info.short_src = shortSource
end

function ProfilerFunction:setInfoLineDefined(lineDefined)
	self.m_info.linedefined = lineDefined
end

function ProfilerFunction:setInfoWhat(what)
	self.m_info.what = what
end

function ProfilerFunction:setInfoName(name)
	self.m_info.name = name
end

function ProfilerFunction:setInfoNameWhat(nameWhat)
	self.m_info.namewhat = nameWhat
end

function ProfilerFunction:setInfoNups(nups)
	self.m_info.nups = nups
end

function ProfilerFunction:setInfoFunction(func)
	self.m_info.func = func
end

function ProfilerFunction:getInfoSource()
	return self.m_info.source
end

function ProfilerFunction:getInfoShortSource()
	return self.m_info.short_src
end

function ProfilerFunction:getInfoLineDefined()
	return self.m_line
end

function ProfilerFunction:getInfoWhat()
	return self.m_info.what
end

function ProfilerFunction:getInfoName()
	return self.m_info.name
end

function ProfilerFunction:getInfoNameWhat()
	return self.m_info.namewhat
end

function ProfilerFunction:getInfoNups()
	return self.m_info.nups
end

function ProfilerFunction:getInfoFunction()
	return self.m_info.func
end
