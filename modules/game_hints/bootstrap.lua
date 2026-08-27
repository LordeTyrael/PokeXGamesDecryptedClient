-- chunkname: @/assets/modules/game_hints/bootstrap.klua

HintsBootstrap = {}

local p_opCode = AdditionalExtendedIds.BootstrapTour
local p_currentTour = 1
local p_currentTourId
local p_tours = {}
local p_currentHighlight = 0
local p_currentHighlightInterface = ""
local p_highlighInterfaceCache = {}
local p_highlighIdCache = {}
local p_trackedPositionEffects = {}
local p_persistent = false
local p_soundConfigByName = {
	master = {
		enableAudio = true,
		getSoundFunction = function()
			return g_settings.get("masterVolume")
		end,
		setSettingsFunction = function(settingSound)
			g_settings.set("masterVolume", settingSound)
		end
	},
	music = {
		getSoundFunction = function()
			return g_settings.get("musicVolume")
		end,
		setSettingsFunction = function(settingSound)
			g_settings.set("musicVolume", settingSound)
		end
	},
	environment = {
		getSoundFunction = function()
			return g_settings.get("environmentVolume")
		end,
		setSettingsFunction = function(settingSound)
			g_settings.set("environmentVolume", settingSound)
		end
	},
	effects = {
		getSoundFunction = function()
			return g_settings.get("effectsVolume")
		end,
		setSettingsFunction = function(settingSound)
			g_settings.set("effectsVolume", settingSound)
		end
	}
}

function HintsBootstrap.init()
	e_styler:import("bootstrap")

	e_bootstrapWindow = e_styler:createWidget("BootstrapWindow", g_gameRootPanel)

	e_guarder:acquire(e_bootstrapWindow)
	g_game.handleExtended(p_opCode, HintsBootstrap.onReceiveOpCode)
end

function HintsBootstrap.terminate()
	g_game.unhandleExtended(p_opCode, HintsBootstrap.onReceiveOpCode)
end

function HintsBootstrap.online()
	return
end

function HintsBootstrap.offline()
	HintsBootstrap.hide()

	p_currentTourId = nil
end

function HintsBootstrap.hide()
	e_bootstrapWindow:hide()
end

function HintsBootstrap.close(oakInterface)
	local persistentChecked

	if not oakInterface then
		HintsBootstrap.hide()

		persistentChecked = e_dontShowAgain:isChecked()
	else
		HintsTutorial.closeOak()

		persistentChecked = e_oakDontShowAgain:isChecked()
	end

	if p_persistent then
		g_game.sendExtended(p_opCode, "persistent", persistentChecked)
	end

	p_currentTourId = nil
end

function HintsBootstrap.onReceiveOpCode(params)
	local action = params.action

	if action == "close" then
		p_currentTourId = nil

		return HintsBootstrap.hide()
	elseif action == "highlight-item" then
		return HintsBootstrap.highlightItem(params)
	elseif action == "highlight-position" then
		return HintsBootstrap.highlightPosition(params)
	elseif action == "highlight-interface" then
		return HintsBootstrap.highlightInterface(params)
	end

	local tourId = params.id

	if tourId then
		if p_currentTourId == tourId then
			return
		end

		p_currentTourId = tourId
	end

	p_tours = params.tours
	p_persistent = params.persistent

	if params.oakInterface then
		g_game.playInterfaceSound("notification_03")

		return HintsTutorial.setupOakPages(p_persistent)
	end

	_updateTour(1)
end

function HintsBootstrap.highlightInterface(params)
	local name = params.name

	if not name then
		modules.game_hints.removeHints("interfaceHighlight")

		return
	end

	if p_currentHighlightInterface == name then
		return
	end

	if p_highlighInterfaceCache[name] then
		return
	end

	if name == "fishing-rod" then
		_animateItemFromWidget(modules.game_actionbar.getFishingRod(), params.time or 10000, true, "interfaceHighlight")
		_createArrow(modules.game_actionbar.getFishingRod(), params.time or 10000, true, 180, "interfaceHighlight")
	end

	p_currentHighlightInterface = name
	p_highlighInterfaceCache[name] = true
end

function HintsBootstrap.highlightItem(params)
	local itemCount = g_game.getItemsCount()
	local itemId = params.itemId

	if itemId == 0 then
		p_currentHighlight = 0

		_resetItemHighlights()

		return
	end

	if not itemCount[itemId] or itemCount[itemId] < 1 then
		return
	end

	if p_currentHighlight == itemId then
		return
	end

	if p_highlighIdCache[itemId] then
		return
	end

	_resetItemHighlights()

	p_currentHighlight = itemId
	p_highlighIdCache[itemId] = true

	local time = params.time or 10000
	local containers = g_game.getContainers()

	for _, container in pairs(containers) do
		if _highlightContainerItem(container, itemId, time) then
			return
		end
	end

	local playerInventory = modules.game_containers.getInventoryBag()

	if not playerInventory then
		modules.game_containers.toggle()

		local function onCreateInventoryBag(self)
			_highlightContainerItem(self, itemId, time)
			e_guarder:release("itemHighlight")
		end

		e_guarder:reconnect("itemHighlight", g_game, "onCreateInventoryBag", onCreateInventoryBag)

		return
	end

	_highlightContainerItem(playerInventory, itemId, time)
