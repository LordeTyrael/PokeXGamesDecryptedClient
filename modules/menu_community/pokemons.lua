-- chunkname: @/assets/modules/menu_community/pokemons.klua

Pokemons = {}

local p_loadTries, p_styler, p_pokemons, p_pokemonsPanel, p_pokemonsContentPanel, p_pokemonsScroll, p_searchEdit, p_pokemonsFilters, p_worldCombo, p_sortCombo, p_sortButton, p_typeCombo
local e_sortOptions = {
	{
		tr("Number"),
		"Number"
	},
	{
		tr("Alphabetical"),
		"Alphabetical"
	},
	{
		tr("Catches"),
		"Catches"
	}
}
local e_typeOptions = {
	{
		tr("Rare"),
		"Rare"
	},
	{
		tr("Normal"),
		"Normal"
	},
	{
		tr("All"),
		"All"
	}
}
local e_sortOption = e_sortOptions[1][2]
local e_sortAsc = true
local e_typeOption = e_typeOptions[1][2]
local e_info, e_currentInfo

function Pokemons.init()
	p_styler = g_styler:fork("pokemons")
	p_pokemons = p_styler:createWidget("PokemonsTab", e_navContent)
	p_pokemonsPanel = p_pokemons:child("pokemonsPanel")
	p_pokemonsContentPanel = p_pokemonsPanel:child("pokemonsContentPanel")
	p_pokemonsScroll = p_pokemonsPanel:child("pokemonsScroll")
	p_searchEdit = p_pokemonsPanel:child("searchEdit")
	p_pokemonsFilters = p_styler:createWidget("PokemonsFilters", e_filtersPanel)
	p_worldCombo = p_pokemonsFilters:child("worldCombo")
	p_sortCombo = p_pokemonsFilters:child("sortCombo")
	p_sortButton = p_pokemonsFilters:child("sortButton")
	p_typeCombo = p_pokemonsFilters:child("typeCombo")

	connect(p_pokemons, "onVisibilityChange", Pokemons.onVisibilityChange)
	Pokemons.updateWorlds()
	Pokemons.updateSortOptions()
	Pokemons.updateTypeOptions()
end

function Pokemons.terminate()
	p_styler = nil
end

function Pokemons.leave()
	return
end

function Pokemons.updateWorlds()
	p_worldCombo:clearOptions()
	p_worldCombo:addOption(tr("All"), "")

	for _, world in pairs(WORLDS) do
		p_worldCombo:addOption(world:capitalize(), world)
	end
end

function Pokemons.updateSortOptions()
	p_sortCombo:clearOptions()

	for option in values(e_sortOptions) do
		p_sortCombo:addOption(option[1], option[2])
	end

	p_sortButton:uncheck()

	e_sortAsc = true
	e_sortOption = e_sortOptions[1][2]
end

function Pokemons.updateTypeOptions()
	p_typeCombo:clearOptions()

	for typeOption in values(e_typeOptions) do
		p_typeCombo:addOption(typeOption[1], typeOption[2])
	end

	e_typeOption = e_typeOptions[1][2]
end

