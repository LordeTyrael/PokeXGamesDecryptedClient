-- chunkname: @/assets/modules/translation/translation.klua

local p_isTranslator, p_translationsIndex, p_translationsCount, p_contexts, p_loadingTranslations, p_loadingPhrases, p_refreshing, p_glossaryIndex, p_glossaryCount, p_glossary, p_glossaryWords, p_ignoredWordsIndex, p_ignoredWordsCount, p_ignoredWords, p_ignoredPhrasesIndex, p_ignoredPhrasesCount, p_ignoredPhrases, p_currentItem, p_currentContext, p_currentTranslation, p_currentTerm, p_maxFindLines, p_allowErrorWindowUndock, p_needConfirm, p_filtered, p_errors, p_ignoreSelectItem, p_lastSelectedItem
local p_selectedItems = {}
local TRANSLATION_OPCODE = 30

function init()
	e_styler = g_rootStyler:fork("widgets/translation_styles")

	e_styler:import("widgets/context")
	e_styler:import("widgets/errors")
	e_styler:import("widgets/find")
	e_styler:import("widgets/phrases")
	e_styler:import("widgets/source")
	e_styler:import("widgets/translator")
	e_styler:import("widgets/glossary")
	e_styler:import("widgets/guesses")
	e_styler:import("widgets/help")
	e_styler:import("widgets/history")
	e_styler:import("widgets/ignored")
	e_styler:import("widgets/preview")
	e_styler:import("widgets/rules")
	e_styler:import("translation")

	e_translationWindow = e_styler:createWidget("TranslationWindow", g_rootWidget)

	e_translationWindow:hide()

	e_helpWindow = e_styler:createWidget("HelpWindow", g_rootWidget)

	e_helpWindow:hide()

	e_guarder = guarder.new(e_translationWindow, e_helpWindow)

	e_contextTable:setStyler(e_styler)
	e_contextTable:setTableContainer(e_contextTableContainer)
	e_contextTable:addHeader({
		{
			text = "",
			name = "checked",
			width = "6%"
		},
		{
			name = "context",
			width = "70%",
			text = tr("Context")
		},
		{
			name = "items",
			width = "24%",
			text = tr("Items")
		}
	})
	e_contextTable:setSorting(2)
	e_contextTable:toggleSorting(true)
	e_phrasesTable:setStyler(e_styler)
	e_phrasesTable:setTableContainer(e_phrasesTableContainer)
	e_phrasesTable:addHeader({
		{
			text = "",
			name = "checked",
			width = "6%"
		},
		{
			name = "phrase",
			width = "84%",
			text = tr("Phrase")
		},
		{
			name = "line",
			width = "10%",
			text = tr("Line")
		}
	})
	e_referencesTable:setStyler(e_styler)
	e_referencesTable:setTableContainer(e_referencesTableContainer)
	e_referencesTable:addHeader({
		{
			name = "phrase",
			width = "50%",
			text = tr("Phrase")
		},
		{
			name = "translation",
			width = "50%",
			text = tr("Translated")
		}
	})
	e_guessesTable:setStyler(e_styler)
	e_guessesTable:setTableContainer(e_guessesTableContainer)
	e_guessesTable:addHeader({
		{
			name = "phrase",
			width = "50%",
			text = tr("Source phrase")
		},
		{
			name = "translation",
			width = "50%",
			text = tr("Translation")
		}
	})
	e_helpTable:setStyler(e_styler)
	e_helpTable:setTableContainer(e_helpTableContainer)
	e_helpTable:addHeader({
		{
			text = "",
			name = "icon",
			width = "6%"
		},
		{
			name = "hotkey",
			width = "24%",
			text = tr("Hotkey")
		},
		{
			name = "action",
			width = "70%",
			text = tr("Action")
		}
	})
	e_glossarySuggestionTable:setStyler(e_styler)
	e_glossarySuggestionTable:setTableContainer(e_glossarySuggestionTableContainer)
	e_glossarySuggestionTable:addHeader({
		{
			name = "term",
			width = "50%",
			text = tr("English Term")
		},
		{
			name = "translated",
			width = "50%",
			text = tr("Translated Term")
		}
	})

	p_translationsIndex = 0
	p_translationsCount = 0
	p_glossaryIndex = 0
	p_glossaryCount = 0
	p_ignoredWordsIndex = 0
	p_ignoredWordsCount = 0
	p_ignoredPhrasesIndex = 0
	p_ignoredPhrasesCount = 0

	e_guarder:connect(g_game, "onGameEnd", close)
	e_guarder:connect(e_languageComboBox, "onOptionChange", _onLanguageChange)
	e_guarder:connect(e_contextTable, "onSelectionChange", _onSelectContext)
	e_guarder:connect(e_phrasesTable, "onSelectionChange", _onSelectPhrase)
	e_guarder:connect(e_translationText, "onTextChange", _onTranslateChange)
	e_guarder:handleExtended(TRANSLATION_OPCODE, parseOpcode)
	loadSettings()

	if g_game.isOnline() then
		toggle()
	end

	loadHotkeys()
end

function terminate()
	saveSettings()
	e_guarder:destroy()
end

function toggle()
	if e_translationWindow:isExplicitlyVisible() then
		close()

		return
	end

	requestBeginTranslation()
end

function close()
	saveSettings()
	e_translationWindow:hide()
	requestClose()
end

function loadSettings()
	local options = g_settings.get("translation-options")

	if options then
		p_currentLanguage = options.language
		p_currentContext = options.context
		p_maxFindLines = options.maxFindLines
		p_allowErrorWindowUndock = options.allowErrorWindowUndock or false
		p_refreshing = true
	else
		p_maxFindLines = 1000
		p_allowErrorWindowUndock = false
	end
end

function saveSettings()
	local currentOption = e_languageComboBox:getCurrentOption()

	currentOption = currentOption and currentOption and currentOption.data.id

	local options = {
		language = p_currentLanguage or currentOption,
		context = p_currentContext,
		maxFindLines = p_maxFindLines,
		allowErrorWindowUndock = p_allowErrorWindowUndock
	}

	g_settings.set("translation-options", options)
end

function loadHotkeys()
	local actions = {
		toggleFindWindow = toggleFindWindow,
		updateTranslate = function()
			updateTranslate(false)
		end,
		updateTranslateStay = function()
			updateTranslate(true)
		end,
		nextUntranslatedPhrase = focusNextUntranslatedPhrase,
		previousUntranslatedPhrase = focusPreviousUntranslatedPhrase,
		nextPhrase = focusNextPhrase,
		previousPhrase = focusPreviousPhrase,
		toggleGlossary = toggleGlossary,
		openSource = _onOpenSource,
		reportSpelling = _onReportSpelling,
		googleTranslate = _onGoogleTranslate,
		chatGPTTranslate = _onChatGPTTranslate,
		synonym = _onSynonym,
		completeTag = _onCompleteTag,
		copySourceText = _onCopySourceText,
		toggleHistory = toggleHistory,
		refresh = _onRefresh,
		addGenderText = addGenderText,
		nextFixedPhrase = focusNextFixedPhrase,
		previousFixedPhrase = focusPreviousFixedPhrase,
		goToPreviousSelectedItem = goToPreviousSelectedItem,
		goToNextSelectedItem = goToNextSelectedItem,
		findInvalid = findInvalid,
		toggleErrorWindow = toggleErrorWindow,
		toggleIgnoredWindow = toggleIgnoredWindow
	}
	local defaultHotkeys = {
		{
			iconColor = "lightGreen",
			icon = "@FontAwesome-flat-18sp-xf058",
			action = "updateTranslate",
			hotkey = "Ctrl+Enter",
			text = tr("Confirm translation and move to next untranslated")
		},
		{
			iconColor = "lightGreen",
			icon = "@FontAwesome-flat-18sp-xf058",
			action = "updateTranslateStay",
			hotkey = "Ctrl+Shift+Enter",
			text = tr("Confirm translation")
		},
		{
			iconColor = "#4b8bf5",
			icon = "@FontAwesome-flat-18sp-xf04e",
			action = "nextUntranslatedPhrase",
			hotkey = "Ctrl+J",
			text = tr("Next untranslated phrase")
		},
		{
			iconColor = "#4b8bf5",
			icon = "@FontAwesome-flat-18sp-xf04a",
			action = "previousUntranslatedPhrase",
			hotkey = "Ctrl+K",
			text = tr("Previous untranslated phrase")
		},
		{
			iconColor = "#4b8bf5",
			icon = "@FontAwesome-flat-18sp-xf04e",
			action = "nextPhrase",
			hotkey = "Ctrl+Shift+J",
			text = tr("Next phrase")
		},
		{
			iconColor = "#4b8bf5",
			icon = "@FontAwesome-flat-18sp-xf04a",
			action = "previousPhrase",
			hotkey = "Ctrl+Shift+K",
			text = tr("Previous phrase")
		},
		{
			iconColor = "#4b8bf5",
			icon = "@FontAwesome-flat-18sp-xf04e",
			action = "nextFixedPhrase",
			hotkey = "Ctrl+N",
			text = tr("Next reported phrase")
		},
		{
			iconColor = "#4b8bf5",
			icon = "@FontAwesome-flat-18sp-xf04a",
			action = "previousFixedPhrase",
			hotkey = "Ctrl+Shift+N",
			text = tr("Previous reported phrase")
		},
		{
			iconColor = "lightGreen",
			icon = "@FontAwesome-flat-20sp-xf002",
			action = "toggleFindWindow",
			hotkey = "Ctrl+F",
			text = tr("Search phrase")
		},
		{
			iconColor = "lightPink",
			icon = "@FontAwesome-flat-18sp-xe0bb",
			action = "toggleGlossary",
			hotkey = "Ctrl+G",
			text = tr("Toggle glossary on selected Source Text word")
		},
		{
			iconColor = "#4b8bf5",
			icon = "@FontAwesome-rounded-16sp-xf02b",
			action = "completeTag",
			hotkey = "Ctrl+E",
			text = tr("Add the next tag. Example: (%s or |taskName|)")
		},
		{
			iconColor = "#4b8bf5",
			icon = "@FontAwesome-rounded-16sp-xf0c5",
			action = "copySourceText",
			hotkey = "Ctrl+B",
			text = tr("Set translation to be equal to Source Text if empty")
		},
		{
			iconColor = "#4b8bf5",
			icon = "@FontAwesome-rounded-16sp-xe4a2",
			action = "toggleHistory",
			hotkey = "Ctrl+H",
			text = tr("Show history")
		},
		{
			iconColor = "#4b8bf5",
			icon = "@FontAwesome-rounded-16sp-xf021",
			action = "refresh",
			hotkey = "Ctrl+R",
			text = tr("Refresh context")
		},
		{
			iconColor = "lightYellow",
			icon = "@FontAwesome-flat-18sp-xf07c",
			action = "openSource",
			hotkey = "Ctrl+O",
			text = tr("Open in editor")
		},
		{
			iconColor = "#4b8bf5",
			icon = "@FontAwesome-rounded-24sp-xf1ab",
			action = "googleTranslate",
			hotkey = "F1",
			text = tr("Translate Source Text using Google Translate")
		},
		{
			iconColor = "#4b8bf5",
			icon = "@FontAwesome-rounded-20sp-xe1ec",
			action = "chatGPTTranslate",
			hotkey = "F2",
			text = tr("Translate Source Text using ChatGPT")
		},
		{
			iconColor = "#4b8bf5",
			icon = "@FontAwesome-rounded-16sp-xe65d",
			action = "synonym",
			hotkey = "F3",
			text = tr("Find synonyms for the selected word in Translation")
		},
		{
			iconColor = "#4b8bf5",
			icon = "@FontAwesome-flat-18sp-xf0a1",
			action = "reportSpelling",
			hotkey = "F4",
			text = tr("Report spelling")
		},
		{
			iconColor = "#4b8bf5",
			icon = "@FontAwesome-flat-18sp-xf0cb",
			action = "addGenderText",
			hotkey = "Ctrl+F1",
			text = tr("Add the text \"|gender:;|\"")
		},
		{
			iconColor = "#4b8bf5",
			icon = "@FontAwesome-flat-18sp-xf355",
			action = "goToPreviousSelectedItem",
			hotkey = "Alt+Left",
			text = tr("Go to previous selected item")
		},
		{
			iconColor = "#4b8bf5",
			icon = "@FontAwesome-flat-18sp-xf356",
			action = "goToNextSelectedItem",
			hotkey = "Alt+Right",
			text = tr("Go to next selected item")
		},
		{
			iconColor = "#4b8bf5",
			icon = "@FontAwesome-flat-18sp-xf356",
			action = "findInvalid",
			hotkey = "Ctrl+D",
			text = tr("Go to next invalid phrase")
		},
		{
			iconColor = "#f54b4b",
			icon = "@FontAwesome-flat-18sp-x21",
			action = "toggleErrorWindow",
			hotkey = "Alt+E",
			text = tr("Open error window")
		}
	}

	for _, v in ipairs(defaultHotkeys) do
		local action = actions[v.action]

		if not action then
			lError("Action not found: %s", v.action)
		else
			e_translationWindow:bindKeyPress(v.hotkey, action)

			local row = e_helpTable:addRow({
				{
					icon = v.icon
				},
				{
					text = v.hotkey
				},
				{
					text = v.text
				}
			})

			if v.icon and v.iconColor then
				local icon = row:child("col1")

				icon:setIconColor(v.iconColor)
			end
		end
	end

	for i = 1, 5 do
		local row = e_helpTable:addRow({
			{
				icon = "@FontAwesome-flat-18sp-xf0cb"
			},
			{
				text = string.format("Ctrl+%d", i)
			},
			{
				text = tr("Select guess %d", i)
			}
		})
		local icon = row:child("col1")

		icon:setIconColor("#aaaaaa")
		e_translationWindow:bindKeyPress(string.format("Ctrl+%d", i), function()
			selectNearPhrase(i)
		end)
	end

	for i = 1, 5 do
		local row = e_helpTable:addRow({
			{
				icon = "@FontAwesome-flat-18sp-xf0cb"
			},
			{
				text = string.format("Ctrl+Shift+%d", i)
			},
			{
				text = tr("Go to guess %d", i)
			}
		})
		local icon = row:child("col1")

		icon:setIconColor("#aaaaaa")
		e_translationWindow:bindKeyPress(string.format("Ctrl+Shift+%d", i), function()
			goToNearPhrase(i)
		end)
	end

	local textHotkeys = {
		{
			icon = "@FontAwesome-flat-18sp-xf138",
			iconColor = "lightYellow",
			hotkey = "Tab",
			text = tr("Focus next widget")
		},
		{
			icon = "@FontAwesome-flat-18sp-xf137",
			iconColor = "lightYellow",
			hotkey = "Shift+Tab",
			text = tr("Focus previous widget")
		},
		{
			icon = "@FontAwesome-flat-18sp-xf33e",
			iconColor = "#4b8bf5",
			hotkey = "Home",
			text = tr("Move cursor to the beginning of the line")
		},
		{
			icon = "@FontAwesome-flat-18sp-xf340",
			iconColor = "#4b8bf5",
			hotkey = "End",
			text = tr("Move cursor to the end of the line")
		},
		{
			icon = "@FontAwesome-flat-18sp-xf33e",
			iconColor = "#4b8bf5",
			hotkey = "Ctrl+Home",
			text = tr("Move cursor to the beginning of the text")
		},
		{
			icon = "@FontAwesome-flat-18sp-xf340",
			iconColor = "#4b8bf5",
			hotkey = "Ctrl+End",
			text = tr("Move cursor to the end of the text")
		},
		{
			icon = "@FontAwesome-flat-18sp-xe455",
			iconColor = "white",
			hotkey = "Enter / NumpadEnter",
			text = tr("Add new line to text")
		},
		{
			icon = "@FontAwesome-flat-18sp-xf031",
			iconColor = "white",
			hotkey = "Ctrl+A",
			text = tr("Select all text")
		},
		{
			icon = "@FontAwesome-flat-18sp-xf12d",
			iconColor = "red",
			hotkey = "Ctrl+Backspace",
			text = tr("Delete previous word")
		},
		{
			icon = "@FontAwesome-flat-18sp-xf12d",
			iconColor = "red",
			hotkey = "Ctrl+Delete",
			text = tr("Delete next word")
		},
		{
			icon = "@FontAwesome-flat-18sp-xf08b",
			iconColor = "lightGreen",
			hotkey = "Shift+Right",
			text = tr("Extend selection one character to the right")
		},
		{
			icon = "@FontAwesome-flat-18sp-xe668",
			iconColor = "lightGreen",
			hotkey = "Shift+Left",
			text = tr("Extend selection one character to the left")
		},
		{
			icon = "@FontAwesome-flat-18sp-xe667",
			iconColor = "lightGreen",
			hotkey = "Shift+Down",
			text = tr("Extend selection one line down")
		},
		{
			icon = "@FontAwesome-flat-18sp-xe09a",
			iconColor = "lightGreen",
			hotkey = "Shift+Up",
			text = tr("Extend selection one line up")
		},
		{
			icon = "@FontAwesome-flat-18sp-xf2f5",
			iconColor = "#4b8bf5",
			hotkey = "Ctrl+Shift+Right",
			text = tr("Extend selection to the next word")
		},
		{
			icon = "@FontAwesome-flat-18sp-xe66c",
			iconColor = "#4b8bf5",
			hotkey = "Ctrl+Shift+Left",
			text = tr("Extend selection to the previous word")
		},
		{
			icon = "@FontAwesome-flat-18sp-xf2f5",
			iconColor = "lightPink",
			hotkey = "Shift+Home",
			text = tr("Extend selection to the beginning of the line")
		},
		{
			icon = "@FontAwesome-flat-18sp-xe66c",
			iconColor = "lightPink",
			hotkey = "Shift+End",
			text = tr("Extend selection to the end of the line")
		},
		{
			icon = "@FontAwesome-flat-18sp-xf2f5",
			iconColor = "purple",
			hotkey = "Ctrl+Shift+Home",
			text = tr("Extend selection to the beginning of the text")
		},
		{
			icon = "@FontAwesome-flat-18sp-xe66c",
			iconColor = "purple",
			hotkey = "Ctrl+Shift+End",
			text = tr("Extend selection to the end of the text")
		}
	}

	for _, v in ipairs(textHotkeys) do
		local row = e_helpTable:addRow({
			{
				icon = v.icon
			},
			{
				text = v.hotkey
			},
			{
				text = v.text
			}
		})

		if v.icon and v.iconColor then
			local icon = row:rchild("col1")

			icon:setIconColor(v.iconColor)
		end
	end
end

function _onLanguageChange(widget, text, data)
	if data ~= "" then
		e_translationLabel:setText(string.format(tr("Translation to %s"), text))

		p_refreshing = true
		p_currentLanguage = data.id

		requestTranslation(tonumber(data.id))
	else
		reset()
	end
