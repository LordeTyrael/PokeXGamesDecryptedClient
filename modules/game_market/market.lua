-- chunkname: @/assets/modules/game_market/market.klua

e_opcode = AdditionalExtendedIds.Market
e_const = {
	State_Offer_Normal = 0,
	State_Sell_Finished = 2,
	State_Sell_Normal = 0,
	State_Offer_Finished_Timeout = 6,
	State_Offer_Finished_Declined = 5,
	State_Offer_Finished_Accepted = 4,
	State_Offer_Finished = 3
}
e_buttonWidth = "80sp"

local p_mouseGrabberWidget, p_lastRefresh

function init()
	e_styler = g_styler:fork("market")

	g_game.handleExtended(e_opcode, onReceiveOpCode)

	e_marketWindow = e_styler:createWidget("MarketWindow", g_gameRootPanel)
	e_marketWindowBody = e_marketWindow:getChildById("windowBody")
	e_guarder = guarder.new(e_marketWindow)

	local tabBar = e_marketWindowBody:getChildById("marketTabBar")

	tabBar:setContentWidget(e_marketWindowBody:getChildById("tabContent"))
	connect(e_marketWindowBody:child("refresh"), "onClick", function()
		if p_lastRefresh and g_clock.millis() - p_lastRefresh < 5000 then
			return
		end

		refresh()

		p_lastRefresh = g_clock.millis()
	end)
	initBuyPanel(tabBar)
	initSellPanel(tabBar)
	initBuyRequest(tabBar)
	initOffersPanel(tabBar)
	initHistoryPanel(tabBar)
	initManagePanel(tabBar)
	tabBar:setContent("buy")

	e_manageButton = tabBar:rchild("manage")

	e_marketWindow:bindKeyDown("Ctrl+Tab", function()
		if e_marketWindow:rchild("draggingPanel"):isOn() then
			return false
		end

		tabBar:selectNextTab(true)
	end)
	e_marketWindow:bindKeyDown("Ctrl+Shift+Tab", function()
		if e_marketWindow:rchild("draggingPanel"):isOn() then
			return false
		end

		tabBar:selectPrevTab(true)
	end)

	p_mouseGrabberWidget = e_styler:createWidget("UIWidget")

	p_mouseGrabberWidget:setVisible(false)
	p_mouseGrabberWidget:setFocusable(false)

	p_mouseGrabberWidget.onMouseUp = onChooseItemMouseRelease

	e_guarder:acquire(p_mouseGrabberWidget)
	e_guarder:connect(g_game, "onGameEnd", closeAll)
	e_guarder:connect(LocalPlayer, "onPositionChange", closeAll)
	e_guarder:connect(g_ui, "onMouseReceiverChange", function(receiver, oldReceiver)
		if oldReceiver == p_mouseGrabberWidget then
			g_mouse.popCursor("crosshair")
		end
	end)
	e_guarder:connect(modules.game_notification, "onNotificationReceive", onNotificationReceive)
end

function terminate()
	g_game.unhandleExtended(e_opcode, onReceiveOpCode)
	closeAll()
	terminateBuyPanel()
	terminateSellPanel()
	terminateOffersPanel()
	terminateBuyRequest()
	e_guarder:destroy()
end

function isOnMarketSellTabPanel(tabBar)
	local tabId = tabBar:getCurrentTab():getId()

	return tabId == "buy" or tabId == "sell" or tabId == "offers"
end

function onReceiveOpCode(params)
	if params.action == "open" then
		closeMakeOfferWindow()

		p_levelRequiredToMakeAnOffer = params.levelRequiredToMakeAnOffer

		updateBuyCategories(params.categories)
		updateManageCategories(params.categories)
		updateCurrentManageActions(params.manageActions)
		updateManagePokemonTiers(params.pokemonTiers)
		updateBuyRequestCategories(params.categories)
		updateBuyRequestCreateCategories(params.buyRequestCategories)
		cleanBuySearch()
		cleanBuyPage()
		onOpenBuyRequests()
		updateCurrentDurations(params.validDurations)

		local tabBar = e_marketWindowBody:getChildById("marketTabBar")

		tabBar:focusChild(tabBar:child("buy"))
		showMarketWindow()
	elseif params.action == "refreshSell" then
		updateEvaluateOffersWindow(params.sell, true)
		showEvaluateOffersWindow()
	elseif params.action == "refreshSells" then
		updateBuyPanel(nil, params.pages, params.sells, params.startIndex)
	elseif params.action == "refreshMySells" then
		updateSellPanel(params.mySells)
		updateOffersPanel(params.mySells)
	elseif params.action == "history" then
		setupHistoryData(params.history, params.requestHistory)
	elseif params.action == "refreshMyOffers" then
		updateOfferingPanel(params.myOffers)
	elseif params.action == "sell" then
		updateMySellPanel(params.item, params.statistics, params.position)
	elseif params.action == "makeOffer" then
		updateMakeOfferWindow(nil, params.items)
	elseif params.action == "statistics" then
		-- block empty
	elseif params.action == "buyRequestItems" then
		if params.closed then
			onBuyRequestItemsClosed()
		else
			registerValidBuyRequestItems(params.items, params.finishSend)
		end
	elseif params.action == "refreshBuyRequest" then
		updateEvaluateOffersWindow(params.sell, true)
		showEvaluateOffersWindow()
	elseif params.action == "refreshBuyRequests" then
		updateBuyRequestPanel(nil, params.pages, params.buyRequests, params.startIndex)
	elseif params.action == "refreshMyBuyRequests" then
		updateMyBuyRequestsPanel(params.myBuyRequests)
	elseif params.action == "banList" then
		showBanListWindow(params.banList)
	end
