-- chunkname: @/assets/modules/game_shop/shop.klua

BuyTypes = {
	ClanChange = 1
}

local _internalWithdrawDiamonds, _changeWithdrawWindowState, _changePixWindowState, _getWithdrawWindowState, _getPixWindowState, _getPluralOrSingularDiamondName, _isValidCpf, _tryOn, _updateAccountDiamonds, _formatRestockType, _updateRestockTimers, _refreshPanelRestock, _refreshRestockLabels, _startRestockTicker, _stopRestockTicker, p_cachedHashes
local p_generatedImages = 0
local p_restockDeadlines = {}

function init()
	e_styler = g_styler:fork("shop")

	e_styler:import("clans")
	e_styler:import("pix")
	e_styler:import("withdraw")

	e_shopWindow = e_styler:createWidget("ShopWindow", g_gameRootPanel)
	e_pixWindow = e_styler:createWidget("PixWindow", g_gameRootPanel)
	e_withdrawWindow = e_styler:createWidget("WithdrawWindow", g_gameRootPanel)
	e_shopWindowBody = e_shopWindow:getChildById("windowBody")

	e_shopCategories:setContentWidget(e_shopWindowBody:getChildById("shopContents"))
	e_shopCategories:setStyler(e_styler)
	e_shopWindow:bindKeyPress("Tab", function()
		if not e_searchEdit:isFocused() then
			e_searchEdit:focus()
		else
			e_searchEdit:unfocus()
		end
	end)
	connect(e_shopCategories, "onSelectionChange", onChangeShopCategory)
	e_namePix:setValidCharacters("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ ")
	e_cpfPix:setValidCharacters("0123456789")

	e_marketPanel = e_styler:createWidget("ShopPanel")
	e_marketListPanel = e_marketPanel:rchild("listPanel")
	e_marketTab = e_shopCategories:addTab(tr("Market"), e_marketPanel)
	e_outfitsPanel = e_styler:createWidget("ShopPanel")
	e_outfitsListPanel = e_outfitsPanel:rchild("listPanel")
	e_outfitsTab = e_shopCategories:addTab(tr("Outfits"), e_outfitsPanel)
	e_addonsPanel = e_styler:createWidget("ShopPanel")
	e_addonsListPanel = e_addonsPanel:rchild("listPanel")
	e_addonsTab = e_shopCategories:addTab(tr("Addons"), e_addonsPanel)
	e_clansPanel = e_styler:createWidget("ShopClansPanel")
	e_chooseClanPanel = e_clansPanel:getChildById("chooseClanPanel")
	e_clansListPanel = e_chooseClanPanel:getChildById("listPanel")
	e_clanInfoPanel = e_clansPanel:getChildById("clanInfoPanel")
	e_clansTab = e_shopCategories:addTab(tr("Clans"), e_clansPanel)
	e_guarder = guarder.new(e_shopWindow, e_pixWindow)

	e_guarder:connect(g_game, "onGameShop", onGameShop)
	e_guarder:connect(g_game, "onGameEnd", offline)
	e_guarder:connect(LocalPlayer, "onChangeDiamonds", updateDiamonds)
	e_guarder:connect(modules.game_notification, "onNotificationReceive", onNotificationReceive)

	if G.shopConfs then
		for category, configs in pairs(G.shopConfs) do
			refresh(configs, category)
		end

		updateDiamonds(g_localPlayer, g_localPlayer:getDiamonds())
	end

	local settingsKey = _getOffersSettingsKey()

	p_cachedHashes = g_settings.get(settingsKey) or {}
end

function terminate()
	e_guarder:destroy()
end

function toggle()
	if e_shopWindow:isVisible() then
		hide()
	else
		show()
	end
end

function getTopMenuButton()
	return modules.game_topmenu.getButton("shopButton")
end

function getRecoverDeathButton()
	return e_recoverDeathButton
end

function show()
	refreshAccountDiamonds()
	viewAccountDiamonds(not g_account:isDiamondHidden())

	if not p_focusItemName then
		e_searchEdit:clearText()
	end

	if not G.shopConfs then
		g_game.buyGameShop({
			action = "request-open"
		})
	else
		g_game.buyGameShop({
			action = "request-update"
		})
		e_shopWindow:show()
		e_shopWindow:raise()
		e_shopWindow:focus()
		e_searchEdit:unfocus()
		getTopMenuButton():setOn(true)

		local tab = e_shopCategories:getCurrentTab()

		if tab:isOn() then
			_updateNode(_getCategoryByTab(tab))
			_removeMenuAlert()
			tab:off()
		end
	end

	_startRestockTicker()
end

function hide()
	e_shopWindow:hide()
	getTopMenuButton():setOn(false)
	hidePixWindow()
	hideWithdrawWindow()
	_stopRestockTicker()
end

function offline()
	hide()
	hidePixWindow()

	G.shopConfs = nil

	getTopMenuButton():uncheck()
