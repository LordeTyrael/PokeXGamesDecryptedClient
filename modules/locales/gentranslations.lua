-- chunkname: @/assets/modules/locales/gentranslations.klua

function findTranslationCalls(buffer)
	local calls = {}
	local length = #buffer
	local _, first, starter
	local lines = 1

	while true do
		local lastFirst = first

		_, first, starter = buffer:find("[^%w_]tr%s*%(([\"'])", first)

		if not first then
			break
		end

		while true do
			_, lastFirst = buffer:find("\n", lastFirst)

			if not lastFirst or first <= lastFirst then
				break
			else
				lines = lines + 1
				lastFirst = lastFirst + 1
			end
		end

		if starter == "(" then
			first = first + 1
		end

		local last = first
		local start
		local lastChar = ""
		local data = true

		while last <= length do
			local char = buffer:sub(last, last)

			if not start then
				if char == "\"" or char == "'" then
					start = char
				else
					data = false

					break
				end
			elseif char == start and lastChar ~= "\\" then
				break
			end

			last = last + 1
			lastChar = char
		end

		if length < last then
			break
		end

		if data then
			local text = buffer:sub(first, last)

			table.insert(calls, {
				text = loadstring(string.format("return %s", text))(),
				line = lines
			})
		end

		first = last + 1
	end

	return calls
end

function searchTr(folderPath, result)
	local files = g_resources.listDirectoryFilesRecursive(folderPath, folderPath)

	for _, file in ipairs(files) do
		if string.find(file, ".lua", 1, true) or string.find(file, ".lui", 1, true) then
			local trList = findTranslationCalls(g_resources.readFileContents(file))

			for _, value in ipairs(trList) do
				if not result[value.text] then
					result[value.text] = {}
				end

				table.insert(result[value.text], string.format("%s:%d", file, value.line))
			end
		end
	end
end

function getContextTranslations()
	local results = {}

	searchTr("/assets/", results)

	local sortedResults = {}

	for value, references in pairs(results) do
		table.insert(sortedResults, {
			phrase = value,
			references = references
		})
	end

	table.sort(sortedResults, function(a, b)
		return a.phrase < b.phrase
	end)

	return sortedResults
end