end

function _onSelectContext(widget, currentRow, previousRow)
	if p_loadingTranslations then
		return
	end

	e_phrasesTable:clearData()

	if not currentRow then
		return
	end

	local context = p_contexts[currentRow:getId()]

	if not context then
		p_currentContext = nil

		return
	end

	p_currentContext = {
		id = currentRow:getId(),
		index = currentRow:getIndex()
	}

	if p_currentContext.id == "> Items" then
		e_phrasesTable:getColumnByIndex(3):setText(tr("ID"))
	else
		e_phrasesTable:getColumnByIndex(3):setText(tr("Line"))
	end

	if p_currentContext.id == "" then
		e_clearExcludedButton:show()
	else
		e_clearExcludedButton:hide()
	end

	local excluded = currentRow:getId() == ""

	e_phrasesTable:setLayoutUpdatesEnabled(false)

	p_loadingPhrases = true

	local firstRow

	for index, item in ipairs(context) do
		local phrase = string.gsub(item.phrase, "\n", "\\n")

		if #phrase > 60 then
			phrase = phrase:utf8sub(1, 60) .. "..."
		end

		local row = e_phrasesTable:addRow({
			{
				icon = "@FontAwesome-rounded-12sp-xf00c"
			},
			{
				text = phrase
			},
			{
				text = item.line
			}
		})

		row:setId("row" .. index)

		row.item = item
		row.context = currentRow:getId()

		if excluded then
			onTickChange(row, true, false)
		else
			onTickChange(row, item.translation ~= "", item.fixed)
		end

		firstRow = firstRow or row
	end

	e_phrasesTable:setLayoutUpdatesEnabled(true)

	p_loadingPhrases = nil

	firstRow:focus()
end

function _onSelectPhrase(widget, currentRow, previousRow)
	if p_loadingPhrases then
		return
	end

	if not currentRow then
		return
	end

	local item = currentRow.item

	if not item then
		return
	end

	local clientAssets = currentRow.context:match("^assets/")

	if currentRow.context == "" or clientAssets then
		e_sourceCode:setHTML("")

		if clientAssets then
			e_sourceLabel:setText(item.source:match("^(.-):"))
			e_sourceCopyButton:show()
			e_sourceCopyButton:off()
		else
			e_sourceCopyButton:hide()
			e_sourceLabel:setText(tr("Source"))
		end

		e_itemTypeLabel:hide()
		e_itemSource:hide()
		e_openSourceButton:hide()

		if currentRow.context == "" then
			e_deletePhraseButton:show()
		else
			e_deletePhraseButton:hide()
		end

		e_npcName:hide()
		e_npcWidget:hide()
	else
		e_openSourceButton:show()
		e_deletePhraseButton:hide()

		if currentRow.context ~= "> Items" then
			e_sourceCode:setHTML("")
			e_sourceLabel:setText(item.source:match("^(.-):"))
			e_sourceCopyButton:hide()
			requestCode(item.phrase, item.source)
		else
			local type = item.source:match("/(.-):"):capitalize()

			e_itemTypeLabel:setText("Item " .. type)
			requestItem(item.line)
		end
	end

	p_currentContext.itemId = currentRow:getIndex()

	if not p_ignoreSelectItem then
		if not p_lastSelectedItem then
			p_lastSelectedItem = 1
		else
			p_lastSelectedItem = p_lastSelectedItem + 1
		end

		p_selectedItems[p_lastSelectedItem] = {
			itemId = p_currentContext.itemId,
			context = currentRow.context
		}
	end

	p_currentItem = item

	e_googleTranslateButton:show()
	e_chatGPTTranslateButton:show()
	e_reportSpellingButton:show()

	if p_ignoredPhrases[item.phrase] then
		e_ignoredPhraseIconButton:show()
	else
		e_ignoredPhraseIconButton:hide()
	end

	if item.fixed then
		e_fixedSpellingButton:show()
	else
		e_fixedSpellingButton:hide()
	end

	e_synonymButton:show()

	if item.translation ~= "" and item.translator ~= "" then
		e_translatorInfoButton:setTooltip(tr("Translated by %s at %s", item.translator, os.date("%Y/%m/%d %H:%M:%S", item.timestamp)))
		e_translatorInfoButton:show()
	else
		e_translatorInfoButton:hide()
	end

	e_translationText:setText(item.translation)
	e_phraseText:setText(item.phrase)

	if item.phrase ~= "" and validateTranslation(item.phrase, "", _onTranslationError) then
		clearTranslationError()
	end

	e_glossaryPanel:hide()
	e_previewPanel:hide()
	e_guessesPanel:show()

	local nearPhrases = calculateNearPhrases(item.phrase)

	e_guessesTable:clearData()
	e_guessesTable:setLayoutUpdatesEnabled(false)

	for _, data in ipairs(nearPhrases) do
		local phrase = string.gsub(data.phrase, "\n", "\\n")
		local suggestion = string.gsub(data.suggestion, "\n", "\\n")
		local words = string.split(phrase, " ")
		local diffTokens = string.diff(phrase, item.phrase)
		local inOut = 0

		for _, v in ipairs(diffTokens) do
			if v[2] == "in" or v[2] == "out" then
				inOut = inOut + 1
			end
		end

		if inOut / 2 < #words * 0.4 then
			html = diffTokens:to_html()
		else
			html = "<ins>" .. string.escape_html(phrase) .. "</ins>"
		end

		local row = e_guessesTable:addRow({
			{
				html = html
			},
			{
				text = suggestion,
				data = data.suggestion
			}
		})

		row.context = data.context
		row.phrase = phrase

		row:on()

		if data.nearLanguage then
			local col2 = row:child("col2")

			col2:setColor("#add8e6")
			row:setTooltip(NearLanguageTooltip)
		end
	end

	e_guessesTable:setLayoutUpdatesEnabled(true)
	e_guarder:addEvent(function()
		e_translationText:recursiveFocus()
	end)
	resizeTableRows(e_guessesTable)
end

function _onTranslateChange(widget, text)
	clearTranslationError()

	if not p_currentItem then
		return
	end

	local translated = p_currentItem.translation == text and text ~= ""
	local selectedRow = e_phrasesTable:getSelectedRow()

	if selectedRow then
		onTickChange(selectedRow, translated, p_currentItem.fixed)
	end
end