end

function refresh(configs, category)
	if not G.shopConfs then
		G.shopConfs = {}
	end

	G.shopConfs[category] = configs

	e_clanInfoPanel:hide()
	e_chooseClanPanel:show()
	table.bubblesort(configs, function(a, b)
		return b.available and not a.available
	end)
	table.bubblesort(configs, function(a, b)
		return b.sale and not a.sale
	end)
	table.bubblesort(configs, function(a, b)
		return b.newOffer and not a.newOffer
	end)
	clearShop(category)

	for _, conf in ipairs(configs) do
		addShopItem(conf)
	end

	e_clansListPanel:sort(SortOrder.Ascending, function(a, b)
		return a.priority > b.priority
	end)

	if category == p_focusItemCategory then
		e_guarder:scheduleEvent(function()
			openInItem(p_focusItemName, p_focusItemCategory)

			p_focusItemName = nil
			p_focusItemCategory = nil
		end, 400)
	end
end

function updateDiamonds(player, amount, oldAmount)
	e_characterDiamondsLabel:setText(amount)
end

function clearShop(category)
	e_searchEdit:clearText()

	if category == "clans" then
		e_clansListPanel:destroyChildren()
	elseif category == "outfits" then
		e_outfitsListPanel:destroyChildren()
	elseif category == "addons" then
		e_addonsListPanel:destroyChildren()
	elseif category == "market" then
		e_marketListPanel:destroyChildren()
	end
end

function buyDiamonds()
	g_account:donate()
end

function refreshAccountDiamonds()
	local now = g_clock.seconds()

	if e_lastDiamondUpdate and now < e_lastDiamondUpdate + 60 then
		return
	end

	e_lastDiamondUpdate = now

	coroutine.try(function()
		local body, header = g_gameWeb:asyncGet("/api/account/diamonds/")
		local res = cjson.decode(body)
		local diamonds = res.diamonds

		_updateAccountDiamonds(diamonds)
	end, function(e)
		return
	end)
end

function openWithdrawWindow()
	_changeWithdrawWindowState(1)

	local req

	req = g_http:get("/api/account/diamonds/", function(status)
		if status == HttpStatus.Ok then
			local body = g_http:getBodyFromReceivedRequest(req)
			local res = cjson.decode(body)
			local diamonds = res.diamonds

			if diamonds == 0 then
				hideWithdrawWindow()
				UIMessageBox.displayOkBox("MessageBox", "xf071", tr("You don't have any diamonds on your account."))

				return
			end

			_updateAccountDiamonds(diamonds)
			finishLoadWithdrawWindow()
		else
			hideWithdrawWindow()
			UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", tr("%s (Error %d)", body, status))
		end
	end)
end

function finishLoadWithdrawWindow()
	local diamonds = g_account:getDiamonds() or 0

	e_availableDiamondsLabel:setOn(diamonds < 1)
	e_withdrawButton:setEnabled(diamonds >= 1)
	e_availableDiamondsLabel:setText(tr("Diamonds available in your account: %s", e_accountDiamondsLabel:isChecked() and e_accountDiamondsLabel.baseText or diamonds))
	_changeWithdrawWindowState(2)
end

function withdrawDiamonds()
	local amount = tonumber(e_amountWithdraw:getText()) or 0
	local character = g_game.getCharacterName()
	local world = g_game.getWorldName()
	local diamondStr = _getPluralOrSingularDiamondName(amount)
	local msg = tr("Are you sure you want to withdraw %s %s to your character %s on %s world?", amount, diamondStr, character, world:ucwords())

	if TG_INFO and TG_INFO.created_at and not TG_INFO.character then
		msg = string.format("%s\n\n%s", tr("Remember, you can only register for the Global Tournament if the required Diamonds remain in your account balance and are not withdrawn to any character."), msg)
	end

	UIMessageBox.displayYesNoBox("MessageBox", "xf128", msg, function()
		_internalWithdrawDiamonds(amount, name, e_passwordWithdraw:getText(), character, world)
	end)
end

function _getPluralOrSingularDiamondName(amount)
	return amount > 1 and tr("diamonds") or tr("diamond")
end

function _changeWithdrawWindowState(state)
	if state == 1 then
		e_withdrawLoading:setVisible(true)
		e_withdrawInfos:setVisible(false)
	elseif state == 2 then
		e_withdrawInfos:setVisible(true)
		e_withdrawLoading:setVisible(false)
		e_passwordWithdraw:clearText()
	end

	local tgWarning = e_withdrawInfos:rchild("tgWarning")

	tgWarning:setVisible(TG_INFO and TG_INFO.created_at and not TG_INFO.character)
	e_withdrawWindow:raiseActivate()

	e_withdrawWindow.windowState = state
end

function _getWithdrawWindowState()
	return e_withdrawWindow.windowState
