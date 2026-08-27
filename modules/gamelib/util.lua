-- chunkname: @/assets/modules/gamelib/util.klua

gameutil = {}

function gameutil.isPokeRare(pokeId, shinyId)
	if type(pokeId) == "number" then
		pokeId = string.format("%03d", pokeId)
	end

	local path = pokeId
	local shinyNumber = tonumber(shinyId)

	if shinyNumber and shinyNumber > 0 then
		path = string.format("%s.%d", path, shinyNumber)
	end

	if _.contains(RarePokeWhitelist, pokeId) then
		return true
	else
		for poke in values(RarePokeBlacklist) do
			if type(poke) == "string" then
				if poke:find(".") and poke == path or poke == pokeId then
					return false
				end
			elseif type(poke) == "table" then
				local id, fromIndex, toIndex = poke[1], poke[2], poke[3]

				if not toIndex then
					toIndex = fromIndex
					fromIndex = 1
				end

				if id == pokeId and shinyNumber and _.contains(_.range(fromIndex, toIndex), shinyNumber) then
					return false
				end
			else
				lWarning("Wrong blacklist poke id type: %s", type(poke))
			end
		end
	end

	return shinyNumber ~= nil and shinyNumber > 0
end

function gameutil.getPokeImage(pokeId, shinyId)
	local imageName
	local isRare = gameutil.isPokeRare(pokeId, shinyId)

	if shinyId then
		if shinyId > 0 then
			imageName = string.format("%03d", pokeId) .. "." .. shinyId
		else
			imageName = string.format("%03d", pokeId)
		end
	elseif pokeId and pokeId > 0 then
		local rid = bit32.band(pokeId, 65535)
		local lid = bit32.band(bit32.rshift(pokeId, 16), 65535)

		imageName = string.format("%03d", rid)

		if lid > 0 then
			imageName = imageName .. "." .. lid
			isRare = isRare or gameutil.isPokeRare(pokeId, lid)
		end
	end

	if not imageName or not gameutil.hasImage("/assets/images/pokemons/" .. imageName) then
		imageName = "000-2"
	end

	return "/assets/images/pokemons/" .. imageName, isRare, imageName
end

function gameutil.getClanImage(clan)
	clan = not clan and "trainer" or clan:lower()

	if clan == "none" or clan == "equipe" then
		clan = "trainer"
	end

	return "/assets/images/clans/" .. clan, clan == "trainer"
end

function gameutil.getRoundedAvatarImage(avatar)
	local imagePath = string.format("/assets/images/avatars/rounded/%s", avatar or "common112")

	if gameutil.hasImage(imagePath) then
		return imagePath
	else
		return "/assets/images/avatars/rounded/common112"
	end
end

function gameutil.getAvatarImage(avatar)
	local imagePath = string.format("/assets/images/avatars/%s", avatar)

	return imagePath
end

function gameutil.getProfileBackgroundImage(background)
	local imagePath = string.format("/assets/images/profile_backgrounds/%s", background)

	return imagePath
end

function gameutil.getTitleImage(title)
	local imagePath = string.format("/assets/images/titles/%s", title)

	return imagePath
end

function gameutil.formatCurrency(cents, hideCents)
	local dollars = string.format("%.02f", cents / 100)
	local i, j, minus, int, fraction = dollars:find("([-]?)(%d+)([.]?%d*)")

	int = int:reverse():gsub("(%d%d%d)", "%1,")

	local ret = minus .. int:reverse():gsub("^,", "")

	if not hideCents then
		ret = ret .. fraction
	end

	return ret
end

function gameutil.formatThousands(number)
	number = tonumber(number)

	local str = ""

	while number >= 1000 do
		number = number / 1000
		str = str .. "K"
	end

	if str == "" then
		return tostring(number)
	end

	local fmt = "%d%s"

	if number < 10 then
		number = math.floor(number * 10) / 10
		fmt = "%.1f%s"
	end

	return string.format(fmt, number, str)
end

function gameutil.formatPreciseMoney(money)
	local parts = {}
	local cents = money % 100

	money = math.floor(money / 100)

	if cents > 0 then
		table.insert(parts, 1, string.format("%s %s", cents, tr(cents == 1 and "cent" or "cents")))
	end

	local dollars = money % 1000

	money = math.floor(money / 1000)

	if dollars > 0 then
		table.insert(parts, 1, string.format("%s %s", dollars, tr(dollars == 1 and "dollar" or "dollars")))
	end

	local suffix = "K"

	while money >= 1000 do
		local integerPart = math.floor(money / 1000)
		local decimalPart = money % 1000

		money = integerPart

		if decimalPart > 0 then
			table.insert(parts, 1, string.format("%s %s", decimalPart, suffix))
		end

		suffix = suffix .. "K"
	end

	if money > 0 then
		table.insert(parts, 1, string.format("%s %s", money, suffix))
	end

	local result = table.concat(parts, ", ")

	result = result:gsub("^(.*), ", string.format("%%1 %s ", tr("and")))

	return result
