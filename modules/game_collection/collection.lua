-- chunkname: @/assets/modules/game_collection/collection.klua

local p_opCode = AdditionalExtendedIds.Collection
local p_collectibles = {}
local p_totalAmount = 0
local p_currentAmount = 0
local p_mainWindow

function init()
	e_styler = g_styler:fork("collection")
	p_mainWindow = e_styler:createWidget("CollectionWindow", g_gameRootPanel)
	p_collectionPanel = p_mainWindow:rchild("collectionPanel")
	e_collectionProgress = p_mainWindow:rchild("collectionProgress")

	g_game.handleExtended(p_opCode, _onReceiveOpCode)
	connect(p_collectionPanel, "onDrop", onDropCollectible)
	e_guarder:connect(LocalPlayer, "onPositionChange", close)
end

function terminate()
	p_mainWindow:destroy()
	g_game.unhandleExtended(p_opCode)
end

function close()
	p_mainWindow:hide()
end

function _onReceiveOpCode(params)
	local action = params.action

	if action == "show-collection" then
		local allCollectibles = params.allCollectibles
		local collectibles = params.collectibles
		local amount = params.collectiblesAmount

		_showCollection(allCollectibles, collectibles, amount)
	elseif action == "update-collection" then
		local collectibleId = params.collectibleId
		local amount = params.amount

		_updateCollection(collectibleId, amount)
	elseif action == "update-remove-all" then
		_updateCollectionOnRemoveAll()
	end
end

function _showCollection(allCollectibles, collectibles, amount)
	p_collectionPanel:destroyChildren()

	p_collectibles = {}

	if gameutil.isDevServer() then
		e_createItems:show()
	end

	for _, config in ipairs(allCollectibles) do
		local collectibleId = config.collectibleId
		local collectionWidget = e_styler:createWidget("CollectionWidget", p_collectionPanel, collectibleId)
		local rewardImage = collectionWidget:child("rewardItemImage")

		if collectibles[config.collectibleId] then
			collectionWidget:change()
		end

		collectionWidget:setTooltip(config.name)
		rewardImage:setItemId(collectibleId)

		p_collectibles[collectibleId] = config.name
	end

	p_currentAmount = amount
	p_totalAmount = table.size(allCollectibles)

	e_collectionProgress:setPercent(p_currentAmount / p_totalAmount * 100)
	e_collectionProgress:setTooltip(string.format("%s / %s", p_currentAmount, p_totalAmount))
	p_mainWindow:raiseActivate()
end

function _updateCollection(collectibleId, amount)
	local collectibleWidget = p_collectionPanel:getChildById(collectibleId)

	if not collectibleWidget then
		return
	end

	if amount > 0 then
		collectibleWidget:change()
	else
		collectibleWidget:unchange()
	end

	p_currentAmount = p_currentAmount + amount

	e_collectionProgress:setPercent(p_currentAmount / p_totalAmount * 100)
	e_collectionProgress:setTooltip(string.format("%s / %s", p_currentAmount, p_totalAmount))
end

function _updateCollectionOnRemoveAll()
	_.each(p_collectionPanel:getChildren(), function(index, collectibleWidget)
		collectibleWidget:unchange()
	end)

	p_currentAmount = 0

	e_collectionProgress:setPercent(0)
	e_collectionProgress:setTooltip(string.format("%s / %s", p_currentAmount, p_totalAmount))
end

function onClickCollectible(self)
	if not self:isChanged() then
		return
	end

	local collectibleId = self:getId()
	local name = p_collectibles[tonumber(collectibleId)]

	if not name then
		return
	end

	local message = tr("Are you sure you want to remove %s from collection?", name)

	local function yesCallback()
		sendRemoveCollectible(collectibleId)
	end

	g_game.displayYesNoBox(message, yesCallback, nil, true)
end

function onDropCollectible(self, widget, mousePos)
	local item = widget.currentDragThing

	if not item or not item:isItem() then
		return false
	end

	local collectibleId = item:getId()
	local name = p_collectibles[collectibleId]

	if not name then
		return
	end

	local message = tr("Are you sure you want to add %s to collection?", name)

	local function yesCallback()
		sendAddCollectible(collectibleId)
	end

	g_game.displayYesNoBox(message, yesCallback, nil, true)
end

function sendRemoveCollectible(collectibleId)
	local id = tonumber(collectibleId)

	g_game.sendExtended(p_opCode, "remove-collectible", id)
end

function sendAddCollectible(collectibleId)
	local id = tonumber(collectibleId)

	g_game.sendExtended(p_opCode, "add-collectible", id)
end

function _removeAllCollectibles(self)
	local message = tr("Are you sure you want to remove all collectibles from collection?")

	local function yesCallback()
		sendRemoveAllCollectible()
	end

	g_game.displayYesNoBox(message, yesCallback, nil, true)
end

function sendRemoveAllCollectible()
	g_game.sendExtended(p_opCode, "remove-all-collectible")
end

function _createRequiredItems()
	g_game.sendExtended(p_opCode, "create-collectibles")
end
