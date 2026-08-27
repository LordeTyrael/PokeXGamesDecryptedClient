-- chunkname: @/assets/modules/game_profile/pokelog.klua

Pokelog = {}

local p_pokemonInfoByName = {}
local s_showUnknowns = true
local s_showOnlyReward = false
local p_selectedRune, p_selectedElement, p_selectedSlot, p_currentCategoryId, p_currentPokemonMainElement, p_currentPokemonName
local p_killStepsById = {}
local p_activeRunesById = {}
local p_isPokelogEnabled

function Pokelog.init()
	s_showUnknowns = g_settings.getBoolean("pokelog-show-unknowns", s_showUnknowns)
	s_showOnlyReward = g_settings.getBoolean("pokelog-show-reward", s_showOnlyReward)
	e_runeSelectWindow = e_styler:createWidget("RuneSelectWindow", g_gameRootPanel)
	p_runeListRadioGroup = UIRadioGroup.create()

	e_guarder:connect(p_runeListRadioGroup, "onSelectionChange", Pokelog.onRuneChange)

	p_elementListRadioGroup = UIRadioGroup.create()

	e_guarder:connect(p_elementListRadioGroup, "onSelectionChange", Pokelog.onRuneElementChange)
	e_guarder:connect(g_game, "onGameStart", Pokelog.online)

	e_trackerWindow = e_styler:createWidget("PokelogTrackerWindow")

	e_trackerWindow:setup(g_gameRootPanel:getChildById("gameRightPanel"))
	e_guarder:acquireMany(e_runeSelectWindow, e_trackerWindow)
end

function Pokelog.terminate()
	g_settings.set("pokelog-show-unknowns", s_showUnknowns)
	g_settings.set("pokelog-show-reward", s_showOnlyReward)
end

function Pokelog.online()
	if e_trackerWindow:isOpen() then
		Pokelog.onOpenTracker()
	end
end

function Pokelog.requestCategories(focused)
	if e_categoriesPanel:isVisible() or focused then
		Pokelog.toggleLoading(true)
	end

	if focused then
		if p_currentCategoryId then
			Pokelog.requestPokelogInfo(p_currentCategoryId)
		end

		if p_currentPokemonName then
			Pokelog.requestPokemonInfo(p_currentPokemonName)
		end
	end

	g_game.sendExtended(Opcode, "request-categories")
end

function Pokelog.requestPokelogInfo(category)
	if not p_isPokelogEnabled then
		Pokelog.displayDisabledMessage()

		return
	end

	Pokelog.toggleLoading(true)
	g_game.sendExtended(Opcode, "request-category-info", tostring(category))
end

