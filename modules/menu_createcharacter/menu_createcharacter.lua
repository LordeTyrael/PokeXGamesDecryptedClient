-- chunkname: @/assets/modules/menu_createcharacter/menu_createcharacter.klua

local p_worldsPopulation = {}
local p_bestWorlds = {}
local p_tutorial = false
local p_beginner = false
local _getRandomWorldByPopulation, _getRecommendedWorld

function init()
	e_menu = g_styler:fork("menu_createcharacter"):createWidget("Menu", g_rootWidget)
	e_createPanel = e_menu:child("createPanel")
	e_townAndPokemonRow = e_menu:rchild("townAndPokemonRow")
	e_nameEdit = e_menu:recursiveChild("name")
	e_worldCombo = e_menu:recursiveChild("world")
	e_sexCombo = e_menu:recursiveChild("sex")
	e_townLabel = e_menu:recursiveChild("townLabel")
	e_townCombo = e_menu:recursiveChild("town")
	e_pokeLabel = e_menu:recursiveChild("pokeLabel")
	e_pokeCombo = e_menu:recursiveChild("poke")
	e_createButton = e_menu:recursiveChild("createButton")

	e_menu:bindKeyDown("Escape", function()
		g_states:pushState("menu_characters")

		return true
	end)
	connect(e_worldCombo, "onOptionChange", onChangeSelectedWorld)
	connect(e_townCombo, "onOptionChange", onChangeSelectedTown)
	connect(e_sexCombo, "onOptionChange", function(self, text, data)
		if data == "male" then
			self:setIconSource("@FontAwesome-blackglowed-30sp-xf183")
			self:unchange()
		elseif data == "female" then
			self:setIconSource("@FontAwesome-blackglowed-30sp-xf182")
			self:change()
		else
			self:setIconSource(nil)
		end
	end)
	connect(e_pokeCombo, "onOptionChange", function(self, text, data)
		if data then
			self:setIconSource("/assets/images/pokemons/" .. data.id)
		else
			self:setIconSource(nil)
		end
	end)

	for i, poke in pairs(STARTER_POKES) do
		e_pokeCombo:addOption(string.ucnonspaces(poke.name), poke)
	end

	e_sexCombo:addOption(tr("Male"), "male")
	e_sexCombo:addOption(tr("Female"), "female")

	function e_nameEdit:validator(text)
		if text ~= "" and self:getPlaceholder() ~= "" then
			self:setPlaceholder("")
		end

		text = text:gsub("%s+", " "):trim()

		return valua:new().type("string").not_empty().match("^[a-zA-Z ]+$", tr("cannot contain special characters")).match("^[A-Z-a-z]+ ?[A-Z-a-z]* ?[A-Z-a-z]*$", tr("no more than 3 words are allowed")).len(3, 15)(text)
	end

	g_states:refreshState("menu_createcharacter")
end

function terminate()
	e_menu:destroy()
end

function enter()
	querySuggestName(false)

	if g_app.isMobile() then
		modules.menu_navbar.hide()
	else
		modules.menu_navbar.show()
	end

	updateTowns()
	updateWorldInfos()
	e_menu:on()

	return 500
end

function leave()
	g_http:cancel(e_requestId)
	g_http:cancel(e_requestNameId)
	e_menu:off()

	if modules.menu_characters.e_avatarChooserPanel then
		modules.menu_characters.e_avatarChooserPanel:off()
	end

	return 500
end

