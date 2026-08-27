-- chunkname: @/assets/modules/gameui/uigamewatchmap.klua

UIGameWatchMap = extends(UIMap, "UIGameWatchMap")

function UIGameWatchMap.create()
	local gameMap = UIGameWatchMap.internalCreate()

	gameMap:setDraggable(false)
	gameMap:setKeepAspectRatio(true)
	gameMap:setDrawLights(false)
	gameMap:setPlaySounds(true)
	gameMap:setLimitVisibleRange(true)
	gameMap:setMaxZoomOut(DefaultGameMapVisibleDimension.height)
	gameMap:setZoom(DefaultGameMapVisibleDimension.height)
	gameMap:setVisibleDimension(DefaultGameMapVisibleDimension)
	gameMap:enableCameraTransition(0.1, EaseEquation.Cubic, EaseFunction.Out, false, true, 0.4, 0.8)

	return gameMap
end

function UIGameWatchMap:onMouseUp(mousePosition, mouseButton)
	if not self:getPosition(mousePosition) then
		return false
	end

	local tile = self:getTile(mousePosition)

	if tile then
		local lookThing = tile:getTopLookThing()
		local creatureThing = tile:getTopCreature()

		return g_gameActions.processMouseAction(mousePosition, mouseButton, nil, lookThing, nil, creatureThing, true)
	end

	return false
end
