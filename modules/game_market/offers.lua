-- chunkname: @/assets/modules/game_market/offers.klua

local p_offersPanel, p_evaluateOffersWindow, p_myOfferWindow, p_makeOfferWindow, p_blacklistWindow, p_blacklist, p_offersButton, p_clearOffersButton

function initOffersPanel(tabBar)
	e_styler:import("offers")
	e_styler:import("blacklist")
	e_styler:import("evaluate_offers")
	e_styler:import("my_offer")
	e_styler:import("make_offer")

	p_offersButton = e_marketWindow:rchild("marketTabBar"):child("offers")
	p_offersPanel = e_styler:createWidget("OffersPanel", tabBar:getContentWidget())

	local offersTable = p_offersPanel:recursiveGetChildById("offersTable")

	e_guarder:addEvent(function()
		offersTable:addHeader({
			{
				text = "#",
				width = "8%"
			},
			{
				width = "42%",
				text = tr("Item")
			},
			{
				width = "20%",
				text = tr("Offers")
			},
			{
				width = "15%",
				text = tr("Time")
			},
			{
				width = "15%",
				text = tr("Action")
			}
		})
		offersTable:setSorting(3, TABLE_SORTING_ASC)

		local offeringTable = p_offersPanel:recursiveGetChildById("offeringTable")

		offeringTable:setStyler(e_styler)
		offeringTable:addHeader({
			{
				text = "#",
				width = "8%"
			},
			{
				width = "42%",
				text = tr("Item")
			},
			{
				width = "20%",
				text = tr("Seller")
			},
			{
				width = "15%",
				text = tr("Status")
			},
			{
				width = "15%",
				text = tr("Action")
			}
		})
		offeringTable:setSorting(2, TABLE_SORTING_ASC)
	end)

	p_blacklistWindow = e_styler:createWidget("BlacklistWindow", g_gameRootPanel)
	p_blacklist = p_blacklistWindow:getChildById("blacklist")

	p_offersPanel:bindKeyPress("Up", function()
		offersTable:getTableData():focusPreviousChild(FocusReason.Keyboard)
	end)
	p_offersPanel:bindKeyPress("Down", function()
		offersTable:getTableData():focusNextChild(FocusReason.Keyboard)
	end)

	p_clearOffersButton = p_offersPanel:rchild("clearOffers")
	p_evaluateOffersWindow = e_styler:createWidget("EvaluateOffersWindow", g_gameRootPanel)
	p_myOfferWindow = e_styler:createWidget("MyOfferWindow", g_gameRootPanel)
	p_makeOfferWindow = e_styler:createWidget("MakeOfferWindow", g_gameRootPanel)

	connect(p_makeOfferWindow:getChildById("items"), "onDrop", onMakeOfferDrop)
	e_guarder:acquireMany(p_evaluateOffersWindow, p_makeOfferWindow, p_myOfferWindow, p_blacklistWindow)
end

function terminateOffersPanel()
	e_guarder:release(p_evaluateOffersWindow)
	e_guarder:release(p_makeOfferWindow)
	e_guarder:release(p_myOfferWindow)
end

function cleanOfferTables()
	p_offersPanel:recursiveGetChildById("offersTable"):clearData()
	p_offersPanel:recursiveGetChildById("offeringTable"):clearData()
end

function showBanListWindow(banList)
	p_blacklist:destroyChildren()
	table.sort(banList)

	for playerName in ivalues(banList) do
		local widget = e_styler:createWidget("BlacklistLabel", p_blacklist)

		widget:setText(playerName)

		widget.playerName = playerName
	end

	p_blacklistWindow:show()
	p_blacklistWindow:raise()
	p_blacklistWindow:focus()
end

function closeBanListWindow()
	p_blacklistWindow:hide()
end

function showEvaluateOffersWindow()
	p_evaluateOffersWindow:show()
	p_evaluateOffersWindow:raise()
	p_evaluateOffersWindow:focus()
end

function closeEvaluateOffersWindow()
	p_evaluateOffersWindow.data = nil

	p_evaluateOffersWindow:hide()
end

