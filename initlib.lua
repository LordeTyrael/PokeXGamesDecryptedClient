-- chunkname: @/assets/initlib.klua

g_init = {}
g_init.options = {
	windowMinimumSize = {
		height = 540,
		width = 960
	},
	windowDynamicResolution = {
		height = 1080,
		width = 1920
	},
	windowDefaultSize = {
		height = 768,
		width = 1366
	}
}

local p_fontLoaded

function g_init.loadSettings()
	g_settings.load(g_app.getSettingsFile())

	if not g_crypt.setMachineUUID(g_settings.getString("uuid")) then
		g_settings.setString("uuid", g_crypt.getMachineUUID())
		g_settings.save()
	end
end

function g_init.loadFont(preload, fallback)
	if g_resources.directoryExists("fonts") then
		modules.loading.setLoadText("Loading fonts...")

		lastMicros = math.micros()

		g_fonts.loadFonts("fonts")

		if g_resources.guessFileExists("fonts/droidsans", "lfont") then
			g_fonts.setDefaultFont("Droid Sans", "normal", "10pt")
		end

		if preload and g_resources.guessFileExists("fonts/preload-fonts", "lml") then
			g_fonts.preloadFonts("fonts/preload-fonts")
		end

		if fallback and g_resources.guessFileExists("fonts/fallback-fonts", "lml") then
			g_fonts.loadFallbackFonts("fonts/fallback-fonts")
		end

		lDebugBlue(string.format("Loaded fonts (%.02f ms)", (math.micros() - lastMicros) / 1000))

		p_fontLoaded = true
	end
end

function g_init.loadResources()
	local startMicros = math.micros()
	local lastMicros = startMicros
	local preload = not g_app.hasStartupOption("-no-preload")
	local fallback = not g_app.hasStartupOption("-no-fallback")

	if not g_app.isEmbedded() then
		lastMicros = startMicros

		g_mouse.loadSystemCursors()

		if g_resources.guessFileExists("cursors/cursors", "lml") then
			g_mouse.loadCursors("cursors/cursors")
		end

		lDebugBlue(string.format("Loaded cursors (%.02f ms)", (math.micros() - lastMicros) / 1000))
	end

	if preload and g_resources.directoryExists("images_ui") then
		lastMicros = math.micros()

		g_textures.preloadDirectory("/assets/images_ui")
		lDebugBlue(string.format("Loaded ui images (%.02f ms)", (math.micros() - lastMicros) / 1000))
	end

	if not g_app.hasStartupOption("-no-atlas") then
		modules.loading.setLoadText("Loading sprites...")

		lastMicros = math.micros()

		if g_resources.guessFileExists("sprites/atlas", "lml") then
			g_textures.loadSpriteAtlas("sprites/atlas")
		end

		lDebugBlue(string.format("Loaded sprites (%.02f ms)", (math.micros() - lastMicros) / 1000))
	end

	if not p_fontLoaded then
		g_init.loadFont(preload, fallback)
	end

	g_ui.setDefaultTransitionParams("0.2s cubic ease-out")
	modules.loading.setLoadText("Loading styles...")

	lastMicros = math.micros()

	if g_resources.directoryExists("styles/colors") then
		for _, file in ipairs(g_resources.listDirectoryFilesRecursive("styles/colors")) do
			g_ui.loadColors("styles/colors/" .. file)
		end
	end

	if g_resources.directoryExists("particles") then
		g_particleFactory.loadParticles("particles")
	end

	if g_resources.directoryExists("styles") then
		g_ui.loadStyles("styles")
	end

	lDebugBlue(string.format("Loaded styles (%.02f ms)", (math.micros() - lastMicros) / 1000))

	if preload and g_resources.directoryExists("shaders") then
		modules.loading.setLoadText("Loading shaders...")

		lastMicros = math.micros()

		g_programs.preloadPrograms("shaders/" .. g_painter.getShaderFolder())
		lDebugBlue(string.format("Loaded shaders (%.02f ms)", (math.micros() - lastMicros) / 1000))
	end

	if g_resources.guessFileExists("objects/groups", "lml") then
		modules.loading.setLoadText("Loading objects...")

		lastMicros = math.micros()

		g_sceneObjectTypeFactory.loadGroups("objects/groups")
		lDebugBlue(string.format("Loaded objects (%.02f ms)", (math.micros() - lastMicros) / 1000))
	end

	modules.loading.setLoadText("Loading sounds...")

	lastMicros = math.micros()

	if g_resources.guessFileExists("sounds/sounds", "lml") then
		g_sounds.loadSoundEffects("sounds/sounds")
	end

	lDebugBlue(string.format("Loaded sounds (%.02f ms)", (math.micros() - lastMicros) / 1000))
	lDebugBlue(string.format("Resources load completed (%.02f ms)", (math.micros() - startMicros) / 1000))
