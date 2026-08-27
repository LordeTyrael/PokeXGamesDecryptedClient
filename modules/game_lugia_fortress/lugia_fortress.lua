-- chunkname: @/assets/modules/game_lugia_fortress/lugia_fortress.klua

e_opcode = AdditionalExtendedIds.LugiaFortress

local p_password = {}
local p_passwordCharsCount = 4
local p_removeRedScreen

function init()
	e_styler = g_styler:fork("lugia_fortress"):import("lugia_elevator"):import("item_overview")
	e_passwordWindow = e_styler:createWidget("PasswordWindow", g_gameRootPanel)
	e_elevatorWindow = e_styler:createWidget("ElevatorWindow", g_gameRootPanel)
	e_itemOverviewWindow = e_styler:createWidget("ItemOverviewWindow", g_gameRootPanel)
	e_guarder = guarder.new(e_passwordWindow, e_elevatorWindow, e_itemOverviewWindow)

	e_guarder:connect(g_game, "onGameEnd", offline)
	e_guarder:connect(LocalPlayer, "onPositionChange", closeAll)
	g_game.handleExtended(e_opcode, onReceiveOpCode)
	Elevator.init()
end

function terminate()
	e_guarder:destroy()
	g_game.unhandleExtended(e_opcode, onReceiveOpCode)
end

function offline()
	closeAll()
	_destroyRedScreen()
end

function closeAll()
	hide()
	hideElevatorWindow()
	Elevator.closeElevator()
	e_itemOverviewWindow:hide()
end

function show()
	e_passwordWindow:show()
	e_passwordWindow:raise()
	e_passwordWindow:focus()
end

function hide()
	e_passwordWindow:hide()
end

function onReceiveOpCode(params)
	if params.action == "password" then
		resetPassword()
		show()
	elseif params.action == "alarm-stop" then
		_destroyRedScreen()
	elseif params.action == "alarm-start" then
		local redscreen = e_styler:createWidget("RedScreen", g_game.getMapPanel())

		_turnRedScreenOn(redscreen, params.duration, params.interval)
	elseif params.action == "elevator-floors" then
		_parseElevatorFloors(params)
	elseif params.action == "show-item-museum" then
		_parseItemOverview(params)
	elseif params.action == "general-elevator" then
		Elevator.parseElevator(params)
	end
end

function updatePasswordText()
	e_passwordPanel:setText(string.rep(" * ", #p_password) .. string.rep(" _ ", p_passwordCharsCount - #p_password))
	e_resetButton:setVisible(#p_password > 0)
end

function resetPassword()
	p_password = {}

	updatePasswordText()
end

function showElevatorWindow(floor)
	floor = tonumber(floor) or 1

	for button in ivalues(e_elevatorWindow:getChildren()) do
		button:setOn(tonumber(button:getText()) == floor)
	end

	e_elevatorWindow:forwardTransitions()
	e_elevatorWindow:show()
	e_elevatorWindow:raise()
	e_elevatorWindow:focus()
end

function hideElevatorWindow()
	e_elevatorWindow:hide()
end

function onClickButton(button)
	if #p_password < p_passwordCharsCount then
		table.insert(p_password, button)
		updatePasswordText()
	end
end

function onClickOkButton()
	hide()
	g_game.sendExtended(e_opcode, "prison-enter-password", p_password)
end

function onSelectFloor(t)
	g_game.sendExtended(e_opcode, "elevator-change-floor", t)
	hideElevatorWindow()
end

function _turnRedScreenOn(widget, duration, interval)
	duration = duration or 0
	interval = interval or 500

	local animation = widget:applyAnimation("background-color", string.format("0.5s -1 alternate %ss 2", interval / 1000), OTMLNode.fromTable({
		"alpha",
		"#55000033"
	}))

	if not animation then
		lWarning("red screen animation failed")

		return
	end

	local function removeFunc()
		if not widget:isDestroyed() then
			animation:cancel()

			local transition = widget:applyTransition("background-color", "alpha", "500ms")

			transition:setFinishedCallback(function()
				widget:destroy()

				widget = nil

				e_guarder:remove(p_removeRedScreen)

				p_removeRedScreen = nil
			end)
		else
			p_removeRedScreen = nil
		end
	end

	if duration > 0 then
		p_removeRedScreen = e_guarder:scheduleEvent(removeFunc, duration)
	else
		p_removeRedScreen = e_guarder:acquire(removeFunc)
	end
end

function _destroyRedScreen()
	local mapPanel = g_game.getMapPanel()
	local widget = mapPanel:child("redscreen")

	if widget then
		if p_removeRedScreen then
			if type(p_removeRedScreen) == "function" then
				p_removeRedScreen()
			else
				p_removeRedScreen:execute()
			end
		else
			widget:destroy()
		end
	end
end

function _parseElevatorFloors(params)
	showElevatorWindow(params.currentFloor)
end

function _parseItemOverview(params)
	e_itemOverviewWindow:hide()
	e_itemOverviewWindow:setText(params.name)
	e_itemPreview:setItemId(params.datId)
	e_foundOn:setText(params.foundOn)
	e_region:setText(params.region)
	e_description:setText(params.description)

	local mousePos = g_mouse.getCursorPosition()
	local x = math.clamp(mousePos.x - e_itemOverviewWindow:getWidth() / 2, 0, g_window.getWidth() - e_itemOverviewWindow:getWidth())
	local y = math.clamp(mousePos.y - e_itemOverviewWindow:getHeight() - dpunittopixels("40sp"), 0, g_window.getHeight() - e_itemOverviewWindow:getHeight())

	e_itemOverviewWindow:move(x, y)
	e_itemOverviewWindow:show()
	e_itemOverviewWindow:raise()
end
