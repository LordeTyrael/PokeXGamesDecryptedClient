-- chunkname: @/assets/modules/gamelib/creature.klua

function Creature:addCondition(id, type, time, tooltip, itemId)
	local hasCondition = self:getConditionByType(type)

	self.conditions = self.conditions or {}
	self.conditions[id] = {
		type = type,
		time = time,
		tooltip = tooltip,
		itemId = itemId,
		lastUpdateTime = g_clock.seconds()
	}

	if not hasCondition then
		emit(self, "onConditionStart", id, type, time, tooltip, itemId)
	end

	emit(self, "onConditionAdd", id, type, time, tooltip, itemId)
end

function Creature:updateCondition(id, time)
	if not self.conditions or not self.conditions[id] then
		return
	end

	self.conditions[id].time = time
	self.conditions[id].lastUpdateTime = g_clock.seconds()

	emit(self, "onConditionUpdate", id, self.conditions[id].type, time, self.conditions[id].itemId)
end

function Creature:removeCondition(id)
	if not self.conditions then
		return
	end

	if self.conditions[id] then
		local type = self.conditions[id].type
		local itemId = self.conditions[id].itemId

		self.conditions[id] = nil

		emit(self, "onConditionRemove", id, type, itemId)

		if not self:getConditionByType(type) then
			emit(self, "onConditionEnd", id, type, itemId)
		end
	end
end

function Creature:checkConditionStart(callback)
	if not self.conditions then
		return
	end

	local calledTypes = {}

	for id, condition in pairs(self.conditions) do
		if not table.contains(calledTypes, condition.type) then
			table.insert(calledTypes, condition.type)
			callback(self, id, condition.type, condition.time, condition.tooltip, condition.itemId)
		end
	end
end

function Creature:checkConditionAdd(callback, updateTime, whereFunc)
	if not self.conditions then
		return
	end

	for id, condition in pairs(self.conditions) do
		if not whereFunc or whereFunc(condition, id) then
			callback(self, id, condition.type, condition.time, condition.tooltip, condition.itemId)

			if updateTime then
				local timeElapsed = g_clock.seconds() - condition.lastUpdateTime
				local newTime = condition.time - timeElapsed

				if newTime >= 1 then
					self:updateCondition(id, newTime)
				else
					self:removeCondition(id)
				end
			end
		end
	end
end

function Creature:getConditionByType(type)
	if not self.conditions then
		return false
	end

	for id, condition in pairs(self.conditions) do
		if condition.type == type then
			return {
				id = id,
				info = condition
			}
		end
	end

	return false
end

function Creature:getConditionList()
	return self.conditions or {}
end

function Creature:getConditionListByType(type)
	if not self.conditions then
		return {}
	end

	local list = {}

	for _, condition in pairs(self.conditions) do
		if condition.type == type then
			table.insert(list, condition)
		end
	end

	return list
end

function Creature:isLocalPlayerSummon()
	return self.isOwnSummon
end

function Creature:hasShop()
	return self.isShopable
end

function Creature:isBanner()
	return self.isBannerNpc
end

function Creature:getOwner()
	return self.owner
end

function getSkullImagePath(skullId)
	local path

	if skullId == Skull.Yellow then
		path = "/assets/images_ui/game/skulls/skull_yellow"
	elseif skullId == Skull.Green then
		path = "/assets/images_ui/game/skulls/skull_green"
	elseif skullId == Skull.White then
		path = "/assets/images_ui/game/skulls/skull_white"
	elseif skullId == Skull.Red then
		path = "/assets/images_ui/game/skulls/skull_red"
	elseif skullId == Skull.Black then
		path = "/assets/images_ui/game/skulls/skull_black"
	elseif skullId == Skull.Orange then
		path = "/assets/images_ui/game/skulls/skull_orange"
	elseif skullId >= 50 then
		path = "/assets/images_ui/game/skulls/custom_" .. skullId
	end

	return path
end