end

function g_init.setupMobileWindow()
	g_window.show()

	if g_app.hasStartupOption("-window-pos") then
		local posX, posY = g_app.getStartupOption("-window-pos"):match("(%-?%d+),(%-?%d+)")

		g_window.move({
			x = posX,
			y = posY
		})
	end
end

function g_init.setupDesktopWindow()
	g_window.setIcon("appicon")

	local windowMoved = false

	if g_app.hasStartupOption("-window-pos") then
		local posX, posY = g_app.getStartupOption("-window-pos"):match("(%-?%d+),(%-?%d+)")

		g_window.move({
			x = posX,
			y = posY
		})

		windowMoved = true
	end

	if g_app.hasStartupOption("-screen") then
		g_window.show()

		return
	end

	local defaultWindowSettings = {
		fullscreen = false,
		maximized = false,
		size = g_init.options.windowDefaultSize,
		position = {
			y = -1,
			x = -1
		}
	}

	if g_init.options.windowStarsMaximized then
		defaultWindowSettings.maximized = true
	end

	local windowSettings = defaultWindowSettings
	local savedWindowSettings = OTMLNode.toValue(g_settings.getNode("window"))

	if savedWindowSettings and type(savedWindowSettings) == "table" then
		for k, v in pairs(savedWindowSettings) do
			windowSettings[k] = v
		end
	end

	if g_app.hasStartupOption("-window-size") then
		local width, height = g_app.getStartupOption("-window-size"):match("(%d+)x(%d+)")

		windowSettings.size = {
			width = tonumber(width),
			height = tonumber(height)
		}
		windowSettings.maximized = false
		windowSettings.fullscreen = false
	end

	if g_init.options.windowMinimumSize then
		g_window.setMinimumSize(g_init.options.windowMinimumSize)
	end

	if g_init.options.windowDynamicResolution then
		g_window.setDynamicResolution(g_init.options.windowDynamicResolution)
	end

	if g_init.options.windowProcessMouseFocusClick then
		g_window.setProcessMouseFocusClick(g_init.options.windowProcessMouseFocusClick)
	end

	local currentResolution = g_window.getDisplaySize()

	g_settings.setNode("windowedResolution", OTMLNode.fromValue(currentResolution))

	local desktopSize = g_window.getDesktopSize()
	local windowBorderRect = g_window.getWindowBorderRect()
	local windowHeight = desktopSize.height - windowBorderRect.y

	if windowHeight <= windowSettings.size.height or windowSettings.size.width >= desktopSize.width then
		windowSettings.maximized = true
	end

	g_window.resize(windowSettings.size)

	if windowSettings.position.x >= desktopSize.width or windowHeight <= windowSettings.position.y or windowSettings.position.x == 0 or windowSettings.position.y == 0 then
		windowSettings.position = {
			x = 0,
			y = windowBorderRect.y
		}
	end

	if not windowMoved then
		g_window.move(windowSettings.position)
	end

	if windowSettings.maximized then
		g_window.maximize()
	end

	g_window.setFullscreen(windowSettings.fullscreen, windowSettings.borderless)

	local windowResolution = g_settings.getNode("windowResolution")

	if windowResolution then
		windowResolution = windowResolution:toValue()

		if windowResolution == "Auto Detect" then
			g_window.setDisplaySize(desktopSize, windowSettings.fullscreen)
		else
			local width, height = windowResolution:match("^(%d+)x(%d+)$")

			width = tonumber(width)
			height = tonumber(height)

			local display
			local availableDisplays = g_window.getAvailableDisplays()

			for _, resolution in ipairs(availableDisplays) do
				if resolution.width == width and resolution.height == height and not display then
					display = {
						width = width,
						height = height
					}

					g_window.setDisplaySize(display, windowSettings.fullscreen)

					break
				end
			end

			if not display then
				g_settings.setString("windowResolution", "Auto Detect")
			end
		end
	end

	g_window.show()
end

