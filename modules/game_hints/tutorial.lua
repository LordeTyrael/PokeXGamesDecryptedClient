-- chunkname: @/assets/modules/game_hints/tutorial.klua

HintsTutorial = {}

local p_opCode = AdditionalExtendedIds.PlayTutorial
local p_disabledTopMenu, p_isTutorialActive
local p_gradualText = ""
local p_sound, p_gradualTextEvent
local p_referenceWidgetInfo = {}
local p_topMenuButtons = {
	game_inventory = "inventoryButton",
	game_minimap = "minimapButton",
	game_pokemon = "pokemonButton"
}
local p_disabledStages = {
	game_pokemon = function()
		return not modules.game_pokemon.isLegacy()
	end
}
local p_disabledImages = {
	"pokedex",
	"flame",
	"shop"
}
local p_customStageByImage = {
	capture = "game_containers",
	flame = "game_pokemoves",
	summon = "game_pokemon",
	change = "game_pokemon2"
}

function HintsTutorial.init()
	e_styler:import("tutorial")

	e_oakPanel = e_styler:createWidget("OakPanel", g_gameRootPanel)
	e_tutorialImage = e_styler:createWidget("TutorialImage", g_gameRootPanel)

	e_guarder:acquireMany(e_oakPanel, e_tutorialImage)
	e_guarder:connect(modules.game_containers, "onToggle", function()
		_sendAdvanceUseButton("game_inventory", true)
	end)
	e_guarder:connect(modules.game_pokemon_legacy, "onToggle", function()
		_sendAdvanceUseButton("game_pokemon", true)
	end)
	e_guarder:connect(modules.game_npctrade, "onHide", _onNpcWindowHide)
	e_guarder:connect(modules.game_npctrade.e_radioTabs, "onSelectionChange", _onNpcWindowTabChange)
	e_guarder:connect(modules.game_npctrade, "onFinishQuickSell", _onNpcWindowFinishQuickSell)
	e_guarder:connect(g_game, "onToggleFullMap", function(fullmap)
		if not fullmap then
			_sendAdvanceUseButton("minimap_fullmap", true)
		end
	end)
	e_guarder:connect(g_game, "onGameOwnSummon", function()
		_sendAdvanceUseButton("game_pokemon")
	end)
	e_guarder:connect(g_game, "onToggleFullMap", _onToggleFullMap)

	e_guarderEvents = guarder.new()

	g_game.handleExtended(p_opCode, function(params)
		e_guarderEvents:addEvent(function()
			HintsTutorial.onReceiveOpCode(params)
		end)
	end)
end

function HintsTutorial.terminate()
	g_game.unhandleExtended(p_opCode)
	e_guarderEvents:destroy()
end

function HintsTutorial.online()
	return
end

function HintsTutorial.offline()
	e_guarderEvents:releaseAll()
	e_oakPanel:hide()
	e_tutorialImage:hide()

	if isTutorialActive() then
		_setTopMenuEnabled(true)
	end

	p_disabledTopMenu = nil
	p_isTutorialActive = nil

	modules.game_actionbar.show()
end

function HintsTutorial.onReceiveOpCode(params)
	p_isTutorialActive = true

	if params.action == "closeAll" then
		_closeAllModules()
	elseif params.action == "modulesEnabled" then
		_setTopMenuEnabled(params.enabled)

		if params.enabled then
			p_isTutorialActive = nil
		end
	elseif params.action == "enable" then
		_showTopMenuButton(params.moduleName)
	elseif params.action == "text" then
		_setOakText(params.text)
	elseif params.action == "sound" then
		_playSound(params.sound)
	elseif params.action == "windowVisible" then
		_toggleOakVisibility(params.visible)
		e_oakNavPanel:setVisible(false)
	elseif params.action == "image" then
		if params.image:len() ~= 0 and p_customStageByImage[params.image] then
			e_guarderEvents:rescheduleEvent("show-tutorial", function()
				showTutorialHint(p_customStageByImage[params.image], params.duration, params.action)
			end, 1000)
			_setImage("")
		else
			_setImage(params.image)

			if _.contains({
				"keyboard",
				"leftmouse",
				"rightmouse"
			}, params.image) then
				g_game.playInterfaceSound("notification_03")
			end
		end
	elseif params.action == "arrow" then
		removeHints("tutorial")

		if params.moduleName then
			if p_disabledStages[params.moduleName] and p_disabledStages[params.moduleName]() then
				e_guarderEvents:release("show-tutorial")
				_sendAdvanceUseButton(params.moduleName)
			else
				e_guarderEvents:rescheduleEvent("show-tutorial", function()
					showTutorialHint(params.moduleName, params.duration, params.action)
				end, 1000)
			end
		else
			e_guarderEvents:release("show-tutorial")
		end
	end
