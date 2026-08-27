-- chunkname: @/assets/modules/uilib/uilabel.klua

UILabel = extends(UIWidget, "UILabel")

function UILabel.create()
	local label = UILabel.internalCreate()

	label:setPhantom(true)
	label:setFocusable(false)
	label:setClipping(true)
	label:setTextInitialResize(true)
	label:setTextAlign(AlignmentFlag.Left)

	return label
end
