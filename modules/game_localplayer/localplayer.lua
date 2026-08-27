-- chunkname: @/assets/modules/game_localplayer/localplayer.klua

local p_opcode = AdditionalExtendedIds.LocalPlayer

e_watching = false
e_searchContainerItems = nil
e_searchContainerResultItems = nil

function init()
	e_styler = g_styler:fork("watch"):import("searchcontainer")
	e_watchWindow = e_styler:createWidget("WatchWindow")

	e_watchWindow:setId("watchWindow")
	e_watchWindow:setup(g_gameRootPanel:child("gameRightPanel"))
	e_watchWindow:close(true)
	e_watchWindow:rchild("close"):disable()

	e_searchContainerWindow = e_styler:createWidget("SearchContainerWindow", g_gameRootPanel)
	e_searchItemsPanel = e_searchContainerWindow:rchild("searchItemsPanel")

	e_searchItemsPanel:bindKeyPress("Up", function()
		e_searchItemsPanel:focusPreviousChild(FocusReason.Keyboard)
	end)
	e_searchItemsPanel:bindKeyPress("Down", function()
		e_searchItemsPanel:focusNextChild(FocusReason.Keyboard)
	end)
	e_searchItemsPanel:bindKeyPress("Right", function()
		e_searchResultPanel:recursiveFocus()
	end)

	e_searchItemsPanelScrollBar = e_searchContainerWindow:rchild("searchItemsPanelScrollBar")
	e_searchContainerSearchEdit = e_searchContainerWindow:rchild("searchEdit")
	e_searchLoadingPanel = e_searchContainerWindow:rchild("loadingPanel")
	e_searchUpdatesSoonLabel = e_searchContainerWindow:rchild("updatesSoon")
	e_searchResultPanel = e_searchContainerWindow:rchild("searchResultPanel")

	e_searchResultPanel:bindKeyPress("Up", function()
		e_searchResultPanel:focusPreviousChild(FocusReason.Keyboard)
	end)
	e_searchResultPanel:bindKeyPress("Down", function()
		e_searchResultPanel:focusNextChild(FocusReason.Keyboard)
	end)
	e_searchResultPanel:bindKeyPress("Left", function()
		e_searchItemsPanel:recursiveFocus()
	end)

	e_searchResultPanelScrollBar = e_searchContainerWindow:rchild("searchResultPanelScrollBar")
	e_searchResultLoadingPanel = e_searchContainerWindow:rchild("loadingResultPanel")
	e_searchResultSelectLabel = e_searchContainerWindow:rchild("selectResultLabel")
	e_searchContainerConfirm = e_searchContainerWindow:rchild("confirm")
	e_searchEventGuarder = guarder.new()
	e_energyRegenGuarder = guarder.new()
	e_searchResultEventGuarder = guarder.new()
	e_guarder = guarder.new(e_watchWindow, e_searchContainerWindow, e_searchEventGuarder, e_energyRegenGuarder, e_searchResultEventGuarder)

	g_game.handleExtended(p_opcode, onReceiveOpCode)
	e_guarder:connect(g_game, "onGameEnd", offline)
end

function terminate()
	e_guarder:destroy()
	g_game.unhandleExtended(p_opcode, onReceiveOpCode)
	stopWatching()
	modules.game_hints.removeHints("searchContainer")
end

function offline()
	e_watchWindow:saveSettings()
	stopWatching()
	cancelSearchContainer(true)
	e_energyRegenGuarder:releaseAll()
end

function onReceiveOpCode(params)
	local action = params.action

	if action == "effect" then
		local data = params.data

		AddEffect(data)
	elseif action == "watch-open" then
		startWatching(params.name)
	elseif action == "watch-close" then
		stopWatching()
	elseif action == "search-container-items" then
		showSearchContainerItems(params.items, params.first, params.last, params.selectedItemId)
	elseif action == "search-container-result" then
		showSearchContainerResult(params.items, params.first, params.last)
	elseif action == "search-container-canceled" then
		cancelSearchContainer(true)
	elseif action == "search-container-update-soon" then
		showSearchContainerUpdateSoon()
	elseif action == "search-container-highlight-result" then
		highlightSearchContainerResult(params.containerId, params.index)
	elseif action == "title" then
		emit(g_game, "onEnterCity", params.title, params.description, params.duration)
	elseif action == "world-time" then
		emit(g_game, "onReceiveWorldTime", params.currentWorldTime, params.nextUpdateInterval, params.worldTimeIncreasePerUpdate, params.worldTimeUpdateInterval)
	elseif action == "show-mobility" then
		modules.game_actionbar.showMobilityButton(true)
	elseif action == "image-overlay" then
		changeImageOverlay(params.image, params.opacity)
	elseif action == "energies" then
		startEnergiesRegen(params.energies)
		g_localPlayer:setEnergies(params.energies)
	end
