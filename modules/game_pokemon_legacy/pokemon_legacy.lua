-- chunkname: @/assets/modules/game_pokemon_legacy/pokemon_legacy.klua

local p_pokemonWindow, p_healthBar, p_healthLabel, p_manaIcon, p_manaBar, p_manaLabel, p_pokeballSlot, p_extraSlot, p_ballsPanel, p_fightModeRadioGroup, p_orderItem

ORDER_SLOT = 4
POKEBALL_SLOT = 8
EXTRA_SLOT = 9

function init()
	e_styler = g_styler:fork("pokemon_legacy")
	p_pokemonWindow = e_styler:createWidget("PokemonWindow")

	p_pokemonWindow:setup(g_gameRootPanel:getChildById("gameRightPanel"))

	local scrollbar = p_pokemonWindow:getChildById("contentsScrollBar")

	scrollbar:mergeStyle(OTMLNode.fromValue({
		["$on"] = {
			width = "0"
		}
	}))

	p_healthBar = p_pokemonWindow:rchild("healthBar")
	p_healthLabel = p_pokemonWindow:rchild("healthLabel")
	p_manaIcon = p_pokemonWindow:rchild("manaIcon")
	p_manaBar = p_pokemonWindow:rchild("manaBar")
	p_manaLabel = p_pokemonWindow:rchild("manaLabel")
	p_pokeballSlot = p_pokemonWindow:rchild("pokeballSlot")
	p_extraSlot = p_pokemonWindow:rchild("extraSlot")
	p_ballsPanel = p_pokemonWindow:rchild("ballsPanel")
	p_fightOffensiveBox = p_pokemonWindow:rchild("fightOffensiveBox")
	p_fightBalancedBox = p_pokemonWindow:rchild("fightBalancedBox")
	p_fightDefensiveBox = p_pokemonWindow:rchild("fightDefensiveBox")
	p_fightModeRadioGroup = UIRadioGroup.create()

	p_fightModeRadioGroup:addWidget(p_fightOffensiveBox)
	p_fightModeRadioGroup:addWidget(p_fightBalancedBox)
	p_fightModeRadioGroup:addWidget(p_fightDefensiveBox)

	e_guarder = guarder.new(p_pokemonWindow)

	e_guarder:connect(LocalPlayer, "onHealthChange", onHealthChange)
	e_guarder:connect(LocalPlayer, "onManaChange", onManaChange)
	e_guarder:connect(LocalPlayer, "onInventoryChange", onInventoryChange)
	e_guarder:connect(LocalPlayer, "onFreeCapacityChange", onFreeCapacityChange)
	e_guarder:connect(g_game, "onGameStart", online)
	e_guarder:connect(g_game, "onGameEnd", offline)
	e_guarder:connect(g_game, "onFightModeChange", onFightModeChange)
	connect(p_pokemonWindow, "onOpen", function()
		getTopMenuButton():setOn(true)
	end)
	connect(p_pokemonWindow, "onClose", function()
		getTopMenuButton():setOn(false)
	end)
	getTopMenuButton():setOn(p_pokemonWindow:isOpen())

	if not modules.game_pokemon.isLegacy() then
		close()
	end

	if g_game.isOnline() then
		update()
	end
end

function terminate()
	e_guarder:destroy()
end

function online()
	update()
end

function offline()
	p_pokemonWindow:saveSettings()
end

function toggle()
	local isOpen = p_pokemonWindow:isOpen()

	if isOpen then
		close()
	else
		open()
	end

	emit(modules.game_pokemon_legacy, "onToggle")
end

function open()
	if not p_pokemonWindow.isClosed then
		return
	end

	p_pokemonWindow:open()
end

function close()
	p_pokemonWindow:close()
end

function getPokemonWindow()
	return p_pokemonWindow
end

function getPokeballSlot()
	return p_pokeballSlot
end

function getExtraSlot()
	return p_extraSlot
end

function update()
	local localPlayer = g_game.getLocalPlayer()

	onHealthChange(localPlayer, localPlayer:getHealth(), localPlayer:getMaxHealth())
	onManaChange(localPlayer, localPlayer:getMana(), localPlayer:getMaxMana())
	onFreeCapacityChange(localPlayer, localPlayer:getFreeCapacity())
	onInventoryChange(localPlayer, POKEBALL_SLOT, localPlayer:getInventoryItem(POKEBALL_SLOT))
	onInventoryChange(localPlayer, EXTRA_SLOT, localPlayer:getInventoryItem(EXTRA_SLOT))
	onInventoryChange(localPlayer, ORDER_SLOT, localPlayer:getInventoryItem(ORDER_SLOT))
	e_guarder:addEvent(function()
		onFightModeChange(g_game.getFightMode())
	end)
end

function onHealthChange(localPlayer, health, maxHealth)
	p_healthLabel:setText(health .. " / " .. maxHealth)
	p_healthBar:setPercent(health / maxHealth * 100)
end

function onManaChange(localPlayer, mana, maxMana)
	p_manaLabel:setText(mana .. " / " .. maxMana)

	local percent

	percent = maxMana == 0 and 100 or mana * 100 / maxMana

	p_manaBar:setPercent(percent)

	if maxMana == 0 then
		p_manaLabel:hide()
		p_manaBar:setEnabled(false)
		p_manaIcon:setEnabled(false)
	else
		p_manaLabel:show()
		p_manaBar:setEnabled(true)
		p_manaIcon:setEnabled(true)
	end
end

function onInventoryChange(player, slot, item, oldItem)
	local itemWidget

	if slot == POKEBALL_SLOT then
		itemWidget = p_pokeballSlot
	elseif slot == EXTRA_SLOT then
		itemWidget = p_extraSlot
	elseif slot == ORDER_SLOT then
		p_orderItem = item

		return
	else
		return
	end

	itemWidget:setItem(item)
	itemWidget:setOn(item ~= nil)
end

function onFreeCapacityChange(player, freeCapacity)
	local ballsCount = freeCapacity * 100

	for i = 1, 6 do
		local miniball = p_ballsPanel:getChildByIndex(i)

		miniball:setOn(i <= ballsCount)
	end
end

function onFightModeClickChecked(...)
	if modules.game_pokemon then
		modules.game_pokemon.onFightModeClickChecked(...)
	end
end

function onFightModeChange(fightMode)
	if fightMode == FightModes.FightOffensive then
		p_fightModeRadioGroup:selectWidget(p_fightOffensiveBox)
	elseif fightMode == FightModes.FightBalanced then
		p_fightModeRadioGroup:selectWidget(p_fightBalancedBox)
	else
		p_fightModeRadioGroup:selectWidget(p_fightDefensiveBox)
	end
end

function onChangeMood(icon, color)
	local moodIcon = p_pokemonWindow:rchild("check")

	icon.size = "14sp"

	moodIcon:setIconSource(gameutil.formatIcon(icon))
	moodIcon:setIconColor(color)
end

function setPokemonIsHungry(isHungry)
	if g_localPlayer:getLevel() < FOOD_MIN_LEVEL then
		isHungry = false
	end

	local foodIcon = p_pokemonWindow:rchild("food")

	foodIcon:setChecked(isHungry)
end

function getTopMenuButton()
	if modules.game_topmenu then
		return modules.game_topmenu.getButton("pokemonButton")
	end

	return nil
end

function onOrderClicked()
	g_gameActions.startUseWith(p_orderItem)
end
