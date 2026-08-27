-- chunkname: @/assets/modules/stdlib/settings.klua

function g_settings.set(key, value)
	if type(value) == "boolean" then
		return g_settings.setBoolean(key, value)
	elseif type(value) == "number" then
		return g_settings.setNumber(key, value)
	elseif type(value) == "string" then
		return g_settings.setString(key, value)
	elseif type(value) == "table" then
		return g_settings.setNode(key, OTMLNode.fromValue(value))
	end
end

function g_settings.get(key, def)
	local node = g_settings.getNode(key)

	if node then
		return node:toValue()
	elseif def ~= nil then
		g_settings.set(key, def)

		return def
	end

	return nil
end

function g_settings.getTable(key, def)
	local node = g_settings.getNode(key, def)

	if node then
		local ret = node:toValue()

		if type(ret) == "table" then
			return ret
		end
	end

	return nil
end

function g_settings.setDefault(key, value)
	if g_settings.exists(key) then
		return false
	end

	g_settings.set(key, value)

	return true
end