end

function watchPrevious()
	g_game.sendExtended(p_opcode, "watch-prev")
end

function watchNext()
	g_game.sendExtended(p_opcode, "watch-next")
end

function startWatching(name)
	e_watchWindow:rchild("name"):setText(name)

	if e_watching then
		return
	end

	e_watching = true

	modules.game_hotkeys.bindTemporaryKeyDown("Left", watchPrevious)
	modules.game_hotkeys.bindTemporaryKeyDown("Right", watchNext)
	e_watchWindow:open()
	e_watchWindow:raise()
end

function stopWatching()
	if not e_watching then
		return
	end

	e_watching = false

	modules.game_hotkeys.unbindTemporaryKeyDown("Left", watchPrevious)
	modules.game_hotkeys.unbindTemporaryKeyDown("Right", watchNext)
	e_watchWindow:close(true)
end

function addItemToSearchPanel(panel, item)
	local searchRow = e_styler:createWidget("SearchRow", panel, string.format("item-%s", item.id))

	searchRow.searchItem = item

	local itemWidget = searchRow:rchild("item")

	itemWidget:setItemId(item.id)

	if item.count then
		itemWidget:setItemCount(item.count)
	end

	local nameWidget = searchRow:rchild("name")

	nameWidget:setText(item.name)

	searchRow.searchText = item.name:utf8lower()

	local uniqueWidget = searchRow:rchild("unique")

	uniqueWidget:setVisible(item.unique)

	if item.deviceId then
		local deviceWidget = searchRow:rchild("device")

		deviceWidget:setItemId(item.deviceId)
		deviceWidget:show()
	end

	return searchRow
end

function showSearchContainerItems(items, first, last, selectedItemId)
	if first then
		e_searchContainerItems = {}

		e_searchEventGuarder:releaseAll()
	end

	table.insertTable(e_searchContainerItems, items)

	if not last then
		return
	end

	table.sort(e_searchContainerItems, function(a, b)
		return a.name:utf8lower() < b.name:utf8lower()
	end)
	e_searchResultPanel:hide()
	e_searchResultPanel:destroyChildren()
	e_searchResultLoadingPanel:hide()
	e_searchResultSelectLabel:show()
	e_searchUpdatesSoonLabel:hide()
	e_searchContainerSearchEdit:clearText()
	e_searchItemsPanel:destroyChildren()
	e_searchItemsPanelScrollBar:reset()

	local promise = promises.new()

	e_searchEventGuarder:acquire(promise)
	promise:add(function()
		e_searchItemsPanel:hide()
		e_searchItemsPanelScrollBar:hide()
		e_searchLoadingPanel:show()
	end)

	local totalItems = #e_searchContainerItems
	local totalLoops = math.ceil(totalItems / MAX_SEARCH_ITEMS_PER_LOOP)
	local toFocusRow

	for loop = 1, totalLoops do
		promise:add(function()
			local start = (loop - 1) * MAX_SEARCH_ITEMS_PER_LOOP + 1
			local finish = math.min(totalItems, loop * MAX_SEARCH_ITEMS_PER_LOOP)

			for i = start, finish do
				local item = e_searchContainerItems[i]
				local row = addItemToSearchPanel(e_searchItemsPanel, item)

				if item.id == selectedItemId then
					toFocusRow = row
				end
			end

			return 200
		end)
	end

	promise:add(function()
		e_searchLoadingPanel:hide()
		e_searchItemsPanel:show()
		e_searchItemsPanelScrollBar:show()

		if toFocusRow then
			toFocusRow:focus()
			e_searchEventGuarder:addEvent(function()
				e_searchItemsPanel:ensureChildVisible(toFocusRow)
			end)
		end

		e_searchEventGuarder:remove(promise)
	end)
	promise:start()
	e_searchContainerWindow:raiseActivate()
	e_searchContainerSearchEdit:recursiveFocus()
