-- chunkname: @/assets/modules/terminal/terminal.klua

local LogConfig = {
	[LogLevel.Debug] = {
		color = "lightGray"
	},
	[LogLevel.DebugGreen] = {
		color = "lightGreen"
	},
	[LogLevel.DebugPink] = {
		color = "lightPink"
	},
	[LogLevel.DebugBlue] = {
		color = "lightBlue"
	},
	[LogLevel.DebugYellow] = {
		color = "#b2b247"
	},
	[LogLevel.Warning] = {
		color = "lightYellow"
	},
	[LogLevel.Error] = {
		showPreview = true,
		color = "lightRed"
	},
	[LogLevel.Fatal] = {
		showPreview = true,
		color = "lightRed"
	},
	[LogLevel.Print] = {
		showPreview = true,
		color = "white"
	},
	[LogLevel.Server] = {
		html = true,
		color = "lightGray",
		showPreview = true
	}
}
local PhantomModes = {
	all = 2,
	errors = 1,
	none = 0
}
local Options = {
	scale = 1,
	maxLogLines = 200,
	maxLinesPerLabel = 10,
	phantomModeType = PhantomModes.errors
}
local MaxHistory = 1000
local MinLineHeight = 14
local oldenv = getfenv(0)

setfenv(0, _G)

_G.commandEnv = runinsandbox("commands")

setfenv(0, oldenv)

local logLocked = false
local commandTextEdit
local commandHistory = {}
local currentHistoryIndex = 0
local poped = false
local oldPos, oldSize
local firstShown = false
local cachedLines = {}
local disabled = false
local allLines = {}

local function navigateCommand(step)
	local numCommands = #commandHistory

	if numCommands > 0 then
		currentHistoryIndex = math.min(math.max(currentHistoryIndex + step, 0), numCommands)

		if currentHistoryIndex > 0 then
			local command = commandHistory[numCommands - currentHistoryIndex + 1]

			commandTextEdit:setText(command)
			commandTextEdit:moveCursorTextEnd()
		else
			commandTextEdit:clearText()
		end
	end
end