end

function showMarketWindow()
	e_marketWindow:show()
	e_marketWindow:raise()
	e_marketWindow:focus()
	e_manageButton:setVisible(g_game.isGM())
end

function closeMarketWindow()
	e_marketWindow:hide()
end

function closeAll()
	cleanBuyTables()
	cleanSellTables()
	cleanOfferTables()
	cleanBuyRequestTables()
	cleanHistoryPanel()
	stopChooseItem()
	closeBanListWindow()
	closeBuyNowWindow()
	closeCreateSellWindow()
	closeConfirmSellWindow()
	closeEvaluateOffersWindow()
	closeMyOfferWindow()
	closeMakeOfferWindow()
	closeConfirmBuyRequestWindow()
	closeCreateBuyRequestWindow()
	closeAcceptBuyRequest()
	closeMarketWindow()
end

function refresh()
	requestBuyOffers()
	requestBuyRequests()
	requestMyBuyRequests()
	requestMySells()
	requestMyOffers()
end

function displayErrorBox(error)
	local p_errorBox = UIMessageBox.displayOkBox("MessageBox", "xf128", error)

	p_errorBox:setDestroyOnLoseFocus(true)
end

function marketFormatMoney(cents)
	if cents < 100 then
		return cents
	end

	local dollars = math.floor(cents / 100)
	local k = ""
	local divider = 1

	while dollars >= divider * 1000 do
		k = k .. "K"
		divider = divider * 1000
	end

	dollars = math.floor(dollars * 100 / divider) / 100

	local str = string.format("%." .. string.len(k) * 3 .. "f", dollars)
	local len = string.len(str)

	for i = 1, len do
		local char = string.char(string.byte(str, i))

		if char == "." then
			while i <= len do
				local char0 = string.char(string.byte(str, len))

				if char0 == "0" or char0 == "." then
					str = string.sub(str, 1, len - 1)
					len = len - 1
				else
					break
				end
			end

			break
		end
	end

	return str .. k
end

function marketFormatTime(secs)
	local hours = math.floor(secs / 3600)

	secs = secs - hours * 3600

	local minutes = math.floor(secs / 60)

	secs = secs - minutes * 60

	return string.format("%02d:%02d:%02d", hours, minutes, secs)
end

function getLevelRequiredToMakeAnOffer()
	return p_levelRequiredToMakeAnOffer
end

function startChooseItem(callback)
	if g_ui.isMouseGrabbed() then
		return
	end

	p_mouseGrabberWidget:grabMouse()

	p_mouseGrabberWidget.callback = callback

	g_mouse.pushCursor("crosshair")
	closeMarketWindow()
end

function stopChooseItem()
	if g_ui.getMouseReceiver() ~= p_mouseGrabberWidget then
		return
	end

	g_mouse.popCursor("crosshair")
	p_mouseGrabberWidget:ungrabMouse()
end

function onChooseItemMouseRelease(self, mousePosition, mouseButton)
	local item

	if mouseButton == MouseButton.Left then
		local clickedWidget = g_gameRootPanel:recursiveGetChildByPos(mousePosition, false)

		if clickedWidget then
			if clickedWidget:getClassName() == "UIMap" then
				local tile = clickedWidget:getTile(mousePosition)

				if tile then
					local thing = tile:getTopMoveThing()

					if thing and thing:isItem() then
						item = thing
					end
				end
			elseif clickedWidget:getClassName() == "UIItem" and not clickedWidget:isVirtual() then
				item = clickedWidget:getItem()
			end
		end
	end

	if p_mouseGrabberWidget.callback then
		p_mouseGrabberWidget.callback(item)

		p_mouseGrabberWidget.callback = nil
	end

	g_mouse.popCursor("crosshair")
	self:ungrabMouse()

	return true
end

function onNotificationReceive(params)
	if params.type ~= "market-sell" and params.type ~= "market-offer" and params.type ~= "market-request" then
		return
	end

	addMarketNotification(params)

	return true
end

function addMarketNotification(params)
	local widget, widgetId

	if params.type == "market-sell" or params.type == "market-request" then
		widgetId = params.type .. params.itemId
		widget = modules.game_notification.getNotification(widgetId)
	end

	if not widget then
		widget = e_styler:createWidget("MarketNotification", nil, widgetId)

		widget:child("title"):setText(params.title)
		widget:child("description"):setText(params.description)

		local item = widget:child("item")

		item:setItemId(params.itemId)

		if Item.create(params.itemId):isStackable() then
			item:setItemCount(params.itemCount)
		elseif params.itemCount > 1 then
			item:setOwnCount(params.itemCount)
		end

		widget.params = params

		modules.game_notification.addNotificationWidget(widget)
	else
		local item = widget:child("item")

		if Item.create(params.itemId):isStackable() then
			item:setItemCount(item:getItemCount() + params.itemCount)
		else
			local ownCount = item:getOwnCount()

			if ownCount == 0 then
				ownCount = 1
			end

			item:setOwnCount(ownCount + params.itemCount)
		end

		widget.params.itemCount = widget.params.itemCount + params.itemCount

		modules.game_notification.markUnreadNotification(widget)
	end
end

function updateCurrentDurations(validDurations)
	e_requestDurationComboBox:clearOptions()

	for i, duration in ipairs(validDurations) do
		e_requestDurationComboBox:addOption(duration, i)
	end

	e_sellDurationComboBox:clearOptions()

	for i, duration in ipairs(validDurations) do
		e_sellDurationComboBox:addOption(duration, i)
	end
end