end

function gameutil.formatHotkey(hotkey, charLimit)
	if hotkey then
		hotkey = hotkey:gsub("Numpad", "N"):gsub("Mouse", "")

		if hotkey:find("+") then
			hotkey = hotkey:gsub("([^+]+)", function(key)
				return ShortenKeys[key] or key:sub(0, 3)
			end)
		elseif ShortenKeys[hotkey] then
			hotkey = ShortenKeys[hotkey]
		elseif charLimit and charLimit <= hotkey:len() then
			hotkey = hotkey:sub(0, 3)
		end

		return hotkey
	else
		return ""
	end
end

function gameutil.formatHtml(text, tags, vars)
	return string.format(string.format(text, unpack(tags)), unpack(vars))
end

function gameutil.formatItemName(name)
	return name:ucnonspaces():gsub(" Of ", " of ")
end

function gameutil.formatIcon(icon)
	return string.format("@FontAwesome-%s-%s-%s", icon.style, icon.size, icon.code)
end

function gameutil.formatWidgetTextWithDots(widget, text, maxWidth, showTooltip)
	local sourceText = text

	text = text ~= "" and text or "-"

	widget:setText(text)

	maxWidth = maxWidth or widget:getWidth() - widget:getTextOffset().x - widget:getTextPaddingLeft() - widget:getTextPaddingRight()

	local changed

	if maxWidth < widget:getTextSize().width then
		text = text .. "..."

		widget:setText(text)

		while text:utf8len() > 4 and maxWidth < widget:getTextSize().width do
			text = text:utf8sub(1, text:utf8len() - 4)
			text = text .. "..."

			widget:setText(text)
		end

		changed = true
	end

	if showTooltip then
		widget:setTooltip(changed and sourceText or "")
	end

	return changed
end

function gameutil.formatWidgetTextWithDotsVertical(widget, text, maxHeight, showTooltip)
	local sourceText = text

	text = text ~= "" and text or "-"

	widget:setText(text)

	maxHeight = maxHeight or widget:getHeight() - widget:getTextOffset().y - widget:getTextPaddingBottom() - widget:getTextPaddingTop()

	local guarder = widget:createOrGetGuarder()

	guarder:addEvent(function()
		local changed

		if widget:getTextSize().height > maxHeight then
			text = text .. "..."

			widget:setText(text)

			while text:utf8len() > 4 and widget:getTextSize().height > maxHeight do
				text = text:utf8sub(1, text:utf8len() - 4)
				text = text .. "..."

				widget:setText(text)
			end

			changed = true
		end

		if showTooltip and changed then
			widget:setTooltip(sourceText)
		end
	end)
end

local function _getForumThreadName(url)
	if url:match("threads/.*") then
		return url:gsub("threads/%d*", ""):gsub("%-", ""):gsub("%%%-*", " ")
	end
end

function gameutil.convertToHyperlinks(text, urls, tryWithoutChannel)
	local hyperlinks = {}

	for _, url in ipairs(urls) do
		hyperlinks[url] = {}

		if text:find(url) then
			for _, prefix in ipairs(HYPERLINK_PREFIXES) do
				local hyperlink = text:match(prefix .. url .. "/[^ ]+")

				if hyperlink then
					local channel = hyperlink:gsub(prefix .. url .. "/", ""):gsub("[ ,.@]$", "")

					channel = channel:gsub("[^0-9A-z%%%-%/%.%_]", ""):gsub("%-", "%%%-")

					if channel ~= "" and not table.findbyfield(hyperlinks[url], "channel", channel) then
						table.insert(hyperlinks[url], {
							match = prefix .. url .. "/" .. channel,
							channel = channel,
							name = _getForumThreadName(channel)
						})

						break
					end
				elseif tryWithoutChannel then
					hyperlink = text:match(prefix .. url)

					if hyperlink then
						table.insert(hyperlinks[url], {
							match = prefix .. url
						})

						break
					end
				end
			end
		end
	end

	for url, channels in pairs(hyperlinks) do
		for _, channel in ipairs(channels) do
			if channel.channel then
				local urlText = channel.name or url .. "/" .. channel.channel

				text = text:gsub(channel.match, "<a href=" .. channel.match .. ">" .. urlText .. "</a>")
			else
				text = text:gsub(channel.match, "<a href=" .. channel.match .. ">" .. channel.match .. "</a>")
			end
		end
	end

	return text
