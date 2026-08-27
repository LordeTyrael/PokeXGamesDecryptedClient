-- chunkname: @/assets/modules/game_market/buyrequest.klua

local p_buyRequestWindow, p_acceptBuyRequestWindow, p_myBuyRequestPanel, p_buyRequestTable, p_requestsTable, p_searchEvent, p_playerItemsCount

s_allowEnterAcceptBuyRequest = false

function initBuyRequest(tabBar)
	e_styler:import("buyrequest")
	e_styler:import("buyrequest_accept")

	p_buyRequestWindow = e_styler:createWidget("BuyRequestsPanel", tabBar:getContentWidget())
	p_buyRequestTable = p_buyRequestWindow:recursiveGetChildById("buyRequestTable")
	p_acceptBuyRequestWindow = e_styler:createWidget("BuyRequestAcceptWindow", g_gameRootPanel)
	p_myBuyRequestPanel = e_styler:createWidget("MyBuyRequestsPanel", tabBar:getContentWidget())
	p_requestsTable = p_myBuyRequestPanel:recursiveGetChildById("requestsTable")

	e_guarder:acquireMany(p_acceptBuyRequestWindow)
	createHeaders()
	doBinds()
	e_guarder:connect(g_game, "onGameStart", loadBuyRequestSettings)
	e_guarder:connect(g_game, "onGameEnd", saveBuyRequestSettings)
	e_guarder:connect(g_game, "onItemCount", _onItemCount)

	p_enableEnterCheckbox = p_acceptBuyRequestWindow:rchild("enableEnter")

	initBuyRequestCreation()

	if g_game.isOnline() then
		loadBuyRequestSettings()
	end
end

function terminateBuyRequest()
	e_guarder:releaseAll()
end

function _onItemCount(itemId, count)
	if p_acceptBuyRequestWindow:isVisible() and p_playerItemsCount then
		p_playerItemsCount[itemId] = count

		local count = p_acceptBuyRequestWindow:getChildById("count")

		onAcceptBuyRequestValueChange(count, count:getValue())
	end
end

function createHeaders()
	e_guarder:addEvent(function()
		local function onClick()
			requestBuyRequests()
		end

		p_buyRequestTable:addHeader({
			{
				name = "time",
				width = "8%",
				text = "#",
				onClick = onClick
			},
			{
				name = "item",
				width = "8%",
				text = tr("Item"),
				onClick = onClick
			},
			{
				name = "name",
				width = "27%",
				text = tr("Name"),
				onClick = onClick
			},
			{
				name = "buyer",
				width = "20%",
				text = tr("Buyer"),
				onClick = onClick
			},
			{
				name = "amount",
				width = "17%",
				text = tr("Amount"),
				onClick = onClick
			},
			{
				name = "price",
				width = "20%",
				text = tr("Unit Price"),
				onClick = onClick
			}
		})
		p_buyRequestTable:setSorting(1, TABLE_SORTING_DESC)
		p_buyRequestTable:toggleHeaderSorting(false)
		p_requestsTable:addHeader({
			{
				width = "8%",
				text = "#"
			},
			{
				width = "35%",
				text = tr("Item")
			},
			{
				width = "20%",
				text = tr("Time")
			},
			{
				width = "17%",
				text = tr("Amount")
			},
			{
				width = "20%",
				text = tr("Unit Price")
			}
		})
		p_requestsTable:setSorting(3, TABLE_SORTING_ASC)
	end)
end

