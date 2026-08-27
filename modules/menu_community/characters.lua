-- chunkname: @/assets/modules/menu_community/characters.klua

Characters = {}

local p_characters, p_informationPanel, p_sidePanel, p_profileGeneralPanel, p_deathsPanel, p_likeButton, p_likeLabel, p_styler, p_character
local p_loading = false
local p_loadTries, s_searchHistory

function Characters.init()
	p_styler = g_styler:fork("characters")
	p_characters = p_styler:createWidget("CharactersTab", e_navContent)
	p_informationPanel = p_characters:child("information")
	p_sidePanel = p_characters:child("sidePanel")
	p_profileContentPanel = p_characters:rchild("profileContentPanel")
	p_profileGeneralPanel = p_characters:rchild("general")
	p_deathsPanel = p_characters:rchild("deathsPanel")
	p_likeLabel = p_sidePanel:rchild("likes")
	p_likeButton = p_likeLabel:child("likeButton")
	p_searchEdit = p_characters:rchild("searchEdit")

	connect(p_characters, "onVisibilityChange", Characters.onVisibilityChange)

	s_searchHistory = g_settings.getTable("characters-search-history")
end

function Characters.terminate()
	if s_searchHistory then
		g_settings.set("characters-search-history", s_searchHistory)
	end

	p_styler = nil
end

function Characters.show()
	modules.menu_background.hideMessage()
	p_informationPanel:on()
	p_sidePanel:on()
end

function Characters.hide()
	p_informationPanel:off()
	p_sidePanel:off()
end

function Characters.showSearchHistory()
	return
end

function Characters.update(info)
	Characters.show()

	p_character = info

	Characters.updateAvatar(info.avatar)
	Characters.updateName(info.name)
	Characters.updatePokemons({
		info.poke1,
		info.poke2,
		info.poke3,
		info.poke4,
		info.poke5,
		info.poke6
	})
	Characters.updateLikes(info.likes)
	Characters.updateComment(info.comment)
	Characters.updateLevel(info.level)
	Characters.updateWorld(info.world)
	Characters.updateClan(info.clanname, info.clanrole)
	Characters.updateProfession(info.profession)
	Characters.updateGender(info.sex)
	Characters.updateGuild(info.guild, info.guildrank)
	Characters.updateTown(info.town, info.townregion)
	Characters.updateLastSeen(info.lastseen, info.lastseentimestamp)
	Characters.updateDeaths(info.deaths)
	p_likeButton:off()
	p_likeButton:disable()

	local req

	req = g_http:get("/api/community/haslike/" .. info.world .. "/" .. info.name, function(status)
		if not p_characters:isVisible() then
			return
		end

		if status == HttpStatus.Ok then
			local body = g_http:getBodyFromReceivedRequest(req)
			local res = cjson.decode(body)

			p_likeButton:enable()
			p_likeButton:setOn(res.haslike)

			p_character.hasLike = res.haslike
		end
	end)

	table.insert(e_reqs, req)
end

function Characters.updateAvatar(avatar)
	p_sidePanel:child("avatar"):child("image"):setImageSource(gameutil.getRoundedAvatarImage(avatar))
end

function Characters.updateName(name)
	p_sidePanel:child("name"):setText(name)
end

function Characters.updatePokemons(pokemons)
	for i, pokePanel in ipairs(p_informationPanel:child("pokesPanel"):getChildren()) do
		local pokeId = tonumber(pokemons[i])

		pokePanel:setChecked(pokeId ~= 0)
		pokePanel:rchild("pokeImage"):setImageSource(pokeId ~= 0 and gameutil.getPokeImage(pokeId) or nil)
	end
end

function Characters.updateLikes(likes)
	p_likeLabel:setText(likes)
end

function Characters.updateComment(comment)
	if comment and #comment > 0 then
		comment = string.format("\"%s\"", comment)
	else
		comment = ""
	end

	p_profileContentPanel:rchild("comment"):setText(comment)
end

function Characters.updateLevel(level)
	p_sidePanel:rchild("level"):setText(level)
end

function Characters.updateExperience(level, experience)
	local percentLevel = gameutil.getPercentLevel(level, experience)

	p_informationStats:child("experience"):setPercent(percentLevel)
end

function Characters.updateWorld(world)
	local text = string.capitalize(world)

	p_profileGeneralPanel:rchild("world"):setText(text)
end

function Characters.updateClan(clanName, clanRole)
	local clanLabel = p_sidePanel:rchild("level")
	local tooltip

	if not clanName then
		tooltip = tr("Trainer")
	elseif not clanRole then
		tooltip = clanName:capitalize()
	else
		tooltip = string.format("%s %s", clanName:capitalize(), clanRole:capitalize())
	end

	clanLabel:setTooltip(tooltip)
	clanLabel:setIconSource(gameutil.getClanImage(clanName))