function Pokelog.setupMainPanel(params)
	p_isPokelogEnabled = params.enabledInThisServer

	local categories = params.categories
	local completedByElement = params.completedByElement or {}
	local elementsWithRewardAvailable = params.elementsWithRewardAvailable

	p_selectedRune = nil
	p_selectedElement = nil

	Pokelog.updatePokelogPoints(params.pokelogPoints or 0)

	for _, category in ipairs(categories) do
		local categoryId = category.id
		local widget = e_categoriesPanel:child(categoryId)

		if not widget then
			widget = e_styler:createWidget("PokelogCategoryWidget", e_categoriesPanel, categoryId)

			widget:child("name"):setText(category.name:ucwords())
			gameutil.updateMoveElement(widget:child("elementIcon"), categoryId)
			widget:child("bg"):setImageColor(BackgroundColorByElement[categoryId])

			widget.categoryId = categoryId
		end

		local completedAmount = completedByElement[categoryId] or 0
		local completedWidget = widget:child("completedAmount")

		completedWidget:setText(string.format(completedWidget.baseText, completedAmount, category.totalAmount))
		widget:child("rewardAvailableIcon"):setVisible(elementsWithRewardAvailable[categoryId])
	end

	local activeRunes = params.playerActiveRunes or {}

	p_activeRunesById = {}

	for _, rune in pairs(activeRunes) do
		p_activeRunesById[rune.name] = rune
	end

	local maxSlots = params.maxRuneSlots
	local unlockedSlots = params.playerRuneSlots or {
		[1] = true
	}
	local runeSlotPrices = params.runePrices

	for i = 1, maxSlots do
		local widget = e_runesPanel:child("runeSlot" .. i)

		if not widget then
			widget = e_styler:createWidget("RuneWidget", e_runesPanel, "runeSlot" .. i)
			widget.slotId = i
		end

		local isSlotUnlocked = unlockedSlots[i]

		widget:setChecked(isSlotUnlocked)

		if isSlotUnlocked then
			local playerRune = activeRunes[i]
			local circle = widget:child("circle")

			circle:setChanged(playerRune)

			if playerRune then
				circle:setImageColor(BackgroundColorByElement[playerRune.elementId])
				circle:child("runeImage"):setImageSource("images/" .. playerRune.imageSource)
				circle:setTooltip(tr("Change %s rune or element", playerRune.runeName))
				gameutil.updateMoveElement(circle:child("elementIcon"), playerRune.elementId)

				widget.runeId = playerRune.name
				widget.elementId = playerRune.elementId
			else
				circle:setImageColor("pallet-gray-idle")
				circle:setTooltip(tr("Add"))

				widget.runeId = nil
				widget.elementId = nil
			end
		else
			widget.price = runeSlotPrices[i]

			widget:child("buyRuneSlot"):setTooltip(tr("Buy new rune slot"))
		end
	end

	Pokelog.setupRunesPanel(params.runeElements, params.runes, params.playerAcquiredRunes, params.completionsToUnlockElements)
	Pokelog.toggleLoading(false)

	e_claimAllButton.rewardAvailable = params.claimAllAvailable

	e_claimAllButton:setVisible(params.claimAllAvailable and e_categoriesPanel:isVisible())
end

function Pokelog.setupRunesPanel(elements, runes, acquiredRunes, completionsToUnlockElements)
	for _, element in ipairs(elements) do
		local elementId = element.elementId
		local elementRuneWidget = e_elementChangeList:child(elementId)

		if not elementRuneWidget then
			elementRuneWidget = e_styler:createWidget("ElementChangeWidget", e_elementChangeList, elementId)

			elementRuneWidget:setTooltip(element.name:ucwords())
			gameutil.updateMoveElement(elementRuneWidget:child("elementIcon"), elementId)

			elementRuneWidget.elementId = elementId

			p_elementListRadioGroup:addWidget(elementRuneWidget)
		end

		local unlocked = element.unlocked

		elementRuneWidget:setChanged(unlocked)

		elementRuneWidget.unlocked = unlocked
	end

	e_elementChangeList:sort(SortOrder.Ascending, function(a, b)
		if a.unlocked and b.unlocked or not a.unlocked and not b.unlocked then
			return a.elementId < b.elementId
		end

		return a.unlocked and not b.unlocked
	end)

	for _, rune in ipairs(runes) do
		local runeId = rune.id
		local runeName = rune.name
		local changeRuneWidget = e_runeChangeList:child(runeId)

		if not changeRuneWidget then
			changeRuneWidget = e_styler:createWidget("PokelogRuneWidget", e_runeChangeList, runeId)

			changeRuneWidget:child("runeImage"):setImageSource("images/" .. rune.image)
			changeRuneWidget:child("runeName"):setText(runeName)
			changeRuneWidget:child("cost"):setText(rune.cost)

			changeRuneWidget.runeId = runeId
			changeRuneWidget.name = runeName
			changeRuneWidget.description = rune.description

			p_runeListRadioGroup:addWidget(changeRuneWidget)
		end

		local acquired = acquiredRunes[runeId]

		changeRuneWidget:setCustomState("acquired", acquired)

		local runeActive = p_activeRunesById[runeId]

		changeRuneWidget:setCustomState("activated", runeActive)

		local tooltip = runeActive and string.format("%s (%s)", runeName, tr("Active")) or runeName

		tooltip = string.format("%s\n%s", tooltip, rune.description)

		changeRuneWidget:setTooltip(tooltip)
	end

	e_runeChangeList:sort(SortOrder.Ascending, function(a, b)
		if a:hasCustomState("acquired") and b:hasCustomState("acquired") then
			return a.runeId < b.runeId
		end

		return a:hasCustomState("acquired") and not b:hasCustomState("acquired")
	end)
	e_elementsChangeInfo:setTooltip(tr("You need to complete %s Pokémon entries of the respective element to unlock it.", completionsToUnlockElements))
