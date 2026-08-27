-- chunkname: @/assets/modules/game_join_dungeon/npc_duel.klua

DuelInterface = {}
e_duelMainWindow = nil

local p_currentNpcSpawnName
local p_currentDifficulty = 1
local p_currentDifficultiesPanel = {}
local p_npcsByDifficulty = {}

s_difficultyBySpawnName = {}
s_difficultyByCharacterSpawnName = {}

function DuelInterface.init()
	e_styler:import("npc_duel")

	e_duelMainWindow = e_styler:createWidget("NpcDuelMainWindow", g_gameRootPanel)

	e_guarder:acquire(e_duelMainWindow)
	connect(e_duelTabBar, "onSelectionChange", DuelInterface.onChangeDifficulty)
	e_duelMainWindow:bindKeyDown("Ctrl+Tab", function()
		e_duelTabBar:selectNextTab(true)
	end)
	e_duelMainWindow:bindKeyDown("Ctrl+Shift+Tab", function()
		e_duelTabBar:selectPrevTab(true)
	end)

	s_difficultyBySpawnName = g_settings.getTable("npc-duel-difficulty-selected") or {}
	s_difficultyByCharacterSpawnName = g_settings.getTable("npc-duel-character-difficulty-selected") or {}
end

function DuelInterface.terminate()
	g_settings.set("npc-duel-difficulty-selected", s_difficultyBySpawnName)
	g_settings.set("npc-duel-character-difficulty-selected", s_difficultyByCharacterSpawnName)
end

function DuelInterface.showInterface(params)
	local spawnName = params.spawnName

	p_currentNpcSpawnName = spawnName

	e_duelName:setText(params.npcName)
	e_duelTabBar:destroyTabs()

	p_currentDifficultiesPanel = {}
	p_npcsByDifficulty = {}

	for difficultyId, difficulty in ipairs(params.difficulties) do
		p_npcsByDifficulty[difficultyId] = {
			currentSelected = 1,
			trainers = difficulty.trainers,
			lastIndex = #difficulty.trainers
		}

		local name = difficulty.name
		local difficultyWidget = e_duelTabBar:addTab(name, nil, nil, difficultyId)

		difficultyWidget.difficultyId = difficultyId

		local panel = e_duelTabBar:getTabPanel(difficultyWidget)

		table.insert(p_currentDifficultiesPanel, panel)
		DuelInterface.populateLevelBar(panel, params.playerLevel, difficulty.minLevel, difficulty.levelCap or MAX_LEVEL)
		setEntranceItem(panel, difficulty.entranceItem)
		DuelInterface.setRewards(panel, difficulty.rewards)
		DuelInterface.setPlayersAmount(panel, difficulty.playersAmount)

		if difficulty.energyEntrance then
			panel.energyEntrance = difficulty.energyEntrance

			setEnergy(panel)
		end
	end

	local previousSelectedDifficulty = s_difficultyBySpawnName[p_currentNpcSpawnName]
	local characterDifficulties = s_difficultyByCharacterSpawnName[g_game.getCharacterName()]

	if characterDifficulties and characterDifficulties[p_currentNpcSpawnName] then
		previousSelectedDifficulty = characterDifficulties[p_currentNpcSpawnName]
	end

	if previousSelectedDifficulty then
		e_duelTabBar:selectTab(tostring(previousSelectedDifficulty))
	end

	DuelInterface.open()
end

function DuelInterface.open()
	e_duelMainWindow:raiseActivate()
end

function DuelInterface.onChangeDifficulty(tabBar, focused)
	p_currentDifficulty = focused and focused.difficultyId or 1
end

function DuelInterface.onEscape()
	DuelInterface.close()
end

function DuelInterface.close()
	if not e_duelMainWindow:isVisible() then
		return
	end

	if p_currentNpcSpawnName and p_currentDifficulty then
		s_difficultyBySpawnName[p_currentNpcSpawnName] = p_currentDifficulty

		local currentCharacter = g_game.getCharacterName()

		if not s_difficultyByCharacterSpawnName[currentCharacter] then
			s_difficultyByCharacterSpawnName[currentCharacter] = {}
		end

		s_difficultyByCharacterSpawnName[currentCharacter][p_currentNpcSpawnName] = p_currentDifficulty
	end

	e_duelMainWindow:hide()

	p_currentNpcSpawnName = nil
	p_currentDifficulty = nil
end

