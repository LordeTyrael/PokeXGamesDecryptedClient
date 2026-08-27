-- chunkname: @/assets/modules/gamelib/localplayer.klua

function LocalPlayer:setDiamonds(diamonds)
	if self.diamonds == diamonds then
		return
	end

	local oldDiamonds = self:getDiamonds()

	self.diamonds = diamonds

	emit(LocalPlayer, "onChangeDiamonds", self, diamonds, oldDiamonds)
end

function LocalPlayer:getDiamonds()
	local diamonds = self.diamonds or 0

	return diamonds
end

function LocalPlayer:setEnergies(energies)
	self.energies = energies

	emit(LocalPlayer, "onEnergiesChange", self, energies)
end

function LocalPlayer:getEnergies()
	return self.energies
end

function LocalPlayer:getEnergy(identifier)
	return self.energies and self.energies[identifier]
end

function LocalPlayer:setOnPvp(onPvp)
	self.onPvp = onPvp
end

function LocalPlayer:isOnPvp()
	return self.onPvp
end

function LocalPlayer:canEnterNightmare()
	return self:getLevel() >= 200
end

function LocalPlayer:setInHouse(inHouse)
	self.inHouse = inHouse
end

function LocalPlayer:isInHouse()
	return self.inHouse
end

function LocalPlayer:isInProtectionZone()
	return self:getConditionByType(34) ~= false
end

function LocalPlayer:setIsTutor(tutor)
	self.tutor = tutor
end

function LocalPlayer:isTutor()
	return self.tutor
end

function LocalPlayer:setNightmareLevel(level)
	self.nightmareLevel = level
end

function LocalPlayer:getNightmareLevel()
	return self.nightmareLevel
end