end

function Pokelog.setCategoryPokemonInfo(params)
	p_pokemonInfoByName = {}
	p_killStepsById = params.killSteps
	p_currentCategoryId = params.categoryId

	local info = params.info
	local pokemonList = {}

	for _, pokemon in ipairs(info) do
		local pokemonName = pokemon.pokemonName

		p_pokemonInfoByName[pokemonName] = pokemon

		table.insert(pokemonList, pokemonName)

		if pokemon.kills then
			p_pokemonInfoByName[pokemonName].playerInfo = {
				kills = pokemon.kills,
				amountReady = pokemon.amountReady
			}
		end
	end

	Pokelog.createPokemonPanel(pokemonList)
	Pokelog.toggleUnknowns(e_toggleUnknowns, s_showUnknowns)
	Pokelog.toggleOnlyRewardReady(e_toggleReward, s_showOnlyReward)
	Pokelog.updateList()
	Pokelog.toPokemonListPanel()
	Pokelog.toggleLoading(false)
end

function Pokelog.createPokemonPanel(pokemonList)
	e_pokemonList:destroyChildren()

	for _, pokemonName in ipairs(pokemonList) do
		local widget = e_styler:createWidget("PokelogPokemonWidgetPlaceholder", e_pokemonList, pokemonName)

		widget.pokemonName = pokemonName

		local pokemonConfig = p_pokemonInfoByName[pokemonName]

		widget.pokedexId = pokemonConfig.pokedexId
		widget.shinyId = pokemonConfig.shinyId
		widget.killStepsId = pokemonConfig.killStepsId
	end

	e_pokemonList:sort(SortOrder.Ascending, function(a, b)
		local aSortPriority = PokelogSortPriorityException[a.pokemonName]
		local bSortPriority = PokelogSortPriorityException[b.pokemonName]

		if aSortPriority and bSortPriority then
			return aSortPriority < bSortPriority
		end

		if a.pokedexId == b.pokedexId then
			return a.shinyId < b.shinyId
		end

		return a.pokedexId < b.pokedexId
	end)
end

function Pokelog.setWidgetInfo(widget, pokemon)
	if not widget.firstDrawDone then
		return
	end

	widget:child("rewardParticle"):setVisible(false)

	widget.name = ""

	widget:setVisible(pokemon)

	if not pokemon then
		return
	end

	local pokemonName = pokemon.pokemonName
	local pokedexId = pokemon.pokedexId
	local shinyId = pokemon.shinyId
	local killStepsId = pokemon.killStepsId
	local killSteps = killStepsId and p_killStepsById[killStepsId] or pokemon.killSteps
	local playerInfo = pokemon.playerInfo

	widget:setEnabled(playerInfo)
	widget:setOn(playerInfo)

	local image = widget:child("pokeImage")

	image:setImageSource(gameutil.getPokeImage(pokedexId, shinyId))
	image:setOn(playerInfo)

	local nameWidget = widget:child("pokeName")

	nameWidget:setText(playerInfo and pokemonName:ucnonspaces() or "???")

	if playerInfo then
		widget.name = pokemonName

		widget:child("rewardParticle"):setVisible(playerInfo.amountReady > 0)

		local kills = playerInfo.kills
		local stepsPanel = widget:child("stepsPanel")
		local beforeKillsNeeded = 0

		for i, killsNeeded in ipairs(killSteps) do
			local percent = Pokelog.getProgressPercent(kills, killsNeeded, beforeKillsNeeded)
			local progressBar = stepsPanel:child("stepPanel" .. i):child("progressBar")

			progressBar:setPercent(percent)
			progressBar:child("overlay"):setChanged(percent == 100)

			beforeKillsNeeded = math.min(kills, killsNeeded)
		end
	end
