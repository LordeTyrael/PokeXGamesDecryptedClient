-- chunkname: @/assets/modules/netlib/outputmessage.klua

if OutputMessage == nil then
	return
end

local minSafeInteger = -9007199254740991
local maxSafeInteger = 9007199254740991
local UINT8_MAX = 255
local UINT16_MAX = 65535
local UINT32_MAX = 4294967295
local INT8_MIN = -128
local INT16_MIN = -32768
local INT32_MIN = -2147483648
local FLT_MIN = -3.4028234663853e+38
local FLT_MAX = 3.4028234663853e+38

local function is_array(t)
	local i = 0

	for _ in pairs(t) do
		i = i + 1

		if t[i] == nil then
			return false
		end
	end

	return true
end

local arrayEnabled = false

function OutputMessage.setArrayEnabled(enabled)
	arrayEnabled = enabled
end

local stringNumberEnabled = true

function OutputMessage.setStringNumberEnabled(enabled)
	stringNumberEnabled = enabled
end

function OutputMessage:addData(data)
	local dataType = type(data)

	if dataType == "boolean" then
		self:addU8(NetworkMessageTypes.Boolean)
		self:addU8(data and 1 or 0)
	elseif dataType == "number" then
		self:addNumberData(data)
	elseif dataType == "string" then
		self:addU8(NetworkMessageTypes.String)
		self:addString(data)
	elseif dataType == "table" then
		if arrayEnabled and is_array(data) then
			self:addU8(NetworkMessageTypes.Array)
			self:addArray(data)
		else
			self:addU8(NetworkMessageTypes.Table)
			self:addTable(data)
		end
	elseif dataType == "nil" then
		self:addU8(NetworkMessageTypes.Nil)
	else
		lTraceError("Invalid data type " .. dataType)
	end
end

function OutputMessage:addNumberData(data)
	if stringNumberEnabled then
		if math.isu8(data) then
			self:addU8(NetworkMessageTypes.U8)
			self:addU8(data)
		elseif math.isu16(data) then
			self:addU8(NetworkMessageTypes.U16)
			self:addU16(data)
		elseif math.isu32(data) then
			self:addU8(NetworkMessageTypes.U32)
			self:addU32(data)
		elseif math.isu64(data) then
			self:addU8(NetworkMessageTypes.U64)
			self:addU64(data)
		else
			self:addU8(NetworkMessageTypes.NumberString)
			self:addString(tostring(data))
		end
	elseif math.isinteger(data) and data >= minSafeInteger and data <= maxSafeInteger then
		if data < 0 then
			if data >= INT8_MIN then
				self:addU8(NetworkMessageTypes.I8)
				self:addI8(data)
			elseif data >= INT16_MIN then
				self:addU8(NetworkMessageTypes.I16)
				self:addI16(data)
			elseif data >= INT32_MIN then
				self:addU8(NetworkMessageTypes.I32)
				self:addI32(data)
			else
				self:addU8(NetworkMessageTypes.I64)
				self:addI64(data)
			end
		elseif data <= UINT8_MAX then
			self:addU8(NetworkMessageTypes.U8)
			self:addU8(data)
		elseif data <= UINT16_MAX then
			self:addU8(NetworkMessageTypes.U16)
			self:addU16(data)
		elseif data <= UINT32_MAX then
			self:addU8(NetworkMessageTypes.U32)
			self:addU32(data)
		else
			self:addU8(NetworkMessageTypes.U64)
			self:addU64(data)
		end
	elseif data >= FLT_MIN and data <= FLT_MAX and self:canAddFloat(data) then
		self:addU8(NetworkMessageTypes.Float)
		self:addFloat(data)
	else
		self:addU8(NetworkMessageTypes.Double)
		self:addDouble(data)
	end
end

function OutputMessage:addTable(data)
	local size = 0
	local sizePos = self:getWritePos()

	self:addU16(size)

	local sizeSize = self:getWritePos() - sizePos

	for key, value in pairs(data) do
		self:addData(key)
		self:addData(value)

		size = size + 1
	end

	local currentPos = self:getWritePos()

	self:setWritePos(sizePos)
	self:addU16(size)
	self:setMessageSize(self:getMessageSize() - sizeSize)
	self:setWritePos(currentPos)
end

function OutputMessage:addArray(data)
	local size = 0
	local sizePos = self:getWritePos()

	self:addU16(size)

	local sizeSize = self:getWritePos() - sizePos

	for i, value in ipairs(data) do
		self:addData(value)

		size = size + 1
	end

	local currentPos = self:getWritePos()

	self:setWritePos(sizePos)
	self:addU16(size)
	self:setMessageSize(self:getMessageSize() - sizeSize)
	self:setWritePos(currentPos)
end

function OutputMessage:addColor(color)
	self:addU8(color.r)
	self:addU8(color.g)
	self:addU8(color.b)
	self:addU8(color.a)
end

function OutputMessage:addPosition(position)
	self:addU16(position.x)
	self:addU16(position.y)
	self:addU8(position.z)
end
