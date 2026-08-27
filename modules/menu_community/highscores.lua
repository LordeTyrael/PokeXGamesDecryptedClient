-- chunkname: @/assets/modules/menu_community/highscores.klua

Highscores = {}

local p_maxEntries = 100
local p_medalColors = {
	"rank-gold",
	"rank-silver",
	"rank-bronze"
}
local p_loadTries, p_styler, p_highscores, p_highscoresPanel, p_highscoresContentPanel, p_highscoresScroll, p_highscoresPlayerPanel, p_highscoresFilters, p_categoryCombo, p_worldCombo, p_clanCombo

function Highscores.init()
	p_styler = g_styler:fork("highscores")
	p_highscores = p_styler:createWidget("HighscoresTab", e_navContent)
	p_highscoresPanel = p_highscores:child("highscoresPanel")
	p_highscoresPlayerPanel = p_highscores:child("highscoresPlayerPanel")
	p_highscoresContentPanel = p_highscoresPanel:child("highscoresContentPanel")
	p_highscoresScroll = p_highscoresPanel:child("highscoresScroll")
	p_highscoresFilters = p_styler:createWidget("HighscoresFilters", e_filtersPanel)
	p_categoryCombo = p_highscoresFilters:child("categoryCombo")
	p_worldCombo = p_highscoresFilters:child("worldCombo")
	p_clanCombo = p_highscoresFilters:child("clanCombo")

	connect(p_highscores, "onVisibilityChange", Highscores.onVisibilityChange)
	connect(p_highscoresContentPanel, "onChildFocusChange", function(...)
		local params = {
			...
		}

		e_guarderEvents:addEvent(function()
			Highscores.onPlayerFocusChange(unpack(params))
		end)
	end)

	for i = 1, 100 do
		local row = p_styler:createWidget("HighscoresTableContentRow", p_highscoresContentPanel)

		if i <= 3 then
			local style = {
				["$checked"] = {
					["image-color"] = colortostring(Color.fromAlias(p_medalColors[i]))
				}
			}

			row:child("position"):mergeStyle(OTMLNode.fromTable(style))
		end
	end

	Highscores.updateWorlds()
	p_categoryCombo:addOption(tr("Level"), "level")
	p_categoryCombo:addOption(tr("Nightmare Level"), "nwlevel")
	p_categoryCombo:addOption(tr("Catches"), "catches")
	p_categoryCombo:addOption(tr("Likes"), "likes")
	p_categoryCombo:addOption(tr("Official Wins"), "officialwins")
	p_categoryCombo:addOption(tr("Fishing"), "fishing")
	p_categoryCombo:addOption(tr("Engineer"), "engineer")
	p_categoryCombo:addOption(tr("Stylist"), "stylist")
	p_categoryCombo:addOption(tr("Adventurer"), "adventurer")
	p_categoryCombo:addOption(tr("Professor"), "professor")
	p_categoryCombo:addOption(tr("Pokélog Points"), "pokelogpoints")
	p_categoryCombo:addOption(tr("Achievement Points"), "achievementpoints")
	p_clanCombo:addOption(tr("All"), "all")

	local clansToIgnore = {
		"equipe",
		"trainer"
	}

	for clan in ivalues(Clans) do
		if not _.contains(clansToIgnore, clan) then
			p_clanCombo:addOption(clan:ucwords(), clan)
		end
	end
end

function Highscores.terminate()
	p_styler = nil
end

function Highscores.updateWorlds()
	p_worldCombo:clearOptions()
	p_worldCombo:addOption(tr("All"), "")

	for world in values(WORLDS) do
		p_worldCombo:addOption(world:capitalize(), world)
	end
end