function doBinds()
	p_buyRequestWindow:bindKeyDown("Enter", function()
		local selectedRow = p_buyRequestTable:getSelectedRow()

		if selectedRow and selectedRow.data then
			acceptBuyRequest()
		end
	end)
	p_buyRequestWindow:bindKeyDown("NumpadEnter", function()
		local selectedRow = p_buyRequestTable:getSelectedRow()

		if selectedRow and selectedRow.data then
			acceptBuyRequest()
		end
	end)
	p_buyRequestWindow:bindKeyPress("Left", function()
		local page = p_buyRequestWindow.page - 1

		requestBuyRequests(page)
	end)
	p_buyRequestWindow:bindKeyPress("Right", function()
		local page = p_buyRequestWindow.page + 1

		requestBuyRequests(page)
	end)
	p_buyRequestWindow:bindKeyPress("Up", function()
		p_buyRequestTable:getTableData():focusPreviousChild(FocusReason.Keyboard)
	end)
	p_buyRequestWindow:bindKeyPress("Down", function()
		p_buyRequestTable:getTableData():focusNextChild(FocusReason.Keyboard)
	end)
	e_buyRequestSearch:bindKeyDown("Enter", function()
		_searchOnBuyRequestPanel(e_buyRequestSearch:getText())
	end)
	e_buyRequestSearch:bindKeyDown("NumpadEnter", function()
		_searchOnBuyRequestPanel(e_buyRequestSearch:getText())
	end)
	connect(e_buyRequestSearch, "onTextEdit", function(self, text)
		if p_searchEvent then
			e_guarder:release(p_searchEvent)
		end

		p_searchEvent = e_guarder:scheduleEvent(function()
			_searchOnBuyRequestPanel(text)
		end, 500)
	end)
	p_buyRequestWindow:bindKeyPress("Tab", function()
		if not e_buyRequestSearch:isFocused() then
			e_buyRequestSearch:focus()
		else
			e_buyRequestSearch:unfocus()
		end
	end)

	local countWidget = p_acceptBuyRequestWindow:getChildById("count")

	p_acceptBuyRequestWindow:bindKeyPress("Left", function()
		if not countWidget:isEnabled() then
			return
		end

		countWidget:setValue(countWidget:getValue() - 1)
	end)
	p_acceptBuyRequestWindow:bindKeyPress("Right", function()
		if not countWidget:isEnabled() then
			return
		end

		countWidget:setValue(countWidget:getValue() + 1)
	end)
	p_myBuyRequestPanel:bindKeyPress("Up", function()
		p_requestsTable:getTableData():focusPreviousChild(FocusReason.Keyboard)
	end)
	p_myBuyRequestPanel:bindKeyPress("Down", function()
		p_requestsTable:getTableData():focusNextChild(FocusReason.Keyboard)
	end)
end

function cleanBuyRequestTables()
	p_requestsTable:clearData()
	p_buyRequestTable:clearData()

	p_playerItemsCount = nil
end

function onOpenBuyRequests()
	e_buyRequestSearch:clearText()

	p_buyRequestWindow.page = 1

	clearBuyRequestItems()
	updateBuyRequestPages()
end

function updateMyBuyRequestsPanel(items)
	p_requestsTable:clearData()
	e_emptyItemsLabel:setVisible(table.empty(items))
	table.sort(items, function(a, b)
		return a.time > b.time
	end)
	_.each(items, function(i, o)
		o.price = o.price / 100

		local data = {
			{
				text = i,
				sortvalue = o.time
			},
			{
				text = o.name
			},
			{
				text = marketFormatTime(o.remaining),
				sortvalue = o.remaining
			},
			{
				text = o.count
			},
			{
				text = o.offerOnly and "-" or marketFormatMoney(o.price * 100),
				sortvalue = o.price
			}
		}
		local row = p_requestsTable:addRow(data, "36sp")

		row.data = o

		local itemColumn = row:getChildByIndex(2)
		local item = e_styler:createWidget("MarketItem", itemColumn)

		item:setItemId(o.itemId)
		item:setItemCount(o.count)

		local ownCount = o.count > 1 and o.count or 0

		item:setOwnCount(ownCount)
		item:setVirtual(true)
		itemColumn:setPhantom(false)
		itemColumn:setTextWrap(false)
		connect(itemColumn, "onGeometryChange", function()
			local shortened = gameutil.formatWidgetTextWithDots(itemColumn, o.name, nil, true)

			itemColumn:setPhantom(not shortened)
		end)
		row:getChildByIndex(1):setTextAlign(AlignmentFlag.Center)
		row:getChildByIndex(2):setTextAlign(AlignmentFlag.LeftCenter)
		row:getChildByIndex(2):setTextPaddingLeft(dpunittopixels("38sp"))
		row:getChildByIndex(3):setTextAlign(AlignmentFlag.Center)
		row:getChildByIndex(4):setTextAlign(AlignmentFlag.Center)
		row:getChildByIndex(5):setTextAlign(AlignmentFlag.RightCenter)
		row:getChildByIndex(5):setTextPaddingRight(dpunittopixels("2sp"))

		item.buyRequestId = o.id

		local timeCell = row:getChildByIndex(3)

		timeCell:setTextAlign(AlignmentFlag.Center)

		local endTime = g_clock.seconds() + o.remaining
		local timerEvent

		timerEvent = e_guarder:cycleEvent(function()
			local t = endTime - g_clock.seconds()

			if t > 0 then
				timeCell:setText(marketFormatTime(t))
			else
				p_requestsTable:removeRow(row)
				e_guarder:release(timerEvent)

				timerEvent = nil
			end
		end, 500)

		connect(row, "onMouseUp", function(self, mousePos, mouseButton)
			if mouseButton == MouseButton.Right then
				local menu = e_styler:createWidget("PopupMenu")

				menu:addOption(tr("Cancel"), function()
					confirmCancelMyBuyRequest(o)
				end)
				menu:display(mousePos)
			end
		end)
		connect(row, "onDestroy", function(self)
			e_guarder:release(timerEvent)

			timerEvent = nil
		end)
	end)
	p_requestsTable:sort()