function onTickChange(row, translated, fixed)
	local icon = row:child("col1")
	local excluded = row:getId() == "" or p_currentContext and p_currentContext.id == ""

	if fixed and not excluded then
		icon:setIconSource("@FontAwesome-rounded-12sp-x21")
		icon:setIconColor("lightRed")
	elseif translated or excluded then
		if p_currentContext then
			local contextRow = e_contextTable:getRowById(p_currentContext.id)

			if contextRow and contextRow ~= row then
				local context = p_contexts[p_currentContext.id]
				local translatedItems = 0

				if excluded then
					translatedItems = #context
				else
					fixed = false

					for _, v in ipairs(context) do
						if #v.translation > 0 and not v.fixed then
							translatedItems = translatedItems + 1
						end

						if not fixed and v.fixed then
							fixed = true
						end
					end
				end

				contextRow:child("col3"):setText(string.format("%d/%d", translatedItems, #context))

				if translatedItems == #context then
					onTickChange(contextRow, true, fixed)
				end
			end
		end

		icon:setIconSource("@FontAwesome-rounded-12sp-xf00c")
		icon:setIconColor("#5dff8b")
	else
		icon:setIconSource("@FontAwesome-rounded-12sp-x3f")
		icon:setIconColor("#aaaaaa")
	end
end

function _onStatistics()
	requestStatistics()
end

function _onOptions()
	if e_optionInputBox then
		return
	end

	local editorPath = g_settings.get("text-editor-path")

	if not editorPath then
		if g_app.getOsName() == "Windows" then
			local user = g_platform.getUserName()

			editorPath = string.format("C:\\Users\\%s\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe", user)
		else
			editorPath = "/usr/bin/code"
		end
	end

	local sourcePath = g_settings.get("lua-source-path")

	if not sourcePath then
		local user = g_platform.getUserName()

		if g_app.getOsName() == "Windows" then
			sourcePath = string.format("C:\\Users\\%s\\Dropbox", user)
		else
			sourcePath = string.format("/home/%s/Dropbox", user)
		end
	end

	local objectEditorPath = g_settings.get("object-editor-path")

	if not objectEditorPath then
		local user = g_platform.getUserName()

		if g_app.getOsName() == "Windows" then
			objectEditorPath = string.format("C:\\Users\\%s\\Dropbox\\objecteditor\\ObjectEditor.exe", user)
		end
	end

	e_optionInputBox = e_styler:createRootWidget("TranslationInputBox")

	e_optionInputBox:setParent(e_translationWindow)
	e_optionInputBox:centerIn("parent")
	e_optionInputBox:setWidth(480)
	e_optionInputBox:setCallbacks(function(editorPath, sourcePath, objectEditorPath, maxFindLines, allowErrorWindowUndock)
		g_settings.set("text-editor-path", editorPath)
		g_settings.set("lua-source-path", sourcePath)
		g_settings.set("object-editor-path", objectEditorPath)

		p_maxFindLines = tonumber(maxFindLines)

		if p_allowErrorWindowUndock ~= allowErrorWindowUndock then
			p_allowErrorWindowUndock = allowErrorWindowUndock

			if e_errorWindow then
				if allowErrorWindowUndock then
					e_errorWindow:setParent(g_rootWidget)
					e_guarder:acquire(e_errorWindow)
				else
					e_errorWindow:setParent(e_translationWindow)
					e_guarder:remove(e_errorWindow)
				end
			end

			if e_findWindow then
				if allowErrorWindowUndock then
					e_findWindow:setParent(g_rootWidget)
					e_guarder:acquire(e_findWindow)
				else
					e_findWindow:setParent(e_translationWindow)
					e_guarder:remove(e_findWindow)
				end
			end
		end
	end, nil)
	e_optionInputBox:setText(tr("Options"))
	e_optionInputBox:addLineEdit(tr("Text Editor Path") .. ":", editorPath)
	e_optionInputBox:addLabel(tr("Tip: system path to the executable of your code editor.\nWindows:\nVSCode: C:\\Users\\user\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe\n\nLinux:\nSublime-Text: /usr/bin/subl\nVSCode: /usr/bin/code"))
	e_optionInputBox:addLineEdit(tr("Source Path") .. ":", sourcePath)
	e_optionInputBox:addLabel(tr("Tip: computer path to the directory containing the source files. Usually in Dropbox.\nWindows: C:\\Users\\user\\Dropbox\nLinux: /home/user/Dropbox"))
	e_optionInputBox:addLineEdit(tr("Object Editor Path") .. ":", objectEditorPath)
	e_optionInputBox:addLabel(tr("Tip: system path to the executable of Object Editor. Usually in Dropbox.\nWindows: C:\\Users\\user\\Dropbox\\objecteditor"))
	e_optionInputBox:addLineEdit(tr("Max Find Lines") .. ":", p_maxFindLines)

	local checkBox = e_optionInputBox:addCheckBox(tr("Undock find/error window"), p_allowErrorWindowUndock)

	checkBox:setTooltip(tr("Allow error and find window to be outside translation window"))
	e_optionInputBox:display(tr("Confirm"), tr("Cancel"))
	connect(e_optionInputBox, "onDestroy", function()
		e_optionInputBox = nil
	end)
end

function _onRefresh()
	local function refreshOld()
		local language = e_languageComboBox:getCurrentOption().data.id

		if language then
			e_translationWindow:disable()

			local filename = g_resources.guessFileName("/assets/locales/context", "lua")

			if not g_resources.fileExists(filename) then
				requestRefresh(false)

				return
			end

			local status, value = pcall(dofile, filename)

			if not status then
				lError(value)
				lError("Failed to load locale context.")
				requestRefresh(false)
			else
				requestRefresh(false, value)
			end
		else
			UIMessageBox.displayOkBox("MessageBox", "xf071", tr("You must select a language first."))
		end
	end

	if p_isTranslator then
		refreshOld()
	else
		local function refreshAll()
			local language = e_languageComboBox:getCurrentOption().data.id

			if language then
				e_translationWindow:disable()

				local filename = g_resources.guessFileName("/assets/locales/context", "lua")

				if not g_resources.fileExists(filename) then
					requestRefresh(true)

					return
				end

				local status, value = pcall(dofile, filename)

				if not status then
					lError(value)
					lError("Failed to load locale context.")
					requestRefresh(true)
				else
					requestRefresh(true, value)
				end
			else
				UIMessageBox.displayOkBox("MessageBox", "xf071", tr("You must select a language first."))
			end
		end

		local buttons = {
			{
				id = "refreshAll",
				text = tr("Refresh All"),
				callbackFunc = refreshAll
			},
			{
				id = "refreshOld",
				text = tr("Refresh Old (7+ days)"),
				callbackFunc = refreshOld
			},
			{
				text = tr("Cancel")
			}
		}
		local refreshWindow = e_styler:createWidget("TranslationMessageBox", g_rootWidget)

		UIMessageBox.displayCustomBox(refreshWindow, "xf071", tr("How would you like to update the context?"), buttons)

		local buttonsPanel = refreshWindow.buttonsWidgetId and refreshWindow:child(refreshWindow.buttonsWidgetId) or refreshWindow

		buttonsPanel:child("refreshAll"):setTooltip(tr("Updates the context from all files. Use before a release or when you need to translate everything, including recent files."))
		buttonsPanel:child("refreshOld"):setTooltip(tr("Updates the context only from files older than 7 days. Use for day-to-day work to avoid pulling in fresh placeholders."))
	end
end

function addGenderText()
	local text = "|gender:;|"

	e_translationText:addText(text)

	local cursorIndex = e_translationText:getCursorIndex()

	e_translationText:setCursorIndex(cursorIndex - 2)
end

function toggleHelpWindow()
	if e_helpWindow:isExplicitlyVisible() then
		e_helpWindow:hide()

		return
	end

	e_helpWindow:show()
	e_helpWindow:raise()
	e_helpWindow:focus()
end

function findInvalid()
	if not p_currentContext then
		return
	end

	local function focusInvalid(msg, data)
		e_guarder:addEvent(function()
			_onTranslationError(msg, data)
		end)
	end

	local currentPhrase = e_phrasesTable:getSelectedRow()
	local nextId = 0
	local context = {}

	if p_currentContext.id ~= "" then
		context = p_contexts[p_currentContext.id]
	end

	local contextIndex = p_currentContext.index

	if not currentPhrase then
		for i, item in ipairs(context) do
			if not validateTranslation(item.phrase, item.translation, focusInvalid) then
				nextId = i

				break
			end
		end
	else
		local currentId = currentPhrase:getId():gsub("row", "")

		currentId = tonumber(currentId)

		local fixedItem = 0

		for i = currentId + 1, #context do
			local item = context[i]

			if not validateTranslation(item.phrase, item.translation, focusInvalid) then
				fixedItem = i

				break
			end
		end

		if fixedItem == 0 then
			local rows = e_contextTable:getRows()
			local nextContextIndex

			for i = contextIndex + 1, #rows do
				local row = rows[i]

				if row:getId() ~= "" then
					context = p_contexts[row:getId()]

					for y, item in ipairs(context) do
						if not validateTranslation(item.phrase, item.translation, focusInvalid) then
							fixedItem = y
							nextContextIndex = i

							break
						end
					end
				end

				if nextContextIndex then
					break
				end
			end

			if not nextContextIndex then
				for i = 1, contextIndex - 1 do
					local row = rows[i]

					if row:getId() ~= "" then
						context = p_contexts[row:getId()]

						for y, item in ipairs(context) do
							if not validateTranslation(item.phrase, item.translation, focusInvalid) then
								fixedItem = y
								nextContextIndex = i

								break
							end
						end
					end

					if nextContextIndex then
						break
					end
				end
			end

			if not nextContextIndex then
				UIMessageBox.displayOkBox("MessageBox", "xf00c", tr("No invalid phrases found"))

				return
			end

			local row = rows[nextContextIndex]

			if row then
				row:focus()
				e_guarder:addEvent(function()
					e_contextTableContainer:ensureChildVisible(row)
				end)
			end
		end

		nextId = fixedItem
	end

	if nextId == 0 then
		return
	end

	local nextRow = e_phrasesTable:getRowById("row" .. nextId)

	if not nextRow then
		return
	end

	nextRow:focus()
	e_guarder:addEvent(function()
		e_phrasesTableContainer:ensureChildVisible(nextRow)
	end)
end

function clearExcluded()
	if p_currentContext.id ~= "" then
		return
	end

	local function clearCurrentLanguage()
		local language = e_languageComboBox:getCurrentOption().text
		local langId = e_languageComboBox:getCurrentOption().data.id

		UIMessageBox.displayYesNoBox("MessageBox", "xf071", tr("Are you sure you want to delete '%s' Excluded phrases?", language), function()
			local currentContextRow = e_contextTable:getSelectedRow()

			requestClearExcluded(langId)
			currentContextRow:child("col3"):setText(string.format("%d/%d", 0, 0))
			onTickChange(currentContextRow, true, false)
			e_phrasesTable:clearData()
		end)
	end

	local function clearAll()
		UIMessageBox.displayYesNoBox("MessageBox", "xf071", tr("Are you sure you want to delete all Excluded phrases?"), function()
			local currentContextRow = e_contextTable:getSelectedRow()

			requestClearAllExcluded()
			currentContextRow:child("col3"):setText(string.format("%d/%d", 0, 0))
			onTickChange(currentContextRow, true, false)
			e_phrasesTable:clearData()
		end)
	end

	UIMessageBox.displayCustomBox("MessageBox", "xf071", tr("Clear Excluded Phrases"), {
		{
			text = tr("Current language"),
			callbackFunc = clearCurrentLanguage
		},
		{
			text = tr("All languages"),
			callbackFunc = clearAll
		},
		{
			text = tr("Cancel")
		}
	})
end

function toggleRuleWindow()
	if not e_ruleWindow then
		e_ruleWindow = e_styler:createWidget("RuleWindow", e_translationWindow)

		e_ruleWindow:focus()
	else
		if e_ruleWindow:isExplicitlyVisible() then
			e_ruleWindow:hide()

			return
		end

		e_ruleWindow:show()
		e_ruleWindow:raise()
		e_ruleWindow:focus()
	end
end

function _onTableFilter(textEdit)
	local table = textEdit:getParent():child("table")

	if not table then
		return
	end

	local rows = table:getRows()
	local text = textEdit:getText()
	local textLength = string.utf8len(text)

	if textLength == 0 then
		for _, row in ipairs(rows) do
			row:show()
		end

		return
	end

	local matchWholeWord = textEdit:child("matchWholeWord"):isOn()
	local matchCase = textEdit:child("matchCase"):isOn()

	if not matchCase then
		text = text:utf8lower()
	end

	for _, row in ipairs(rows) do
		local filtered = false

		for _, col in ipairs(row:getChildren()) do
			local colText = col:getText():gsub("\n", "\\n")

			if not matchCase then
				colText = colText:utf8lower()
			end

			local ps, pe

			if matchWholeWord then
				ps, pe = string.matchWholeWord(colText, text)
			else
				ps, pe = string.find(colText, text, 1, true)
			end

			if ps and pe then
				filtered = true

				break
			end
		end

		if not filtered then
			row:hide()
		else
			row:show()
		end
	end
end

function toggleFullGlossary()
	if not e_glossaryWindow then
		e_glossaryWindow = e_styler:createWidget("GlossaryWindow", e_translationWindow)

		local function glossarySort(rowA, rowB, sortType)
			if sortType == TABLE_SORTING_ASC then
				return string.utf8lower(rowA.sortvalue) < string.utf8lower(rowB.sortvalue)
			end

			return string.utf8lower(rowA.sortvalue) > string.utf8lower(rowB.sortvalue)
		end

		e_glossaryTable:setStyler(e_styler)
		e_glossaryTable:setTableContainer(e_glossaryTableContainer)
		e_glossaryTable:addHeader({
			{
				name = "term",
				width = "15%",
				text = tr("English Term"),
				sortfunc = glossarySort
			},
			{
				name = "translated",
				width = "15%",
				text = tr("Translated Term"),
				sortfunc = glossarySort
			},
			{
				name = "meaning",
				width = "65%",
				text = tr("English Meaning")
			},
			{
				name = "sensitive",
				width = "5%",
				text = tr("Val."),
				tooltip = tr("Check if english term exists on phrase and also on translation.")
			}
		})
		e_glossaryTable:hide()
		e_guarder:connect(e_glossaryTable, "onSelectionChange", _onSelectTerm)
		e_glossaryTable:toggleSorting(true)
		e_glossaryTable:setSorting(1, TABLE_SORTING_ASC)
		e_glossaryWindowPanel:change()
		e_glossaryWindow:focus()
	else
		if e_glossaryWindow:isExplicitlyVisible() then
			e_glossaryWindow:hide()

			return
		end

		e_glossaryWindow:show()
		e_glossaryWindow:raise()
		e_glossaryWindow:focus()
	end

	updateGlossary()
end

function updateGlossary(term)
	if not e_glossaryTable then
		return
	end

	local language = e_languageComboBox:getCurrentOption().data.id

	if not language then
		return
	end

	local function addRow(glossary)
		local row = e_glossaryTable:addRow({
			{
				text = glossary.term,
				click = _onCellEdit
			},
			{
				text = glossary.translated or "",
				click = _onCellEdit
			},
			{
				text = glossary.meaning,
				click = _onCellEdit
			},
			{
				style = "GlossaryCheckBox"
			}
		})

		row.term = glossary.term

		row:on()

		for _, col in ipairs(row:getChildren()) do
			function col.onClick(...)
				_onGlossaryTableClick(row, col, ...)
			end
		end

		local valiteCol = row:child("col4")

		valiteCol:setChecked(glossary.validate)

		return row
	end

	local focusRow

	if not term then
		e_glossaryTable:clearData()

		for term, v in pairs(p_glossary) do
			local row = addRow(v)

			if p_currentTerm == term then
				focusRow = row
			end
		end
	else
		local rows = e_glossaryTable:getRows()
		local glossary = p_glossary[term]

		if glossary then
			local founded = false

			for _, row in ipairs(rows) do
				if row.term == term then
					local cols = row:getChildren()

					cols[1]:setText(glossary.term)
					cols[2]:setText(glossary.translated)
					cols[3]:setText(glossary.meaning)

					founded = true

					break
				end
			end

			if not founded then
				focusRow = addRow(glossary)
			end
		end
	end

	resizeTableRows(e_glossaryTable)

	if focusRow then
		e_guarder:addEvent(function()
			focusRow:focus()
			e_glossaryTableContainer:ensureChildVisible(focusRow)
		end)
	end

	e_glossaryTable:show()
	e_glossaryWindowPanel:unchange()
end

function _onGlossaryTableClick(row, col, widget, mousePos, button)
	if not e_glossaryTable:isVisible() then
		return
	end

	if button ~= MouseButton.Right then
		if col:getClassName() == "UICheckBox" then
			return _onCellEdit(row, col)
		end

		return
	end

	local menu = e_styler:createWidget("UIPopupMenu")

	menu:addOption(tr("Add"), function()
		local inputBox = e_styler:createRootWidget("TranslationInputBox")

		inputBox:setParent(e_glossaryWindow)
		inputBox:setWidth(480)
		inputBox:setCallbacks(function(term, translated, meaning, validate)
			if meaning and meaning ~= "" then
				local langId = e_languageComboBox:getCurrentOption().data.id

				requestAddGlossaryEntryAndTranslate(term, meaning, validate, translated, langId)
			end
		end)
		inputBox:addLineEdit(tr("English Term") .. ":")
		inputBox:addLineEdit(tr("Translated Term") .. ":")
		inputBox:addLineEdit(tr("English Meaning") .. ":")
		inputBox:addCheckBox(tr("Validate"), true)
		inputBox:display(tr("Add"), tr("Cancel"))
	end)

	local selectedRow = e_glossaryTableContainer:getChildByPos(mousePos)

	if selectedRow then
		menu:addOption(tr("Remove"), function()
			UIMessageBox.displayYesNoBox("MessageBox", "xf071", tr("Are you sure you want to remove this term?"), function()
				if selectedRow then
					local term = selectedRow.term
					local glossary = p_glossary[term]

					if glossary then
						requestRemoveGlossaryEntry(glossary.id)
						e_glossaryTable:removeRow(selectedRow)
					end
				end
			end)
		end)
	end

	menu:display(mousePos)
end

function _onSelectTerm(widget, currentRow, previousRow)
	if not currentRow then
		return
	end

	p_currentTerm = currentRow.term
end

function _onCellEdit(row, col)
	if col:getClassName() == "UICheckBox" then
		col:setChecked(not col:isChecked())

		local isChecked = col:isChecked()
		local glossary = p_glossary[row.term]

		requestUpdateGlossaryEntry(glossary.id, glossary.term, glossary.meaning, isChecked)
	else
		local textEdit = e_styler:createWidget("TextEdit")

		g_rootWidget:addChild(textEdit)
		textEdit:setPosition(col:getPosition())
		textEdit:show()
		textEdit:raise()
		textEdit:focus()
		textEdit:setWidth(col:getWidth())
		textEdit:setText(col:getText())
		textEdit:setCursorIndex(#textEdit:getText())
		connect(textEdit, "onKeyDown", function(widget, keyCode)
			if not g_keyboard.isAnyModifierPressed() and (keyCode == Key.Escape or keyCode == Key.ControllerButtonB) then
				widget:unfocus()

				return true
			end
		end)
		connect(textEdit, "onEnter", function()
			local translated, meaning, term
			local value = textEdit:getText()

			if col:getId() == "col1" then
				term = value
			elseif col:getId() == "col2" then
				translated = value
			elseif col:getId() == "col3" then
				meaning = value
			end

			col:setText(value)

			if row.term == "" then
				return true
			end

			local glossary = p_glossary[row.term]

			if not glossary then
				if meaning and meaning ~= "" then
					requestAddGlossaryEntry(row.term, meaning, glossary.validate)
				end

				return true
			end

			if meaning and meaning ~= glossary.meaning and meaning ~= "" then
				requestUpdateGlossaryEntry(glossary.id, glossary.term, meaning, glossary.validate)
			elseif term and term ~= glossary.term and term ~= "" then
				requestUpdateGlossaryEntry(glossary.id, term, glossary.meaning, glossary.validate)

				p_glossary[row.term] = nil
				p_glossary[term] = glossary
				row.term = term
			elseif translated then
				local langId = e_languageComboBox:getCurrentOption().data.id

				requestSetGlossaryTranslation(glossary.id, translated, langId)
			end

			textEdit:unfocus()

			return true
		end)
		connect(textEdit, "onFocusChange", function(widget, focused)
			if not focused and not widget:isDestroyed() then
				e_guarder:addEvent(function()
					textEdit:destroy()
				end)
			end
		end)
	end
end

function toggleFindWindow()
	if not e_findWindow then
		e_findWindow = e_styler:createWidget("FindWindow", p_allowErrorWindowUndock and g_rootWidget or e_translationWindow)

		if p_allowErrorWindowUndock then
			e_guarder:acquire(e_findWindow)
		end

		e_findTable:setStyler(e_styler)
		e_findTable:setTableContainer(e_findTableContainer)
		e_findTable:addHeader({
			{
				name = "context",
				width = "20%",
				text = tr("Context")
			},
			{
				name = "phrase",
				width = "40%",
				text = tr("Phrase")
			},
			{
				name = "translated",
				width = "40%",
				text = tr("Translated")
			}
		})
		e_findTable:hide()
		e_guarder:connect(e_findTable, "onSelectionChange", _onSelectFilteredItem)
		e_findTable:setSorting(1, TABLE_SORTING_ASC)
		e_findWindowPanel:setChanged(table.empty(p_contexts))
	else
		if e_findWindow:isExplicitlyVisible() then
			e_findWindow:hide()

			return
		end

		e_findWindow:show()
		e_findWindow:raise()
	end

	e_findWindow:focus()
	e_guarder:addEvent(function()
		e_searchPhraseEdit:recursiveFocus()
	end)
end

function _onSearch(widget)
	if e_findWindowPanel:isChanged() then
		return
	end

	if #widget:getText() > 0 and #widget:getText() < 2 then
		local rows = e_findTable:getRows()

		for _, row in ipairs(rows) do
			row:off()

			row.filterItem = nil
		end

		e_findTable:hide()
		e_findWindowPanel:on()
		e_findItemsLabel:hide()
		e_replaceTranslatedEdit:disable()
		e_replaceTranslatedButton:disable()

		return
	end

	local phraseText = e_searchPhraseEdit:getText()
	local phraseLen = string.utf8len(phraseText)
	local translatedPhraseText = e_searchTranslatedEdit:getText()
	local translatedPhraseLen = string.utf8len(translatedPhraseText)

	e_replaceTranslatedEdit:setEnabled(translatedPhraseLen >= 2)

	if phraseLen >= 2 or translatedPhraseLen >= 2 then
		e_findWindowPanel:off()
		e_guarder:rescheduleEvent("search", function()
			e_findTable:setLayoutUpdatesEnabled(false)

			local matchWholeWord = e_searchPhraseEdit:child("matchWholeWord"):isOn()
			local matchCase = e_searchPhraseEdit:child("matchCase"):isOn()

			if not matchCase then
				phraseText = phraseText:utf8lower()
			end

			local tmatchWholeWord = e_searchTranslatedEdit:child("matchWholeWord"):isOn()
			local tmatchCase = e_searchTranslatedEdit:child("matchCase"):isOn()

			if not tmatchCase then
				translatedPhraseText = translatedPhraseText:utf8lower()
			end

			p_filtered = {}

			local count = 0

			for context, items in pairs(p_contexts) do
				if context ~= "" then
					for _, item in ipairs(items) do
						local filterPhrase
						local hasPhrase = false

						if phraseLen > 0 then
							hasPhrase = true

							local phrase = string.gsub(item.phrase, "\n", "\\n")

							if not matchCase then
								phrase = phrase:utf8lower()
							end

							local ps, pe

							if matchWholeWord then
								ps, pe = string.matchWholeWord(phrase, phraseText)
							else
								ps, pe = string.find(phrase, phraseText, 1, true)
							end

							if ps and pe then
								filterPhrase = {
									s = string.utf8pos(phrase, ps),
									e = string.utf8pos(phrase, pe)
								}
							end
						end

						local filterTranslation
						local hasTranslation = false

						if translatedPhraseLen > 0 then
							hasTranslation = true

							local translation = string.gsub(item.translation, "\n", "\\n")

							if not tmatchCase then
								translation = translation:utf8lower()
							end

							local ts, te

							if tmatchWholeWord then
								ts, te = string.matchWholeWord(translation, translatedPhraseText)
							else
								ts, te = string.find(translation, translatedPhraseText, 1, true)
							end

							if ts and te then
								filterTranslation = {
									s = string.utf8pos(translation, ts),
									e = string.utf8pos(translation, te)
								}
							end
						end

						if hasPhrase and hasTranslation and filterPhrase and filterTranslation or hasPhrase and not hasTranslation and filterPhrase or hasTranslation and not hasPhrase and filterTranslation then
							if not p_filtered[context] then
								p_filtered[context] = {}
							end

							if not p_filtered[context][item.phrase] then
								local filterItem = {
									item = item,
									phrase = filterPhrase,
									translation = filterTranslation,
									id = count
								}

								table.insert(p_filtered[context], filterItem)

								p_filtered[context][item.phrase] = true
								count = count + 1
							end
						end
					end
				end
			end

			local index = 0
			local rows = e_findTable:getRows()

			for context, filter in pairs(p_filtered) do
				for _, filterItem in ipairs(filter) do
					if index >= p_maxFindLines then
						break
					end

					index = index + 1

					local item = filterItem.item
					local name = item.contextName
					local phrase = string.gsub(item.phrase, "\n", "\\n")
					local phraseLength = string.utf8len(phrase)

					if filterItem.phrase then
						local len = math.abs((60 - phraseLen) / 2)
						local s = filterItem.phrase.s - len
						local startPhrase = ""

						if s < 1 then
							s = 1
						else
							startPhrase = "..."
						end

						startPhrase = startPhrase .. phrase:utf8sub(s, filterItem.phrase.s - 1)

						local highlighted = phrase:utf8sub(filterItem.phrase.s, filterItem.phrase.e)
						local endIndex = math.min(filterItem.phrase.e + len, phraseLength)
						local endPhrase = phrase:utf8sub(filterItem.phrase.e + 1, endIndex)
						local e = filterItem.phrase.e + len + 1

						if e < phraseLength then
							endPhrase = endPhrase .. "..."
						end

						phrase = string.format("%s<span style=\"color: white;\">%s</span>%s", startPhrase:escape_html(), highlighted:escape_html(), endPhrase:escape_html())
					elseif phraseLength > 60 then
						phrase = phrase:utf8sub(1, 60):escape_html() .. "..."
					end

					local translation = string.gsub(item.translation, "\n", "\\n")
					local translationLength = string.utf8len(translation)

					if filterItem.translation then
						local len = math.abs((60 - translatedPhraseLen) / 2)
						local s = filterItem.translation.s - len
						local startTranslation = ""

						if s < 1 then
							s = 1
						else
							startTranslation = "..."
						end

						startTranslation = startTranslation .. translation:utf8sub(s, filterItem.translation.s - 1)

						local highlighted = translation:utf8sub(filterItem.translation.s, filterItem.translation.e)
						local endIndex = math.min(filterItem.translation.e + len, translationLength)
						local endTranslation = translation:utf8sub(filterItem.translation.e + 1, endIndex)
						local e = filterItem.translation.e + len + 1

						if e < translationLength then
							endTranslation = endTranslation .. "..."
						end

						translation = string.format("%s<span style=\"color: white;\">%s</span>%s", startTranslation:escape_html(), highlighted:escape_html(), endTranslation:escape_html())
					elseif translationLength > 60 then
						translation = translation:utf8sub(1, 60):escape_html() .. "..."
					end

					local row = rows[index]
					local contextCol, phraseCol, translationCol

					if not row then
						row = e_findTable:addRow({
							{
								text = name,
								sortvalue = context
							},
							{
								html = phrase,
								sortvalue = item.phrase
							},
							{
								html = translation,
								sortvalue = item.translation
							}
						})
					else
						contextCol = row:child("col1")

						contextCol:setText(name)

						contextCol.sortvalue = context
						phraseCol = row:child("col2")

						phraseCol:setHTML(phrase)

						phraseCol.sortvalue = item.phrase
						translationCol = row:child("col3")

						translationCol:setHTML(translation)

						translationCol.sortvalue = item.translation
					end

					row:on()

					row.item = item
					row.context = context
					row.filterItem = filterItem
				end

				if index >= p_maxFindLines then
					break
				end
			end

			if index ~= count then
				e_findItemsLabel:setText(string.format("%d result%s, but only %d are displayed", count, count > 1 and "s" or "s", index))
				e_replaceTranslatedEdit:disable()
				e_replaceTranslatedButton:disable()
			else
				e_replaceTranslatedEdit:setEnabled(translatedPhraseLen >= 2)
				e_replaceTranslatedButton:setEnabled(translatedPhraseLen >= 2)
				e_findItemsLabel:setText(string.format("%d result%s", count, count > 1 and "s" or "s"))
			end

			e_findItemsLabel:show()

			local phraseCol = e_findTable:getColumnByIndex(2)

			phraseCol:setText(tr("Phrase"))

			for i = index + 1, #rows do
				rows[i]:off()

				rows[i]:child("col1").sortvalue = ""
				rows[i].filterItem = nil
			end

			e_findTable:sort()
			e_findTable:setLayoutUpdatesEnabled(true)
			e_findTable:show()
		end, 250)
	end
end

function toggleErrorWindow()
	if not e_errorWindow then
		e_errorWindow = e_styler:createWidget("ErrorWindow", p_allowErrorWindowUndock and g_rootWidget or e_translationWindow)

		if p_allowErrorWindowUndock then
			e_guarder:acquire(e_errorWindow)
		end

		e_errorTable:setStyler(e_styler)
		e_errorTable:setTableContainer(e_errorTableContainer)
		e_errorTable:addHeader({
			{
				name = "phrase",
				width = "35%",
				text = tr("English")
			},
			{
				name = "translated",
				width = "35%",
				text = tr("Translated")
			},
			{
				name = "error",
				width = "23%",
				text = tr("Error")
			},
			{
				name = "severity",
				width = "7%",
				text = tr("Severity")
			}
		})
		e_guarder:connect(e_errorTable, "onSelectionChange", _onSelectFilteredItem)
		e_errorTable:setSorting(1, TABLE_SORTING_ASC)
		refreshErrors()
	else
		if e_errorWindow:isExplicitlyVisible() then
			e_errorWindow:hide()

			return
		end

		e_errorWindow:show()
		e_errorWindow:raise()
		refreshErrors(true)
	end

	e_errorWindow:focus()
end

function formatErrorTarget(target, positions, severity, errors)
	if #positions == 0 then
		return target
	end

	for i, d in ipairs(positions) do
		local previous = positions[i - 1]

		if not previous then
			d.startS = 1
		else
			d.startS = previous[2] + 1
		end

		d.startE = d[1] - 1
	end

	local text = ""
	local lastPos

	for _, data in ipairs(positions) do
		local startText = string.utf8sub(target, data.startS, data.startE)

		startText = string.escape_html(startText:gsub("\n", "\\n"))

		local highlight = string.utf8sub(target, data[1], data[2])

		text = text .. startText .. "<span style=\"color:" .. ErrorColor[severity] .. "\">" .. highlight:gsub("%s", "~") .. "</span>"
		lastPos = data[2]

		table.insert(errors, {
			s = data[1],
			e = data[2],
			text = highlight
		})
	end

	if lastPos then
		local endText = string.utf8sub(target, lastPos + 1)

		endText = string.escape_html(endText:gsub("\n", "\\n"))
		text = text .. endText
	end

	return text
end

function formatError(context, item)
	local errMessage, errData

	local function errorFunc(msg, data)
		errMessage = msg
		errData = data
	end

	if item.spellErrors then
		errMessage = PhraseSpellError

		local positions = {}

		for i = 1, #item.spellErrors, 2 do
			local s = item.spellErrors[i] + 1
			local e = item.spellErrors[i + 1] + 1

			table.insert(positions, {
				string.utf8pos(item.phrase, s),
				string.utf8pos(item.phrase, e)
			})
		end

		errData = {
			severity = ErrorLevel.Medium,
			positions = positions
		}
	elseif item.translationSpellErrors then
		errMessage = TranslationSpellError

		local translation = item.translationSpellErrors.translation
		local errorPositions = item.translationSpellErrors.positions
		local positions = {}

		for i = 1, #errorPositions, 2 do
			local s = errorPositions[i] + 1
			local e = errorPositions[i + 1] + 1

			table.insert(positions, {
				string.utf8pos(translation, s),
				string.utf8pos(translation, e)
			})
		end

		errData = {
			severity = ErrorLevel.Low,
			translationPositions = positions
		}
	end

	if not errMessage or not errData then
		validateTranslation(item.phrase, item.translation, errorFunc)
	end

	if errMessage and errData then
		local phrase = item.phrase
		local translation = item.translation
		local data = errData
		local errors = {}

		if data.index then
			data.positions = {
				{
					data.index,
					data.index
				}
			}
		end

		if data.translationIndex then
			data.translationPositions = {
				{
					data.translationIndex,
					data.translationIndex
				}
			}
		end

		if data.positions then
			phrase = formatErrorTarget(phrase, data.positions, errData.severity, errors)
		else
			phrase = string.escape_html(phrase:gsub("\n", "\\n"))
		end

		if data.translationPositions then
			translation = formatErrorTarget(translation, data.translationPositions, errData.severity, errors)
		else
			translation = string.escape_html(translation:gsub("\n", "\\n"))
		end

		return {
			context = context,
			item = item,
			phrase = phrase,
			translation = translation,
			error = errMessage,
			severity = data.severity,
			errors = errors
		}
	end
end

function refreshErrors(dontReset, currentError)
	if not dontReset or not p_errors or #p_errors == 0 then
		p_errors = {}

		for context, items in pairs(p_contexts) do
			if context ~= "" then
				for _, item in ipairs(items) do
					local data = formatError(context, item)

					if data then
						table.insert(p_errors, data)
					end
				end
			end
		end
	elseif not currentError then
		return
	else
		for i, errorData in ipairs(p_errors) do
			if errorData.context == p_currentContext.id and p_currentItem == errorData.item then
				local data = formatError(p_currentContext.id, p_currentItem)

				if data then
					errorData = data

					break
				end

				table.remove(p_errors, i)

				break
			end
		end
	end

	e_errorItemsLabel:setText(tr("%d errors", #p_errors))

	local rows = e_errorTable:getRows()
	local index = 0

	for _, errorData in ipairs(p_errors) do
		index = index + 1

		local row = rows[index]

		if not row then
			local severityText = ErrorSeverity[errorData.severity]

			if errorData.item.fixed then
				severityText = severityText .. "\n" .. tr("Reported")
			end

			row = e_errorTable:addRow({
				{
					html = errorData.phrase,
					sortvalue = errorData.item.timestamp
				},
				{
					html = errorData.translation
				},
				{
					text = errorData.error
				},
				{
					text = severityText,
					sortvalue = errorData.severity
				}
			})

			local phraseCol = row:child("col1")

			phraseCol.onClick = _onErrorClick

			local translateCol = row:child("col2")

			translateCol.onClick = _onErrorClick
		else
			local phraseCol = row:child("col1")
			local translatedCol = row:child("col2")
			local errorCol = row:child("col3")
			local severityCol = row:child("col4")

			phraseCol:setHTML(errorData.phrase)

			phraseCol.sortvalue = errorData.item.timestamp

			translatedCol:setHTML(errorData.translation)
			errorCol:setText(errorData.error)
			severityCol:setText(ErrorSeverity[errorData.severity])

			severityCol.sortvalue = errorData.severity
		end

		row.context = errorData.context
		row.item = errorData.item
		row.errors = errorData.errors
		row.error = true

		row:on()
	end

	for i = index + 1, #rows do
		local row = rows[i]

		if row then
			row:off()

			row:child("col1").sortvalue = -1
			row:child("col4").sortvalue = 0
			row.error = nil
		end
	end

	e_errorTable:sort()
	resizeTableRows(e_errorTable)

	if not dontReset then
		return
	end

	e_guarder:addEvent(function()
		for _, row in ipairs(e_errorTable:getRows()) do
			if row.item == p_currentItem then
				row:recursiveFocus()
				e_errorTableContainer:ensureChildVisible(row)
			end
		end
	end)
end

function toggleIgnoredWindow()
	if not e_ignoredWindow then
		e_ignoredWindow = e_styler:createWidget("IgnoredWindow", e_translationWindow)

		local function ignoredSort(rowA, rowB, sortType)
			if sortType == TABLE_SORTING_ASC then
				return string.utf8lower(rowA.sortvalue) < string.utf8lower(rowB.sortvalue)
			end

			return string.utf8lower(rowA.sortvalue) > string.utf8lower(rowB.sortvalue)
		end

		e_ignoredWordsTable:setStyler(e_styler)
		e_ignoredWordsTable:setTableContainer(e_ignoredWordsTableContainer)
		e_ignoredWordsTable:addHeader({
			{
				name = "word",
				width = "100%",
				text = tr("Word"),
				sortfunc = ignoredSort
			}
		})
		e_ignoredWordsTable:toggleSorting(true)
		e_ignoredWordsTable:setSorting(1, TABLE_SORTING_ASC)
		e_ignoredPhrasesTable:setStyler(e_styler)
		e_ignoredPhrasesTable:setTableContainer(e_ignoredPhrasesTableContainer)
		e_ignoredPhrasesTable:addHeader({
			{
				name = "phrase",
				width = "50%",
				text = tr("Phrase")
			},
			{
				name = "translated",
				width = "50%",
				text = tr("Translated")
			}
		})
		e_ignoredPhrasesTable:toggleSorting(true)
		e_ignoredPhrasesTable:setSorting(1, TABLE_SORTING_ASC)
		connect(e_ignoredPhrasesTable, "onSelectionChange", _onSelectFilteredItem)
		e_ignoredWindow:show()
		e_ignoredWindow:raise()
		e_ignoredWindow:focus()
		e_ignoredPhrasesTable:getParent():focus()
		e_ignoredPhrasesTable:getParent():unfocus()
	else
		if e_ignoredWindow:isExplicitlyVisible() then
			e_ignoredWindow:hide()

			return
		end

		e_ignoredWindow:show()
		e_ignoredWindow:raise()
		e_ignoredWindow:focus()
	end

	updateIgnoredWords()
	updateIgnoredPhrases()
end

function updateIgnoredWords(word)
	if not e_ignoredWordsTable then
		return
	end

	local language = e_languageComboBox:getCurrentOption().data.id

	if not language then
		return
	end

	local function addRow(word)
		local row = e_ignoredWordsTable:addRow({
			{
				text = word
			}
		})

		row.word = word

		row:on()

		for _, col in ipairs(row:getChildren()) do
			function col.onClick(...)
				_onIgnoredWordsClick(...)
			end
		end
	end

	if not word then
		e_ignoredWordsTable:clearData()

		for word in pairs(p_ignoredWords) do
			addRow(word)
		end
	else
		local rows = e_ignoredWordsTable:getRows()

		if not p_ignoredWords[word] then
			for _, row in ipairs(rows) do
				if row.word == word then
					e_ignoredWordsTable:removeRow(row, true)

					break
				end
			end
		else
			local foundWord = false

			for _, row in ipairs(rows) do
				if row.word == word then
					foundWord = true

					break
				end
			end

			if not foundWord then
				addRow(word)
			end
		end
	end

	resizeTableRows(e_ignoredWordsTable)
	e_ignoredWordsTable:show()
end

function updateIgnoredPhrases(phrase)
	if not e_ignoredPhrasesTable then
		return
	end

	local language = e_languageComboBox:getCurrentOption().data.id

	if not language then
		return
	end

	local function addRow(phrase, translated)
		local row = e_ignoredPhrasesTable:addRow({
			{
				text = phrase
			},
			{
				text = translated
			}
		})

		row.phrase = phrase

		row:on()

		local found = false

		for context, items in pairs(p_contexts) do
			if context ~= "" then
				for _, item in ipairs(items) do
					if item.phrase == phrase and item.translation == translated then
						row.context = context
						row.item = item
						found = true

						break
					end
				end
			end

			if found then
				break
			end
		end

		for _, col in ipairs(row:getChildren()) do
			function col.onClick(...)
				_onIgnoredPhrasesClick(...)
			end
		end
	end

	if not phrase then
		e_ignoredPhrasesTable:clearData()

		for phrase, translated in pairs(p_ignoredPhrases) do
			addRow(phrase, translated)
		end
	else
		local rows = e_ignoredPhrasesTable:getRows()

		if not p_ignoredPhrases[phrase] then
			for _, row in ipairs(rows) do
				if row.phrase == phrase then
					e_ignoredPhrasesTable:removeRow(row, true)

					break
				end
			end
		else
			local foundPhrase = false

			for _, row in ipairs(rows) do
				if row.phrase == phrase then
					foundPhrase = true

					break
				end
			end

			if not foundPhrase then
				addRow(phrase, p_ignoredPhrases[phrase])
			end
		end
	end

	resizeTableRows(e_ignoredPhrasesTable)
	e_ignoredPhrasesTable:show()
end

function _onIgnoredWordsClick(widget, mousePos, button)
	if button ~= MouseButton.Right then
		return
	end

	local menu = e_styler:createWidget("UIPopupMenu")

	menu:addOption(tr("Add"), function()
		local inputBox = e_styler:createRootWidget("TranslationInputBox")

		inputBox:setParent(e_ignoredWindow)
		inputBox:setWidth(480)
		inputBox:setCallbacks(function(word)
			requestAddIgnoredWord(word)
		end)
		inputBox:addLineEdit(tr("Word") .. ":")
		inputBox:display(tr("Add"), tr("Cancel"))
	end)

	local selectedRow = e_ignoredWordsTableContainer:getChildByPos(mousePos)

	if selectedRow then
		local word = selectedRow.word

		menu:addOption(tr("Remove"), function()
			UIMessageBox.displayYesNoBox("MessageBox", "xf071", tr("Are you sure you want to remove '%s'?", word), function()
				local ignoredWord = p_ignoredWords[word]

				if ignoredWord then
					requestRemoveIgnoredWord(word)
					e_ignoredWordsTable:removeRow(selectedRow)
				end
			end)
		end)
	end

	menu:display(mousePos)
end

function _onIgnoredPhrasesClick(widget, mousePos, button)
	if button ~= MouseButton.Right then
		return
	end

	local menu = e_styler:createWidget("UIPopupMenu")
	local selectedRow = e_ignoredPhrasesTableContainer:getChildByPos(mousePos)

	if selectedRow then
		local phrase = selectedRow.phrase

		menu:addOption(tr("Remove"), function()
			UIMessageBox.displayYesNoBox("MessageBox", "xf071", tr("Are you sure you want to remove '%s'?", phrase), function()
				local ignoredPhrase = p_ignoredPhrases[phrase]

				if ignoredPhrase then
					local langId = e_languageComboBox:getCurrentOption().data.id

					requestRemoveIgnoredPhrase(phrase, langId)
					e_ignoredPhrasesTable:removeRow(selectedRow)
				end
			end)
		end)
	end

	menu:display(mousePos)
end

function validateTranslation(phrase, translation, errorFunc)
	if p_ignoredPhrases[phrase] then
		return true
	end

	if string.find(translation, "___") then
		errorFunc(tr("Context sequence \"%s\" must be removed.", "___"))

		return false
	end

	local defaultInvalidChars = InvalidCharsConfig.default
	local index, char = phrase:utf8hascharacters(defaultInvalidChars)

	if index then
		if char == "\t" then
			char = "\\t"
		end

		errorFunc(tr("Invalid special character '%s'.", char), {
			severity = ErrorLevel.High,
			index = index
		})

		return false
	end

	local currentLang = e_languageComboBox:getCurrentOption().data.name
	local invalidChars

	for _, cfg in ipairs(InvalidCharsConfig) do
		for _, lang in ipairs(cfg.languages) do
			if lang == currentLang then
				invalidChars = cfg.chars

				break
			end
		end
	end

	invalidChars = invalidChars or defaultInvalidChars
	index, char = translation:utf8hascharacters(invalidChars)

	if index then
		if char == "\t" then
			char = "\\t"
		end

		errorFunc(tr("Invalid special character '%s'.", char), {
			severity = ErrorLevel.High,
			index = index
		})

		return false
	end

	index = string.find(phrase, "^[ \t\r\v\f]+")

	if index then
		errorFunc(tr("Excessive spaces at the beginning of the phrase."), {
			severity = ErrorLevel.High,
			translationIndex = string.utf8pos(phrase, index)
		})

		return false
	end

	index = string.find(phrase, "[ \t\r\v\f]+$")

	if index then
		errorFunc(tr("Excessive spaces at the end of the phrase."), {
			severity = ErrorLevel.High,
			translationIndex = string.utf8pos(phrase, index)
		})

		return false
	end

	index = string.find(translation, "^[ \t\r\v\f]+")

	if index then
		errorFunc(tr("Excessive spaces at the beginning of the translation."), {
			severity = ErrorLevel.High,
			translationIndex = string.utf8pos(translation, index)
		})

		return false
	end

	index = string.find(translation, "[ \t\r\v\f]+$")

	if index then
		errorFunc(tr("Excessive spaces at the end of the translation."), {
			severity = ErrorLevel.High,
			translationIndex = string.utf8pos(translation, index)
		})

		return false
	end

	local positions = matchExceededSpaces(phrase)

	if positions then
		local spaces = string.utf8sub(phrase, 1, positions[1][2] - 1)
		local text = string.match(spaces, "([^%s]+)%s*$") or spaces

		errorFunc(tr("Excessive spaces after '%s' in the phrase.", text), {
			severity = ErrorLevel.High,
			positions = positions
		})

		return false
	end

	local positions = matchExceededSpaces(translation)

	if positions then
		local spaces = string.utf8sub(translation, 1, positions[1][2] - 1)
		local text = string.match(spaces, "([^%s]+)%s*$") or spaces

		errorFunc(tr("Excessive spaces after '%s' in the translation.", text), {
			severity = ErrorLevel.High,
			translationPositions = positions
		})

		return false
	end

	if #phrase == 0 or #translation == 0 then
		return true
	end

	local matchPattern, missing, exceeded = matchPatterns(phrase, translation)

	if not matchPattern then
		if #missing > 0 then
			local str = ""
			local positions = {}

			for _, v in ipairs(missing) do
				if #str == 0 then
					str = str .. v.pattern
				else
					str = str .. ", " .. v.pattern
				end

				table.insert(positions, {
					string.utf8pos(phrase, v.spos),
					string.utf8pos(phrase, v.epos)
				})
			end

			errorFunc(tr("Translation is not valid. Missing patterns: %s. (Use Ctrl+E to add missing tags)", str), {
				severity = ErrorLevel.High,
				positions = positions
			})
		elseif #exceeded > 0 then
			local str = ""
			local positions = {}

			for _, v in ipairs(exceeded) do
				if #str == 0 then
					str = str .. v.pattern
				else
					str = str .. ", " .. v.pattern
				end

				table.insert(positions, {
					string.utf8pos(translation, v.spos),
					string.utf8pos(translation, v.epos)
				})
			end

			errorFunc(tr("Translation is not valid. Exceeded patterns: %s. (Use Ctrl+Shift+E to remove exceeded tags)", str), {
				severity = ErrorLevel.High,
				positions = positions
			})
		end

		return false
	end

	if not matchPhrases(phrase, translation) then
		errorFunc(tr("Translation is not valid. Check punctuation at the end."), {
			severity = ErrorLevel.High
		})

		return false
	end

	local _, newLines = string.gsub(phrase, "\n", "")
	local _, translationNewLines = string.gsub(translation, "\n", "")

	if newLines ~= translationNewLines then
		errorFunc(tr("Translation line count mismatch. Expected %d, found %d", newLines, translationNewLines), {
			severity = ErrorLevel.High
		})

		return false
	end

	local data = matchGlossaryWords(phrase)
	local positions, translationPositions, missingTranslatedWords, missingGlossaryWords

	if data then
		local str = ""
		local ctranslation = translation
		local terms = {}

		for _, v in ipairs(data) do
			local glossary = v.glossary
			local term = glossary.term
			local translated = glossary.translated
			local word = v.word

			if glossary.validate then
				if not missingTranslatedWords and not terms[glossary.term] and term ~= word then
					terms[glossary.term] = true

					if #str == 0 then
						str = str .. glossary.term
					else
						str = str .. ", " .. glossary.term
					end

					if not missingGlossaryWords then
						positions = {}
						missingGlossaryWords = true
					end

					local s, e = string.find(phrase, v.word, 1, false)

					table.insert(positions, {
						string.utf8pos(phrase, s),
						string.utf8pos(phrase, e)
					})
				elseif not missingGlossaryWords and not terms[glossary.term] and term == word then
					local ts, te = string.find(ctranslation, translated, 1, false)

					if not ts then
						terms[glossary.term] = true

						if #str == 0 then
							str = str .. glossary.term .. " > " .. glossary.translated
						else
							str = str .. ", " .. glossary.term .. " > " .. glossary.translated
						end

						if not missingTranslatedWords then
							positions = {}
							translationPositions = {}
							missingTranslatedWords = true
						end

						local s, e

						repeat
							s, e = string.find(phrase, v.word, e, false)

							if not s then
								break
							end

							table.insert(positions, {
								string.utf8pos(phrase, s),
								string.utf8pos(phrase, e)
							})
						until false

						s, e = nil

						repeat
							s, e = string.find(translation, translated, e, false)

							if not s then
								break
							end

							table.insert(translationPositions, {
								string.utf8pos(translation, s),
								string.utf8pos(translation, e)
							})
						until false
					else
						ts = string.utf8pos(ctranslation, ts)
						te = string.utf8pos(ctranslation, te)
						ctranslation = string.utf8sub(ctranslation, 1, ts - 1) .. string.utf8sub(ctranslation, te + 1)
					end
				end
			end
		end

		if missingGlossaryWords then
			errorFunc(tr("Missing glossary terms. %s", str), {
				severity = ErrorLevel.Medium,
				positions = positions
			})
		end

		if missingTranslatedWords then
			table.sort(translationPositions, function(a, b)
				return a[1] < b[1]
			end)
			errorFunc(tr("Glossary terms are missing or have the incorrect amount. %s", str), {
				severity = ErrorLevel.Medium,
				positions = positions,
				translationPositions = translationPositions
			})
		end
	end

	return true
end

function _onReplace()
	local replaceText = e_replaceTranslatedEdit:getText()
	local translatedPhraseText = e_searchTranslatedEdit:getText()
	local replaceItems = {}
	local errorItems = {}
	local errorCount = 0

	for _, filter in pairs(p_filtered) do
		for _, filterItem in ipairs(filter) do
			if filterItem.translation then
				local item = filterItem.item
				local s = item.translation:utf8sub(1, filterItem.translation.s - 1)
				local e = item.translation:utf8sub(filterItem.translation.e + 1)

				local function errorFunc(msg)
					errorItems[filterItem.id] = msg
					errorCount = errorCount + 1
				end

				local translation = s .. replaceText .. e
				local phrase = item.phrase

				if validateTranslation(phrase, translation, errorFunc) then
					table.insert(replaceItems, {
						phrase = phrase,
						translation = translation,
						item = item
					})
				end
			end
		end
	end

	if errorCount > 0 then
		UIMessageBox.displayOkBox("MessageBox", "xf071", tr("%d errors found, please fix them before replace.", errorCount))

		local phraseCol = e_findTable:getColumnByIndex(2)

		phraseCol:setText(tr("Error"))

		local rows = e_findTable:getRows()

		for _, row in ipairs(rows) do
			if row.filterItem and errorItems[row.filterItem.id] then
				row:on()

				local col = row:child("col2")

				col:setHTML(string.format("<span style=\"color:red\">%s</span>", errorItems[row.filterItem.id]))
			else
				row:off()
			end
		end

		return
	end

	local message = tr("%d occurrence(s) replaced.", #replaceItems)

	if #replaceItems > 0 then
		UIMessageBox.displayYesNoBox("MessageBox", "xf071", tr("Are you sure you want to replace '%s' with '%s' in %d phrases?", translatedPhraseText, replaceText, #replaceItems), function()
			local langId = e_languageComboBox:getCurrentOption().data.id

			for _, replaceItem in ipairs(replaceItems) do
				requestTranslate(replaceItem.phrase, replaceItem.translation, e_languageComboBox:getCurrentOption().data.id)

				if p_ignoredPhrases[replaceItem.phrase] == replaceItem.item.translation and replaceItem.item.translation ~= replaceItem.translation then
					requestRemoveIgnoredPhrase(replaceItem.phrase, langId)
				end

				replaceItem.item.translation = replaceItem.translation
			end

			e_replaceTranslatedEdit:setText("")
			e_searchTranslatedEdit:setText("")

			local rows = e_findTable:getRows()

			for _, row in ipairs(rows) do
				row:off()
			end

			e_findTable:hide()
			e_findWindowPanel:on()
			e_findItemsLabel:hide()
			e_replaceTranslatedEdit:disable()
			e_replaceTranslatedButton:disable()
			UIMessageBox.displayOkBox("MessageBox", "xf00c", message)
			refreshFind()
		end)
	else
		UIMessageBox.displayOkBox("MessageBox", "xf00c", message)
	end
end

function updateFind()
	if not e_findWindow then
		return
	end

	e_findWindow:setText(tr("Find") .. " " .. tr("(refresh needed)"))
	e_refreshFindButton:enable()
end

function refreshFind()
	if e_searchPhraseEdit:getText() ~= "" then
		_onSearch(e_searchPhraseEdit)
	elseif e_searchTranslatedEdit:getText() ~= "" then
		_onSearch(e_searchTranslatedEdit)
	end

	e_refreshFindButton:disable()
	e_findWindow:setText(tr("Find"))
end

function _onSelectFilteredItem(widget, currentRow, previousRow)
	if not currentRow then
		return
	end

	local contextRow = e_contextTable:getRowById(currentRow.context)

	if contextRow then
		e_guarder:addEvent(function()
			contextRow:focus()
			e_contextTableContainer:ensureChildVisible(contextRow)
			e_guarder:addEvent(function()
				local rows = e_phrasesTable:getRows()

				for _, row in ipairs(rows) do
					if row.item == currentRow.item then
						row:focus()
						e_phrasesTableContainer:ensureChildVisible(row)

						break
					end
				end

				e_guarder:addEvent(function()
					currentRow:recursiveFocus()

					local filterItem = currentRow.filterItem

					if filterItem then
						if filterItem.phrase then
							e_phraseText:setSelection(filterItem.phrase.s - 1, filterItem.phrase.e)
						else
							e_phraseText:clearSelection()
						end

						if filterItem.translation then
							e_translationText:setSelection(filterItem.translation.s - 1, filterItem.translation.e)
						else
							e_translationText:clearSelection()
						end
					end

					local errorFunc = currentRow.error

					if errorFunc then
						validateTranslation(currentRow.item.phrase, currentRow.item.translation, _onTranslationError)
					end
				end)
			end)
		end)
	end
end

function showInteractPopupMenu(parent, mousePos, phrase, text, showGlossary)
	local menu = e_styler:createWidget("PopupMenu")

	if showGlossary then
		local glossaryEntry = p_glossary[text]

		if not glossaryEntry then
			menu:addOption(tr("Add '%s' to Glossary", text), function()
				local inputBox = e_styler:createRootWidget("TranslationInputBox")

				inputBox:setParent(parent)
				inputBox:setWidth(480)
				inputBox:setCallbacks(function(term, translated, meaning, validate)
					local langId = e_languageComboBox:getCurrentOption().data.id

					requestAddGlossaryEntryAndTranslate(term, meaning, validate, translated, langId)
				end)
				inputBox:addLineEdit(tr("English Term") .. ":", text)
				inputBox:addLineEdit(tr("Translated Term") .. ":", text)
				inputBox:addLineEdit(tr("English Meaning") .. ":")
				inputBox:addCheckBox(tr("Validate"), true)
				inputBox:display(tr("Add"), tr("Cancel"))
			end)
		else
			menu:addOption(tr("Remove '%s' from Glossary", text), function()
				UIMessageBox.displayYesNoBox("MessageBox", "xf071", tr("Are you sure you want to remove '%s' from Glossary?", text), function()
					requestRemoveGlossaryEntry(glossaryEntry.id)
				end)
			end)
		end
	end

	if text then
		local ignoredWord = p_ignoredWords[text]

		if not ignoredWord then
			menu:addOption(tr("Add '%s' to Ignored Words", text), function()
				local inputBox = e_styler:createRootWidget("TranslationInputBox")

				inputBox:setParent(parent)
				inputBox:setWidth(480)
				inputBox:setCallbacks(function(word)
					requestAddIgnoredWord(word)
					e_guarder:scheduleEvent(function()
						refreshErrors()
					end, 50)
				end)
				inputBox:addLineEdit(tr("Word") .. ":", text)
				inputBox:display(tr("Add"), tr("Cancel"))
			end)
		else
			menu:addOption(tr("Remove '%s' from Ignored Words", text), function()
				UIMessageBox.displayYesNoBox("MessageBox", "xf071", tr("Are you sure you want to remove '%s' from Ignored Words?", text), function()
					requestRemoveIgnoredWord(text)
				end)
			end)
		end
	end

	if phrase then
		local ignoredPhrases = p_ignoredPhrases[phrase]
		local langId = e_languageComboBox:getCurrentOption().data.id

		if not ignoredPhrases then
			menu:addOption(tr("Add to Ignored Phrases", phrase), function()
				requestAddIgnoredPhrase(phrase, langId)
				e_guarder:scheduleEvent(function()
					refreshErrors()
				end, 50)
			end)
		else
			menu:addOption(tr("Remove from Ignored Phrases"), function()
				UIMessageBox.displayYesNoBox("MessageBox", "xf071", tr("Are you sure you want to remove '%s' from Ignored Phrases?", phrase), function()
					requestRemoveIgnoredPhrase(phrase, langId)
				end)
			end)
		end
	end

	menu:display(mousePos)
end

function _onErrorClick(col, mousePos, button)
	if button == MouseButton.Right then
		local text = col:getText()
		local textPos = 0

		if text == "" and col.getHTML then
			local html = col:getHTML():striphtml()

			text = html

			col:setText(html)

			textPos = col:getTextPos(mousePos)

			col:setText("")
		else
			textPos = col:getTextPos(mousePos)
		end

		local row = col:getParent()
		local errors = row.errors
		local closest
		local closestDist = math.huge

		for _, data in ipairs(errors) do
			local dist = 0

			if textPos < data.s then
				dist = data.s - textPos
			elseif textPos > data.e then
				dist = textPos - data.e
			else
				dist = 0
			end

			if dist < closestDist then
				closestDist = dist
				closest = data
			end
		end

		local phrase = row.item.phrase
		local translation = row.item.translation

		if #translation == 0 then
			phrase = nil
		end

		if closest then
			text = closest.text

			showInteractPopupMenu(e_errorWindow, mousePos, phrase, text, true)
		else
			showInteractPopupMenu(e_errorWindow, mousePos, phrase)
		end
	end

	return true
end

function toggleHistory()
	if not e_historyWindow then
		e_historyWindow = e_styler:createWidget("HistoryWindow", e_translationWindow)

		e_historyTable:setStyler(e_styler)
		e_historyTable:setTableContainer(e_historyTableContainer)
		e_historyTable:addHeader({
			{
				name = "time",
				width = "14%",
				text = tr("Date")
			},
			{
				name = "translator",
				width = "10%",
				text = tr("Translator")
			},
			{
				name = "phrase",
				width = "38%",
				text = tr("Phrase")
			},
			{
				name = "translated",
				width = "38%",
				text = tr("Translated / Fixed Phrase")
			}
		})
		e_historyTable:hide()
		e_guarder:connect(e_historyTable, "onSelectionChange", _onSelectFilteredItem)
		e_historyTable:setSorting(1, TABLE_SORTING_DESC)
		e_historyWindowPanel:setChanged(table.empty(p_contexts))
	else
		if e_historyWindow:isExplicitlyVisible() then
			e_historyWindow:hide()

			return
		end

		e_historyWindow:show()
		e_historyWindow:raise()
	end

	e_historyWindow:focus()
	updateHistory()
end

function updateHistory()
	if not e_historyTable then
		return
	end

	local historyItems = {}

	for context, items in pairs(p_contexts) do
		for _, item in ipairs(items) do
			if not historyItems[item.phrase] and (item.timestamp > 0 or item.fixed and item.fixed.timestamp > 0) then
				historyItems[item.phrase] = true

				table.insert(historyItems, {
					item = item,
					context = context
				})
			end
		end
	end

	table.sort(historyItems, function(a, b)
		return (a.item.timestamp or 0) > (b.item.timestamp or 0)
	end)

	local rows = e_historyTable:getRows()
	local index = 1

	for _, historyItem in ipairs(historyItems) do
		local item = historyItem.item
		local phrase = string.gsub(item.phrase, "\n", "\\n")

		if #phrase > 50 then
			phrase = phrase:utf8sub(1, 50) .. "..."
		end

		local translation = string.gsub(item.translation, "\n", "\\n")

		if string.utf8len(translation) > 50 then
			translation = translation:utf8sub(1, 50) .. "..."
		end

		local tb = {}

		if item.timestamp > 0 then
			table.insert(tb, {
				timestamp = item.timestamp or 0,
				text = translation,
				translator = item.translator or ""
			})
		end

		if item.fixed then
			table.insert(tb, {
				fixed = true,
				timestamp = item.fixed.timestamp,
				text = item.fixed.phrase,
				translator = item.fixed.translator
			})
		end

		for _, value in ipairs(tb) do
			local row = rows[index]
			local time = os.date("%Y/%m/%d %H:%M:%S", value.timestamp)
			local translationCol

			if not row then
				row = e_historyTable:addRow({
					{
						text = time,
						sortvalue = value.timestamp
					},
					{
						text = value.translator
					},
					{
						text = phrase
					},
					{
						text = value.text
					}
				})
				translationCol = row:child("col4")
			else
				local timeCol = row:child("col1")
				local translatorCol = row:child("col2")
				local phraseCol = row:child("col3")

				translationCol = row:child("col4")

				timeCol:setText(time)

				timeCol.sortvalue = value.timestamp

				translatorCol:setText(value.translator)
				phraseCol:setText(phrase)
				translationCol:setText(value.text)
			end

			if value.fixed then
				translationCol:setColor("lightRed")
			else
				translationCol:setColor("#ccc")
			end

			row.context = historyItem.context
			row.item = item

			row:setHeight(20)

			index = index + 1

			if index > 500 then
				break
			end
		end

		if index > 500 then
			break
		end
	end

	for i = index + 1, #rows do
		local row = rows[i]

		if row then
			row:setHeight(0)
		end
	end

	e_historyTable:sort()
	e_historyTable:show()
end

function formatSpellErrors(sentence, spellErrors)
	local parts = {}
	local lastStart = 1

	for i = 1, #spellErrors, 2 do
		table.insert(parts, string.sub(sentence, lastStart, spellErrors[i]))
		table.insert(parts, "<span style=\"color: red;\">")
		table.insert(parts, string.sub(sentence, spellErrors[i] + 1, spellErrors[i + 1] + 1))
		table.insert(parts, "</span>")

		lastStart = spellErrors[i + 1] + 2
	end

	if lastStart <= #sentence then
		table.insert(parts, string.sub(sentence, lastStart, -1))
	end

	return table.concat(parts)
end

function showPreview(editing)
	e_previewCopyButton:off()

	local phrase = e_phraseText:getText()
	local translation = e_translationText:getText()
	local fixed = p_currentItem and p_currentItem.fixed

	e_previewPanel:show()
	e_previewPanel:raise()
	e_guessesPanel:hide()
	e_glossaryPanel:hide()
	e_sourcePanel:hide()
	e_glossarySuggestionPanel:show()
	e_cancelReportButton:setVisible(fixed)
	fillGlossarySuggestions(phrase)

	local items = {}
	local context = p_contexts["> Items"]

	if context then
		for _, item in ipairs(context) do
			local type = item.source:match("/(.-):")

			if type == "name" then
				items[tonumber(item.line)] = item
			end
		end
	end

	if editing and p_currentItem.spellErrors then
		phrase = formatSpellErrors(phrase, p_currentItem.spellErrors)
	end

	local tse = p_currentItem.translationSpellErrors

	if tse then
		if string.find(tse.translation, translation, 1, true) == 1 then
			translation = formatSpellErrors(tse.translation, tse.positions)
		elseif string.find(translation, tse.translation, 1, true) == 1 then
			local ending = string.sub(translation, #tse.translation + 1, -1)

			translation = formatSpellErrors(tse.translation, tse.positions)
			translation = translation .. ending
		end
	end

	if not fixed then
		phrase = phrase:gsub("|itemName:%d+;?%d*|", function(content)
			local itemId = tonumber(content:match("%d+"))

			if itemId then
				local item = items[itemId]

				if item then
					return item.phrase
				end
			end

			return content
		end)
	end

	translation = translation:gsub("|itemName:%d+;?%d*|", function(content)
		local itemId = tonumber(content:match("%d+"))

		if itemId then
			local item = items[itemId]

			if item then
				if item.translation ~= "" then
					return item.translation
				else
					return item.phrase
				end
			end
		end

		return content
	end)

	if fixed and not editing then
		if not fixed.spellError then
			local diffTokens = string.diff(phrase, fixed.phrase)

			phrase = diffTokens:to_html()
		end

		translation = fixed.comment

		e_translationLabelPreview:setText(tr("Comment"))
		e_previewInfoButton:show()
		e_previewInfoButton:setTooltip(tr("Reported by %s at %s", fixed.translator, os.date("%Y/%m/%d %H:%M:%S", fixed.timestamp)))
	else
		e_previewInfoButton:hide()
		e_translationLabelPreview:setText(e_translationLabel:getText())
	end

	e_phraseTextHTML:setHTML(phrase)
	e_translationTextHTML:setHTML(translation)

	if fixed then
		e_phraseTextHTML.fixedPhrase = fixed.phrase:gsub("\n", "\\n"):gsub("\"", "\\\"")
	end
end

function ignorePhrase()
	if not p_currentItem then
		return
	end

	local phrase = e_phraseText:getText()

	UIMessageBox.displayYesNoBox("MessageBox", "xf071", tr("Are you sure you want to add it to ignored phrases?"), function()
		local langId = e_languageComboBox:getCurrentOption().data.id

		requestAddIgnoredPhrase(phrase, langId)
	end)
end

function _onCancelReport()
	local phrase = e_phraseText:getText()
	local fixed = p_currentItem and p_currentItem.fixed

	if fixed then
		UIMessageBox.displayYesNoBox("MessageBox", "xf071", tr("Are you sure you want to cancel this report?"), function()
			requestReportPhrase(phrase, "", "")
		end)
	end
end

function showGuesses()
	e_previewPanel:hide()
	e_guessesPanel:show()
	e_guessesPanel:raise()
	e_glossaryPanel:hide()
	e_sourcePanel:show()
	e_glossarySuggestionPanel:hide()
end

function matchBestGlossaryWord(i, word, words, glossaryWords)
	local lword = string.utf8lower(word)
	local foundWord, newWord

	for _, possibleWord in ipairs(glossaryWords) do
		local lpossibleWord = string.utf8lower(possibleWord)
		local count = 0

		string.gsub(possibleWord, "[^ ]+", function()
			count = count + 1
		end)

		if i + count - 1 <= #words then
			local checkWord = lword

			for j = 2, count do
				checkWord = checkWord .. " " .. string.utf8lower(words[i + j - 1])
			end

			local completeWord = word

			for j = 2, count do
				completeWord = completeWord .. " " .. words[i + j - 1]
			end

			if checkWord == lpossibleWord then
				foundWord = possibleWord
				newWord = completeWord
			end
		end
	end

	if foundWord then
		return p_glossary[foundWord], newWord
	end

	return nil, word
end

function matchGlossaryWords(text)
	text = text:gsub("[\"%.,;:!?%-()]", " ")

	local words = {}
	local i = 1

	for word in string.gmatch(text, "[^ ]+") do
		words[i] = word
		i = i + 1
	end

	local result

	i = 1

	while i <= #words do
		local word = words[i]
		local lword = string.utf8lower(word)
		local foundGlossary = p_glossary[word]

		if not foundGlossary then
			local glossaryWords = p_glossaryWords[lword]

			if glossaryWords then
				foundGlossary, word = matchBestGlossaryWord(i, word, words, glossaryWords)
			end
		end

		if foundGlossary then
			result = result or {}

			table.insert(result, {
				word = word,
				glossary = foundGlossary
			})
		end

		i = i + 1
	end

	return result
end

function fillGlossarySuggestions(text)
	e_glossarySuggestionTable:clearData()

	local data = matchGlossaryWords(text)

	if not data then
		return
	end

	e_glossarySuggestionTable:setLayoutUpdatesEnabled(false)

	local terms = {}

	for _, v in ipairs(data) do
		local glossary = v.glossary
		local term = glossary.term
		local word = v.word

		if not glossary.validate then
			term = string.utf8lower(term)
			word = string.utf8lower(word)
		end

		local html

		if term ~= word then
			local highlighted = ""

			for k = 1, string.utf8len(term) do
				local cTerm = string.utf8sub(glossary.term, k, k)
				local cWord = string.utf8sub(v.word, k, k)

				if cWord ~= "" and cTerm ~= cWord and string.utf8lower(cTerm) == string.utf8lower(cWord) then
					highlighted = highlighted .. string.format("<span style=\"color: #ff7a5d;\">%s</span>", cTerm)
				else
					highlighted = highlighted .. cTerm
				end
			end

			html = highlighted
		elseif not terms[glossary.term] then
			html = string.format("<span style=\"color: #ddd;\">%s</span>", glossary.term)
		end

		terms[glossary.term] = true

		if html then
			local row = e_glossarySuggestionTable:addRow({
				{
					html = html
				},
				{
					html = glossary.translated
				}
			})

			row:on()
		end
	end

	e_glossarySuggestionTable:setLayoutUpdatesEnabled(true)
	resizeTableRows(e_glossarySuggestionTable)
end

function _onGoogleTranslate()
	if not p_currentItem then
		lError("No context item selected")

		return
	end

	local phrase = p_currentItem.phrase
	local phraseEncoded = string.urlencode(phrase)
	local url = "https://translate.google.com.br/?sl=en&tl=%s&op=translate&text=%s"
	local locale = e_languageComboBox:getCurrentOption().data.name
	local localeData = string.split(locale, "-")
	local language = localeData[1] and localeData[1] or "en"

	g_platform.openUrl(string.format(url, language, phraseEncoded))
end

function _onChatGPTTranslate()
	if not p_currentItem then
		lError("No context item selected")

		return
	end

	local phrase = p_currentItem.phrase
	local url = "https://chatgpt.com/?q=%s"
	local language = e_languageComboBox:getCurrentOption().data.name
	local param = string.format("Translate \"%s\" to %s.", phrase, language)

	if string.find(phrase, "|") then
		param = param .. " Do not translate words between |"
	end

	local paramEncoded = string.urlencode(param)

	g_platform.openUrl(string.format(url, paramEncoded))
end

function _onSynonym()
	local text = e_translationText:getSelection()

	if text == "" then
		UIMessageBox.displayOkBox("MessageBox", "xf071", tr("You must select a term to get the synonyms."))

		return
	end

	local term = text:gsub("[\"%.,;:!?%-]", "")

	if term == "" then
		UIMessageBox.displayOkBox("MessageBox", "xf071", tr("You must select a term to get the synonyms."))

		return
	end

	local termEncoded = string.urlencode(term)
	local language = e_languageComboBox:getCurrentOption().data.name

	if language == "pt-BR" then
		local url = "https://www.sinonimos.com.br/%s/"

		g_platform.openUrl(string.format(url, termEncoded))
	else
		UIMessageBox.displayOkBox("MessageBox", "xf071", tr("Only implemented for pt-BR."))
	end
end

function _onTranslation(self, text, userEdit)
	local phrase = e_phraseText:getText()
	local translation = e_translationText:getText()

	if not userEdit then
		if phrase:find("<%s*/?%s*[%w]+.-%s*/?>") or translation:find("<%s*/?%s*[%w]+.-%s*/?>") then
			e_showPreviewButton:show()
		else
			e_showPreviewButton:hide()
			e_previewPanel:hide()
			showGuesses()
		end

		return
	end

	showPreview(text ~= "")
	e_guarder:rescheduleEvent("spell-check", function()
		if p_currentItem then
			local lang = e_languageComboBox:getCurrentOption().data

			if lang.spellCheck then
				requestSpellCheck(phrase, translation, lang.id)
			end
		end
	end, 250)
end

function _onSelectTextMouseDown(widget, mousePos, mouseButton)
	local text = widget:getSelection()

	if #text > 0 and mouseButton == MouseButton.Right then
		showInteractPopupMenu(e_translationWindow, mousePos, nil, text, widget == e_phraseText)

		return true
	end
end

function _onCompleteTag()
	if not e_translationText:isFocused() then
		return
	end

	local phrase = e_phraseText:getText()
	local translation = e_translationText:getText()
	local p, missing = matchPatterns(phrase, translation)

	if not p then
		e_translationText:addText(missing[1].pattern)
	end
end

function _onCopySourceText()
	if not e_translationText:isFocused() or #e_translationText:getText() > 0 then
		return
	end

	local phrase = e_phraseText:getText()

	e_translationText:setText(phrase)
end

function _onDeletePhrase()
	local rows = e_phrasesTable:getRows()
	local deleted = false
	local currentContextRow = e_contextTable:getSelectedRow()
	local translatedItems = 0
	local context = p_contexts[p_currentContext.id]
	local fixed = false

	for i, item in ipairs(context) do
		if not fixed and item.fixed then
			fixed = true
		end

		if not deleted and i == p_currentContext.itemId and item.phrase == p_currentItem.phrase then
			e_phrasesTable:removeRow(rows[i], true)
			table.remove(context, i)

			deleted = true

			requestRemovePhrase(item.phrase)

			if p_ignoredPhrases[item.phrase] then
				local langId = e_languageComboBox:getCurrentOption().data.id

				requestRemoveIgnoredPhrase(item.phrase, langId)
			end
		elseif #item.translation > 0 and not item.fixed then
			translatedItems = translatedItems + 1
		end
	end

	if not deleted then
		return
	end

	currentContextRow:child("col3"):setText(string.format("%d/%d", translatedItems, #context))
	onTickChange(currentContextRow, translatedItems == #context, fixed)

	rows = e_phrasesTable:getRows()

	local row = rows[p_currentContext.itemId]

	if row then
		row:focus()
	else
		for i = 1, p_currentContext.itemId - 1 do
			row = rows[i]

			if row then
				row:focus()
			end
		end
	end
end

function _onOpenSource()
	if not p_currentItem then
		lError("No context item selected")

		return
	end

	local file = p_currentItem.source

	if not file or file == "" then
		return
	end

	local line = p_currentItem.lineText
	local args, process

	if line then
		local textEditor = g_settings.get("text-editor-path")
		local sourcePath = g_settings.get("lua-source-path")

		if not textEditor or not sourcePath then
			_onOptions()

			return
		end

		process = textEditor
		line = string.gsub(line, "\\\"", "\"")
		line = string.gsub(line, "\\'", "'")

		local column = line:find(p_currentItem.phrase, 1, true)
		local path = sourcePath .. "/" .. file

		if column then
			path = path .. ":" .. column
		end

		args = {
			"-g",
			path
		}
	else
		local objectEditor = g_settings.get("object-editor-path")

		if not objectEditor or p_currentContext.id ~= "> Items" then
			_onOptions()

			return
		end

		process = objectEditor

		local id = tonumber(p_currentItem.line)
		local options = {
			glaclient = "gla",
			rpgclient = "drakantos"
		}

		args = {
			string.format("-game=%s", options[g_app.getCompactName()]),
			"-c=0",
			string.format("-id=%d", id)
		}
	end

	local fixed = p_currentItem.fixed

	if fixed then
		g_window.setClipboardText(fixed.phrase)
	end

	if not g_platform.spawnProcess(process, args) then
		UIMessageBox.displayOkBox("MessageBox", "xf071", tr("Failed to spawn: %s.", process))
	end
end

function _onReportSpelling()
	local phrase = e_phraseText:getText()
	local inputBox = e_styler:createRootWidget("TranslationInputBox")

	inputBox:setWidth(e_phraseText:getWidth())
	inputBox:setText(tr("Report Spelling"))
	inputBox:setParent(e_translationWindow)
	inputBox:setCallbacks(function(newPhrase, comment)
		if newPhrase ~= phrase or #comment > 0 then
			requestReportPhrase(phrase, newPhrase, comment)
		else
			requestReportPhrase(phrase, "", "")
		end
	end)

	local textEdit = inputBox:addTextEdit(tr("You are reporting that the Source Text is wrong. Please type the correction of this text:"), phrase)

	textEdit:setHeight(e_phraseText:getHeight())
	inputBox:addLineEdit(tr("Comment") .. " (" .. tr("optional") .. ")")
	inputBox:display(tr("Confirm"), tr("Cancel"))
end

function focusNextFixedPhrase()
	if not p_currentContext then
		return
	end

	local currentPhrase = e_phrasesTable:getSelectedRow()
	local nextId = 0
	local context = p_contexts[p_currentContext.id] or {}
	local contextIndex = p_currentContext.index

	if not currentPhrase then
		for i, item in ipairs(context) do
			if item.fixed then
				nextId = i

				break
			end
		end
	else
		local currentId = currentPhrase:getId():gsub("row", "")

		currentId = tonumber(currentId)

		local fixedItem = 0

		for i = currentId + 1, #context do
			local item = context[i]

			if item.fixed then
				fixedItem = i

				break
			end
		end

		if fixedItem == 0 then
			local rows = e_contextTable:getRows()
			local nextContextIndex

			for i = contextIndex + 1, #rows do
				local row = rows[i]

				context = p_contexts[row:getId()]

				for y, item in ipairs(context) do
					if item.fixed then
						fixedItem = y
						nextContextIndex = i

						break
					end
				end

				if nextContextIndex then
					break
				end
			end

			if not nextContextIndex then
				for i = 1, contextIndex - 1 do
					local row = rows[i]

					context = p_contexts[row:getId()]

					for y, item in ipairs(context) do
						if item.fixed then
							fixedItem = y
							nextContextIndex = i

							break
						end
					end

					if nextContextIndex then
						break
					end
				end
			end

			if not nextContextIndex then
				return
			end

			local row = rows[nextContextIndex]

			if row then
				row:focus()
				e_guarder:addEvent(function()
					e_contextTableContainer:ensureChildVisible(row)
				end)
			end
		end

		nextId = fixedItem
	end

	if nextId == 0 then
		return
	end

	local nextRow = e_phrasesTable:getRowById("row" .. nextId)

	if not nextRow then
		return
	end

	nextRow:focus()
	e_guarder:addEvent(function()
		e_phrasesTableContainer:ensureChildVisible(nextRow)
		showPreview()
		e_sourcePanel:show()
		e_glossarySuggestionPanel:hide()
	end)
end

function focusPreviousFixedPhrase()
	if not p_currentContext then
		return
	end

	local currentPhrase = e_phrasesTable:getSelectedRow()
	local nextId = 0
	local context = p_contexts[p_currentContext.id] or {}
	local contextIndex = p_currentContext.index

	if not currentPhrase then
		for i = #context, 1, -1 do
			local item = context[i]

			if item.fixed then
				nextId = i

				break
			end
		end
	else
		local currentId = currentPhrase:getId():gsub("row", "")

		currentId = tonumber(currentId)

		local fixedItem = 0

		for i = currentId - 1, 1, -1 do
			local item = context[i]

			if item.fixed then
				fixedItem = i

				break
			end
		end

		if fixedItem == 0 then
			local rows = e_contextTable:getRows()
			local nextContextIndex

			for i = contextIndex - 1, 1, -1 do
				local row = rows[i]

				context = p_contexts[row:getId()]

				for y = #context, 1, -1 do
					local item = context[y]

					if item.fixed then
						fixedItem = y
						nextContextIndex = i

						break
					end
				end

				if nextContextIndex then
					break
				end
			end

			if not nextContextIndex then
				for i = #rows, 1, -1 do
					local row = rows[i]

					context = p_contexts[row:getId()]

					for y = #context, 1, -1 do
						local item = context[y]

						if item.fixed then
							fixedItem = y
							nextContextIndex = i

							break
						end
					end

					if nextContextIndex then
						break
					end
				end
			end

			if not nextContextIndex then
				return
			end

			local row = rows[nextContextIndex]

			if row then
				row:focus()
				e_guarder:addEvent(function()
					e_contextTableContainer:ensureChildVisible(row)
				end)
			end
		end

		nextId = fixedItem
	end

	if nextId == 0 then
		return
	end

	local nextRow = e_phrasesTable:getRowById("row" .. nextId)

	if not nextRow then
		return
	end

	nextRow:focus()
	e_guarder:addEvent(function()
		e_phrasesTableContainer:ensureChildVisible(nextRow)
		showPreview()
		e_sourcePanel:show()
		e_glossarySuggestionPanel:hide()
	end)
end

function goToPreviousSelectedItem()
	if not p_lastSelectedItem then
		return
	end

	local previousIndex = p_lastSelectedItem - 1
	local previousItem = p_selectedItems[previousIndex]

	if not previousItem then
		return
	end

	p_lastSelectedItem = previousIndex

	local contextRow = e_contextTable:getRowById(previousItem.context)

	if contextRow then
		e_guarder:addEvent(function()
			p_ignoreSelectItem = true

			contextRow:focus()
			e_contextTableContainer:ensureChildVisible(contextRow)
			e_guarder:addEvent(function()
				local rows = e_phrasesTable:getRows()
				local row = rows[previousItem.itemId]

				if row then
					row:focus()
					e_phrasesTableContainer:ensureChildVisible(row)
				end

				p_ignoreSelectItem = nil
			end)
		end)
	end
end

function goToNextSelectedItem()
	if not p_lastSelectedItem then
		return
	end

	local nextIndex = p_lastSelectedItem + 1
	local nextItem = p_selectedItems[nextIndex]

	if not nextItem then
		return
	end

	p_lastSelectedItem = nextIndex

	local contextRow = e_contextTable:getRowById(nextItem.context)

	if contextRow then
		e_guarder:addEvent(function()
			p_ignoreSelectItem = true

			contextRow:focus()
			e_contextTableContainer:ensureChildVisible(contextRow)
			e_guarder:addEvent(function()
				local rows = e_phrasesTable:getRows()
				local row = rows[nextItem.itemId]

				if row then
					row:focus()
					e_phrasesTableContainer:ensureChildVisible(row)
				end

				p_ignoreSelectItem = nil
			end)
		end)
	end
end

function findReferences(references, term, caseSensitive, wholeWord)
	term = caseSensitive and term or term:utf8lower()

	local foundReferences = {}

	for context, items in pairs(p_contexts) do
		for index, data in ipairs(items) do
			local find
			local phrase = caseSensitive and data.phrase or data.phrase:utf8lower()

			if wholeWord then
				find = phrase:matchWholeWord(term)
			end

			if not foundReferences[phrase] and find and data.translation ~= "" then
				table.insert(references, {
					phrase = data.phrase,
					translation = data.translation,
					context = context,
					index = index,
					exact = (caseSensitive and 1 or 0) + (wholeWord and 1 or 0)
				})

				foundReferences[data.phrase] = true
			end
		end
	end
end

function resizeTableRows(container)
	local headerColumns = container.headerColumns

	e_guarder:addEvent(function()
		for _, row in ipairs(container:getRows()) do
			if row:isOn() then
				local height = 0

				for colId, col in ipairs(row:getChildren()) do
					local headerColumn = headerColumns[colId]

					if headerColumn then
						local width = headerColumn:getWidth()
						local text = col:getText()

						if text ~= "" then
							col:setText("")
							col:setWidth(width)
							col:setText(text)
						end

						local resetText = false

						if col.getHTML then
							local html = col:getHTML()

							if html ~= "" then
								col:setHTML("")
								col:setWidth(width)
								col:setHTML(html)

								if text == "" then
									col:setText(html)

									resetText = true
								end
							end
						end

						height = math.max(height, col:getHeight())

						if resetText then
							col:setText("")
						end
					end
				end

				row:setHeight(height)
			end
		end
	end)
end

function toggleGlossary()
	local text = e_phraseText:getSelection()

	if text == "" then
		text = e_translationText:getSelection()
	end

	if text == "" and e_glossaryPanel:isExplicitlyVisible() then
		e_glossaryPanel:hide()
		e_previewPanel:hide()
		e_guessesPanel:show()
	else
		e_guessesPanel:hide()
		e_previewPanel:hide()
		e_glossaryPanel:show()
	end

	local data = matchGlossaryWords(text)

	if not data or #data == 0 then
		return
	end

	local glossary = data[1].glossary
	local term = glossary.term

	e_glossaryTerm:setText(string.format(tr("Term") .. ": %s%s", term, glossary and " / " .. glossary.translated or ""))

	local max = 15
	local references = {}

	findReferences(references, term, true, true)

	if max > #references then
		findReferences(references, term, false, true)
	end

	if max > #references then
		findReferences(references, term, false, false)
	end

	table.sort(references, function(a, b)
		if a.exact == b.exact then
			return #a.phrase < #b.phrase
		else
			return a.exact < b.exact
		end
	end)
	e_referencesTable:clearData()
	e_referencesTable:setLayoutUpdatesEnabled(false)

	for i, reference in ipairs(references) do
		if max < i then
			break
		end

		local row = e_referencesTable:addRow({
			{
				text = reference.phrase
			},
			{
				text = reference.translation
			}
		})

		row:on()
	end

	e_referencesTable:setLayoutUpdatesEnabled(true)
	resizeTableRows(e_referencesTable)

	if glossary then
		e_glossaryText:setText(glossary.meaning)
	else
		e_glossaryText:setText("")
	end
end

function selectNearPhrase(index)
	local rows = e_guessesTable:getRows()

	if index > #rows then
		return
	end

	local row = rows[index]

	row:focus()

	local translationColumn = row:child("col2")

	e_translationText:setText(translationColumn.data)
end

function goToNearPhrase(index)
	local rows = e_guessesTable:getRows()

	if index > #rows then
		return
	end

	local row = rows[index]

	if not row.context then
		return
	end

	row:focus()

	local phrase = row.phrase
	local contextRow = e_contextTable:getRowById(row.context)

	if contextRow then
		e_guarder:addEvent(function()
			contextRow:focus()
			e_contextTableContainer:ensureChildVisible(contextRow)
			e_guarder:addEvent(function()
				local rows = e_phrasesTable:getRows()

				for _, row in ipairs(rows) do
					if row.item.phrase == phrase then
						row:focus()
						e_phrasesTableContainer:ensureChildVisible(row)

						break
					end
				end
			end)
		end)
	end
end

function _onEditGlossary()
	local term = e_glossaryTerm:getText():gsub(tr("Term") .. ": ", "")

	p_currentTerm = term:match("^(.-)%s*/")

	toggleFullGlossary()
end

function _onTranslationError(msg, data)
	e_errorLabel:setText(msg)
	e_errorIcon:change()

	if p_currentItem and #p_currentItem.translation > 0 then
		e_ignorePhraseButton:change()
	end

	e_translationLabel:change()
	e_ignoredPhraseIconButton:hide()

	if data.positions then
		e_phraseText:setColor(ErrorColor[data.severity])
	else
		e_translationText:setColor(ErrorColor[data.severity])
	end

	e_errorIcon:setIconColor(ErrorColor[data.severity])
	e_translatorInfoButton:hide()
	e_synonymButton:hide()
end

function clearTranslationError()
	e_errorLabel:setText("")
	e_errorIcon:unchange()
	e_ignorePhraseButton:unchange()

	if p_currentItem and p_ignoredPhrases[p_currentItem.phrase] then
		e_ignoredPhraseIconButton:show()
	else
		e_ignoredPhraseIconButton:hide()
	end

	e_translationLabel:unchange()
	e_translationText:setColor("#aaaaaa")
	e_phraseText:setColor("#aaaaaa")
	e_synonymButton:show()
end

function updateTranslate(stay)
	if not p_currentItem then
		return
	end

	local phrase = e_phraseText:getText()
	local translation = e_translationText:getText()
	local severity

	local function translationError(msg, data)
		_onTranslationError(msg, data)

		severity = data.severity
	end

	if #translation > 0 and not validateTranslation(phrase, translation, translationError) then
		return
	end

	if severity and not p_needConfirm then
		p_needConfirm = true
	else
		p_needConfirm = false

		requestTranslate(phrase, translation, e_languageComboBox:getCurrentOption().data.id)

		if p_ignoredPhrases[phrase] == p_currentItem.translation and p_currentItem.translation ~= translation then
			local langId = e_languageComboBox:getCurrentOption().data.id

			requestRemoveIgnoredPhrase(phrase, langId)
		end

		p_currentItem.translation = translation

		_onTranslateChange(nil, translation)

		if not stay then
			focusNextUntranslatedPhrase()
		end
	end
end

function focusNextUntranslatedPhrase()
	if not p_currentContext then
		return
	end

	local currentPhrase = e_phrasesTable:getSelectedRow()
	local nextId = 0
	local context = p_contexts[p_currentContext.id]
	local contextIndex = p_currentContext.index

	if not currentPhrase then
		for i, item in ipairs(context) do
			if #item.translation == 0 then
				nextId = i

				break
			end
		end
	else
		local currentId = currentPhrase:getId():gsub("row", "")

		currentId = tonumber(currentId)

		local untranslatedItem = 0

		if p_currentContext.id ~= "" then
			for i = currentId + 1, #context do
				local item = context[i]

				if #item.translation == 0 and currentPhrase.item.phrase ~= item.phrase then
					untranslatedItem = i

					break
				end
			end
		end

		if untranslatedItem == 0 then
			local rows = e_contextTable:getRows()
			local nextContextIndex

			for i = contextIndex + 1, #rows do
				local row = rows[i]

				if row:getId() ~= "" then
					context = p_contexts[row:getId()]

					for y, item in ipairs(context) do
						if #item.translation == 0 and currentPhrase.item.phrase ~= item.phrase then
							untranslatedItem = y
							nextContextIndex = i

							break
						end
					end
				end

				if nextContextIndex then
					break
				end
			end

			if not nextContextIndex then
				for i = 1, contextIndex - 1 do
					local row = rows[i]

					if row:getId() ~= "" then
						context = p_contexts[row:getId()]

						for y, item in ipairs(context) do
							if #item.translation == 0 and currentPhrase.item.phrase ~= item.phrase then
								untranslatedItem = y
								nextContextIndex = i

								break
							end
						end
					end

					if nextContextIndex then
						break
					end
				end
			end

			if not nextContextIndex then
				return
			end

			local row = rows[nextContextIndex]

			if row then
				row:focus()
				e_guarder:addEvent(function()
					e_contextTableContainer:ensureChildVisible(row)
				end)
			end
		end

		nextId = untranslatedItem
	end

	if nextId == 0 then
		return
	end

	local nextRow = e_phrasesTable:getRowById("row" .. nextId)

	if not nextRow then
		return
	end

	nextRow:focus()
	e_guarder:addEvent(function()
		e_phrasesTableContainer:ensureChildVisible(nextRow)
	end)
end

function focusPreviousUntranslatedPhrase()
	if not p_currentContext then
		return
	end

	local currentPhrase = e_phrasesTable:getSelectedRow()
	local nextId = 0
	local context = p_contexts[p_currentContext.id]
	local contextIndex = p_currentContext.index

	if not currentPhrase then
		for i = #context, 1, -1 do
			local item = context[i]

			if #item.translation == 0 then
				nextId = i

				break
			end
		end
	else
		local currentId = currentPhrase:getId():gsub("row", "")

		currentId = tonumber(currentId)

		local untranslatedItem = 0

		if p_currentContext.id ~= "" then
			for i = currentId - 1, 1, -1 do
				local item = context[i]

				if #item.translation == 0 and currentPhrase.item.phrase ~= item.phrase then
					untranslatedItem = i

					break
				end
			end
		end

		if untranslatedItem == 0 then
			local rows = e_contextTable:getRows()
			local nextContextIndex

			for i = contextIndex - 1, 1, -1 do
				local row = rows[i]

				if row:getId() ~= "" then
					context = p_contexts[row:getId()]

					for y = #context, 1, -1 do
						local item = context[y]

						if #item.translation == 0 and currentPhrase.item.phrase ~= item.phrase then
							untranslatedItem = y
							nextContextIndex = i

							break
						end
					end
				end

				if nextContextIndex then
					break
				end
			end

			if not nextContextIndex then
				for i = #rows, 1, -1 do
					local row = rows[i]

					if row:getId() ~= "" then
						context = p_contexts[row:getId()]

						for y = #context, 1, -1 do
							local item = context[y]

							if #item.translation == 0 and currentPhrase.item.phrase ~= item.phrase then
								untranslatedItem = y
								nextContextIndex = i

								break
							end
						end
					end

					if nextContextIndex then
						break
					end
				end
			end

			if not nextContextIndex then
				return
			end

			local row = rows[nextContextIndex]

			if row then
				row:focus()
				e_guarder:addEvent(function()
					e_contextTableContainer:ensureChildVisible(row)
				end)
			end
		end

		nextId = untranslatedItem
	end

	if nextId == 0 then
		return
	end

	local nextRow = e_phrasesTable:getRowById("row" .. nextId)

	if not nextRow then
		return
	end

	nextRow:focus()
	e_guarder:addEvent(function()
		e_phrasesTableContainer:ensureChildVisible(nextRow)
	end)
end

function focusNextPhrase()
	local currentRow = e_phrasesTable:getSelectedRow()
	local currentId = currentRow:getId():gsub("row", "")

	currentId = tonumber(currentId) + 1

	local rows = e_phrasesTable:getRows()

	if currentId > #rows then
		local contextRow = e_contextTable:getSelectedRow()

		if not contextRow then
			return
		end

		local contextRows = e_contextTable:getRows()
		local nextContext = contextRow:getIndex() + 1

		if nextContext > #contextRows then
			nextContext = 1
		end

		local nextContextRow = contextRows[nextContext]

		if nextContextRow then
			nextContextRow:focus()
			e_guarder:addEvent(function()
				e_contextTableContainer:ensureChildVisible(nextContextRow)
			end)
		end
	else
		local nextRow = rows[currentId]

		if nextRow then
			nextRow:focus()
			e_guarder:addEvent(function()
				e_phrasesTableContainer:ensureChildVisible(nextRow)
			end)
		end
	end
end

function focusPreviousPhrase()
	local currentRow = e_phrasesTable:getSelectedRow()
	local currentId = currentRow:getId():gsub("row", "")

	currentId = tonumber(currentId) - 1

	local rows = e_phrasesTable:getRows()

	if currentId == 0 then
		local contextRow = e_contextTable:getSelectedRow()

		if not contextRow then
			return
		end

		local contextRows = e_contextTable:getRows()
		local nextContext = contextRow:getIndex() - 1

		if nextContext == 0 then
			nextContext = #contextRows
		end

		local nextContextRow = contextRows[nextContext]

		if nextContextRow then
			nextContextRow:focus()
			e_guarder:addEvent(function()
				e_contextTableContainer:ensureChildVisible(nextContextRow)
			end)

			rows = e_phrasesTable:getRows()

			local nextRow = rows[#rows]

			if nextRow then
				nextRow:focus()
				e_guarder:addEvent(function()
					e_phrasesTableContainer:ensureChildVisible(nextRow)
				end)
			end
		end
	else
		local nextRow = rows[currentId]

		if nextRow then
			nextRow:focus()
			e_guarder:addEvent(function()
				e_phrasesTableContainer:ensureChildVisible(nextRow)
			end)
		end
	end
end

function updateContext(context)
	local translatedItems = 0
	local items = p_contexts[context]
	local fixed = false

	for index, item in ipairs(items) do
		if #item.translation > 0 and not item.fixed then
			translatedItems = translatedItems + 1
		end

		if not fixed and item.fixed then
			fixed = true
		end

		if p_currentContext and p_contexts[p_currentContext.id] == items then
			local row = e_phrasesTable:getRowById("row" .. index)

			if row and context ~= "" then
				local phrase = string.gsub(item.phrase, "\n", "\\n")

				if string.utf8len(phrase) > 60 then
					phrase = phrase:utf8sub(1, 60) .. "..."
				end

				row:child("col2"):setText(phrase)

				if fixed then
					e_fixedSpellingButton:show()
				else
					e_fixedSpellingButton:hide()
				end

				local itemFixed = type(item.fixed) == "table"

				onTickChange(row, #item.translation > 0, itemFixed)
			end

			if p_currentItem == item then
				if #e_translationText:getText() == 0 then
					e_translationText:setText(item.translation)
				end

				e_phraseText:setText(item.phrase)

				if item.phrase ~= "" and validateTranslation(item.phrase, "", _onTranslationError) then
					clearTranslationError()
				end
			end
		end
	end

	if context == "" then
		return
	end

	local row = e_contextTable:getRowById(context)

	if row then
		row:child("col3"):setText(string.format("%d/%d", translatedItems, #items))

		row:child("col3").sortvalue = translatedItems / #items

		onTickChange(row, translatedItems == #items, fixed)
	end
end

function reset()
	p_contexts = {}
	p_glossary = {}
	p_glossaryWords = {}
	p_filtered = {}
	p_errors = {}

	e_contextTable:clearData()
	e_sourceCode:setHTML("")
	e_sourceLabel:setText("Source")
	e_sourceCopyButton:hide()
	e_openSourceButton:setVisible(false)
	e_itemSource:setVisible(false)
	e_itemTypeLabel:setVisible(false)
	e_phrasesTable:clearData()
	e_phraseText:setText("")
	e_googleTranslateButton:hide()
	e_chatGPTTranslateButton:hide()
	e_reportSpellingButton:hide()
	e_synonymButton:hide()
	e_deletePhraseButton:hide()
	e_translationText:setText("")
	e_glossaryTerm:setText(tr("Term") .. ":")
	e_glossaryText:setText("")
	e_guessesTable:clearData()
	e_referencesTable:clearData()

	if e_glossaryTable then
		e_glossaryTable:clearData()
		e_glossaryTable:hide()
		e_glossaryWindowPanel:change()
		e_glossaryWindow:hide()
	end

	if e_findTable then
		e_findTable:clearData()
		e_findTable:hide()
		e_findWindowPanel:change()
		e_findWindow:hide()
	end

	if e_historyTable then
		e_historyTable:clearData()
		e_historyTable:hide()
		e_historyWindowPanel:change()
		e_historyWindow:hide()
	end

	if e_errorWindow then
		e_errorTable:clearData()
		e_errorWindow:hide()
	end

	if e_ignoredWordsTable then
		e_ignoredWordsTable:clearData()
	end

	if e_ignoredPhrasesTable then
		e_ignoredPhrasesTable:clearData()
	end

	if e_ignoredWindow then
		e_ignoredWindow:hide()
	end
end

function parseOpcode(params)
	local action = params.action

	if action == "open" then
		if modules.game_chat and type(modules.game_chat.disableChat) == "function" then
			modules.game_chat.disableChat()
		end

		p_isTranslator = params.isTranslator

		reset()

		local currentOption = e_languageComboBox:getCurrentOption()
		local currentLanguage = p_currentLanguage

		currentLanguage = currentLanguage or currentOption and currentOption.data.id

		local languageIndex = -1

		e_languageComboBox:clearOptions()
		table.sort(params.languages, function(a, b)
			return a.clientName < b.clientName
		end)
		e_languageComboBox:addOption("<" .. tr("select") .. ">", "")

		for i, v in ipairs(params.languages) do
			e_languageComboBox:addOption(v.clientName, {
				id = v.id,
				name = v.name,
				spellCheck = v.spellCheck
			})

			if currentLanguage and currentLanguage == v.id then
				languageIndex = i + 1
			end
		end

		if #params.languages > 0 then
			e_languageComboBox:enable()
		else
			e_languageComboBox:disable()
		end

		e_translationWindow:show()
		e_translationWindow:raise()
		e_translationWindow:focus()

		if languageIndex ~= e_languageComboBox:getCurrentIndex() then
			p_refreshing = true

			e_languageComboBox:setCurrentIndex(languageIndex)
		end

		if languageIndex <= 1 and p_refreshing then
			p_refreshing = nil

			e_translationWindow:enable()
		end
	elseif action == "translate" then
		local phrase = params.phrase
		local translated = params.translated
		local translator = params.playerName
		local timestamp = os.time()
		local contexts = {}

		for context, items in pairs(p_contexts) do
			for _, item in ipairs(items) do
				if item.phrase == phrase then
					item.translation = translated
					item.translator = translator
					item.timestamp = timestamp
					contexts[context] = true
				end
			end
		end

		for context in pairs(contexts) do
			updateContext(context)
		end

		updateHistory()
		updateFind()
	elseif action == "remove-phrase" then
		local phrase = params.phrase
		local contexts = {}

		for context, items in pairs(p_contexts) do
			for i, item in ipairs(items) do
				if item.phrase == phrase then
					p_contexts[context][i] = nil
					contexts[context] = true

					break
				end
			end
		end

		for context in pairs(contexts) do
			updateContext(context)
		end

		updateHistory()
		updateFind()
	elseif action == "refresh" then
		p_refreshing = true
		p_currentTranslation = e_translationText:getText()

		requestBeginTranslation()
	elseif action == "translations-begin" then
		p_translationsIndex = 0
		p_translationsCount = params.count

		if p_translationsCount > 0 then
			e_languageComboBox:disable()
		end

		reset()
	elseif action == "translations" then
		if p_translationsIndex < p_translationsCount then
			local count = #params.translations

			for _, v in ipairs(params.translations) do
				if v[6] == "" then
					v[6] = nil
				end

				if v[8] == 0 then
					v[8] = nil
				end

				if v[9] == 0 then
					v[9] = nil
				elseif v[9] then
					v[9] = {
						translation = v[2],
						positions = v[9]
					}
				end

				for _, content in ipairs(v[3]) do
					local split = content:splitTrimmed(":")
					local context
					local line = 0

					if #split == 2 then
						context = split[1]
						line = tonumber(split[2])

						if context:find("items/") == 1 then
							context = "> Items"
						end
					else
						context = content
					end

					if not p_contexts[context] then
						p_contexts[context] = {}
					end

					if v[8] and not v[6] then
						-- block empty
					end

					table.insert(p_contexts[context], {
						source = content,
						line = line,
						phrase = v[1],
						translation = v[2],
						info = v[3],
						translator = v[4],
						timestamp = v[5],
						fixed = v[6],
						suggestion = v[7],
						spellErrors = v[8],
						translationSpellErrors = v[9]
					})
				end
			end

			p_translationsIndex = p_translationsIndex + count

			if p_translationsIndex >= p_translationsCount then
				e_languageComboBox:enable()

				local names = {}

				p_loadingTranslations = true

				e_contextTable:setLayoutUpdatesEnabled(false)

				for context, items in pairs(p_contexts) do
					local name

					if context == "> Items" then
						name = context
					elseif context == "" then
						name = "> Excluded"
					else
						local tb = context:splitTrimmed("/")

						if #tb >= 1 then
							if tb[1] == "core" then
								tb[1] = "c"
							elseif tb[1] == "game" then
								tb[1] = "g"
							elseif tb[1] == "instances" then
								tb[1] = "i"
							elseif tb[1] == "translations" then
								tb[1] = "t"
							elseif tb[1] == "assets" then
								tb[1] = "a"
							end
						end

						if #tb == 1 then
							name = tb[1]
						else
							name = string.format("%s/%s", tb[1], tb[#tb])
						end

						name = name:gsub(".lua", "")

						if names[name] then
							if #tb >= 3 then
								name = string.format("%s/%s/%s", tb[1], tb[#tb - 1], tb[#tb])
								name = name:gsub(".lua", "")
							end
						else
							names[name] = true
						end
					end

					local translatedItems = 0
					local wordCount = 0
					local uniqueWordCount = 0
					local sentences = {}
					local fixed = false

					if context == "" then
						translatedItems = #items
					else
						for _, item in ipairs(items) do
							if item.translation and #item.translation > 0 and not item.fixed then
								translatedItems = translatedItems + 1
							end

							if not fixed and item.fixed then
								fixed = true
							end

							if not sentences[item.phrase] then
								local count = 0

								for _ in item.phrase:gmatch("%S+") do
									count = count + 1
								end

								sentences[item.phrase] = count
								uniqueWordCount = uniqueWordCount + count
							end

							wordCount = wordCount + sentences[item.phrase]
							item.contextName = name
						end
					end

					table.sort(items, function(a, b)
						return a.line < b.line
					end)

					local row = e_contextTable:addRow({
						{
							icon = "@FontAwesome-rounded-12sp-xf00c"
						},
						{
							text = name,
							sortvalue = context
						},
						{
							text = string.format("%d/%d", translatedItems, #items),
							sortvalue = translatedItems / #items
						}
					})

					row:setId(context)

					if wordCount > 0 then
						for _, col in ipairs(row:getChildren()) do
							col:setPhantom(true)
						end

						row:setTooltip(string.format(ContextTooltip, wordCount, uniqueWordCount))
						row:setTooltipDelay(3000)
					end

					onTickChange(row, translatedItems == #items, fixed)
				end

				p_loadingTranslations = nil

				e_contextTable:setLayoutUpdatesEnabled(true)
				onFillContext()
			end
		end
	elseif action == "code" then
		local code = params.code
		local curLine = params.minLine
		local maxLine = params.maxLine
		local codeLine = params.line
		local info = params.info
		local html = "<body style=\"margin:0\"><table width=\"100%\" style=\"border-spacing:0; font-size:0.7em;\">"
		local lines = string.split(code, "\n", true)
		local itemLine

		for i, line in ipairs(lines) do
			line = string.escape_html(line)

			local bg = ""

			if curLine == codeLine then
				bg = "background-color: #4a4a4a;"
				itemLine = i
			end

			html = html .. string.format("<tr>\n        <td style=\"border-width:0; padding: 2px; color:#777777; vertical-align: top; %s\">%d</td>\n        <td style=\"border-width:0; %s\"><pre style=\"display: inline;\">%s</pre></td>\n      </tr>", bg, curLine, bg, line)

			if curLine == maxLine then
				break
			end

			curLine = curLine + 1
		end

		html = html .. "</table></body>"

		if p_currentItem then
			p_currentItem.lineText = lines[itemLine]
		end

		e_sourceCode:setHTML(html)
		e_sourceCode:setVisible(true)
		e_sourceCopyButton:show()
		e_sourceCopyButton:off()
		e_itemSource:setVisible(false)
		e_itemTypeLabel:setVisible(false)
		e_npcName:hide()
		e_npcWidget:hide()

		if not info then
			return
		end

		local npc = info.npc

		if not npc then
			return
		end

		local thing = g_things.getThingType(npc.lookType, 1)

		if thing then
			thing:setSpriteKey(npc.key)
			e_npcName:show()
			e_npcName:setText(npc.name)
			e_npcWidget:child("creature"):setOutfit({
				type = npc.lookType
			})
			e_npcWidget:show()
		end
	elseif action == "item-key" then
		local itemId = params.itemId

		e_itemSource:setVisible(true)
		g_things.getThingType(itemId, 0):setSpriteKey(params.key)
		e_itemSource:setItemId(itemId)
		e_sourceLabel:setText(tr("Source"))
		e_sourceCopyButton:hide()
		e_sourceCode:setVisible(false)
		e_itemTypeLabel:setVisible(true)
	elseif action == "spell-check" then
		if p_currentItem and p_currentItem.phrase == params.phrase then
			if params.positions then
				p_currentItem.translationSpellErrors = {
					translation = params.translated,
					positions = params.positions
				}
			else
				p_currentItem.translationSpellErrors = nil
			end

			showPreview(true)
		end
	elseif action == "glossary-begin" then
		p_glossaryIndex = 0
		p_glossaryCount = params.count
		p_glossary = {}
		p_glossaryWords = {}
	elseif action == "glossary" then
		if p_glossaryIndex < p_glossaryCount then
			local count = #params.glossary

			for _, glossary in ipairs(params.glossary) do
				local term = glossary[2]

				if not p_glossary[term] then
					p_glossary[term] = {}
				end

				for w in string.gmatch(term, "[^ ]+") do
					if not p_glossaryWords[string.utf8lower(w)] then
						p_glossaryWords[string.utf8lower(w)] = {
							term
						}
					else
						table.insert(p_glossaryWords[string.utf8lower(w)], term)
					end
				end

				p_glossary[term] = {
					id = glossary[1],
					term = term,
					meaning = glossary[3],
					translated = glossary[4],
					validate = glossary[5]
				}
			end

			p_glossaryIndex = p_glossaryIndex + count

			updateGlossary()
		end
	elseif action == "add-glossary-entry" then
		local term = params.term

		if not p_glossary[term] then
			p_glossary[term] = {}
		end

		local glossary = p_glossary[term]

		glossary.id = params.id
		glossary.term = term
		glossary.meaning = params.meaning
		glossary.validate = params.validate

		updateGlossary(term)
	elseif action == "remove-glossary-entry" then
		local id = params.id

		for term, glossary in pairs(p_glossary) do
			if id == glossary.id then
				p_glossary[term] = nil

				updateGlossary(term)

				break
			end
		end
	elseif action == "update-glossary-entry" then
		local term = params.term

		if not p_glossary[term] then
			p_glossary[term] = {}
		end

		local glossary = p_glossary[term]

		glossary.id = params.id
		glossary.term = term
		glossary.meaning = params.meaning
		glossary.validate = params.validate

		updateGlossary(term)
	elseif action == "set-glossary-translation" then
		local id = params.id
		local translated = params.translated

		for term, glossary in pairs(p_glossary) do
			if id == glossary.id then
				glossary.translated = translated

				updateGlossary(term)

				break
			end
		end
	elseif action == "rules" then
		toggleRuleWindow()
		e_rules:setText(params.rules)
	elseif action == "report-phrase" then
		local phrase = params.phrase
		local phraseFixed = params.phraseFixed
		local translator = params.playerName
		local comment = params.comment
		local timestamp = os.time()
		local contexts = {}

		for context, items in pairs(p_contexts) do
			for _, item in ipairs(items) do
				if item.phrase == phrase then
					if phraseFixed ~= "" then
						item.fixed = {
							phrase = phraseFixed,
							translator = translator,
							timestamp = timestamp,
							comment = comment
						}
					else
						item.fixed = nil
					end

					contexts[context] = true
				end
			end
		end

		for context in pairs(contexts) do
			updateContext(context)
		end

		updateHistory()
		updateFind()
	elseif action == "ignored-begin" then
		p_ignoredWordsIndex = 0
		p_ignoredWordsCount = params.count
		p_ignoredWords = {}
	elseif action == "ignored" then
		if p_ignoredWordsIndex < p_ignoredWordsCount then
			for _, ignored in ipairs(params.ignored) do
				p_ignoredWords[ignored] = true
			end

			p_ignoredWordsIndex = p_ignoredWordsIndex + #params.ignored

			if p_ignoredWordsIndex >= p_ignoredWordsCount then
				updateIgnoredWords()
			end
		end
	elseif action == "add-ignored-word" then
		local word = params.word

		p_ignoredWords[word] = true

		updateIgnoredWords(word)
	elseif action == "remove-ignored-word" then
		local word = params.word

		p_ignoredWords[word] = nil

		updateIgnoredWords(word)
	elseif action == "ignored-phrases-begin" then
		p_ignoredPhrasesIndex = 0
		p_ignoredPhrasesCount = params.count
		p_ignoredPhrases = {}
	elseif action == "ignored-phrases" then
		if p_ignoredPhrasesIndex < p_ignoredPhrasesCount then
			for _, ignored in ipairs(params.ignoredPhrases) do
				p_ignoredPhrases[ignored[1]] = ignored[2]
			end

			p_ignoredPhrasesIndex = p_ignoredPhrasesIndex + #params.ignoredPhrases

			if p_ignoredPhrasesIndex >= p_ignoredPhrasesCount then
				updateIgnoredPhrases()
			end
		end
	elseif action == "add-ignored-phrase" then
		local phrase = params.phrase

		p_ignoredPhrases[phrase] = params.translated

		for context, items in pairs(p_contexts) do
			for _, item in ipairs(items) do
				if item.phrase == phrase then
					updateContext(context)

					break
				end
			end
		end

		updateIgnoredPhrases(phrase)
	elseif action == "remove-ignored-phrase" then
		local phrase = params.phrase

		p_ignoredPhrases[phrase] = nil

		for context, items in pairs(p_contexts) do
			for _, item in ipairs(items) do
				if item.phrase == phrase then
					updateContext(context)

					break
				end
			end
		end

		updateIgnoredPhrases(phrase)
	end
end

function onFillContext()
	if e_findWindowPanel then
		e_findWindowPanel:unchange()
		updateFind()
	end

	if e_historyWindowPanel then
		e_historyWindowPanel:unchange()
	end

	if not p_refreshing then
		return
	end

	p_refreshing = nil

	e_translationWindow:enable()

	if not p_currentContext then
		return
	end

	local context = p_currentContext.id
	local row = e_contextTable:getRowById(context)
	local itemId = p_currentContext.itemId

	if row then
		e_guarder:addEvent(function()
			row:focus()
			e_contextTableContainer:ensureChildVisible(row)
			e_guarder:addEvent(function()
				local rows = e_phrasesTable:getRows()

				row = rows[itemId]

				if row then
					row:focus()
					e_phrasesTableContainer:ensureChildVisible(row)

					if p_currentTranslation then
						e_translationText:setText(p_currentTranslation)
					end
				else
					rows[1]:focus()
				end
			end)
		end)
	end
end

function calculateNearPhrases(phrase)
	local len = string.utf8len(phrase)
	local distances = {}
	local testedPhrases = {}
	local matrix = {}

	for context, items in pairs(p_contexts) do
		for _, data in ipairs(items) do
			local p = data.phrase

			if not testedPhrases[p] and (#data.translation > 0 or #data.suggestion > 0) then
				local len2 = string.utf8len(p)
				local suggestion = data.translation
				local nearLanguage = false

				if #data.translation == 0 then
					suggestion = data.suggestion
					nearLanguage = true
				end

				if math.abs(len - len2) < 50 then
					table.insert(distances, {
						string.utf8levenshtein(phrase, p, len, len2, matrix),
						p,
						suggestion,
						context,
						nearLanguage
					})
				end

				testedPhrases[p] = true
			end
		end
	end

	table.sort(distances, function(a, b)
		return a[1] < b[1]
	end)

	local nearPhrases = {}

	for i = 1, math.min(5, #distances) do
		table.insert(nearPhrases, {
			phrase = distances[i][2],
			suggestion = distances[i][3],
			context = distances[i][4],
			nearLanguage = distances[i][5]
		})
	end

	return nearPhrases
end

function matchExceededSpaces(str)
	local positions
	local pos = 1
	local bytes = string.len(str)
	local inSpaceSequence = false
	local sequenceStart
	local charCount = 0

	while pos <= bytes do
		local charbytes = string.utf8charbytes(str, pos)
		local char = string.sub(str, pos, pos + charbytes - 1)

		charCount = charCount + 1

		if SpacesChar[char] then
			if not inSpaceSequence then
				inSpaceSequence = true
				sequenceStart = charCount
			end
		else
			if inSpaceSequence and sequenceStart and charCount - sequenceStart > 1 then
				positions = positions or {}

				table.insert(positions, {
					sequenceStart,
					charCount - 1
				})
			end

			inSpaceSequence = false
			sequenceStart = nil
		end

		pos = pos + charbytes
	end

	if inSpaceSequence and sequenceStart and charCount - sequenceStart >= 1 then
		positions = positions or {}

		table.insert(positions, {
			sequenceStart,
			charCount
		})
	end

	return positions
end

function matchPos(str, pattern)
	local pos = 1

	return function()
		local startPos, endPos = str:find(pattern, pos)

		if startPos then
			local match = str:sub(startPos, endPos)

			pos = endPos + 1

			return match, startPos, endPos
		end
	end
end

function matchPatterns(str1, str2)
	local patterns = {
		{
			ordered = true,
			pattern = "%%%d-%.?%d-[%%sdf]"
		},
		{
			ordered = false,
			pattern = "%d+"
		},
		{
			ordered = false,
			pattern = "%|%S-%|"
		},
		{
			ordered = false,
			pattern = "<%s*/?%s*[%w]+.-%s*/?>"
		}
	}
	local t1, t2 = {}, {}

	for _, match in ipairs(patterns) do
		for pattern, spos, epos in matchPos(str1, match.pattern) do
			if not pattern:find("|gender") then
				table.insert(t1, {
					pattern = pattern,
					spos = spos,
					epos = epos,
					ordered = match.ordered
				})
			end
		end

		for pattern, spos, epos in matchPos(str2, match.pattern) do
			if not pattern:find("|gender") then
				table.insert(t2, {
					pattern = pattern,
					spos = spos,
					epos = epos
				})
			end
		end
	end

	local missing = {}

	for i, v1 in ipairs(t1) do
		local match = false

		if v1.ordered then
			match = t2[i] and v1.pattern == t2[i].pattern
		else
			for j, v2 in ipairs(t2) do
				if v2.pattern == v1.pattern then
					table.remove(t2, j)

					match = true

					break
				end
			end
		end

		if not match then
			table.insert(missing, v1)
		end
	end

	table.sort(missing, function(a, b)
		return a.spos < b.spos
	end)

	return #missing == 0, missing, t2
end

function matchPhrases(english, translated)
	if string.find(english, "[.!?]$") then
		local currentLang = e_languageComboBox:getCurrentOption().data.name
		local punctuationMap

		for _, v in ipairs(PunctuationConfig) do
			for _, lang in ipairs(v.languages) do
				if lang == currentLang then
					punctuationMap = v.chars

					break
				end
			end
		end

		if not punctuationMap then
			return english:utf8sub(-1) == translated:utf8sub(-1)
		end

		local lastChar = translated:utf8sub(-1)

		lastChar = punctuationMap[lastChar] or lastChar

		return english:utf8sub(-1) == lastChar
	else
		return true
	end
end

function requestBeginTranslation()
	g_game.sendExtended(TRANSLATION_OPCODE, {
		action = "open"
	})
end

function requestTranslation(langId)
	g_game.sendExtended(TRANSLATION_OPCODE, {
		action = "request",
		langId = langId
	})
end

function requestTranslate(phrase, translated, langId)
	g_game.sendExtended(TRANSLATION_OPCODE, {
		action = "translate",
		phrase = phrase,
		translated = translated,
		langId = langId
	})
end

function requestCode(phrase, info)
	g_game.sendExtended(TRANSLATION_OPCODE, {
		action = "code",
		phrase = phrase,
		info = info
	})
end

function requestItem(itemId)
	g_game.sendExtended(TRANSLATION_OPCODE, {
		action = "item-key",
		itemId = itemId
	})
end

function requestClose()
	g_game.sendExtended(TRANSLATION_OPCODE, {
		action = "close"
	})
end

function requestStatistics()
	g_game.sendExtended(TRANSLATION_OPCODE, {
		action = "statistics"
	})
end

function requestRules()
	local langId = e_languageComboBox:getCurrentOption().data.id

	g_game.sendExtended(TRANSLATION_OPCODE, {
		action = "rules",
		langId = langId
	})
end

function calculateBytes(data)
	local lenBytes = 0

	lenBytes = lenBytes + (2 + #data[1] + 2)

	for _, info in ipairs(data[2]) do
		lenBytes = lenBytes + 2 + (#info + 2)
	end

	return lenBytes
end

function requestRefresh(translateNewFiles, context)
	if context then
		local clientContext = {}

		for phrase, references in pairs(context) do
			table.insert(clientContext, {
				phrase,
				references
			})
		end

		g_game.sendExtended(TRANSLATION_OPCODE, {
			action = "refresh-begin",
			translateNewFiles = translateNewFiles,
			count = #clientContext
		})

		local bytes = 0
		local toSend = {}
		local j = 1

		for i = 1, #clientContext do
			toSend[j] = clientContext[i]
			bytes = bytes + calculateBytes(clientContext[i])
			j = j + 1

			if j == 100 or bytes >= 20000 then
				j = 1
				bytes = 0

				g_game.sendExtended(TRANSLATION_OPCODE, {
					action = "refresh",
					translateNewFiles = translateNewFiles,
					clientContext = toSend
				})
				table.clear(toSend)
			end
		end

		if #toSend > 0 then
			g_game.sendExtended(TRANSLATION_OPCODE, {
				action = "refresh",
				translateNewFiles = translateNewFiles,
				clientContext = toSend
			})
		end
	else
		g_game.sendExtended(TRANSLATION_OPCODE, {
			action = "refresh",
			translateNewFiles = translateNewFiles
		})
	end
end

function requestAddGlossaryEntry(term, meaning, validate)
	g_game.sendExtended(TRANSLATION_OPCODE, {
		action = "add-glossary-entry",
		term = term,
		meaning = meaning,
		validate = validate
	})
end

function requestAddGlossaryEntryAndTranslate(term, meaning, validate, translated, langId)
	g_game.sendExtended(TRANSLATION_OPCODE, {
		action = "add-glossary-entry",
		term = term,
		meaning = meaning,
		validate = validate,
		translated = translated,
		langId = langId
	})
end

function requestRemoveGlossaryEntry(id)
	g_game.sendExtended(TRANSLATION_OPCODE, {
		action = "remove-glossary-entry",
		id = id
	})
end

function requestUpdateGlossaryEntry(id, term, meaning, validate)
	g_game.sendExtended(TRANSLATION_OPCODE, {
		action = "update-glossary-entry",
		id = id,
		term = term,
		meaning = meaning,
		validate = validate
	})
end

function requestRemovePhrase(phrase)
	g_game.sendExtended(TRANSLATION_OPCODE, {
		action = "remove-phrase",
		phrase = phrase
	})
end

function requestSetGlossaryTranslation(id, translated, langId)
	g_game.sendExtended(TRANSLATION_OPCODE, {
		action = "set-glossary-translation",
		id = id,
		translated = translated,
		langId = langId
	})
end

function requestReportPhrase(phrase, phraseFixed, comment)
	g_game.sendExtended(TRANSLATION_OPCODE, {
		action = "report-phrase",
		phrase = phrase,
		phraseFixed = phraseFixed,
		comment = comment
	})
end

function requestClearExcluded(langId)
	g_game.sendExtended(TRANSLATION_OPCODE, {
		action = "clear-excluded",
		langId = langId
	})
end

function requestClearAllExcluded()
	g_game.sendExtended(TRANSLATION_OPCODE, {
		action = "clear-all-excluded"
	})
end

function requestSpellCheck(phrase, translated, langId)
	g_game.sendExtended(TRANSLATION_OPCODE, {
		action = "spell-check",
		phrase = phrase,
		translated = translated,
		langId = langId
	})
end

function requestAddIgnoredWord(word)
	g_game.sendExtended(TRANSLATION_OPCODE, {
		action = "add-ignored-word",
		word = word
	})
end

function requestRemoveIgnoredWord(word)
	g_game.sendExtended(TRANSLATION_OPCODE, {
		action = "remove-ignored-word",
		word = word
	})
end

function requestAddIgnoredPhrase(phrase, langId)
	g_game.sendExtended(TRANSLATION_OPCODE, {
		action = "add-ignored-phrase",
		phrase = phrase,
		langId = langId
	})
end

function requestRemoveIgnoredPhrase(phrase, langId)
	g_game.sendExtended(TRANSLATION_OPCODE, {
		action = "remove-ignored-phrase",
		phrase = phrase,
		langId = langId
	})
end
