-- chunkname: @/assets/modules/gamelib/gameweb.klua

local _connectProtocol, _disconnectProtocol

if not g_gameWeb then
	g_gameWeb = ProtocolHttp.create()
	g_http = g_gameWeb
end

if not g_internalGameWeb then
	g_internalGameWeb = ProtocolHttp.create()
end

local GameWebSession = {}
local GameWebSession_mt = {
	__index = GameWebSession
}

function initWebProtocols()
	g_gameWeb:setup(WEBSITE_HOST, WEBSITE_URL, WEBSITE_PORTS, true)
	g_internalGameWeb:setup(INTERNAL_WEBSITE_HOST, INTERNAL_WEBSITE_URL, INTERNAL_WEBSITE_PORTS)
end

function terminateWebProtocols()
	_disconnectProtocol(g_gameWeb)
	_disconnectProtocol(g_internalGameWeb)
end

function _connectProtocol(protocol)
	protocol:connect(protocol.host, protocol.ports[1], true)

	if #protocol.ports > 1 then
		protocol:findUsablePort()
	end
end

function _disconnectProtocol(protocol)
	protocol:disconnect()

	if protocol.portConnections then
		for connection in ivalues(protocol.portConnections) do
			connection:close(true)
		end

		protocol.portConnections = nil
	end

	if not g_app.isStopping() then
		return
	end

	if protocol == g_gameWeb then
		g_http = nil
		g_gameWeb = nil
	elseif protocol == g_internalGameWeb then
		g_internalGameWeb = nil
	end
end

function ProtocolHttp:setup(host, url, ports, mustConnect)
	self.host = host
	self.url = url
	self.ports = ports

	self:setCookiesEnabled(true)
	self:setRequestHeaderField("Content-Type", "application/json;charset=utf-8")
	self:setRequestHeaderField("Accept", "application/json, text/plain, */*")
	self:setRequestHeaderField("Connection", "keep-alive")
	self:setRequestHeaderField("Origin", url)
	self:setRequestHeaderField("Referer", url)
	self:setRequestHeaderField("User", url)
	self:setRequestHeaderField("X-Requested-With", "f87d8265e02127171cc1d0a6e333275c595e0c55")

	if mustConnect then
		_connectProtocol(self)
	end
end

function ProtocolHttp:findUsablePort()
	self.portConnections = {}

	for port in ivalues(self.ports) do
		local connection = ConnectionSsl.create()

		connection:connect(self.host, port, function()
			self:choosePort(port)
		end)
		table.insert(self.portConnections, connection)
	end
end

function ProtocolHttp:choosePort(port)
	self:connect(self.host, port, true)

	for connection in ivalues(self.portConnections) do
		self:close(true)
	end

	self.portConnections = nil
end

function ProtocolHttp:newSession(guard)
	return GameWebSession.new(self, guard)
end

function GameWebSession.new(http, guard)
	local self = {}

	setmetatable(self, GameWebSession_mt)

	self.http = http

	if guard then
		self.guard = guard
	else
		self.guard = guarder.new()
	end

	return self
end

local function internalAsyncMethod(self, method, path, body, uniq)
	local co = coroutine.running()

	local function cb(status, resbody, ...)
		if status == HttpStatus.Ok then
			coroutine.resume_traceback(co, resbody, ...)
		elseif status == HttpStatus.OperationAborted then
			-- block empty
		else
			coroutine.throw(co, newException("HttpError", resbody, status))
		end
	end

	local req
	local http = self.http

	if method == "GET" then
		req = http:get(path, cb, body)
	elseif method == "POST" then
		req = http:post(path, body, cb)
	elseif method == "PUT" then
		req = http:put(path, body, cb)
	elseif method == "DELETE" then
		req = http:del(path, cb)
	else
		error("unknown method " .. method)
	end

	local guardobj = req

	if uniq == true then
		guardobj = path
	elseif uniq ~= nil then
		guardobj = uniq
	end

	self.guard:releaseAcquire(guardobj, function()
		http:cancel(req)
	end)
	coroutine.yield()

	local body = http:getBodyFromReceivedRequest(req)
	local headers = http:getHeadersFromReceivedRequest(req)

	http:cleanReceivedRequest(req)

	return body, headers
end

function GameWebSession:asyncGet(path, uniq, params)
	return internalAsyncMethod(self, "GET", path, params, uniq)
end

function GameWebSession:asyncPost(path, body, uniq)
	return internalAsyncMethod(self, "POST", path, body, uniq)
end

function GameWebSession:asyncPut(path, body, uniq)
	return internalAsyncMethod(self, "PUT", path, body, uniq)
end

function GameWebSession:asyncDel(path, uniq)
	return internalAsyncMethod(self, "DELETE", path, nil, uniq)
end

function GameWebSession:handleException(...)
	return self.http.handleException(...)
end

function GameWebSession:connectProtocol()
	if self.http:hasConnection() then
		return
	end

	_connectProtocol(self.http)
end
