-- chunkname: @/assets/modules/gameui/uiexpandablemenu.klua

UIExpandableMenu = extends(UIButton, "UIExpandableMenu")

function UIExpandableMenu.create()
	local expandableMenu = UIExpandableMenu.internalCreate()

	expandableMenu.orientation = "leftRight"
	expandableMenu.expandDuration = 50
	expandableMenu.retractDuration = 50
	expandableMenu.growPanel = false
	expandableMenu.expandablePanels = {}

	return expandableMenu
end

function UIExpandableMenu:getClassName()
	return "UIExpandableMenu"
end

function UIExpandableMenu:onStyleApply(styleName, styleNode)
	UIWidget.onStyleApply(self, styleName, styleNode)

	for id, node in pairs(styleNode:children()) do
		local parsed = true

		if node:tag() == "orientation" then
			self.orientation = node:valueString()
		elseif node:tag() == "expand-duration" then
			self.expandDuration = node:valueNumber()
		elseif node:tag() == "retract-duration" then
			self.retractDuration = node:valueNumber()
		elseif node:tag() == "maximum-expand-duration" then
			self.maximumExpandDuration = node:valueNumber()
		elseif node:tag() == "maximum-retract-duration" then
			self.maximumRetractDuration = node:valueNumber()
		elseif node:tag() == "expandable-panels" then
			local panels = string.split(node:valueString(), "\n")
			local guarder = self:createOrGetGuarder()

			for _, panel in ipairs(panels) do
				guarder:addEvent(function()
					local parent = self:getParent()

					if parent then
						if panel == "parent" then
							self:addExpandablePanel(parent)
						else
							self:addExpandablePanel(parent:getChildById(panel))
						end
					end
				end)
			end
		elseif node:tag() == "grow-panel" then
			self.growPanel = node:valueBoolean()
		else
			parsed = false
		end

		if parsed then
			node:justParsed()
		end
	end
end

function UIExpandableMenu:setup()
	if self.setupDone then
		return
	end

	for _, panel in ipairs(self.expandablePanels) do
		for _, child in ipairs(panel:getChildren()) do
			connect(child, "onEnabledChange", function(widget, enabled)
				if not self:isChecked() then
					return
				end

				panel:cancelTransitions()

				if enabled then
					if self.orientation == "topBottom" or self.orientation == "bottomTop" then
						panel:applyTransition("height", panel:getHeight() + widget:getHeight() + layoutSpacing, self.expandDuration .. "ms linear")
					else
						panel:applyTransition("width", panel:getWidth() + widget:getWidth() + layoutSpacing, self.expandDuration .. "ms linear")
					end

					widget:setVisible(true)
					widget:applyTransition("opacity", 1, self.expandDuration .. "ms linear")
				else
					if self.orientation == "topBottom" or self.orientation == "bottomTop" then
						panel:applyTransition("height", panel:getHeight() - widget:getHeight() + layoutSpacing, self.retractDuration .. "ms linear")
					else
						panel:applyTransition("width", panel:getWidth() - widget:getWidth() + layoutSpacing, self.retractDuration .. "ms linear")
					end

					widget:applyTransition("visible", false, self.retractDuration .. "ms linear")
					widget:applyTransition("opacity", 0, self.retractDuration .. "ms linear")
				end
			end)
		end
	end

	self.setupDone = true
end

function UIExpandableMenu:toggle()
	print("toggle", self.orientation)

	if self:isExpanded() then
		self:retract()
	else
		self:expand()
	end
end