end

function HintsTutorial.setupOakPages(persistent)
	_toggleOakVisibility(true)
	e_oakDontShowAgain:setVisible(persistent)
	e_oakDontShowAgain:uncheck()
	_configureNavigationBarOak(1)
end

function HintsTutorial.closeOak()
	_toggleOakVisibility(false)
end

function showTutorialHint(moduleName, duration, fromAction)
	local blackScreen, sound = false

	p_referenceWidgetInfo = {}

	if fromAction == "arrow" and p_topMenuButtons[moduleName] then
		local topButton = modules.game_topmenu.getButton(p_topMenuButtons[moduleName])

		if topButton then
			local arrow = showArrow("tutorial", {
				{
					AnchorEdge.Top,
					modules.game_topmenu.getTopMenu():getId(),
					AnchorEdge.Bottom
				}
			}, duration)

			arrow:setX(topButton:getX() - dpunittopixels("16sp"))
			arrow:setMarginTop(g_window.getHeight() / 2)
			arrow:applyTransition("margin-top", "0", "2s cubic")

			blackScreen = true
			sound = "notification_04"
		end
	elseif moduleName == "game_pokemon" or moduleName == "game_pokemon2" then
		if modules.game_pokemon.isLegacy() then
			local pokeballSlot = modules.game_pokemon_legacy.getPokeballSlot()

			animateWidget("tutorial", pokeballSlot, "background-color", {
				"1s -1 alternate",
				OTMLNode.fromTable({
					"pallet-a-4-light",
					"danger"
				})
			}, "pallet-a-4-light", duration)

			local toPosition = {
				x = pokeballSlot:getX() - pokeballSlot:getWidth() / 2,
				y = pokeballSlot:getY() + pokeballSlot:getHeight()
			}
			local arrow = showArrow("tutorial", nil, duration, 0, nil, nil, true, toPosition)
			local arrowGuarder = arrow:createOrGetGuarder()

			arrowGuarder:scheduleEvent(function()
				arrowGuarder:connect(pokeballSlot, "onGeometryChange", function(widget, oldRect, newRect)
					local position = {
						x = newRect.x - newRect.width / 2,
						y = newRect.y + newRect.height
					}

					arrow:setPosition(position)
				end)
			end, 2000)

			sound = "notification_04"
		else
			local pokemon = modules.game_pokemon.getPokemonWidgetByIndex(1)

			if pokemon and moduleName == "game_pokemon" then
				local pokemonSlot = pokemon:child("pokemonSlot")

				showArrow("tutorial", nil, duration, nil, nil, nil, true, {
					x = pokemonSlot:getX() - dpunittopixels("8sp"),
					y = pokemonSlot:getY() + pokemonSlot:getHeight()
				})
				animateWidget("tutorial", pokemonSlot, "image-color", {
					"1s -1 alternate",
					OTMLNode.fromTable({
						"#111",
						"#888"
					})
				}, "#111", duration)

				sound = "notification_04"
			else
				local widgetId = modules.game_pokemon.getPokemonPanel():getId()

				showArrow("tutorial", {
					{
						AnchorEdge.Top,
						widgetId
					},
					{
						AnchorEdge.Left,
						widgetId,
						AnchorEdge.Right
					}
				}, duration, -90)
			end
		end

		blackScreen = true
	elseif moduleName == "game_pokemoves" then
		if modules.game_pokemoves.isPokemovesOn() then
			local pokemovesId = modules.game_pokemoves.getMovesWindow():getId()
			local arrow = showArrow("tutorial", {
				{
					AnchorEdge.Bottom,
					pokemovesId,
					AnchorEdge.Top
				},
				{
					AnchorEdge.HorizontalCenter,
					pokemovesId
				}
			}, duration, 180)

			arrow:setMarginBottom(g_window.getHeight() / 2)
			arrow:applyTransition("margin-bottom", "0", "2s cubic")

			blackScreen = true
			sound = "notification_04"
		end
	elseif moduleName == "game_pokedex" then
		local pokedex = modules.game_actionbar.getPokedex()

		if pokedex then
			local arrow = showArrow("tutorial", nil, duration, 180, nil, nil, true, {
				x = pokedex:getX() - dpunittopixels("16sp"),
				y = pokedex:getY() - dpunittopixels("64sp")
			})
			local arrowGuarder = arrow:createOrGetGuarder()

			arrowGuarder:scheduleEvent(function()
				arrowGuarder:connect(pokedex, "onGeometryChange", function(widget, oldRect, newRect)
					local position = {
						x = newRect.x - dpunittopixels("16sp"),
						y = newRect.y - arrow:getHeight()
					}

					arrow:setPosition(position)
				end)
			end, 2000)

			blackScreen = true
			sound = "notification_04"
		end
	elseif moduleName == "game_containers" then
		local bag = modules.game_containers.getInventoryBag()

		if bag then
			bag = bag:getWindow()

			bag:setBorderWidth(1)
			animateWidget("tutorial", bag, "border-color", {
				"1s -1 alternate",
				OTMLNode.fromTable({
					"alpha",
					"pallet-blue-idle"
				})
			}, "alpha", duration)
		end

		_setImage("capture")

		sound = "notification_03"
	elseif moduleName == "npctrade_sell" or moduleName == "npctrade_buy" then
		local tabId = moduleName == "npctrade_sell" and modules.game_npctrade.e_npcSellTab:getId() or modules.game_npctrade.e_npcBuyTab:getId()

		showArrow("tutorial", {
			{
				AnchorEdge.Top,
				tabId,
				AnchorEdge.Bottom
			},
			{
				AnchorEdge.HorizontalCenter,
				tabId
			}
		}, duration, nil, modules.game_npctrade.e_windowBody)

		p_referenceWidgetInfo = {
			id = tabId,
			moduleName = moduleName
		}
	elseif moduleName == "npctrade_quicksell" then
		local buttonId = modules.game_npctrade.e_quickSellButton:getId()

		showArrow("tutorial", {
			{
				AnchorEdge.Bottom,
				buttonId,
				AnchorEdge.Top
			},
			{
				AnchorEdge.HorizontalCenter,
				buttonId
			}
		}, duration, 180, modules.game_npctrade.e_windowBody)

		p_referenceWidgetInfo = {
			id = buttonId,
			moduleName = moduleName
		}
	end

	if blackScreen then
		showBlackScreen("tutorial")
	end

	if sound then
		g_game.playInterfaceSound(sound)
	end