function _getRandomWorldByPopulation(populations)
	local candidates = {}

	for _, world in ipairs(p_bestWorlds) do
		if table.contains(populations, world.population) then
			table.insert(candidates, world)
		end
	end

	if table.empty(candidates) then
		return
	end

	return candidates[math.random(1, #candidates)]
end

function _getRecommendedWorld()
	return _getRandomWorldByPopulation({
		"medium",
		"high"
	}) or _getRandomWorldByPopulation({
		"low"
	}) or _getRandomWorldByPopulation({
		"veryhigh"
	})
end

function reset()
	e_pokeCombo:setCurrentIndex(math.random(1, #STARTER_POKES))
	e_nameEdit:reset()

	local recommendedWorld = _getRecommendedWorld()

	if recommendedWorld then
		e_worldCombo:setCurrentOption(recommendedWorld.name:capitalize())
	else
		e_worldCombo:setCurrentIndex(1)
	end
end

function shouldUpdateWorldInfos()
	if not e_lastWorldInfoRequest then
		return true
	end

	local now = g_clock.seconds()

	return now > e_lastWorldInfoRequest + 60
end

function updateTowns()
	local characters = g_account:getCharacters()
	local maxLevel = g_account:getMaxLevel()
	local beginner = not characters or not (#characters >= 0) or not (maxLevel >= 25)

	p_beginner = beginner

	e_townAndPokemonRow:setCustomState("beginner", beginner)
end

function updateWorldInfos()
	if e_updateWorldInfosReq then
		return true
	end

	if not shouldUpdateWorldInfos() then
		return false
	end

	e_lastWorldInfoRequest = g_clock.seconds()
	e_updateWorldInfosReq = g_http:get("/api/community/worlds", function(status)
		local success = status == HttpStatus.Ok

		if success then
			local body = g_http:getBodyFromReceivedRequest(e_updateWorldInfosReq)
			local worlds = cjson.decode(body)

			_G.WORLD_INFOS = worlds

			for i = #WORLDS, 1, -1 do
				local worldName = WORLDS[i]

				if not table.findbyfield(WORLD_INFOS, "name", worldName) then
					table.remove(WORLDS, i)
				end
			end

			for i = #WORLD_INFOS, 1, -1 do
				local world = WORLD_INFOS[i]

				if not table.contains(WORLDS, world.name) then
					table.insert(WORLDS, world.name)
				end
			end

			for _, world in ipairs(worlds) do
				local name = world.name:capitalize()

				p_worldsPopulation[name] = world.population

				if world.age == "a year ago" then
					world.years = 1
				elseif string.find(world.age, "years") then
					local age = string.gsub(world.age, " years ago", "")

					world.years = tonumber(age) or 2
				else
					world.years = 0
				end
			end

			table.sort(worlds, function(a, b)
				if a.population_size < b.population_size then
					return true
				elseif a.population_size == b.population_size then
					return a.years > b.years
				else
					return false
				end
			end)

			p_bestWorlds = worlds

			updateWorldCombo()
		end

		e_updateWorldInfosReq = nil

		emit(g_game, "onUpdateWorldInfos", success)
	end)

	return true
end

function updateWorldCombo()
	e_worldCombo:clearOptions()

	for i, world in pairs(WORLDS) do
		local text = world:capitalize()
		local population = p_worldsPopulation[text] or "low"
		local color = POPULATION_STYLES[population].color
		local shortcutText = POPULATION_STYLES[population].text

		e_worldCombo:addOption(text, world, {
			text = shortcutText,
			color = color
		})
	end

	reset()
end

function updateTownCombo(world)
	local region = world.region

	if not region then
		return
	end

	local onlyBeginnerTowns = p_tutorial and p_beginner
	local availableTowns = {}

	e_townCombo.currentRegion = region

	e_townCombo:clearOptions()

	for town in ivalues(STARTER_TOWNS) do
		local add

		if onlyBeginnerTowns then
			add = town.beginner and (region == "kanto" or town.region == region)
		else
			add = region == "kanto" or town.region == region
		end

		if add then
			table.insert(availableTowns, town)
		end
	end

	table.sort(availableTowns, function(a, b)
		local aBeginner = a.beginner
		local bBeginner = b.beginner

		if aBeginner ~= bBeginner then
			return aBeginner
		end

		if a.region ~= b.region then
			return a.region == "johto"
		end

		return a.name < b.name
	end)

	for _, town in ipairs(availableTowns) do
		e_townCombo:addOption(string.capitalize(town.name), town.name, town.shortcut)
	end
end

function onChangeSelectedTown(self, text, data)
	local town = table.findbyfield(STARTER_TOWNS, "name", data)
	local townExplanation = e_menu:rchild("townExplanation")

	if town and town.region == "kanto" then
		townExplanation:rchild("text"):setText(tr("We recommend choosing a town in Johto as your starting town for a more enjoyable experience."))
		townExplanation:show()

		return
	end

	townExplanation:rchild("text"):setText(tr("Your starter towns options are limited because you are a beginner and the selected world has a tutorial."))
	townExplanation:setVisible(p_beginner and p_tutorial)
end

function createCharacter()
	if e_createButton:isChecked() then
		return
	end

	e_createButton:check()

	local name = e_nameEdit:getText()

	if name == "" then
		name = e_nameEdit:getPlaceholder()
	end

	local credentials = {
		name = name,
		poke = e_pokeCombo:getCurrentOption().data.name,
		sex = e_sexCombo:getCurrentOption().data,
		town = e_townCombo:getCurrentOption().data,
		world = e_worldCombo:getCurrentOption().data,
		avatar = e_sexCombo:getCurrentOption().data ~= "female" and "common112" or "common111"
	}

	e_requestId = g_http:post("/api/account/createcharacter", cjson.encode(credentials), function(status, body, header)
		e_createButton:uncheck()

		if status == HttpStatus.ClientDisconnect or status == HttpStatus.OperationAborted then
			return
		end

		if status == HttpStatus.Ok then
			modules.menu_characters.setLastCharacter({
				name = credentials.name,
				world = credentials.world
			})
			g_states:pushState("menu_characters", true)
		elseif status == HttpStatus.BadRequest then
			UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", body)
		else
			UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", tr("%s (Error %d)", body, status))
		end
	end)
end

function querySuggestName(force)
	if not force and e_nameEdit:getText() ~= "" then
		return
	end

	if e_requestNameId then
		g_http:cancel(e_requestNameId)
	end

	local gender = e_sexCombo:getCurrentOption().data

	e_requestNameId = g_http:get("/api/community/suggestname/" .. gender, function(status)
		if status == HttpStatus.Ok then
			local body = g_http:getBodyFromReceivedRequest(e_requestNameId)
			local data = cjson.decode(body)

			if data and data.name then
				if e_nameEdit:getText() == "" and not force then
					e_nameEdit:setPlaceholder(data.name)
				elseif force then
					e_nameEdit:setText(data.name)
					e_nameEdit:moveCursorLineEnd()
				end
			end
		end
	end)
end

function onCustomStateChange(self, state, on)
	local height, isBeginner = 510, false

	for _state in ivalues({
		"beginner",
		"tutorial"
	}) do
		if self:hasCustomState(_state) then
			if _state == "tutorial" then
				height = height - (isBeginner and 60 or 30)
			else
				isBeginner = true
			end
		end
	end

	self.maxHeight = dpunittopixels(height .. "sp")

	local rect = self:getRect()

	emit(self, "onGeometryChange", rect, rect)

	for child in ivalues(self:getChildren()) do
		if child:hasCustomStateRegistered(state) then
			child:setCustomState(state, on)
		end
	end
end

function onChangeSelectedWorld(self, text, data)
	local world = table.findbyfield(WORLD_INFOS, "name", data)

	if not world then
		return
	end

	local tutorial = world.tutorial or false

	p_tutorial = tutorial

	e_townAndPokemonRow:setCustomState("tutorial", tutorial)
	updateTownCombo(world)

	local showRegion = world.region ~= "kanto"
	local region = e_menu:rchild("region")

	region:setText(world.region:ucnonspaces())

	local regionLabel = e_menu:rchild("regionLabel")
	local regionExplanation = e_menu:rchild("regionExplanation")

	region:setVisible(showRegion)
	regionLabel:setVisible(showRegion)
	regionExplanation:setVisible(showRegion)

	local worldExplanationLabel = e_createPanel:rchild("worldExplanation")

	worldExplanationLabel:setVisible(not world.launched)
end
