-- chunkname: @/assets/modules/game_nightmare/nightmare_brotherhood.klua

NightmareBrotherhood = {}

local _openCurrentContracts, _parseAvailableContracts, _parseAcceptedContracts, _updateContract, _createContractWidget, _clearAllContracts, _clearContract, _clearTemporaryContracts, _updateMinimapWidget, _onPositionChange, _setupRewards, _setupContractDialog, _moveWidget, p_contractDialog, p_selectedWidget
local p_contracts = {}

function NightmareBrotherhood.init()
	e_styler = g_styler:fork("widgets/boardBrotherhood")

	e_styler:import("widgets/contractDialogBrotherhood")

	p_contractDialog = e_styler:createWidget("BrotherhoodContractDialog", g_gameRootPanel)

	e_guarder:acquire(p_contractDialog)
	e_guarder:connect(LocalPlayer, "onPositionChange", _onPositionChange)
	e_guarder:connect(g_game, "onGameEnd", NightmareBrotherhood.closeAll)
	e_guarder:connect(g_game, "onToggleFullMap", onToggleFullMap)
end

function _onPositionChange()
	NightmareBrotherhood.closeDialog()

	if modules.game_minimap.isFullMapView() then
		_clearTemporaryContracts()
	end
end

function NightmareBrotherhood.terminate()
	if modules.game_minimap then
		_clearAllContracts()
	end
end

function NightmareBrotherhood.closeAll()
	p_contractDialog:hide()
	_clearAllContracts()
end

function NightmareBrotherhood.closeDialog()
	p_contractDialog:hide()
end

function NightmareBrotherhood.parseContracts(info, action)
	if action == "available" then
		_parseAvailableContracts(info)
	elseif action == "accepted-contracts" then
		_parseAcceptedContracts(info)
	elseif action == "update-contract" then
		_updateContract(info)
	elseif action == "clear-contract" then
		_clearContract(info)
	elseif action == "clear-all" then
		_clearAllContracts()
	end
end

function _parseAvailableContracts(contracts)
	_clearTemporaryContracts()

	for i, contract in ipairs(contracts) do
		local widget = p_contracts[contract.identifier]

		if widget then
			widget.isTemporary = true
			widget.contract = contract
		else
			_createContractWidget(contract, true)
		end
	end

	modules.game_minimap.showFullMap(true)
end

function _parseAcceptedContracts(contracts)
	for i, contract in ipairs(contracts) do
		local widget = p_contracts[contract.identifier]

		if widget then
			widget.isAccepted = true
			widget.contract = contract

			_updateMinimapWidget(widget)
		else
			_createContractWidget(contract)
		end
	end
end

function _updateContract(contract)
	local identifier = contract.identifier
	local widget = p_contracts[identifier]

	if widget then
		widget.contract = contract

		if contract.npc and p_selectedWidget == widget then
			_setupContractDialog(widget, contract, contract.npc)
		end
	end
end

function _clearContract(contract)
	local identifier = contract.identifier
	local widget = p_contracts[identifier]

	if not widget then
		return
	end

	widget.isAccepted = nil

	if p_selectedWidget == widget then
		p_contractDialog:hide()
	end

	local minimap = modules.game_minimap.getMinimapWidget()

	if widget.isTemporary then
		_updateMinimapWidget(widget)

		if contract.waitingForReborn then
			widget:setCustomState("waitingForReborn", true)

			widget.contract = contract
		end
	else
		_removeMinimapWidget(minimap, widget)

		p_contracts[identifier] = nil
	end
end

function _clearAllContracts()
	if table.empty(p_contracts) then
		return
	end

	e_guarderLocations:releaseAll()

	local minimap = modules.game_minimap.getMinimapWidget()

	for identifier, widget in pairs(p_contracts) do
		_removeMinimapWidget(minimap, widget)
	end

	p_contracts = {}
end

function _clearTemporaryContracts()
	if table.empty(p_contracts) then
		return
	end

	e_guarderLocations:releaseAll()

	for identifier, widget in pairs(p_contracts) do
		widget.isTemporary = nil

		if not widget.isAccepted then
			_removeMinimapWidget(nil, widget)

			p_contracts[identifier] = nil
		end
	end
end

function _removeMinimapWidget(minimap, widget)
	minimap = minimap or modules.game_minimap.getMinimapWidget()

	if widget and not widget:isDestroyed() then
		if p_selectedWidget == widget then
			p_selectedWidget = nil
		end

		widget.pos = {
			x = -1,
			z = -1,
			y = -1
		}

		minimap:removeAlternativeWidget(widget.pos)
	end
