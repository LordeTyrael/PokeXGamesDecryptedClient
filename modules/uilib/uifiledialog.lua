-- chunkname: @/assets/modules/uilib/uifiledialog.klua

UIFileDialog = extends(UIWindow, "UIFileDialog")

function UIFileDialog.create()
	local filedialog = UIFileDialog.internalCreate()

	return filedialog
end

function UIFileDialog.getOpenFilename(callback)
	local filedialog = g_rootStyler:createWidget("FileDialog", g_rootWidget)

	filedialog.type = "open"

	filedialog:setText(tr("Open"))
	filedialog.okButton:setText(tr("Open"))
	filedialog:setCallback(callback)
	filedialog:updateFiles()

	return filedialog
end

function UIFileDialog.getSaveFilename(callback)
	local filedialog = g_rootStyler:createWidget("FileDialog", g_rootWidget)

	filedialog.type = "save"

	filedialog:setText(tr("Save"))
	filedialog.okButton:setText(tr("Save"))
	filedialog:setCallback(callback)
	filedialog:updateFiles()

	return filedialog
end

function UIFileDialog:onSetup()
	self.directory = self:getChildById("directory")
	self.backButton = self:getChildById("back")
	self.files = self:getChildById("files")
	self.okButton = self:getChildById("ok")
	self.cancelButton = self:getChildById("cancel")

	self.files:setSortFunction(function(a, b)
		if a.isDirectory and not b.isDirectory then
			return true
		elseif not a.isDirectory and b.isDirectory then
			return false
		else
			return a:getText() < b:getText()
		end
	end)
	self:bindKeyPress("Up", function()
		self.files:focusPreviousChild(FocusReason.Keyboard, true)
	end)
	self:bindKeyPress("Down", function()
		self.files:focusNextChild(FocusReason.Keyboard, true)
	end)
	self.directory:setText("/assets/")
	connect(self.directory, "onTextChange", function()
		self:updateFiles()
	end)
	connect(self.files, "onChildFocusChange", function()
		self:updateSelectedFile()
	end)
	connect(self.backButton, "onClick", function()
		self:backPath()
	end)
end

function UIFileDialog:onDestroy()
	if self.confirmBox then
		self.confirmBox:destroy()
	end
end

function UIFileDialog:setCallback(callback)
	function self:internalCallback()
		local filename, displayConfirm = self:getFileName()
		local selectedNameList = string.split(filename, "/")
		local selectedName = selectedNameList[#selectedNameList]

		if self.selectDirectory then
			filename = filename .. "/"
		end

		if displayConfirm and not self.confirmBox then
			self.confirmBox = UIInputBox.create(tr("Save File"), function()
				self.confirmBox = nil

				callback(filename, selectedName)
				self:destroy()
			end, function()
				self.confirmBox = nil
			end)

			self.confirmBox:addLabel(tr("The file already exists.\nDo you want to replace it?"))
			self.confirmBox:display(tr("Yes"), tr("No"))

			return
		elseif not self.confirmBox then
			callback(filename, selectedName)
			self:destroy()
		end
	end
end

function UIFileDialog:setFixedDirectory(directory)
	self.directory:setText(directory)
	self.backButton:setEnabled(false)

	if self.type == "open" then
		self.directory:setEditable(false)
	end
end

function UIFileDialog:setSelectDirectory(selectDirectory)
	self.selectDirectory = selectDirectory

	self:updateSelectedFile()
end

function UIFileDialog:setSelected(text)
	local children = self.files:getChildren()

	for i = 1, #children do
		if text == children[i]:getText() then
			if not children[i]:isFocused() then
				self.files:focusChild(children[i])
			end

			break
		end
	end
end

function UIFileDialog:getFileName()
	local directory = self.directory:getText()

	if self.type == "open" then
		if not self.selectDirectory and not g_resources.fileExists(directory) then
			return "", false
		elseif self.selectDirectory and not g_resources.directoryExists(directory) then
			return "", false
		end
	elseif self.type == "save" then
		if not self.selectDirectory and g_resources.fileExists(directory) then
			return directory, true
		elseif self.selectDirectory and g_resources.directoryExists(directory) then
			return directory, true
		elseif not self.selectDirectory and g_resources.directoryExists(directory) then
			return "", false
		end
	end

	return directory, false
end

function UIFileDialog:enterPath(path)
	self.directory:setText(path)
end

function UIFileDialog:backPath()
	self.directory:setText(g_resources.getPreviousPath(self.currentDirectory))
end

function UIFileDialog:updateSelectedFile()
	if self.updatingFiles then
		return
	end

	local focus = self.files:getFocusedChild()

	if focus and (not self.selectDirectory and not focus.isDirectory or self.selectDirectory and focus.isDirectory) then
		self.directory:setText(self.currentDirectory .. focus:getText())
	end
end

function UIFileDialog:updateFiles()
	if self.updatingFiles then
		return
	end

	self.updatingFiles = true

	local currentDirectory = g_resources.getFileDirectory(self.directory:getText())

	if self.currentDirectory == currentDirectory or not g_resources.directoryExists(currentDirectory) then
		self.updatingFiles = false

		return
	else
		self.currentDirectory = currentDirectory
	end

	local files = g_resources.listDirectoryFiles(currentDirectory)

	self.files:destroyChildren()

	for i = 1, #files do
		local fullPath = currentDirectory .. files[i]
		local isDirectory = g_resources.directoryExists(fullPath)
		local label = self:getStyler():createWidget(isDirectory and "FolderListLabel" or "FileListLabel", self.files)

		label.fullPath = fullPath
		label.isDirectory = isDirectory

		if isDirectory then
			label.fullPath = label.fullPath .. "/"
		end

		label:setText(files[i])
		connect(label, "onDoubleClick", function(label, mousePos, mouseButton, clickCount)
			if label.isDirectory and not self.selectDirectory then
				self:enterPath(label.fullPath)
			else
				self:internalCallback()
			end

			return true
		end)
	end

	self.files:focusChild(nil)

	self.updatingFiles = false

	local firstChild = self.files:getChildByIndex(1)

	if firstChild then
		self.files:focusChild(firstChild)
	end
end
