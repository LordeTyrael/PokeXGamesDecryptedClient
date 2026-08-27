-- chunkname: @/assets/modules/locales/locales.klua

local p_defaultLocaleName = "en-US"
local p_installedLocales, p_installedFilter, p_currentLocale, p_defaultLocale, _trNumber, _trString

function init()
	return
end

function terminate()
	p_installedLocales = nil
	p_currentLocale = nil
	p_defaultLocale = nil
end

function installLocale(locale)
	if not locale or not locale.name then
		lError("Unable to install locale.")
	end

	local installedLocale = p_installedLocales[locale.name]

	if installedLocale then
		for word, translation in pairs(locale.translation) do
			installedLocale.translation[word] = translation
		end
	else
		p_installedLocales[locale.name] = locale
	end
end

_G.installLocale = installLocale

function autoGeneratePatternFilter()
	local patternedWords = {}

	for i, word in ipairs(p_installedFilter.dictionary.words) do
		local word = word:gsub(".", "%1+")

		table.insert(patternedWords, word)
	end

	p_installedFilter.dictionary.words = patternedWords

	local patternedSmallWords = {}

	for i, word in ipairs(p_installedFilter.dictionary.small_words) do
		local word = word:gsub(".", "%1+")

		table.insert(patternedSmallWords, "%s" .. word .. "%s")
		table.insert(patternedSmallWords, "^" .. word .. "%s")
		table.insert(patternedSmallWords, "^" .. word .. "$")
		table.insert(patternedSmallWords, "%s" .. word .. "$")
	end

	p_installedFilter.dictionary.small_words = patternedSmallWords

	local patternedLinksDomains = {}

	for i, word in ipairs(p_installedFilter.dictionary.links.domains) do
		local word = word:gsub("%.", "[^ ]*%%.")

		table.insert(patternedLinksDomains, word)
	end

	p_installedFilter.dictionary.links.domains = patternedLinksDomains

	local patternedLinksProtocols = {}

	for i, word in ipairs(p_installedFilter.dictionary.links.protocols) do
		local word = word:gsub("%.", "%%.") .. "[^ ]*"

		table.insert(patternedLinksProtocols, word)
	end

	p_installedFilter.dictionary.links.protocols = patternedLinksProtocols
end

function installFilter(filter)
	if not filter or not filter.dictionary or not filter.smartFilter then
		lError("Unable to install filter.")
	end

	p_installedFilter = filter

	autoGeneratePatternFilter()
end

_G.installFilter = installFilter

function filterFindWords(str, wordList, saveList)
	for _, word in ipairs(wordList) do
		local lastFound = 0
		local found = true

		while found do
			local start, finish = str:find(word, lastFound)

			if start then
				lastFound = finish + 1

				table.insert(saveList, {
					start = start,
					finish = finish
				})
			else
				found = false
			end
		end
	end
end

function filterMessage(message, replace)
	local replace = replace or " *** "

	if #message <= 1 then
		return message
	end

	local filteredWordsPos = {}
	local str = message:lower()

	filterFindWords(str, p_installedFilter.dictionary.links.domains, filteredWordsPos)
	filterFindWords(str, p_installedFilter.dictionary.links.protocols, filteredWordsPos)

	local smartFilter = p_installedFilter.smartFilter

	str = str:gsub(smartFilter[1].pattern, smartFilter[1].replace)

	filterFindWords(str, p_installedFilter.dictionary.small_words, filteredWordsPos)

	str = str:gsub(smartFilter[2].pattern, smartFilter[2].replace)

	repeat
		str, sub = str:gsub("[^%a%c]([%a%c])", "%1%1")
	until sub == 0

	filterFindWords(str, p_installedFilter.dictionary.words, filteredWordsPos)
	table.sort(filteredWordsPos, function(a, b)
		return a.start < b.start
	end)

	local i = 1

	for _, pos1 in ipairs(filteredWordsPos) do
		for _, pos2 in ipairs(filteredWordsPos) do
			if pos2.start >= pos1.start and pos2.start < pos1.finish and not pos2.skip and pos2.finish > pos1.finish then
				pos1.finish = pos2.finish
			end
		end

		i = i + 1

		for j = i, #filteredWordsPos do
			local pos2 = filteredWordsPos[j]

			if pos2.start >= pos1.start and pos2.start <= pos1.finish and not pos1.skip then
				pos2.skip = true
			end
		end
	end

	local ref = 0
	local filtered = message

	for _, pos in ipairs(filteredWordsPos) do
		if not pos.skip then
			filtered = string.sub(filtered, 0, pos.start - 1 + ref) .. replace .. string.sub(filtered, pos.finish + 1 + ref)
			ref = ref + #replace - (pos.finish + 1 - pos.start)
		end
	end

	return filtered, #filteredWordsPos > 0
end

function installLocales(locales, installFilter)
	p_installedLocales = {}

	local directory = "/assets/locales/"

	if installFilter then
		table.insert(locales, 1, "filter")
	end

	for _, locale in ipairs(locales) do
		local status, err = pcall(function()
			local filename = string.lower(locale)

			return dofile(string.format("%s%s.lua", directory, filename))
		end)

		if not status then
			g_eventDispatcher.add(function()
				lError(err)
				lError("Failed to load languages.")
			end, false)
		end
	end

	applyLocale()
end

function applyLocale()
	if g_app.hasStartupOption("-locale") then
		setLocale(g_app.getStartupOption("-locale"), true)
	else
		local userLocaleName = g_settings.getString("locale")

		if userLocaleName and userLocaleName ~= "" and userLocaleName ~= "unknown" then
			setLocale(userLocaleName, true)
		else
			setLocale(detectSystemLocale(), true)
		end
	end

	if not p_currentLocale then
		setLocale(detectSystemLocale(), true)
	end

	if not p_currentLocale then
		setLocale("en-US", true)
	end

	lDebugBlue("Using locale: " .. p_currentLocale.name)