end

function onEnterWithdrawWindow()
	local state = _getWithdrawWindowState()

	if state == 1 then
		hideWithdrawWindow()
	elseif state == 2 then
		withdrawDiamonds()
	end
end

function _internalWithdrawDiamonds(amount, name, password, character, world)
	_changeWithdrawWindowState(1)

	local credentials = {
		amount = amount,
		password = password,
		character = {
			name = character,
			server = world
		}
	}
	local req

	req = g_http:post("/api/account/withdrawdiamonds", cjson.encode(credentials), function(status, body, header)
		hideWithdrawWindow()

		if status == HttpStatus.ClientDisconnect or status == HttpStatus.OperationAborted then
			return
		end

		if status == HttpStatus.Ok then
			local diamondstr = _getPluralOrSingularDiamondName(amount)

			UIMessageBox.displayOkBox("ErrorMessageBox", "xf3a5", tr("You have successfully withdrawn %s %s.\nIt may take a few minutes for the %s to arrive.", amount, diamondstr, diamondstr))
			_updateAccountDiamonds(g_account:getDiamonds() - amount)
		elseif status == HttpStatus.BadRequest then
			UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", tr(body))
		else
			UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", tr("%s (Error %d)", body, status))
		end
	end)
end

function onNotificationReceive(params)
	if params.type ~= "account-diamonds" then
		return
	end

	function params.onClick()
		if g_game.isWatching() then
			UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", tr("You can't withdraw diamonds while watching TV."))

			return false
		end

		openWithdrawWindow()
	end

	showAccountDiamondsNotification(params)

	if params.diamonds then
		_updateAccountDiamonds(g_account:getDiamonds() + params.diamonds)
	end

	return true
end

function showAccountDiamondsNotification(params)
	local notification = modules.game_notification.addNotificationId(params.type, params.title, params.description, params.icon, params.duration, params.onClick, params.sound, params.fixed)

	notification.params = params

	notification:rchild("pin"):setMarginRight("-6sp")
end

function openPixWindow()
	local settingsHash = g_account:getSettingsHash()

	e_namePix:setChecked(g_settings.getBoolean("hide-pix-name" .. settingsHash))
	e_cpfPix:setChecked(g_settings.getBoolean("hide-pix-cpf" .. settingsHash))

	local ignoreMessage = g_settings.get("pix-ignore-message-account-" .. settingsHash, false)

	if g_app.getLanguage() ~= "pt-BR" and not ignoreMessage then
		UIMessageBox.displayOkBox("MessageBox", "xf071", tr("This method is only available for people in Brazil."))
	end

	e_namePix:setText(g_settings.get("pix-name-account-" .. settingsHash, ""))
	e_cpfPix:setText(g_settings.get("pix-cpf-account-" .. settingsHash, ""))
	_changePixWindowState(3)
end

function hidePixWindow()
	e_pixWindow:setVisible(false)
end

function hideWithdrawWindow()
	e_withdrawWindow:setVisible(false)
end

function generateQrCode()
	local name = e_namePix:getText()

	if name == "" then
		local errorBox = UIMessageBox.displayOkBox("MessageBox", "xf071", tr("Insert a valid name."))

		errorBox:setDestroyOnLoseFocus(true)

		return
	end

	local cpf = e_cpfPix:getText()
	local valid, error = _isValidCpf(cpf)

	if not valid then
		local errorBox = UIMessageBox.displayOkBox("MessageBox", "xf071", error)

		errorBox:setDestroyOnLoseFocus(true)

		return
	end

	local amount = tonumber(e_pixAmount:getText())

	if not amount or amount < 20 or amount > 10000 then
		local errorBox = UIMessageBox.displayOkBox("MessageBox", "xf071", tr("Amount must be between 20 and 10000 reais."))

		errorBox:setDestroyOnLoseFocus(true)

		return
	end

	local settingsHash = g_account:getSettingsHash()
	local showName = name
	local hideName = g_settings.getBoolean("hide-pix-name" .. settingsHash)

	if hideName then
		local firstName = string.match(name, "(%w+)(.+)"):ucwords()

		showName = firstName .. " " .. string.gsub(string.gsub(showName, firstName, ""), "%w", "*")
	end

	local showCpf = string.format("%s.%s.%s-%s", cpf:sub(1, 3), cpf:sub(4, 6), cpf:sub(7, 9), cpf:sub(10, 11))
	local hideCpf = g_settings.getBoolean("hide-pix-cpf" .. settingsHash)

	if hideCpf then
		showCpf = string.gsub(string.sub(showCpf, 1, 11), "%d", "*") .. string.sub(showCpf, 12, 14)
	end

	local diamondAmount = amount
	local bonus = ""

	if diamondAmount >= 100 and diamondAmount < 150 then
		diamondAmount = diamondAmount + diamondAmount * 0.05
		bonus = tr("(Bonus: %s%%)", 5)
	elseif diamondAmount >= 150 and diamondAmount < 200 then
		diamondAmount = diamondAmount + diamondAmount * 0.1
		bonus = tr("(Bonus: %s%%)", 10)
	elseif diamondAmount >= 200 and diamondAmount < 400 then
		diamondAmount = amount + diamondAmount * 0.15
		bonus = tr("(Bonus: %s%%)", 15)
	elseif diamondAmount >= 400 then
		diamondAmount = diamondAmount + diamondAmount * 0.2
		bonus = tr("(Bonus: %s%%)", 20)
	end

	UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Is this information correct?\nName: %s\nCPF: %s\nPrice: %s\nTotal Diamonds: %s %s", showName, showCpf, amount, math.floor(diamondAmount), bonus), function()
		local settingsHash = g_account:getSettingsHash()

		g_settings.set("pix-name-account-" .. settingsHash, name)
		g_settings.set("pix-cpf-account-" .. settingsHash, cpf)
		g_settings.set("pix-ignore-message-account-" .. settingsHash, true)

		name = name:gsub(" ", "%%20")

		buyDiamondWithPix(name, cpf, amount)
	end)