end

function Characters.updateProfession(profession)
	local text = tr("None")

	if profession then
		text = tr(string.capitalize(profession))
	end

	p_profileGeneralPanel:rchild("profession"):setText(text)
end

function Characters.updateGender(gender)
	p_sidePanel:child("name"):setChanged(gender == "male")
end

function Characters.updateGuild(guildName, guildRank)
	local text = tr("None")

	if guildName then
		text = guildName:capitalize()
	end

	if guildRank then
		text = text .. " (" .. guildRank:capitalize() .. ")"
	end

	p_profileGeneralPanel:rchild("guild"):setText(text)
end

function Characters.updateTown(townName, townRegion)
	if not townName then
		townName, townRegion = "pallet", "kanto"
	end

	local text = string.capitalize(townName)

	if townRegion then
		text = text .. " (" .. string.capitalize(townRegion) .. ")"
	end

	p_profileGeneralPanel:rchild("town"):setText(text)
end

local function getRelativeLastSeen(timestamp)
	local elapsed = math.max(os.time() - timestamp, 0)

	if elapsed < 60 then
		return tr("Just now")
	end

	if elapsed < 3600 then
		local minutes = math.floor(elapsed / 60)

		if minutes == 1 then
			return string.format(tr("%d minute ago"), minutes)
		end

		return string.format(tr("%d minutes ago"), minutes)
	end

	if elapsed < 86400 then
		local hours = math.floor(elapsed / 3600)

		if hours == 1 then
			return string.format(tr("%d hour ago"), hours)
		end

		return string.format(tr("%d hours ago"), hours)
	end

	if elapsed < 2592000 then
		local days = math.floor(elapsed / 86400)

		if days == 1 then
			return string.format(tr("%d day ago"), days)
		end

		return string.format(tr("%d days ago"), days)
	end

	if elapsed < 31536000 then
		local months = math.floor(elapsed / 2592000)

		if months == 1 then
			return tr("a month ago")
		end

		return string.format(tr("%d months ago"), months)
	end

	local years = math.floor(elapsed / 31536000)

	if years == 1 then
		return tr("a year ago")
	end

	return string.format(tr("%d years ago"), years)
end

function Characters.updateLastSeen(lastSeen, lastSeenTimestamp)
	local timestamp = tonumber(lastSeenTimestamp)
	local text = lastSeen:capitalize()

	if lastSeen ~= "online" then
		if timestamp then
			local dateText = gameutil.getFormatedDateByTime(timestamp).stringDate
			local relativeText = getRelativeLastSeen(timestamp)

			text = string.format("%s (%s)", dateText, relativeText)
		else
			text = tr("Unknown")
		end
	end

	p_profileGeneralPanel:rchild("lastSeen"):setText(text)
end

function Characters.updateCreatedAt(createdAt)
	local text = createdAt or tr("Unknown")

	p_profileGeneralPanel:rchild("createdAt"):setText(text)
end

function Characters.updateAccountStatus(isVip)
	local text = isVip and tr("VIP") or tr("Normal")

	p_profileGeneralPanel:rchild("accountStatus"):setText(text)
end

function Characters.updateDeaths(deaths)
	deaths = deaths or {}

	p_deathsPanel:destroyChildren()

	if #deaths == 0 then
		p_deathsPanel:setText(tr("No deaths."))

		return
	else
		p_deathsPanel:setText("")
	end

	local daysOffsetByTimezone = os.difftime(os.time(), os.time(os.date("!*t"))) / 86400

	for _, death in ipairs(deaths) do
		local deathPanel = p_styler:createWidget("DeathLine", p_deathsPanel)
		local deathText

		if death.bless and death.bless > 0 then
			local blessType = "BLESS"

			if death.bless > 1 then
				blessType = "BLESS PLUS"
			end

			deathText = tr("Killed with %s at level %d by a %s", blessType, death.level, death.killer)
		else
			deathText = tr("Killed at level %d by a %s", death.level, death.killer)
		end

		local dateObj = date(death.date)

		dateObj:adddays(daysOffsetByTimezone)
		deathPanel:child("date"):setText(dateObj:fmt("%d %b %Y"))
		deathPanel:child("desc"):setText(deathText)
	end
end

function Characters.addLike(isLike)
	if p_character.hasLike == nil then
		return
	end

	local likes = p_character.likes or 0

	likes = isLike and (p_character.hasLike and likes or likes + 1) or p_character.hasLike and likes - 1 or likes

	p_likeLabel:setText(likes)
end