end

function isTutorialActive()
	return p_isTutorialActive
end

function _onChangeWindowPageOak(changeTo)
	local page = HintsBootstrap.getCurrentBootstrapPage()

	if changeTo == "first" then
		page = 1
	elseif changeTo == "last" then
		page = HintsBootstrap.getCurrentBootstrapPageCount()
	elseif changeTo == "prev" then
		page = page - 1
	elseif changeTo == "next" then
		page = page + 1
	end

	_configureNavigationBarOak(page)
end

function _configureNavigationBarOak(index)
	_setOakText("")

	local pages = HintsBootstrap.getCurrentBootstrapPageCount()

	if p_gradualTextEvent then
		_skipText()

		return
	end

	local prevPage = e_oakNavPanel:child("prevPage")
	local state = index > 1

	prevPage:setVisible(state)

	local prevText = e_oakNavPanel:child("prevText")

	prevText:setVisible(state)

	local nextPage = e_oakNavPanel:child("nextPage")

	state = pages > 1 and index < pages

	nextPage:setVisible(state)

	local nextText = e_oakNavPanel:child("nextText")

	nextText:setVisible(state)

	state = pages > 1

	e_oakNavPanel:setVisible(state)
	HintsBootstrap.setCurrentBootstrapPage(index)
	e_oakCloseButton:setVisible(true)

	local infos = HintsBootstrap.getPageInformations(index)

	if infos.info then
		_setOakText(infos.info.text, true)
	end
end

function _sendAdvanceUseButton(moduleName, checkBotProtection)
	if not isTutorialActive() then
		return
	end

	if not checkBotProtection or g_game.checkBotProtection() then
		g_game.sendExtended(p_opCode, {
			action = "advanceUseButton",
			moduleName = moduleName
		})
	end