function updateEvaluateOffersWindow(data, readOnly)
	p_evaluateOffersWindow:hide()

	data = data or p_evaluateOffersWindow.data
	p_evaluateOffersWindow.data = data

	local itemWidget = p_evaluateOffersWindow:getChildById("item")

	itemWidget:setItemId(data.item.id)
	itemWidget:setItemCount(data.item.count)

	itemWidget.sellId = data.id

	p_evaluateOffersWindow:getChildById("name"):setText(data.item.name)

	local offersPanel = p_evaluateOffersWindow:getChildById("offers")

	offersPanel:destroyChildren()
	p_evaluateOffersWindow:child("noOffersLabel"):setVisible(table.empty(data.offers))

	for _, offer in ipairs(data.offers) do
		local offerPanel = e_styler:createWidget("OfferRow", offersPanel)

		offerPanel.offerId = offer.id
		offerPanel.playerName = offer.playerName

		offerPanel:getChildById("playerName"):setText(offer.playerName)

		local rows = math.floor((#offer.items - 1) / 9) + 1
		local itemsPanel = offerPanel:getChildById("items")

		itemsPanel:setHeight(34 * rows)
		offerPanel:setHeight(offerPanel:getHeight() + 34 * rows)
		itemsPanel:destroyChildren()

		for i = 1, rows * 9 do
			local item = offer.items[i]
			local itemWidget = e_styler:createWidget("OfferItem", itemsPanel)

			if item then
				itemWidget:setItemId(item.id)
				itemWidget:setItemCount(item.count)

				itemWidget.sellId = data.id
				itemWidget.offer = {
					id = offer.id,
					offerId = i
				}
			else
				itemWidget:setItemId(0)
				itemWidget:setItemCount(1)
			end
		end

		offerPanel.seemsFake = offer.seemsFake
		offerPanel.lowerThanListed = offer.lowerThanListed

		if offer.money then
			local cashLabel = offerPanel:getChildById("cashLabel")

			cashLabel:setText(string.format(cashLabel.baseText, offer.moneyText))
			cashLabel:setOn(offer.seemsFake)

			local exactValueWidget = offerPanel:rchild("exactValue")
			local tooltip = "$" .. tr(offer.money / 100)

			if offer.lowerThanListed then
				tooltip = tooltip .. "\n" .. exactValueWidget.listedWarningText
			elseif offer.seemsFake then
				tooltip = tooltip .. "\n" .. exactValueWidget.warningText
			end

			exactValueWidget:setTooltip(tooltip)
		end
	end

	p_evaluateOffersWindow:child("offers"):setChecked(not readOnly)
end

function showMyOfferWindow()
	p_myOfferWindow:show()
	p_myOfferWindow:raise()
	p_myOfferWindow:focus()
end

function closeMyOfferWindow()
	p_myOfferWindow:hide()
end

function updateMyOfferWindow(data)
	p_myOfferWindow.data = data

	local itemWidget = p_myOfferWindow:getChildById("item")

	itemWidget:setItemId(data.itemId)
	itemWidget:setItemCount(data.itemCount)

	itemWidget.sellId = data.sellId

	p_myOfferWindow:getChildById("name"):setText(data.itemName)

	for i, child in ipairs(p_myOfferWindow:getChildById("items"):getChildren()) do
		local item = data.items[i]

		if item then
			child:setItemId(item.id)
			child:setItemCount(item.count)

			child.sellId = itemWidget.sellId
			child.offer = {
				id = data.id,
				offerId = i
			}
		else
			child:setItemId(0)
			child:setItemCount(1)
			child:setTooltip("")
		end
	end
end

function showMakeOfferWindow()
	p_makeOfferWindow:show()
	p_makeOfferWindow:raise()
	p_makeOfferWindow:focus()
end

function closeMakeOfferWindow()
	p_makeOfferWindow:hide()
end

function updateMakeOfferWindow(data, items)
	data = data or p_makeOfferWindow.data
	p_makeOfferWindow.data = data

	local itemWidget = p_makeOfferWindow:getChildById("item")

	itemWidget:setItemId(data.item.id)

	itemWidget.sellId = data.id

	itemWidget:setItemCount(data.item.count)
	p_makeOfferWindow:getChildById("name"):setText(data.item.name)

	if items then
		for i, child in ipairs(p_makeOfferWindow:getChildById("items"):getChildren()) do
			local item = items[i]

			if item then
				child:setItemId(item.id)
				child:setItemCount(item.count)

				if item.lookDescription then
					child.lookDescription = item.lookDescription
				end
			else
				child:setItemId(0)
				child:setItemCount(1)
				child:setTooltip("")
			end
		end
	end
end

function updateOffersPanel(sells)
	local offersTable = p_offersPanel:recursiveGetChildById("offersTable")

	sells = sells or offersTable.sells

	local filterOnlyOffers = p_offersPanel:recursiveGetChildById("filterOnlyOffers"):isChecked()

	offersTable:clearData()

	local sellsIndex = 1
	local totalOffers = 0

	table.sort(sells, function(a, b)
		return a.time > b.time
	end)
	_.each(sells, function(i, o)
		if #o.offers == 0 or filterOnlyOffers and not o.offerOnly then
			return
		end

		local data = {
			{
				text = sellsIndex,
				sortvalue = o.time
			},
			{
				text = o.item.name
			},
			{
				text = #o.offers
			},
			{
				text = marketFormatTime(o.remaining),
				sortvalue = o.remaining
			},
			{
				text = ""
			}
		}

		sellsIndex = sellsIndex + 1
		totalOffers = totalOffers + #o.offers

		local row = offersTable:addRow(data, "36sp")

		row.data = o

		if o.description and #o.description > 0 then
			row:getChildByIndex(2):setIcon("images/plain_letter")
			row:getChildByIndex(2):setIconAlign(AlignmentFlag.RightCenter)
			row:getChildByIndex(2):setIconOffset({
				x = -4,
				y = 0
			})
			row:getChildByIndex(2):setTooltip(o.description)
			row:getChildByIndex(2):setIconSize({
				width = 24,
				height = 24
			})
			row:getChildByIndex(2):setPhantom(false)
		end

		row:getChildByIndex(1):setTextAlign(AlignmentFlag.Center)
		row:getChildByIndex(2):setTextAlign(AlignmentFlag.LeftCenter)
		row:getChildByIndex(2):setTextPaddingLeft(dpunittopixels("38sp"))
		row:getChildByIndex(3):setTextAlign(AlignmentFlag.Center)
		row:getChildByIndex(4):setTextAlign(AlignmentFlag.Center)

		local itemColumn = row:getChildByIndex(2)
		local item = e_styler:createWidget("MarketItem", itemColumn)

		item:setItemId(o.item.id)
		item:setItemCount(o.item.count)
		item:setVirtual(true)

		item.sellId = o.id

		local timeCell = row:getChildByIndex(4)
		local endTime = g_clock.seconds() + o.remaining
		local timerEvent

		timerEvent = e_guarder:cycleEvent(function()
			local t = endTime - g_clock.seconds()

			if t > 0 then
				timeCell:setText(marketFormatTime(t))
			else
				offersTable:removeRow(row)
				e_guarder:release(timerEvent)

				timerEvent = nil
			end
		end, 1000)

		if p_evaluateOffersWindow.data and p_evaluateOffersWindow.data.id == o.id then
			updateEvaluateOffersWindow(o)
			showEvaluateOffersWindow()
		end

		local actionCell = row:getChildByIndex(5)
		local button = e_styler:createWidget("OfferButton", actionCell)

		connect(button, "onClick", function()
			updateEvaluateOffersWindow(o)
			showEvaluateOffersWindow()
			closeMarketWindow()
		end)
		connect(row, "onDestroy", function(self)
			e_guarder:release(timerEvent)

			timerEvent = nil
		end)
	end)

	if totalOffers > 0 then
		p_offersButton:setText(totalOffers)
	else
		p_offersButton:clearText()
	end

	offersTable.sells = sells

	offersTable:sort()
end

function updateOfferingPanel(offering)
	local hasExpiredOffer = false
	local offeringTable = p_offersPanel:recursiveGetChildById("offeringTable")

	offeringTable:clearData()
	table.sort(offering, function(a, b)
		return a.time > b.time
	end)
	_.each(offering, function(i, o)
		local color, stateName

		if o.state == e_const.State_Offer_Normal then
			stateName = tr("Active")
			color = "#00c329"
		elseif o.state == e_const.State_Offer_Finished_Accepted then
			stateName = tr("Accepted")
			color = "green"
		elseif o.state == e_const.State_Offer_Finished_Declined then
			stateName = tr("Declined")
			color = "red"
		elseif o.state == e_const.State_Offer_Finished_Timeout then
			stateName = tr("Timed Out")
			color = "yellow"
		else
			stateName = o.state
			color = "white"
		end

		local data = {
			{
				text = i,
				sortvalue = o.time
			},
			{
				text = o.itemName
			},
			{
				text = o.playerName
			},
			{
				text = stateName
			},
			{
				text = ""
			}
		}
		local row = offeringTable:addRow(data, "36sp")

		row.data = o

		if o.description and #o.description > 0 then
			row:getChildByIndex(2):setIcon("images/plain_letter")
			row:getChildByIndex(2):setIconAlign(AlignmentFlag.RightCenter)
			row:getChildByIndex(2):setIconOffset({
				x = -4,
				y = 0
			})
			row:getChildByIndex(2):setTooltip(o.description)
			row:getChildByIndex(2):setIconSize({
				width = 24,
				height = 24
			})
			row:getChildByIndex(2):setPhantom(false)
		end

		row:getChildByIndex(1):setTextAlign(AlignmentFlag.Center)
		row:getChildByIndex(2):setTextAlign(AlignmentFlag.LeftCenter)
		row:getChildByIndex(2):setTextPaddingLeft(dpunittopixels("38sp"))
		row:getChildByIndex(3):setTextAlign(AlignmentFlag.Center)
		row:getChildByIndex(4):setTextAlign(AlignmentFlag.Center)

		local itemColumn = row:getChildByIndex(2)
		local item = e_styler:createWidget("MarketItem", itemColumn)

		item:setItemId(o.itemId)
		item:setItemCount(o.itemCount)
		item:setVirtual(true)

		local description = o.itemDescription

		item.sellId = o.sellId

		local stateColumn = row:getChildByIndex(4)

		stateColumn:mergeStyle(OTMLNode.fromTable({
			["$checked"] = {
				color = color
			},
			color = color
		}))

		local actionCell = row:getChildByIndex(5)
		local button = e_styler:createWidget("OfferButton", actionCell)

		if o.state == e_const.State_Offer_Normal then
			connect(button, "onClick", function()
				updateMyOfferWindow(o)
				showMyOfferWindow()
				closeMarketWindow()
			end)
		else
			hasExpiredOffer = true

			button:setIconSource("@FontAwesome-flat-20sp-xf1fc")
			button:setTooltip(tr("Dismiss"))
			connect(button, "onClick", function()
				requestConfirmViewMyOffer(o.id)
				requestMyOffers()
			end)
		end
	end)
	offeringTable:sort()
	p_clearOffersButton:setEnabled(hasExpiredOffer)
end

function ignorePlayerOffers()
	local offers = p_evaluateOffersWindow:getChildById("offers")
	local offer = offers:getFocusedChild()

	if not offer then
		return
	end

	local function yesFunc()
		g_game.sendExtended(e_opcode, "addBan", offer.playerName)
		offer:destroy()
		closeEvaluateOffersWindow()
		showMarketWindow()
	end

	local msgBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to ignore %s's offers?", offer.playerName), yesFunc)

	msgBox:setDestroyOnLoseFocus(true)
end

function removeBannedPlayer(ban)
	g_game.sendExtended(e_opcode, "removeBan", ban.playerName)
	ban:destroy()
end

function requestBanList()
	g_game.sendExtended(e_opcode, "getMyBanList")
end

function requestMyOffers()
	g_game.sendExtended(e_opcode, "getMyOffers")
end

function requestCancelMyOffer()
	g_game.sendExtended(e_opcode, "cancelMyOffer", p_myOfferWindow.data.id)
	requestMyOffers()
	closeMyOfferWindow()
	showMarketWindow()
end

function requestConfirmViewMyOffer(offerId)
	g_game.sendExtended(e_opcode, "viewMyExpiredOffer", offerId)
end

function requestClearOffers()
	g_game.sendExtended(e_opcode, "clearExpiredOffers", offerId)
	requestMyOffers()
end

function requestAcceptOffer()
	local offer = p_evaluateOffersWindow:getChildById("offers"):getFocusedChild()
	local offerId = offer.offerId

	local function callback()
		g_game.sendExtended(e_opcode, "acceptOffer", offerId)
		requestMySells()
		closeEvaluateOffersWindow()
		showMarketWindow()
	end

	local icon = "xf128"
	local message = tr("Are you sure you want to accept this offer?")
	local delay

	if offer.lowerThanListed then
		icon = "xf071"
		message = tr("This offer is below the price you chose for your item. Are you sure you want to accept it?")
		delay = 3
	elseif offer.seemsFake then
		icon = "xf071"
		message = tr("This offer is below the NPC price of your item. Are you sure you want to accept it?")
		delay = 3
	end

	local p_msgBox = UIMessageBox.displayYesNoBox("MessageBox", icon, message, callback, nil, delay)

	p_msgBox:setDestroyOnLoseFocus(true)
end

function requestDeclineOffer()
	local offerId = p_evaluateOffersWindow:getChildById("offers"):getFocusedChild().offerId

	local function yesFunc()
		g_game.sendExtended(e_opcode, "declineOffer", offerId)

		if #p_evaluateOffersWindow.data.offers == 1 then
			closeEvaluateOffersWindow()
			showMarketWindow()
		end

		requestMySells()
	end

	local p_msgBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to decline this offer?"), yesFunc)

	p_msgBox:setDestroyOnLoseFocus(true)
end

function requestMakeOffer()
	g_game.sendExtended(e_opcode, "makeOffer", p_makeOfferWindow.data.id, p_makeOfferWindow.data.item.count)
	requestMyOffers()
	closeMakeOfferWindow()
	showMarketWindow()
end

function requestCancelMakeOffer()
	g_game.sendExtended(e_opcode, "cancelMakeOffer")
	closeMakeOfferWindow()
	showMarketWindow()
end

function onMakeOfferDrop(self, widget, mousePos)
	local item = widget.currentDragThing

	if not item or not item:isItem() then
		return false
	end

	local function sendRequest(count)
		g_game.sendExtended(e_opcode, "requestMakeOffer", item:getPosition(), item:getStackPos(), count)
	end

	if item:getCount() > 1 then
		g_countWindow.moveStackableItem(item, toPos, sendRequest)
	else
		sendRequest(1)
	end
end
