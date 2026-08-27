-- chunkname: @/assets/modules/gamelib/pokeball.klua

Pokeball = extends(Thing, "Pokeball")

function Pokeball.create()
	local pokeball = Pokeball.internalCreate()

	pokeball.id = 0

	return pokeball
end

function Pokeball:setId(id)
	self.id = id
end

function Pokeball:getId()
	return self.id
end

function Pokeball:isPokeball()
	return true
end

function Pokeball:onUseWith(item)
	if not item or not g_game.canPerformGameAction() then
		return
	end

	local protocol = g_game.getProtocolGame()

	if not protocol then
		return
	end

	local pos = item:getPosition()

	if item:isInInterface() then
		pos = {
			z = 0,
			y = 0,
			x = 65535
		}
	end

	protocol:sendUseOnPokeball(pos, item:getId(), item:getStackPos(), self:getId())
end

function Pokeball:onUseInventoryItemWith(itemId)
	if itemId == 0 or not g_game.canPerformGameAction() then
		return
	end

	local protocol = g_game.getProtocolGame()

	if not protocol then
		return
	end

	local pos = {
		z = 0,
		y = 0,
		x = 65535
	}

	protocol:sendUseOnPokeball(pos, itemId, 0, self:getId())
end
