-- chunkname: @/assets/modules/game_management/analyzer.klua

function initAnalyzer()
	e_marksByName = {}

	e_playerList:bindKeyPress("Up", function()
		e_playerList:focusPreviousChild(FocusReason.Keyboard)
	end)
	e_playerList:bindKeyPress("Down", function()
		e_playerList:focusNextChild(FocusReason.Keyboard)
	end)
	e_markList:bindKeyPress("Up", function()
		e_markList:focusPreviousChild(FocusReason.Keyboard)
	end)
	e_markList:bindKeyPress("Down", function()
		e_markList:focusNextChild(FocusReason.Keyboard)
	end)
end

function importMarks(input)
	e_marksByName = {}

	e_playerList:destroyChildren()
	e_markList:destroyChildren()

	local marks = {}
	local values = input:explode("\n")

	for _, value in ipairs(values) do
		local params = value:split(";")

		if #params == 4 then
			local name = params[1]
			local world = params[2]
			local reason = params[3]
			local date = params[4]
			local reasonParams = reason:split(" ")
			local pos = {
				x = tonumber(reasonParams[#reasonParams - 2]),
				y = tonumber(reasonParams[#reasonParams - 1]),
				z = tonumber(reasonParams[#reasonParams])
			}
			local category = 0

			if reason:find("too many") then
				category = 1
			end

			local mark = {
				icon = "star",
				name = name,
				pos = pos,
				category = category,
				description = string.format("%s - %s", name, category == 1 and "many clicks" or "very consistent"),
				color = category == 1 and "#ff4000" or "#FFFF18"
			}
			local playerMarks = e_marksByName[mark.name] or {}

			table.insert(playerMarks, mark)

			e_marksByName[mark.name] = playerMarks
		elseif value ~= "" then
			print(string.format("bad parse: value \"%s\" does not have 4 params so it was ignored", value))
		end
	end

	for player, marks in pairs(e_marksByName) do
		local playerWidget = e_styler:createWidget("PlayerListLabel", e_playerList)

		playerWidget:setText(string.format("%s - %s marks", player, #marks))

		playerWidget.playerName = player
		playerWidget.markCount = #marks
	end

	e_playerList:sort(SortOrder.Descending, function(a, b)
		return a.markCount < b.markCount
	end)
end

function loadMarks()
	local currentPlayer = e_playerList:getFocusedChild()

	if not currentPlayer then
		return
	end

	local player = currentPlayer.playerName
	local playerMarks = e_marksByName[player]

	if not playerMarks then
		g_game.displayErrorBox(tr("There are no marks for player %s.", player), true)

		return
	end

	for _, mark in ipairs(playerMarks) do
		modules.game_minimap.e_minimapWidget:addFlag(mark.pos, mark.icon, mark.description, true, mark.color, true)
	end
end

function removeMarks()
	modules.game_minimap.e_minimapWidget:removeAutomapFlags()
end

function removePlayer(widget)
	local player = widget.playerName

	e_marksByName[player] = nil

	local playerListPanel = widget:getParent()

	playerListPanel:removeChild(widget)
	widget:destroy()
end

function removePlayerMark(widget)
	local player = widget.playerName
	local marks = e_marksByName[player]

	if not marks then
		return
	end

	local markIndex = widget:getIndex()

	table.remove(marks, markIndex)

	local markListPanel = widget:getParent()

	markListPanel:removeChild(widget)
	widget:destroy()
end

function showImportMarks()
	local inputBox = e_styler:createRootWidget("InputBox")

	inputBox:setWidth("700sp")
	inputBox:setText(tr("Import Marks"))
	inputBox:setCallbacks(importMarks)
	inputBox:addTextEdit(tr("Content"), nil, nil, 5)
	inputBox:setDestroyOnLoseFocus(true)
	inputBox:display()
end

function onChangeSelectedPlayer(self, focused, oldFocused, reason)
	e_markList:destroyChildren()

	if not focused then
		return
	end

	local player = focused.playerName
	local marks = e_marksByName[player]

	if not marks then
		return
	end

	for _, mark in ipairs(marks) do
		local markWidget = e_styler:createWidget("MarkListLabel", e_markList)

		markWidget:setText(string.format("%s %s %s - %s", mark.pos.x, mark.pos.y, mark.pos.z, mark.category == 1 and "many clicks" or "very consistent"))

		markWidget.playerName = player
		markWidget.playerMark = mark
	end
end

function onChangeSelectedMark(self, focused, oldFocused, reason)
	if not focused then
		return
	end

	local pos = focused.playerMark.pos

	g_game.talk(string.format("/gotoxy %s %s %s", pos.x, pos.y, pos.z))
end
