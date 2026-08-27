-- chunkname: @/assets/modules/stdlib/table.klua

local function table_tostring(t, indent, done)
	done = done or {}
	indent = indent or 0

	assert(type(t) == "table")

	local sb = {}

	for key, value in pairs(t) do
		table.insert(sb, string.rep(" ", indent))

		if type(key) == "number" then
			table.insert(sb, string.format("[%d] = ", key))
		elseif type(key) == "table" then
			table.insert(sb, string.format("[{\n%s", table_tostring(key, indent + 2, done)))
			table.insert(sb, string.rep(" ", indent))
			table.insert(sb, "}] = ")
		else
			table.insert(sb, string.format("[\"%s\"] = ", tostring(key)))
		end

		if type(value) == "table" and not done[value] then
			done[value] = true

			table.insert(sb, "{\n")
			table.insert(sb, table_tostring(value, indent + 2, done))
			table.insert(sb, string.rep(" ", indent))
			table.insert(sb, "},\n")
		elseif type(value) == "number" or type(value) == "boolean" then
			table.insert(sb, string.format("%s,\n", tostring(value)))
		else
			table.insert(sb, string.format("\"%s\",\n", tostring(value)))
		end
	end

	return table.concat(sb)
end

function table.tostring(t, indent, done)
	return "{\n" .. table_tostring(t, 2) .. "}"
end

function table.clear(t)
	for k, v in pairs(t) do
		t[k] = nil
	end
end

function table.copy(t)
	local res = {}

	for k, v in pairs(t) do
		res[k] = v
	end

	return res
end

function table.bubblesort(t, f)
	local count = #t
	local changed

	repeat
		changed = false
		count = count - 1

		for i = 1, count do
			if f(t[i], t[i + 1]) then
				t[i], t[i + 1] = t[i + 1], t[i]
				changed = true
			end
		end
	until changed == false
end

function table.recursivecopy(t)
	local res = {}

	for k, v in pairs(t) do
		if type(v) == "table" then
			res[k] = table.recursivecopy(v)
		else
			res[k] = v
		end
	end

	return res
end

function table.selectivecopy(t, keys)
	local res = {}

	for i, v in ipairs(keys) do
		res[v] = t[v]
	end

	return res
end

function table.selectvalues(t, values)
	local res = {}

	for _, v in pairs(values) do
		if table.contains(t, v) then
			table.insert(res, v)
		end
	end

	return res
end

function table.merge(t, src)
	for k, v in pairs(src) do
		if type(t[k]) == "table" and type(v) == "table" then
			table.merge(t[k], v)
		else
			t[k] = v
		end
	end

	return t
end

function table.mergeNil(t, src)
	for key, value in pairs(src) do
		if type(t[key]) == "nil" then
			t[key] = value
		elseif type(t[key]) == "table" and type(value) == "table" then
			table.mergeNil(t[key], value)
		end
	end
end

function table.find(t, value, lowercase)
	for k, v in pairs(t) do
		if lowercase and type(value) == "string" and type(v) == "string" and v:lower() == value:lower() then
			return k
		end

		if v == value then
			return k
		end
	end
end

function table.findbykey(t, key, lowercase)
	for k, v in pairs(t) do
		if lowercase and type(key) == "string" and type(k) == "string" and k:lower() == key:lower() then
			return v
		end

		if k == key then
			return v
		end
	end
end

function table.contains(t, value, lowercase)
	return table.find(t, value, lowercase) ~= nil
end

function table.findkey(t, key)
	if t and type(t) == "table" then
		for k, v in pairs(t) do
			if k == key then
				return k
			end
		end
	end
end

function table.haskey(t, key)
	return table.findkey(t, key) ~= nil
end

function table.removevalue(t, value)
	for k, v in pairs(t) do
		if v == value then
			table.remove(t, k)

			return true
		end
	end

	return false
end

function table.popvalue(t, value)
	local index

	for k, v in pairs(t) do
		if v == value or not value then
			index = k
		end
	end

	if index then
		table.remove(t, index)

		return true
	end

	return false
end

function table.compare(t, other)
	if type(t) ~= "table" or type(other) ~= "table" then
		return false
	end

	local tableSize = 0

	for k, v in pairs(t) do
		if v ~= other[k] then
			return false
		end

		tableSize = tableSize + 1
	end

	if tableSize ~= table.size(other) then
		return false
	end

	return true
end

function table.empty(t)
	if t and type(t) == "table" then
		return next(t) == nil
	end

	return true
end

function table.permute(t, n, count)
	n = n or #t

	for i = 1, count or n do
		local j = math.random(i, n)

		t[i], t[j] = t[j], t[i]
	end

	return t
end

function table.findbyfield(t, fieldname, fieldvalue)
	for _i, subt in pairs(t) do
		if type(subt) == "table" and subt[fieldname] == fieldvalue then
			return subt
		end
	end

	return nil
end

function table.find_if(t, func)
	for k, v in pairs(t) do
		if func(v) then
			return k
		end
	end

	return nil
end

function table.size(t)
	local size = 0

	for i, n in pairs(t) do
		size = size + 1
	end

	return size
end

function table.collect(t, func)
	local res = {}

	for k, v in pairs(t) do
		local a, b = func(k, v)

		if a and b then
			res[a] = b
		elseif a ~= nil then
			table.insert(res, a)
		end
	end

	return res
end

function table.append(dest, src)
	for k, v in pairs(src) do
		dest[k] = v
	end
end

function table.insertTable(dest, src)
	for i = 1, #src do
		table.insert(dest, src[i])
	end
end

function table.copyShuffled(list, rand)
	local shuffles = {}
	local newList = {}

	for counter = 1, #list do
		table.insert(shuffles, counter)
	end

	while #shuffles > 0 do
		local choosedRandom = rand and rand(1, #shuffles) or math.random(1, #shuffles)

		table.insert(newList, list[shuffles[choosedRandom]])
		table.remove(shuffles, choosedRandom)
	end

	return newList
end

if not table.pack then
	function table.pack(...)
		return {
			n = select("#", ...),
			...
		}
	end
end
