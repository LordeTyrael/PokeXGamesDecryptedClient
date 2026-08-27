-- chunkname: @/assets/modules/game_confirmation/minigame_mastermind.klua

Mastermind = {}

local p_currentPasswordIndex
local p_playerPassword = {}
local p_password = {}
local p_currentTryRowIndex = 1
local p_images
local p_opcode = AdditionalExtendedIds.Confirmation

function Mastermind.init()
	e_mastermindStyler = g_styler:fork("minigame_mastermind")
	e_mastermindWindow = e_mastermindStyler:createWidget("MastermindWindow", g_gameRootPanel)
	e_mastermindOptions = e_mastermindStyler:createWidget("OptionsPanel", g_gameRootPanel)
	e_mastermindGuarder = guarder.new(e_mastermindWindow, e_mastermindOptions)

	e_mastermindGuarder:connect(g_game, "onGameEnd", Mastermind.hide)
end

function Mastermind.terminate()
	e_mastermindGuarder:destroy()
end

function Mastermind.hide()
	e_mastermindWindow:hide()
	e_mastermindOptions:hide()
end

function Mastermind.hideOptions()
	e_mastermindOptions:hide()
	e_mastermindWindow:focus()
end

function Mastermind.openOptionsPanel()
	e_mastermindOptions:raiseActivate()
end

function Mastermind.openMainWindow(config)
	p_currentTryRowIndex = 1
	p_playerPassword = {}
	p_images = Mastermind.getOptions(config.theme, config.optionsSize)
	p_password = Mastermind.generatePassword(config.passwordSize)

	Mastermind.createInterface(config.chances)
	e_mastermindWindow:raiseActivate()
end

function Mastermind.getOptions(theme, optionsSize)
	local allOptions = MASTERMIND_IMAGES[theme]
	local options = {}

	for option in ivalues(table.copyShuffled(allOptions)) do
		if #options == optionsSize then
			return options
		end

		table.insert(options, option)
	end
end

function Mastermind.generatePassword(size)
	local password = {}

	for i = 1, size do
		table.insert(password, math.random(1, #p_images))
	end

	return password
end

function Mastermind.createInterface(chances)
	local panel = e_mastermindWindow:getChildById("numbersPanel")

	panel:destroyChildren()

	local passwordPlayerPanel = e_mastermindWindow:getChildById("passwordPlayerPanel")

	passwordPlayerPanel:destroyChildren()

	local passwordSize = #p_password
	local panelWidth = MASTERMIND_PANEL_WIDTH * passwordSize

	e_mastermindWindow:setWidth(panelWidth)

	for i = 1, chances do
		local passwordTryRow = e_mastermindStyler:createWidget("PasswordTryRow", panel, i)

		for _ = 1, passwordSize do
			e_mastermindStyler:createWidget("TryButton", passwordTryRow)
		end

		e_mastermindStyler:createWidget("AuxWidget", passwordTryRow, "auxWidget")
	end

	for index = 1, passwordSize do
		local passwordPlayerButton = e_mastermindStyler:createWidget("PasswordButton", passwordPlayerPanel, index)

		passwordPlayerButton:setImageSource("images/unknown.png")
		e_mastermindGuarder:connect(passwordPlayerButton, "onClick", Mastermind.onClickPasswordButton)
	end

	e_mastermindOptions:destroyChildren()

	for id, imagePath in ipairs(p_images) do
		local optionButton = e_mastermindStyler:createWidget("PasswordButton", e_mastermindOptions, id)

		optionButton:setImageSource(imagePath)
		e_mastermindGuarder:connect(optionButton, "onClick", Mastermind.onClickOptionButton)
	end

	e_mastermindWindow:getChildById("scrollBar"):applyTransition("value", 0, "1s cubic ease-out")
end

function Mastermind.onClickPasswordButton(widget)
	local passwordIndex = widget:getId()

	p_currentPasswordIndex = passwordIndex

	Mastermind.openOptionsPanel()
end

function Mastermind.onClickOptionButton(widget)
	local optionIndex = tonumber(widget:getId())

	Mastermind.updatePlayerPassword(optionIndex, p_currentPasswordIndex)
	e_mastermindOptions:hide()
end

function Mastermind.updatePlayerPassword(optionIndex, passwordIndex)
	local passwordPlayerPanel = e_mastermindWindow:getChildById("passwordPlayerPanel")
	local passwordButton = passwordPlayerPanel:getChildById(passwordIndex)

	passwordButton:setImageSource(p_images[optionIndex])

	p_playerPassword[tonumber(passwordIndex)] = optionIndex
end

function Mastermind.resetPassword(correctPositions)
	p_playerPassword = {}

	local passwordPlayerPanel = e_mastermindWindow:getChildById("passwordPlayerPanel")

	for _, child in ipairs(passwordPlayerPanel:getChildren()) do
		child:setImageSource("images/unknown.png")
	end

	for passwordIndex, passwordValue in pairs(correctPositions) do
		Mastermind.updatePlayerPassword(passwordValue, passwordIndex)
	end
end

function Mastermind.onClickOkButton()
	if #p_playerPassword < #p_password then
		g_game.displayErrorBox(tr("Your password attempt contains less numbers than required."))

		return
	end

	local correctPositions = {}
	local wrongPositions = {}
	local amount = {}

	for _, correctNumber in ipairs(p_password) do
		amount[correctNumber] = (amount[correctNumber] or 0) + 1
	end

	for pos, tryNumber in pairs(p_playerPassword) do
		if p_password[pos] == tryNumber then
			amount[tryNumber] = amount[tryNumber] - 1
			correctPositions[pos] = tryNumber
		end
	end

	for pos, tryNumber in pairs(p_playerPassword) do
		local numberAmount = amount[tryNumber] or 0

		if not correctPositions[pos] and numberAmount > 0 then
			wrongPositions[pos] = true
			amount[tryNumber] = numberAmount - 1
		end
	end

	local panel = e_mastermindWindow:getChildById("numbersPanel")
	local row = panel:getChildById(p_currentTryRowIndex)

	if not row then
		Mastermind.hide()
		g_game.sendExtended(p_opcode, "antibot", -1)

		return
	end

	local iconWidget = row:getChildById("auxWidget")

	iconWidget:getChildById("posCorrect"):setText(table.size(correctPositions))
	iconWidget:getChildById("posWrong"):setText(table.size(wrongPositions))

	for pos, widget in ipairs(row:getChildren()) do
		if p_playerPassword[pos] then
			widget:setImageSource(p_images[p_playerPassword[pos]])
		end

		if correctPositions[pos] then
			widget:setBorderColor("pallet-green-idle")
		elseif wrongPositions[pos] then
			widget:setBorderColor("pallet-yellow-idle")
		else
			widget:setBorderColor("pallet-red-idle")
		end
	end

	local isCorrect = table.size(correctPositions) == #p_password

	Mastermind.insertTry(row, isCorrect, e_hashKey)
	Mastermind.resetPassword(correctPositions)
end

function Mastermind.insertTry(row, isCorrect, hashKey)
	if not isCorrect then
		row:setChecked(true)

		p_currentTryRowIndex = p_currentTryRowIndex + 1

		return
	end

	row:setChanged(true)
	Mastermind.onCompleteMinigame(hashKey)
end

function Mastermind.onCompleteMinigame(hashKey)
	e_mastermindGuarder:scheduleEvent(function()
		Mastermind.hide()

		local responseHash = hashKey and g_crypt.sha1(hashKey)

		g_game.sendExtended(p_opcode, "antibot", 1, responseHash)

		e_hashKey = nil
	end, 1000)
end
