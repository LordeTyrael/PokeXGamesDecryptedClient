-- chunkname: @/assets/modules/uilib/uifilemanager.klua

UIFileManager = extends(UIWidget, "UIFileManager")

function UIFileManager.create()
	local fileManager = UIFileManager.internalCreate()

	return fileManager
end

local function onListChildFocusChange(self, focused, oldFocused, reason)
	local currentFile, lastFile

	if focused then
		currentFile = g_resources.guessFileName(self:getParent().directory .. focused:getText(), self:getParent().extension)
	end

	if oldFocused then
		lastFile = g_resources.guessFileName(self:getParent().directory .. oldFocused:getText(), self:getParent().extension)
	end

	emit(self:getParent(), "onFileChanged", currentFile, lastFile)
end

function UIFileManager:onSetup()
	self.list = self:getChildById("list")

	self:refresh()
end

function UIFileManager:onStyleApply(styleName, styleNode)
	UIWidget.onStyleApply(self, styleName, styleNode)

	for id, node in pairs(styleNode:children()) do
		local parsed = true

		if node:tag() == "directory" then
			self.directory = node:valueString()
		elseif node:tag() == "extension" then
			self.extension = node:valueString()
		else
			parsed = false
		end

		if parsed then
			node:justParsed()
		end
	end
end

function UIFileManager:refresh()
	local currentFile = self:getCurrentFile()
	local focusedChild

	disconnect(self.list, "onChildFocusChange", onListChildFocusChange)
	self.list:destroyChildren()

	local files = g_resources.listDirectoryFiles(self.directory)

	for i, file in pairs(files) do
		if not self.extension or g_resources.isFileType(file, self.extension) then
			local label = self:getStyler():createWidget("TextListLabel", self.list)

			label:setText(file)

			if not focusedChild or file == currentFile then
				focusedChild = label
			end
		end
	end

	connect(self.list, "onChildFocusChange", onListChildFocusChange)

	if focusedChild then
		focusedChild:focus()
	end
end

function UIFileManager:getCurrentFile()
	local focusedChild = self.list:getFocusedChild()

	if focusedChild then
		return g_resources.guessFileName(self.directory .. focusedChild:getText(), self.extension)
	end

	return ""
end

function UIFileManager:onFileChanged(currentFile, lastFile)
	local focusedChild = self.list:getFocusedChild()

	if focusedChild then
		currentFile = focusedChild:getText()
		focusedChild = nil
	end
end
