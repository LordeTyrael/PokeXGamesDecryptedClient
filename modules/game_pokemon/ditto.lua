-- chunkname: @/assets/modules/game_pokemon/ditto.klua

Ditto = {}

local p_guarder, p_dittoWindow, p_timeLabel
local DittoExtended = AdditionalExtendedIds.Ditto

function Ditto.init()
	e_styler:import("ditto")

	p_dittoWindow = e_styler:createWidget("DittoMemoryWindow")
	p_timeLabel = p_dittoWindow:recursiveGetChildById("dittoTimeTextLabel")

	p_dittoWindow:setup(g_gameRootPanel:getChildById("gameRightPanel"))
	p_dittoWindow:close(true)

	p_guarder = guarder.new(p_dittoWindow)

	p_guarder:connect(g_game, "onGameEnd", Ditto.offline)
	p_guarder:connect(p_dittoWindow, "onClose", function()
		p_guarder:release("timer-event")
	end)
	g_game.handleExtended(DittoExtended, Ditto._onReceiveOpCode)
end

function Ditto.terminate()
	g_game.unhandleExtended(DittoExtended, Ditto._onReceiveOpCode)
	p_guarder:destroy()
end

function Ditto.offline()
	Ditto.close()
	p_dittoWindow:saveSettings()
end

function Ditto.open()
	g_game.sendExtended(DittoExtended, "open")
end

function Ditto.close()
	p_dittoWindow:close(true)
end

function Ditto.setSlot(slot)
	g_game.sendExtended(DittoExtended, "transform", slot)
end

function Ditto.resetSlot(slot)
	local function yesCallback()
		g_game.sendExtended(DittoExtended, "reset", slot)
	end

	UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want your Ditto to forget this Pokémon?"), yesCallback)
end

function Ditto._onReceiveOpCode(params)
	if params.action == "open" then
		local slotCount = params.slotCount

		p_dittoWindow:open()

		for i = 1, 5 do
			local widget = p_dittoWindow:recursiveGetChildById("dittoChooser" .. i)
			local pokeImg = widget:getChildById("img")
			local resetSlot = widget:getChildById("resetSlot")

			pokeImg.slot = widget.slot
			resetSlot.slot = widget.slot

			local slotUnlocked = i <= slotCount

			widget:setVisible(slotUnlocked)

			local slotIds = params["slot" .. i]

			if slotIds then
				pokeImg:off()
				pokeImg:setImageSource(gameutil.getPokeImage(slotIds.pokemonId, slotIds.shinyId))
				pokeImg:setText("")
				resetSlot:setVisible(true)
			else
				pokeImg:on()
				pokeImg:setImageSource("")
				pokeImg:setText("?")
				resetSlot:setVisible(false)
			end
		end

		p_dittoWindow:recursiveGetChildById("pokemonImg"):setOn(params.isShiny)
	elseif params.action == "reset" then
		local widget = p_dittoWindow:recursiveGetChildById("dittoChooser" .. params.index)
		local pokeImg = widget:getChildById("img")
		local resetSlot = widget:getChildById("resetSlot")

		pokeImg:on()
		pokeImg:setImageSource("")
		pokeImg:setText("?")
		resetSlot:hide()
	elseif params.action == "set" then
		local widget = p_dittoWindow:recursiveGetChildById("dittoChooser" .. params.index)
		local pokeImg = widget:getChildById("img")
		local resetSlot = widget:getChildById("resetSlot")

		pokeImg:off()
		pokeImg:setImageSource(gameutil.getPokeImage(params.pokemonId, params.shinyId))
		pokeImg:setText("")
		resetSlot:setVisible(params.pokemonId ~= 0)
	elseif params.action == "time" then
		local timeLeft = params.timeLeft
		local startTime = g_clock.seconds()

		p_timeLabel:setText("Time: " .. Ditto._formatTime(timeLeft))
		p_guarder:recycleEvent("timer-event", function()
			local remaningTime = math.max(timeLeft - (g_clock.seconds() - startTime), 0)

			p_timeLabel:setText("Time: " .. Ditto._formatTime(remaningTime))

			if remaningTime == 0 then
				p_guarder:release("timer-event")
			end
		end, 1000)
	elseif params.action == "close" then
		Ditto.close()
	end
end

function Ditto._formatTime(secs)
	local hours = math.floor(secs / 3600)

	secs = secs - hours * 3600

	local minutes = math.floor(secs / 60)

	secs = secs - minutes * 60

	return string.format("%02dh %02dm %02ds", hours, minutes, secs)
end
