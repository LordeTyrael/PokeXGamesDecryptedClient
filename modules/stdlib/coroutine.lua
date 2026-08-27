-- chunkname: @/assets/modules/stdlib/coroutine.klua

local p_coWaits = {}
local p_coConditions = {}
local p_coErrorHandlers = {}
local p_coFinallyHandlers = {}

function coroutine.spawn(f, ...)
	local co = coroutine.create(f)

	coroutine.resume_traceback(co, ...)

	return co
end

function coroutine.try(f, catch_f, finally_f, ...)
	local co = coroutine.create(f)

	p_coErrorHandlers[co] = catch_f
	p_coFinallyHandlers[co] = finally_f

	coroutine.resume_traceback(co, ...)

	return co
end

function coroutine.throw(co, err)
	local errfunc = p_coErrorHandlers[co]

	if errfunc then
		if type(err) ~= "string" then
			err.traceback = debug.traceback(co, err.name)
		end

		errfunc(err)

		p_coErrorHandlers[co] = nil
	end

	local finallyfunc = p_coFinallyHandlers[co]

	if finallyfunc then
		finallyfunc()

		p_coFinallyHandlers[co] = nil
	end
end

function coroutine.timed_wait(ms)
	local co = coroutine.running()

	assert(co)

	local cot = p_coWaits[co]

	if not cot then
		cot = {}
		p_coWaits[co] = cot
	end

	local event = g_eventDispatcher.schedule(function()
		coroutine.cancel_waits_and_resume(co)
	end, ms)

	table.insert(cot, event)
	coroutine.yield()
end

function coroutine.cancel_waits_and_resume(co)
	assert(co)

	local cot = p_coWaits[co]

	if cot then
		for _, event in pairs(cot) do
			event:cancel()
		end

		p_coWaits[co] = nil
	end

	coroutine.resume_traceback(co)
end

function coroutine.wait_signal(sender, signal)
	local co = coroutine.running()

	assert(co)

	local f

	function f()
		disconnect(sender, signal, f)
		coroutine.resume_traceback(co)
	end

	connect(sender, signal, f)
	coroutine.yield()
end

function coroutine.wait_condition()
	local co = coroutine.running()

	assert(co)

	if p_coConditions[co] then
		p_coConditions[co] = nil

		return
	end

	p_coConditions[co] = true

	coroutine.yield()
end

function coroutine.notify_condition(co)
	assert(co)

	if p_coConditions[co] then
		p_coConditions[co] = nil

		coroutine.resume_traceback(co)
	else
		p_coConditions[co] = true
	end
end

function coroutine.resume_traceback(co, ...)
	local success, err = coroutine.resume(co, ...)

	if not success then
		if p_coErrorHandlers[co] then
			if type(err) == "string" then
				err = newException("LuaError", err)
			end

			p_coErrorHandlers[co](err)

			p_coErrorHandlers[co] = nil
		else
			if type(err) == "string" then
				err = debug.traceback(co, err)
			else
				err = debug.traceback(co, err:getMessage())
			end

			error(err)
		end
	end

	if coroutine.status(co) == "dead" then
		local finallyfunc = p_coFinallyHandlers[co]

		if finallyfunc then
			finallyfunc()

			p_coFinallyHandlers[co] = nil
		end

		p_coErrorHandlers[co] = nil
	end
end

function coroutine.killall()
	for co, cot in pairs(p_coWaits) do
		for _, event in pairs(cot) do
			event:cancel()
		end
	end

	p_coWaits = {}
	p_coConditions = {}
	p_coErrorHandlers = {}
	p_coFinallyHandlers = {}
end