end

function gameutil.checkForHyperlinks(widget, text, urls)
	text = text:lower()

	for _, url in ipairs(urls) do
		if text:find(url) then
			for _, prefix in ipairs(HYPERLINK_PREFIXES) do
				local hyperlink = text:match(prefix .. url .. "/.+")

				if hyperlink then
					local channel = hyperlink:gsub(prefix .. url .. "/", ""):gsub("[ ,.@][0-9A-z ]*", "")

					channel = channel:gsub("[^0-9A-z]", "")

					if channel ~= "" then
						url = url:gsub("%%", "")
						widget.hyperlink = prefix .. url .. "/" .. channel

						return true
					end
				end
			end
		end
	end

	widget.hyperlink = nil

	return false
end

function gameutil.getTimeSplit(seconds)
	seconds = math.abs(seconds)

	local days = math.floor(seconds / 86400)
	local hours = math.floor(seconds % 86400 / 3600)
	local minutes = math.floor(seconds % 86400 % 3600 / 60)
	local seconds = math.floor(seconds % 86400 % 3600 % 60)

	return days, hours, minutes, seconds
end

function gameutil.convertTimeShort(secs)
	local days, hours, minutes, seconds = gameutil.getTimeSplit(secs)

	if days > 0 then
		if hours > 0 then
			return string.format("%dd %dh", days, hours)
		else
			return string.format("%dd", days)
		end
	elseif hours > 0 then
		if minutes > 0 then
			return string.format("%dh %dm", hours, minutes)
		else
			return string.format("%dh", hours)
		end
	else
		return string.format("%dm", math.max(minutes, 1))
	end
end

function gameutil.convertTime(secs)
	local days, hours, minutes, seconds = gameutil.getTimeSplit(secs)

	if days > 0 then
		local dayText = days > 1 and tr("days") or tr("day")
		local hourText = hours > 1 and tr("hours") or tr("hour")

		if hours > 0 then
			return string.format("%s %s %s %s %s", days, dayText, tr("and"), hours, hourText)
		else
			return string.format("%s %s", days, dayText)
		end
	elseif hours > 0 then
		local hourText = hours > 1 and tr("hours") or tr("hour")
		local minuteText = minutes > 1 and tr("minutes") or tr("minute")

		if minutes > 0 then
			return string.format("%s %s %s %s %s", hours, hourText, tr("and"), minutes, minuteText)
		else
			return string.format("%s %s", hours, hourText)
		end
	elseif minutes > 0 then
		local minuteText = minutes > 1 and tr("minutes") or tr("minute")
		local secondText = seconds > 1 and tr("seconds") or tr("second")

		if seconds > 0 then
			return string.format("%s %s %s %s %s", minutes, minuteText, tr("and"), seconds, secondText)
		else
			return string.format("%s %s", minutes, minuteText)
		end
	else
		return string.format("%s %s", seconds, seconds > 1 and tr("seconds") or tr("second"))
	end
end

function gameutil.convertTimeMillis(millis, minSeconds)
	local days = math.floor(millis / 86400000)
	local hours = math.floor(millis / 3600000)
	local minutes = math.floor(millis / 60000)
	local seconds = math.floor(millis / 1000)

	minSeconds = minSeconds or 1

	if days > 0 then
		return string.format("%dd", days)
	elseif hours > 0 then
		return string.format("%dh", hours)
	elseif minutes > 0 then
		return string.format("%dm", minutes)
	elseif minSeconds <= seconds then
		return string.format("%ds", seconds)
	else
		local deciseconds = string.format("%.1f", millis / 1000)

		if tonumber(deciseconds) == minSeconds then
			deciseconds = tostring(minSeconds - 0.1)
		end

		return deciseconds
	end
end

function gameutil.copyPosition(pos)
	if not gameutil.isValidPosition(pos) then
		return
	end

	if gameutil.isDevServer() then
		g_window.setClipboardText(string.format("{ x = %s, y = %s, z = %s }", pos.x, pos.y, pos.z))
	else
		g_window.setClipboardText(string.format("%s, %s, %s", pos.x, pos.y, pos.z))
	end
end

function gameutil.hasImage(path)
	return g_resources.guessFileExists(path, "png")
end

function gameutil.getExpForLevel(level)
	return math.ceil(((math.floor(50 * level / 3) - 100) * level + 283) * level - 200)
end

function gameutil.getExpToAdvance(currentLevel, currentExp)
	return gameutil.getExpForLevel(currentLevel + 1) - currentExp
end