end

function _createContractWidget(contract, isTemporary)
	if not contract.waitingForReborn and not contract.npc then
		return
	end

	local widget = e_styler:createWidget("Contract")
	local npc = contract.npc

	p_contracts[contract.identifier] = widget
	widget.contract = contract
	widget.sourcePos = contract.pos
	widget.isDuelistRadarContract = contract.isDuelistRadarContract
	widget.isTemporary = isTemporary
	widget.isAccepted = contract.hasContract

	widget:setCustomState("waitingForReborn", contract.waitingForReborn)

	if not contract.waitingForReborn then
		local outfitWidget = widget:child("outfit")

		outfitWidget:setOutfit(npc.outfit)

		local tooltip = string.format("%s - %s", npc.name, contract.city:ucnonspaces())

		widget:setTooltip(tooltip)
	end

	local pos = {
		x = contract.pos.x,
		y = contract.pos.y,
		z = contract.isDuelistRadarContract and 7 or 5
	}

	modules.game_minimap.addMultifloorAlternativeWidget(widget, pos, -10)
	widget:setChanged(npc and npc.difficulty == "legendary")
	widget:setChecked(contract.hasContract)
end

function onToggleFullMap(visible)
	if not visible then
		_clearTemporaryContracts()
	end
end

function _updateMinimapWidget(widget)
	widget:setChecked(widget.isAccepted)
end

function _setupRewards(rewards)
	local hasLunarFeather = rewards.lunarFeatherExp or rewards.lunarFeatherNWExp
	local expRewardPanel = p_contractDialog:rchild("expReward")

	expRewardPanel:destroyChildren()

	if rewards.exp or rewards.lunarFeatherExp then
		local totalExp = (rewards.exp or 0) + (rewards.lunarFeatherExp or 0)
		local widget = e_styler:createWidget("NWExpReward", expRewardPanel)
		local tooltip = ""

		if rewards.exp then
			tooltip = tr("You will receive %s XP.", tr(rewards.exp))
		end

		if rewards.lunarFeatherExp then
			tooltip = tooltip ~= "" and tooltip .. "\n" or tooltip
			tooltip = tooltip .. tr("You will receive %s XP as a bonus due to having Lunar Feather.", tr(rewards.lunarFeatherExp))
		end

		widget:setTooltip(tooltip)
	end

	if rewards.NWExp or rewards.lunarFeatherNWExp then
		local totalExp = (rewards.NWExp or 0) + (rewards.lunarFeatherNWExp or 0)
		local widget = e_styler:createWidget("NWExpReward", expRewardPanel)

		widget:on()

		local tooltip = ""

		if rewards.NWExp then
			tooltip = tr("You will receive %s NW XP.", tr(rewards.NWExp))
		end

		if rewards.lunarFeatherNWExp then
			tooltip = tooltip ~= "" and tooltip .. "\n" or tooltip
			tooltip = tooltip .. tr("You will receive %s NW XP as a bonus due to having Lunar Feather.", tr(rewards.lunarFeatherNWExp))
		end

		widget:setTooltip(tooltip)
	end

	local itemsRewardPanel = p_contractDialog:rchild("itemsReward")

	itemsRewardPanel:destroyChildren()

	if rewards.items then
		for item in ivalues(rewards.items) do
			local totalAmount = item.amount + item.lunarFeatherAmount
			local widget = e_styler:createWidget("NWItemReward", itemsRewardPanel)

			widget:setItemId(item.itemId)
			widget:setItemCount(totalAmount)

			local tooltip = tr("You will receive %sx %s.", tr(item.amount), gameutil.formatItemName(item.name))

			if item.lunarFeatherAmount > 0 then
				hasLunarFeather = true
				tooltip = tooltip .. "\n" .. tr("You will receive %sx %s as a bonus due to having Lunar Feather.", tr(item.lunarFeatherAmount), gameutil.formatItemName(item.name))
			end

			widget:setTooltip(tooltip)
		end
	end

	local lunarItemWidget = p_contractDialog:rchild("lunarItem")

	lunarItemWidget:setVisible(hasLunarFeather)

	if hasLunarFeather then
		lunarItemWidget:setTooltip(string.format(lunarItemWidget.baseText, rewards.lunarFeatherRatio))
	end
end

