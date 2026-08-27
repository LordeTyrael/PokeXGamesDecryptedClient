-- chunkname: @/assets/modules/terminal/commands.klua

local function pcolored(text, color)
	color = color or "white"

	modules.terminal.addLine(tostring(text), color)
end

function clear()
	modules.terminal.clear()
end

function ls(path)
	path = path or "/"

	local files = g_resources.listDirectoryFiles(path)

	for k, v in pairs(files) do
		if g_resources.directoryExists(path .. v) then
			pcolored(path .. v, "lightBlue")
		else
			pcolored(path .. v)
		end
	end
end

function about_version()
	pcolored(g_app.getName() .. " " .. g_app.getVersion() .. "(" .. g_app.getBuildArch() .. ")\n" .. "Rev  " .. g_app.getBuildRevision() .. " (" .. g_app.getBuildCommit() .. ")\n" .. "Built on " .. g_app.getBuildDate())
end

function about_graphics()
	pcolored("Vendor " .. g_painter.getVendor())
	pcolored("Renderer" .. g_painter.getRenderer())
	pcolored("Version" .. g_painter.getVersion())
end

function about_modules()
	for k, m in pairs(g_modules.getModules()) do
		local loadedtext

		if m:isLoaded() then
			pcolored(m:getName() .. " => loaded", "green")
		else
			pcolored(m:getName() .. " => not loaded", "red")
		end
	end
end

local function writeFile(path, content)
	local workDir = g_resources.getWorkDir()

	if g_app.hasStartupOption("-rw-custom") then
		if g_app.hasStartupOption("-custom-assets-path") then
			workDir = g_app.getStartupOption("-custom-assets-path")
		elseif g_app.hasStartupOption("-cap") then
			workDir = g_app.getStartupOption("-cap")
		end
	end

	local file = io.open(workDir .. path, "w")
	local result = file:write(content)

	file:close()

	return result
end

local function executeFile(path)
	local handle = io.popen(path)
	local result = handle:read("*a")

	handle:close()

	return result
end

function generateSoundsDuration()
	local workDir = g_resources.getWorkDir()
	local content = "--auto generated\nreturn {\n"

	for _, file in pairs(g_resources.listDirectoryFilesRecursive("/assets")) do
		if string.ends(file, ".ogg") then
			local path = string.gsub(file, "/musics/", "")

			path = string.gsub(path, "/sounds/", "")
			path = string.gsub(path, ".ogg", "")
			content = string.format("%s  ['%s'] = %.1f,\n", content, path, g_sounds.getSoundDuration(workDir .. "assets" .. file))
		end
	end

	content = content .. "}"

	writeFile("/assets/sounds/sounds_duration.lua", content)
end

_G.generateSoundsDuration = generateSoundsDuration