function g_init.saveDesktopWindow()
	if g_app.hasStartupOption("-screen") then
		return
	end

	local fullScreen = g_window.isFullscreen()
	local borderless = g_window.isBorderless()
	local size = g_window.getUnmaximizedSize()
	local position = g_window.getUnmaximizedPosition()

	if fullScreen then
		g_window.setFullscreen(false, false)
		g_window.poll()
	end

	local windowSettings = {}

	windowSettings.size = size
	windowSettings.position = position
	windowSettings.maximized = g_window.isMaximized()
	windowSettings.fullscreen = fullScreen
	windowSettings.borderless = borderless

	g_settings.set("window", windowSettings)
end

function g_init.setupWindow()
	if g_app.isEmbedded() then
		g_init.setupMobileWindow()
	else
		g_init.setupDesktopWindow()
	end

	g_app.poll()
end

function g_init.init(modulesFunction, runFunction, options)
	if options then
		for k, v in pairs(options) do
			g_init.options[k] = v
		end
	end

	local rootWidget = g_ui.getRootWidget()

	connect(g_ui.getRootWidget(), "onKeyDown", function(widget, key)
		if not Key then
			return false
		end

		if key == Key.ACBack or key == Key.Escape or key == Key.ControllerButtonB then
			if g_states:isEscapeHotkeyEnabled() and not g_states:isNextStateScheduled() then
				g_states:popState()
			end

			return true
		end
	end)
	lDebugGreen("Loading modules...")
	g_modules.discoverModule("modules/loading/loading.lmod")
	g_modules.ensureModule("loading")
	g_init.setupWindow()

	if not g_app.isMobile() and g_window.getDisplayCount() > 1 then
		local displayIndex = g_settings.getInteger("displayIndex", -1)

		if displayIndex >= 0 and displayIndex < g_window.getDisplayCount() then
			g_window.moveToDisplay(displayIndex)
		end
	end

	if not modules.loading.isEnabled() then
		g_window.hide()
	end

	modules.loading.begin()
	g_init.loadResources()
	modules.loading.setLoadText("Loading engine...")
	g_modules.discoverModules("modules")
	g_modules.wishModule("stdlib")
	g_modules.wishModule("netlib")
	g_modules.wishModule("uilib")
	g_modules.wishModule("scenelib")
	g_modules.autoLoadModules(99)

	if modulesFunction then
		modulesFunction()
	end

	if g_app.hasStartupOption("-luaprofiler") then
		g_modules.wishModule("profiler")
	end

	collectgarbage("collect")
	g_lua.setRealtimeCollecting(true)
	g_lua.setCollectCycleDuration(5000)

	if not modules.loading.isEnabled() then
		g_init.setupWindow()
	end

	if g_app.hasStartupOption("-lua-init") then
		loadstring(g_app.getStartupOption("-lua-init"))()
	end

	if g_app.hasStartupOption("-script-init") then
		dofile(g_app.getStartupOption("-script-init"))
	end

	connect(g_app, "onRun", function()
		lDebugGreen(string.format("Total init time: %.02f ms", math.micros() / 1000))
		lDebugGreen(string.format("Build: %s", g_app.getVersion()))
		modules.loading.finish(function()
			if runFunction then
				runFunction()
			end

			if g_app.hasStartupOption("-debug-window") then
				g_rootStyler:createWidget("DebugWindow", g_rootWidget)
			end

			if g_app.hasStartupOption("-live-reload") or g_app.hasStartupOption("-lr") then
				lDebugPink("Live Reload: ON")
				g_modules.liveReload()
				g_textures.liveReload()
				g_programs.liveReload()
				g_ui.liveReload()
				g_particleFactory.enableLiveReload()

				if not g_app.hasStartupOption("-disable-reload-sprites") and not g_app.hasStartupOption("-drs") then
					g_sprites.liveReload()
					g_things.liveReload()
				end
			elseif g_app.hasStartupOption("-live-reload-sprites") or g_app.hasStartupOption("-lrs") then
				g_sprites.liveReload()
				g_things.liveReload()
			end

			if g_app.hasStartupOption("-luaprofiler") then
				g_profiler.start()
			end
		end)
	end)
end

function g_init.terminate()
	if g_app.hasStartupOption("-generate-fonts-preload-file") then
		g_fonts.generateFontsPreloadFile("preload-fonts.lml")
	end

	if not g_app.isEmbedded() then
		g_init.saveDesktopWindow()
	end

	if g_app.hasStartupOption("-luaprofiler") then
		g_profiler.stop()
	end
end