function _moveWidget(contractWidget)
	local contractPos = contractWidget:getPosition()
	local contractSize = contractWidget:getSize()
	local width, height = p_contractDialog:getWidth(), p_contractDialog:getHeight()
	local invertX = contractPos.x + 2 + width + contractSize.width > g_window:getWidth()
	local invertY = contractPos.y + 2 + height > g_window:getHeight()
	local x = invertX and contractPos.x - width or contractPos.x + contractSize.width
	local y = invertY and contractPos.y - height + 2 or contractPos.y

	if x + width > g_window:getWidth() then
		x = x - (x + width - g_window:getWidth())
	elseif x < 0 then
		x = 0
	end

	if y + height > g_window:getHeight() then
		y = y - (y + height - g_window:getHeight())
	elseif y < 0 then
		y = 0
	end

	p_contractDialog:move(x, y)
	p_contractDialog:bindRectToParent()
end

function openContract(widget)
	local contract = widget.contract
	local npc = contract and contract.npc

	if not npc then
		UIMessageBox.displayOkBox("ErrorMessageBox", "xf128", tr("Searching for a new contract, wait a few seconds."))

		return
	end

	if widget.isDuelistRadarContract then
		UIMessageBox.displayOkBox("MessageBox", "xf129", tr("Target name: %s - Contract city: %s\n%s", npc.name, contract.city:ucnonspaces(), npc.place))

		return
	end

	p_selectedWidget = widget

	_setupContractDialog(widget, contract, npc)
	_moveWidget(widget)
	p_contractDialog:raiseActivate()
end

function _setupContractDialog(widget, contract, npc)
	p_contractDialog:setChecked(widget.isAccepted)
	p_contractDialog:setChanged(npc.difficulty == "legendary")
	p_contractDialog:rchild("npcName"):setText(npc.name)

	local clan = npc.clan
	local clanIconWidget = p_contractDialog:rchild("npcClan")
	local clanWritingsWidget = p_contractDialog:rchild("clan")

	if clan == "none" or clan == "" then
		clanIconWidget:setImageSource("/assets/images_ui/pokeball")
		clanIconWidget:setTooltip("")
		clanWritingsWidget:setImageSource("")
	else
		clanIconWidget:setImageSource(gameutil.getClanImage(clan))
		clanIconWidget:setTooltip(clan:capitalize())
		clanWritingsWidget:setImageSource("widgets/brotherhood_images/clan/writings_bg_" .. clan)
	end

	_setupRewards(npc.reward)
	p_contractDialog:rchild("city"):setText(contract.city:ucnonspaces())

	local lastSeenWidget = p_contractDialog:rchild("lastSeen")

	lastSeenWidget:setText(string.format(lastSeenWidget.baseText, npc.place))
	p_contractDialog:rchild("npcOutfit"):setOutfit(npc.outfit)

	local warningIcon = p_contractDialog:rchild("warning")

	warningIcon:setVisible(npc.underLevel)
	warningIcon:setTooltip(string.format(warningIcon.baseText, npc.underLevel))

	local huntersWidget = p_contractDialog:rchild("hunters")
	local huntersText = tr("%s players have this contract active at the moment.")

	if npc.hunters == 1 then
		huntersText = tr("%s player has this contract active at the moment.")
	end

	huntersWidget:setText(string.format("%s", npc.hunters))
	huntersWidget:setTooltip(string.format(huntersText, npc.hunters))

	local pokeballsPanel = p_contractDialog:rchild("pokeballs")
	local balls = npc.balls

	for i, child in ipairs(pokeballsPanel:getChildren()) do
		child:setChecked(i <= balls.max - balls.cur)
	end
end

function onExecuteActionDialog()
	if p_selectedWidget.isAccepted then
		g_game.displayYesNoBox(tr("Are you sure you want to cancel this contract?"), function()
			p_contractDialog:hide()
			g_game.sendExtended(opcode, "cancel-contract", p_selectedWidget.contract.identifier)
		end, nil, true)
	else
		if p_selectedWidget.contract.waitingForReborn then
			p_contractDialog:hide()

			return
		end

		if p_selectedWidget.contract.npc.underLevel then
			g_game.displayYesNoBox(tr("Are you sure you want to accept this contract? You are below the recommended level for it."), function()
				p_contractDialog:hide()
				g_game.sendExtended(opcode, "accept-contract", p_selectedWidget.contract.identifier)
			end, nil, true)
		else
			p_contractDialog:hide()
			g_game.sendExtended(opcode, "accept-contract", p_selectedWidget.contract.identifier)
		end
	end
end

function onCancelDialog()
	NightmareBrotherhood.closeDialog()
end
