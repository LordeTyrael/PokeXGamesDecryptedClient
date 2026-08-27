-- chunkname: @/assets/modules/stdlib/string.klua

local escapeHtmlTable = {
	[">"] = "&gt;",
	["<"] = "&lt;",
	["\\"] = "&bsol;",
	["&"] = "&amp;"
}

function string:escapehtml()
	return string.gsub(self, "[&<>\\]", escapeHtmlTable)
end

function string.striphtml(text)
	if not text then
		return ""
	end

	text = text:gsub("<.->", "")
	text = text:gsub("&nbsp;", " "):gsub("&lt;", "<"):gsub("&gt;", ">"):gsub("&quot;", "\""):gsub("&apos;", "'"):gsub("&amp;", "&")
	text = text:gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")

	return text
end

local function chatToHex(c)
	return string.format("%%%02X", string.byte(c))
end

function string:urlencode()
	self = self:gsub("\n", "\r\n")
	self = self:gsub("([^%w ])", chatToHex)
	self = self:gsub(" ", "+")

	return self
end

function string:split(delim, keepEmpty)
	local start = 1
	local results = {}

	while true do
		local pos = string.find(self, delim, start, true)

		if not pos then
			break
		end

		table.insert(results, string.sub(self, start, pos - 1))

		start = pos + string.len(delim)
	end

	table.insert(results, string.sub(self, start))

	if not keepEmpty then
		table.removevalue(results, "")
	end

	return results
end