end

function Pokelog:onFirstDraw()
	self:mergeStyle(e_styler:getStyle("PokelogPokemonWidget"))
	self:setLayoutUpdatesEnabled(false)

	local dummyRow = e_styler:createWidget("PokelogPokemonWidget")

	dummyRow:getLayout():disableUpdates()

	for child in ivalues(dummyRow:getChildren()) do
		child:setParent(self, true)
	end

	dummyRow:destroy()
	self:setLayoutUpdatesEnabled(true)

	self.firstDrawDone = true

	local pokemonName = self.pokemonName
	local pokemon = p_pokemonInfoByName[pokemonName]

	Pokelog.setWidgetInfo(self, pokemon)
	self:getLayout():update()
end

function Pokelog.requestPokemonInfo(name)
	Pokelog.toggleLoading(true)
	g_game.sendExtended(Opcode, "request-pokemon-info", name)
end

function Pokelog:sendBuyRune()
	if not p_isPokelogEnabled then
		Pokelog.displayDisabledMessage()

		return
	end

	local function yesFunc()
		g_game.sendExtended(Opcode, "buy-rune", self.runeId)
	end

	if not self.purchased then
		local msgBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to buy %s?\n\nBonus: %s", self.name, self.description), yesFunc)

		msgBox:setDestroyOnLoseFocus(true)
	else
		displayFadeMessage(tr("You already have this rune."), g_mouse.getCursorPosition())
	end
end

function Pokelog:sendResetRune()
	if not p_isPokelogEnabled then
		Pokelog.displayDisabledMessage()

		return
	end

	g_game.sendExtended(Opcode, "reset-rune", self.runeId)
end

function Pokelog:changeRune()
	if not p_isPokelogEnabled then
		Pokelog.displayDisabledMessage()

		return
	end

	if not self:isChecked() then
		local function yesFunc()
			g_game.sendExtended(Opcode, "buy-rune-slot", tostring(self.slotId))
		end

		local price = self.price
		local money = price.money and price.money / 100
		local diamonds = price.diamond
		local message

		if money then
			message = tr("Are you sure you want to buy a new rune slot? This will cost %s (%s dollars).", gameutil.formatThousands(money), tr(money))
		elseif diamonds then
			message = tr("Are you sure you want to buy a new rune slot? This will cost %s diamonds.", diamonds)
		end

		UIMessageBox.displayYesNoBox("MessageBox", "xf128", message, yesFunc)

		return
	end

	p_selectedSlot = self

	Pokelog.showRuneChangeWindow(self.runeId)
end

function Pokelog.showRuneChangeWindow(activeRuneId)
	for _, child in ipairs(e_runeChangeList:getChildren()) do
		if activeRuneId and child.runeId == activeRuneId then
			child:setCustomState("activated", false)
		elseif p_activeRunesById[child.runeId] then
			child:setCustomState("activated", true)
		end
	end

	p_runeListRadioGroup:selectWidget()
	p_elementListRadioGroup:selectWidget()

	p_selectedElement = nil
	p_selectedRune = nil

	e_runeSelectWindow:raiseActivate()
end

function Pokelog.hideRuneChange()
	e_runeSelectWindow:hide()
end

function Pokelog.toggleLoading(loading)
	e_loadingImage:setVisible(loading)
	e_mainPanel:setVisible(not loading)
end

function Pokelog.toPokemonListPanel(backFromPokemon)
	if backFromPokemon then
		p_currentPokemonName = nil

		Pokelog.requestPokelogInfo(p_currentCategoryId or p_currentPokemonMainElement)
	else
		e_pokemonListScroll:reset()
	end

	e_infoPanel:setVisible(false)
	e_categoriesPanel:setVisible(false)
	e_pokemonListPanel:setVisible(true)
	e_claimAllButton:setVisible(false)
end