-- ============================================================
-- PxGObserver bridge (v3: heartbeat + full market sweep)
-- Injected via commands.klua; active when the client runs with
-- -terminal. Sweeps the market (all sell pages + buy-request
-- pages) and posts everything to the LOCAL PxGObserver Flask app
-- (127.0.0.1:5000, /api/bridge/*). Read-only:
-- never sends buy/sell/offer actions. To remove: restore the
-- original commands.klua (see repack_klua.py).
--
-- Requires the market window to be opened once per game
-- session (server ignores market actions before that).
-- ============================================================
do
	local BRIDGE_HOST = "127.0.0.1"
	local BRIDGE_PORT = 5000
	local HEARTBEAT_MS = 30000
	local SWEEP_FIRST_MS = 20000
	local SWEEP_INTERVAL_MS = 30 * 60 * 1000
	local PAGE_MIN_MS = 1500
	local PAGE_JITTER_MS = 1200
	local BUNDLE_TIMEOUT_LOOPS = 6
	-- AdditionalExtendedIds.Market; hardcoded because gamelib is not
	-- loaded yet when commands.klua runs (stage 2 vs stage 3).
	local MARKET_OPCODE = 253

	local bridgeHttp = nil
	local bridgeGuarder = guarder.new()

	local function isOnline()
		local ok, online = pcall(function()
			return g_game.isOnline()
		end)

		return ok and online == true
	end

	local function playerName()
		local ok, name = pcall(function()
			return g_localPlayer:getName()
		end)

		return ok and name or nil
	end

	local function worldName()
		local ok, name = pcall(function()
			return g_game.getWorldName()
		end)

		return ok and name or nil
	end

	local function postBody(path, body, cb)
		local ok, err = pcall(function()
			if not bridgeHttp then
				bridgeHttp = ProtocolHttp.create()
				bridgeHttp:setRequestHeaderField("Content-Type", "application/json;charset=utf-8")
				bridgeHttp:setRequestHeaderField("Connection", "close")
				bridgeHttp:connect(BRIDGE_HOST, BRIDGE_PORT, false)
			end

			bridgeHttp:post(path, body, cb or function()
			end)
		end)

		if not ok then
			print("[bridge] post " .. path .. " error: " .. tostring(err))
		end

		return ok
	end

	-- heartbeat ------------------------------------------------

	local function sendHeartbeat()
		local state = {
			type = "heartbeat",
			ts = os.time(),
			online = isOnline()
		}

		if state.online then
			state.player = playerName()
			state.world = worldName()
		end

		local encoded = cjson.encode(state)

		postBody("/api/bridge/heartbeat", encoded, function(status, res)
			print("[bridge] heartbeat status=" .. tostring(status))
		end)

		bridgeGuarder:rescheduleEvent("pxg-bridge-heartbeat", sendHeartbeat, HEARTBEAT_MS)
	end

	-- market sweep ---------------------------------------------

	local sweep = {
		active = false,
		id = 0,
		phase = "idle",
		nextPage = 1,
		sellsPages = 0,
		brPages = 0,
		waitLoops = 0
	}

	local function onMarketMessage(params)
		local action = (type(params) == "table" and params.action) or "?"

		if action == "refreshSells" and type(params.pages) == "number" then
			sweep.sellsPages = params.pages
		elseif action == "refreshBuyRequests" and type(params.pages) == "number" then
			sweep.brPages = params.pages
		end

		local ok, encoded = pcall(cjson.encode, {
			type = "market",
			action = action,
			data = params,
			ts = os.time(),
			sweep = sweep.id,
			player = playerName(),
			world = worldName()
		})

		if ok then
			postBody("/api/bridge/market", encoded)
		else
			print("[bridge] market encode failed for action=" .. tostring(action))
		end
	end

	local function sendMarketBundle()
		-- Same bundle the in-game refresh button sends; a lone
		-- getSells gets no server response (see PxGMarketBot.md).
		g_game.sendExtended(MARKET_OPCODE, "getSells", "All", 0, "time", false, "")
		g_game.sendExtended(MARKET_OPCODE, "getBuyRequests", "All", 0, "time", false, "")
		g_game.sendExtended(MARKET_OPCODE, "getMyBuyRequests")
		g_game.sendExtended(MARKET_OPCODE, "getMySells")
		g_game.sendExtended(MARKET_OPCODE, "getMyOffers")
	end

	local function pageDelay()
		return PAGE_MIN_MS + math.random(PAGE_JITTER_MS)
	end

	local function scheduleNextSweep()
		bridgeGuarder:rescheduleEvent("pxg-market-sweep", startSweep, SWEEP_INTERVAL_MS)
	end

	local function finishSweep(reason)
		sweep.active = false
		sweep.phase = "idle"

		print("[bridge] sweep " .. sweep.id .. " finished: " .. reason)
		scheduleNextSweep()
	end

	function sweepStep()
		if not sweep.active then
			return
		end

		if not isOnline() then
			finishSweep("aborted (offline)")

			return
		end

		if sweep.phase == "wait" then
			if sweep.sellsPages > 0 then
				sweep.phase = "sells"
				sweep.nextPage = 1

				print("[bridge] sweep " .. sweep.id .. ": " .. sweep.sellsPages .. " sell pages")
			else
				sweep.waitLoops = sweep.waitLoops + 1

				if sweep.waitLoops > BUNDLE_TIMEOUT_LOOPS then
					finishSweep("no market session (open the market window)")

					return
				end
			end
		elseif sweep.phase == "sells" then
			if sweep.nextPage < sweep.sellsPages then
				local ok, err = pcall(function()
					g_game.sendExtended(MARKET_OPCODE, "getSells", "All", sweep.nextPage, "time", false, "")
				end)

				if not ok then
					print("[bridge] getSells page " .. sweep.nextPage .. " error: " .. tostring(err))
				end

				sweep.nextPage = sweep.nextPage + 1

				if sweep.nextPage % 10 == 0 then
					print("[bridge] sweep " .. sweep.id .. ": sell page " .. sweep.nextPage .. "/" .. sweep.sellsPages)
				end
			else
				sweep.phase = "buyrequests"
				sweep.nextPage = 1
			end
		elseif sweep.phase == "buyrequests" then
			if sweep.nextPage < sweep.brPages then
				local ok, err = pcall(function()
					g_game.sendExtended(MARKET_OPCODE, "getBuyRequests", "All", sweep.nextPage, "time", false, "")
				end)

				if not ok then
					print("[bridge] getBuyRequests page " .. sweep.nextPage .. " error: " .. tostring(err))
				end

				sweep.nextPage = sweep.nextPage + 1
			else
				finishSweep("done")

				return
			end
		end

		bridgeGuarder:rescheduleEvent("pxg-sweep-step", sweepStep, pageDelay())
	end

	function startSweep()
		if sweep.active then
			return
		end

		if not isOnline() then
			scheduleNextSweep()

			return
		end

		sweep.active = true
		sweep.id = os.time()
		sweep.phase = "wait"
		sweep.nextPage = 1
		sweep.sellsPages = 0
		sweep.brPages = 0
		sweep.waitLoops = 0

		print("[bridge] sweep " .. sweep.id .. " starting (bundle)")

		local ok, err = pcall(sendMarketBundle)

		if not ok then
			print("[bridge] bundle error: " .. tostring(err))
		end

		bridgeGuarder:rescheduleEvent("pxg-sweep-step", sweepStep, 2000)
	end

	-- g_game.handleExtended is defined by gamelib, which loads
	-- AFTER commands.klua. Poll until it exists, then register.
	local function waitForGamelib()
		if g_game and g_game.handleExtended then
			g_game.handleExtended(MARKET_OPCODE, onMarketMessage)
			print("[bridge] market hook registered (opcode " .. MARKET_OPCODE .. ")")

			return
		end

		bridgeGuarder:rescheduleEvent("pxg-wait-gamelib", waitForGamelib, 2000)
	end

	bridgeGuarder:scheduleEvent(sendHeartbeat, 10000)
	bridgeGuarder:scheduleEvent(waitForGamelib, 2000)
	bridgeGuarder:scheduleEvent(startSweep, SWEEP_FIRST_MS)

	print("[bridge] PxGObserver bridge v3 loaded (full market sweep)")
end
