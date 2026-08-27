-- chunkname: @/assets/modules/game_nightmare_gauntlet/nightmare_gauntlet.klua

local _parseUpdate, _cleanSlots, _updateSlot, _sendSwapMain, p_mainWindow, p_mainSlotItem, p_secondSlot, p_thirdSlot, p_fourthSlot, p_fifthSlot, p_sixthSlot
local p_slotIds = {}
local p_infoLabel
local p_opcode = AdditionalExtendedIds.NightmareGauntlet

function init()
	e_styler = g_styler:fork("nightmare_gauntlet")
	p_mainWindow = e_styler:createWidget("NightmareGauntletWindow")

	p_mainWindow:setup(g_gameRootPanel:getChildById("gameRightPanel"))

	p_mainSlot = p_mainWindow:recursiveGetChildById("mainSlot")
	p_secondSlot = p_mainWindow:recursiveGetChildById("secondSlot")
	p_thirdSlot = p_mainWindow:recursiveGetChildById("thirdSlot")
	p_fourthSlot = p_mainWindow:recursiveGetChildById("fourthSlot")
	p_fifthSlot = p_mainWindow:recursiveGetChildById("fifthSlot")
	p_sixthSlot = p_mainWindow:recursiveGetChildById("sixthSlot")
	p_slotIds = {
		p_mainSlot,
		p_secondSlot,
		p_thirdSlot,
		p_fourthSlot,
		p_fifthSlot,
		p_sixthSlot
	}
	p_infoLabel = p_mainWindow:recursiveGetChildById("infoLabel")
	e_guarder = guarder.new(p_mainWindow)

	e_guarder:connect(g_game, "onGameEnd", offline)
	connect(p_mainSlot, "onDrop", onTryChange)
	g_game.handleExtended(p_opcode, onReceiveOpCode)
end

function terminate()
	g_game.unhandleExtended(p_opcode, onReceiveOpCode)
	e_guarder:destroy()
end

function offline()
	p_mainWindow:close(true)
	p_mainWindow:saveSettings()
	_cleanSlots()
end

function onTryChange(self, widget, mousePos)
	if not widget.slot then
		return
	end

	_sendSwapMain(widget.slot)
end

function onReceiveOpCode(params)
	local action = params.action

	if action == "update" then
		_parseUpdate(params.slots)
		p_mainWindow:open()
	elseif action == "close" then
		_cleanSlots()
		p_mainWindow:close(true)
	end
end

function _parseUpdate(slots)
	local tooltip = ""

	for index, slotId in ipairs(p_slotIds) do
		local data = slots[index]

		_updateSlot(slotId, data)

		if data.bonus then
			tooltip = tooltip .. data.bonus .. "\n"
		end
	end

	if tooltip ~= "" then
		tooltip = tr("Currently active bonus:\n\n%s", tooltip)
	else
		tooltip = tr("No bonus active.")
	end

	p_infoLabel:setTooltip(tooltip)
end

function _cleanSlots()
	p_infoLabel:setTooltip(tr("No bonus active."))

	local data = {
		spriteId = 0
	}

	for index, slotId in ipairs(p_slotIds) do
		_updateSlot(slotId, data)
	end
end

function _updateSlot(slot, data)
	slot:setItemId(data.spriteId)
	slot:setTooltip(data.bonus or "")
end

function _sendSwapMain(fromSlot)
	g_game.sendExtended(p_opcode, "swap-main", fromSlot)
end
