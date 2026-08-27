-- chunkname: @/assets/modules/stdlib/types.klua

function toboolean(v)
	if type(v) == "string" then
		v = v:trim():lower()

		if v == "1" or v == "true" then
			return true
		end
	elseif type(v) == "number" then
		if v == 1 then
			return true
		end
	elseif type(v) == "boolean" then
		return v
	end

	return false
end

function fromboolean(boolean)
	if boolean then
		return "true"
	else
		return "false"
	end
end

function booleantonumber(boolean)
	if boolean then
		return 1
	else
		return 0
	end
end

function numbertoboolean(number)
	if number ~= 0 then
		return true
	else
		return false
	end
end
