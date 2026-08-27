-- chunkname: @/assets/modules/gameui/countwindow.klua

local countWindow

g_countWindow = {}

function g_countWindow.init()
	countWindow = g_styler:fork("countwindow"):createWidget("CountWindow", g_rootWidget)

	countWindow:setHeight(countWindow:getHeight() + dpunittopixels("42sp"))
	countWindow:hide()

	e_guarder = countWindow:createOrGetGuarder()

	e_guarder:connect(g_game, "onGameEnd", function()
		countWindow:hide()
	end)
	e_guarder:addEvent(function()
		countWindow:setParent(g_gameRootPanel)
	end)
	connect(countWindow, "onEscape", function()
		countWindow:hide()
	end)
end

function g_countWindow.terminate()
	countWindow = nil
end

function g_countWindow.moveStackableItem(item, toPos, confirmCallback, modifier)
	modifier = modifier or gameutil.getKeyboardModifier()

	if modifier == KeyboardModifier.Ctrl then
		if not toPos then
			return
		end

		g_game.move(item, toPos, item:getCount())

		return
	elseif modifier == KeyboardModifier.Shift then
		if not toPos then
			return
		end

		g_game.move(item, toPos, 1)

		return
	elseif modifier == KeyboardModifier.Alt then
		if not toPos then
			return
		end

		g_game.move(item, toPos, item:getCount() / 2)

		return
	end

	local itemBox = countWindow:child("item")
	local countSlider = countWindow:child("countSlider")
	local spinBox = countSlider:child("spinBox")
	local buttonOk = countWindow:child("buttonOk")
	local buttonCancel = countWindow:child("buttonCancel")
	local count = item:getCount()

	itemBox:setItemId(item:getId())
	itemBox:setItemCount(count)
	spinBox:clearText()
	countSlider:setMaximum(count)
	countSlider:setMinimum(1)
	countSlider:setValue(count)

	local function moveFunc()
		countSlider:forwardTransitions()

		if confirmCallback then
			confirmCallback(itemBox:getItemCount())
		else
			g_game.move(item, toPos, itemBox:getItemCount())
		end

		countWindow:hide()

		return true
	end

	local function cancelFunc()
		countWindow:hide()

		return true
	end

	countWindow.onEnter = moveFunc
	buttonOk.onClick = moveFunc
	buttonCancel.onClick = cancelFunc

	countWindow:show()
	countWindow:raise()
	countWindow:focus()
end