end

function hideCpf(self)
	local isChecked = self:isChecked()
	local state = not isChecked

	e_cpfPix:setChecked(state)
	g_settings.set("hide-pix-cpf" .. g_account:getSettingsHash(), state)
end

function hideName(self)
	local isChecked = self:isChecked()
	local state = not isChecked

	e_namePix:setChecked(state)
	g_settings.set("hide-pix-name" .. g_account:getSettingsHash(), state)
end

function _isValidCpf(cpf)
	local validate = valua:new().type("string").valid_cpf()

	return validate(cpf)
end

function _changePixWindowState(state)
	e_pixWindow:raiseActivate()

	e_pixWindow.windowState = state

	if state == 1 then
		e_pixLoad:setVisible(true)
		e_pixQRCode:setVisible(false)
		e_pixCopyPasteLabel:setVisible(false)
		e_pixQRCodeWidget:setVisible(true)
		e_pixInformationLabel:setVisible(false)
		e_pixQRCode:setSize("128sp 128sp")
		e_pixWindow:setSize("400sp 310sp")
	elseif state == 2 then
		e_pixLoad:setVisible(false)
		e_pixQRCode:setVisible(true)
		e_pixQRCodeWidget:setVisible(true)
		e_pixInformationLabel:setVisible(false)
		e_pixCopyPasteLabel:setVisible(true)
		e_pixQRCode:setSize("256sp 256sp")
		e_pixWindow:setSize("400sp 470sp")
	elseif state == 3 then
		e_pixLoad:setVisible(false)
		e_pixQRCode:setVisible(false)
		e_pixCopyPasteLabel:setVisible(false)
		e_pixQRCodeWidget:setVisible(false)
		e_pixInformationLabel:setVisible(true)
		e_pixQRCode:setSize("256sp 256sp")
		e_pixWindow:setSize("450sp 510sp")
	end
end

function copyPix(self)
	g_window.setClipboardText(e_pixCopyPaste:getText())
	displayFadeMessage(tr("Pix code copied!"), self:getPosition())
end

function _getPixWindowState()
	return e_pixWindow.windowState
end

function onEnterPixWindow()
	local state = _getPixWindowState()

	if state == 3 then
		generateQrCode()
	elseif state == 2 then
		hidePixWindow()
	end

	return true
end

function onEscapePixWindow()
	local state = _getPixWindowState()

	if state ~= 1 then
		hidePixWindow()
	end

	return true
end

function buyDiamondWithPix(name, cpf, amount)
	local options = "version=%s&name=%s&cpf=%s&value=%s&reference=g001-%s&company=payrapido_pxg&description=%s"
	local account = g_account:getNumber()
	local character = g_game.getCharacterName()
	local description = tr("Diamonds for character %s.", character)

	options = options:format("2", name:lower(), cpf, amount, account, description)

	e_pixQRCodeWidget:setVisible(true)
	e_pixInformationLabel:setVisible(false)
	e_pixMessageWidget:setVisible(false)
	_changePixWindowState(1)

	local http = ProtocolHttp.create()

	http:setRequestHeaderField("Content-Type", "application/x-www-form-urlencoded")
	http:setRequestHeaderField("Connection", "close")
	http:connect("www.payrapido.com.br", 443, true)

	p_generatedImages = p_generatedImages + 1

	local ref = "/mydata/pix-" .. account .. "-" .. p_generatedImages .. ".png"
	local req

	req = http:post("gerencianetqrcode", options, function(status, body, header)
		if status == HttpStatus.Ok then
			body = http:getBodyFromReceivedRequest(req)
			header = http:getHeadersFromReceivedRequest(req)
			body = cjson.decode(body)

			local image = body.imagemQrcode

			image = image:gsub("data:image/png;base64,", "")
			image = g_crypt.base64Decode(image)

			e_pixQRCode:setImageData(ref, image)
			e_pixCopyPaste:setText(body.qrcode)
			_changePixWindowState(2)
			e_pixMessageWidget:setVisible(true)
		else
			UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", tr("%s (Error %d)", body, status))
			hidePixWindow()
		end
	end)
