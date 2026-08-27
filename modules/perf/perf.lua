-- chunkname: @/assets/modules/perf/perf.klua

local COUNT = 1000
local print = origPrint

function init()
	start()
end

function terminate()
	stop()
end

local p_inHook = false

local function hook(class)
	if p_inHook then
		return
	end

	p_inHook = true

	local traceback = debug.traceback("", 2):sub(20)

	print(g_clock.micros(), "\n", traceback)

	p_inHook = false
end

function start(count)
	print("perf start")
	debug.sethook(hook, "", COUNT)
end

function stop()
	debug.sethook()
	print("perf stop")
end
