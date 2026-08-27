-- chunkname: @/assets/modules/game_mtsilver/mtsilver.klua

local _onItemCount, _onReceiveOpCode, _show, _setPanelInfo, _updateHasPaid, _setShinyList, _animateTimeLeft, _formatTime
local p_opcode = AdditionalExtendedIds.MtSilver
local p_currentPlayerListIndex = 1
local p_currentListIndex = 1
local p_hasPaid = false
local p_shinyListByIndex = {}

function init()
	e_styler = g_styler:fork("mtsilver")
	e_mainWindow = e_styler:createWidget("MtSilverMainWindow", g_gameRootPanel)
	e_guarder = guarder.new(e_mainWindow)

	g_game.handleExtended(p_opcode, _onReceiveOpCode)
	e_guarder:connect(g_game, "onItemCount", _onItemCount)
	e_guarder:connect(g_game, "onGameEnd", offline)
	e_guarder:connect(LocalPlayer, "onPositionChange", onEscape)
end

function terminate()
	e_guarder:destroy()
	g_game.unhandleExtended(p_opcode, _onReceiveOpCode)
end

function offline()
	onEscape()
end

function onEscape()
	e_mainWindow:hide()

	p_shinyListByIndex = {}
	p_currentListIndex = 1

	e_guarder:release("paid-transition")
	e_guarder:release("time-left-timer")
end

function _onItemCount(itemId, count)
	local widget = e_itemsPanel:rchild("required-item-" .. itemId)

	if not widget then
		return
	end

	local requiredAmount = widget:child("item"):getItemCount()

	widget:child("hasItem"):setChanged(requiredAmount <= count)
end

function _onReceiveOpCode(params)
	if params.action == "show" then
		_show(params)
	elseif params.action == "paid" then
		_updateHasPaid(true, params.timeLeft)
	end
end

function _show(params)
	e_itemsPanel:destroyChildren()
	e_pokemonPanel:destroyChildren()

	local difficulties = params.difficulties

	_setPanelInfo(e_serenePanel, difficulties.easy)
	_setPanelInfo(e_fiercePanel, difficulties.hard)

	local npcConfig = params.npc

	e_npcPanel:child("npcName"):setText(npcConfig.npcName)
	e_npcPanel:child("tooltip"):setTooltip(npcConfig.faqTooltip)
	e_npcPanel:child("npcMessage"):setText(npcConfig.message)
	_updateHasPaid(false)

	local index = params.listIndex
	local hasPaid = params.paidWeekly

	p_hasPaid = hasPaid
	p_shinyListByIndex = params.shinyList
	p_currentPlayerListIndex = index

	_setShinyList(index)

	local timeLeft = params.timeLeft

	e_itemsPanel:setVisible(not hasPaid)

	local changeMessage = hasPaid and npcConfig.changeMessage or npcConfig.requireMessage

	e_changeDescriptionLabel:setChanged(hasPaid)
	e_changeDescriptionLabel:setText(changeMessage)

	e_changeDescriptionLabel.changedText = npcConfig.changeMessage
	e_changeDescriptionLabel.baseText = npcConfig.requireMessage

	local itemsButton = e_npcPanel:child("itemsButton")

	itemsButton:setVisible(not hasPaid)

	local playerItems = g_game.getItemsCount()

	for _, item in ipairs(params.itemsRequired) do
		local itemId = item.itemId
		local widget = e_styler:createWidget("ItemWidget", e_itemsPanel, "required-item-" .. itemId)
		local amount = item.amount
		local itemWidget = widget:child("item")

		itemWidget:setItemId(itemId)
		itemWidget:setItemCount(amount)
		widget:setTooltip(gameutil.formatItemName(item.itemName))

		local itemAmount = playerItems[itemId] or 0

		widget:child("hasItem"):setChanged(amount <= itemAmount)
	end

	_animateTimeLeft(timeLeft)
	e_mainWindow:raiseActivate()
end

function _setPanelInfo(panel, config)
	panel:child("difficultyTitle"):setText(config.title)
	panel:child("difficultyDescription"):setText(config.description)

	local hasRequirements = config.hasRequirements

	panel:setEnabled(hasRequirements)
	panel:child("enterFixed"):setVisible(hasRequirements)

	local enterButton = panel:child("enterButton")

	enterButton:setVisible(hasRequirements)

	enterButton.joinId = config.joinId

	panel:child("locked"):setVisible(not hasRequirements)
