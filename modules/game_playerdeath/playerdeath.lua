-- chunkname: @/assets/modules/game_playerdeath/playerdeath.klua

local p_opcode = AdditionalExtendedIds.RecoverDeath
local p_deaths, p_currentDeath, p_blessInfos

function init()
	e_styler = g_styler:fork("deathwindow")

	e_styler:import("recoverdeath")

	e_deathWindow = e_styler:createWidget("DeathWindow", g_gameRootPanel)
	e_recoverDeathWindow = e_styler:createWidget("RecoverDeathWindow", g_gameRootPanel)
	e_blessPanel = e_recoverDeathWindow:rchild("blessPanel")
	e_explanationLabel = e_recoverDeathWindow:rchild("explanationLabel")
	e_recoverLabel = e_recoverDeathWindow:rchild("recoverLabel")
	e_recoverButton = e_recoverDeathWindow:rchild("recover")

	connect(e_blessPanel, "onChildFocusChange", _onChangeBlessSelected)

	e_guarder = guarder.new(e_deathWindow, e_recoverDeathWindow)

	e_guarder:connect(g_game, "onDeath", display)
	e_guarder:connect(g_game, "onGameEnd", hide)
	g_game.handleExtended(p_opcode, _onReceiveOpCode)
end

function terminate()
	e_guarder:destroy()
	g_game.unhandleExtended(p_opcode, _onReceiveOpCode)
end

function display()
	displayDeadMessage()
	openWindow()
end

function hide()
	e_deathWindow:hide()
	e_recoverDeathWindow:hide()
	modules.game_topmenu.deactivateIcon("shopButton")
	modules.game_shop.getRecoverDeathButton():hide()
	modules.game_shop.getRecoverDeathButton():uncheck()
end

function displayDeadMessage()
	local advanceLabel = g_gameRootPanel:recursiveGetChildById("middleCenterLabel")

	if advanceLabel:isVisible() then
		return
	end

	modules.game_textmessage.displayGameMessage(tr("You fainted") .. ".")
end

function openWindow()
	e_deathWindow:show()
	e_deathWindow:raise()
	e_deathWindow:focus()
end

function openRecoverDeathWindow()
	e_recoverDeathWindow:raiseActivate()

	if p_currentDeath then
		g_settings.setNumber(string.format("recoverdeath-%s", g_crypt.encrypt(g_game.getCharacterName())), p_currentDeath.timestamp)
		modules.game_topmenu.deactivateIcon("shopButton")
		modules.game_shop.getRecoverDeathButton():uncheck()
	end
end

function onOkClicked()
	modules.menu_game.relogin()
	hide()
end

function onCancelClicked()
	g_game.safeLogout()
	hide()
end

function _onReceiveOpCode(params)
	local action = params.action

	if action == "available-deaths" then
		local deaths = params.deaths

		updateDeaths(deaths)
	elseif action == "recover-prices" then
		local infos = params.infos

		updateOffers(infos)
	end
end

function updateDeaths(deaths)
	p_deaths = deaths

	if table.empty(deaths) then
		e_recoverDeathWindow:hide()
		modules.game_topmenu.deactivateIcon("shopButton")
		modules.game_shop.getRecoverDeathButton():hide()
		modules.game_shop.getRecoverDeathButton():uncheck()

		return
	end

	local death = deaths[1]

	e_explanationLabel:setText(string.format(e_explanationLabel.baseText, tr(death.expLost)))

	p_currentDeath = death

	local currentDeathBless = p_blessInfos[death.bless]

	for child in ivalues(e_blessPanel:getChildren()) do
		local enabled = not currentDeathBless or child.blessInfo.expLoss < currentDeathBless.expLoss

		child:setEnabled(enabled)

		local info = child.blessInfo
		local priceWidget = child:rchild("price")
		local cashWidget = child:rchild("cash")

		if enabled and currentDeathBless then
			priceWidget:setText(info.price.diamond - currentDeathBless.price.diamond)

			if info.price.dollar then
				cashWidget:setText(string.format("+ %dK", (info.price.dollar - (currentDeathBless.price.dollar or 0)) / 1000))
				cashWidget:show()
			else
				cashWidget:clearText()
				cashWidget:hide()
			end
		else
			priceWidget:setText(info.price.diamond)

			if info.price.dollar then
				cashWidget:setText(string.format("+ %dK", info.price.dollar / 1000))
				cashWidget:show()
			else
				cashWidget:clearText()
				cashWidget:hide()
			end
		end
	end

	local lastTimestamp = g_settings.getNumber(string.format("recoverdeath-%s", g_crypt.encrypt(g_game.getCharacterName())), 0)

	if lastTimestamp < death.timestamp and g_localPlayer:getLevel() > 150 and death.bless == "none" then
		modules.game_topmenu.activateIcon("shopButton")
		modules.game_shop.getRecoverDeathButton():check()
	end

	modules.game_shop.getRecoverDeathButton():show()