end

function HintsBootstrap.highlightPosition(params)
	local pos = params.position
	local positionHash = math.hashposition(pos)

	if params.remove then
		removePositionTracker(positionHash)

		return
	end

	if p_trackedPositionEffects[positionHash] then
		removePositionTracker(positionHash)
	end

	local positionEffect = Effect.create()

	positionEffect:setId(params.effect)
	positionEffect:setFixed(true)

	p_trackedPositionEffects[positionHash] = positionEffect

	addPositionTracker(positionEffect, pos)

	local duration = params.duration

	if not duration then
		return
	end

	e_guarder:rescheduleEvent("highlight-position-" .. positionHash, function()
		removePositionTracker(positionHash)
	end, duration * 1000)
end

function addPositionTracker(effect, pos)
	g_map.addThing(effect, pos)
end

function removePositionTracker(hashPos)
	local effect = p_trackedPositionEffects[hashPos]

	if not effect then
		return
	end

	g_map.removeThing(effect)

	p_trackedPositionEffects[hashPos] = nil
end

function HintsBootstrap.getCurrentBootstrapPage()
	return p_currentTour
end

function HintsBootstrap.getCurrentBootstrapPageCount()
	return #p_tours
end

function HintsBootstrap.setCurrentBootstrapPage(page)
	p_currentTour = page
end

function HintsBootstrap.getPageInformations(index)
	return p_tours[index]
end

function _getArrowPosition(rotation, widget)
	if rotation == 90 then
		return {
			x = widget:getX() - dpunittopixels("64sp"),
			y = widget:getY() - widget:getHeight() / 2
		}
	elseif rotation == 180 then
		return {
			x = widget:getX() - widget:getWidth() / 2,
			y = widget:getY() - widget:getHeight() * 2
		}
	end
end

function _createArrow(widget, time, fromPos, rotation, group)
	rotation = rotation or 90

	local pos = _getArrowPosition(rotation, widget)

	if not fromPos then
		fromPos = pos
		pos = nil
	end

	group = group or "itemHighlight"

	local arrow = modules.game_hints.showArrow(group, nil, time, rotation, nil, nil, fromPos, pos)
	local arrowGuarder = arrow:createOrGetGuarder()

	arrowGuarder:connect(widget:getParent(), "onGeometryChange", function(widget, oldRect, newRect)
		local position = _getArrowPosition(rotation, widget)

		arrow:setPosition(position)
	end)
end

function _animateItemFromWidget(widget, time, isInterface, group)
	local parent = widget:getParent()

	if not isInterface then
		parent:ensureChildVisible(widget)
	end

	group = group or "itemHighlight"

	modules.game_hints.animateWidget(group, widget, "background-color", {
		"500ms -1 alternate",
		OTMLNode.fromTable({
			"pallet-a-4-light",
			"pallet-blue-hover"
		})
	}, "pallet-a-4-light", time)
	modules.game_hints.animateWidget(group, widget, "color", {
		"500ms -1 alternate",
		OTMLNode.fromTable({
			"white",
			"pallet-blue-hover"
		})
	}, "white", time)
end

function _resetItemHighlights()
	modules.game_hints.removeHints("itemHighlight")
end

function _getItemFromBag(itemId, bag)
	for _, item in ipairs(bag:getChildren()) do
		if item:getItemId() == itemId then
			return item
		end
	end
end

function _connectContainerUpdate(container, itemId, time)
	e_guarder:scheduleEvent(function()
		e_guarder:release("containerUpdateItemHighlight")
		_resetItemHighlights()
	end, time)
	e_guarder:reconnect("containerUpdateItemHighlight", container, "onChange", function()
		local window = container.window

		if window then
			local contentsPanel = window:child("contentsPanel")

			if contentsPanel then
				_resetItemHighlights()

				local item = _getItemFromBag(itemId, contentsPanel)

				if not item then
					return
				end

				_createArrow(item, time)
				_animateItemFromWidget(item, time)
			end
		end
	end)
end

function _highlightContainerItem(container, itemId, time)
	local window = container.window

	if not window then
		return false
	end

	local panel = window:child("contentsPanel")

	if not panel then
		return false
	end

	local item = _getItemFromBag(itemId, panel)

	if not item then
		return false
	end

	_connectContainerUpdate(container, itemId, time)
	_createArrow(item, time, true)
	_animateItemFromWidget(item, time)

	return true
end

