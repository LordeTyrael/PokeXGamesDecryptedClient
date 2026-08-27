-- chunkname: @/assets/modules/stdlib/guarder.klua

guarder = {}

local guarder_mt = {
	__index = guarder
}

function guarder.new(...)
	local self = {}

	setmetatable(self, guarder_mt)

	self.objs = {}

	self:acquireMany(...)

	return self
end

function guarder:acquireMany(a, ...)
	if a == nil then
		return
	end

	self:acquire(a)
	self:acquireMany(...)
end

function guarder:acquire(obj, func, ...)
	assert(obj ~= nil)

	if obj and self.objs[obj] == nil then
		if type(obj) ~= "function" and func == nil then
			func = "destroy"
		end

		local functype = type(func)

		if functype == "function" then
			local args = table.pack(...)

			self.objs[obj] = function()
				func(obj, unpack(args))
			end
		elseif functype == "string" then
			local args = table.pack(...)

			self.objs[obj] = function()
				obj[func](obj, unpack(args))
			end
		elseif functype == "table" or functype == "userdata" then
			self.objs[obj] = function(callback)
				if callback then
					return callback(func)
				end

				func:destroy()
			end
		elseif type(obj) == "function" and func == nil then
			self.objs[obj] = obj
		else
			error("can't guard func type " .. functype)
		end

		return self.objs[obj]
	end
end

function guarder:hold(obj, time)
	local event, objsobj
	local objs = self.objs

	event = g_eventDispatcher.schedule(function()
		if objs[obj] == objsobj then
			objs[obj] = nil
		end
	end, time)
	objsobj = self:releaseAcquire(obj, event)

	return event
end

function guarder:releaseAcquire(obj, func, ...)
	return self:reacquire(obj, func, ...)
end

function guarder:reacquire(obj, func, ...)
	self:release(obj)

	return self:acquire(obj, func, ...)
end

function guarder:remove(obj)
	if self.objs[obj] == nil then
		return false
	end

	self.objs[obj] = nil

	return true
end

function guarder:release(obj)
	local func = self.objs[obj]

	if func ~= nil then
		func()

		self.objs[obj] = nil

		return true
	end

	return false
end

function guarder:isAcquired(obj)
	if obj and self.objs[obj] ~= nil then
		return true
	end

	return false
end

function guarder:releaseAll()
	local objs = table.copy(self.objs)

	table.clear(self.objs)

	for obj, func in pairs(objs) do
		func()
	end
end

function guarder:removeAll()
	table.clear(self.objs)
end

function guarder:destroy()
	self:releaseAll()

	self.objs = {}
end

function guarder:connect(...)
	connect(...)

	local args = table.pack(...)

	self:acquire(function()
		disconnect(unpack(args))
	end)
end

function guarder:reconnect(obj, ...)
	self:release(obj)
	connect(...)

	local args = table.pack(...)

	self:acquire(obj, function()
		disconnect(unpack(args))
	end)
end

function guarder:addEvent(callback, pushFront)
	local event
	local objs = self.objs

	event = g_eventDispatcher.add(function()
		objs[event] = nil

		callback()
	end, pushFront)

	self:acquire(event)

	return event
end

function guarder:readdEvent(obj, callback, pushFront)
	local event, objsobj
	local objs = self.objs

	event = g_eventDispatcher.add(function()
		if objs[obj] == objsobj then
			objs[obj] = nil
		end

		callback()
	end, pushFront)
	objsobj = self:releaseAcquire(obj, event)

	return event
end

function guarder:scheduleEvent(callback, delay)
	local event
	local objs = self.objs

	event = g_eventDispatcher.schedule(function()
		objs[event] = nil

		callback()
	end, delay)

	self:acquire(event)

	return event
end

function guarder:rescheduleEvent(obj, callback, delay)
	local event, objsobj
	local objs = self.objs

	event = g_eventDispatcher.schedule(function()
		if objs[obj] == objsobj then
			objs[obj] = nil
		end

		callback()
	end, delay)
	objsobj = self:releaseAcquire(obj, event)

	return event
end

function guarder:cycleEvent(callback, delay, runNow, cycles)
	local event
	local objs = self.objs

	event = g_eventDispatcher.cycle(function()
		callback()

		if event:isCanceled() then
			objs[event] = nil
		end
	end, delay, runNow, cycles)

	self:acquire(event)

	return event
end

function guarder:recycleEvent(obj, callback, delay, runNow, cycles)
	local event, objsobj
	local objs = self.objs

	self:release(obj)

	event = g_eventDispatcher.cycle(function()
		callback()

		if event:isCanceled() and objs[obj] == objsobj then
			objs[obj] = nil
		end
	end, delay, runNow, cycles)
	objsobj = self:acquire(obj, event)

	return event
end

function guarder:execute(obj)
	local func = self.objs[obj]

	if func ~= nil then
		func()

		return true
	end

	return false
end

function guarder:executeEvent(obj, destroy)
	local ret = false
	local func = self.objs[obj]

	if type(func) == "function" then
		local function callback(event)
			event:execute()

			if destroy then
				event:destroy()
			end

			ret = true
		end

		func(callback)
	end

	if destroy then
		self.objs[obj] = nil
	end

	return ret
end

function guarder:getObjects()
	return self.objs
end
