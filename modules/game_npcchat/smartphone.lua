-- chunkname: @/assets/modules/game_npcchat/smartphone.klua

Smartphone = {}

local p_screen
local p_panelsByCategory = {}
local p_tunePanel = {}
local p_lastTune

function Smartphone.init()
	e_styler:import("smartphone")

	p_screen = e_styler:createWidget("SmartphoneScreen", g_gameRootPanel)

	e_guarder:acquire(p_screen)
end

function Smartphone.showSmartphone(npcs, tune, energy)
	Smartphone.populateNpcPanel(npcs, tune)

	if energy then
		local currentEnergy = energy.charges
		local maxEnergy = energy.maxCharges
		local percent = math.floor(currentEnergy / maxEnergy * 100)

		e_energyProgressBar:setPercent(percent)
		e_energyProgressBar:setTooltip(string.format(e_energyProgressBar.baseText, currentEnergy, maxEnergy))
	end

	p_screen:setChanged(energy)
	p_screen:raiseActivate()
end

function Smartphone.populateNpcPanel(npcs, tune)
	p_panelsByCategory = {}

	local tabBarWidget = p_screen:rchild("tabBar")

	tabBarWidget:destroyTabs()

	p_tunePanel = nil

	for index, npcConfig in ipairs(npcs) do
		local category = npcConfig.type
		local panel = p_panelsByCategory[category]

		if not panel then
			local tabBar = tabBarWidget:addTab(SmartphoneTabs[category])

			panel = tabBarWidget:getTabPanel(tabBar):rchild("npcsPanel")
			p_panelsByCategory[category] = panel
		end

		local widget = e_styler:createWidget("NpcPanel", panel)
		local talkButton = widget:getChildById("talkButton")

		talkButton.spawnName = npcConfig.spawnName

		talkButton:setChanged(npcConfig.completed)

		local name = string.trim(npcConfig.name)

		widget:getChildById("npcName"):setText(name)
		widget:getChildById("npcDescription"):setText(npcConfig.description)
		widget:getChildById("outfit"):setOutfit(npcConfig.outfit)
	end

	if tune then
		local tuneBar = tabBarWidget:addTab(tr("Tune"))
		local tunePanel = tabBarWidget:getTabPanel(tuneBar)

		p_tunePanel = e_styler:createWidget("TunePanel", tunePanel)
	end
end

function Smartphone.closeSmartphone()
	p_screen:hide()
	e_guarder:release("tune")
end

function Smartphone:talkToNpc()
	if self:isChanged() then
		return
	end

	local spawnName = self.spawnName

	g_game.sendExtended(e_opcode, "smartphone-talk", spawnName)
	Smartphone.closeSmartphone()
end

function Smartphone.tune()
	if p_lastTune and g_clock.millis() - p_lastTune < 5000 then
		local errorBox = UIMessageBox.displayOkBox("MessageBox", "xf129", tr("Please, wait a moment before tuning again."))

		errorBox:setDestroyOnLoseFocus(true)

		return
	end

	p_tunePanel:child("tuneLabel"):setVisible(false)

	local tuneIcon = p_tunePanel:child("signalIcon")

	tuneIcon:setOn(true)
	tuneIcon:setChanged(false)
	tuneIcon:setChecked(false)
	p_tunePanel:child("tuneButton"):setEnabled(false)
	e_guarder:rescheduleEvent("tune", function()
		g_game.sendExtended(e_opcode, "smartphone-tune")

		p_lastTune = g_clock.millis()
	end, 2500)
end

function Smartphone.setTuneMessage(message, tuneSuccess)
	if not p_tunePanel then
		return
	end

	local tuneLabel = p_tunePanel:child("tuneLabel")

	tuneLabel:setText(message)
	tuneLabel:setVisible(true)

	local tuneIcon = p_tunePanel:child("signalIcon")

	tuneIcon:setChanged(tuneSuccess)
	tuneIcon:setChecked(not tuneSuccess)
	tuneIcon:setOn(false)
	p_tunePanel:child("tuneButton"):setEnabled(true)
end
