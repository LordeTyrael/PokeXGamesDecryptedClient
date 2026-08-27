-- chunkname: @/assets/modules/gameui/uiconditionbar.klua

UIConditionBar = extends(UIWidget, "UIConditionBar")

function UIConditionBar.create()
	local conditionBar = UIConditionBar.internalCreate()

	conditionBar.lastCreatedIndex = 0

	return conditionBar
end

function UIConditionBar:resort()
	local sortOrder = self:isSortInverted() and SortOrder.Ascending or SortOrder.Descending

	self:sort(sortOrder, function(a, b)
		local aSortPriority = a.sortPriority or 1
		local bSortPriority = b.sortPriority or 1

		if not a.isPassive and not a:isChecked() then
			aSortPriority = 0
		end

		if not b.isPassive and not b:isChecked() then
			bSortPriority = 0
		end

		if aSortPriority == bSortPriority then
			return a.createdIndex > b.createdIndex
		else
			return aSortPriority < bSortPriority
		end
	end)
	self:updateHiddenChildren()
end

function UIConditionBar:updateHiddenChildren()
	if not self.visibleIndex or self.visibleIndex == 0 then
		return
	end

	local childCount = self:getChildCount()

	for child in ivalues(self:getChildren()) do
		if child:hasCustomStateRegistered("hiddenrect") then
			local index = child:getIndex()
			local translatedIndex = self:isSortInverted() and childCount + 1 - index or index
			local hidden = translatedIndex > self.visibleIndex

			if child:hasCustomState("hiddenrect") ~= hidden then
				child:setCustomState("hiddenrect", hidden)
			end
		end
	end
end

function UIConditionBar:setAnchoredAlign(align)
	self.anchoredAlign = align
end

function UIConditionBar:setSortInverted(inverted)
	self.sortInverted = inverted

	self:updateHiddenChildren()
end

function UIConditionBar:setVisibleIndex(visibleIndex)
	self.visibleIndex = visibleIndex

	if not visibleIndex then
		for child in ivalues(self:getChildren()) do
			if child:hasCustomStateRegistered("hiddenrect") and child:hasCustomState("hiddenrect") then
				child:setCustomState("hiddenrect", false)
			end
		end
	elseif visibleIndex > 0 then
		self:updateHiddenChildren()
	end
end

function UIConditionBar:isSortInverted()
	return toboolean(self.sortInverted)
end

function UIConditionBar:getAnchoredAlign()
	return self.anchoredAlign or "bottom"
end

function UIConditionBar:onChildAdd(child)
	self.lastCreatedIndex = self.lastCreatedIndex + 1
	child.createdIndex = self.lastCreatedIndex

	local guarder = self:createOrGetGuarder()

	guarder:readdEvent("resort", function()
		self:resort()
	end)
end