end

function viewClan(button, conf)
	if not button then
		e_clanInfoPanel:hide()
		e_chooseClanPanel:show()
	else
		local name = string.capitalize(conf.id)

		e_clanInfoPanel:getChildById("clanImage"):setImageSource("/assets/images_ui/game/shop/" .. conf.id)
		e_clanInfoPanel:getChildById("clanName"):setText(string.capitalize(conf.id))
		e_clanInfoPanel:getChildById("clanDesc"):setText(conf.desc)

		local buttonList = e_clanInfoPanel:getChildById("buttonList")

		buttonList:destroyChildren()

		local bname = name .. " - Rank " .. tostring(conf.offerRank)
		local conf = {
			action = "clan",
			id = conf.id,
			name = bname,
			price = conf.price,
			server = {
				id = conf.id
			},
			icon = "/assets/images_ui/game/clans/" .. conf.id,
			available = conf.available,
			tooltip = conf.tooltip,
			sale = conf.sale,
			newOffer = conf.newOffer,
			oldPrice = conf.oldPrice,
			expiration = conf.expiration,
			activeClanName = conf.activeClanName
		}

		addShopButton(conf, buttonList)
		e_chooseClanPanel:hide()
		e_clanInfoPanel:show()
	end
end

function addShopItem(conf)
	if conf.category == "clans" then
		addClanButton(conf, e_clansListPanel)
	elseif conf.category == "outfits" then
		addShopButton(conf, e_outfitsListPanel)
	elseif conf.category == "addons" then
		addShopButton(conf, e_addonsListPanel)
	elseif conf.category == "market" then
		addShopButton(conf, e_marketListPanel)
	elseif conf.category == "clanrank" then
		addShopButton(conf, e_clanInfoPanel:getChildById("buttonList"))
	else
		lError("unknown shop category " .. conf.category)

		return
	end
end

function openInItem(name, category)
	local tab = _getTabByCategory(category)

	if not tab then
		return
	end

	if not G.shopConfs or not G.shopConfs[category] then
		p_focusItemName = name
		p_focusItemCategory = category

		show()

		return
	end

	show()
	e_shopCategories:selectTab(tab)
	e_searchEdit:setText(name)
end

function onGameShop(confs, category)
	if category == "categories-hashes" then
		_updateHashes(confs)
	elseif category == "update-available" then
		_updateAvailable(confs)
	elseif category == "restock-timers" then
		_updateRestockTimers(confs)
	else
		if confs.open then
			show()
		end

		refresh(confs, category)
	end
end

function onOutfitHover(creatureBox)
	if not creatureBox.isWalking then
		creatureBox:setForceAnimateWalkAlways(true, 600)

		creatureBox.isWalking = true
	else
		creatureBox:setForceAnimateWalkAlways(false, 600)

		creatureBox.isWalking = false

		creatureBox:setDirection(Directions.South)
	end
end

function onOutfitClick(creatureBox)
	local direction = creatureBox:getDirection()
	local nextDirection = direction + 1

	if nextDirection > 3 then
		nextDirection = 0
	end

	creatureBox:setDirection(nextDirection)
end

function buy(action)
	if not action.noConfirmation and g_localPlayer:getDiamonds() < action.price then
		g_game.displayErrorBox(tr("You don't have enough diamonds."), true)
	elseif action.action == "change_name" then
		changeName()
	elseif action.noConfirmation then
		g_game.buyGameShop(action)
	else
		local function callback()
			g_game.buyGameShop(action)
		end

		if action.pokemonName then
			local message

			if action.priceDollar then
				message = tr("Are you sure that you want to buy %s for %s for %s diamonds and %s (%s dollars)?", action.itemName, action.pokemonName, action.price, gameutil.formatThousands(action.priceDollar), tr(action.priceDollar))
			else
				message = tr("Are you sure that you want to buy %s for %s for %s diamonds?", action.itemName, action.pokemonName, action.price)
			end

			UIMessageBox.displayYesNoBox("MessageBox", "xf128", message, callback)
		elseif action.activeClanName then
			UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure that you want to change from clan %s to %s for %s diamonds?", action.activeClanName:ucwords(), action.name, action.price), callback)
		elseif action.action == "vip" and modules.game_community.shouldSeeReferralWindow(true) then
			modules.game_community.showReferralWindow(true)
		else
			local message

			if action.priceDollar then
				message = tr("Are you sure that you want to buy %s for %s diamonds and %s (%s dollars)?", action.name, action.price, gameutil.formatThousands(action.priceDollar), tr(action.priceDollar))
			else
				message = tr("Are you sure that you want to buy %s for %s diamonds?", action.name, action.price)
			end

			UIMessageBox.displayYesNoBox("MessageBox", "xf128", message, callback)
		end
	end
