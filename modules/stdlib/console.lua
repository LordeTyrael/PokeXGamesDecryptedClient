-- chunkname: @/assets/modules/stdlib/console.klua

console = {}

function console.tostring(v)
	if type(v) == "table" then
		return table.tostring(v)
	else
		return tostring(v)
	end
end

function console.log(...)
	local size = select("#", ...)
	local t = {}

	for index = 1, size do
		local v = select(index, ...)

		table.insert(t, console.tostring(v))
	end

	print(table.concat(t, " "))
end

dump = console.log