function Pokelog.toCategoriesPanel()
	p_currentCategoryId = nil
	p_currentPokemonName = nil

	e_pokemonListPanel:setVisible(false)
	e_categoriesPanel:setVisible(true)
	e_infoPanel:setVisible(false)
	e_claimAllButton:setVisible(e_claimAllButton.rewardAvailable)
end

function Pokelog.toPokemonPanel()
	e_pokemonListPanel:setVisible(false)
	e_categoriesPanel:setVisible(false)
	e_claimAllButton:setVisible(false)
	e_infoPanel:setVisible(true)
end

function Pokelog:onRuneChange(focusedChild, unfocusedChild)
	if unfocusedChild then
		unfocusedChild:uncheck()
	end

	if not focusedChild then
		return
	end

	if not focusedChild:hasCustomState("acquired") then
		Pokelog.sendBuyRune(focusedChild)
		p_runeListRadioGroup:selectWidget()

		return
	end

	if focusedChild:hasCustomState("activated") then
		displayFadeMessage(tr("This rune is already active."), g_mouse.getCursorPosition())
		p_runeListRadioGroup:selectWidget()

		return
	end

	p_selectedRune = focusedChild.runeId

	focusedChild:check()
end

function Pokelog:onRuneElementChange(focusedChild, unfocusedChild)
	if not focusedChild then
		return
	end

	if not focusedChild:isChanged() then
		focusedChild:uncheck()

		return
	end

	p_selectedElement = focusedChild.elementId
end

function Pokelog.sendChangeRune()
	if not p_selectedElement and not p_selectedRune then
		UIMessageBox.displayOkBox("MessageBox", "xf129", tr("You must select the rune or element to change."))

		return
	end

	local currentElementId = p_selectedSlot.elementId
	local currentRuneId = p_selectedSlot.runeId

	if not currentRuneId and (not p_selectedElement or not p_selectedRune) then
		UIMessageBox.displayOkBox("MessageBox", "xf129", tr("You must select the rune and element to change."))

		return
	end

	if p_selectedElement and currentElementId == p_selectedElement and p_selectedRune and currentRuneId == p_selectedRune or p_selectedElement and not p_selectedRune and currentElementId == p_selectedElement or p_selectedRune and not p_selectedElement and currentRuneId == p_selectedRune then
		UIMessageBox.displayOkBox("MessageBox", "xf129", tr("You must select a different rune or element to change."))

		return
	end

	g_game.sendExtended(Opcode, "change-rune", p_selectedRune or currentRuneId, p_selectedElement or currentElementId, p_selectedSlot.slotId)
	Pokelog.hideRuneChange()
end

function Pokelog.onPokemonInfo(params)
	Pokelog.toPokemonPanel()

	p_currentPokemonMainElement = params.firstElement

	e_infoPanel:child("pokeImage"):setImageSource(gameutil.getPokeImage(params.pokedexId, params.shinyId))

	local collected = params.rewardCollected
	local ready = params.ready
	local total = collected + ready
	local pokemonName = params.pokemonName

	p_currentPokemonName = pokemonName
	e_infoPanel.collected = collected
	e_infoPanel.total = total

	e_infoPanel:child("pokemonName"):setText(pokemonName:ucnonspaces())
	e_infoPanel:child("pokedexNumber"):setText(string.format("#%03d", params.pokedexId))
	e_infoPanel:child("tracker"):setChecked(params.tracked)

	local descriptionWidget = e_infoPanel:child("descriptionPanel"):child("description")

	descriptionWidget:setText(string.format(descriptionWidget.baseText, params.level, params.description))

	local killSteps = params.killSteps
	local rewardSteps = params.rewards
	local expByStep = params.expByStep
	local playerKills = params.kills
	local beforeKills = 0

	for i, killsNeeded in ipairs(killSteps) do
		Pokelog.addKillStep(playerKills, killsNeeded, i, beforeKills, collected, ready, rewardSteps[i], expByStep[i])

		beforeKills = math.min(playerKills, killsNeeded)
	end

	local defeatedOverlay = e_infoPanel:child("defeatedOverlay")
	local defeatedAmount = e_infoPanel:child("defeatedAmount")

	defeatedAmount:setText(tr(playerKills))
	defeatedOverlay:setWidth(defeatedAmount:getWidth() + defeatedOverlay:getMinimumWidth())
	gameutil.updateMoveElement(e_firstElement, params.firstElement)
	gameutil.updateMoveElement(e_secondElement, params.secondElement)

	local pokemonInfo = p_pokemonInfoByName[pokemonName]

	if pokemonInfo then
		pokemonInfo.playerInfo = {
			kills = playerKills,
			amountReady = ready
		}
	end

	local categoryPanelWidget = e_pokemonList:child(pokemonName)

	if categoryPanelWidget and pokemonInfo then
		Pokelog.setWidgetInfo(categoryPanelWidget, p_pokemonInfoByName[pokemonName])
	end

	if not params.update then
		Pokelog.toggleLoading(false)
	end
