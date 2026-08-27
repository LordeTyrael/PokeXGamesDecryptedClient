-- chunkname: @/assets/modules/stdlib/util.klua

G = G or {}
GPT = GPT or {}

function persistenttable(name)
	if GPT[name] == nil then
		GPT[name] = {}
	end

	return GPT[name]
end

function newclass(name)
	if not name then
		lError("New class has no name.")
	end

	local class = {}

	function class.internalCreate()
		local instance = {}

		for k, v in pairs(class) do
			instance[k] = v
		end

		return instance
	end

	class.create = class.internalCreate

	function class.getClassName()
		return name
	end

	return class
end

function extends(base, name)
	if not name then
		error("Extended class has no name.")
	end

	local derived = {}

	function derived.internalCreate(...)
		local instance = base.create(...)

		for k, v in pairs(derived) do
			instance[k] = v
		end

		return instance
	end

	derived.create = derived.internalCreate

	function derived.getClassName()
		return name
	end

	return derived
end

function trycall(f)
	local status, ret = epcall(f)

	if status then
		return ret
	else
		lError(ret)
	end
end

function try(f, catch_f)
	local status, exception = pcall(f)

	if not status then
		catch_f(exception)
	end
end

function newsingleton(name)
	_G[name] = {}
end

function getfsrcpath(depth)
	depth = depth or 2

	local info = debug.getinfo(1 + depth, "Sn")
	local path

	if info.short_src then
		path = info.short_src:match("(.*)/.*")
	end

	if not path then
		path = "/"
	elseif path:sub(0, 1) ~= "/" then
		path = "/" .. path
	end

	return path
end

function resolvepath(filePath, depth)
	if not filePath then
		return nil
	end

	depth = depth or 1

	if filePath then
		if filePath:sub(0, 1) ~= "/" then
			local basepath = getfsrcpath(depth + 1)

			if basepath:sub(#basepath) ~= "/" then
				basepath = basepath .. "/"
			end

			return basepath .. filePath
		else
			return filePath
		end
	else
		local basepath = getfsrcpath(depth + 1)

		if basepath:sub(#basepath) ~= "/" then
			basepath = basepath .. "/"
		end

		return basepath
	end
end

function runinsandbox(func, ...)
	if type(func) == "string" then
		func, err = loadfile(resolvepath(func, 2))

		if not func then
			error(err)
		end
	end

	local env = {}
	local oldenv = getfenv(0)

	setmetatable(env, {
		__index = oldenv
	})
	setfenv(0, env)
	func(...)
	setfenv(0, oldenv)

	return env
end

function unpackargs(...)
	return ...
end

function getFormattedStartupOptions()
	local ignoredArgs = {
		"-gal",
		"-game-login",
		"-login"
	}
	local args = g_app.getStartupOptions()

	if args[1] then
		args[1] = args[1]:match("[^\\/]*$")
	end

	local ret = {}
	local i = 1

	while i <= #args do
		local foundArg = false

		for _, ignoredArg in ipairs(ignoredArgs) do
			if args[i] == ignoredArg then
				i = i + 2
				foundArg = true

				break
			elseif args[i]:sub(1, #ignoredArg + 1) == ignoredArg .. "=" then
				i = i + 1
				foundArg = true

				break
			end
		end

		if not foundArg then
			ret[#ret + 1] = args[i]
			i = i + 1
		end
	end

	return table.concat(ret, " ")
end