function _updateTour(page)
	p_currentTour = page

	_toggleNavButtons(page, #p_tours)

	local tour = p_tours[page]

	if not tour then
		return
	end

	if tour.image then
		tour.image.source = tour.image.source:gsub("tcc/", "bootstrap/")
	end

	if tour.image and g_resources.guessFileExists("images/" .. tour.image.source, "png") then
		e_bootstrapImage:setImageSource("images/" .. tour.image.source)
		e_bootstrapImage:restartImageAnimation()
		e_bootstrapImage:setSize(tour.image.size)
		e_bootstrapText:unchange()
	else
		e_bootstrapImage:setImageSource()
		e_bootstrapImage:resize(0, 0)
		e_bootstrapText:change()
	end

	if tour.info and tour.info.text then
		e_bootstrapText:setText(tour.info.text)
	else
		e_bootstrapText:clearText()
	end

	local suggestions = tour.suggestions

	if suggestions then
		if suggestions.activeShader and suggestions.activeSounds then
			e_suggestionLabel:setText(tr("Activate Shader and Sound"))
		elseif suggestions.activeSounds then
			e_suggestionLabel:setText(tr("Activate Sound"))
		elseif suggestions.activeShader then
			e_suggestionLabel:setText(tr("Activate Shader"))
		end
	end

	e_suggestionSwitch.ignoreCheck = true

	e_suggestionSwitch:uncheck()

	e_suggestionSwitch.ignoreCheck = nil

	e_suggestionSwitch:setVisible(suggestions)
	e_suggestionLabel:setVisible(suggestions)
	e_dontShowAgain:setVisible(p_persistent or false)
	e_dontShowAgain:uncheck()
	e_bootstrapHeader:setText(tour.title)
	e_bootstrapWindow:show()
	e_bootstrapWindow:raise()
	e_bootstrapWindow:focus()
end

function _toggleNavButtons(currentPage, pages)
	e_bootstrapNavPanel:child("firstPage"):setEnabled(currentPage > 1)
	e_bootstrapNavPanel:child("prevPage"):setEnabled(currentPage > 1)
	e_bootstrapNavPanel:child("nextPage"):setEnabled(pages > 1 and currentPage < pages)
	e_bootstrapNavPanel:child("lastPage"):setEnabled(pages > 1 and currentPage < pages)

	local pageText = e_bootstrapNavPanel:child("page")

	pageText:setText(string.format(pageText.baseText, currentPage, pages))
	e_bootstrapNavPanel:setVisible(pages > 1)
end

function _onChangeWindowPage(changeTo)
	local page = p_currentTour

	if changeTo == "first" then
		page = 1
	elseif changeTo == "last" then
		page = #p_tours
	elseif changeTo == "prev" then
		page = page - 1
	elseif changeTo == "next" then
		page = page + 1
	end

	_updateTour(page)
end

function onSuggestionChanged(switch, checked)
	if switch.ignoreCheck then
		return
	end

	local tour = p_tours[p_currentTour]

	if not tour then
		return
	end

	local suggestions = tour.suggestions

	if not suggestions then
		return
	end

	if checked then
		if suggestions.activeShader then
			_showShader(suggestions.activeShader)
		end

		if suggestions.activeSounds then
			_changeSoundVolume(suggestions.activeSounds)
		end
	else
		if suggestions.activeShader then
			_restoreShader()
		end

		if suggestions.activeSounds then
			_restoreSoundVolume(suggestions.activeSounds)
		end
	end
end

function _changeSoundVolume(soundsConfig)
	for _, sound in ipairs(soundsConfig) do
		local config = p_soundConfigByName[sound.name]

		if config then
			local settingSound = sound.volume * 100
			local currentVolume = config.getSoundFunction()

			if currentVolume < settingSound then
				config.setSettingsFunction(settingSound)
				g_settings.set("bootstrap-restore-" .. sound.name, currentVolume)

				if config.enableAudio then
					g_sounds.setAudioEnabled(true)
				end
			end
		end
	end
end

function _showShader(shaderFactor)
	g_settings.set("bootstrap-restore-shader", g_settings.get("enableShaders"))
	g_settings.set("bootstrap-restore-shader-intensity", g_settings.get("shaderIntensity"))
	g_game.showShader(true)
	g_settings.set("shaderIntensity", shaderFactor * 100)
end

function _restoreSoundVolume(soundsConfig)
	for _, sound in ipairs(soundsConfig) do
		local config = p_soundConfigByName[sound.name]

		if config then
			local volume = g_settings.get("bootstrap-restore-" .. sound.name)
			local currentVolume = config.getSoundFunction()

			if volume and volume < currentVolume then
				config.setSettingsFunction(volume)
				g_settings.remove("bootstrap-restore-" .. sound.name)
			end
		end
	end
end

function _restoreShader()
	local shaderActive = g_settings.get("bootstrap-restore-shader")
	local shaderIntensity = g_settings.get("bootstrap-restore-shader-intensity")

	if shaderActive ~= nil then
		g_game.showShader(shaderActive)
		g_settings.remove("bootstrap-restore-shader")
	end

	if shaderIntensity then
		g_settings.set("shaderIntensity", shaderIntensity)
		g_settings.remove("bootstrap-restore-shader-intensity")
	end
end