function Pokemons.sortInfo(info)
	local newInfo = {}

	for entry in ivalues(info) do
		local isRare = entry.rare or gameutil.isPokeRare(entry.id, entry.shiny)

		if entry.name:lower():sub(0, 4) ~= "baby" and (e_typeOption == "All" or e_typeOption == "Normal" and not isRare or e_typeOption == "Rare" and isRare) then
			newInfo[#newInfo + 1] = entry
		end
	end

	info = newInfo

	if e_sortOption ~= "Number" then
		table.sort(info, function(a, b)
			local shouldReplace = false

			if e_sortOption == "Catches" then
				if a.value > b.value then
					return false
				elseif a.value < b.value then
					shouldReplace = true
				end
			end

			return shouldReplace or a.name < b.name
		end)
	end

	if not e_sortAsc then
		local i, j = 1, #info

		while i < j do
			info[i], info[j] = info[j], info[i]
			i = i + 1
			j = j - 1
		end
	end

	return info
end

function Pokemons.update()
	if not e_info then
		return
	end

	local info = {
		unpack(e_info)
	}

	info = Pokemons.sortInfo(info)
	e_currentInfo = info

	p_pokemonsScroll:reset()
	p_pokemonsContentPanel:setLayoutUpdatesEnabled(false)

	for entryPanel in ivalues(p_pokemonsContentPanel:getChildren()) do
		entryPanel:hide()
	end

	modules.menu_background.hideMessage()

	local filterText = p_searchEdit:getText():utf8lower()

	for index, entry in ipairs(info) do
		local entryPanel = p_pokemonsContentPanel:getChildByIndex(index)

		entryPanel = entryPanel or p_styler:createWidget("PokemonsTableContentRowPlaceholder", p_pokemonsContentPanel)

		Pokemons.updatePanel(entryPanel, entry, filterText)
	end

	p_pokemonsContentPanel:setLayoutUpdatesEnabled(true)
	p_pokemonsPanel:on()
end

function Pokemons.updatePanel(panel, info, filterText)
	panel.info = info

	panel:setVisible(info.name:find(filterText, nil, true))
	panel:resetFirstDraw()
end

function Pokemons:updatePanelInfo(info)
	local pokeImage, isRare = gameutil.getPokeImage(info.id, info.shiny)

	self:setText(info.name:ucnonspaces())
	self:setIconSource(pokeImage)
	self:setOn(isRare or info.rare)
	self:child("number"):setText(string.format("#%.3d", info.id))
	self:child("catches"):setText(tr(info.value))
end

function Pokemons.load(world, retry)
	if not retry then
		p_pokemonsPanel:off()
		modules.menu_background.displayLoadMessage(tr("Loading catches"))

		p_loadTries = 1
	else
		p_loadTries = p_loadTries + 1
	end

	cancelRequests()

	local url = "/api/community/pokemons/" .. world
	local req

	req = g_http:get(url, function(status)
		if not p_pokemons:isVisible() then
			return
		end

		if status == HttpStatus.Ok then
			local body = g_http:getBodyFromReceivedRequest(req)
			local res = cjson.decode(body)

			e_info = res

			Pokemons.update()
		elseif p_loadTries < MAX_LOAD_TRIES then
			e_guarderEvents:rescheduleEvent("load-pokemons", function()
				Pokemons.load(world, true)
			end, LOAD_REQUEST_INTERVAL)
		else
			modules.menu_background.displayStaticMessage(tr("Could not load catches. (Error %d)", status))
		end
	end)

	table.insert(e_reqs, req)
end

function Pokemons:onFirstDraw()
	p_pokemonsContentPanel:setLayoutUpdatesEnabled(false)
	self:mergeStyle(p_styler:getStyle("PokemonsTableContentRow"))
	self:setLayoutType("anchor")
	self:setLayoutUpdatesEnabled(false)

	local dummyRow = p_styler:createWidget("PokemonsTableContentRow")

	dummyRow:getLayout():disableUpdates()

	for child in ivalues(dummyRow:getChildren()) do
		child:setParent(self, true)
	end

	dummyRow:destroy()
	disconnect(self, "onFirstDraw")
	connect(self, "onFirstDraw", Pokemons.onRedraw)
	Pokemons.updatePanelInfo(self, self.info)
	self:setLayoutUpdatesEnabled(true)
	p_pokemonsContentPanel:setLayoutUpdatesEnabled(true)
end

function Pokemons:onRedraw()
	Pokemons.updatePanelInfo(self, self.info)
end

function Pokemons.onVisibilityChange(widget, visible)
	if visible then
		if not p_pokemonsPanel:isOn() then
			local world = p_worldCombo:getCurrentOption().data

			Pokemons.load(world)
		end
	else
		e_guarderEvents:release("load-pokemons")
		e_guarderEvents:release("update-pokemons")
		modules.menu_background.hideMessage(true)
	end

	p_pokemonsFilters:setVisible(visible)
end

function Pokemons:onWorldComboChange()
	if not self:getCurrentOption() then
		return
	end

	Pokemons.load(self:getCurrentOption().data)
end

function Pokemons.onSortComboChange()
	if not p_sortCombo:getCurrentOption() then
		return
	end

	e_sortOption = p_sortCombo:getCurrentOption().data

	Pokemons.update()
end

function Pokemons:onSortButtonClick()
	self:setChecked(not self:isChecked())

	e_sortAsc = not self:isChecked()

	Pokemons.update()
end

function Pokemons.onTypeComboChange()
	if not p_typeCombo:getCurrentOption() then
		return
	end

	e_typeOption = p_typeCombo:getCurrentOption().data

	Pokemons.update()
end

function Pokemons:onFilterChange(text)
	if not e_currentInfo then
		return
	end

	text = text:utf8lower()

	for index, entry in ipairs(e_currentInfo) do
		local entryPanel = p_pokemonsContentPanel:getChildByIndex(index)

		if entryPanel then
			entryPanel:setVisible(entry.name:find(text, nil, true))
		end
	end
end
