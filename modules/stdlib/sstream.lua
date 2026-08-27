-- chunkname: @/assets/modules/stdlib/sstream.klua

sstream = {}

local sstream_mt = {
	__index = sstream
}

function sstream.new()
	local self = {}

	setmetatable(self, sstream_mt)

	return self
end

function sstream:add(str, ...)
	if not str then
		return
	end

	table.insert(self, str)
	self:add(...)
end

function sstream:addln(str, ...)
	if not str then
		table.insert(self, "\n")

		return
	end

	table.insert(self, str)
	self:addln(...)
end

function sstream:string()
	return table.concat(self)
end
