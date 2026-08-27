-- chunkname: @/assets/modules/game_market/buy.klua

local p_buyPanel, p_buyingTable, p_buyNowWindow, p_buyNowSlider, p_searchEdit, p_searchEvent, p_enableEnterCheckbox

s_allowEnterPurchase = false

function initBuyPanel(tabBar)
	e_styler:import("buy")
	e_styler:import("buy_now")

	p_buyPanel = e_styler:createWidget("BuyPanel", tabBar:getContentWidget())
	p_buyingTable = p_buyPanel:recursiveGetChildById("buyingTable")

	e_guarder:addEvent(function()
		local function onClick()
			requestBuyOffers()
		end

		p_buyingTable:addHeader({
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
				name = "seller",
				width = "20%",
				text = tr("Seller"),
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
		p_buyingTable:setSorting(1, TABLE_SORTING_DESC)
		p_buyingTable:toggleHeaderSorting(false)
	end)
	p_buyPanel:bindKeyDown("Enter", function()
		local selectedRow = p_buyingTable:getSelectedRow()

		if selectedRow and (not selectedRow.data or not selectedRow.data.offerOnly) then
			buyNow()
		end
	end)
	p_buyPanel:bindKeyDown("NumpadEnter", function()
		local selectedRow = p_buyingTable:getSelectedRow()

		if selectedRow and (not selectedRow.data or not selectedRow.data.offerOnly) then
			buyNow()
		end
	end)
	p_buyPanel:bindKeyPress("Left", function()
		requestPrevBuyOffers()
	end)
	p_buyPanel:bindKeyPress("Right", function()
		requestNextBuyOffers()
	end)
	p_buyPanel:bindKeyPress("Up", function()
		p_buyingTable:getTableData():focusPreviousChild(FocusReason.Keyboard)
	end)
	p_buyPanel:bindKeyPress("Down", function()
		p_buyingTable:getTableData():focusNextChild(FocusReason.Keyboard)
	end)

	p_searchEdit = p_buyPanel:recursiveGetChildById("search")

	p_searchEdit:bindKeyDown("Enter", function()
		_search(p_searchEdit:getText())
	end)
	p_searchEdit:bindKeyDown("NumpadEnter", function()
		_search(p_searchEdit:getText())
	end)
	connect(p_searchEdit, "onTextEdit", function(self, text)
		if p_searchEvent then
			e_guarder:release(p_searchEvent)
		end

		p_searchEvent = e_guarder:scheduleEvent(function()
			_search(text)
		end, 500)
	end)
	p_buyPanel:bindKeyPress("Tab", function()
		if not p_searchEdit:isFocused() then
			p_searchEdit:focus()
		else
			p_searchEdit:unfocus()
		end
	end)

	p_buyNowWindow = e_styler:createWidget("BuyNowWindow", g_gameRootPanel)
	p_buyNowSlider = p_buyNowWindow:child("count")

	p_buyNowWindow:bindKeyPress("Left", function()
		if not p_buyNowSlider:isEnabled() then
			return
		end

		p_buyNowSlider:setValue(p_buyNowSlider:getValue() - 1)
	end)
	p_buyNowWindow:bindKeyPress("Right", function()
		if not p_buyNowSlider:isEnabled() then
			return
		end

		p_buyNowSlider:setValue(p_buyNowSlider:getValue() + 1)
	end)
	e_guarder:acquire(p_buyNowWindow)
	e_guarder:connect(g_game, "onGameStart", loadBuySettings)
	e_guarder:connect(g_game, "onGameEnd", saveBuySettings)

	p_enableEnterCheckbox = p_buyNowWindow:rchild("enableEnter")

	if g_game.isOnline() then
		loadBuySettings()
	end
end

function terminateBuyPanel()
	e_guarder:release(p_buyNowWindow)
end

function loadBuySettings()
	s_allowEnterPurchase = g_settings.getBoolean("market-enterpurchase-" .. g_account:getSettingsHash(), false)

	p_enableEnterCheckbox:setChecked(s_allowEnterPurchase)
end

function saveBuySettings()
	g_settings.set("market-enterpurchase-" .. g_account:getSettingsHash(), s_allowEnterPurchase)
end

function cleanBuyTables()
	p_buyingTable:clearData()
end

function cleanBuySearch()
	p_searchEdit:setText("")
end

function cleanBuyPage()
	p_buyPanel.page = 1

	updateBuyPages()
end

function setPriceSort()
	p_buyingTable:setSorting(#p_buyingTable.headerColumns, TABLE_SORTING_ASC)
end

function showBuyNowWindow(data)
	local item = p_buyNowWindow:getChildById("item")

	item:setItemId(data.item.id)

	item.sellId = data.id

	local count = p_buyNowWindow:getChildById("count")

	count.unitPrice = data.price

	count:setMaximum(data.item.count)
	item:setItemCount(1)
	count:setValue(1)
	count:child("spinBox"):clearText()

	local price = p_buyNowWindow:getChildById("price")

	price:setText(tr("Total Price: %s", marketFormatMoney(data.price * count:getValue() * 100)))

	p_buyNowWindow.data = data

	p_buyNowWindow:show()
	p_buyNowWindow:raise()
	p_buyNowWindow:focus()
end

function closeBuyNowWindow()
	p_buyNowWindow:hide()
end

function updateBuyCategories(categories)
	local categoriesComboBox = p_buyPanel:recursiveGetChildById("categories")

	categoriesComboBox:clearOptions()
	_.each(categories, function(i, c)
		categoriesComboBox:addOption(c)
	end)
	p_buyingTable:setSorting(1, TABLE_SORTING_DESC)
end

function updateBuyPages(page, pages)
	page = page or p_buyPanel.page
	pages = pages or p_buyPanel.pages

	local pageWidget = p_buyPanel:rchild("page")

	pageWidget:setText(string.format(pageWidget.baseText, page, pages))
	pageWidget:getSiblingWidget("firstPage"):setEnabled(page > 1)
	pageWidget:getSiblingWidget("prevPage"):setEnabled(page > 1)
	pageWidget:getSiblingWidget("nextPage"):setEnabled(pages > 1 and page < pages)
	pageWidget:getSiblingWidget("lastPage"):setEnabled(pages > 1 and page < pages)
end

function updateBuyPanel(page, pages, items, startIndex)
	page = page or p_buyPanel.page or 1
	page = math.clamp(page, 1, pages)
	p_buyPanel.page = page
	p_buyPanel.pages = pages
	p_buyPanel.buyItems = items

	updateBuyPages()
	p_buyPanel:recursiveGetChildById("loader"):setVisible(false)
	p_buyingTable:clearData()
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
				text = o.item.name
			},
			{
				text = o.playerName
			},
			{
				text = o.item.count
			},
			{
				text = o.offerOnly and "-" or marketFormatMoney(o.price * 100),
				sortvalue = o.price
			}
		}
		local row = p_buyingTable:addRow(data, "36sp")

		row.data = o

		connect(row, "onMouseUp", function(self, mousePos, mouseButton)
			if mouseButton == MouseButton.Right then
				local menu = e_styler:createWidget("PopupMenu")

				menu:addOption(tr("Show offers"), function()
					requestSell(o.id)
				end)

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
						requestCancelMySell(o.id)
					end)
				end

				if o.canResetName then
					menu:addOption(tr("Reset name"), function()
						requestResetPokeballName(o.id)
					end)
				end

				if not o.offerOnly then
					menu:addSeparator()
					menu:addOption(tr("Buy all"), function()
						local function yesCb()
							requestBuyNow(o.id, o.item.count)
						end

						local messageBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to buy %d %s?", o.item.count, o.item.name), yesCb)

						messageBox:setDestroyOnLoseFocus(true)
					end)
				end

				menu:display(mousePos)
			end
		end)
		row:getChildByIndex(1):setTextAlign(AlignmentFlag.Center)
		row:getChildByIndex(3):setTextAlign(AlignmentFlag.LeftCenter)
		row:getChildByIndex(4):setTextAlign(AlignmentFlag.Center)
		row:getChildByIndex(5):setTextAlign(AlignmentFlag.Center)
		row:getChildByIndex(6):setTextAlign(AlignmentFlag.RightCenter)
		row:getChildByIndex(6):setTextPaddingRight(dpunittopixels("2sp"))

		local itemColumn = row:getChildByIndex(2)
		local item = e_styler:createWidget("MarketItem", itemColumn)

		item:setItemId(o.item.id)
		item:setItemCount(o.item.count)
		item:setVirtual(true)

		item.sellId = o.id

		item:addAnchor(AnchorEdge.Left, "none")
		item:addAnchor(AnchorEdge.HorizontalCenter, "parent", AnchorEdge.HorizontalCenter)

		local nameColumn = row:getChildByIndex(3)

		nameColumn:setTextWrap(false)
		connect(nameColumn, "onGeometryChange", function()
			local shortened = gameutil.formatWidgetTextWithDots(nameColumn, o.item.name, nil, true)

			nameColumn:setPhantom(not shortened)
		end)
	end)
	onBuyTableSelectionChange()
