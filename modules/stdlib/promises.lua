-- chunkname: @/assets/modules/stdlib/promises.klua

promises = {}

function promises.new(onStop)
	local guarder = guarder.new()
	local t = {
		paused = nil,
		tasks = {},
		skippedMs = {},
		guarder = guarder,
		onStop = onStop
	}

	setmetatable(t, {
		__index = promises
	})

	return t
end

function promises:destroy()
	self.guarder:destroy()
end

function promises:wait(ms)
	table.insert(self.tasks, ms)
end

function promises:waitSkipMs(id, ms)
	local function f()
		local skippedMs = self.skippedMs[id] or 0
		local leftMs = ms - skippedMs

		if leftMs <= 0 then
			return
		end

		self.skippedMs[id] = skippedMs + leftMs

		return leftMs
	end

	table.insert(self.tasks, f)
end

function promises:waitSignal(signal, timeout, timeoutFunc)
	table.insert(self.tasks, {
		signal = signal,
		timeout = timeout,
		timeoutFunc = timeoutFunc
	})
end

function promises:sendSignal(signal)
	if not self.waitingSignal or self.waitingSignal ~= signal then
		return
	end

	self.guarder:release("timeout-" .. signal)

	self.waitingSignal = nil

	self:_callNext()
end

function promises:add(f)
	table.insert(self.tasks, f)
end

function promises:addSkipMs(id, f, ms)
	local function skipF()
		local success, ret, ret2 = pcall(f)

		if not success then
			return
		end

		if ret ~= true then
			return ret, ret2
		end

		local skippedMs = self.skippedMs[id] or 0
		local leftMs = ms - skippedMs

		if leftMs <= 0 then
			return
		end

		self.skippedMs[id] = skippedMs + leftMs

		return leftMs
	end

	table.insert(self.tasks, skipF)
end

function promises:unpause()
	self.paused = false

	self:start()
end

function promises:pause()
	self.paused = true
end

function promises:_scheduleNext(ms)
	if self:isForwarded() then
		self:_callNext()
	else
		self.guarder:scheduleEvent(function()
			self:_callNext()
		end, ms)
	end
end

function promises:_callNext()
	if self.paused or self.waitingSignal then
		return
	end

	local task = self.tasks[1]

	if not task then
		self:stop()

		return
	end

	table.remove(self.tasks, 1)

	if type(task) == "number" then
		self:_scheduleNext(task)

		return
	elseif type(task) == "table" then
		if task.timeout then
			local timeoutFunc = task.timeoutFunc

			self.guarder:rescheduleEvent("timeout-" .. task.signal, function()
				if timeoutFunc then
					local success, ret = pcall(timeoutFunc)

					if not success then
						lTraceError(ret)
					elseif ret then
						self.waitingSignal = nil

						self:_callNext()

						return
					end
				end

				self:stop()
			end, task.timeout)
		end

		self.waitingSignal = task.signal

		return
	end

	local success, ret, ret2 = pcall(task)

	if success then
		local _type = type(ret)

		if _type == "string" then
			if ret == "repeat" then
				table.insert(self.tasks, 1, task)

				local ms = tonumber(ret2) or 1000

				self:_scheduleNext(ms)
			elseif ret == "stop" then
				self:stop()
			elseif ret == "pause" then
				self:pause()
			else
				self:_callNext()
			end
		elseif _type == "number" and ret > 0 then
			self:_scheduleNext(ret)
		else
			self:_callNext()
		end
	else
		lTraceError(ret)
		self:stop()
	end
end

function promises:start()
	self:_callNext()
end

function promises:stop()
	if self.onStop then
		self.onStop()
	end

	self.tasks = {}
	self.skippedMs = {}

	self:destroy()
end

function promises:forward()
	self.forwarded = true

	self.guarder:releaseAll()
	self:start()
end

function promises:isForwarded()
	return self.forwarded
end