end

function _updateHasPaid(hasPaid, timeLeft)
	for _, item in ipairs(e_itemsPanel:getChildren()) do
		item:child("hasItem"):setVisible(not hasPaid)
		item:setChecked(hasPaid)
	end

	local itemsButton = e_npcPanel:child("itemsButton")

	itemsButton:setEnabled(not hasPaid)

	if hasPaid then
		local transitionTime = 2500

		itemsButton:applyTransition("icon-color", "success-lighter", string.format("%sms cubic", transitionTime))
		e_itemsPanel:applyTransition("opacity", 0.01, string.format("%sms cubic", transitionTime))
		itemsButton:applyTransition("opacity", 0.01, string.format("%sms cubic", transitionTime))
		e_guarder:rescheduleEvent("paid-transition", function()
			e_changeDescriptionLabel:setChanged(true)
			e_itemsPanel:setVisible(false)
			itemsButton:setVisible(false)

			timeLeft = math.floor(timeLeft - transitionTime / 1000)

			_animateTimeLeft(timeLeft)
		end, transitionTime)
	else
		e_itemsPanel:setVisible(true)
		e_itemsPanel:setOpacity(1)
		itemsButton:setVisible(true)
		itemsButton:setOpacity(1)
		itemsButton:setIconColor("pallet-gray-idle")
		e_changeDescriptionLabel:setText(e_changeDescriptionLabel.baseText)
		e_changeDescriptionLabel:setChanged(false)
	end

	p_currentPlayerListIndex = 1
	p_hasPaid = hasPaid

	_setShinyList(1)
end

function _setShinyList(index)
	local list = p_shinyListByIndex[index]

	if not list then
		return
	end

	e_pokemonPanel:destroyChildren()

	for i, pokemon in ipairs(list) do
		local widget = e_styler:createWidget("PokemonWidget", e_pokemonPanel)
		local pokemonWidget = widget:child("pokemonImage")

		pokemonWidget:setImageSource(gameutil.getPokeImage(pokemon.pokedexId, pokemon.shinyId))
		widget:setTooltip(pokemon.name:ucwords())
		widget:setChecked(p_hasPaid and p_currentPlayerListIndex == index)
	end

	p_currentListIndex = index

	e_changeListButton:setChecked(p_hasPaid)
	e_changeListButton:setEnabled(p_hasPaid and p_currentPlayerListIndex ~= index)
	e_listIndexLabel:setText(string.format(e_listIndexLabel.baseText, index))
end

function changeList(value)
	local index = (p_currentListIndex + value - 1) % #p_shinyListByIndex + 1

	_setShinyList(index)
end

function _animateTimeLeft(timeLeft)
	if timeLeft <= 0 then
		return
	end

	local start = os.time()

	e_guarder:recycleEvent("time-left-timer", function()
		local now = os.time()
		local elapsed = now - start
		local remaining = timeLeft - elapsed

		e_changeDescriptionLabel:setText(string.format(e_changeDescriptionLabel.changedText, _formatTime(remaining)))

		if remaining < 1 then
			e_guarder:release("time-left-timer")
			_updateHasPaid(false)
		end
	end, 100, true)
end

function _formatTime(secs)
	local days, hours, minutes, seconds = gameutil.getTimeSplit(secs)

	return string.format("%01d:%02d:%02d", days * 24 + hours, minutes, seconds)
end

function onClickBuyButton(self)
	if p_hasPaid then
		return
	end

	local function yesCallback()
		g_game.sendExtended(p_opcode, "pay-shiny-list")
	end

	local messageBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to deliver the items?"), yesCallback)

	messageBox:setDestroyOnLoseFocus(true)
end

function onClickChangeListButton(self)
	if not p_hasPaid then
		return
	end

	g_game.sendExtended(p_opcode, "change-list-index", p_currentListIndex)

	for _, child in ipairs(e_pokemonPanel:getChildren()) do
		child:setChecked(true)
	end

	self:setEnabled(false)

	p_currentPlayerListIndex = p_currentListIndex
end

function onClickEnter(self)
	g_game.sendExtended(p_opcode, "enter", self.joinId)
	e_mainWindow:hide()
end
