-- chunkname: @/assets/modules/game_hints/hints.klua

local p_animations = {}
local p_arrows = {}
local p_blackScreens = {}

function init()
	e_styler = g_styler:fork("hints")
	e_guarder = guarder.new()

	e_guarder:connect(g_game, "onGameStart", online)
	e_guarder:connect(g_game, "onGameEnd", offline)
	HintsBootstrap.init()
	HintsTutorial.init()

	if g_game.isOnline() then
		online()
	end
end

function terminate()
	HintsBootstrap.terminate()
	HintsTutorial.terminate()
	e_guarder:destroy()
end

function online()
	HintsBootstrap.online()
	HintsTutorial.online()
end

function offline()
	HintsBootstrap.offline()
	HintsTutorial.offline()
	removeAllHints()
end

function removeHints(groupName)
	removeAnimations(groupName)
	removeArrows(groupName)
	removeBlackScreen(groupName)
end

function removeAllHints()
	removeAllAnimations()
	removeAllArrows()
	destroyBlackScreen(true)
end

function animateWidget(groupName, widget, property, params, defaultValue, duration)
	if duration then
		widget.finishAnimationEvent = e_guarder:scheduleEvent(function()
			removeAnimation(widget)
		end, duration)
	end

	local animation = widget:applyAnimation(property, unpack(params))

	groupName = groupName or "default"

	if not p_animations[groupName] then
		p_animations[groupName] = {}
	end

	if not _.findWhere(p_animations[groupName], {
		widget = widget
	}) then
		connect(widget, "onDestroy", removeAnimation)
	end

	table.insert(p_animations[groupName], {
		animation = animation,
		defaultValue = defaultValue,
		delay = params[1]:split(" ")[1],
		property = property,
		widget = widget
	})

	widget.groupName = groupName

	return animation
end

function removeAnimation(widget)
	local groupName = widget.groupName

	if groupName and p_animations[groupName] then
		local animationInfo = _.findWhere(p_animations[groupName], {
			widget = widget
		})

		if not animationInfo then
			return
		end

		if not widget:isDestroyed() then
			animationInfo.animation:cancel()
			widget:applyTransition(animationInfo.property, animationInfo.defaultValue, animationInfo.delay)
		end

		_.pull(p_animations[groupName], animationInfo)
	end

	if widget.finishAnimationEvent then
		e_guarder:release(widget.finishAnimationEvent)

		widget.finishAnimationEvent = nil
	end

	disconnect(widget, "onDestroy", removeAnimation)
end

function removeAnimations(groupName)
	groupName = groupName or "default"

	local group = p_animations[groupName]

	if not group then
		return
	end

	for i = #group, 1, -1 do
		animation = group[i]

		removeAnimation(animation.widget)
	end

	p_animations[groupName] = nil
end

function removeAllAnimations()
	for groupName in pairs(p_animations) do
		removeAnimations(groupName)
	end
end

function showArrow(groupName, anchors, duration, rotation, parent, size, fromPosition, toPosition)
	local arrowWidget = e_styler:createWidget("HintArrow", parent or g_gameRootPanel)

	if anchors then
		for anchor in ivalues(anchors) do
			if #anchor == 2 then
				anchor[3] = anchor[1]
			end

			arrowWidget:addAnchor(anchor[1], anchor[2], anchor[3])
		end
	end

	if duration then
		arrowWidget.hideEvent = e_guarder:scheduleEvent(function()
			removeArrow(arrowWidget)
		end, duration)
	end

	if rotation then
		arrowWidget:setRotation(rotation)
	end

	if size then
		arrowWidget:setHeight(size)
		arrowWidget:setIconSource(string.format(arrowWidget.baseIcon, tostring(size)))
	end

	if fromPosition then
		if type(fromPosition) == "boolean" then
			arrowWidget:setPosition({
				x = g_window.getWidth() / 2 - arrowWidget:getWidth() / 2,
				y = g_window.getHeight() / 2 - arrowWidget:getHeight() / 2
			})
		else
			arrowWidget:setPosition(fromPosition)
		end

		if toPosition then
			if toPosition.x then
				arrowWidget:applyTransition("x", toPosition.x, "2s cubic")
			end

			if toPosition.y then
				arrowWidget:applyTransition("y", toPosition.y, "2s cubic")
			end
		end
	end

	groupName = groupName or "default"

	if not p_arrows[groupName] then
		p_arrows[groupName] = {}
	end

	table.insert(p_arrows[groupName], {
		widget = arrowWidget
	})

	arrowWidget.groupName = groupName

	e_guarder:acquire(arrowWidget)

	return arrowWidget
end

function removeArrow(widget)
	local groupName = widget.groupName

	if groupName and p_arrows[groupName] then
		_.pull(p_arrows[groupName], _.findWhere(p_arrows[groupName], {
			widget = widget
		}))
	end

	if widget.hideEvent then
		e_guarder:release(widget.hideEvent)
	end

	e_guarder:release(widget)
end

function removeArrows(groupName)
	groupName = groupName or "default"

	if not p_arrows[groupName] then
		return
	end

	for _, arrow in pairs(p_arrows[groupName]) do
		removeArrow(arrow.widget)
	end

	p_arrows[groupName] = nil
end

function removeAllArrows()
	for groupName in pairs(p_arrows) do
		removeArrows(groupName)
	end
end

function showBlackScreen(groupName)
	groupName = groupName or "default"

	local fadeIn
	local blackScreen = g_gameMapPanel:child("blackScreen")

	if not blackScreen then
		blackScreen = e_styler:createWidget("BlackScreen", g_gameMapPanel)
		fadeIn = true
	elseif blackScreen.fadeOut then
		blackScreen.fadeOut:cancel()

		blackScreen.fadeOut = nil
		fadeIn = true
	end

	if fadeIn then
		blackScreen:applyTransition("background-color", "#0008", "1s cubic")
	end

	if not table.contains(p_blackScreens, groupName) then
		table.insert(p_blackScreens, groupName)
	end
end

function removeBlackScreen(groupName)
	_.pull(p_blackScreens, groupName)

	if table.empty(p_blackScreens) then
		destroyBlackScreen()
	end
end

function destroyBlackScreen(now)
	local blackScreen = g_gameMapPanel:child("blackScreen")

	if blackScreen then
		if now then
			blackScreen:destroy()
		else
			blackScreen:cancelTransitions()

			local transition = blackScreen:applyTransition("background-color", "alpha", "0.5s cubic")

			transition:setFinishedCallback(function(self)
				self:destroy()
			end)

			blackScreen.fadeOut = transition
		end
	end
end