end

function setLocale(name, skipSave)
	if p_currentLocale and p_currentLocale.name == name then
		return true
	end

	local locale = p_installedLocales[name]

	if not locale then
		lWarning("Locale " .. name .. " does not exist.")

		return false
	end

	g_app.setLanguage(name)

	if locale.justify == "word" then
		g_ui.setDefaultTextJustify(TextJustify.InterWord)
	elseif locale.justify == "character" then
		g_ui.setDefaultTextJustify(TextJustify.InterCharacter)
	end

	p_currentLocale = locale

	if not g_app.isEmbedded() and not skipSave then
		g_settings.setString("locale", name)
	end

	return true
end

function normalizeLocale(lang)
	if not lang or lang == "" then
		return "en-US"
	end

	lang = lang:gsub("%..*$", "")
	lang = lang:gsub("_", "-")
	lang = lang:lower()

	local parts = {}

	for part in lang:gmatch("[^%-]+") do
		table.insert(parts, part)
	end

	if #parts >= 2 then
		parts[2] = parts[2]:upper()

		return parts[1] .. "-" .. parts[2]
	end

	return parts[1]
end

function detectSystemLocale()
	local autoDetectLang

	if g_steam and g_steam.hasInitialized() then
		autoDetectLang = SteamLocaleCodes[g_steam.getCurrentGameLanguage()]
	end

	local lang = autoDetectLang or normalizeLocale(g_platform.getOsLanguage())

	for _, locale in pairs(p_installedLocales) do
		if string.starts(locale.name, lang) then
			return locale.name
		end
	end

	return "en-US"
end

function getLocalesLanguages()
	local ret = {}

	for k, locale in pairs(p_installedLocales) do
		ret[k] = locale.language
	end

	return ret
end

function getLocales()
	return p_installedLocales
end

function setLanguage(language)
	for k, locale in pairs(p_installedLocales) do
		if locale.language == language then
			setLocale(k)

			return true
		end
	end

	lWarning("Locale for language " .. language .. " does not exist.")

	return false
end

function hasTr(what)
	return not not p_currentLocale.translation[what]
end

function getLanguage()
	if p_currentLocale then
		return p_currentLocale.language
	end
end

function getName()
	if p_currentLocale then
		return p_currentLocale.name
	end
end

function getDateFormat()
	if p_currentLocale then
		return p_currentLocale.dateFormat
	end
end

function getThousandsSeparator()
	if p_currentLocale then
		return p_currentLocale.thousandsSeparator
	end
end

function _trNumber(data, ...)
	if p_currentLocale then
		return string.localenumber(tostring(data), p_currentLocale.decimalMark, p_currentLocale.thousandsSeparator)
	end

	return data
end

function _trString(data, ...)
	local translation = data

	if p_currentLocale then
		translation = p_currentLocale.translation[data]

		if not translation then
			if translation == nil and p_currentLocale.name ~= p_defaultLocaleName and not g_app.hasStartupOption("-no-trwarn") then
				lWarning("Unable to translate: \"%s\"", data)
			end

			local defaultTranslation = _getChangedDefaultTrString(data)

			if not defaultTranslation then
				translation = data
			else
				translation = defaultTranslation
			end
		end
	end

	if #{
		...
	} > 0 then
		return string.format(translation, ...)
	else
		return translation
	end
end

function _getChangedDefaultTrString(data)
	if not p_defaultLocale then
		p_defaultLocale = p_installedLocales[p_defaultLocaleName]
	end

	return p_defaultLocale.translation[data]
end

local function writeFile(path, content)
	local workDir = g_resources.getWorkDir()

	if g_app.hasStartupOption("-rw-custom") then
		if g_app.hasStartupOption("-custom-assets-path") then
			workDir = g_app.getStartupOption("-custom-assets-path")
		elseif g_app.hasStartupOption("-cap") then
			workDir = g_app.getStartupOption("-cap")
		end
	end

	local file = io.open(workDir .. path, "w")
	local result = file:write(content)

	file:close()

	return result
end

function generateNewTranslationTable()
	local contextTranslations = getContextTranslations()

	local function escape(k)
		k = k:gsub("\\", "\\\\")
		k = k:gsub("\n", "\\n")
		k = k:gsub("\t", "\\t")
		k = k:gsub("'", "\\'")
		k = k:gsub("\"", "\\\"")

		return k
	end

	local textTable = {}

	for _, value in ipairs(contextTranslations) do
		local k = escape(value.phrase)
		local referenceTable = {}

		for _, reference in ipairs(value.references) do
			table.insert(referenceTable, string.format("\"%s\"", escape(reference)))
		end

		table.insert(textTable, "  [\"" .. k .. "\"] = { " .. table.concat(referenceTable, ", ") .. " },")
	end

	local context = table.concat(textTable, "\n")

	if #context > 0 then
		context = context .. "\n"
	end

	local localeFileName = "/assets/locales/context.lua"
	local newContent = "local context = {\n" .. context .. "}\n\nreturn context\n"

	writeFile(localeFileName, newContent)
end

function _G.trDate(timeStamp, showTime)
	if showTime then
		return os.date(getDateFormat() .. " %H:%M:%S", timeStamp)
	else
		return os.date(getDateFormat(), timeStamp)
	end
end

function _G.tr(data, ...)
	if type(data) == "number" or tonumber(data) then
		return _trNumber(data, ...)
	elseif type(data) == "string" then
		return _trString(data, ...)
	else
		return data
	end
end

_G.genTranslations = generateNewTranslationTable