end

function requestBuyOffers(page)
	if page then
		if page < 1 then
			page = 1
		end

		if page > p_buyPanel.pages then
			page = p_buyPanel.pages
		end

		p_buyPanel.page = page
	else
		page = p_buyPanel.page
	end

	local categoriesComboBox = p_buyPanel:recursiveGetChildById("categories")
	local category = categoriesComboBox:getCurrentOption().text
	local search = p_searchEdit:getText()
	local column = p_buyingTable:getSortColumnName()
	local ascending = p_buyingTable:getSortType() == TABLE_SORTING_ASC

	p_buyingTable:clearData()
	p_buyPanel:recursiveGetChildById("loader"):setVisible(true)
	g_game.sendExtended(e_opcode, "getSells", category, page - 1, column, ascending, search)
end

function requestPrevBuyOffers()
	local page = p_buyPanel.page - 1

	requestBuyOffers(page)
end

function requestNextBuyOffers()
	local page = p_buyPanel.page + 1

	requestBuyOffers(page)
end

function requestBuyNow(id, count)
	id = id or p_buyNowWindow.data.id
	count = count or p_buyNowWindow:getChildById("item"):getItemCount()

	g_game.sendExtended(e_opcode, "buyNow", id, count)
	requestBuyOffers()
	closeBuyNowWindow()
	showMarketWindow()