function UIExpandableMenu:expand()
	if table.empty(self.expandablePanels) then
		return
	end

	for _, panel in ipairs(self.expandablePanels) do
		local children = panel:getChildren()
		local layoutSpacing = 0

		if panel:getLayout():isUIFlowLayout() then
			if self.orientation == "topBottom" or self.orientation == "bottomTop" then
				layoutSpacing = panel:getLayout():getSpacing().y
			else
				layoutSpacing = panel:getLayout():getSpacing().x
			end
		elseif panel:getLayout():isUIHorizontalLayout() or panel:getLayout():isUIVerticalLayout() then
			layoutSpacing = panel:getLayout():getSpacing()
		end

		local childrenSize = 0

		for i = #children, 1, -1 do
			if not children[i]:isEnabled() then
				children[i]:setVisible(false)
				table.remove(children, i)
			else
				children[i]:setOpacity(0)

				local childSize

				if self.orientation == "topBottom" or self.orientation == "bottomTop" then
					childSize = children[i]:getHeight()
				else
					childSize = children[i]:getWidth()
				end

				childrenSize = childrenSize + childSize + layoutSpacing
			end
		end

		print("panel " .. panel:getId() .. " should be resized to " .. childrenSize)

		local nchildren = #children
		local expandDuration = nchildren * self.expandDuration

		if self.maximumExpandDuration then
			expandDuration = math.clamp(expandDuration, 1, self.maximumExpandDuration)
		end

		if not table.empty(children) then
			panel:cancelTransitions()

			if self.orientation == "topBottom" or self.orientation == "bottomTop" then
				if self.growPanel then
					panel:applyTransition("height", childrenSize, expandDuration .. "ms linear")
				else
					panel:setHeight(childrenSize)
				end
			elseif self.growPanel then
				panel:applyTransition("width", childrenSize, expandDuration .. "ms linear")
			else
				panel:setWidth(childrenSize)
			end
		end

		self:setChecked(true)
		panel:show()

		for k, child in ipairs(children) do
			local transitionDelay

			if self.orientation == "rightLeft" or self.orientation == "bottomTop" then
				transitionDelay = (nchildren - k) * expandDuration / nchildren
				transitionDelay = transitionDelay > 0 and transitionDelay or 1
			else
				transitionDelay = (k - 1) * expandDuration / nchildren
				transitionDelay = transitionDelay > 0 and transitionDelay or 1
			end

			child:cancelTransitions()
			child:applyTransition("visible", true, transitionDelay .. "ms linear")
			child:applyTransition("opacity", 1, transitionDelay .. "ms," .. expandDuration / nchildren .. "ms linear")
		end
	end
end

function UIExpandableMenu:retract()
	if table.empty(self.expandablePanels) then
		return
	end

	for _, panel in ipairs(self.expandablePanels) do
		local children = panel:getChildren()
		local layoutSpacing = 0

		if panel:getLayout():isUIFlowLayout() then
			if self.orientation == "topBottom" or self.orientation == "bottomTop" then
				layoutSpacing = panel:getLayout():getSpacing().y
			else
				layoutSpacing = panel:getLayout():getSpacing().x
			end
		elseif panel:getLayout():isUIHorizontalLayout() or panel:getLayout():isUIVerticalLayout() then
			layoutSpacing = panel:getLayout():getSpacing()
		end

		local childrenSize = 0

		for i = #children, 1, -1 do
			if not children[i]:isEnabled() or children[i]:getOpacity() == 0 then
				children[i]:setVisible(false)
				children[i]:cancelTransitions()
				table.remove(children, i)
			else
				local childSize

				if self.orientation == "topBottom" or self.orientation == "bottomTop" then
					childSize = children[i]:getHeight()
				else
					childSize = children[i]:getWidth()
				end

				children[i]:setVisible(true)

				childrenSize = childrenSize + childSize + layoutSpacing
			end
		end

		local nchildren = #children
		local retractDuration = nchildren * self.retractDuration

		if self.maximumRetractDuration then
			retractDuration = math.clamp(retractDuration, 1, self.maximumRetractDuration)
		end

		self:setChecked(false)

		for k, child in ipairs(children) do
			if self.orientation == "rightLeft" or self.orientation == "bottomTop" then
				local transitionDelay = (k - 1) * retractDuration / nchildren

				transitionDelay = transitionDelay > 0 and transitionDelay or 1

				child:applyTransition("visible", false, transitionDelay .. "ms linear")
				child:applyTransition("opacity", 0, transitionDelay .. "ms," .. retractDuration / nchildren .. "ms linear")
			else
				child:applyTransition("opacity", 0, (nchildren - k) * retractDuration / nchildren .. "ms," .. retractDuration / nchildren .. "ms linear")
			end
		end

		panel:applyTransition("visible", false, retractDuration .. "ms linear")

		if self.growPanel then
			if self.orientation == "topBottom" or self.orientation == "bottomTop" then
				panel:applyTransition("height", 0, retractDuration .. "ms linear")
			else
				panel:applyTransition("width", 0, retractDuration .. "ms linear")
			end
		elseif self.orientation == "topBottom" or self.orientation == "bottomTop" then
			panel:setHeight(0)
		else
			panel:setWidth(0)
		end
	end
end

function UIExpandableMenu:addExpandablePanel(panel)
	table.insert(self.expandablePanels, panel)
end

function UIExpandableMenu:clearExpandablePanels()
	self.expandablePanels = nil
end

function UIExpandableMenu:setOrientation(orientation)
	self.orientation = orientation
end

function UIExpandableMenu:getOrientation()
	return self.orientation
end

function UIExpandableMenu:isExpanded()
	return self:isChecked()
end
