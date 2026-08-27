-- chunkname: @/assets/modules/uilib/uicheckbox.klua

UICheckBox = extends(UIWidget, "UICheckBox")

function UICheckBox.create()
	local checkbox = UICheckBox.internalCreate()

	checkbox.mouseButton = nil

	checkbox:setFocusable(false)
	checkbox:setTextAlign(AlignmentFlag.Left)

	return checkbox
end

function UICheckBox:onClick(pos, button)
	if self.mouseButton and self.mouseButton ~= button then
		return
	end

	local checked = not self:isChecked()

	self:setChecked(checked)
	emit(self, "onClickCheck", checked)
end

function UICheckBox:onStyleApply(styleName, styleNode)
	UIWidget.onStyleApply(self, styleName, styleNode)

	for id, node in pairs(styleNode:children()) do
		local parsed = true

		if node:tag() == "left-click" then
			self.mouseButton = MouseButton.Left
		elseif node:tag() == "right-click" then
			self.mouseButton = MouseButton.Right
		else
			parsed = false
		end

		if parsed then
			node:justParsed()
		end
	end
end
