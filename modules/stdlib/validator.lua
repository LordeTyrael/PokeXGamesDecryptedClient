-- chunkname: @/assets/modules/stdlib/validator.klua

local valua = {}

_G.valua = valua

local tinsert, setmetatable, len, match, tonumber = table.insert, setmetatable, string.len, string.match, tonumber
local next, type, floor, ipairs = next, type, math.floor, ipairs
local unpack = unpack or table.unpack
local pack = table.pack or function(...)
	return {
		n = select("#", ...),
		...
	}
end

function valua:new(obj)
	obj = obj or {}

	setmetatable(obj, self)

	function self.__index(t, k)
		return function(...)
			local args = pack(...)

			local function f(value)
				return valua["_" .. k](value, unpack(args, 1, args.n))
			end

			tinsert(t.funcs, f)

			return t
		end
	end

	function self.__call(t, value)
		local res = true
		local fres, err

		for i, f in ipairs(t.funcs) do
			fres, err = f(value)
			res = res and fres

			if err then
				break
			end
		end

		return res, err
	end

	obj.funcs = {}

	return obj
end

local function empty(v)
	return not v or type(v) == "string" and len(v) == 0 or type(v) == "table" and not next(v)
end

function valua._len(value, min, max, empty)
	local len = len(value or "")

	if empty and len == 0 then
		return true
	end

	if len < min or max < len then
		return false, tr("should have %d-%d characters", min, max)
	end

	return true
end

function valua._compare(value, another_value)
	if value ~= another_value then
		return false, tr("values are not equal")
	end

	return true
end

function valua._email(value)
	if not value:match("^[%w+%.%-_]+@[%w+%.%-_]+%.%a%a+$") then
		return false, tr("is not a valid email address")
	end

	return true
end

function valua._match(value, pattern, error)
	local desc = error or tr("does not match pattern")

	if not value:match(pattern) then
		return false, desc
	end

	return true
end

function valua._alnum(value)
	if value:match("%W") then
		return false, tr("contains improper characters")
	end

	return true
end

function valua._contains(value, substr)
	if not value:find(substr) then
		return false, tr("does not contain '%s'", substr)
	end

	return true
end

function valua._no_white(value)
	if value:find("%s") then
		return false, tr("must not contain white spaces")
	end

	return true
end

function valua._min(value, n)
	if value < n then
		return false, tr("must be greater than %d", n)
	end

	return true
end

function valua._max(value, n)
	if n < value then
		return false, tr("must not be greater than %d", n)
	end

	return true
end

function valua._integer(value)
	if floor(value) ~= value then
		return false, tr("must be an integer")
	end

	return true
end

function valua._date(value, format)
	local valid = true

	if match(value, "^%d+%p%d+%p%d%d%d%d$") then
		local d, m, y

		if format and format:lower() == "us" then
			m, d, y = match(value, "(%d+)%p(%d+)%p(%d+)")
		elseif format and format:lower() == "iso" then
			y, m, d = match(value, "(%d+)%p(%d+)%p(%d+)")
		else
			d, m, y = match(value, "(%d+)%p(%d+)%p(%d+)")
		end

		d, m, y = tonumber(d), tonumber(m), tonumber(y)

		local dm2 = d * m * m

		if (d > 31 or m > 12 or dm2 == 116 or dm2 == 120 or dm2 == 124 or dm2 == 496 or dm2 == 1116 or dm2 == 2511 or dm2 == 3751) and (dm2 ~= 116 or y % 400 ~= 0 and (y % 100 == 0 or y % 4 ~= 0)) then
			valid = false
		end
	else
		valid = false
	end

	if not valid then
		return false, tr("is not a valid date")
	end

	return true
end

function valua._empty(value)
	if not empty(value) then
		return false, tr("must be empty")
	end

	return true
end

function valua._not_empty(value)
	if empty(value) then
		return false, tr("must not be empty")
	end

	return true
end

function valua._type(value, value_type)
	if type(value) ~= value_type then
		return false, tr("must be a %s", value_type)
	end

	return true
end

function valua._boolean(value)
	if type(value) ~= "boolean" then
		return false, tr("must be a boolean")
	end

	return true
end

function valua._number(value)
	if type(value) ~= "number" then
		return false, tr("must be a number")
	end

	return true
end

function valua._string(value)
	if type(value) ~= "string" then
		return false, tr("must be a string")
	end

	return true
end

function valua._not_extra_spaces(value)
	if type(value) ~= "string" then
		return false, tr("must be a string")
	end

	if value ~= string.trim(value) then
		return false, tr("can't have extra spaces")
	end

	if string.match(value, "%s%s") then
		return false, tr("can't have double spaces")
	end

	return true
end

function valua._ucwords(value)
	if type(value) ~= "string" then
		return false, tr("must be a string")
	end

	if value ~= string.ucwords(value) then
		return false, tr("words must start with uppercase letter")
	end

	if string.ucwords(string.lower(value)) ~= string.ucwords(value) then
		return false, tr("only uppercase the first letters of each word")
	end

	return true
end

function valua._in_list(value, list)
	local valid = false

	for _, v in ipairs(list) do
		if value == v then
			valid = true

			break
		end
	end

	if not valid then
		return false, tr("is not in the list")
	end

	return true
end

function valua._check_characters(value, validChars, error)
	local pattern = string.format("[^%s]", validChars)

	if value:find(pattern) then
		return false, error or tr("contains invalid characters")
	end

	return true
end

function valua._not_weak_password(value)
	local weak_passwords = {
		"123456",
		"1234567",
		"12345678",
		"123456789",
		"1234567890",
		"000000",
		"111111",
		"password",
		"123123",
		"abc123",
		"qwerty",
		"abcdef",
		"iloveyou"
	}
	local valid = true

	for _, v in ipairs(weak_passwords) do
		if value == v then
			valid = false

			break
		end
	end

	if not valid then
		return false, tr("is a weak password")
	end

	return true
end

local function _isValidCpfDigit(cpf, cpfDigit)
	local result = 0
	local numbersToCheck = cpfDigit == 1 and 9 or 10
	local digit = numbersToCheck + 1

	for i = 1, numbersToCheck do
		result = result + cpf:sub(i, i) * (digit - (i - 1))
	end

	result = result * 10 % 11

	local digitNumber = tonumber(cpf:sub(digit, digit))

	if result == 10 then
		result = 0
	end

	return result == digitNumber
end

function valua._valid_cpf(value)
	local cpfBlackList = {
		["22222222222"] = true,
		["11111111111"] = true,
		["00000000000"] = true,
		["12345678909"] = true,
		["99999999999"] = true,
		["88888888888"] = true,
		["77777777777"] = true,
		["66666666666"] = true,
		["55555555555"] = true,
		["44444444444"] = true,
		["33333333333"] = true
	}

	if not tonumber(value) then
		return false, tr("CPF must contain only numbers.")
	elseif #value < 11 then
		return false, tr("CPF must have 11 digits.")
	elseif cpfBlackList[value] then
		return false, tr("Please, insert a valid CPF.")
	elseif not _isValidCpfDigit(value, 1) then
		return false, tr("Please, insert a valid CPF.")
	elseif not _isValidCpfDigit(value, 2) then
		return false, tr("Please, insert a valid CPF.")
	end

	return true
end

return valua