end

function showSearchContainerResult(items, first, last)
	if first then
		e_searchContainerResultItems = {}

		e_searchResultEventGuarder:releaseAll()
	end

	table.insertTable(e_searchContainerResultItems, items)

	if not last then
		return
	end

	e_searchResultSelectLabel:hide()
	e_searchResultPanel:destroyChildren()

	local promise = promises.new()

	e_searchResultEventGuarder:acquire(promise)

	local totalItems = #e_searchContainerResultItems
	local totalLoops = math.ceil(totalItems / MAX_SEARCH_ITEMS_PER_LOOP)
	local loading = totalLoops > 1

	promise:add(function()
		e_searchResultPanel:hide()
		e_searchResultPanelScrollBar:reset()
		e_searchResultLoadingPanel:show()
		e_searchContainerConfirm:disable()
	end)

	for loop = 1, totalLoops do
		promise:add(function()
			local start = (loop - 1) * MAX_SEARCH_ITEMS_PER_LOOP + 1
			local finish = math.min(totalItems, loop * MAX_SEARCH_ITEMS_PER_LOOP)

			for i = start, finish do
				addItemToSearchPanel(e_searchResultPanel, e_searchContainerResultItems[i])
			end

			return 200
		end)
	end

	promise:add(function()
		e_searchResultLoadingPanel:hide()
		e_searchResultPanel:show()
		e_searchContainerConfirm:enable()
		e_searchResultEventGuarder:remove(promise)
	end)
	promise:start()
end

function showSearchContainerUpdateSoon()
	e_searchEventGuarder:releaseAll()
	e_searchResultEventGuarder:releaseAll()
	e_searchItemsPanel:hide()
	e_searchItemsPanelScrollBar:hide()
	e_searchResultSelectLabel:show()
	e_searchResultPanel:destroyChildren()
	e_searchResultPanel:hide()
	e_searchResultPanelScrollBar:reset()
	e_searchResultLoadingPanel:hide()
	e_searchContainerConfirm:disable()
	e_searchLoadingPanel:show()
	e_searchUpdatesSoonLabel:show()
end

function confirmSearchContainer()
	local focusedItem = e_searchItemsPanel:getFocusedChild()

	if not focusedItem then
		return
	end

	local focusedResult = e_searchResultPanel:getFocusedChild()

	if not focusedResult then
		return
	end

	g_game.sendExtended(p_opcode, "open-search-container-item", focusedItem.searchItem, focusedResult:getIndex())
	e_searchContainerWindow:hide()
end

function cancelSearchContainer(forced)
	e_searchContainerItems = nil
	e_searchContainerResultItems = nil

	e_searchEventGuarder:releaseAll()
	e_searchResultEventGuarder:releaseAll()
	e_searchContainerWindow:hide()
	modules.game_hints.removeHints("searchContainer")

	if not forced then
		g_game.sendExtended(p_opcode, "cancel-search-container")
	end
end

