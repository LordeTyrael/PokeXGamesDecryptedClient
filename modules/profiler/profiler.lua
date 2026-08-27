-- chunkname: @/assets/modules/profiler/profiler.klua

_G.g_profiler = {}

local _trace, _processTraceCall, _processTraceLine, _processTraceReturn, _processTraceAnyReturn, _mapFunctions, p_functions, p_stackCalls, p_cppCall, p_lastLineCycles

function g_profiler.start()
	local function f()
		return
	end

	local cppPf = ProfilerFunction.create(f)

	cppPf:setInfoLineDefined(0)
	cppPf:setInfoShortSource("[C]")
	cppPf:addName("Engine")

	p_cppCall = ProfilerCall.create(cppPf)
	p_stackCalls = {}
	p_lastLineCycles = 0

	_mapFunctions()

	p_functions[f] = cppPf

	debug.sethook(_trace, "crl", 0)
end

function g_profiler.stop()
	if p_stackCalls then
		debug.sethook()
		g_profiler.export("/tmp/callgrind-lua.out.")

		p_functions = nil
		p_stackCalls = nil
		p_cppCall = nil
	end
end

function g_profiler.getFunctions()
	return p_functions
end

function g_profiler.getProfilerFunction(f)
	local pf = p_functions[f]

	if not pf then
		pf = ProfilerFunction.create(f)
		p_functions[f] = pf
	end

	return pf
end

function g_profiler.export(filename)
	e_callgrind.export(filename)
end

function _trace(class, line)
	if class == "call" then
		_processTraceCall()
	elseif class == "line" then
		_processTraceLine(line)
	elseif class == "return" then
		_processTraceReturn()
	elseif class == "tail return" then
		_processTraceTailReturn()
	else
		lWarning("Unparsed class: %s", class)
	end
end

function _processTraceCall()
	local info = debug.getinfo(3, "lSf")
	local pf = g_profiler.getProfilerFunction(info.func)
	local stackCall = ProfilerCall.create(pf)
	local callerInfo = debug.getinfo(4, "lf")

	if callerInfo then
		if callerInfo.currentline == -1 then
			local callerPf = g_profiler.getProfilerFunction(callerInfo.func)

			callerInfo.currentline = callerPf:getInfoLineDefined()
		end

		stackCall:setLine(callerInfo.currentline)
	end

	table.insert(p_stackCalls, stackCall)

	local cycles = rdtsc()

	p_lastLineCycles = cycles

	stackCall:setStartCycles(cycles)
end

function _processTraceLine(line)
	local stackCall = p_stackCalls[#p_stackCalls]

	if not stackCall then
		return
	end

	local cycles = rdtsc()

	if p_lastLineCycles == 0 then
		p_lastLineCycles = cycles
	end

	local pf = stackCall:getProfilerFunction()

	pf:addLineCost(line, cycles - p_lastLineCycles)

	p_lastLineCycles = cycles
end

function _processTraceReturn()
	_processTraceAnyReturn()
end

function _processTraceTailReturn()
	_processTraceAnyReturn()
end

function _processTraceAnyReturn()
	if #p_stackCalls == 0 then
		lWarning("[Profiler]: Call stack = 0")

		return
	end

	local stackCall = table.remove(p_stackCalls)

	stackCall:setEndCycles(rdtsc())
	stackCall:getProfilerFunction():addSelfCycles(stackCall:getSelfCycles())

	local prevStackCall

	if #p_stackCalls == 0 then
		prevStackCall = p_cppCall
	else
		prevStackCall = p_stackCalls[#p_stackCalls]
	end

	prevStackCall:addCallCycles(stackCall:getInclusiveCycles())
	prevStackCall:getProfilerFunction():addCall(stackCall)
end

function _mapFunctions(t, str)
	if not t then
		p_functions = {
			count = 0,
			processedTables = {}
		}
		t = _G
		str = ""
		p_functions.processedTables[t] = true
	end

	for key, value in pairs(t) do
		local valueType = type(value)

		if valueType == "function" then
			local pf = p_functions[value]

			if not pf then
				pf = ProfilerFunction.create(value)
				p_functions.count = p_functions.count + 1
				p_functions[value] = pf
			end

			pf:addName(str .. tostring(key))
		elseif valueType == "table" and not p_functions.processedTables[value] then
			if string.ends(key, "_mt") then
				local methods = value[1]

				if methods and not p_functions.processedTables[methods] then
					p_functions.processedTables[methods] = true

					_mapFunctions(methods, str .. string.sub(tostring(key), 1, -4) .. ".")
				end
			end

			p_functions.processedTables[t] = true

			_mapFunctions(value, str .. tostring(key) .. ".")
		end
	end

	if string.len(str) == 0 then
		lDebug("['Profiler']: Mapped functions count: %d", p_functions.count)

		p_functions.count = nil
		p_functions.processedTables = nil
	end
end
