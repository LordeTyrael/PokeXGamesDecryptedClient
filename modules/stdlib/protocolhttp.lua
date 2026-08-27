-- chunkname: @/assets/modules/stdlib/protocolhttp.klua

local function internalAsyncMethod(self, uniq, config, env, method, path, body, params)
	local co = coroutine.running()

	local function cb(status, err)
		if status == HttpStatus.Ok then
			coroutine.resume_traceback(co, status, err)
		else
			coroutine.throw(co, newException("HttpError", err, status))
		end
	end

	local reqId

	if type(body) == "table" then
		body = cjson.encode(body)
	end

	if method == "GET" then
		reqId = self:get(path, cb, params)
	elseif method == "POST" then
		reqId = self:post(path, body, cb)
	elseif method == "PUT" then
		reqId = self:put(path, body, cb)
	elseif method == "DELETE" then
		reqId = self:del(path, cb)
	end

	local guardobj = reqId

	if uniq == true then
		guardobj = path
	elseif uniq ~= nil then
		guardobj = uniq
	end

	local e_guarder = self.guarder

	if not e_guarder then
		if not env[self] then
			env[self] = {}
		end

		if not env[self].requests_guarder then
			env[self].requests_guarder = guarder.new()
		end

		e_guarder = env[self].requests_guarder
	end

	e_guarder:releaseAcquire(guardobj, function()
		self:cancel(reqId)
	end)
	coroutine.yield()

	local body

	if not config or not config.ignoreBody then
		body = self:getBodyFromReceivedRequest(reqId)
	end

	local headers

	if config and config.getHeaders then
		headers = self:getHeadersFromReceivedRequest(reqId)
	end

	if not config or not config.dontClean then
		self:cleanReceivedRequest(reqId)
	end

	e_guarder:remove(guardobj)

	return body, headers
end

function ProtocolHttp:asyncGet(path, params, uniq, config)
	local env = getfenv(2)

	return internalAsyncMethod(self, uniq, config, env, "GET", path, nil, params)
end

function ProtocolHttp:asyncPost(path, body, uniq, config)
	local env = getfenv(2)

	return internalAsyncMethod(self, uniq, config, env, "POST", path, body)
end

function ProtocolHttp:asyncPut(path, body, uniq, config)
	local env = getfenv(2)

	return internalAsyncMethod(self, uniq, config, env, "PUT", path, body)
end

function ProtocolHttp:asyncDel(path, uniq, config)
	local env = getfenv(2)

	return internalAsyncMethod(self, uniq, config, env, "DELETE", path)
end

function ProtocolHttp:cancelEnvRequests()
	local env = getfenv(2)
	local e_guarder = self.guarder or env[self] and env[self].requests_guarder

	if not e_guarder then
		return
	end

	e_guarder:releaseAll()
	self:tryToReconnectToSpeedupCancelRequests(2000)
end

function downloadImage(url, startCallback, finishCallback, forceDownload)
	local filename = "img-" .. g_crypt.sha1(url):sub(1, 8)
	local ext = url:match("^.+(%.[a-zA-Z0-9]+)$")

	if ext then
		filename = filename .. ext
	end

	local filenamePath = "/mydata/" .. filename

	if not forceDownload and g_resources.fileExists(filenamePath) then
		g_textures.preload(filenamePath)
		finishCallback(filenamePath, nil, true)

		return
	end

	if startCallback then
		startCallback()
	end

	local proto = url:match("(.+)://"):lower()
	local host = url:match("://([^/]+)/"):lower()
	local path = url:match("://[^/]+(/.*)$")
	local port = 80
	local secure = false

	if proto == "http" then
		-- block empty
	elseif proto == "https" then
		secure = true
		port = 443
	else
		error("unknown url proto")
	end

	local http = ProtocolHttp.create()

	http:setRequestHeaderField("Content-Type", "application/json;charset=utf-8")
	http:setRequestHeaderField("Accept", "image/*, application/json, text/plain, */*")
	http:setRequestHeaderField("Connection", "close")
	http:connect(host, port, secure)

	local req

	req = http:get(path, function(status, body)
		if status == HttpStatus.Ok then
			body = http:getBodyFromReceivedRequest(req)

			g_resources.writeFileContents(filenamePath, body)
			g_textures.preload(filenamePath)
			finishCallback(filenamePath)
		else
			finishCallback(nil, body)
		end
	end)
end