function getShieldImagePathAndBlink(shieldId)
	local path, blink

	if shieldId == Shield.WhiteYellow then
		path, blink = "/assets/images_ui/game/shields/shield_yellow_white", false
	elseif shieldId == Shield.WhiteBlue then
		path, blink = "/assets/images_ui/game/shields/shield_blue_white", false
	elseif shieldId == Shield.Blue then
		path, blink = "/assets/images_ui/game/shields/shield_blue", false
	elseif shieldId == Shield.Yellow then
		path, blink = "/assets/images_ui/game/shields/shield_yellow", false
	elseif shieldId == Shield.BlueSharedExp then
		path, blink = "/assets/images_ui/game/shields/shield_blue_shared", false
	elseif shieldId == Shield.YellowSharedExp then
		path, blink = "/assets/images_ui/game/shields/shield_yellow_shared", false
	elseif shieldId == Shield.BlueNoSharedExpBlink then
		path, blink = "/assets/images_ui/game/shields/shield_blue_not_shared", true
	elseif shieldId == Shield.YellowNoSharedExpBlink then
		path, blink = "/assets/images_ui/game/shields/shield_yellow_not_shared", true
	elseif shieldId == Shield.BlueNoSharedExp then
		path, blink = "/assets/images_ui/game/shields/shield_blue_not_shared", false
	elseif shieldId == Shield.YellowNoSharedExp then
		path, blink = "/assets/images_ui/game/shields/shield_yellow_not_shared", false
	end

	return path, blink
end

function getEmblemImagePath(emblemId)
	local path

	if emblemId == Emblem.Green then
		path = "/assets/images_ui/game/emblems/emblem_green"
	elseif emblemId == Emblem.Red then
		path = "/assets/images_ui/game/emblems/emblem_red"
	elseif emblemId == Emblem.Blue then
		path = "/assets/images_ui/game/emblems/emblem_blue"
	end

	return path
end

function Creature:onSkullChange(skullId)
	local imagePath = getSkullImagePath(skullId)

	if imagePath then
		self:setSkullTexture(imagePath)
	end
end

function Creature:onShieldChange(shieldId)
	local imagePath, blink = getShieldImagePathAndBlink(shieldId)

	if imagePath then
		self:setShieldTexture(imagePath, blink)
	end
end

function Creature:onEmblemChange(emblemId)
	local imagePath = getEmblemImagePath(emblemId)

	if imagePath then
		self:setEmblemTexture(imagePath)
	end
end

function Creature:hasRespawnBlock()
	local nameColor = self:getCustomInformationColor()

	return BlockRespawnNameColor.r == nameColor.r and BlockRespawnNameColor.g == nameColor.g and BlockRespawnNameColor.b == nameColor.b and BlockRespawnNameColor.a == nameColor.a
end

function Creature:getDistance(pos, manhattan)
	local creaturePos = self:getPosition()

	if not creaturePos then
		return 0
	end

	local xrange = math.abs(creaturePos.x - pos.x)
	local yrange = math.abs(creaturePos.y - pos.y)

	if manhattan then
		return xrange + yrange
	else
		return math.sqrt(xrange * xrange + yrange * yrange)
	end
end

function Creature:setFakeInvisible(invisible)
	self.fakeInvisible = invisible

	self:refreshFakeInvisibleOutfit()
end

function Creature:isFakeInvisible()
	return self.fakeInvisible
end

function Creature:refreshFakeInvisibleOutfit()
	if self:isFakeInvisible() then
		self.originalOutfit = self.originalOutfit or self:getOutfit()

		local newOutfit = self:getOutfit()

		newOutfit.type = 1
		newOutfit.auxType = 1
		newOutfit.invisible = true

		self:setOutfit(newOutfit)
	elseif self.originalOutfit then
		local currentOutfit = self:getOutfit()

		if currentOutfit.type == 1 or currentOutfit.auxType == 1 then
			self:setOutfit(self.originalOutfit)
		end

		self.originalOutfit = nil
	end
end

function Creature:getTalkPriority()
	return self.talkPriority or 0
end

function Creature:setGhostOpacity(opacity)
	self.ghostOpacity = opacity

	self:refreshGhostVisibility()
end

function Creature:refreshGhostVisibility(ghostTransparencyAlwaysVisible)
	if ghostTransparencyAlwaysVisible == nil then
		ghostTransparencyAlwaysVisible = g_settings.get("ghostTransparencyAlwaysVisible")
	end

	if self.ghostOpacity then
		if ghostTransparencyAlwaysVisible then
			self:setOutfitColor({
				g = 255,
				b = 255,
				r = 255,
				a = self.ghostOpacity
			})
			self:setBlockingTileOpacity(255)
		else
			self:setOutfitColor({
				g = 255,
				b = 255,
				a = 255,
				r = 255
			})
			self:setBlockingTileOpacity(self.ghostOpacity)
		end
	elseif ghostTransparencyAlwaysVisible then
		self:setOutfitColor({
			g = 255,
			b = 255,
			a = 255,
			r = 255
		})
	else
		self:setBlockingTileOpacity(255)
	end
end
