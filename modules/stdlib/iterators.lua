-- chunkname: @/assets/modules/stdlib/iterators.klua

function ivalues(t)
	local i = 0

	return function()
		i = i + 1

		local v = t[i]

		if v ~= nil then
			return v
		end
	end
end

function values(t)
	local k

	return function()
		local v

		k, v = next(t, k)

		if k ~= nil then
			return v
		end
	end
end

function zip(...)
	local arrays, ans = {
		...
	}, {}
	local index = 0

	return function()
		index = index + 1

		for i, t in ipairs(arrays) do
			if type(t) == "function" then
				ans[i] = t()
			else
				ans[i] = t[index]
			end

			if ans[i] == nil then
				return
			end
		end

		return unpack(ans)
	end
end

function opairs(list)
	local newList = {}

	for k, _ in pairs(list) do
		newList[#newList + 1] = k
	end

	table.sort(newList, function(a, b)
		return tostring(a) < tostring(b)
	end)

	local index = 1

	return function()
		local keyValue = newList[index]
		local retValue = list[keyValue]

		index = index + 1

		if retValue ~= nil then
			return keyValue, retValue
		end
	end
end