function Characters.toggleLike()
	if not p_character then
		return
	end

	local credentials = {
		name = p_character.name,
		world = p_character.world
	}
	local url = "/api/community/like"
	local like = true

	if p_likeButton:isOn() then
		url = "/api/community/unlike"
		like = false
	end

	p_likeButton:check()

	local req

	req = g_http:post(url, cjson.encode(credentials), function(status, body)
		p_likeButton:uncheck()

		if status == HttpStatus.ClientDisconnect or status == HttpStatus.OperationAborted or not p_characters:isVisible() then
			return
		end

		if status == HttpStatus.Ok then
			if like then
				p_likeButton:on()
			else
				p_likeButton:off()
			end

			Characters.addLike(like)
		else
			UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", body)
		end
	end)

	table.insert(e_reqs, req)
end

function Characters.load(name, restartAnim, retry, force)
	if force then
		if not p_character then
			p_character = {}
		end

		e_guarderEvents:release("load-character")
	end

	if not retry then
		enableCharacters()
		p_searchEdit:clearText()
		Characters.hide()

		if restartAnim then
			p_informationPanel:forwardTransitions()
		end

		modules.menu_background.displayLoadMessage(tr("Loading character"))

		p_loadTries = 1
	else
		p_loadTries = p_loadTries + 1
	end

	cancelRequests()

	p_loading = true

	local req
	local deleteComentButton = p_profileContentPanel:rchild("removeCommentButton")

	deleteComentButton:hide()

	req = g_http:get("/api/community/characters/" .. name, function(status)
		p_loading = false

		if status == HttpStatus.OperationAborted then
			return
		end

		local showCharactersOnError = p_characters:isExplicitlyVisible()
		local message
		local hasCharacter = true

		if status == HttpStatus.Ok then
			local body = g_http:getBodyFromReceivedRequest(req)

			if body:sub(1, 16):lower() == "player not found" or body:sub(1, 17):lower() == "invalid character" then
				g_game.displayErrorBox(tr("Character named '%s' was not found.", name), true)

				hasCharacter = false

				if showCharactersOnError then
					Characters.show()
				end
			else
				Characters.update(cjson.decode(body))
			end
		elseif status == 404 or status == 400 then
			g_game.displayErrorBox(tr("Character named '%s' was not found.", name), true)

			hasCharacter = false

			if showCharactersOnError then
				Characters.show()
			end
		elseif p_loadTries < MAX_LOAD_TRIES then
			hasCharacter = false

			e_guarderEvents:rescheduleEvent("load-character", function()
				Characters.load(name, restartAnim, true)
			end, LOAD_REQUEST_INTERVAL)
		else
			hasCharacter = false

			g_game.displayErrorBox(tr("Could not load character. (Error %d)", status), true)

			if showCharactersOnError then
				Characters.show()
			end
		end

		if g_account:isGM() and hasCharacter then
			deleteComentButton:show()
		end
	end)

	table.insert(e_reqs, req)
end

function Characters.loadAccountCharacter()
	local accChar = modules.menu_navbar.getProfileCharacter().name

	if accChar ~= g_account:getEmail() then
		Characters.load(accChar)
	else
		modules.menu_background.displayStaticMessage(tr("Could not load character."))
	end
end

function Characters:onVisibilityChange(visible)
	if visible then
		if p_character then
			if not p_loading then
				Characters.show()
			end
		else
			Characters.loadAccountCharacter()
		end
	else
		e_guarderEvents:release("load-character")
		modules.menu_background.hideMessage(true)
		Characters.hide()
	end
end

function Characters.onSearch(name)
	if name then
		return Characters.load(name)
	end

	local characterName = p_searchEdit:getText()

	if characterName ~= "" then
		Characters.load(characterName)
	end
end

function Characters:resizeName(panelWidth)
	local panel = self:getParent()
	local width = (panelWidth or panel:getWidth()) - self:getTextPaddingRight() - panel:getPaddingLeft() - panel:getPaddingRight()

	self:resizeFontToFit(self.sourceFontSize, width)
end

function Characters:onSidePanelGeometryChange(oldRect, newRect)
	local nameLabel = self:child("name")

	if nameLabel then
		Characters.resizeName(nameLabel, newRect.width)
	end
end

function Characters:removeComment()
	if not p_characters:isVisible() or not p_character or not p_character.name then
		return
	end

	g_game.displayYesNoBox(tr("Are you sure you want to remove this player's comment?"), function()
		local req = g_http:put("/api/gm/comment/remove/" .. p_character.name, nil, function(status)
			if status == HttpStatus.Ok then
				UIMessageBox.displayOkBox("MessageBox", "xf071", tr("Comment removed."))
			else
				UIMessageBox.displayOkBox("MessageBox", "xf071", tr("Request failed."))
			end
		end)

		table.insert(e_reqs, req)
	end, nil, true)
end
