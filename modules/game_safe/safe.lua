-- chunkname: @/assets/modules/game_safe/safe.klua

local p_withdrawWindow, p_depositWindow, p_menu
local p_opCode = AdditionalExtendedIds.Safe
local p_lastClickedPos
local p_depositText = tr("Do you want to deposit %s dollars?")
local p_withdrawText = tr("Do you want to withdraw %s dollars?")

function init()
	e_styler = g_styler:fork("deposit")

	e_styler:import("withdraw")

	p_withdrawWindow = e_styler:createWidget("WithdrawWindow", g_gameRootPanel)
	p_depositWindow = e_styler:createWidget("DepositWindow", g_gameRootPanel)
	e_guarder = guarder.new(p_withdrawWindow, p_depositWindow)

	e_guarder:connect(g_game, "onGameEnd", closeAll)
	e_guarder:connect(g_game, "onClickUseThing", onClickUseThing)
	g_game.handleExtended(p_opCode, onReceiveOpCode)
end

function terminate()
	g_game.unhandleExtended(p_opCode, onReceiveOpCode)
	e_guarder:destroy()
end

function showWithdrawWindow(safeMoney, playerMoney)
	local moneyWidget = p_withdrawWindow:rchild("money")

	moneyWidget:setValidCharacters("0123456789")
	moneyWidget:setText(safeMoney)

	local moneyScroll = p_withdrawWindow:rchild("moneyScroll")

	moneyScroll:setMinimum(0)
	moneyScroll:setMaximum(safeMoney)
	moneyScroll:setValue(safeMoney)
	p_withdrawWindow:rchild("safeMoney"):setText(gameutil.formatCurrency(safeMoney * 100, true))
	p_withdrawWindow:rchild("playerMoney"):setText(gameutil.formatCurrency(playerMoney * 100, true))
	_formatHtml(e_withdrawValue, p_withdrawText, safeMoney)
	p_withdrawWindow:show()
	p_withdrawWindow:raise()
	p_withdrawWindow:focus()
end

function showDepositWindow(safeMoney, playerMoney)
	local moneyWidget = p_depositWindow:rchild("money")

	moneyWidget:setValidCharacters("0123456789")
	moneyWidget:setText(playerMoney)

	local moneyScroll = p_depositWindow:rchild("moneyScroll")

	moneyScroll:setMinimum(0)
	moneyScroll:setMaximum(playerMoney)
	moneyScroll:setValue(playerMoney)
	p_depositWindow:rchild("safeMoney"):setText(gameutil.formatCurrency(safeMoney * 100, true))
	p_depositWindow:rchild("playerMoney"):setText(gameutil.formatCurrency(playerMoney * 100, true))
	_formatHtml(e_depositValue, p_depositText, playerMoney)
	p_depositWindow:show()
	p_depositWindow:raise()
	p_depositWindow:focus()
end

function showMenu(safeMoney, playerMoney)
	local menu = e_styler:createWidget("PopupMenu")

	if safeMoney > 0 then
		menu:addOption(tr("Withdraw"), function()
			showWithdrawWindow(safeMoney, playerMoney)
		end)
	end

	if playerMoney > 0 then
		menu:addOption(tr("Deposit"), function()
			showDepositWindow(safeMoney, playerMoney)
		end)
	end

	menu:display(p_lastClickedPos or g_mouse.getCursorPosition())
end

function closeWithdrawWindow()
	p_withdrawWindow:hide()
end

function closeDepositWindow()
	p_depositWindow:hide()
end

function closeAll()
	closeWithdrawWindow()
	closeDepositWindow()
end

function onReceiveOpCode(params)
	if params.action == "show" then
		local safeMoney = math.floor(params.safeMoney / 100)
		local playerMoney = math.floor(params.playerMoney / 100)

		showMenu(safeMoney, playerMoney)
	end
end

function withdrawAll()
	sendWithdrawAll()
	closeWithdrawWindow()
end

function withdraw()
	local money = e_withdrawMoneyScroll:getValue()

	sendWithdraw(money)
	closeWithdrawWindow()
end

function depositAll()
	sendDepositAll()
	closeDepositWindow()
end

function deposit()
	local money = e_moneyScroll:getValue()

	sendDeposit(money)
	closeDepositWindow()
end

function sendWithdrawAll()
	g_game.sendExtended(p_opCode, "withdraw-all")
end

function sendWithdraw(money)
	local value = tonumber(money)

	if value and value > 0 then
		g_game.sendExtended(p_opCode, "withdraw", tonumber(money) * 100)
	end
end

function sendDepositAll()
	g_game.sendExtended(p_opCode, "deposit-all")
end

function sendDeposit(money)
	local value = tonumber(money)

	if value and value > 0 then
		g_game.sendExtended(p_opCode, "deposit", tonumber(money) * 100)
	end
end

function onClickUseThing(thing, mousePos)
	if thing:isAskMove() then
		p_lastClickedPos = mousePos
	end
end

function onDepositTextChange(self, text, userEdit)
	_onTextChange(self, text, userEdit, e_moneyScroll, e_depositValue, p_depositText)
end

function onWithdrawTextChange(self, text, userEdit)
	_onTextChange(self, text, userEdit, e_withdrawMoneyScroll, e_withdrawValue, p_withdrawText)
end

function _onTextChange(self, text, userEdit, scrollWidget, valueWidget, message)
	if text == "" and not userEdit then
		return
	end

	local value = tonumber(text) or 0

	if value == 0 and text:len() > 1 then
		return
	end

	scrollWidget:setValue(value)

	value = scrollWidget:getValue()

	if text == "" then
		self:setText("")
	end

	if valueWidget then
		_formatHtml(valueWidget, message, value)
	end
end

function _formatHtml(widget, message, value)
	message = gameutil.formatHtml(message, {
		"<highlight>%s</highlight>"
	}, {
		gameutil.formatCurrency(value * 100, true)
	})

	widget:setHTML("<center>" .. message .. "</center>")
end
