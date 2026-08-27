-- chunkname: @/assets/modules/game_computer/computer.klua

local p_opCode = AdditionalExtendedIds.Computer

function init()
	e_styler = g_styler:fork("computer")
	p_window = e_styler:createWidget("ComputerWindow", g_gameRootPanel)
	e_guarder = guarder.new(p_window)

	e_guarder:connect(g_game, "onGameEnd", hide)
	e_guarder:connect(LocalPlayer, "onPositionChange", hide)
	g_game.handleExtended(p_opCode, onReceiveOpCode)
end

function terminate()
	g_game.unhandleExtended(p_opCode, onReceiveOpCode)
	e_guarder:destroy()
end

function hide()
	p_window:hide()
end

function display()
	p_window:show()
	p_window:raise()
	p_window:focus()
end

function openStatistics()
	hide()
	g_game.sendExtended(p_opCode, "statistics")
end

function onReceiveOpCode(params)
	if params.action == "show" then
		display()
	end
end