function DuelInterface.clearInterface()
	DuelInterface.onEscape()
end

function DuelInterface.setPossiblePokemon(trainers, difficultyId)
	e_trainersPanel:child("duelPokemons"):setVisible(not table.empty(trainers))

	p_npcsByDifficulty[difficultyId] = {
		currentSelected = 1,
		trainers = trainers,
		lastIndex = #trainers
	}

	DuelInterface.setupPokemon(p_npcsByDifficulty[difficultyId].trainers[1])
	e_trainersPanel:child("nextTrainerButton"):setVisible(#trainers > 1)
	e_trainersPanel:child("previousTrainerButton"):setVisible(#trainers > 1)
end

function DuelInterface.setupPokemon(trainerConfig)
	local amountUsed = trainerConfig.pokemonAmount
	local npcName = trainerConfig.name
	local pokemons = trainerConfig.pokemons
	local outfit = trainerConfig.outfit
	local pokeballsPanel = e_trainersPanel:child("pokeballsPanel")

	pokeballsPanel:destroyChildren()

	for i = 1, amountUsed do
		local pokeballWidget = e_styler:createWidget("TrainerPokeball", pokeballsPanel)

		pokeballWidget:setTooltip(tr("%s will use %s Pokémon in this battle.", npcName, amountUsed))
		pokeballWidget:check()
	end

	e_trainersPanel:child("trainerOutfit"):setOutfit(outfit)
	e_trainersPanel:child("trainerName"):setText(npcName)
	table.bubblesort(pokemons, function(a, b)
		if a.pokemonId and b.pokemonId then
			return a.pokemonId > b.pokemonId
		else
			return a.pokemonId and not b.pokemonId
		end
	end)

	local scrollPanel = e_trainersPanel:child("scrollPanelPokemons")

	scrollPanel:destroyChildren()
	e_trainersPanel:child("pokemonsScrollBar"):reset()

	for _, pokemon in pairs(pokemons) do
		local pokeWidget = e_styler:createWidget("DuelPokemonWidget", scrollPanel):child("pokeImage")

		pokeWidget:setTooltip(pokemon.pokemonName:ucnonspaces())
		pokeWidget:setImageSource(gameutil.getPokeImage(pokemon.pokemonId, pokemon.shinyId))
	end
end

function DuelInterface.setRewards(panel, rewards)
	local rewardsPanel = panel:child("rewardsItemPanel")
	local rewardsLabel = panel:child("rewardsTitle")
	local rewardsInfo = panel:child("rewardsInfo")
	local hasRewards = not table.empty(rewards)

	rewardsPanel:setVisible(hasRewards)
	rewardsLabel:setVisible(hasRewards)
	rewardsInfo:setVisible(hasRewards)

	if not hasRewards then
		return
	end

	local expReward = rewards.exp

	if expReward then
		local xp = expReward.xp
		local allowReduceExp = expReward.allowReduceExp

		if allowReduceExp then
			xp = expReward.reduceExp
		end

		local itemImage = e_styler:createWidget("ItemWidget", rewardsPanel)

		itemImage:setImageSource("/assets/images_ui/game/exp")

		local tooltip = tr(xp) .. " XP"

		itemImage:setTooltip(tooltip)
	end

	if rewards.overMaxLevelExp then
		local itemImage = e_styler:createWidget("ItemWidget", rewardsPanel)

		itemImage:setImageSource("/assets/images_ui/game/expimproved")

		local tooltip = string.format("%s %s\n%s", tr(rewards.overMaxLevelExp), "Improved XP", tr("Available for players above level %s who have extra maximum level unlocked. (Lower levels receive the standard XP.)", MAX_DEFAULT_LEVEL))

		itemImage:setTooltip(tooltip)
	end

	if rewards.NWExp then
		local itemImage = e_styler:createWidget("ItemWidget", rewardsPanel)

		itemImage:setImageSource("/assets/images_ui/game/expnw")
		itemImage:setTooltip(tr(rewards.NWExp) .. " NW XP")
	end

	if rewards.items then
		table.bubblesort(rewards.items, function(a, b)
			if a.rarity and b.rarity then
				return a.rarity > b.rarity
			else
				return a.rarity and not b.rarity
			end
		end)

		for item in values(rewards.items) do
			local itemImage = e_styler:createWidget("ItemWidget", rewardsPanel)

			itemImage:setItemId(item.itemId)

			local amount = item.amount
			local realItem = itemImage:getItem()

			if realItem:isStackable() and amount > 1 then
				itemImage:setItemCount(amount)
			elseif amount > 1 then
				itemImage:setOwnCount(amount)
			end

			local rarity = 0

			if item.rarity then
				rarity = math.clamp(item.rarity, 1, 3)

				local particlesWidget = e_styler:createWidget("RewardItemParticles", itemImage)

				particlesWidget:applyStyle(OTMLNode.fromTable({
					effect = string.format("sparkles_%s_effect", RarityParticles[rarity])
				}))
			end

			itemImage:setChanged(rarity == 3)
			itemImage:setTooltip(string.format(itemImage.baseTooltip, gameutil.formatItemName(item.itemName), RewardRarityNames[rarity + 1]))

			local nameOnInterface = item.nameOnInterface

			if nameOnInterface then
				itemImage:setTooltip(string.format(itemImage.baseTooltip, nameOnInterface, RewardRarityNames[rarity + 1]))
			end
		end
	end
end

function DuelInterface.setPlayersAmount(panel, amount)
	local playersAmountWidget = panel:child("playersAmount")

	amount = amount or 1

	if amount > 1 then
		playersAmountWidget:setText(tr("%s Players", amount))
		playersAmountWidget:setChanged(true)
	else
		playersAmountWidget:setText(tr("%s Player", amount))
		playersAmountWidget:setChanged(false)
	end
end

function DuelInterface.populateLevelBar(panel, playerLevel, minLevel, levelCap)
	local levelBar = panel:child("levelBar")

	levelBar:setVisible(minLevel)
	panel:child("textBar"):setVisible(minLevel)

	if not minLevel then
		return
	end

	panel:child("minLevel"):setText(tr("Minimum Level: %s", minLevel))
	panel:child("capLevel"):setText(tr("Level Cap: %s", levelCap))
	panel:child("capLevel"):setVisible(levelCap ~= MAX_LEVEL)

	local percent = getPercentByPlayerLevel(playerLevel, minLevel, levelCap)
	local color = getHealthColorByPercent(percent)

	levelBar:child("overlay"):applyTransition("image-color", color, "0.2s cubic")
	levelBar:recursiveForwardTransitions()
	levelBar:setPercent(percent)
end

function DuelInterface.startDuel()
	local difficulty = p_currentDifficulty

	g_game.sendExtended(Opcode, "start-npc-duel", {
		spawnName = p_currentNpcSpawnName,
		difficulty = tonumber(difficulty)
	})
	DuelInterface.close()
end

function DuelInterface.onChangeTrainerSelection(radioGroup, widget)
	DuelInterface.setupPokemon(widget.pokemons)
end

function DuelInterface.selectNextTrainer()
	local npcs = p_npcsByDifficulty[p_currentDifficulty].trainers
	local currentSelected = p_npcsByDifficulty[p_currentDifficulty].currentSelected
	local nextNpc = currentSelected + 1
	local nextNpcIndex = npcs[nextNpc] and nextNpc or 1

	p_npcsByDifficulty[p_currentDifficulty].currentSelected = nextNpcIndex

	DuelInterface.setupPokemon(npcs[nextNpcIndex])
end

function DuelInterface.selectPreviousTrainer()
	local npcs = p_npcsByDifficulty[p_currentDifficulty].trainers
	local currentSelected = p_npcsByDifficulty[p_currentDifficulty].currentSelected
	local nextNpc = currentSelected - 1
	local nextNpcIndex = npcs[nextNpc] and nextNpc or p_npcsByDifficulty[p_currentDifficulty].lastIndex

	p_npcsByDifficulty[p_currentDifficulty].currentSelected = nextNpcIndex

	DuelInterface.setupPokemon(npcs[nextNpcIndex])
end

function DuelInterface:onSelectionChange(focusedChild)
	local difficultyId = focusedChild and focusedChild.difficultyId or 1

	if not difficultyId or not p_npcsByDifficulty[difficultyId] then
		return
	end

	DuelInterface.setPossiblePokemon(p_npcsByDifficulty[difficultyId].trainers, difficultyId)
end

function DuelInterface.onEnergiesChange(localPlayer, energies)
	if not e_duelMainWindow:isVisible() then
		return
	end

	for _, panel in ipairs(p_currentDifficultiesPanel) do
		local energyEntrance = panel.energyEntrance

		setEnergy(panel, true)
	end
end