end

function _closeAllModules()
	for child in ivalues(g_gameRootPanel:recursiveGetChildren()) do
		if child:getClassName() == "UIMDIWindow" and child:isOpen() then
			child:close()
		end
	end

	modules.game_actionbar.hide()
end

function _toggleOakVisibility(visible)
	e_oakPanel:setVisible(visible)
	e_oakCloseButton:setVisible(false)
end

function _playSound(sound)
	if p_sound then
		p_sound:halt()
	end

	p_sound = g_sounds.asyncPlaySoundEffectEx("playtutorial/" .. sound, g_sounds.getInterfaceVolume())

	if p_sound then
		connect(p_sound, "onPlayEnd", function()
			if e_oakPanel then
				e_oakPanel:child("oak"):off()
			end
		end)
	end

	e_oakPanel:child("oak"):on()
end

function _setOakText(text, gradual)
	if gradual then
		_gradualText(text)

		return
	end

	e_oakText:setText(text)
end

function _setImage(image)
	if image:len() == 0 or table.contains(p_disabledImages, image) then
		e_tutorialImage:setVisible(false)
	else
		e_tutorialImage:setImageSource("images/tutorial/" .. image)
		e_tutorialImage:setVisible(true)
	end
end

function _setTopMenuEnabled(enabled)
	if enabled or not enabled and not p_disabledTopMenu then
		p_disabledTopMenu = true

		modules.game_topmenu.setEnabled(enabled, true)
	end
end

function _showTopMenuButton(moduleName)
	if p_topMenuButtons[moduleName] then
		modules.game_topmenu.showButton(p_topMenuButtons[moduleName])
		modules.game_topmenu.showButton("optionsButton")
		modules.game_topmenu.showButton("logoutButton")
	elseif moduleName == "game_pokedex" then
		modules.game_actionbar.show(true)
	end

	if moduleName == "game_minimap" then
		local minimapWindow = modules.game_minimap.getMinimapWindow()

		minimapWindow:open()
	end
end

function _onNpcWindowHide()
	_sendAdvanceUseButton("npctrade_close", true)
end

function _onNpcWindowTabChange(radio, widget)
	if p_referenceWidgetInfo.id and p_referenceWidgetInfo.id == widget:getId() then
		_sendAdvanceUseButton(p_referenceWidgetInfo.moduleName)
	end
end

function _onNpcWindowFinishQuickSell()
	_sendAdvanceUseButton("npctrade_quicksell")
end

function _onToggleFullMap(fullmap)
	if not fullmap then
		_sendAdvanceUseButton("minimap_fullmap", true)
	end
end

function _gradualText(text)
	if p_gradualText == "" then
		p_gradualText = text
	else
		p_gradualText = p_gradualText .. " " .. text

		return
	end

	if p_sound then
		p_sound:halt()
	end

	p_sound = g_sounds.prepareSoundEffect("npc/chat_loop")

	if p_sound then
		p_sound:setLooping(true)
		connect(p_sound, "onPlayEnd", function()
			g_sounds.playSoundEffectEx("npc/chat_final", g_sounds.getInterfaceVolume())
		end)
	end

	if p_sound then
		p_sound:setVolume(g_sounds.getInterfaceVolume())
		p_sound:play()
	end

	e_oakText:setText("")

	p_gradualTextEvent = e_guarderEvents:cycleEvent(function()
		local oldlen = #e_oakText:getText()

		e_oakText:setText(p_gradualText:sub(1, oldlen + p_gradualText:utf8charbytes(oldlen + 1)))
	end, modules.game_npcchat.getDialogSpeed(), true)

	p_gradualTextEvent:setCondition(function()
		if e_oakText:getText() ~= p_gradualText then
			return true
		else
			if p_sound then
				p_sound:stop()
			end

			_skipText()

			return false
		end
	end)

	if modules.game_npcchat.isInstantDialogEnabled() then
		_skipText()
	end
end

function _skipText()
	if not p_gradualTextEvent then
		return
	end

	e_guarderEvents:release(p_gradualTextEvent)
	e_oakText:setText(p_gradualText)

	if p_sound then
		p_sound:stop()
	end

	p_gradualTextEvent = nil
	p_gradualText = ""
end