end

function requestMyBuyRequests()
	g_game.sendExtended(e_opcode, "getMyBuyRequests")
end

function requestCancelMyBuyRequest(buyRequest)
	g_game.sendExtended(e_opcode, "cancelMyBuyRequest", buyRequest)
	requestBuyRequests()
	requestMyBuyRequests()
end

function confirmCancelMyBuyRequest(buyRequest)
	local fee = math.min(buyRequest.price * buyRequest.count * 2 / 100, 1000000)

	if fee <= 0 then
		requestCancelMyBuyRequest(buyRequest.id)

		return
	end

	local feeText = marketFormatMoney(math.floor(fee * 100)) .. " " .. (fee < 1 and tr("cents") or tr("dollars"))

	local function yesFunc()
		requestCancelMyBuyRequest(buyRequest.id)
	end

	local message = tr("You will lose your fee of %s if you cancel this purchase request. Do you want to cancel it?", feeText)
	local msgBox = UIMessageBox.displayYesNoBox("MessageBox", "xf071", message, yesFunc)

	msgBox:setDestroyOnLoseFocus(true)
end

function showAcceptBuyRequest(data)
	p_playerItemsCount = g_game.getItemsCount()

	local item = p_acceptBuyRequestWindow:getChildById("item")

	item:setItemId(data.itemId)

	item.buyRequestId = data.id

	local count = p_acceptBuyRequestWindow:getChildById("count")

	count.unitPrice = data.price

	count:setMaximum(data.count)
	item:setItemCount(1)
	count:setValue(1)
	count:child("spinBox"):clearText()

	local alertPrice = p_acceptBuyRequestWindow:getChildById("alertIcon")

	alertPrice:setVisible(data.alertPrice)

	local price = p_acceptBuyRequestWindow:getChildById("price")

	price:setText(tr("Total Price: %s", marketFormatMoney(data.price * count:getValue() * 100)))

	p_acceptBuyRequestWindow.data = data

	p_acceptBuyRequestWindow:raiseActivate()
end

function closeAcceptBuyRequest()
	p_acceptBuyRequestWindow:hide()
end

function onBuyRequestTableSelectionChange()
	local selectedRow = p_buyRequestTable:getSelectedRow()

	if not selectedRow then
		e_acceptBuyRequest:setEnabled(false)
	else
		e_acceptBuyRequest:setEnabled(selectedRow.data)
	end
end

function updateBuyRequestCategories(categories)
	local categoriesComboBox = p_buyRequestWindow:recursiveGetChildById("categories")

	categoriesComboBox:clearOptions()
	_.each(categories, function(i, c)
		categoriesComboBox:addOption(c)
	end)
	p_buyRequestTable:setSorting(1, TABLE_SORTING_DESC)
end

function updateBuyRequestPages(page, pages)
	page = page or p_buyRequestWindow.page
	pages = pages or p_buyRequestWindow.pages

	if not page or not pages then
		return
	end

	local pageWidget = p_buyRequestWindow:rchild("page")

	pageWidget:setText(string.format(pageWidget.baseText, page, pages))
	pageWidget:getSiblingWidget("firstPage"):setEnabled(page > 1)
	pageWidget:getSiblingWidget("prevPage"):setEnabled(page > 1)
	pageWidget:getSiblingWidget("nextPage"):setEnabled(pages > 1 and page < pages)
	pageWidget:getSiblingWidget("lastPage"):setEnabled(pages > 1 and page < pages)
