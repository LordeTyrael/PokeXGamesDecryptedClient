-- chunkname: @/assets/modules/game_lugia_fortress/elevator.klua

Elevator = {}

local p_currentFloor = 1

function Elevator.init()
	e_generalElevatorWindow = e_styler:createWidget("GeneralElevatorWindow", g_gameRootPanel)

	e_guarder:acquire(e_generalElevatorWindow)
	e_guarder:connect(LocalPlayer, "onPositionChange", Elevator.closeElevator)
end

function Elevator.parseElevator(params)
	e_generalElevatorWindow:destroyChildren()

	p_currentFloor = params.currentFloor

	local floors = params.floors

	for _, floor in ipairs(floors) do
		local widget = e_styler:createWidget("GeneralElevatorButton", e_generalElevatorWindow)
		local label = widget:child("label")

		label:setText(floor.name)

		local button = widget:child("button")

		button:setChanged(floor.index == p_currentFloor)
		button:setEnabled(not floor.disabled)

		widget.index = floor.index
		widget.priority = floor.priority
		widget.z = floor.z
	end

	e_generalElevatorWindow:sort(SortOrder.Ascending, function(a, b)
		if a.priority or b.priority then
			return a.priority and not b.priority
		elseif a.z == b.z then
			return a.index > b.index
		else
			return a.z < b.z
		end
	end)
	e_generalElevatorWindow:raiseActivate()
end

function Elevator.closeElevator()
	e_generalElevatorWindow:hide()
end

function Elevator.onSelectFloor(index)
	if index == p_currentFloor then
		UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", tr("You are already on this floor."))

		return
	end

	g_game.sendExtended(e_opcode, "general-elevator", index)
	Elevator.closeElevator()
end
