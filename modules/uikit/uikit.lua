-- chunkname: @/assets/modules/uikit/uikit.klua

local p_referenceDisplayHeight = math.min(g_window.getDisplaySize().height, 1080)

function init()
	if not g_app.isMobile() then
		setupScale()
		setupDefaultFont()
	end

	g_ui.setDefaultSizeUnit(SizeUnit.Pixels)
	setupTheme()

	_G.g_styler = g_rootStyler:fork("theme"):import("theme-html"):import("theme-game")

	g_states:refreshState("uikit")
	UITooltip.setDefaultTooltipWidget(g_styler:createWidget("TooltipLabelBordered", g_rootWidget))
end

function terminate()
	_G.g_styler = nil

	if e_demoWidget then
		e_demoWidget:destroy()
	end
end

function setupScale()
	local scale

	if g_app.hasStartupOption("-sp-scale") then
		scale = tonumber(g_app.getStartupOption("-sp-scale"))
	else
		local displaySize = g_window.getDisplaySize()

		scale = displaySize.height / p_referenceDisplayHeight

		local settingsScale = 3

		if g_settings.get("interfaceScale") then
			settingsScale = math.clamp(g_settings.getInteger("interfaceScale", settingsScale), 1, 5)
		else
			local displaySize = g_window.getDisplaySize()

			if displaySize.height < 760 or displaySize.width < 1360 then
				settingsScale = 2
			end

			g_settings.set("interfaceScale", settingsScale)
		end

		scale = scale * (0.625 + settingsScale * 0.125)
	end

	DPUnit.setGlobalSPScale(scale)
end

function setupDefaultFont()
	local defaultFontSize = 16
	local fontSize = defaultFontSize

	if g_app.hasStartupOption("-font-size") then
		fontSize = tonumber(g_app.getStartupOption("-font-size"))
	else
		local displaySize = g_window.getDisplaySize()

		fontSize = displaySize.height / p_referenceDisplayHeight * fontSize

		local settingsScale = 3

		if g_settings.get("fontScale") then
			settingsScale = math.clamp(g_settings.getInteger("fontScale", settingsScale), 1, 5)
		else
			local displaySize = g_window.getDisplaySize()

			if displaySize.height <= 800 then
				g_settings.set("gameFontScale", 2)
			end

			g_settings.set("fontScale", settingsScale)
		end

		fontSize = fontSize * (0.625 + settingsScale * 0.125)
		fontSize = math.max(dpunittopixels(fontSize .. "sp"), 12)
	end

	local gameFontSize = fontSize
	local gameFontScale = math.clamp(g_settings.getInteger("gameFontScale", 6), 1, 6)

	if gameFontScale < 6 then
		local displaySize = g_window.getDisplaySize()

		gameFontSize = displaySize.height / p_referenceDisplayHeight * defaultFontSize
		gameFontSize = gameFontSize * (0.625 + gameFontScale * 0.125)
	end

	gameFontSize = math.max(13, gameFontSize)

	g_fonts.setDefaultFont("Lato", "normal", fontSize)
	AnimatedText.setFont("Lato", "rounded", gameFontSize)
	Creature.setNameFont("Lato", "rounded", gameFontSize)
	StaticText.setFont("Lato", "rounded", gameFontSize)
	StaticText.setTextWrapWidth(dpunittopixels("27em"))
	UIItem.setItemFont("Lato", "rounded", math.min(dpunittopixels("0.8em"), dpunittopixels("13sp")))
end

function setupTheme()
	g_ui.loadColors("colorscheme")
end

function enter(parent)
	e_demoWidget = g_styler:fork("demo"):createWidget("DemoWidget", g_rootWidget)

	e_demoWidget:show()
end

function leave()
	e_demoWidget:destroy()

	e_demoWidget = nil
end