function string:starts(start)
	return string.sub(self, 1, #start) == start
end

function string:ends(test)
	return test == "" or string.sub(self, -string.len(test)) == test
end

function string:trim()
	return string.match(self, "^%s*(.*%S)") or ""
end

function string:splitTrimmed(sep)
	local res = {}

	for v in self:gmatch("([^" .. sep .. "]+)") do
		res[#res + 1] = v:trim()
	end

	return res
end

function string:explode(sep, limit)
	if type(sep) ~= "string" or tostring(self):len() == 0 or sep:len() == 0 then
		return {}
	end

	local i, pos, tmp, t = 0, 1, "", {}

	for s, e in function()
		return string.find(self, sep, pos)
	end do
		tmp = self:sub(pos, s - 1):trim()

		table.insert(t, tmp)

		pos = e + 1
		i = i + 1

		if limit ~= nil and i == limit then
			break
		end
	end

	tmp = self:sub(pos):trim()

	table.insert(t, tmp)

	return t
end

function string:capitalize()
	return string.upper(string.sub(self, 1, 1)) .. string.sub(self, 2)
end

function string:insert(pos, str)
	return string.sub(self, 0, pos - 1) .. str .. string.sub(self, pos)
end

function string:localenumber(decimalMark, thousandsSeparator)
	local fract = string.split(self, ".")
	local integer = fract[1]
	local decimal = fract[2]
	local prefix = integer:match("^[^%d]*") or ""

	integer = integer:sub(#prefix + 1)

	local len = #integer

	for i = len, 1, -1 do
		if (len - i + 1) % 3 == 0 and i ~= 1 then
			integer = string.insert(integer, i, thousandsSeparator)
		end
	end

	if decimal then
		return prefix .. integer .. decimalMark .. decimal
	end

	return prefix .. integer
end

function string:countpattern(pattern, plain)
	local count = 0
	local start = 1
	local len = string.len(pattern)

	while true do
		start = string.find(self, pattern, start, plain)

		if not start then
			break
		end

		start = start + len
		count = count + 1
	end

	return count
end

function string:ucwords()
	return self:gsub("(%a)(%w*)", function(a, b)
		return string.upper(a) .. b
	end)
end

function string:ucnonspaces()
	return self:gsub("(%S)(%w*)", function(a, b)
		return string.upper(a) .. b
	end)
end

function string:camelize()
	return self:gsub("[-_ ](%a)(%w*)", function(a, b)
		return string.upper(a) .. b
	end):capitalize()
end

function string:countch(ch)
	local s, count = self:gsub(ch, ch)

	return count
end

function string:limitwords(maxlen)
	local ret = ""

	for w in self:gmatch("%S+") do
		if maxlen >= #ret + #w + 1 then
			if #ret == 0 then
				ret = w
			else
				ret = ret .. " " .. w
			end
		elseif #ret > 0 then
			return ret
		else
			return w:sub(1, maxlen)
		end
	end

	return ret
end

function string.fromhex(str)
	return (str:gsub("..", function(cc)
		return string.char(tonumber(cc, 16))
	end))
end

function string.tohex(str)
	return (str:gsub(".", function(c)
		return string.format("%02X", string.byte(c))
	end))
end

function string.utf8charbytes(str, i)
	i = i or 1

	local c = string.byte(str, i)

	if not c then
		return 0
	elseif c > 0 and c <= 127 then
		return 1
	elseif c >= 194 and c <= 223 then
		return 2
	elseif c >= 224 and c <= 239 then
		return 3
	elseif c >= 240 and c <= 244 then
		return 4
	end
end

function string.utf8len(str, withBytes)
	local pos = 1
	local bytes = string.len(str)
	local len = 0

	while pos <= bytes do
		local charBytes = string.utf8charbytes(str, pos)

		len = len + (withBytes and charBytes or 1)
		pos = pos + charBytes
	end

	return len
end

function string.utf8pos(str, bytes)
	local pos = 1
	local len = 0

	while pos <= bytes do
		local charBytes = string.utf8charbytes(str, pos)

		if charBytes == 0 then
			lError("Invalid utf8 \"%s\" pos %s", str, tostring(pos))

			return 0
		end

		len = len + 1
		pos = pos + charBytes
	end

	return len
end

function string.utf8sub(str, i, j)
	j = j or -1

	if i == nil then
		return ""
	end

	local pos = 1
	local bytes = string.len(str)
	local len = 0
	local l = i >= 0 and j >= 0 or string.utf8len(str)
	local startChar = i >= 0 and i or l + i + 1
	local endChar = j >= 0 and j or l + j + 1

	if endChar < startChar then
		return ""
	end

	local startByte, endByte = 1, bytes

	while pos <= bytes do
		len = len + 1

		if len == startChar then
			startByte = pos
		end

		pos = pos + string.utf8charbytes(str, pos)

		if len == endChar then
			endByte = pos - 1

			break
		end
	end

	return string.sub(str, startByte, endByte)
end

function string.utf8bytes(str, i)
	i = i or 1

	local c = string.byte(str, i)

	if not c then
		return nil, 0
	end

	if c >= 0 and c <= 127 then
		return c, 1
	elseif c >= 194 and c <= 223 then
		local c2 = string.byte(str, i + 1)

		if not c2 then
			return nil, 0
		end

		return (c - 192) * 64 + (c2 - 128), 2
	elseif c >= 224 and c <= 239 then
		local c2, c3 = string.byte(str, i + 1, i + 2)

		if not c2 or not c3 then
			return nil, 0
		end

		return (c - 224) * 4096 + (c2 - 128) * 64 + (c3 - 128), 3
	elseif c >= 240 and c <= 244 then
		local c2, c3, c4 = string.byte(str, i + 1, i + 3)

		if not c2 or not c3 or not c4 then
			return nil, 0
		end

		return (c - 240) * 262144 + (c2 - 128) * 4096 + (c3 - 128) * 64 + (c4 - 128), 4
	end

	return nil, 0
end

function string.utf8hascharacters(str, characters)
	local chars = {}

	for _, char in ipairs(characters) do
		chars[char] = true
	end

	local pos = 1
	local bytes = string.len(str)
	local charIndex = 1

	while pos <= bytes do
		local charBytes = string.utf8charbytes(str, pos)
		local char = str:sub(pos, pos + charBytes - 1)

		if chars[char] then
			return charIndex, char
		end

		pos = pos + charBytes
		charIndex = charIndex + 1
	end
end

function string.utf8replace(str, mapping)
	local pos = 1
	local bytes = string.len(str)
	local charbytes
	local newstr = {}

	while pos <= bytes do
		charbytes = string.utf8charbytes(str, pos)

		local c = string.sub(str, pos, pos + charbytes - 1)

		table.insert(newstr, mapping[c] or c)

		pos = pos + charbytes
	end

	return table.concat(newstr)
end

function string.utf8upper(str)
	return string.utf8replace(str, UTF8LowerToUpper)
end

function string.utf8lower(str)
	return string.utf8replace(str, UTF8UpperToLower)
end

function string.formatStrings(tableStrings, andOr, func)
	if andOr == nil then
		andOr = tr("and")
	end

	local ret = ""
	local tableSize = #tableStrings

	for i, str in ipairs(tableStrings) do
		if func then
			str = func(str)
		end

		if i > 1 then
			ret = ret .. (i == tableSize and " " .. andOr .. " " or ", ")
		end

		ret = ret .. str
	end

	return ret
end

function string.sequentialFind(str, find)
	local pos = 1
	local length = string.len(find)
	local searchPos = 1
	local found = true

	while pos <= length do
		local char = string.sub(find, pos, pos)
		local newSearchPos = string.find(str, char, searchPos, true)

		if newSearchPos then
			searchPos = newSearchPos + 1
			pos = pos + 1
		else
			found = false

			break
		end
	end

	return found
end

function string.matchWholeWord(str, word)
	local pattern = "%f[%w]" .. word .. "%f[%W]"

	return string.find(str, pattern)
end

string.toUTF8 = latin1toutf8
string.toLatin1 = utf8tolatin1
