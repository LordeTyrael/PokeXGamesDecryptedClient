-- chunkname: @/assets/modules/gamelib/extended.klua

local opcodeCallbacks = {}
local extendedCallbacks = {}

local function hasExtendedOpcode(opcode, func)
	if not callback then
		return extendedCallbacks[opcode] ~= nil
	end

	return extendedCallbacks[opcode] and _.toBoolean(_.findWhere(extendedCallbacks[opcode], {
		func = func
	}))
end

function ProtocolGame:onOpcode(opcode, msg)
	for i, callback in pairs(opcodeCallbacks) do
		if i == opcode then
			callback(self, msg)

			return true
		end
	end

	return false
end

function ProtocolGame:onExtendedOpcode(opcode, buffer)
	local callbacks = extendedCallbacks[opcode]

	if callbacks then
		for v in values(callbacks) do
			v.callback(self, opcode, buffer)
		end
	end
end

function ProtocolGame.registerOpcode(opcode, callback)
	if opcodeCallbacks[opcode] then
		error("opcode " .. opcode .. " already registered will be overriden")
	end

	opcodeCallbacks[opcode] = callback
end

function ProtocolGame.unregisterOpcode(opcode)
	opcodeCallbacks[opcode] = nil
end

function ProtocolGame.registerExtendedOpcode(opcode, callback, force, func)
	if not callback or type(callback) ~= "function" then
		error("Invalid callback.")
	end

	if opcode < 0 or opcode > 255 then
		error("Invalid opcode. Range: 0-255")
	end

	func = func or callback

	if hasExtendedOpcode(opcode, func) and not force then
		error("Opcode is already taken.")
	end

	if not extendedCallbacks[opcode] then
		extendedCallbacks[opcode] = {}
	end

	_.push(extendedCallbacks[opcode], {
		callback = callback,
		func = func
	})
end

function ProtocolGame.unregisterExtendedOpcode(opcode, func)
	if opcode < 0 or opcode > 255 then
		error("Invalid opcode. Range: 0-255")
	end

	if not hasExtendedOpcode(opcode, func) then
		error("Opcode is not registered.")
	end

	if not func then
		extendedCallbacks[opcode] = nil
	else
		_.pull(extendedCallbacks[opcode], _.findWhere(extendedCallbacks[opcode], {
			func = func
		}))
	end
end

function g_game.sendExtended(id, ...)
	local protocol = g_game.getProtocolGame()

	if not protocol or not protocol:isConnected() then
		return
	end

	local msg = OutputMessage.create()

	for k, v in pairs({
		...
	}) do
		msg:addData(v)
	end

	protocol:sendExtendedOpcode(id, msg:getBuffer())
end

function g_game.handleExtended(id, func)
	ProtocolGame.registerExtendedOpcode(id, function(protocol, opcode, buffer)
		local msg = InputMessage.create()

		msg:setBuffer(buffer)

		local res = msg:getData()

		func(unpack(res))
	end, true, func)
end

function g_game.unhandleExtended(id, func)
	ProtocolGame.unregisterExtendedOpcode(id, func)
end
