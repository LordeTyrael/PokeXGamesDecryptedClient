-- chunkname: @/assets/modules/netlib/inputmessage.klua

if InputMessage == nil then
	return
end

function InputMessage:getData()
	local dataType = self:getU8()

	return self:internalGetData(dataType)
end

function InputMessage:internalGetData(dataType)
	if dataType == NetworkMessageTypes.Boolean then
		return self:getU8() ~= 0
	elseif dataType == NetworkMessageTypes.U8 then
		return self:getU8()
	elseif dataType == NetworkMessageTypes.U16 then
		return self:getU16()
	elseif dataType == NetworkMessageTypes.U32 then
		return self:getU32()
	elseif dataType == NetworkMessageTypes.U64 then
		return self:getU64()
	elseif dataType == NetworkMessageTypes.I8 then
		return self:getI8()
	elseif dataType == NetworkMessageTypes.I16 then
		return self:getI16()
	elseif dataType == NetworkMessageTypes.I32 then
		return self:getI32()
	elseif dataType == NetworkMessageTypes.I64 then
		return self:getI64()
	elseif dataType == NetworkMessageTypes.Float then
		return self:getFloat()
	elseif dataType == NetworkMessageTypes.Double then
		return self:getDouble()
	elseif dataType == NetworkMessageTypes.NumberString then
		return tonumber(self:getString())
	elseif dataType == NetworkMessageTypes.String then
		return self:getString()
	elseif dataType == NetworkMessageTypes.Table then
		return self:getTable()
	elseif dataType == NetworkMessageTypes.Item then
		return ProtocolGame.getItem(self, 0)
	elseif dataType == NetworkMessageTypes.Array then
		return self:getArray()
	elseif dataType == NetworkMessageTypes.Outfit then
		return ProtocolGame.getOutfit(self, 0)
	elseif dataType == NetworkMessageTypes.Effect then
		return ProtocolGame.getThingId(self, 2, 0, false)
	elseif dataType == NetworkMessageTypes.Missile then
		return ProtocolGame.getThingId(self, 3, 0, false)
	elseif dataType == NetworkMessageTypes.CompressedString then
		return self:getCompressedString()
	elseif dataType == NetworkMessageTypes.Nil then
		return nil
	else
		lTraceError("Unknown data type " .. dataType)
	end

	return nil
end

function InputMessage:getArray()
	local ret = {}
	local size = self:getU16()

	for i = 1, size do
		local value = self:getData()

		ret[i] = value
	end

	return ret
end

function InputMessage:getTable()
	local ret = {}
	local size = self:getU16()

	for i = 1, size do
		local index = self:getData()
		local value = self:getData()

		ret[index] = value
	end

	return ret
end

function InputMessage:getColor()
	local color = {}

	color.r = self:getU8()
	color.g = self:getU8()
	color.b = self:getU8()
	color.a = self:getU8()

	return color
end

function InputMessage:getPosition()
	local position = {}

	position.x = self:getU16()
	position.y = self:getU16()
	position.z = self:getU8()

	return position
end