function gameutil.getPercentLevel(currentLevel, currentExp)
	local expForCurrentLevel = gameutil.getExpForLevel(currentLevel)
	local count, nextLevelCount = currentExp - expForCurrentLevel, gameutil.getExpForLevel(currentLevel + 1) - expForCurrentLevel
	local result = 0

	if nextLevelCount > 0 then
		result = count * 100 / nextLevelCount

		if result > 100 then
			result = 0
		end
	end

	return result
end

function gameutil.getKeyboardModifier()
	if g_keyboard.isCtrlPressed() then
		return KeyboardModifier.Ctrl
	elseif g_keyboard.isShiftPressed() then
		return KeyboardModifier.Shift
	elseif g_keyboard.isAltPressed() then
		return KeyboardModifier.Alt
	end

	return 0
end

function gameutil.isDevServer()
	return g_app.hasStartupOption("-test-server")
end

function gameutil.isValidPosition(pos)
	return type(pos) == "table" and pos.x ~= nil and pos.y ~= nil and pos.z ~= nil
end

function gameutil.updateMoveElement(widget, elementId)
	if not elementId or elementId == 0 or gameutil.isNoTypeElement(elementId) then
		widget:hide()
	else
		widget:show()
		widget:setImageSource(gameutil.getElementImage(elementId))

		local element = table.find(Elements, elementId)

		if element then
			widget:setTooltip(ElementNames[element])
		end
	end
end

function gameutil.isNoTypeElement(elementId)
	return _.include({
		16,
		17
	}, elementId)
end

function gameutil.getElementImage(elementId)
	return string.format("/assets/images_ui/game/elements/%d", elementId)
end

function gameutil.updatePokemonFlag(widget, flag)
	if flag == "heavy" then
		widget:setImageSource("/assets/images_ui/game/flags")
		widget:setImageSize("24sp 24sp")
		widget:setImageClip("0 0 24 24")
		widget:setTooltip(tr("Heavy"))
	elseif flag == "fast" then
		widget:setImageSource("/assets/images_ui/game/flags")
		widget:setImageSize("24sp 24sp")
		widget:setImageClip("0 24 24 24")
		widget:setTooltip(tr("Fast"))
	elseif flag == "pve" then
		widget:setImageSource("/assets/images_ui/game/pve-flag")
		widget:setImageSize("23sp 23sp")
		widget:setTooltip(tr("Exclusive to PVE"))
	end
end

function gameutil.updateHeldSelectButton(widget, itemId, tooltip, slot, locked)
	local empty = not itemId or itemId == 0
	local itemWidget = widget:rchild("heldItem")

	if empty then
		itemWidget:clearItem()
	else
		itemWidget:setItemId(itemId)
	end

	widget:setTooltip(tooltip)
	widget:setOn(slot == "y")
	widget:setCustomState("empty", empty)
	widget:setCustomState("locked", locked)
end

function gameutil.isInRange(fromPosition, toPosition, range, dontCheckZ)
	return range >= math.abs(fromPosition.x - toPosition.x) and range >= math.abs(fromPosition.y - toPosition.y) and (dontCheckZ or fromPosition.z == toPosition.z)
end

function gameutil.formatPos(pos)
	return string.format("{ x = %d, y = %d, z = %d }", pos.x, pos.y, pos.z)
end

function gameutil.getFormatedDateByTime(time)
	local numberDate = tr("&month&/&day&")

	numberDate = numberDate:gsub("&day&", "%%d")
	numberDate = numberDate:gsub("&month&", "%%m")
	numberDate = os.date(numberDate, time)

	local stringDate = tr("&day& &month& &year&")

	stringDate = stringDate:gsub("&day&", "%%d")
	stringDate = stringDate:gsub("&year&", "%%Y")
	stringDate = os.date(stringDate, time)

	local month = os.date("%m", time)

	stringDate = stringDate:gsub("&month&", g_game.getMonthName(tonumber(month)).full)

	return {
		numberDate = numberDate,
		stringDate = stringDate
	}
end

local numberMap = {
	{
		1000,
		"M"
	},
	{
		900,
		"CM"
	},
	{
		500,
		"D"
	},
	{
		400,
		"CD"
	},
	{
		100,
		"C"
	},
	{
		90,
		"XC"
	},
	{
		50,
		"L"
	},
	{
		40,
		"XL"
	},
	{
		10,
		"X"
	},
	{
		9,
		"IX"
	},
	{
		5,
		"V"
	},
	{
		4,
		"IV"
	},
	{
		1,
		"I"
	}
}

function gameutil.intToRoman(num)
	local roman = ""

	while num > 0 do
		for _, v in ipairs(numberMap) do
			local romanChar = v[2]
			local int = v[1]

			while int <= num do
				roman = roman .. romanChar
				num = num - int
			end
		end
	end

	return roman
end