end

function updateBuyRequestPanel(page, pages, items, startIndex)
	page = page or p_buyRequestWindow.page or 1
	page = math.clamp(page, 1, pages)
	p_buyRequestWindow.page = page
	p_buyRequestWindow.pages = pages
	p_buyRequestWindow.buyItems = items
	p_playerItemsCount = g_game.getItemsCount()

	updateBuyRequestPages()
	p_buyRequestWindow:recursiveGetChildById("loader"):setVisible(false)
	p_buyRequestTable:clearData()
	_.each(items, function(i, o)
		o.price = o.price / 100

		local data = {
			{
				text = startIndex + i,
				sortvalue = o.time
			},
			{
				text = ""
			},
			{
				text = o.itemName
			},
			{
				text = o.playerName
			},
			{
				text = o.count
			},
			{
				text = o.offerOnly and "-" or marketFormatMoney(o.price * 100),
				sortvalue = o.price
			}
		}
		local row = p_buyRequestTable:addRow(data, "36sp")

		row.data = o

		connect(row, "onMouseUp", function(self, mousePos, mouseButton)
			if mouseButton == MouseButton.Right then
				local menu = e_styler:createWidget("PopupMenu")

				if g_localPlayer:getName() ~= o.playerName then
					menu:addOption(tr("Message to %s", o.playerName), function()
						g_game.openPrivateChannel(o.playerName)
					end)
					menu:addOption(tr("View profile"), function()
						modules.game_community.viewProfile(o.playerName)
					end)
					menu:addOption(tr("Add to friends list"), function()
						g_game.addVip(o.playerName)
					end)
					menu:addOption(tr("Copy name"), function()
						g_window.setClipboardText(o.playerName)
					end)
				end

				if o.canCancel then
					menu:addOption(tr("Cancel"), function()
						requestCancelMyBuyRequest(o.id)
					end)
				end

				if not o.offerOnly then
					menu:addSeparator()
					menu:addOption(tr("Sell all"), function()
						local playerCount = p_playerItemsCount and p_playerItemsCount[o.itemId]
						local count = o.count

						if playerCount and playerCount > 0 then
							count = math.min(count, playerCount)
						end

						local function yesCb()
							requestAcceptBuyRequest(o.id, count)
						end

						local messageBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to sell %d %s?", count, o.itemName), yesCb)

						messageBox:setDestroyOnLoseFocus(true)
					end)
				end

				menu:display(mousePos)
			end
		end)

		local timeColumn = row:getChildByIndex(1)

		timeColumn:setTextAlign(AlignmentFlag.Center)
		row:getChildByIndex(3):setTextAlign(AlignmentFlag.LeftCenter)
		row:getChildByIndex(4):setTextAlign(AlignmentFlag.Center)
		row:getChildByIndex(5):setTextAlign(AlignmentFlag.Center)
		row:getChildByIndex(6):setTextAlign(AlignmentFlag.RightCenter)
		row:getChildByIndex(6):setTextPaddingRight(dpunittopixels("2sp"))

		local itemColumn = row:getChildByIndex(2)
		local item = e_styler:createWidget("MarketItem", itemColumn)

		item:setItemId(o.itemId)
		item:setItemCount(o.count)

		local ownCount = o.count > 1 and o.count or 0

		item:setOwnCount(ownCount)
		item:setVirtual(true)

		item.buyRequestId = o.id

		item:addAnchor(AnchorEdge.Left, "none")
		item:addAnchor(AnchorEdge.HorizontalCenter, "parent", AnchorEdge.HorizontalCenter)

		local nameColumn = row:getChildByIndex(3)

		nameColumn:setTextWrap(false)
		connect(nameColumn, "onGeometryChange", function()
			local shortened = gameutil.formatWidgetTextWithDots(nameColumn, o.itemName, nil, true)

			nameColumn:setPhantom(not shortened)
		end)

		if o.alertPrice then
			nameColumn:setColor("pallet-red-idle")
			row:setTooltip(tr("This item price is lower than NPC."))
		else
			nameColumn:setColor("white")
			row:setTooltip("")
		end

		local opacity = 1

		if not p_playerItemsCount[o.itemId] or p_playerItemsCount[o.itemId] <= 0 then
			opacity = 0.75
		end

		row:setOpacity(opacity)
	end)
	onBuyRequestTableSelectionChange()
