-- chunkname: @/assets/modules/uilib/uihtml.klua

if UIHtml then
	function UIHtml:onStyleApply(styleName, styleNode)
		UIWidget.onStyleApply(self, styleName, styleNode)

		for id, node in pairs(styleNode:children()) do
			local parsed = true

			if node:tag() == "loading-image-source" then
				self.loadingImageSource = node:valueString()
			else
				parsed = false
			end

			if parsed then
				node:justParsed()
			end
		end
	end

	function UIHtml:onLoadUrlImage(url)
		local function startCallback()
			if self.loadingImageSource then
				self:setUrlImagePath(url, self.loadingImageSource)
			end
		end

		local function finishCallback(filename, error, cached)
			if error then
				emit(self, "onLoadUrlImageError", url, filename, error)
			else
				self:setUrlImagePath(url, filename, not cached)
			end
		end

		downloadImage(url, startCallback, finishCallback)
	end
end
