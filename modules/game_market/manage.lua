-- chunkname: @/assets/modules/game_market/manage.klua

local p_managePanel, p_addActionButton, p_sendActionsButton, p_actionComboBox, p_categories, p_marketCategories, p_pokemonTiers, p_valueLineEdit, p_actionsPanel
local actionTypes = {
	{
		data = "remove",
		text = tr("Remove")
	},
	{
		data = "block",
		text = tr("Block")
	}
}
local categories = {
	{
		data = "items",
		text = tr("Item")
	},
	{
		data = "pokemons",
		text = tr("Pokémon")
	},
	{
		data = "categories",
		text = tr("Category"),
		allowedActions = {
			"remove"
		}
	},
	{
		data = "players",
		text = tr("Player"),
		allowedActions = {
			"remove"
		}
	},
	{
		data = "tiers",
		text = tr("Pokémon Tiers")
	}
}
local p_actions = {}

function initManagePanel(tabBar)
	e_styler:import("manage")

	p_managePanel = e_styler:createWidget("ManagePanel", tabBar:getContentWidget())
	p_addActionButton = p_managePanel:rchild("addAction")
	p_sendActionsButton = p_managePanel:rchild("sendActions")
	p_actionComboBox = p_managePanel:rchild("actionComboBox")
	p_categories = p_managePanel:rchild("categories")
	p_marketCategories = p_managePanel:rchild("marketCategories")
	p_pokemonTiers = p_managePanel:rchild("pokemonTiers")
	p_valueLineEdit = p_managePanel:rchild("value")
	p_actionsPanel = p_managePanel:rchild("actionsPanel")

	for action in ivalues(actionTypes) do
		p_actionComboBox:addOption(action.text, action.data)
	end

	local currentAction = p_actionComboBox:getCurrentOption().data

	for category in ivalues(categories) do
		if not category.allowedActions or table.find(category.allowedActions, currentAction) then
			p_categories:addOption(category.text, category.data)
		end
	end

	p_valueLineEdit:bindKeyPress("Enter", addAction)
	p_valueLineEdit:bindKeyPress("NumpadEnter", addAction)
	connect(p_actionComboBox, "onOptionChange", onChangeManageAction)
	connect(p_categories, "onOptionChange", onChangeManageCategory)
end

function addAction()
	local action = p_actionComboBox:getCurrentOption().data
	local category = p_categories:getCurrentOption().data
	local value

	if category == "categories" then
		value = p_marketCategories:getCurrentOption().text
	elseif category == "tiers" then
		value = p_pokemonTiers:getCurrentOption().text
	else
		value = p_valueLineEdit:getText():utf8lower()

		p_valueLineEdit:clearText()
	end

	if category == "items" then
		value = tonumber(value)
	end

	if not value then
		return
	end

	table.insert(p_actions, {
		action = action,
		category = category,
		value = value
	})
	updateActions()
end

function sendActions()
	local finalActions = {}
	local toRemoveActions = {}

	for index, action in ipairs(p_actions) do
		local categoryActions = finalActions[action.action]

		if not categoryActions then
			categoryActions = {}
			finalActions[action.action] = categoryActions
		end

		local actions = categoryActions[action.category]

		if not actions then
			actions = {}
			categoryActions[action.category] = actions
		end

		if action.action == "remove" then
			table.insert(toRemoveActions, index)
		end

		table.insert(actions, action.value)
	end

	for i = #toRemoveActions, 1, -1 do
		table.remove(p_actions, toRemoveActions[i])
	end

	g_game.sendExtended(e_opcode, "manageAction", finalActions)
	updateActions()
end

function removeAction(self)
	local index = self:getIndex()

	table.remove(p_actions, index)
	updateActions()
end

function updateActions()
	p_actionsPanel:destroyChildren()

	for action in ivalues(p_actions) do
		local actionLabel = e_styler:createWidget("ActionListLabel", p_actionsPanel)

		actionLabel:setText(string.format("%s %s %s", action.action, action.category, action.value):ucnonspaces())
	end
end

function updateManageCategories(categories)
	p_marketCategories:clearOptions()
	_.each(categories, function(i, c)
		if c ~= "All" then
			p_marketCategories:addOption(c)
		end
	end)
end

function updateManagePokemonTiers(pokemonTiers)
	local tiers = {}

	for tier, value in pairs(pokemonTiers) do
		table.insert(tiers, {
			tier = tier,
			value = value
		})
	end

	table.sort(tiers, function(a, b)
		return a.value < b.value
	end)
	p_pokemonTiers:clearOptions()

	for tier in ivalues(tiers) do
		p_pokemonTiers:addOption(tier.tier)
	end
end

function updateCurrentManageActions(actions)
	if not actions then
		return
	end

	p_actions = {}

	for id in ivalues(actions.items) do
		table.insert(p_actions, {
			category = "items",
			action = "block",
			value = id
		})
	end

	for name in ivalues(actions.pokemons) do
		table.insert(p_actions, {
			category = "pokemons",
			action = "block",
			value = name
		})
	end

	for tier in ivalues(actions.tiers) do
		table.insert(p_actions, {
			category = "tiers",
			action = "block",
			value = tier
		})
	end

	updateActions()
end

function onChangeManageAction(self, text, data)
	p_categories:clearOptions()

	for category in ivalues(categories) do
		if not category.allowedActions or table.find(category.allowedActions, data) then
			p_categories:addOption(category.text, category.data)
		end
	end
end

function onChangeManageCategory(self, text, data)
	local showMarketCategories = data == "categories"
	local showPokemonTiers = data == "tiers"

	p_marketCategories:setVisible(showMarketCategories)
	p_pokemonTiers:setVisible(showPokemonTiers)
	p_valueLineEdit:setVisible(not showMarketCategories and not showPokemonTiers)
end