end

function addShopButton(conf, panel)
	local id = string.format("%s-%s", conf.category, conf.server and conf.server.name or conf.name)
	local button = e_styler:createWidget("ShopItemBoxPlaceholder", panel, id)

	button.conf = conf
	button.searchText = string.format("%s-%s", conf.name:utf8lower(), string.utf8lower(conf.tooltip or ""))

	return button
end

function addClanButton(conf, panel)
	local button = e_styler:createWidget("ClanItemBox", panel)

	button.priority = 1

	local clanImageStatus = button:rchild("clanStatus")

	if conf.isActiveClan then
		button.priority = 3

		clanImageStatus:show()
	end

	if conf.isInactiveClan then
		button.priority = 2

		clanImageStatus:change()
		clanImageStatus:show()
	end

	local itemHolder = button:getChildById("holder")
	local iconWidget = itemHolder:getChildById("icon")
	local clanNameWidget = itemHolder:getChildById("name")
	local buyButton = button:rchild("buyButton")
	local iconSource = "/assets/images_ui/game/clans/" .. conf.id

	iconWidget:setIconSource(iconSource)
	iconWidget:show()

	local clanName = string.capitalize(conf.id)

	clanNameWidget:setText(clanName)

	button.name = conf.id

	itemHolder:child("name"):setTextOffset("0sp 25sp")
	buyButton:setText(tr("View"))
	connect(button, "onClick", function()
		button:uncheck()
	end)
	connect(buyButton, "onClick", function()
		viewClan(button, conf)
	end)
end

function updateShopButton(conf, panel)
	local id = string.format("%s-%s", conf.category, conf.server and conf.server.name or conf.name)
	local button = panel:rchild(id)

	if not button then
		return
	end

	table.append(button.conf, conf)

	local updatedConf = button.conf

	button:setChanged(not updatedConf.available)

	if updatedConf.tooltip then
		button:setTooltip(updatedConf.tooltip)
	end
end

function changeName()
	local function ok(v)
		v = v:lower():ucwords()

		g_game.buyGameShop({
			action = "changeName",
			name = v
		})
	end

	local inputBox = UIInputBox.displayTextInputBox("InputBox", tr("Change your name"), tr("Type a new name for your character"), ok, nil)

	inputBox:setDestroyOnLoseFocus(true)
end

function onSearchTextChange(text)
	text = text:utf8lower()

	for _, child in ipairs(e_shopCategories:getContentWidget():getFocusedChild():rchild("listPanel"):getChildren()) do
		local name = child.searchText or child:rchild("name"):getText():utf8lower()

		child:setVisible(name:find(text, nil, true))
	end
end

function onShopItemFirstDraw(self)
	self:mergeStyle(e_styler:getStyle("ShopItemBox"))
	self:setLayoutUpdatesEnabled(false)

	local dummyItemBox = e_styler:createWidget("ShopItemBox")

	dummyItemBox:getLayout():disableUpdates()

	for child in ivalues(dummyItemBox:getChildren()) do
		child:setParent(self, true)
	end

	dummyItemBox:destroy()
	_setupShopButton(self)
	self:setLayoutUpdatesEnabled(true)
end

