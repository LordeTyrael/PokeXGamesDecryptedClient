-- chunkname: @/assets/modules/gameui/uimovepopup.klua

UIMovePopup = extends(UIWidget, "UIMovePopup")

function UIMovePopup.create()
	local movePopup = UIMovePopup.internalCreate()

	return movePopup
end

local function addMoveType(widget, typeName)
	local typeId = table.find(MoveTypes, typeName)

	if not typeId then
		return
	end

	local typeWidget = g_styler:createWidget("PokemonType", widget)

	typeWidget:setImageClip(string.format(typeWidget.baseImageClip, 24 * (typeId - 1)))
	typeWidget:setTooltip(string.capitalize(MoveTypesName[typeName] or typeName))
end

local function addMoveEffect(widget, effectName)
	local effectId = table.find(MoveEffects, effectName)

	if not effectId then
		return
	end

	local effectWidget = g_styler:createWidget("PokemonEffect", widget)

	effectWidget:setImageClip(string.format(effectWidget.baseImageClip, 24 * (effectId - 1)))
	effectWidget:setTooltip(string.capitalize(effectName))
end

function UIMovePopup:update(move)
	self:rchild("icon"):setItemId(move.icon)
	self:rchild("name"):setText(move.name)

	local levelLabel = self:rchild("level")

	if move.trigger == "wild" then
		levelLabel:setText(tr("Wild Pokémon"))
		levelLabel:setChecked(true)
	else
		levelLabel:setText(tr("Level %d", move.level))
		levelLabel:setChecked(g_localPlayer and g_localPlayer:getLevel() < move.level)
	end

	local desc = self:rchild("desc")

	desc:setText("")
	desc:setText(move.desc)

	local isPassive = type(move.type) ~= "string" and _.contains(move.type, "passive")

	if isPassive then
		self:rchild("cooldown"):setText(tr("Passive"))
	elseif move.cooldown then
		local cooldownText = string.format("%s %ds", tr("Cooldown"), move.cooldown)

		if move.cooldownPvp then
			cooldownText = string.format("%s (%ds PVP)", cooldownText, move.cooldownPvp)
		end

		self:rchild("cooldown"):setText(cooldownText)
	else
		self:rchild("cooldown"):setText(tr("No cooldown"))
	end

	local propsPanel = self:child("moveProps")

	propsPanel:destroyChildren()

	if move.type then
		if type(move.type) == "string" then
			move.type = string.explode(move.type, "/")
		end

		for typeName in values(move.type) do
			if typeName ~= "passive" then
				addMoveType(propsPanel, typeName)
			end
		end
	end

	if move.effect then
		if type(move.effect) == "string" then
			move.effect = string.explode(move.effect, "/")
		end

		for effectName in values(move.effect) do
			addMoveEffect(propsPanel, effectName)
		end
	end

	local element = g_styler:createWidget("PokemonElement", propsPanel)

	gameutil.updateMoveElement(element, move.element)
end

function UIMovePopup:updatePosition()
	local mousePos = g_mouse.getCursorPosition()
	local width, height = self:getWidth(), self:getHeight()
	local invertX, invertY

	if self:isInverted() then
		invertX = mousePos.x - width >= 0
		invertY = mousePos.y - height >= 0
	else
		invertX = mousePos.x + 2 + width > g_window:getWidth()
		invertY = mousePos.y + 2 + height > g_window:getHeight()
	end

	local x = invertX and mousePos.x - width or mousePos.x + 2
	local y = invertY and mousePos.y - height or mousePos.y + 2

	self.ignoreGeometryUpdate = true

	self:move(x, y)

	self.ignoreGeometryUpdate = nil
end

function UIMovePopup:setInverted(inverted)
	self.inverted = inverted
end

function UIMovePopup:isInverted()
	return toboolean(self.inverted)
end

function UIMovePopup:onGeometryChange()
	if self.ignoreGeometryUpdate or not self:isInverted() or not self:isExplicitlyVisible() then
		return
	end

	self:updatePosition()
end
