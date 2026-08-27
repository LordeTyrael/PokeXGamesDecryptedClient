-- chunkname: @/assets/modules/game_house_floor/house_floor.klua

local p_opCode = AdditionalExtendedIds.HouseFloor
local p_window, p_windowBody, p_currentBuilderId, p_currentGroundFloorId

function init()
	g_game.handleExtended(p_opCode, onReceiveOpCode)

	e_styler = g_styler:fork("house_floor")
	p_window = e_styler:createWidget("HouseFloorWindow", g_gameRootPanel)
	p_windowBody = p_window:getChildById("windowBody")
	e_guarder = guarder.new(p_window)

	e_guarder:connect(g_game, "onGameEnd", closeAll)

	p_polls = {}
end

function terminate()
	g_game.unhandleExtended(p_opCode, onReceiveOpCode)
	closeAll()
	e_guarder:destroy()
end

function onReceiveOpCode(params)
	if params.action == "open" then
		showWindow(params.ground, params.builderId, params.grounds)
	end
end

function showWindow(ground, builderId, grounds)
	p_currentBuilderId = builderId
	p_currentGroundFloorId = 1

	local items = p_windowBody:getChildById("items")

	items:destroyChildren()

	for i = 1, #grounds do
		local item = e_styler:createWidget("FloorItem", items)

		item:setItemId(grounds[i])
		connect(item, "onClick", function()
			p_currentGroundFloorId = i
		end)
	end

	p_window:show()
	p_window:raise()
	p_window:focus()
end

function closeWindow()
	p_window:hide()
end

function closeAll()
	closeWindow()
end

function requestViewFloor()
	g_game.sendExtended(p_opCode, "viewGround", p_currentBuilderId, p_currentGroundFloorId)
end

function requestChangeFloor()
	local function yesFunc()
		g_game.sendExtended(p_opCode, "changeGround", p_currentBuilderId, p_currentGroundFloorId)
		closeWindow()
	end

	local msgBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to choose this floor? If your house has two or more different floor patterns, you will need to use more than one Builder Kit."), yesFunc)

	msgBox:setDestroyOnLoseFocus(true)
end

function requestResetFloor()
	local function yesFunc()
		g_game.sendExtended(p_opCode, "reset")
	end

	local msgBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to reset this floor? If your house has two or more of the same type of flooring, it will also be reset."), yesFunc)

	msgBox:setDestroyOnLoseFocus(true)
end