end

function Pokelog.addKillStep(playerKills, killsNeeded, i, beforeKillsNeeded, collected, ready, rewards, stepExp)
	local panel = e_progressPanel:child("rewardPanel" .. i)
	local kills = math.min(playerKills, killsNeeded)
	local percent = Pokelog.getProgressPercent(kills, killsNeeded, beforeKillsNeeded)
	local progressBarPanel = panel:child("progressBarPanel")
	local progressBar = progressBarPanel:child("progressBar")

	progressBar:setPercent(percent)

	local amountLabel = progressBarPanel:child("amountLabel")

	amountLabel:setText(killsNeeded)
	amountLabel:setTooltip(string.format("%d/%d", kills, killsNeeded))
	amountLabel:setOpacity(math.max(percent / 100, 0.25))
	amountLabel:setFontStyle(percent == 100 and "rounded" or "normal")
	progressBar:child("overlay"):setChanged(percent == 100)

	local rewardAvailable = collected < i and ready > 0 and i <= collected + ready

	panel:setChanged(rewardAvailable)

	local rewardPanel = panel:child("rewardPanel")

	rewardPanel:destroyChildren()

	if rewards.items then
		for item in values(rewards.items) do
			local itemImage = e_styler:createWidget("ItemWidget", rewardPanel)

			itemImage:setItemId(item.itemId)

			local amount = item.amount

			itemImage:setTooltip(string.format("%sx %s", amount, item.nameOnInterface))

			local realItem = itemImage:getItem()

			if realItem:isStackable() and amount > 1 then
				itemImage:setItemCount(amount)
			elseif amount > 1 then
				itemImage:setOwnCount(amount)
			end
		end
	end

	local pokelogPoints = rewards.pokelogPoints

	if pokelogPoints then
		local itemImage = e_styler:createWidget("ItemWidget", rewardPanel)

		itemImage:setImageSource("/assets/images_ui/game/pokelog_point")

		if pokelogPoints > 1 then
			itemImage:setTooltip(string.format("%s %s", pokelogPoints, tr("Pokélog Points")))
			itemImage:setText(rewards.pokelogPoints)
		else
			itemImage:setTooltip(string.format("%s %s", pokelogPoints, tr("Pokélog Point")))
		end
	end

	if rewards.exp then
		local itemImage = e_styler:createWidget("ItemWidget", rewardPanel)

		itemImage:setImageSource("/assets/images_ui/game/exp.png")

		local tooltip = tr(rewards.exp) .. " XP"

		if stepExp then
			tooltip = tooltip .. "\n\n" .. tr("Experience by region:")

			for expName, amount in pairs(stepExp) do
				if amount > 0 then
					local regionName = RegionNameByExpName[expName]

					tooltip = string.format("%s\n%s: %s XP", tooltip, regionName, tr(amount))
				end
			end
		end

		itemImage:setTooltip(tooltip)
	end
end

function Pokelog.getProgressPercent(playerKills, killsNeeded, beforeKillsNeeded)
	local killsInStep = playerKills - beforeKillsNeeded
	local neededInStep = killsNeeded - beforeKillsNeeded
	local percent = math.min(killsInStep, neededInStep) / neededInStep * 100

	return percent