function _setupShopButton(button)
	local conf = button.conf

	if not conf then
		return
	end

	local infoPanel = button:child("infoPanel")
	local infoHolder = infoPanel:child("infoHolder")
	local itemHolder = button:getChildById("holder")
	local statusButton = button:child("statusButton")
	local statusLabel = statusButton:getChildById("statusLabel")

	itemHolder:child("name"):setText(conf.name)

	local buyButton = button:rchild("buyButton")
	local tryOnButton = button:rchild("tryOnButton")

	buyButton:setChecked(conf.category == "addons" or conf.category == "outfits")
	tryOnButton:setChecked(conf.category == "addons" or conf.category == "outfits")
	statusButton:setVisible(conf.soldOut)
	button:setCustomState("soldOut", conf.soldOut)
	button:setCustomState("purchased", conf.purchased)
	infoPanel:setVisible(not conf.soldOut)

	if conf.soldOut then
		statusButton:setChecked(conf.purchased)

		if conf.restockType then
			statusLabel:setText(string.format(statusLabel.baseText, _formatRestockType(conf.restockType)))
		end
	end

	local priceLabel = infoHolder:getChildById("price")

	if priceLabel and not conf.soldOut then
		local oldPriceLabel = infoHolder:getChildById("oldPrice")

		if conf.oldPrice then
			oldPriceLabel:setText(conf.oldPrice)
			oldPriceLabel:setChanged(true)
			priceLabel:setText(conf.price)
		end

		local dollarImage = infoHolder:getChildById("dollarImage")
		local dollarPriceLabel = infoHolder:getChildById("dollarPrice")

		if conf.priceDollar then
			dollarPriceLabel:setText(gameutil.formatThousands(conf.priceDollar))
			dollarPriceLabel:setVisible(true)
			dollarImage:setVisible(true)
			dollarImage:setChanged(conf.price == 0)
		else
			dollarPriceLabel:setVisible(false)
			dollarImage:setVisible(false)
		end

		local showDiamondPrice = true

		if conf.price == 0 then
			if conf.priceDollar then
				showDiamondPrice = false
			else
				priceLabel:setText(tr("FREE"))
				priceLabel:check()
			end
		else
			priceLabel:setText(conf.price)
		end

		priceLabel:setVisible(showDiamondPrice)
		oldPriceLabel:setVisible(showDiamondPrice)
		infoHolder:getChildById("image"):setVisible(showDiamondPrice)
	end

	if conf.icon and conf.icon ~= "" then
		local iconpath

		if string.sub(conf.icon, 1, 1) == "/" then
			iconpath = conf.icon
		else
			iconpath = "/assets/images_ui/game/shop/stuff/" .. conf.icon
		end

		local iconWidget = itemHolder:getChildById("icon")

		iconWidget:show()
		iconWidget:setIconSource(iconpath)
	end

	if conf.tooltip then
		button:setTooltip(conf.tooltip)
	end

	if conf.outfit then
		local outfitWidget = itemHolder:getChildById("outfit")

		outfitWidget:show()
		outfitWidget:setOutfit(conf.outfit)
		connect(outfitWidget, "onHoverChange", function(widget, hovered)
			onOutfitHover(widget)
		end)
		connect(outfitWidget, "onClick", function(widget)
			onOutfitClick(widget)
		end)
	end

	if conf.itemId or conf.showId then
		local itemWidget = itemHolder:getChildById("item")

		itemWidget:show()
		itemWidget:setItemId(conf.showId or conf.itemId)
	end

	if conf.sale or conf.newOffer then
		local saleWidget = itemHolder:getChildById("sale")

		saleWidget:show()
		saleWidget:setChanged(conf.newOffer and not conf.sale)
		saleWidget:setChecked(conf.season)

		if conf.season then
			local date = os.date("*t", conf.season)

			saleWidget:setTooltip(tr("Offer expires on %02d/%02d/%04d at %02d:%02d", date.day, date.month, date.year, date.hour, date.min))
		elseif conf.expiration then
			local date = os.date("*t", conf.expiration)

			saleWidget:setTooltip(tr("Sale expires on %02d/%02d/%04d at %02d:%02d", date.day, date.month, date.year, date.hour, date.min))
		else
			saleWidget:setPhantom(true)
		end
	end

	local buyConfs = {
		action = conf.action,
		name = conf.name,
		pokemonName = conf.pokemonName,
		price = conf.price,
		priceDollar = conf.priceDollar,
		activeClanName = conf.activeClanName,
		noConfirmation = conf.noConfirmation
	}

	if conf.pokemonName then
		buyConfs.itemName = conf.name
	end

	if conf.server then
		table.append(buyConfs, conf.server)
	end

	connect(buyButton, "onClick", function(self)
		if conf.available then
			buy(buyConfs)
		else
			g_game.displayErrorBox(tr("You cannot buy this."), true)
		end
	end)

	if tryOnButton:isChecked() then
		connect(tryOnButton, "onClick", function(self)
			if conf.available then
				_tryOn(conf.category, conf.name, conf.server)
			else
				g_game.displayErrorBox(tr("You cannot try this on."), true)
			end
		end)
	end

	button:setChanged(not conf.available)
end

function _getPanelByCategory(category)
	if category == "clans" then
		return e_clansListPanel
	elseif category == "outfits" then
		return e_outfitsListPanel
	elseif category == "addons" then
		return e_addonsListPanel
	elseif category == "market" then
		return e_marketListPanel
	end
end

function _getTabByCategory(category)
	if category == "clans" then
		return e_clansTab
	elseif category == "outfits" then
		return e_outfitsTab
	elseif category == "addons" then
		return e_addonsTab
	elseif category == "market" then
		return e_marketTab
	end
end

function _getCategoryByTab(tab)
	if tab == e_clansTab then
		return "clans"
	elseif tab == e_outfitsTab then
		return "outfits"
	elseif tab == e_addonsTab then
		return "addons"
	elseif tab == e_marketTab then
		return "market"
	end
end

function _updateNode(category)
	local settingsKey = _getOffersSettingsKey()
	local node = g_settings.get(settingsKey) or {}

	node[category] = p_cachedHashes[category]

	g_settings.set(settingsKey, node)
end