end

function updateOffers(infos)
	p_blessInfos = infos

	local currentDeathBless

	if p_currentDeath then
		currentDeathBless = p_blessInfos[p_currentDeath.bless]
	end

	e_blessPanel:destroyChildren()

	for blessType, info in pairs(infos) do
		local blessButton = e_styler:createWidget("RecoverDeathButton", e_blessPanel)

		info.name = blessType
		blessButton.blessInfo = info

		local nameWidget = blessButton:rchild("name")

		if blessType == "basic" then
			nameWidget:setText("Bless")
		else
			nameWidget:setText(string.format("Bless %s", blessType:ucwords()))
		end

		local iconWidget = blessButton:rchild("icon")
		local iconPath = "/assets/images_ui/game/shop/stuff/bless"

		if blessType ~= "basic" then
			iconPath = iconPath .. blessType:sub(1, 1)
		end

		iconWidget:setIconSource(iconPath)

		local enabled = not currentDeathBless or info.expLoss < currentDeathBless.expLoss

		blessButton:setEnabled(enabled)

		local priceWidget = blessButton:rchild("price")
		local cashWidget = blessButton:rchild("cash")

		if enabled and currentDeathBless then
			priceWidget:setText(info.price.diamond - currentDeathBless.price.diamond)

			if info.price.dollar then
				cashWidget:setText(info.price.dollar - (currentDeathBless.price.dollar or 0))
				cashWidget:show()
			else
				cashWidget:clearText()
				cashWidget:hide()
			end
		else
			priceWidget:setText(info.price.diamond)

			if info.price.dollar then
				cashWidget:setText(info.price.dollar)
				cashWidget:show()
			else
				cashWidget:clearText()
				cashWidget:hide()
			end
		end
	end

	e_blessPanel:sort(SortOrder.Ascending, function(a, b)
		return a.blessInfo.price.diamond < b.blessInfo.price.diamond
	end)
end

function _onChangeBlessSelected(self, focusedChild, unfocusedChild, reason)
	if not focusedChild then
		e_recoverButton:disable()
		e_recoverLabel:off()
		e_recoverLabel:clearText()
	else
		e_recoverButton:enable()
		e_recoverLabel:on()

		local expLost = p_currentDeath.expLost
		local currentBlessInfo = p_blessInfos[p_currentDeath.bless]
		local newBlessInfo = focusedChild.blessInfo
		local newExpLost = expLost * newBlessInfo.expLoss
		local newBlessName = newBlessInfo.name == "basic" and "Bless" or string.format("Bless %s", newBlessInfo.name:ucwords())

		if currentBlessInfo then
			newExpLost = expLost / currentBlessInfo.expLoss * newBlessInfo.expLoss
		end

		local restoredExp = expLost - newExpLost

		e_recoverLabel:setText(string.format(e_recoverLabel.baseText, newBlessName, newBlessName, tr(math.floor(restoredExp))))
	end
end

function requestRecover()
	local blessSelected = e_blessPanel:getFocusedChild()

	if not blessSelected then
		return
	end

	g_game.sendExtended(p_opcode, "recover-death", p_currentDeath.timestamp, blessSelected.blessInfo.name)
end
