-- chunkname: @/assets/modules/stdlib/math.klua

local U8 = 256
local U16 = 65536
local U32 = 4294967296
local U64 = 1.8446744073709552e+19

math.randomseed(os.time())

function math.round(num, idp)
	local mult = 10^(idp or 0)

	if num >= 0 then
		return math.floor(num * mult + 0.5) / mult
	else
		return math.ceil(num * mult - 0.5) / mult
	end
end

function math.distance(point1, point2)
	return math.sqrt(math.pow(point2.x - point1.x, 2) + math.pow(point2.y - point1.y, 2))
end

function math.clamp(x, min, max)
	return math.max(min, math.min(x, max))
end

function math.random(...)
	local args = {
		...
	}

	if #args >= 2 then
		return math.randomint(args[1], args[2])
	elseif #args == 1 then
		return math.randomint(1, args[1])
	else
		return math.randomreal(0, 1)
	end
end

function math.smoothstep(edge0, edge1, x)
	x = math.clamp((x - edge0) / (edge1 - edge0), 0, 1)

	return x * x * (3 - 2 * x)
end

function math.linearstep(edge0, edge1, x)
	return (x - edge0) / (edge1 - edge0)
end

function math.lerp(a, b, t)
	return a + (b - a) * t
end

function math.hashposition(pos)
	return pos.x + 65536 * pos.y + 4294967296 * pos.z
end

function math.isu8(num)
	return math.isinteger(num) and num >= 0 and num < U8
end

function math.isu16(num)
	return math.isinteger(num) and num >= U8 and num < U16
end

function math.isu32(num)
	return math.isinteger(num) and num >= U16 and num < U32
end

function math.isu64(num)
	return math.isinteger(num) and num >= U32 and num < U64
end

function math.isinteger(num)
	return type(num) == "number" and num == math.floor(num)
end

math.rad2deg = 180 / math.pi
math.deg2rad = math.pi / 180