local function completeCommand()
	local cursorPos = commandTextEdit:getCursorIndex()

	if cursorPos == 0 then
		return
	end

	local commandBegin = commandTextEdit:getText():sub(1, cursorPos)
	local possibleCommands = {}
	local allVars = table.copy(_G)

	table.merge(allVars, commandEnv)

	for k, v in pairs(allVars) do
		if k:sub(1, cursorPos) == commandBegin then
			table.insert(possibleCommands, k)
		end
	end

	if #possibleCommands == 1 then
		commandTextEdit:setText(possibleCommands[1])
		commandTextEdit:moveCursorTextEnd()
	elseif #possibleCommands > 0 then
		print(">> " .. commandBegin)

		local expandedComplete = commandBegin
		local done = false

		while not done do
			cursorPos = #commandBegin + 1

			if cursorPos > #possibleCommands[1] then
				break
			end

			expandedComplete = commandBegin .. possibleCommands[1]:sub(cursorPos, cursorPos)

			for i, v in ipairs(possibleCommands) do
				if v:sub(1, #expandedComplete) ~= expandedComplete then
					done = true
				end
			end

			if not done then
				commandBegin = expandedComplete
			end
		end

		commandTextEdit:setText(commandBegin)
		commandTextEdit:moveCursorTextEnd()

		for i, v in ipairs(possibleCommands) do
			print(v)
		end
	end
end

function writeCommand(text)
	commandTextEdit:setText(text)
end

function doCommand()
	local currentCommand = commandTextEdit:getText()

	executeCommand(currentCommand)

	if commandTextEdit then
		commandTextEdit:clearText()
	end

	return true
end

local function onLog(level, message, time)
	if logLocked then
		return
	end

	logLocked = true

	if not disabled then
		addLine(message, nil, LogConfig[level])

		if level == LogLevel.Error and not e_terminalWindow:isVisible() then
			showMinimal()
		end
	end

	logLocked = false
end

function init()
	e_styler = g_rootStyler:fork("options"):import("terminal")
	e_terminalWindow = e_styler:createWidget("Terminal", g_rootWidget)
	e_previewPanel = e_styler:createWidget("PreviewPanel", g_rootWidget)
	e_previewGuarder = guarder.new()
	e_guarder = guarder.new(e_previewGuarder, e_terminalWindow, e_previewPanel)

	e_terminalBuffer:setAlwaysScrollMaximum(true)
	e_terminalWindow:setVisible(false)

	commandHistory = g_settings.getTable("terminal-history") or {}
	commandTextEdit = e_terminalWindow:getChildById("commandTextEdit")

	loadOptions()
	enable()
	commandTextEdit:bindKeyPress("Up", function()
		navigateCommand(1)
	end)
	commandTextEdit:bindKeyPress("Down", function()
		navigateCommand(-1)
	end)
	commandTextEdit:bindKeyPress("Ctrl+C", function(w)
		if w:hasSelection() then
			return false
		end

		w:clearText()

		return true
	end)
	commandTextEdit:bindKeyDown("Tab", completeCommand)
	commandTextEdit:bindKeyDown("Enter", doCommand)
	e_terminalWindow:bindKeyDown("Escape", hide)
	e_terminalWindow:bindKeyDown("Ctrl+R", clear)
	e_terminalWindow:bindKeyDown("Ctrl+W", popWindow)
	e_terminalWindow:bindKeyDown("Ctrl+=", increaseScale)
	e_terminalWindow:bindKeyDown("Ctrl+-", decreaseScale)
	e_guarder:connect(g_logger, "onLog", onLog)

	if _G.terminalLines then
		for _, line in pairs(_G.terminalLines) do
			addLine(line.text, line.color, line.config)
		end
	end
end

function terminate()
	disabled = true

	g_settings.set("terminal-history", commandHistory)

	if firstShown then
		if poped then
			oldPos = e_terminalWindow:getPosition()
			oldSize = e_terminalWindow:getSize()
		end

		local settings = {
			size = oldSize,
			pos = oldPos,
			poped = poped
		}

		if poped then
			settings.size = e_terminalWindow:getSize()
			settings.pos = e_terminalWindow:getPosition()
		end

		g_settings.set("terminal-window", settings)
	end

	g_rootWidget:unbindKeyDown("Ctrl+T", toggle)
	e_guarder:destroy()

	commandEnv = nil
	_G.terminalLines = allLines
end

function popWindow()
	if poped then
		oldPos = e_terminalWindow:getPosition()
		oldSize = e_terminalWindow:getSize()

		e_terminalWindow:fill("parent")
		e_terminalWindow:setOn(false)
		e_terminalOptions:setOn(false)
		e_terminalScroll:setMarginTop(0)
		e_terminalScroll:setMarginBottom(0)
		e_terminalScroll:setMarginRight(0)
		e_minimizeButton:check()

		poped = false
	else
		e_terminalWindow:breakAnchors()
		e_terminalWindow:setOn(true)
		e_terminalOptions:setOn(true)

		local size = oldSize or {
			width = g_window.getWidth() / 2,
			height = g_window.getHeight() / 2
		}

		e_terminalWindow:setSize(size)

		local pos = oldPos or {
			x = (g_window.getWidth() - e_terminalWindow:getWidth()) / 2,
			y = (g_window.getHeight() - e_terminalWindow:getHeight()) / 2
		}

		e_terminalWindow:setPosition(pos)
		e_terminalScroll:setMarginBottom(1)
		e_terminalScroll:setMarginRight(1)
		e_terminalWindow:bindRectToParent()
		e_minimizeButton:uncheck()

		poped = true
	end
end

function configShow()
	if not firstShown then
		local settings = g_settings.getTable("terminal-window")

		if settings then
			if settings.size then
				oldSize = settings.size
			end

			if settings.pos then
				oldPos = settings.pos
			end

			if settings.poped then
				popWindow()
			end
		end

		firstShown = true
	end
end

function toggle()
	if e_terminalWindow:isVisible() then
		hide()
		enableAutoScroll()
		e_terminalScroll:setValue(e_terminalScroll:getMaximum())
	else
		show(nil, true)
	end
end

function show(silent, userToggle)
	if not userToggle and Options.phantomMode then
		return
	end

	configShow()
	e_previewGuarder:releaseAll()
	e_previewPanel:destroyChildren()
	e_terminalWindow:show()
	e_terminalWindow:raise()

	if not silent then
		e_terminalWindow:focus()
	end

	emit(g_game, "onTerminalShow")
end

function showMinimal()
	if Options.phantomMode then
		return
	end

	configShow()

	if not poped then
		popWindow()
	end

	e_previewGuarder:releaseAll()
	e_previewPanel:destroyChildren()
	e_terminalWindow:show()
	e_terminalWindow:raise()
end

function toggleOptions()
	if e_terminalOptionsPanel:isVisible() then
		hideOptions()
	else
		showOptions()
	end
end

function hide()
	e_terminalWindow:hide()
	hideOptions()

	return true
end

function showOptions()
	e_terminalOptionsPanel:show()
	e_terminalOptionsPanel:focus()
	e_terminalOptionsPanel:grabMouse()
end

function hideOptions()
	if not e_terminalOptionsPanel:isExplicitlyVisible() then
		return
	end

	e_terminalOptionsPanel:hide()
	e_terminalOptionsPanel:ungrabMouse()
end

function enable()
	g_rootWidget:bindKeyDown("Ctrl+T", toggle)

	disabled = false
end

function disable()
	g_rootWidget:unbindKeyDown("Ctrl+T", toggle)

	disabled = true
end

function isDisabled()
	return disabled
end

function flushLines()
	local newLines = cachedLines
	local numLines = e_terminalBuffer:getChildCount() + #newLines

	cachedLines = {}

	if #newLines == 0 then
		return
	end

	for _, line in pairs(newLines) do
		local config = line.config
		local text = line.text
		local label

		if e_terminalBuffer:getChildCount() >= Options.maxLogLines and e_terminalBuffer:isAlwaysScrollMaximum() then
			label = e_terminalBuffer:getChildByIndex(1)

			label:setChanged(false)
			table.remove(allLines, 1)
		else
			if config.html and string.find(text, "<[^>]*>") then
				label = e_styler:createWidget("TerminalHtmlLabel", e_terminalBuffer)
				label.isHtml = true
			else
				label = e_styler:createWidget("TerminalLabel", e_terminalBuffer)
			end

			label:setId("terminalLabel" .. tostring(e_terminalBuffer:getChildCount() + 1))
			connect(label, "onElementClick", function(lbl, tag, id, url)
				return emit(g_game, "onTerminalClick", lbl, tag, id, url)
			end)

			label.onChangeChange = onLabelChangedChange
			label.onClick = onLabelClick
			label.onDragEnter = onLabelDragEnter
			label.onDragLeave = onLabelDragLeave
			label.onDragMove = onLabelDragMove
		end

		label.text = text

		local color = config.color

		if label.isHtml then
			if not string.match(color, "#") then
				color = Color.fromAlias(color)

				label:setHTML("<html style=\"color:" .. string.format("rgba(%s, %s, %s, %s)", color.r, color.g, color.b, color.a / 255) .. "\">" .. text .. "</html>")
			else
				label:setHTML("<html style=\"color:" .. color .. "\">" .. text .. "</html>")
			end
		else
			label:setText(text)

			label.lineCount = label:getTextLineCount()

			label:setColor(color)
		end

		onLabelChangedChange(label, false)
		label:setOn(line.on)
		label:raise()
		scaleLabel(label)
		table.insert(allLines, {
			text = line.text,
			config = line.config
		})
	end
end

function scaleLabel(label, scale)
	if not scale then
		if Options.scale == 1 then
			return
		end

		scale = Options.scale
	end

	if not label.isHtml then
		if not label.baseFontSize then
			label.baseFontSize = label:getFontSize()
		end

		label:setFontSize(math.round(label.baseFontSize * scale))
	else
		local css = label:getCSS()

		if not label.baseFontSize then
			label.baseFontSize = tonumber(css:match("font[-]size: (%d+)px"))
		end

		css = css:gsub("font(-)size%D+%d+px", string.format("font-size: %dpx", math.round(label.baseFontSize * scale)))

		label:setCSS(css)
	end

	onLabelChangedChange(label, label:isChanged())
end

function setScale(scale)
	scale = math.clamp(scale, 0.7, 3)

	if scale == Options.scale then
		return
	end

	e_scaleValue:setText(string.format("%d%%", math.round(100 * scale)))
	e_scaleValue:show()
	e_guarder:rescheduleEvent("hide-scale-value", function()
		e_scaleValue:hide()
	end, 2000)

	Options.scale = scale

	updateOptions()
	updateTerminalWidgetsScale(scale)

	for label in ivalues(e_terminalBuffer:getChildren()) do
		scaleLabel(label, scale)
	end
end

function updateTerminalWidgetsScale(scale)
	scale = scale or Options.scale

	for child in ivalues(e_terminalWindow:getChildren()) do
		if child.baseFontSize then
			child:setFontSize(child.baseFontSize * scale)
		end

		if child.baseHeight then
			child:setHeight(child.baseHeight * scale)
		end
	end
end

function increaseScale()
	setScale(Options.scale + 0.1)
end

function decreaseScale()
	setScale(Options.scale - 0.1)
end

function updateOptions()
	g_settings.set("terminal-options", Options)
end

function loadOptions()
	e_phantomModeDisplay:addOption("None", PhantomModes.none)
	e_phantomModeDisplay:addOption("Errors and prints", PhantomModes.errors)
	e_phantomModeDisplay:addOption("All", PhantomModes.all)
	e_phantomModeDisplay:setData(PhantomModes.errors)
	e_phantomModeDisplayLabel:hide()

	local settings = g_settings.getTable("terminal-options")

	if not settings then
		return
	end

	if tonumber(settings.maxLogLines) then
		Options.maxLogLines = tonumber(settings.maxLogLines)

		e_logCount:child("countEdit"):setText(Options.maxLogLines)
	end

	if tonumber(settings.maxLinesPerLabel) then
		Options.maxLinesPerLabel = tonumber(settings.maxLinesPerLabel)

		e_lineCount:child("countEdit"):setText(Options.maxLinesPerLabel)
	end

	if settings.phantomMode then
		Options.phantomMode = true

		e_phantomMode:check()
		e_phantomModeDisplayLabel:show()
	end

	if settings.phantomModeType then
		Options.phantomModeType = settings.phantomModeType

		e_phantomModeDisplay:setData(settings.phantomModeType)
	end

	if tonumber(settings.scale) then
		Options.scale = tonumber(settings.scale)

		updateTerminalWidgetsScale()
	end
end

function changeMaxLogLinesCount(count)
	if count ~= Options.maxLogLines then
		Options.maxLogLines = count

		e_logCount:child("countEdit"):setText(count)
		updateOptions()
		refreshLines()
	end
end

function changeMaxLineCount(count)
	if count ~= Options.maxLinesPerLabel then
		Options.maxLinesPerLabel = count

		e_lineCount:child("countEdit"):setText(count)
		updateOptions()

		for _, widget in ipairs(e_terminalBuffer:getChildren()) do
			onLabelChangedChange(widget, widget:isChanged())
		end
	end
end

function enableAutoScroll()
	refreshLines()
	e_terminalBuffer:setAlwaysScrollMaximum(true)
end

function disableAutoScroll()
	e_terminalBuffer:setAlwaysScrollMaximum(false)
end

function refreshLines()
	local childCount = e_terminalBuffer:getChildCount()

	if childCount > Options.maxLogLines then
		for i = Options.maxLogLines + 1, childCount do
			table.remove(allLines, 1)
			e_terminalBuffer:getChildByIndex(1):destroy()
		end
	end
end

function onLabelChangedChange(widget, changed)
	local maxHeight = MinLineHeight * Options.scale * Options.maxLinesPerLabel

	if widget.isHtml then
		if maxHeight >= widget:getHTMLHeight() then
			widget:setCustomState("multiline", false)
		else
			widget:setCustomState("multiline", true)
		end
	elseif widget.lineCount <= Options.maxLinesPerLabel then
		widget:setCustomState("multiline", false)
	else
		widget:setCustomState("multiline", true)
	end

	if changed then
		if widget.isHtml then
			widget:setPageVerticalAutoResize(true)
			widget:setHeight(widget:getHTMLHeight())
		else
			widget:setTextMaxLines(-1)
		end
	elseif widget.isHtml then
		widget:setHeight(math.min(widget:getHTMLHeight(), maxHeight))
		widget:setPageVerticalAutoResize(false)
	else
		widget:setTextMaxLines(Options.maxLinesPerLabel)
	end
end

function onLabelClick(widget, mousePos, mouseButton)
	if mouseButton ~= MouseButton.Right then
		local changed = not widget:isChanged()

		widget:setChanged(changed)

		return
	end

	local menu = e_styler:createWidget("TerminalPopupMenu", g_rootWidget)

	menu:addOption(tr("Copy"), function()
		g_window.setClipboardText(widget.text)
	end)

	for match in widget.text:gmatch("{%s*x%s*=%s*%d+%s*,%s*y%s*=%s*%d+%s*,%s*z%s*=%s*%d+%s*}") do
		menu:addOption(tr("Copy") .. " " .. match, function()
			g_window.setClipboardText(match)
		end)
	end

	menu:display(mousePos)
end

function onLabelDragEnter(widget, mousePos)
	return e_terminalWindow:onDragEnter(mousePos)
end

function onLabelDragLeave(widget, droppedWidget, mousePos)
	return e_terminalWindow:onDragLeave(e_terminalWindow, mousePos)
end

function onLabelDragMove(widget, mousePos, mouseMoved)
	return e_terminalWindow:onDragMove(mousePos, mouseMoved)
end

function onOptionCheckedChange(self, checked)
	Options[self:getId()] = checked

	updateOptions()

	if self == e_phantomMode then
		e_phantomModeDisplayLabel:setVisible(checked)
	end
end

function onOptionCountChange(self)
	local countEdit = self:child("countEdit")
	local count = math.max(1, tonumber(countEdit:getText()) or self.defaultValue)

	self.countChangeCallback(count)
end

function onOptionLineCountChange(self)
	local countEdit = self:child("countEdit")
	local count = math.max(1, tonumber(countEdit:getText()) or self.defaultValue)

	self.lineCountChangeCallback(count)
end

function onPhantomModeDisplayEdit(text, data)
	Options.phantomModeType = data

	updateOptions()
end

function onDestroyOptionComboBoxMenu()
	if e_terminalOptionsPanel:isActive() then
		e_terminalOptionsPanel:grabMouse()
	end
end

function onOptionsMouseDown(self, mousePos)
	if not self:containsPoint(mousePos) then
		hideOptions()
	end

	return true
end

function onTerminalScrollValueChange(self, value, delta, userEdit)
	if value == self:getMaximum() then
		enableAutoScroll()
	elseif userEdit then
		disableAutoScroll()
	end
end

function onTerminalScrollHeightChange(self, oldHeight, height)
	if not e_terminalBuffer:isAlwaysScrollMaximum() then
		e_terminalScroll:decrement(height - oldHeight)
	end
end

function addLine(text, color, config)
	if disabled then
		return
	end

	config = config or {
		color = color
	}

	e_guarder:rescheduleEvent("flush-lines", flushLines, 10)

	local on = false

	if text:countch("\n") > 1 then
		on = true
	end

	text = string.gsub(text, "\t", "    ")

	table.insert(cachedLines, {
		text = text,
		config = config,
		on = on
	})

	if not e_terminalWindow:isExplicitlyVisible() and Options.phantomMode and (Options.phantomModeType == PhantomModes.all or config.showPreview and Options.phantomModeType == PhantomModes.errors) then
		addLinePreview(text, config.color)
	end
end

function addLinePreview(text, color)
	if not firstShown then
		configShow()
	end

	if e_previewPanel:getChildCount() >= Options.maxLogLines then
		local firstChild = e_previewPanel:getChildByIndex(1)

		e_previewGuarder:release(firstChild:getId())
		firstChild:destroy()
	end

	local previewLabel = e_styler:createWidget("PreviewLabel", e_previewPanel)
	local labelId = previewLabel:getId():gsub("widget", "terminalPreviewLabel")

	previewLabel:setId(labelId)
	previewLabel:setFontSize(previewLabel:getFontSize() * Options.scale)
	previewLabel:setText(text)

	if color then
		previewLabel:setColor(color)
	end

	previewLabel:change()
	e_previewPanel:raise()
	e_previewPanel:show()
	e_previewGuarder:rescheduleEvent(labelId, function()
		if previewLabel:isDestroyed() then
			return
		end

		local transitionEffect = previewLabel:applyTransition("opacity", 0, "1000ms")

		transitionEffect:setFinishedCallback(function(self, skipped)
			if not skipped then
				self:destroy()
			end
		end)
	end, 5000)
end

function executeCommand(command)
	if command == nil or #command == 0 then
		return
	end

	addLine("> " .. command, "#ffffff")
	emit(g_game, "onExecuteTerminalCommand", command)

	currentHistoryIndex = 0

	if #commandHistory == 0 or commandHistory[#commandHistory] ~= command then
		table.insert(commandHistory, command)

		if #commandHistory > MaxHistory then
			table.remove(commandHistory, 1)
		end
	end

	local realCommand

	if string.sub(command, 1, 1) == "=" then
		realCommand = "console.log(" .. string.sub(command, 2) .. ")"
	else
		realCommand = command
	end

	local func, err = loadstring(realCommand, "@")

	if not func then
		local command_name = command:match("^([%w_]+)[%s]*.*")

		if command_name then
			local args = string.split(command:match("^[%w_]+[%s]*(.*)"), " ")

			if commandEnv[command_name] and type(commandEnv[command_name]) == "function" then
				function func()
					modules.terminal.commandEnv[command_name](unpack(args, 1, table.maxn(args)))
				end
			elseif command_name == command then
				addLine("ERROR: command not found", "red")

				return
			end
		end
	end

	if not func then
		addLine("ERROR: incorrect lua syntax: " .. err:sub(5), "red")

		return
	end

	setfenv(func, commandEnv)

	local ok, ret = pcall(func)

	if ok then
		if ret then
			addLine(ret, "white")
		end
	else
		addLine("ERROR: command failed: " .. ret, "red")
	end
end

function clear()
	e_terminalBuffer:destroyChildren()

	cachedLines = {}
	allLines = {}
end

function getTerminal()
	return e_terminalWindow
end
