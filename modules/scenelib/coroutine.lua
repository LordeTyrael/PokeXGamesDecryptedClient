-- chunkname: @/assets/modules/scenelib/coroutine.klua

SceneCoroutine = newclass("SceneCoroutine")

function SceneCoroutine.create(func, scene)
	local co = SceneCoroutine.internalCreate()

	co.m_co = coroutine.create(func)
	co.m_scene = scene
	co.m_destroyed = false

	return co
end

function SceneCoroutine:destroy()
	if self.m_sender then
		self:_disconnect()
	end

	self.m_destroyed = true
end

function SceneCoroutine:setResumeCond(func)
	self.m_resumeCond = func
end

function SceneCoroutine:resume(...)
	if self.m_destroyed then
		return
	end

	if self.m_resumeCond then
		local ret = self.m_resumeCond()

		if type(ret) == "boolean" then
			if not ret then
				return
			end
		elseif type(ret) == "number" then
			self.m_scene:scheduleEvent(function()
				self:resume()
			end, ret)

			return
		else
			error("unknown resume cond ret type")
		end
	end

	local args = {
		...
	}

	table.insert(args, self)

	local success, err = coroutine.resume(self.m_co, unpack(args, 1, table.maxn(args)))

	if not success then
		error(debug.traceback(self.m_co, err))
	end
end

function SceneCoroutine:yield()
	coroutine.yield()
end

function SceneCoroutine:sleep(duration)
	if duration == 0 then
		return
	end

	assert(duration > 0)
	self.m_scene:scheduleEvent(function()
		self:resume()
	end, duration)
	coroutine.yield()
end

function SceneCoroutine:waitNextFrame(co)
	self.m_scene:addEvent(function()
		self:resume()
	end)
	coroutine.yield()
end

function SceneCoroutine:waitUntil(func, checkInterval)
	checkInterval = checkInterval or 100

	local function test()
		if not func() then
			self.m_scene:scheduleEvent(test, checkInterval)

			return true
		else
			local status = coroutine.status(self.m_co)

			if status ~= "running" and status ~= "dead" then
				self:resume()
			end

			return false
		end
	end

	if test() then
		coroutine.yield()
	end
end

function SceneCoroutine:waitUntilEmit(sender, emitter, func)
	func = func or function()
		return true
	end

	local function test(...)
		if func(...) then
			local status = coroutine.status(self.m_co)

			if status ~= "running" and status ~= "dead" then
				self:_disconnect()
				self:resume()
			end
		end

		return false
	end

	self:_connect(sender, emitter, test)
	coroutine.yield()
end

function SceneCoroutine:_connect(sender, emitter, test)
	connect(sender, emitter, test)

	self.m_sender = sender
	self.m_emitter = emitter
	self.m_slot = test
end

function SceneCoroutine:_disconnect()
	disconnect(self.m_sender, self.m_emitter, self.m_slot)

	self.m_sender = nil
	self.m_emitter = nil
	self.m_slot = nil
end
