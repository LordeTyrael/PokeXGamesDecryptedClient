-- chunkname: @/assets/modules/game_textwindow/textwindow.klua

local windows = {}

function init()
	e_styler = g_styler:fork("textwindow")
	e_guarder = guarder.new()

	e_guarder:connect(g_game, "onEditText", onGameEditText)
	e_guarder:connect(g_game, "onEditList", onGameEditList)
	e_guarder:connect(g_game, "onGameEnd", destroyWindows)
end

function terminate()
	e_guarder:destroy()
end

function destroyWindows()
	for _, window in pairs(windows) do
		e_guarder:release(window)
	end

	windows = {}
end

function onGameEditText(id, itemId, maxLength, text, writter, time)
	local textWindow = e_styler:createWidget("TextWindow", g_gameRootPanel)
	local writeable = maxLength > #text and maxLength > 0
	local textItem = textWindow:getChildById("textItem")
	local description = textWindow:getChildById("description")
	local textEdit = textWindow:getChildById("text")
	local okButton = textWindow:getChildById("okButton")
	local cancelButton = textWindow:getChildById("cancelButton")
	local textScroll = textWindow:getChildById("textScroll")
	local textLimit = textWindow:rchild("textLimit")

	textItem:setItemId(itemId)
	textEdit:setMaxLength(maxLength)
	textEdit:setText(text)
	textEdit:setEditable(writeable)
	textEdit:setCursorVisible(writeable)

	local focusable = writeable or #text > 0

	textEdit:setFocusable(focusable)
	textEdit:setPhantom(not focusable)

	local placeholder

	if writeable then
		textEdit:focus()
		textEdit:moveCursorLineEnd()

		placeholder = tr("You can enter a new text.")

		textLimit:setText(string.format(textLimit.baseText, #text, maxLength))
	else
		placeholder = tr("It is empty.")

		textLimit:clearText()
	end

	textEdit:setPlaceholder(placeholder)
	textLimit:setVisible(writeable)

	local desc = ""

	if writter and #writter > 0 then
		desc = tr("You read the following, written by \n%s", writter)

		if time and #time > 0 then
			desc = desc .. tr(" on %s.", time)
		end
	elseif time and #time > 0 then
		desc = tr("You read the following, written on \n%s.", time)
	end

	description:setText(desc)
	textEdit:setChecked(#desc == 0)

	if not writeable then
		textWindow:setText(tr("Read Text"))
		cancelButton:hide()
		okButton:check()
	else
		textWindow:setText(tr("Edit Text"))
	end

	local function destroy()
		e_guarder:release(textWindow)
		table.removevalue(windows, textWindow)
	end

	local function doneFunc()
		if writeable then
			g_game.editText(id, textEdit:getText())
		end

		destroy()
	end

	local function onEnterFunc()
		if not writeable then
			destroy()
		elseif #textEdit:getText() == 0 then
			doneFunc()
		end

		return true
	end

	local function onWindowTextChange(widget, text)
		local textLength = #text

		textLimit:setText(string.format(textLimit.baseText, textLength, maxLength))
		textLimit:setChanged(textLength > maxLength)
	end

	connect(okButton, "onClick", doneFunc)
	connect(cancelButton, "onClick", destroy)
	connect(textWindow, "onEscape", destroy)
	connect(textWindow, "onEnter", onEnterFunc)
	connect(textEdit, "onTextChange", onWindowTextChange)
	table.insert(windows, textWindow)
	e_guarder:acquire(textWindow)
end

function onGameEditList(id, doorId, text)
	local textWindow = e_styler:createWidget("TextWindow", g_gameRootPanel)
	local textItem = textWindow:getChildById("textItem")
	local textEdit = textWindow:getChildById("text")
	local description = textWindow:getChildById("description")
	local okButton = textWindow:getChildById("okButton")
	local cancelButton = textWindow:getChildById("cancelButton")

	description:hide()
	textItem:off()
	textEdit:setMaxLength(8192)
	textEdit:setText(text)
	textEdit:setPlaceholder(tr("Enter one name per line."))
	textEdit:setEditable(true)
	textEdit:focus()
	textEdit:moveCursorLineEnd()
	textWindow:setText(tr("Edit List"))

	local function destroy()
		e_guarder:release(textWindow)
		table.removevalue(windows, textWindow)
	end

	local function doneFunc()
		g_game.editList(id, doorId, textEdit:getText())
		destroy()
	end

	local function onEnterFunc()
		if #textEdit:getText() == 0 then
			doneFunc()
		end

		return true
	end

	connect(okButton, "onClick", doneFunc)
	connect(cancelButton, "onClick", destroy)
	connect(textWindow, "onEscape", destroy)
	connect(textWindow, "onEnter", onEnterFunc)
	table.insert(windows, textWindow)
	e_guarder:acquire(textWindow)
end
