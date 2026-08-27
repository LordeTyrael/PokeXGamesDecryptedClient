-- chunkname: @/assets/modules/game_slotmachine/slotmachine.klua

local p_slotMachineWindow
local p_opCode = AdditionalExtendedIds.SlotMachine
local p_const = {
	symbols = 5,
	spinTime = 3000,
	symbolHeight = 70
}
local _onSlotMachineReceiveOpCode

function init()
	g_game.handleExtended(p_opCode, _onSlotMachineReceiveOpCode)

	e_styler = g_styler:fork("slotmachine")
	p_slotMachineWindow = e_styler:createWidget("SlotMachineWindow", g_gameRootPanel)
	e_guarder = guarder.new(p_slotMachineWindow)

	e_guarder:connect(g_game, "onGameEnd", closeWindow)
	e_guarder:connect(LocalPlayer, "onPositionChange", closeWindow)
end

function terminate()
	g_game.unhandleExtended(p_opCode, _onSlotMachineReceiveOpCode)
	e_guarder:destroy()
end

function _onSlotMachineReceiveOpCode(params)
	if params.action == "show" then
		p_slotMachineWindow:show()
		p_slotMachineWindow:focus()
		p_slotMachineWindow:setOn(false)
	elseif params.action == "no-money" then
		p_slotMachineWindow:setOn(false)
	elseif params.action == "result" then
		spin(params.rollNumbers)
		e_guarder:scheduleEvent(function()
			p_slotMachineWindow:setOn(false)
		end, p_const.spinTime)
	end
end

function startRoll()
	if p_slotMachineWindow:isOn() then
		return true
	end

	p_slotMachineWindow:setOn(true)
	g_game.sendExtended(p_opCode, "roll")
end

function spin(slots)
	local totalHeight = p_const.symbolHeight * p_const.symbols
	local fps = 60

	for i = 1, #slots do
		local laps = -math.random(4, 6)
		local widget = p_slotMachineWindow:recursiveGetChildById("slot" .. i)
		local clip = widget:getImageClip()
		local y0 = clip.y
		local yf = (slots[i] - 1) * p_const.symbolHeight - 20

		for t = 0, p_const.spinTime, 1000 / fps do
			e_guarder:scheduleEvent(function()
				local tx = math.clamp(t / p_const.spinTime, 0, 1) - 1

				tx = tx * tx * tx + 1
				clip.y = (y0 + (laps * totalHeight + (yf - y0)) * tx) % totalHeight

				if not widget:isDestroyed() then
					widget:setImageClip(clip)
				end
			end, t)
		end
	end
end

function closeWindow()
	p_slotMachineWindow:setOn(false)
	p_slotMachineWindow:hide()
end