function Highscores.update(info)
	p_highscoresScroll:reset()
	p_highscoresContentPanel:setLayoutUpdatesEnabled(false)

	for entryPanel in ivalues(p_highscoresContentPanel:getChildren()) do
		entryPanel:hide()
	end

	local index = 0

	for entry in ivalues(info) do
		if index > p_maxEntries then
			break
		end

		local clanFilter = p_clanCombo:getCurrentOption().data

		if clanFilter == "all" or entry.clan == clanFilter then
			index = index + 1

			local entryPanel = p_highscoresContentPanel:getChildByIndex(index)

			entryPanel:child("name"):setText(entry.name)
			entryPanel:child("world"):setText(entry.world:capitalize())
			entryPanel:child("value"):setText(entry.value)

			local position = entryPanel:child("position")

			position:setText(index <= 3 and "" or index)
			position:setChecked(index <= 3)

			local clan = entryPanel:child("clan")

			clan:setIconSource("/assets/images/clans/" .. (entry.clan or "trainer"))
			clan:setTooltip(entry.clan and entry.clan:capitalize() or tr("Trainer"))

			function clan:onDoubleClick(...)
				return emit(self:getParent(), "onDoubleClick", ...)
			end

			entryPanel.info = entry

			entryPanel:show()
		end
	end

	p_highscoresContentPanel:setLayoutUpdatesEnabled(true)
	p_highscoresPanel:on()
	p_highscoresScroll:on()
	p_highscoresPlayerPanel:on()
end

function Highscores.load(category, world, retry)
	if not retry then
		p_highscoresPanel:off()
		p_highscoresScroll:off()
		p_highscoresPlayerPanel:off()
		modules.menu_background.displayLoadMessage(tr("Loading highscores"))

		p_loadTries = 1
	else
		p_loadTries = p_loadTries + 1
	end

	cancelRequests()

	local url = "/api/community/highscores/" .. category.data .. "/" .. world
	local req

	req = g_http:get(url, function(status)
		if not p_highscores:isVisible() then
			return
		end

		if status == HttpStatus.Ok then
			local body = g_http:getBodyFromReceivedRequest(req)
			local res = cjson.decode(body)

			Highscores.update(res)
			p_highscoresPanel:rchild("value"):setText(category.text)
			modules.menu_background.hideMessage()
		elseif p_loadTries < MAX_LOAD_TRIES then
			e_guarderEvents:rescheduleEvent("load-highscores", function()
				Highscores.load(category, world, true)
			end, LOAD_REQUEST_INTERVAL)
		else
			modules.menu_background.displayStaticMessage(tr("Could not load highscores. (Error %d)", status))
		end
	end)

	table.insert(e_reqs, req)
end

function Highscores:onPlayerFocusChange(focusedChild)
	if not focusedChild or not focusedChild.info then
		p_highscoresPlayerPanel:off()

		return
	end

	local info = focusedChild.info

	local function openFunc()
		Highscores.onPlayerInfo(info.name)

		return true
	end

	p_highscoresPlayerPanel:child("name"):setText(info.name)
	p_highscoresPlayerPanel:child("avatar"):child("image"):setImageSource(gameutil.getRoundedAvatarImage(info.avatar))

	p_highscoresPlayerPanel:child("openButton").onClick = openFunc
	focusedChild.onDoubleClick = openFunc

	local clan = info.clan or tr("Trainer")
	local clanLabel = p_highscoresPlayerPanel:child("clan")

	clanLabel:setText(info.value)
	clanLabel:setTooltip(clan:capitalize())
	clanLabel:setIconSource(gameutil.getClanImage(info.clan))

	local index = focusedChild:getIndex()
	local style = {
		["$checked"] = {
			["icon-color"] = colortostring(Color.fromAlias(p_medalColors[index]))
		}
	}

	p_highscoresPlayerPanel:mergeStyle(OTMLNode.fromTable(style))
	p_highscoresPlayerPanel:setChecked(index <= 3)
	p_highscoresPlayerPanel:on()
end

function Highscores.onPlayerInfo(player)
	local function func()
		e_navPanel:child("characters"):focus()
		Characters.load(player, true, nil, true)
	end

	if g_app.isMobile() then
		e_guarderEvents:addEvent(func)
	else
		func()
	end
end

function Highscores.onVisibilityChange(widget, visible)
	if visible then
		if not p_highscoresPanel:isOn() then
			local category = p_categoryCombo:getCurrentOption()
			local world = p_worldCombo:getCurrentOption().data

			Highscores.load(category, world)
		end
	else
		e_guarderEvents:release("load-highscores")
		modules.menu_background.hideMessage(true)
	end

	p_highscoresFilters:setVisible(visible)
end

function Highscores.onComboChange()
	if not p_categoryCombo:getCurrentOption() then
		return
	end

	Highscores.load(p_categoryCombo:getCurrentOption(), p_worldCombo:getCurrentOption().data)
end