end

function requestAcceptBuyRequest(id, count)
	local sellButton = p_acceptBuyRequestWindow:getChildById("sellToBuyRequest")

	if sellButton:isDisabled() then
		return
	end

	id = id or p_acceptBuyRequestWindow.data.id
	count = count or p_acceptBuyRequestWindow:getChildById("item"):getOwnCount()

	g_game.sendExtended(e_opcode, "acceptBuyRequest", id, count)
	requestBuyRequests()
	p_acceptBuyRequestWindow:hide()
	showMarketWindow()
end

function requestBuyRequest(buyRequestId)
	g_game.sendExtended(e_opcode, "getBuyRequest", buyRequestId)
end

function acceptBuyRequest()
	local row = p_buyRequestTable:getSelectedRow()

	if not row then
		return
	end

	if row.data.playerName == g_game.getLocalPlayer():getName() then
		displayErrorBox(tr("You can't accept your own purchase request."))

		return
	end

	showAcceptBuyRequest(row.data)
	closeMarketWindow()
end

function changeBuyRequestPage(changeTo)
	if changeTo == "first" then
		requestBuyRequests(1)
	elseif changeTo == "last" then
		requestBuyRequests(999)
	elseif changeTo == "prev" then
		local page = p_buyRequestWindow.page - 1

		requestBuyRequests(page)
	elseif changeTo == "next" then
		local page = p_buyRequestWindow.page + 1

		requestBuyRequests(page)
	end
end

function requestBuyRequests(page)
	if page then
		if page < 1 then
			page = 1
		end

		if page > p_buyRequestWindow.pages then
			page = p_buyRequestWindow.pages
		end

		p_buyRequestWindow.page = page
	else
		page = p_buyRequestWindow.page
	end

	local categoriesComboBox = p_buyRequestWindow:recursiveGetChildById("categories")
	local category = categoriesComboBox:getCurrentOption().text
	local search = e_buyRequestSearch:getText()
	local column = p_buyRequestTable:getSortColumnName()
	local ascending = p_buyRequestTable:getSortType() == TABLE_SORTING_ASC

	p_buyRequestTable:clearData()
	p_buyRequestWindow:recursiveGetChildById("loader"):setVisible(true)
	g_game.sendExtended(e_opcode, "getBuyRequests", category, page - 1, column, ascending, search)
end

function _searchOnBuyRequestPanel(search)
	if #search >= 1 and #search <= 2 then
		return
	end

	if p_searchEvent then
		e_guarder:release(p_searchEvent)
	end

	setBuyRequestPriceSort()
	requestBuyRequests(1)
end

function setBuyRequestPriceSort()
	p_buyRequestTable:setSorting(#p_buyRequestTable.headerColumns, TABLE_SORTING_DESC)
end

function setAllowEnterAcceptBuyRequest(allow)
	s_allowEnterAcceptBuyRequest = allow
end

function loadBuyRequestSettings()
	s_allowEnterAcceptBuyRequest = g_settings.getBoolean("market-enter-acceptrequest-" .. g_account:getSettingsHash(), false)

	p_enableEnterCheckbox:setChecked(s_allowEnterAcceptBuyRequest)
end

function saveBuyRequestSettings()
	g_settings.set("market-enter-acceptrequest-" .. g_account:getSettingsHash(), s_allowEnterAcceptBuyRequest)
end

function onAcceptBuyRequestValueChange(self, value)
	local itemWidget = self:getSiblingWidget("item")

	itemWidget:setItemCount(value)
	itemWidget:setOwnCount(value)

	local sellButton = p_acceptBuyRequestWindow:getChildById("sellToBuyRequest")
	local priceWidget = self:getSiblingWidget("price")
	local playerCount = p_playerItemsCount and p_playerItemsCount[itemWidget:getItemId()]

	if not playerCount or playerCount < value then
		itemWidget:setColor("pallet-red-idle")
		priceWidget:setColor("pallet-red-idle")
		sellButton:disable()
	else
		itemWidget:setColor("white")
		priceWidget:setColor("white")
		sellButton:enable()
	end

	priceWidget:setText(tr("Total Price: %s", "$" .. tr(value * self.unitPrice)))
end