end

function Pokelog.onCollectReward()
	if not p_currentPokemonName then
		return
	end

	g_game.sendExtended(Opcode, "pokelog-collect", p_currentPokemonName)
end

function Pokelog.claimAll()
	g_game.sendExtended(Opcode, "pokelog-collect-all")
end

function Pokelog.updateList()
	local searchText = e_searchPokelog:getText():lower()
	local pokemonToShow = {}

	for pokemonName in pairs(p_pokemonInfoByName) do
		local playerInfo = p_pokemonInfoByName[pokemonName] and p_pokemonInfoByName[pokemonName].playerInfo

		if Pokelog.checkFilters(pokemonName, searchText, playerInfo) then
			table.insert(pokemonToShow, pokemonName)
		end
	end

	Pokelog.createPokemonPanel(pokemonToShow)
end

function Pokelog.checkFilters(pokemonName, searchText, playerInfo)
	local searchCondition = string.find(pokemonName, searchText, 1, true)

	if searchText ~= "" and not playerInfo then
		return false
	end

	local show = true

	if playerInfo and playerInfo.amountReady <= 0 and s_showOnlyReward then
		show = false
	end

	if not playerInfo and (s_showOnlyReward or not s_showUnknowns) then
		show = false
	end

	return searchCondition and show
end

function Pokelog:toggleUnknowns(showUnknowns)
	if showUnknowns == nil then
		showUnknowns = not self:isOn()
		s_showUnknowns = showUnknowns
	end

	self:setOn(showUnknowns)
	Pokelog.updateList()
end

function Pokelog:toggleOnlyRewardReady(showReward)
	if showReward == nil then
		showReward = not self:isOn()
		s_showOnlyReward = showReward
	end

	self:setOn(showReward)
	Pokelog.updateList()
end

function Pokelog:addTracker()
	if self:isChecked() then
		g_game.sendExtended(Opcode, "tracker-remove", p_currentPokemonName)
	else
		g_game.sendExtended(Opcode, "tracker-add", p_currentPokemonName)
		e_trackerWindow:open()
	end
end

function Pokelog:removeFromTracker()
	local pokemonName = self:getParent().pokemonName

	g_game.sendExtended(Opcode, "tracker-remove", pokemonName)
end

function Pokelog.addPokemonListToTracker(params)
	if params.reset then
		e_trackerPanel:destroyChildren()
	end

	local infos = params.trackerConfig

	for _, pokemon in ipairs(infos) do
		local pokemonName = pokemon.pokemonName
		local oldWidget = e_trackerPanel:child(pokemonName)

		if oldWidget and oldWidget.suggestion then
			oldWidget:destroy()
		end

		local removePokemonName = pokemon.removedPokemon

		if removePokemonName then
			Pokelog.removePokemonFromTracker(removePokemonName)
		end

		local widget = e_styler:createWidget("TrackerPanel", e_trackerPanel, pokemonName)

		widget:child("pokemonName"):setText(pokemonName:ucnonspaces())
		widget:child("pokemonImage"):setImageSource(gameutil.getPokeImage(pokemon.pokedexId, pokemon.shinyId))

		local suggestion = pokemon.suggestion

		widget.suggestion = suggestion

		widget:setOn(suggestion)

		if not suggestion then
			local kills = pokemon.kills
			local objectiveKills
			local hasHigherSteps = false

			for _, killsNeeded in pairs(pokemon.killSteps) do
				objectiveKills = killsNeeded

				if kills < killsNeeded then
					hasHigherSteps = true

					break
				end
			end

			widget:child("killsLabel"):setText(string.format("%s/%s", kills, objectiveKills))
			widget:child("killsLabel"):setChanged(not hasHigherSteps)

			widget.killSteps = pokemon.killSteps

			if e_infoPanel:isVisible() and pokemon.pokemonName == p_currentPokemonName then
				e_infoPanel:child("tracker"):setChecked(true)
			end
		end

		widget.pokedexId = pokemon.pokedexId
		widget.shinyId = pokemon.shinyId
		widget.pokemonName = pokemonName
		widget.timeAdded = pokemon.timeAdded
	end

	Pokelog.sortTrackerPanel()
