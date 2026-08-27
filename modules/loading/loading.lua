-- chunkname: @/assets/modules/loading/loading.klua

local p_fadeDuration = 800
local p_fadeEvent
local p_showLoading = not g_app.hasStartupOption("-no-loading")
local p_enabled = true
local loadStyler, loadWidget, loadBackground, loadBackgroundOverlay, loadPanel, loadMessage, loadProgress, loadProgressOverlay, backgroundLogo

function init()
	if not p_showLoading then
		return
	end

	g_fonts.importFont("/assets/fonts/lato")

	if g_app.isMobile() then
		_setupScale()
		_setupDefaultFont()
	end

	loadStyler = g_ui.getRootStyler():fork("loading")
	loadWidget = loadStyler:createWidget("Loading", g_ui.getRootWidget())
	loadBackground = loadWidget:child("background")
	loadPanel = loadWidget:child("loadPanel")
	loadMessage = loadPanel:child("loadMessage")
	loadProgress = loadPanel:child("loadProgress")
	loadProgressOverlay = loadProgress:child("overlay")

	if g_app.isMobile() then
		backgroundLogo = loadStyler:createWidget("BackgroundLogo", g_ui.getRootWidget())
	else
		loadBackgroundOverlay = loadWidget:child("backgroundOverlay")
	end

	loadBackground:setImageSource(getBestBackgroundImage())
	updateLayout()
end

function terminate()
	if p_fadeEvent then
		p_fadeEvent:destroy()

		p_fadeEvent = nil

		_destroy()
	end

	if backgroundLogo then
		backgroundLogo:destroy()

		backgroundLogo = nil
	end
end

function begin()
	if not p_showLoading then
		return
	end

	loadMessage:setText(tr("Loading assets...") .. " (0%)")
	g_app.render()
end

function finish(func)
	if g_app.isMobile() then
		local currentBinaryVersion = g_app.getBinaryVersion()

		if currentBinaryVersion < MINIMUM_BINARY_VERSION then
			local function okCb()
				g_platform.openUrl("https://support.pokexgames.com/downloads/pxgme.apk")
				_destroy()
				g_app.quit()
			end

			loadPanel:hide()
			g_game.displayErrorBox(tr("There's a new update available!"), false, okCb, tr("DOWNLOAD"), true)

			return
		end
	end

	if not p_showLoading then
		if g_app.isMobile() then
			modules.menu_updater.checkUpdates(false, func, false)
		else
			func()
		end

		return
	end

	if g_app.isMobile() then
		modules.menu_updater.checkUpdates(false, function()
			g_eventDispatcher.schedule(function()
				_doTransition(func)
			end, p_fadeDuration / 2)
		end, false)
	else
		_doTransition(func)
	end
end

function updateLayout()
	loadWidget:updateLayout()
	loadBackground:updateLayout()
	loadMessage:updateLayout()
end

function setLoadText(text)
	return
end

function setLoadingText(text, progress)
	if not p_showLoading then
		return
	end

	loadMessage:setText(text .. (progress and string.format(" (%d%%)", progress * 100) or ""))

	if progress ~= nil then
		local rect = string.format(loadProgressOverlay.baseRect, loadProgressOverlay.maxWidth * progress)

		loadProgressOverlay:setImageRect(rect)
		loadProgressOverlay:check()
	elseif loadProgressOverlay:isChecked() then
		local rect = string.format(loadProgressOverlay.baseRect, loadProgressOverlay.maxWidth)

		loadProgressOverlay:setImageRect(rect)
	end

	g_app.render()
end

function showLoadingText(text)
	if not loadMessage then
		return
	end

	loadMessage:setOpacity(0)
	loadMessage:setMarginLeft("-50sp")
	loadMessage:applyTransition("margin-left", 0, string.format("%dms cubic ease-out", p_fadeDuration / 4))
	loadMessage:applyTransition("opacity", 1, string.format("%dms cubic ease-out", p_fadeDuration / 4))
	loadMessage:setText(text)
	loadMessage:show()
end

function hideLoadingText()
	if not loadMessage then
		return
	end

	loadMessage:hide()
end

function toggleLogo(on)
	if not backgroundLogo then
		return
	end

	backgroundLogo:applyTransition("opacity", on and 1 or 0, "0.7s cubic ease-out")
end