function onChangeShopCategory(tabBar, tab)
	if not e_shopWindow:isVisible() then
		return
	end

	local category = _getCategoryByTab(tab)

	_updateNode(category)
	_removeMenuAlert()
	tab:off()
end

function _removeMenuAlert()
	if not getTopMenuButton():isChecked() then
		return
	end

	local settingsKey = _getOffersSettingsKey()
	local node = g_settings.get(settingsKey) or {}
	local removeMenuAlert = true

	for cat, info in pairs(p_cachedHashes) do
		if cat ~= "sale" and cat ~= "currentSeason" and node[cat] ~= info then
			removeMenuAlert = false

			break
		end
	end

	if removeMenuAlert then
		modules.game_topmenu.deactivateIcon(getTopMenuButton())
	end
end

function _addAlert(cat)
	local panel = _getTabByCategory(cat)

	if not panel then
		return
	end

	if not getTopMenuButton():isChecked() then
		e_shopCategories:selectTab(panel)
	end

	modules.game_topmenu.activateIcon(getTopMenuButton())
	panel:on()
end

function _updateHashes(confs)
	local settingsKey = _getOffersSettingsKey()
	local node = g_settings.get(settingsKey)

	if not node or table.empty(node) then
		g_settings.set(settingsKey, confs)

		return
	end

	if not confs.sale and node.sale then
		_removeMenuAlert()
		g_settings.set(settingsKey, confs)

		return
	end

	if not confs.currentSeason and node.currentSeason then
		_removeMenuAlert()
		g_settings.set(settingsKey, confs)

		return
	end

	node.currentSeason = confs.currentSeason
	node.sale = confs.sale

	g_settings.set(settingsKey, node)

	for cat, info in pairs(confs) do
		if not node[cat] or node[cat] ~= info then
			_addAlert(cat)

			p_cachedHashes[cat] = info
		end
	end
end

function _getOffersSettingsKey()
	local settingsKey = "diamondshop-offers"

	if g_app.hasStartupOption("-test-server") then
		settingsKey = settingsKey .. "-test"
	end

	return settingsKey
end

function _updateAvailable(confs)
	for conf in ivalues(confs) do
		if conf.category == "outfits" then
			updateShopButton(conf, e_outfitsListPanel)
		elseif conf.category == "addons" then
			updateShopButton(conf, e_addonsListPanel)
		elseif conf.category == "market" then
			updateShopButton(conf, e_marketListPanel)
		end
	end
end

function _tryOn(category, name, server)
	g_game.buyGameShop({
		action = "try-on-item",
		category = category,
		name = server and server.name or name,
		itemId = server and server.itemId
	})
	hide()
end

function viewAccountDiamonds(viewDiamonds, fromUser)
	if viewDiamonds then
		e_viewAccountDiamondsButton:uncheck()
		e_accountDiamondsLabel:uncheck()
		e_accountDiamondsLabel:setText(g_account:getDiamonds() or 0)
	else
		e_viewAccountDiamondsButton:check()
		e_accountDiamondsLabel:check()
		e_accountDiamondsLabel:setText(e_accountDiamondsLabel.baseText)
	end

	if fromUser then
		g_account:setDiamondHidden(not viewDiamonds)
	end
end

function _updateAccountDiamonds(amount)
	g_account.diamonds = amount

	if e_accountDiamondsLabel and not e_accountDiamondsLabel:isChecked() then
		e_accountDiamondsLabel:setText(amount)
	end
end

function _formatRestockType(restockType)
	local deadline = p_restockDeadlines and p_restockDeadlines[restockType]

	if not deadline then
		return tr("a few moments")
	end

	local remaining = deadline - g_clock.seconds()

	if remaining <= 0 then
		return tr("a few moments")
	end

	return gameutil.convertTimeShort(remaining)
end

function _updateRestockTimers(timers)
	local now = g_clock.seconds()

	for restockType, timeRemaining in pairs(timers) do
		p_restockDeadlines[restockType] = now + timeRemaining
	end

	_refreshRestockLabels()
	_startRestockTicker()
end

function _refreshPanelRestock(panel)
	for button in ivalues(panel:getChildren()) do
		local conf = button.conf

		if conf and conf.soldOut and conf.restockType then
			local statusButton = button:child("statusButton")

			if statusButton then
				local label = statusButton:getChildById("statusLabel")
				local text = string.format(label.baseText, _formatRestockType(conf.restockType))

				label:setText(text)
			end
		end
	end
end

function _refreshRestockLabels()
	_refreshPanelRestock(e_marketListPanel)
	_refreshPanelRestock(e_outfitsListPanel)
	_refreshPanelRestock(e_addonsListPanel)
end

function _startRestockTicker()
	e_guarder:recycleEvent("shop-restock-ticker", _refreshRestockLabels, 1000)
end

function _stopRestockTicker()
	e_guarder:release("shop-restock-ticker")
end