end

function Pokelog.removePokemonFromTracker(pokemonName)
	local widget = e_trackerPanel:child(pokemonName)

	if not widget then
		return
	end

	widget:destroy()

	if e_infoPanel:isVisible() and pokemonName == p_currentPokemonName then
		e_infoPanel:child("tracker"):setChecked(false)
	end
end

function Pokelog.updateTracker(info)
	local pokemonName = info.pokemonName
	local kills = info.kills
	local widget = e_trackerPanel:child(pokemonName)

	if not widget then
		return
	end

	if widget.suggestion then
		return
	end

	local objectiveKills
	local haveHigherSteps = false

	for _, killsNeeded in pairs(widget.killSteps) do
		objectiveKills = killsNeeded

		if kills < killsNeeded then
			haveHigherSteps = true

			break
		end
	end

	widget:child("killsLabel"):setText(string.format("%s/%s", kills, objectiveKills))
	widget:child("killsLabel"):setChanged(not haveHigherSteps)
end

function Pokelog.addSuggestion(pokemonName)
	g_game.sendExtended(Opcode, "tracker-add", pokemonName)
end

function Pokelog.sortTrackerPanel()
	e_trackerPanel:sort(SortOrder.Ascending, function(a, b)
		if a.suggestion ~= b.suggestion then
			return not a.suggestion
		end

		if a.timeAdded == b.timeAdded then
			return a.pokedexId < b.pokedexId
		end

		return a.timeAdded < b.timeAdded
	end)
end

function Pokelog.showTracker()
	if e_trackerWindow:isOpen() then
		e_trackerWindow:close()
	else
		e_trackerWindow:open()
	end
end

function Pokelog.onCloseTracker()
	g_game.sendExtended(Opcode, "tracker-close")
end

function Pokelog.onOpenTracker()
	g_game.sendExtended(Opcode, "tracker-open")
end

function Pokelog.offline()
	e_trackerPanel:destroyChildren()
	e_trackerWindow:saveSettings()
	Pokelog.hideRuneChange()

	p_currentCategoryId = nil
	p_currentPokemonMainElement = nil
	p_currentPokemonName = nil

	Pokelog.toCategoriesPanel()
end

function Pokelog.onOpenProfile()
	if e_categoriesPanel:isVisible() then
		Pokelog.requestCategories()
	elseif e_infoPanel:isVisible() and p_currentPokemonName then
		Pokelog.requestPokemonInfo(p_currentPokemonName)
	elseif e_pokemonListPanel:isVisible() and p_currentCategoryId then
		Pokelog.requestPokelogInfo(p_currentCategoryId)
	end
end

function Pokelog.openPokelog(uid, name)
	g_game.sendExtended(Opcode, "open-pokemon", tostring(uid), name)
end

function Pokelog.openInterface()
	requestProfile()
	e_profilePublicWindow:raiseActivate()
	e_tabBar:selectTab(e_pokelogTabBar)

	if e_pokelogTabBar:isFocused() then
		Pokelog.requestCategories()
	end
end

function Pokelog.updatePokelogPoints(points)
	e_pokelogPoints:setText(points)

	local negative = points < 0

	e_pokelogPoints:setChanged(negative)
	e_pokelogPointNegativeIcon:setVisible(negative)
end

function Pokelog.addPokelogNotification(params)
	local notificationId = params.type .. params.pokemonName .. params.step
	local description = string.format(params.description, params.pokemonName:ucnonspaces(), params.step)
	local widget = modules.game_notification.addNotificationId(notificationId, params.title, description, params.icon, params.duration, function()
		Pokelog.openPokelog(nil, params.pokemonName)
	end)

	widget.params = params
end

function Pokelog.displayDisabledMessage()
	UIMessageBox.displayOkBox("MessageBox", "xf071", tr("Pokélog is not enabled in this server."))
end
