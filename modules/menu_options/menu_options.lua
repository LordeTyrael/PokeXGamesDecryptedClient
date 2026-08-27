-- chunkname: @/assets/modules/menu_options/menu_options.klua

local DefaultSettings = {}
local p_dependencies = {}
local p_showInEvent, p_showInPanel, p_oldFullscreenMode
local p_monitoringFps = false

local function updateBookmarksPanelVisibility(panel)
	if not panel then
		return
	end

	if panel:getParent():isFocused() then
		panel:setVisible(#panel:getChildren() > 2)
	else
		panel:setVisible(false)
	end
end

function init()
	if g_app.isMobile() then
		e_styler = g_styler:fork("menu_options_me")
		e_window = e_styler:createWidget("MenuOptionsME", g_rootWidget)
	else
		e_styler = g_styler:fork("menu_options")
		e_window = e_styler:createWidget("MenuOptions", g_rootWidget)
	end

	e_settingScope = observer.new({})
	e_fpsWindow = e_styler:createWidget("FPSWindow", g_rootWidget)
	e_optionsCategories = e_window:rchild("optionsCategories")

	e_optionsCategories:setContentWidget(e_window:rchild("optionsTabContent"))
	e_optionsCategories:setStyler(e_styler)
	connect(e_optionsCategories, "onSelectionChange", function(self, focusedChild, unfocusedChild)
		if unfocusedChild then
			local bookmarksPanel = unfocusedChild:child("bookmarksPanel")

			updateBookmarksPanelVisibility(bookmarksPanel)
		end

		if focusedChild then
			local bookmarksPanel = focusedChild:child("bookmarksPanel")

			updateBookmarksPanelVisibility(bookmarksPanel)
		end
	end)

	e_guarder = guarder.new(e_window, e_fpsWindow, e_settingScope, scope)

	if g_game.isOnline() then
		online()
	end

	e_guarder:connect(g_app, "onUpdateFps", _onUpdateFps)
	e_guarder:connect(g_window, "onFocusLost", _onWindowHidden)
	e_guarder:connect(g_window, "onFocusGained", _onWindowShown)
	e_guarder:connect(g_game, "onGameStart", online)
	e_guarder:connect(g_game, "onGameEnd", offline)
	e_guarder:cycleEvent(_autoAdjust, 5000)
	registerOptions(tr("General"), tr("Interface"), e_settingsInterface)
	registerOptions(g_app.isMobile() and tr("Screen") or tr("Gameplay"), tr("Game"))
	registerOptions(tr("Rendering"), tr("Graphics"), e_settingsGraphics)
	registerOptions(tr("General"), tr("Audio"), e_settingsAudio)
end

function restartNow()
	local inFight = bit32.band(g_localPlayer:getStates(), 128) ~= 0

	if g_game.isOnline() and inFight then
		local msgBox = UIMessageBox.displayOkBox("MessageBox", "xf071", tr("You can't do this while in battle because the client needs to be restarted. Please logout first."))

		msgBox:setDestroyOnLoseFocus(true)

		return
	end

	local function yesFunc()
		if not g_app.hasStartupOption("-no-restart") then
			g_app.setAutoRestart(true)
		end

		g_app.quit()
	end

	local message = tr("Are you sure you want to restart?")

	if g_game.isOnline() then
		message = message .. "\n" .. tr("Your character might stay online.")
	end

	local messagebox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", message, yesFunc)

	messagebox:setDestroyOnLoseFocus(true)
end

function displayMustRestart(oldv)
	if not oldv then
		return
	end

	e_window:rchild("restartWarningPanel"):setVisible(true)
end

function terminate()
	unregisterOptions(tr("General"), tr("Interface"), e_settingsInterface)
	unregisterOptions(tr("General"), tr("Audio"), e_settingsAudio)
	unregisterOptions(tr("Rendering"), tr("Graphics"), e_settingsGraphics)
	e_guarder:destroy()
end

function online()
	g_gameRootPanel:addChild(e_window)
end

function offline()
	g_rootWidget:addChild(e_window)
end

function show()
	e_window:activate()
	e_window:raise()
	e_window:on()
	modules.menu_navbar.turnOptions(true)
	getTopMenuButton():setOn(true)
end

function hide()
	if not g_app.isMobile() then
		e_window:hide()
	end

	e_window:off()
	modules.menu_navbar.turnOptions(false)
	getTopMenuButton():setOn(false)
end

function toggle()
	local isVisible = e_window:isVisible()

	if isVisible then
		hide()
	else
		show()
	end
end

function toggleFullscreen()
	local mode = g_settings.getString("fullscreen")

	if mode == "Fullscreen" or mode == "Borderless" then
		g_settings.set("fullscreen", "Windowed")

		p_oldFullscreenMode = mode
	else
		g_settings.set("fullscreen", p_oldFullscreenMode or "Fullscreen")
	end
end

function showIn(category, bookmark)
	if p_showInEvent then
		e_guarder:release(p_showInEvent)
	end

	if p_showInPanel then
		p_showInPanel:off()
	end

	local tab = e_optionsCategories:getTabPanel(category)

	if not tab then
		return
	end

	show()
	e_optionsCategories:selectTab(category)

	if not bookmark then
		return
	end

	p_showInPanel = tab:rchild(bookmark .. "-bookmarkPanel")

	if not p_showInPanel then
		return
	end

	p_showInPanel:setOn(true)

	p_showInEvent = e_guarder:scheduleEvent(function()
		p_showInPanel:setOn(false)
	end, 500)

	e_guarder:scheduleEvent(function()
		tab:child("scrollablePanel"):ensureChildVisibleOnTop(p_showInPanel:child("optionsCategoryLabel"))
	end, 1)
end

function getOptionWidget(key, recursive)
	local optionWidget = e_window:rchild(key .. "-labelWidget")

	if not optionWidget then
		lError("option widget not found for key %s", key)

		return
	end

	return not recursive and optionWidget or optionWidget:child(key .. "-widget")
end

function getTopMenuButton()
	return modules.game_topmenu.getButton("optionsButton")
end

function _onUpdateFps(fps)
	if e_settingScope.showFps then
		local fpsFormat = g_app.isDevelMode() and "%.2f" or "%.f"

		if e_settingScope.asyncRender then
			e_fpsWindow:setText(string.format("FPS: " .. fpsFormat, g_painter.getFps()))
		else
			e_fpsWindow:setText(string.format("FPS: " .. fpsFormat, fps))
		end
	end
end

function _onWindowShown()
	if e_settingScope.muteAudioWhenMinimized and e_settingScope.masterVolume > 0 then
		g_sounds.setAudioEnabled(true)
	end

	e_guarder:release("auto-save-event")
end

function _onWindowHidden()
	if e_settingScope.muteAudioWhenMinimized then
		g_sounds.setAudioEnabled(false)
	end

	if g_app.isMobile() then
		if g_app.isInitializing() then
			return
		end

		g_settings.save()

		if modules.game_minimap then
			modules.game_minimap.saveMap()
		end
	elseif math.seconds() >= SETTINGS_AUTO_SAVE_INTERVAL and not e_guarder:isAcquired("auto-save-cooldown") then
		local function func()
			g_settings.save()
			e_guarder:hold("auto-save-cooldown", SETTINGS_AUTO_SAVE_INTERVAL * 1000)
		end

		if g_game.isOnline() then
			e_guarder:rescheduleEvent("auto-save-event", func, SETTINGS_AUTO_SAVE_ONLINE_DELAY * 1000)
		else
			func()
		end
	end
end

function _monitorFps(callback, sampleAmount)
	if p_monitoringFps then
		return
	end

	local fpsSamples = {}

	sampleAmount = sampleAmount or 10

	e_guarder:cycleEvent(function()
		table.insert(fpsSamples, g_painter.getFps())

		if #fpsSamples == sampleAmount then
			local sum = 0

			for i = 1, #fpsSamples do
				sum = sum + fpsSamples[i]
			end

			callback(sum / sampleAmount)

			p_monitoringFps = false
		end
	end, 1000, false, sampleAmount)

	p_monitoringFps = true
end

function _autoAdjust()
	local fps = g_painter.getFps()

	if fps <= 30 and e_settingScope.enableShaders then
		_monitorFps(function(average)
			if average <= 30 then
				g_settings.set("enableShaders", false)
			end
		end)
	elseif fps >= 48 and not e_settingScope.enableShaders then
		_monitorFps(function(average)
			if average >= 48 then
				g_settings.set("enableShaders", true)
			end
		end)
	end
end

function resetSettings()
	local function yesFunc()
		for key, val in pairs(DefaultSettings) do
			g_settings.set(key, val)
		end

		displayMustRestart(true)
	end

	local messagebox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to reset all settings?"), yesFunc)

	messagebox:setDestroyOnLoseFocus(true)
end

function addCategory(name, subcategoryName)
	subcategoryName = subcategoryName or tr("General")

	local tab = e_optionsCategories:addTab(name)
	local bookmarks = tab:child("bookmarksPanel")

	connect(bookmarks, "onChildAdd", updateBookmarksPanelVisibility)
	connect(bookmarks, "onChildRemove", updateBookmarksPanelVisibility)

	return tab, addBookmark(subcategoryName, name)
end

function addBookmark(name, parent)
	local parentTab = getCategoryTab(parent)
	local bookmarkPanel

	if not parentTab then
		parentTab, bookmarkPanel = addCategory(parent, name)

		return bookmarkPanel
	end

	local panel = e_optionsCategories:getTabPanel(parent):child("scrollablePanel")

	bookmarkPanel = e_styler:createWidget("OptionsCategoryPanel", panel, name .. "-bookmarkPanel")

	local label = bookmarkPanel:child("optionsCategoryLabel")

	label:setText(name)

	local bookmarks = parentTab:child("bookmarksPanel")
	local bookmarkButton

	if g_app.isMobile() then
		-- block empty
	else
		bookmarkButton = e_styler:createWidget("OptionsBookmarkButton", bookmarks, name .. "-bookmarkButton")

		bookmarkButton:setText("- " .. name)
	end

	if bookmarkButton then
		function bookmarkButton.onClick()
			showIn(parent, name)
		end
	end

	return bookmarkPanel
end

function removeCategory(name)
	e_optionsCategories:removeTab(name)
end

function removeBookmark(name, parent)
	local parentTab = getCategoryTab(parent)

	if not parentTab then
		lWarning("trying to remove bookmark " .. name .. " but parent " .. parent .. " does not exist")

		return
	end

	local panel = e_optionsCategories:getTabPanel(parent):child("scrollablePanel")
	local categoryPanel = panel:child(name .. "-bookmarkPanel")

	if g_app.isMobile() then
		if categoryPanel then
			categoryPanel:destroy()
		end

		return
	end

	local bookmarks = parentTab:child("bookmarksPanel")
	local bookmarkButton = bookmarks:child(name .. "-bookmarkButton")

	if not categoryPanel or not bookmarkButton then
		lWarning("trying to remove bookmark " .. name .. " from parent " .. parent .. " but bookmark does not exist")

		return
	end

	categoryPanel:destroy()
	bookmarkButton:destroy()
end

function getCategoryTab(name)
	return e_optionsCategories:getTab(name)
end

function getBookmarkPanel(name, parent)
	local panel = e_optionsCategories:getTabPanel(parent)

	if panel then
		return panel:rchild(name .. "-bookmarkPanel")
	end
end

function addFunctionButton(name, func, widget)
	if getCategoryTab(name) then
		lWarning("trying to add function button with name " .. name .. " but there already is a tab with such name")

		return
	end

	local tab = addCategory(name)

	tab:on()
	tab:setFocusable(false)

	function tab.onClick()
		if func() ~= false then
			hide()

			if widget then
				local hideCb

				function hideCb(self, visible)
					disconnect(self, "onVisibilityChange", visibleCb)

					if not visible and e_guarder:isAcquired("hide-callback-" .. name) then
						show()
					end
				end

				connect(widget, "onVisibilityChange", hideCb)
			end

			e_guarder:hold("hide-callback-" .. name, HIDE_CALLBACK_DURATION)
		end
	end

	return tab
end

function removeFunctionButton(name)
	removeCategory(name)
end

function releaseFunctionButtonHideCallback(name)
	e_guarder:release("hide-callback-" .. name)
end

function registerOptions(name, parent, options)
	local bookmarkPanel = getBookmarkPanel(name, parent)

	bookmarkPanel = bookmarkPanel or addBookmark(name, parent)

	if not options or table.empty(options) then
		return
	end

	for _, option in ipairs(options) do
		if option.hiddenOnMobile and g_app.isMobile() then
			-- block empty
		elseif option.key == nil then
			bookmarkPanel = getBookmarkPanel(option.text, parent)

			if not bookmarkPanel then
				bookmarkPanel = addBookmark(option.text, parent)
			end
		else
			if not option.hidden then
				local label, widget
				local style = {}

				if option.type == "checkbox" then
					label = e_styler:createWidget("OptionsLabel", bookmarkPanel, option.key .. "-labelWidget")

					label:setText(option.text)
					label:setTooltip(option.tooltip)

					widget = e_styler:createWidget("OptionsCheckBox", label, option.key .. "-widget")

					widget:setChecked(g_settings.getBoolean(option.key, option.default))

					widget.bindAttribute = "checked"
				elseif option.type == "combobox" then
					label = e_styler:createWidget("OptionsLabel", bookmarkPanel, option.key .. "-labelWidget")

					label:setText(option.text)
					label:setTooltip(option.tooltip)

					widget = e_styler:createWidget("OptionsComboBox", label, option.key .. "-widget")

					local values = option.values

					if type(values) == "function" then
						values = values()
					end

					for _, o in ipairs(values) do
						widget:addOption(o.text, o.data or o.text, o.shortcut)
					end

					widget.bindAttribute = "data"
				elseif option.type == "slider" then
					label = e_styler:createWidget("OptionsLabel", bookmarkPanel, option.key .. "-labelWidget")

					label:setText(option.text)
					label:setTooltip(option.tooltip)

					widget = e_styler:createWidget("OptionsSlider", label, option.key .. "-widget")
					style.minimum = option.minimum
					style.maximum = option.maximum

					if type(option.showValue) == "function" then
						widget:setShowValue(option.showValue)
					else
						style["show-value"] = option.showValue
					end

					widget.bindAttribute = "value"
				end

				widget:mergeStyle(OTMLNode.fromTable(style))
				e_settingScope:smartBind(option.key, widget, widget.bindAttribute)
				connect(label, "onFirstDraw", function(self)
					if not g_app.isMobile() then
						self:setTextPaddingRight(widget:getWidth() + dpunittopixels("2sp"))
						self:setResizeFontToFit(true, true)
					end
				end)

				if option.dependencies then
					for dependency, desiredValue in pairs(option.dependencies) do
						if not p_dependencies[dependency] then
							p_dependencies[dependency] = {}
						end

						p_dependencies[dependency][option.key] = desiredValue

						if DefaultSettings[dependency] ~= nil then
							local value = e_settingScope[dependency]

							_updateOptionVisibility(option.key, type(desiredValue) == "function" and desiredValue(value) or value == desiredValue)
						end
					end
				end

				local function hoverCb(self, hovered)
					label:setChanged(hovered)
				end

				connect(widget, "onHoverChange", hoverCb)

				if option.type == "slider" then
					for child in ivalues(widget:getChildren()) do
						connect(child, "onHoverChange", hoverCb)
					end
				end
			end

			if option.mustRestart then
				function option.restartCallback(v, oldv)
					displayMustRestart(oldv ~= nil)
				end

				e_settingScope:watch(option.key, option.restartCallback)
			end

			if DefaultSettings[option.key] ~= nil then
				lWarning("settings with key " .. option.key .. " is duplicated")
			else
				DefaultSettings[option.key] = option.default
				e_settingScope[option.key] = g_settings.get(option.key, option.default)

				e_settingScope:bind(option.key, g_settings, "onChange(" .. option.key .. ")", function(v)
					g_settings.set(option.key, v)
					_updateDependentsVisibility(option.key, v)
				end, "menu_options")
			end

			if option.callback then
				e_settingScope:watch(option.key, option.callback)
			end
		end
	end
end

function unregisterOptions(name, parent, options)
	if not options or table.empty(options) then
		lWarning("trying to unregister nil or empty options. parent: " .. parent .. ", name: " .. name)

		return
	end

	local bookmarkPanel = getBookmarkPanel(name, parent)

	if not bookmarkPanel then
		lWarning("there is no such bookmark for unregistering options. parent: " .. parent .. ", name: " .. name)

		return
	end

	for _, option in ipairs(options) do
		local labelWidget

		if option.hiddenOnMobile and g_app.isMobile() then
			-- block empty
		elseif option.key == nil then
			labelWidget = bookmarkPanel:rchild(option.text .. "-labelWidget")
			bookmarkPanel = getBookmarkPanel(option.text, parent)
		else
			labelWidget = bookmarkPanel:rchild(option.key .. "-labelWidget")

			local widgetName = option.key .. "-widget"
			local widget = bookmarkPanel:rchild(widgetName)

			if widget then
				e_settingScope:smartUnbind(option.key, widget, widget.bindAttribute)
				widget:destroy()
			elseif not option.hidden then
				lWarning("could not find widget " .. widgetName .. " to unregister")
			end

			if option.dependencies then
				for dependency in ipairs(option.dependencies) do
					p_dependencies[dependency][option.key] = nil
				end
			end

			if option.callback then
				e_settingScope:unwatch(option.key, option.callback)
			end

			if option.restartCallback then
				e_settingScope:unwatch(option.key, option.restartCallback)
			end

			DefaultSettings[option.key] = nil

			e_settingScope:unbind(option.key, g_settings, "onChange(" .. option.key .. ")", "menu_options")
		end

		if labelWidget then
			labelWidget:destroy()
		end
	end

	if not bookmarkPanel:hasChildren() then
		removeBookmark(name, parent)
	end
end

function _updateDependentsVisibility(option, value)
	local dependents = p_dependencies[option]

	if type(dependents) ~= "table" then
		return
	end

	for dependent, desiredValue in pairs(dependents) do
		_updateOptionVisibility(dependent, type(desiredValue) == "function" and desiredValue(value) or value == desiredValue)
	end
end

function _updateOptionVisibility(key, visible)
	local labelWidget = e_window:rchild(key .. "-labelWidget")
	local widget = e_window:rchild(key .. "-widget")

	if not labelWidget or not widget then
		lWarning("_updateOptionVisibility: could not find labelWidget or widget for key " .. key .. ", visible " .. tostring(visible))

		return
	end

	labelWidget:setVisible(visible)
	widget:setVisible(visible)
end
