-- chunkname: @/assets/modules/gamelib/item.klua

local ignoredAttributes = {
	[AttributesIds.DisplacementX] = true,
	[AttributesIds.DisplacementY] = true,
	[AttributesIds.AttachmentDevice] = true
}

function Item:onSetExtended(attributes)
	for _, attribute in ipairs(attributes) do
		if ignoredAttributes[attribute] then
			-- block empty
		elseif attribute == AttributesIds.Opacity then
			local opacity = self:getAttrOpacity()

			self:setOpacity(opacity)
		elseif attribute == AttributesIds.Visual then
			local visualId = self:getVisual()

			self:setVisualId(visualId)
		else
			lError("unknown extended attribute: %s", attribute)
		end
	end
end

function Item:hasAttrOpacity()
	return self:hasAttr(AttributesIds.Opacity)
end

function Item:getAttrOpacity()
	return self:getAttrNumber(AttributesIds.Opacity)
end

function Item:hasVisual()
	return self:hasAttr(AttributesIds.Visual)
end

function Item:getVisual()
	return self:getAttrNumber(AttributesIds.Visual)
end

function Item:hasAttachmentDevice()
	return self:getAttrBool(AttributesIds.AttachmentDevice)
end
