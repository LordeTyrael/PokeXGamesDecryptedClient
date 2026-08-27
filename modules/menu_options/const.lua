-- chunkname: @/assets/modules/menu_options/const.klua

HIDE_CALLBACK_DURATION = 30000
SETTINGS_AUTO_SAVE_INTERVAL = 300
SETTINGS_AUTO_SAVE_ONLINE_DELAY = 3
DISPLAY_CHANGES_DELAY = 15

local p_revertDisplayMode

e_settingsGraphics = {
	{
		type = "checkbox",
		default = true,
		key = "vsync",
		text = tr("Vertical synchronization (Vsync)"),
		tooltip = tr("Limits the FPS to your monitor refresh rate.\nRecommended: ON"),
		callback = function(v)
			if not g_app.hasStartupOption("-no-vsync") then
				g_window.setVsync(v)
			end
		end
	},
	{
		type = "checkbox",
		default = false,
		key = "showFps",
		text = tr("Show frame rate per second (FPS)"),
		tooltip = tr("Displays the amount of times that the screen will be drawn per second. The ideal value for this game is 60 FPS.\nRecommended: OFF"),
		callback = function(v)
			if v then
				e_fpsWindow:raise()
				e_fpsWindow:show()
			else
				e_fpsWindow:hide()
			end

			emit(g_settings, "onToggleShowFps", v)
		end
	},
	{
		type = "checkbox",
		default = false,
		key = "asyncRender",
		text = tr("Multithreaded rendering"),
		tooltip = tr("Separates the game calculations and drawing to different processor cores. If your CPU has more than one core, you might achieve better FPS using this.\nRecommended only if needed."),
		callback = function(v)
			g_painter.setAsync(v)
		end
	},
	{
		type = "combobox",
		hiddenOnMobile = true,
		key = "fullscreen",
		text = tr("Display mode"),
		tooltip = tr("Change the screen display mode."),
		default = g_app.isMobile() and "Fullscreen" or "Windowed",
		values = function()
			local osname = g_app.getOsCompactName()
			local values = {}

			if osname == "windows" then
				values = {
					{
						data = "Windowed",
						text = tr("Windowed")
					},
					{
						data = "Fullscreen",
						text = tr("Fullscreen")
					},
					{
						data = "Borderless",
						text = tr("Fullscreen borderless")
					}
				}
			elseif osname == "linux" then
				values = {
					{
						data = "Windowed",
						text = tr("Windowed")
					},
					{
						data = "Borderless",
						text = tr("Fullscreen borderless")
					}
				}
			end

			return values
		end,
		callback = function(v, oldv)
			local borderless = v == "Borderless"
			local fullscreen = v == "Fullscreen" or borderless

			g_window.setFullscreen(fullscreen, borderless)

			if g_app.isInitializing() then
				g_window.poll()
			end

			e_guarder:addEvent(function()
				if not fullscreen then
					local currentResolution = g_settings.get("windowedResolution")

					g_window.setDisplaySize(currentResolution)

					if not g_window.isMaximized() then
						g_window.resize(g_window.getUnmaximizedSize())
					end
				else
					local windowResolution = g_settings.get("windowResolution")

					if windowResolution == "Auto Detect" then
						local desktopSize = g_window.getDesktopSize()

						g_window.setDisplaySize(desktopSize, true)
					else
						local width, height = windowResolution:match("^(%d+)x(%d+)$")
						local newDisplay = {
							width = tonumber(width),
							height = tonumber(height)
						}

						g_window.setDisplaySize(newDisplay, true)
					end
				end
			end)
		end
	},
	{
		type = "combobox",
		default = "Auto Detect",
		hiddenOnMobile = true,
		key = "windowResolution",
		text = tr("Display size"),
		tooltip = tr("The window display size"),
		dependencies = {
			fullscreen = function(v)
				return v == "Fullscreen"
			end
		},
		values = function()
			local availableDisplays = g_window.getAvailableDisplays()
			local values = {
				{
					data = "Auto Detect",
					text = tr("Auto Detect")
				}
			}
			local desktopSize = g_window.getDesktopSize()

			for _, resolution in ipairs(availableDisplays) do
				local bestResolution = false

				if desktopSize.width == resolution.width and desktopSize.height == resolution.height then
					bestResolution = true
				end

				table.insert(values, {
					text = string.format("%dx%d", resolution.width, resolution.height) .. (bestResolution and " *" or ""),
					data = string.format("%dx%d", resolution.width, resolution.height)
				})
			end

			return values
		end,
		callback = function(v, oldv)
			local desktopSize = g_window.getDesktopSize()
			local currentResolution = g_window.getDisplaySize()
			local newDisplay

			if v == "Auto Detect" then
				if desktopSize.width == currentResolution.width and desktopSize.height == currentResolution.height then
					return
				end

				p_revertDisplayMode = nil

				g_window.setDisplaySize(desktopSize, true)
			else
				local width, height = v:match("^(%d+)x(%d+)$")

				newDisplay = {
					width = tonumber(width),
					height = tonumber(height)
				}

				if newDisplay.width == currentResolution.width and newDisplay.height == currentResolution.height then
					return
				end

				g_window.setDisplaySize(newDisplay, true)

				if p_revertDisplayMode then
					p_revertDisplayMode = nil

					return
				end

				local function revertChanges()
					p_revertDisplayMode = true

					g_settings.set("windowResolution", oldv)
				end

				local displayChangesDelay = DISPLAY_CHANGES_DELAY
				local messageBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Keep these resolution changes? Revert in %d seconds if you don't respond", displayChangesDelay), nil, revertChanges)

				messageBox:raise()
				messageBox:focus()
				messageBox:lock()

				local descriptionWidget = messageBox.descriptionWidgetId and messageBox:child(messageBox.descriptionWidgetId)
				local guarder = messageBox:createOrGetGuarder()

				for delayCycle = 0, displayChangesDelay do
					guarder:scheduleEvent(function()
						local message = tr("Keep these resolution changes? Revert in %d seconds if you don't respond", displayChangesDelay - delayCycle)

						if descriptionWidget then
							descriptionWidget:setText(message)
						else
							messageBox:setText(message)
						end

						if delayCycle == displayChangesDelay then
							revertChanges()
							messageBox:destroy()
						end
					end, delayCycle * 1000)
				end
			end
		end
	},
	{
		type = "checkbox",
		default = true,
		key = "enableParticles",
		text = tr("Enable particles"),
		tooltip = tr("Show visual effects. Pokémon aura is an example of particle effect.\nRecommended: ON. If you have FPS lower than 30, this should be turned to OFF."),
		callback = function(v)
			if not g_app.hasStartupOption("-no-particles") then
				g_particleFactory.setEnabled(v)
			end
		end
	},
	{
		maximum = 241,
		minimum = 10,
		type = "slider",
		default = 241,
		key = "maxFps",
		text = tr("Maximum frame rate"),
		tooltip = tr("Limits the maximum FPS.\nRecommended: 60."),
		showValue = function(v)
			if v > 240 then
				return "MAX"
			else
				return string.format("%d", v)
			end
		end,
		callback = function(v)
			if not v or g_app.hasStartupOption("-max-fps") or g_app.hasStartupOption("-no-max-fps") then
				return
			end

			if v > 240 then
				v = -1
			end

			g_app.setMaxFps(v)
		end
	},
	{
		mustRestart = true,
		type = "combobox",
		default = "Auto Detect",
		hiddenOnMobile = true,
		key = "graphicsDriver",
		text = tr("Graphics driver"),
		tooltip = tr("The graphical engine used to draw the game screen.\nRecommended: OpenGL 2"),
		values = function()
			local values = {}
			local osname = g_app.getOsCompactName()

			if osname == "windows" then
				values = {
					{
						data = "Auto Detect",
						text = tr("Auto Detect")
					},
					{
						text = "OpenGL 2",
						data = "OGL2",
						shortcut = {
							text = tr("RECOMMENDED")
						}
					},
					{
						data = "OGL1",
						text = "OpenGL 1"
					},
					{
						text = "DirectX 11",
						data = "OGLES2",
						shortcut = {
							text = tr("RECOMMENDED")
						}
					},
					{
						data = "DX9",
						text = "DirectX 9"
					},
					{
						data = "SDLACCEL",
						text = "SDL Accel"
					},
					{
						data = "SDLSOFT",
						text = "SDL Software"
					}
				}
			elseif osname == "linux" then
				values = {
					{
						data = "Auto Detect",
						text = tr("Auto Detect")
					},
					{
						text = "OpenGL 2",
						data = "OGL2",
						shortcut = {
							text = tr("RECOMMENDED")
						}
					},
					{
						data = "OGL1",
						text = "OpenGL 1"
					},
					{
						data = "SDLACCEL",
						text = "SDL Accel"
					},
					{
						data = "SDLSOFT",
						text = "SDL Software"
					}
				}
			end

			return values
		end,
		callback = function(v, oldv)
			if v == "Auto Detect" then
				g_settings.remove("painter")
			else
				g_settings.set("painter", v)
			end

			g_settings.save()
		end
	}
}
e_settingsAudio = {
	{
		text = tr("General")
	},
	{
		default = false,
		type = "checkbox",
		hiddenOnMobile = true,
		key = "muteAudioWhenMinimized",
		text = tr("Mute audio when out of focus")
	},
	{
		default = false,
		type = "checkbox",
		key = "muteStartupMusic",
		text = tr("Mute lobby music"),
		callback = function(v)
			if modules.menu_background then
				modules.menu_background.onToggleStartupMusic(toboolean(v))
			end
		end
	},
	{
		text = tr("Volume")
	},
	{
		default = 50,
		type = "slider",
		showValue = "%d%%",
		maximum = 100,
		minimum = 0,
		key = "masterVolume",
		text = tr("Master___volume"),
		callback = function(v)
			g_sounds.setAudioEnabled(v > 0)
			g_sounds.setMasterVolume(v / 100)
			emit(g_game, "onMasterVolumeChange", v)
		end
	},
	{
		default = 100,
		type = "slider",
		showValue = "%d%%",
		maximum = 100,
		minimum = 0,
		key = "musicVolume",
		text = tr("Music"),
		callback = function(v)
			g_sounds.setChannelVolume(0, v / 100)
			emit(g_game, "onMusicVolumeChange", v)
		end
	},
	{
		default = 100,
		type = "slider",
		showValue = "%d%%",
		maximum = 100,
		minimum = 0,
		key = "environmentVolume",
		text = tr("Environment"),
		callback = function(v)
			g_sounds.setChannelVolume(1, v / 100)
		end
	},
	{
		default = 100,
		type = "slider",
		showValue = "%d%%",
		maximum = 100,
		minimum = 0,
		key = "interfaceVolume",
		text = tr("Interface"),
		callback = function(v)
			g_sounds.setInterfaceVolume(v / 100)
		end
	}
}
e_settingsInterface = {
	{
		default = "Auto Detect",
		type = "combobox",
		mustRestart = true,
		key = "language",
		text = tr("Language"),
		values = {
			{
				data = "Auto Detect",
				text = tr("Auto Detect")
			},
			{
				text = "English"
			},
			{
				data = "Portuguese",
				text = "Português"
			},
			{
				data = "Spanish",
				text = "Español"
			},
			{
				data = "Polish",
				text = "Polski"
			}
		},
		callback = function(v)
			local locales = modules.locales.getLocales()
			local locale = table.findbyfield(locales, "languageEn", v)

			if locale then
				g_settings.set("locale", locale.name)
			else
				g_settings.remove("locale")
			end

			g_settings.save()

			local module = g_modules.getModule("menu_options")

			if module and not module:isLoaded() then
				modules.locales.applyLocale()
			end
		end
	},
	{
		default = 3,
		type = "combobox",
		mustRestart = true,
		key = "fontScale",
		text = tr("Font scale"),
		values = {
			{
				data = 1,
				text = tr("Very small")
			},
			{
				data = 2,
				text = tr("Small")
			},
			{
				data = 3,
				text = tr("Default")
			},
			{
				data = 4,
				text = tr("Large")
			},
			{
				data = 5,
				text = tr("Very large")
			}
		}
	},
	{
		default = 3,
		type = "combobox",
		mustRestart = true,
		key = "interfaceScale",
		text = tr("Interface scale"),
		values = {
			{
				data = 1,
				text = tr("Very small")
			},
			{
				data = 2,
				text = tr("Small")
			},
			{
				data = 3,
				text = tr("Default")
			},
			{
				data = 4,
				text = tr("Large")
			},
			{
				data = 5,
				text = tr("Very large")
			}
		}
	}
}
e_settingsGame = {}
