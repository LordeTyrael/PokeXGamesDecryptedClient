-- chunkname: @/assets/modules/stdlib/observer.klua

observer = {}

local observer_mt = {
	__index = function(proxy, key)
		local func = rawget(observer, key)

		if func then
			return func
		end

		local inproxy = rawget(proxy, key)

		if inproxy then
			return inproxy
		end

		return proxy.__tbl[key]
	end,
	__newindex = function(proxy, key, value)
		if proxy.__destroyed then
			return
		end

		local oldvalue = proxy.__tbl[key]

		if oldvalue == value then
			return
		end

		proxy.__tbl[key] = value

		emit(proxy.__watchers, key, value, oldvalue)
	end
}

function observer.new(t)
	local proxy = {}

	t = t or {}
	proxy.__tbl = t
	proxy.__watchers = {}

	setmetatable(proxy, observer_mt)

	for k, v in pairs(t) do
		if type(v) == "table" then
			proxy[k] = observer.track(v)
		end
	end

	return proxy
end

function observer:destroy()
	disconnect_all(self.__watchers)
	table.clear(self.__watchers)

	self.__destroyed = true
end

function observer:getTable()
	return self.__tbl
end

function observer:watch(key, func, ignoreFirst)
	connect(self.__watchers, key, func)

	if not ignoreFirst then
		func(self[key])
	end
end

function observer:unwatch(key, func)
	disconnect(self.__watchers, key, func)
end

function observer:bind(key, object, signal, updatefunc, bindid)
	local watchObjFuncName = key .. "WatchObjCB"
	local watchVarFuncName = key .. "WatchVarCB"

	if bindid then
		if bindid == true then
			bindid = table.size(self.__watchers)
		end

		watchObjFuncName = watchObjFuncName .. "_" .. bindid
		watchVarFuncName = watchVarFuncName .. "_" .. bindid
	end

	if self.__watchers[watchObjFuncName] or self.__watchers[watchVarFuncName] then
		error("observer.bind: key already bound for observer (" .. watchObjFuncName .. " " .. watchVarFuncName .. ")")
	end

	local watchObjFunc

	if type(object) == "table" then
		function watchObjFunc(v)
			self[key] = v
		end
	else
		function watchObjFunc(o, v)
			self[key] = v
		end
	end

	local watchVarFunc

	if type(updatefunc) == "function" then
		watchVarFunc = updatefunc
	else
		function watchVarFunc(v)
			object[updatefunc](object, v)
		end
	end

	self.__watchers[watchObjFuncName] = watchObjFunc
	self.__watchers[watchVarFuncName] = watchVarFunc

	connect(object, signal, watchObjFunc)
	connect(self.__watchers, key, watchVarFunc)
	watchVarFunc(self[key])
end

function observer:unbind(key, object, signal, bindid)
	local watchObjFuncName = key .. "WatchObjCB"
	local watchVarFuncName = key .. "WatchVarCB"

	if bindid then
		watchObjFuncName = watchObjFuncName .. "_" .. bindid
		watchVarFuncName = watchVarFuncName .. "_" .. bindid
	end

	if not self.__watchers[watchObjFuncName] or not self.__watchers[watchVarFuncName] then
		error("observer.unbind: no key bound for observer")
	end

	disconnect(object, signal, self.__watchers[watchObjFuncName])
	disconnect(self.__watchers, key, self.__watchers[watchVarFuncName])

	self.__watchers[watchObjFuncName] = nil
	self.__watchers[watchVarFuncName] = nil
end

function observer:smartBind(key, object, tag, bindid)
	local signal = "on" .. tag:camelize() .. "Change"
	local updatefunc = "set" .. tag:camelize()

	self:bind(key, object, signal, updatefunc, bindid)
end

function observer:smartUnbind(key, object, tag, bindid)
	local signal = "on" .. tag:camelize() .. "Change"

	self:unbind(key, object, signal, bindid)
end
