-- chunkname: @/assets/modules/uilib/uiwheel.klua

UIWheel = extends(UIWidget, "UIWheel")

function UIWheel.create()
	local wheel = UIWheel.internalCreate()

	wheel.options = {}
	wheel.currentIndex = -1

	return wheel
end

function UIWheel:onStyleApply(styleName, styleNode)
	UIWidget.onStyleApply(self, styleName, styleNode)

	for node in values(styleNode:children()) do
		local parsed = true

		if node:tag() == "options" then
			for cId, cNode in pairs(node:children()) do
				local tag = cNode:tag()

				cNode:justParsed()

				if tag and tag ~= "" then
					local angles = string.explode(cNode:valueString(), " ")

					self:addOption(tag, {
						min = tonumber(angles[1]),
						max = tonumber(angles[2])
					})
				else
					self:addOption(cNode:valueString())
				end
			end
		elseif node:tag() == "data" then
			for cId, cNode in pairs(node:children()) do
				local option = self.options[cId]

				if option then
					option.data = cNode:valueString()
				end
			end
		else
			parsed = false
		end

		if parsed then
			node:justParsed()
		end
	end
end

function UIWheel:addOption(data, angle)
	for i = 1, #self.options + 1 do
		if not self.options[i] then
			table.insert(self.options, i, {
				data = data,
				angle = angle
			})

			if i == 1 then
				self:setCurrentIndex(i)
			end

			return i
		end
	end
end

function UIWheel:setCurrentIndex(index, userEdit)
	if index >= 1 and index <= #self.options then
		local v = self.options[index]
		local lastIndex = self.currentIndex

		self.currentIndex = index

		emit(self, "onOptionChange", v.data, lastIndex)

		if userEdit then
			emit(self, "onOptionEdit", v.data, lastIndex)
		end
	end
end

function UIWheel:selectNextOption(rotate)
	if #self.options > 1 then
		if rotate and self.currentIndex == #self.options then
			self:setCurrentIndex(1, false)

			return
		end

		self:setCurrentIndex(self.currentIndex + 1, false)
	end
end

function UIWheel:selectPreviousOption(rotate)
	if #self.options > 1 then
		if rotate and self.currentIndex == 1 then
			self:setCurrentIndex(#self.options, false)

			return
		end

		self:setCurrentIndex(self.currentIndex - 1, false)
	end
end

function UIWheel:onMouseDown(mousePos)
	local centerPos = {
		x = self:getX() + self:getWidth() * 0.5,
		y = self:getY() + self:getHeight() * 0.5
	}
	local angle = math.round(math.getAngleBetweenPoints(mousePos.x, mousePos.y, centerPos.x, centerPos.y))
	local selectedOption

	for i = 1, #self.options do
		local option = self.options[i]

		if option.angle then
			local minAngle = option.angle.min
			local maxAngle = option.angle.max

			if maxAngle < minAngle then
				if angle <= maxAngle or minAngle <= angle then
					self:setCurrentIndex(i, true)

					break
				end
			elseif minAngle <= angle and angle <= maxAngle then
				self:setCurrentIndex(i, true)

				break
			end
		end
	end

	return true
end