function highlightSearchContainerResult(containerId, index)
	local container = g_game.getContainer(containerId)

	if not container then
		return
	end

	local containerWindow = container.window

	if not containerWindow then
		return
	end

	local containerPanel = containerWindow:rchild("contentsPanel")

	if not containerPanel then
		return
	end

	local itemWidget = containerPanel:child(string.format("item%s", index - 1))

	if not itemWidget then
		UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", tr("The selected item is not currently visible in the container because it has more items than its capacity. Please remove some items to reveal the item you wish to find."))

		return
	end

	modules.game_hints.removeHints("searchContainer")
	containerPanel:ensureChildVisible(itemWidget)

	local arrowRotation, arrowPos

	if itemWidget:getX() < g_window.getWidth() / 2 then
		arrowRotation = 270
		arrowPos = {
			x = itemWidget:getX() + itemWidget:getWidth(),
			y = itemWidget:getY() - itemWidget:getHeight() / 2
		}
	else
		arrowRotation = 90
		arrowPos = {
			x = itemWidget:getX() - dpunittopixels("64sp"),
			y = itemWidget:getY() - itemWidget:getHeight() / 2
		}
	end

	local arrow = modules.game_hints.showArrow("searchContainer", nil, HIGHLIGHT_DURATION, arrowRotation, g_rootWidget, nil, true, arrowPos)
	local arrowGuarder = arrow:createOrGetGuarder()

	arrowGuarder:connect(itemWidget:getParent(), "onGeometryChange", function(widget, oldRect, newRect)
		local position

		if arrowRotation > 180 then
			position = {
				x = itemWidget:getX() + itemWidget:getWidth(),
				y = itemWidget:getY() - itemWidget:getHeight() / 2
			}
		else
			position = {
				x = itemWidget:getX() - dpunittopixels("64sp"),
				y = itemWidget:getY() - itemWidget:getHeight() / 2
			}
		end

		arrow:setPosition(position)
	end)
	modules.game_hints.animateWidget("searchContainer", itemWidget, "background-color", {
		"500ms -1 alternate",
		OTMLNode.fromTable({
			"pallet-a-4-light",
			"pallet-blue-hover"
		})
	}, "pallet-a-4-light", HIGHLIGHT_DURATION)
	modules.game_hints.animateWidget("searchContainer", itemWidget, "color", {
		"500ms -1 alternate",
		OTMLNode.fromTable({
			"white",
			"pallet-blue-hover"
		})
	}, "white", HIGHLIGHT_DURATION)
	e_searchResultEventGuarder:reconnect("containerUpdateSearchHighlight", container, "onChange", function()
		modules.game_hints.removeHints("searchContainer")
		e_searchResultEventGuarder:release("containerUpdateSearchHighlight")
	end)
	e_searchResultEventGuarder:reconnect("containerRemoveSearchHighlight", container, "onClose", function()
		modules.game_hints.removeHints("searchContainer")
		e_searchResultEventGuarder:release("containerRemoveSearchHighlight")
	end)
end

function searchContainerSimilarItems(item)
	g_game.sendExtended(p_opcode, "search-container-similar-item", item:getPosition())
end

function onSearchContainerTextChange(searchEdit, text)
	text = text:utf8lower()

	for child in ivalues(e_searchItemsPanel:getChildren()) do
		child:setVisible(child.searchText:find(text, nil, true))
	end
end

function onSearchItemsPanelFocusChange(panel, focused, oldFocused)
	if focused then
		e_searchResultEventGuarder:releaseAll()
		e_searchEventGuarder:rescheduleEvent("send-search-item", function()
			g_game.sendExtended(p_opcode, "search-container-item", focused.searchItem)
		end, 750)
		e_searchResultSelectLabel:hide()
		e_searchResultPanel:hide()
		e_searchResultPanel:destroyChildren()
		e_searchResultLoadingPanel:show()
	else
		e_searchEventGuarder:release("send-search-item")
	end
end

function onSearchResultPanelFocusChange(panel, focused, oldFocused)
	e_searchContainerConfirm:setEnabled(focused)
end

function onUseMobility()
	g_game.sendExtended(p_opcode, "use-mobility")
end

function changeImageOverlay(image, opacity)
	emit(g_game, "onGameImageOverlay", image, opacity)
end

function startEnergiesRegen(energies)
	e_energyRegenGuarder:releaseAll()

	if not energies then
		return
	end

	for identifier, energy in pairs(energies) do
		startEnergyRegen(identifier, energy)
	end
end

function startEnergyRegen(identifier, energy)
	local currentEnergy = energy.playerEnergy
	local maxEnergy = energy.maxEnergy
	local timeLeftRegen = energy.timeLeftRegen
	local regenTime = energy.regenTime

	if timeLeftRegen <= 0 or maxEnergy <= currentEnergy then
		return
	end

	energy.timeNextRegen = g_clock.millis() + timeLeftRegen * 1000

	local eventId = "energy-regen-" .. identifier

	local function func()
		local energies = g_localPlayer:getEnergies()
		local energyConfig = energies[identifier]

		if not energyConfig then
			return
		end

		energyConfig.playerEnergy = math.min(energyConfig.playerEnergy + 1, maxEnergy)
		energyConfig.timeLeftRegen = regenTime
		energyConfig.timeNextRegen = nil

		g_localPlayer:setEnergies(energies)

		if energyConfig.playerEnergy < maxEnergy then
			e_energyRegenGuarder:rescheduleEvent(eventId, func, regenTime * 1000)

			energyConfig.timeNextRegen = g_clock.millis() + regenTime * 1000
		end
	end

	e_energyRegenGuarder:rescheduleEvent(eventId, func, timeLeftRegen * 1000)
end