end

function requestSell(sellId)
	g_game.sendExtended(e_opcode, "getSell", sellId)
end

function buyNow()
	local row = p_buyingTable:getSelectedRow()

	if not row then
		return
	end

	if row.data.playerName == g_game.getLocalPlayer():getName() then
		displayErrorBox(tr("You can't buy your own item."))

		return
	end

	showBuyNowWindow(row.data)
	closeMarketWindow()
end

function makeBuyOffer()
	local localPlayer = g_game.getLocalPlayer()
	local row = p_buyingTable:getSelectedRow()

	if row.data.playerName == localPlayer:getName() then
		displayErrorBox(tr("You can't make an offer on your own item."))

		return
	end

	if row then
		closeMarketWindow()
		updateMakeOfferWindow(row.data, {})
		showMakeOfferWindow()
	end
end

function onBuyTableSelectionChange()
	local selectedRow = p_buyingTable:getSelectedRow()

	if not selectedRow then
		p_buyPanel:recursiveGetChildById("buyNow"):setEnabled(false)
		p_buyPanel:recursiveGetChildById("makeOffer"):setEnabled(false)
	else
		p_buyPanel:recursiveGetChildById("buyNow"):setEnabled(not selectedRow.data or not selectedRow.data.offerOnly)
		p_buyPanel:recursiveGetChildById("makeOffer"):setEnabled(true)
	end
end

function changeBuyPage(changeTo)
	if changeTo == "first" then
		requestBuyOffers(1)
	elseif changeTo == "last" then
		requestBuyOffers(999)
	elseif changeTo == "prev" then
		requestPrevBuyOffers()
	elseif changeTo == "next" then
		requestNextBuyOffers()
	end
end

function _search(search)
	if #search >= 1 and #search <= 2 then
		return
	end

	if p_searchEvent then
		e_guarder:release(p_searchEvent)
	end

	setPriceSort()
	requestBuyOffers(1)
end

function setAllowEnterPurchase(allow)
	s_allowEnterPurchase = allow
end
