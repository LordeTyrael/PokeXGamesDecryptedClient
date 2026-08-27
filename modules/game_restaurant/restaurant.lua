-- chunkname: @/assets/modules/game_restaurant/restaurant.klua

local p_opcode = AdditionalExtendedIds.Restaurant
local p_window, p_windowBody

function init()
	e_styler = g_styler:fork("restaurant")
	p_window = e_styler:createWidget("RestaurantWindow", g_gameRootPanel)
	p_windowBody = p_window:getChildById("windowBody")
	e_guarder = guarder.new(p_window)

	e_guarder:connect(g_game, "onGameEnd", hide)
	g_game.handleExtended(p_opcode, onReceiveOpCode)
end

function terminate()
	g_game.unhandleExtended(p_opcode, onReceiveOpCode)
	e_guarder:destroy()
end

function show()
	p_window:show()
	p_window:raise()
	p_window:focus()
end

function hide()
	p_window:hide()
end

function onReceiveOpCode(params)
	if params.action == "open" then
		local foodId = params.foodId

		p_windowBody:getChildById("food"):setItemId(foodId)

		local drinkId = params.drinkId

		p_windowBody:getChildById("drink"):setItemId(drinkId)
		show()
	elseif params.action == "close" then
		hide()
	end
end
