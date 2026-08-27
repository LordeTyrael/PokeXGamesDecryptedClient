-- chunkname: @/assets/modules/gamelib/player.klua

function Player:isPartyLeader()
	local shield = self:getShield()

	return shield == Shield.WhiteYellow or shield == Shield.Yellow or shield == Shield.YellowSharedExp or shield == Shield.YellowNoSharedExpBlink or shield == Shield.YellowNoSharedExp
end

function Player:isPartyMember()
	local shield = self:getShield()

	return shield == Shield.WhiteYellow or shield == Shield.Yellow or shield == Shield.YellowSharedExp or shield == Shield.YellowNoSharedExpBlink or shield == Shield.YellowNoSharedExp or shield == Shield.BlueSharedExp or shield == Shield.BlueNoSharedExpBlink or shield == Shield.BlueNoSharedExp or shield == Shield.Blue
end

function Player:isPartySharedExperienceActive()
	local shield = self:getShield()

	return shield == Shield.YellowSharedExp or shield == Shield.YellowNoSharedExpBlink or shield == Shield.YellowNoSharedExp or shield == Shield.BlueSharedExp or shield == Shield.BlueNoSharedExpBlink or shield == Shield.BlueNoSharedExp
end

function Player:hasVip(creatureName)
	for id, vip in pairs(g_game.getVips()) do
		if vip[1] == creatureName then
			return true
		end
	end

	return false
end

function Player:isMounted()
	local outfit = self:getOutfit()

	return outfit.mount ~= nil and outfit.mount > 0
end

function Player:toggleMount()
	if g_game.getFeature(GamePlayerMounts) then
		g_game.mount(not self:isMounted())
	end
end

function Player:mount()
	if g_game.getFeature(GamePlayerMounts) then
		g_game.mount(true)
	end
end

function Player:dismount()
	if g_game.getFeature(GamePlayerMounts) then
		g_game.mount(false)
	end
end

function Player:getItem(itemid)
	for i = InventorySlotFirst, InventorySlotLast do
		local item = self:getInventoryItem(i)

		if item and item:getId() == itemid then
			return item
		end
	end

	for i, container in pairs(g_game.getContainers()) do
		for j, item in pairs(container:getItems()) do
			if item:getId() == itemid then
				item.container = container

				return item
			end
		end
	end

	return items
end

function Player:getItems(itemid)
	local items = {}

	for i = InventorySlotFirst, InventorySlotLast do
		local item = self:getInventoryItem(i)

		if item and item:getId() == itemid then
			table.insert(items, item)
		end
	end

	for i, container in pairs(g_game.getContainers()) do
		for j, item in pairs(container:getItems()) do
			if item:getId() == itemid then
				item.container = container

				table.insert(items, item)
			end
		end
	end

	return items
end

function Player:getItemsCount(itemid)
	local items, count = self:getItems(itemid), 0

	for i = 1, #items do
		count = count + items[i]:getCount()
	end

	return count
end

function Player:hasState(_state, states)
	states = states or self:getStates()

	for i = 1, 32 do
		local pow = math.pow(2, i - 1)

		if states < pow then
			break
		end

		local states = bit32.band(states, pow)

		if states == _state then
			return true
		end
	end

	return false
end
