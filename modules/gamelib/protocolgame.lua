-- chunkname: @/assets/modules/gamelib/protocolgame.klua

function ProtocolGame:sendUseOnPokeball(pos, thingId, stackpos, pokeballId)
	local msg = OutputMessage.create()

	msg:addU8(ClientOpcodes.ClientUseItemOnPokeball)
	msg:addPosition(pos)

	if g_game.getFeature(GameFeatures.GameItemIdU32) then
		msg:addU32(thingId)
	else
		msg:addU16(thingId)
	end

	msg:addU8(stackpos)
	msg:addU32(pokeballId)
	self:send(msg)
end

function ProtocolGame:getLoginExtendedData()
	local os = "Windows"
	local signature = ""
	local locale = modules.locales.getName()
	local uuid = g_crypt.getMachineUUID()
	local machineName = string.sub(g_platform.getMachineName(), 1, 32)
	local msg = OutputMessage.create()

	msg:addString(os)
	msg:addString(signature)
	msg:addString(locale)
	msg:addString(uuid)

	if G.loginPassword then
		msg:addString(G.loginPassword)
	else
		msg:addString("")
	end

	msg:addU32(RELEASE_NUMBER)

	if G.specialPassword then
		msg:addString(G.specialPassword)
	else
		msg:addString("")
	end

	if self:isWatch() then
		msg:addString(G.watchPassword or "")
	else
		msg:addString(machineName)
	end

	return msg:getBuffer()
end
