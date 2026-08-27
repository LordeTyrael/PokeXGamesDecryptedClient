-- chunkname: @/assets/modules/game_outfit/outfit_collection.klua

collectionFunc = {}

local p_outfitList

function collectionFunc.init()
	p_collectionWindow = e_styler:createWidget("OutfitCollectionWindow", g_gameRootPanel)

	e_guarder:acquire(p_collectionWindow)
end

function collectionFunc.terminate()
	return
end

function collectionFunc.executeAction(outfitList)
	p_outfitList = outfitList

	collectionFunc.loadPage(0)
	collectionFunc.showUp()
end

function collectionFunc.showUp()
	p_collectionWindow:focus()
	p_collectionWindow:raise()
	p_collectionWindow:show()
end

function collectionFunc.hide()
	p_collectionWindow:hide()
end

function collectionFunc.loadPage(pageNumber)
	local outfitsPanels = p_collectionWindow:getChildById("outfitPanelGrid"):getChildren()
	local startOutfitIndex = #outfitsPanels * pageNumber

	p_collectionWindow:getChildById("pageNumber"):setText(pageNumber + 1)

	for i = 1, #outfitsPanels do
		local outfitIndex = startOutfitIndex + i
		local outfit = p_outfitList[outfitIndex]
		local outfitFromPanel = outfitsPanels[i]

		if outfit then
			outfitFromPanel:setVisible(true)
			outfitFromPanel:getChildById("outfit"):setTooltip(outfit.name)
			outfitFromPanel:getChildById("outfit"):setOutfit(outfit.outfit)
			outfitFromPanel:getChildById("statusHexagonCover"):setEnabled(outfit.status)
		else
			outfitFromPanel:setVisible(false)
		end
	end
end

function collectionFunc.pressPrevPageButton()
	local outfitsPerPage = p_collectionWindow:getChildById("outfitPanelGrid"):getChildCount()
	local currentPage = tonumber(p_collectionWindow:getChildById("pageNumber"):getText()) - 1

	if currentPage > 0 then
		collectionFunc.loadPage(currentPage - 1)
	else
		collectionFunc.loadPage(math.floor((#p_outfitList - 1) / outfitsPerPage))
	end
end

function collectionFunc.pressNextPageButton()
	local outfitsPerPage = p_collectionWindow:getChildById("outfitPanelGrid"):getChildCount()
	local currentPage = tonumber(p_collectionWindow:getChildById("pageNumber"):getText()) - 1

	if currentPage < math.floor((#p_outfitList - 1) / outfitsPerPage) then
		collectionFunc.loadPage(currentPage + 1)
	else
		collectionFunc.loadPage(0)
	end
end