function getBestBackgroundImage()
	if g_app.isMobile() then
		if g_painter.getMaxTextureSize() >= 1920 then
			return "/assets/images/background/me_hd"
		else
			return "/assets/images/background/me_sd"
		end
	elseif g_painter.getMaxTextureSize() >= 1920 then
		return "/assets/images/background/hd"
	else
		return "/assets/images/background/sd"
	end
end

function isEnabled()
	return p_showLoading
end

function _doTransition(func)
	loadPanel:applyTransition("opacity", 0, string.format("%dms cubic ease-in", p_fadeDuration))

	if g_app.isMobile() then
		backgroundLogo:applyTransition("margin-bottom", "180sp", string.format("%dms cubic ease-in", p_fadeDuration))
	else
		loadBackgroundOverlay:applyTransition("background-color", "alpha", string.format("%dms cubic ease-in", p_fadeDuration))
	end

	if p_fadeDuration > 0 then
		p_fadeEvent = g_eventDispatcher.schedule(function()
			p_fadeEvent = nil

			_destroy()
			func()
		end, p_fadeDuration)
	else
		func()
	end
end

function _clamp(x, min, max)
	return math.max(min, math.min(x, max))
end

function _setupScale()
	local scale

	if g_app.hasStartupOption("-sp-scale") then
		scale = tonumber(g_app.getStartupOption("-sp-scale"))
	else
		local settingsScale = 3

		if g_settings.getNode("interfaceScale") then
			settingsScale = _clamp(g_settings.getInteger("interfaceScale", settingsScale), 1, 5)
		else
			local ratio = g_window.getDisplaySize().width / 1280

			if ratio < 0.7 then
				settingsScale = 1
			elseif ratio < 0.9 then
				settingsScale = 2
			elseif ratio >= 1.1 and ratio < 1.35 then
				settingsScale = 4
			elseif ratio >= 1.35 then
				settingsScale = 5
			end

			g_settings.setNumber("interfaceScale", settingsScale)

			if not g_settings.getNode("fontScale") then
				g_settings.setNumber("fontScale", settingsScale)
			end
		end

		local ratio = DPUnit.getGlobalPPI() / 268

		if ratio < 0.4 then
			settingsScale = settingsScale - 2
		elseif ratio < 0.7 then
			settingsScale = settingsScale - 1
		elseif ratio >= 1.3 and ratio < 1.5 then
			settingsScale = settingsScale + 1
		elseif ratio >= 1.5 then
			settingsScale = settingsScale + 2
		end

		scale = 0.625 + settingsScale * 0.125
	end

	DPUnit.setGlobalSPScale(scale)
end

function _setupDefaultFont()
	g_init.loadFont()

	local fontSize = 16

	if g_app.hasStartupOption("-font-size") then
		fontSize = tonumber(g_app.getStartupOption("-font-size"))
	else
		local settingsScale = 3

		if g_settings.getNode("fontScale") then
			settingsScale = _clamp(g_settings.getInteger("fontScale", settingsScale), 1, 5)
		else
			g_settings.setNumber("fontScale", settingsScale)
		end

		fontSize = fontSize * (0.625 + settingsScale * 0.125)
		fontSize = math.max(dpunittopixels(fontSize .. "sp"), 12)
	end

	local gameFontSize = fontSize
	local gameFontScale = _clamp(g_settings.getInteger("gameFontScale", 6), 1, 6)

	if gameFontScale < 6 then
		gameFontSize = 0.625 + gameFontScale * 0.125
	end

	gameFontSize = math.max(13, gameFontSize)

	g_fonts.setDefaultFont("Lato", "normal", fontSize)
	AnimatedText.setFont("Lato", "rounded", gameFontSize)
	Creature.setNameFont("Lato", "rounded", gameFontSize)
	StaticText.setFont("Lato", "rounded", gameFontSize)
	StaticText.setTextWrapWidth(dpunittopixels("27em"))
	UIItem.setItemFont("Lato", "rounded", math.min(dpunittopixels("0.8em"), dpunittopixels("13sp")))
end

function _destroy()
	loadBackground = nil
	loadBackgroundOverlay = nil
	loadPanel = nil
	loadMessage = nil
	loadProgress = nil
	loadProgressOverlay = nil

	loadWidget:destroy()

	loadWidget = nil
	loadStyler = nil
end
