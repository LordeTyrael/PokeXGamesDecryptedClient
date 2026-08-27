-- chunkname: @/assets/modules/game_mentoring/mentoring.klua

local p_mentoringWindow, p_mentoringWindowBody, p_recruitWindow
local p_opCode = AdditionalExtendedIds.Mentoring
local p_msgBox, p_dragCooldown, p_studentPopup
local p_draggingStudent = false
local p_isTrackingMouse = false

s_allowReceiveNotifications = false
Elements = {
	fairy = 22,
	neutral = 21,
	dark = 19,
	steel = 18,
	dragon = 15,
	ghost = 14,
	rock = 13,
	bug = 12,
	psychic = 11,
	flying = 10,
	ground = 9,
	poison = 8,
	fighting = 7,
	ice = 6,
	electric = 5,
	grass = 4,
	water = 3,
	fire = 2,
	normal = 1
}

function init()
	g_game.handleExtended(p_opCode, onReceiveOpCode)

	e_styler = g_styler:fork("mentoring")

	e_styler:import("recruit")
	e_styler:import("student")
	e_styler:import("mission")

	p_mentoringWindow = e_styler:createWidget("MentoringWindow", g_gameRootPanel)
	p_mentoringWindowBody = p_mentoringWindow:getChildById("windowBody")
	p_recruitWindow = e_styler:createWidget("RecruitWindow", g_gameRootPanel)
	p_studentPopup = e_styler:createWidget("MentoringStudentMiniPanel", g_gameRootPanel)

	p_studentPopup:hide()
	connect(p_studentPopup, "onVisibilityChange", function(self, visible)
		if not visible and p_isTrackingMouse then
			p_isTrackingMouse = nil

			e_guarderTrack:releaseAll()
		end
	end)

	s_allowReceiveNotifications = g_settings.getBoolean("mentoring-notifications", false)
	e_guarder = guarder.new(p_mentoringWindow, p_recruitWindow, p_studentPopup)

	e_guarder:connect(g_game, "onGameStart", loadNotificationSettings)
	e_guarder:connect(g_game, "onGameEnd", closeAll)
	e_guarder:connect(LocalPlayer, "onPositionChange", closeAll)

	e_guarderTrack = guarder.new()
end

function terminate()
	g_game.unhandleExtended(p_opCode, onReceiveOpCode)
	e_guarder:destroy()
end

function loadNotificationSettings()
	p_mentoringWindowBody:getChildById("notification"):setChecked(s_allowReceiveNotifications)
	g_game.sendExtended(p_opCode, "change-notification", s_allowReceiveNotifications)
end

function clean()
	local studentsPanel = p_mentoringWindowBody:getChildById("students")

	studentsPanel:destroyChildren()

	local missionsPanel = p_mentoringWindowBody:getChildById("missions")

	missionsPanel:destroyChildren()
end

function showMentoringWindow(students, missions, academicInfo)
	updateStudents(students)
	updateMissions(missions)
	updateAcademicLabel(academicInfo)
	p_mentoringWindow:show()
	p_mentoringWindow:raise()
	p_mentoringWindow:focus()
end

function updateStudents(students)
	local studentsPanel = p_mentoringWindowBody:getChildById("students")

	studentsPanel:destroyChildren()

	for i, student in ipairs(students) do
		updateStudent(i, student)
	end
end

function updateStudent(id, student)
	local scrollValue = p_mentoringWindowBody:getChildById("studentsScrollBar"):getValue()
	local studentsPanel = p_mentoringWindowBody:getChildById("students")
	local child = studentsPanel:getChildByIndex(id)

	if child then
		child:destroy()
	end

	local studentPanel

	if not student.locked and not student.empty then
		studentPanel = e_styler:createWidget("MentoringStudentPanel")

		if student.image then
			studentPanel:setImageSource("images/students/special/" .. student.image)
		else
			studentPanel:setImageSource("images/students/cards_" .. student.clan)
		end

		studentPanel:getChildById("name"):setText(student.name)
		studentPanel:getChildById("level"):setText(tr("Lv. %d", student.level))
		studentPanel:getChildById("experience"):setValue(student.exp, 0, 750)
		studentPanel:getChildById("experience"):setTooltip(string.format("%d / 750 EXP", student.exp))
		studentPanel:getChildById("outfit"):setOutfit(student.outfit)
		studentPanel:getChildById("lockButton"):setOn(student.lockedToDismiss)
		studentPanel:setChecked(student.follower)

		if student.capturingDuration then
			local capturingEndTime = g_clock.seconds() + student.capturingDuration
			local capturing = studentPanel:getChildById("capturing")

			capturing:setText(tr("Capturing Pokémon...") .. "\n" .. _formatTime(student.capturingDuration))

			local timerEvent

			timerEvent = e_guarder:cycleEvent(function()
				local t = capturingEndTime - g_clock.seconds()

				if t > 0 then
					capturing:setText(tr("Capturing Pokémon...") .. "\n" .. _formatTime(t))
				else
					for j = 1, 3 do
						local pokemonItem = studentPanel:getChildById("pokemon" .. j)

						pokemonItem:setImageSource(gameutil.getPokeImage(student.pokemons[j].pokemonId, student.pokemons[j].shinyId))
					end

					capturing:setVisible(false)
					e_guarder:release(timerEvent)

					timerEvent = nil
				end
			end, 500)

			connect(studentPanel, "onDestroy", function(self)
				e_guarder:release(timerEvent)

				timerEvent = nil
			end)
			capturing:setVisible(true)
		end

		for j = 1, 3 do
			local pokemon = student.pokemons[j]
			local pokemonItem = studentPanel:getChildById("pokemon" .. j)

			pokemonItem:setImageSource(student.capturingDuration and "" or gameutil.getPokeImage(pokemon.pokemonId, pokemon.shinyId))
			pokemonItem:setTooltip(pokemon.name)

			pokemonItem.pokemonId = j

			local pokemonMiniPanel

			connect(pokemonItem, "onMouseUp", function(self, mousePos, mouseButton)
				if mouseButton == MouseButton.Right then
					local menu = e_styler:createWidget("PopupMenu")

					menu:addOption(tr("Replace %s for a new Pokémon", pokemon.name), function()
						sendReplacePokemon(id, j)
					end)
					menu:display(mousePos)
				end
			end)
			connect(pokemonItem, "onDragEnter", function(self, mousePos)
				if student.capturingDuration then
					return
				end

				if p_dragCooldown and p_dragCooldown > g_clock.millis() then
					return
				end

				pokemonMiniPanel = createPokemonPortraitMini(pokemon.pokemonId, pokemon.shinyId)

				pokemonMiniPanel:breakAnchors()
				pokemonMiniPanel:setPosition({
					x = mousePos.x - 14,
					y = mousePos.y - 14
				})
				pokemonMiniPanel:raise()

				p_dragCooldown = g_clock.millis() + 500

				return true
			end)
			connect(pokemonItem, "onDragLeave", function(self, droppedWidget, mousePos)
				if droppedWidget and droppedWidget.isPokemonSlot then
					local droppedWidgetParent = droppedWidget:getParent()

					if droppedWidgetParent.studentId == id then
						sendMovePokemon(id, j, droppedWidget.pokemonId)
						g_game.playInterfaceSound("drop_01")
					end
				end

				pokemonMiniPanel:destroy()

				pokemonMiniPanel = nil
			end)
			connect(pokemonItem, "onDragMove", function(self, mousePos, mouseMoved)
				pokemonMiniPanel:setPosition({
					x = mousePos.x - 14,
					y = mousePos.y - 14
				})
			end)
		end

		local studentMiniPanel

		connect(studentPanel, "onDragEnter", function(self, mousePos)
			p_draggingStudent = true
			studentMiniPanel = e_styler:createWidget("StudentDragCreature", g_gameRootPanel)

			local guarder = studentPanel:createOrGetGuarder()

			guarder:acquire(studentMiniPanel)
			studentMiniPanel:setOutfit(student.outfit)
			studentMiniPanel:setPosition({
				x = mousePos.x - studentMiniPanel:getWidth() / 2,
				y = mousePos.y - studentMiniPanel:getHeight() / 2
			})
			studentMiniPanel:raise()

			return true
		end)
		connect(studentPanel, "onDragLeave", function(self, droppedWidget, mousePos)
			p_draggingStudent = false

			if droppedWidget and droppedWidget.isSlot then
				sendMoveStudent(id, droppedWidget:getParent().missionId, droppedWidget.slotId)
				g_game.playInterfaceSound("drop_01")
			end

			local guarder = studentPanel:createOrGetGuarder()

			guarder:remove(studentMiniPanel)
			studentMiniPanel:destroy()

			studentMiniPanel = nil
		end)
		connect(studentPanel, "onDragMove", function(self, mousePos, mouseMoved)
			studentMiniPanel:setPosition({
				x = mousePos.x - studentMiniPanel:getWidth() / 2,
				y = mousePos.y - studentMiniPanel:getHeight() / 2
			})
		end)
		connect(studentPanel, "onMouseUp", function(self, mousePos, mouseButton)
			if mouseButton == MouseButton.Right then
				local menu = e_styler:createWidget("PopupMenu")

				if not student.follower then
					menu:addOption(tr("Set as follower"), function()
						sendFollowerStudent(id)
					end)
				end

				menu:addOption(tr("Dismiss"), function()
					requestDismissStudent(id)
				end)
				menu:display(mousePos)
			end
		end)
	elseif student.empty then
		studentPanel = e_styler:createWidget("MentoringStudentEmptyPanel")
	elseif student.locked then
		studentPanel = e_styler:createWidget("MentoringStudentLockedPanel")

		studentPanel:setText(tr("Unlocks on skill %d", student.locked))
	end

	studentPanel.studentId = id
	studentPanel.student = student

	studentsPanel:insertChild(id, studentPanel)
	updateStudentsInMission()
	p_mentoringWindowBody:getChildById("studentsScrollBar"):setValue(scrollValue)
end

function updateMissions(missions)
	local missionsPanel = p_mentoringWindowBody:getChildById("missions")

	missionsPanel:destroyChildren()

	for i, mission in ipairs(missions) do
		updateMission(i, mission)
	end
end

function updateMission(id, mission)
	local scrollValue = p_mentoringWindowBody:getChildById("missionsScrollBar"):getValue()
	local missionsPanel = p_mentoringWindowBody:getChildById("missions")
	local child = missionsPanel:getChildByIndex(id)

	if child then
		child:destroy()
	end

	local missionPanel = e_styler:createWidget("MentoringMissionPanel")

	if mission.image and g_resources.guessFileExists("images/missions/special/" .. mission.image, "png") then
		missionPanel:setImageSource("images/missions/special/" .. mission.image)
	else
		missionPanel:setImageSource("images/missions/" .. mission.elements[1] .. "_card")
	end

	missionPanel:getChildById("name"):setText(mission.name)
	missionPanel:getChildById("info"):setText(string.format("%s %s", mission.type, _formatTime(mission.duration)))
	missionPanel:getChildById("level"):setText(tr("Lv. %d", mission.level))

	local element1 = missionPanel:getChildById("element1")

	gameutil.updateMoveElement(element1, Elements[mission.elements[1]])

	local element2 = missionPanel:getChildById("element2")
	local secondElement = mission.elements[2] and Elements[mission.elements[2]] or 0

	gameutil.updateMoveElement(element2, secondElement)

	local beginButton = missionPanel:getChildById("begin")

	beginButton:setOn(false)

	if mission.remainingTime and mission.remainingTime > 0 then
		beginButton:setText(_formatTime(mission.remainingTime))
		beginButton:setEnabled(false)

		local endTime = g_clock.seconds() + mission.remainingTime
		local timerEvent

		timerEvent = e_guarder:cycleEvent(function()
			local t = endTime - g_clock.seconds()

			if t > 0 then
				beginButton:setText(_formatTime(t))
			else
				beginButton:setEnabled(true)
				beginButton:setText(tr("Collect"))
				beginButton:setOn(true)
				e_guarder:release(timerEvent)

				timerEvent = nil
			end
		end, 500)

		connect(beginButton, "onDestroy", function(self)
			e_guarder:release(timerEvent)

			timerEvent = nil
		end)
	elseif mission.canCollect or mission.remainingTime == 0 then
		beginButton:setEnabled(true)
		beginButton:setText(tr("Collect"))
		beginButton:setOn(true)
	else
		beginButton:setChanged(mission.priority == 1)
		beginButton:setEnabled(true)
		beginButton:setText(tr("Begin"))
		connect(missionPanel, "onMouseUp", function(self, mousePos, mouseButton)
			if mouseButton == MouseButton.Right and not missionPanel:getChildById("replacing"):isVisible() then
				local menu = e_styler:createWidget("PopupMenu")

				menu:addOption(tr("Replace mission"), function()
					sendReplaceMission(id)
				end)
				menu:display(mousePos)
			end
		end)
	end

	beginButton:forwardTransitions()

	if mission.remainingReplaceTime then
		local replacingPanel = missionPanel:getChildById("replacing")

		replacingPanel:setText(tr("Replacing mission...") .. "\n" .. _formatTime(mission.remainingReplaceTime))
		replacingPanel:setVisible(true)

		local endTime = g_clock.seconds() + mission.remainingReplaceTime
		local timerEvent

		timerEvent = e_guarder:cycleEvent(function()
			local t = endTime - g_clock.seconds()

			if t > 0 then
				replacingPanel:setText(tr("Replacing mission...") .. "\n" .. _formatTime(t))
			else
				replacingPanel:setVisible(false)
				e_guarder:release(timerEvent)

				timerEvent = nil
			end
		end, 250)

		connect(missionPanel, "onDestroy", function(self)
			e_guarder:release(timerEvent)

			timerEvent = nil
		end)
	end

	local chance = missionPanel:getChildById("chance")

	if mission.chance then
		chance:setText(string.format("%d%%", mission.chance))

		local color = {
			b = 0,
			g = 0,
			r = 0,
			a = 255
		}

		if mission.chance <= 50 then
			color.r = 255
			color.g = 76 + 179 * (mission.chance / 50)
			color.b = 76 * ((50 - mission.chance) / 50)
		else
			color.r = 255 * (1 - (mission.chance - 50) / 50)
			color.g = 255
		end

		chance:setColor(color)
	else
		chance:setColor("alpha")

		local chanceLabel = missionPanel:getChildById("chanceLabel")

		chanceLabel:setColor("alpha")
	end

	for j = 1, 3 do
		local slotPanel = missionPanel:getChildById("slot" .. j)

		slotPanel:setVisible(j <= mission.maxSlots)

		slotPanel.studentId = nil
		slotPanel.studentBonus = nil

		slotPanel:setText("+")

		local student = mission.students[j]

		if student then
			slotPanel:clearText()

			slotPanel.studentId = student.id
			slotPanel.studentBonus = student.bonus

			local studentsPanel = p_mentoringWindowBody:getChildById("students")
			local studentPanel = studentsPanel:getChildByIndex(student.id)

			if not studentPanel then
				error(string.format("updateMission could not find student panel id: %d. studentsPanel only has %d children", student.id, studentsPanel:getChildCount()))

				return
			end

			slotPanel:getChildById("outfit"):setOutfit(studentPanel.student.outfit)
			slotPanel:getChildById("outfit"):show()

			if student.bonus > 0 then
				slotPanel:setOn(true)
			elseif student.bonus < 0 then
				slotPanel:setChecked(true)
			else
				slotPanel:setChanged(true)
			end

			connect(slotPanel, "onHoverChange", _onHoverChange)
		end

		local studentMiniPanel

		connect(slotPanel, "onDragEnter", function(self, mousePos)
			if not student then
				return false
			end

			p_draggingStudent = true

			_onHoverChange(slotPanel, true)

			studentMiniPanel = e_styler:createWidget("StudentDragCreature", g_gameRootPanel)

			local guarder = slotPanel:createOrGetGuarder()

			guarder:acquire(studentMiniPanel)

			local studentsPanel = p_mentoringWindowBody:getChildById("students")
			local studentPanel = studentsPanel:getChildByIndex(student.id)

			studentMiniPanel:setOutfit(studentPanel.student.outfit)
			studentMiniPanel:setPosition({
				x = mousePos.x - studentMiniPanel:getWidth() / 2,
				y = mousePos.y - studentMiniPanel:getHeight() / 2
			})
			studentMiniPanel:raise()

			return true
		end)
		connect(slotPanel, "onDragLeave", function(self, droppedWidget, mousePos)
			p_draggingStudent = false

			if droppedWidget and droppedWidget.isSlot then
				if droppedWidget.studentId then
					sendMoveStudent(droppedWidget.studentId, self:getParent().missionId, self.slotId)
				end

				sendMoveStudent(student.id, droppedWidget:getParent().missionId, droppedWidget.slotId)
				g_game.playInterfaceSound("drop_01")
			end

			local guarder = slotPanel:createOrGetGuarder()

			guarder:remove(studentMiniPanel)
			studentMiniPanel:destroy()

			studentMiniPanel = nil
		end)
		connect(slotPanel, "onDragMove", function(self, mousePos, mouseMoved)
			studentMiniPanel:setPosition({
				x = mousePos.x - studentMiniPanel:getWidth() / 2,
				y = mousePos.y - studentMiniPanel:getHeight() / 2
			})
		end)
		connect(slotPanel, "onDestroy", function()
			if studentMiniPanel then
				studentMiniPanel:destroy()
			end
		end)
	end

	missionPanel.mission = mission
	missionPanel.missionId = id

	missionsPanel:insertChild(id, missionPanel)
	updateStudentsInMission()
	p_mentoringWindowBody:getChildById("missionsScrollBar"):setValue(scrollValue)
end

function updateAcademicLabel(academicInfo)
	local academicIconWidget = p_mentoringWindowBody:getChildById("academicIcon")

	academicIconWidget:setVisible(academicInfo)

	local academicInfoWidget = p_mentoringWindowBody:getChildById("academicInfo")

	academicInfoWidget:setVisible(academicInfo)

	if academicInfo then
		academicInfoWidget:setText(string.format("%s/%s", academicInfo.done, academicInfo.total))
	end
end

function onReceiveOpCode(params)
	if params.action == "open" then
		showMentoringWindow(params.students, params.missions, params.academicInfo)
	elseif params.action == "open-recruit" then
		showRecruitWindow(params.id, params.student)
	elseif params.action == "students" then
		updateStudents(params.students)
	elseif params.action == "student" then
		updateStudent(params.id, params.student)
	elseif params.action == "missions" then
		updateMissions(params.missions)
	elseif params.action == "mission" then
		updateMission(params.id, params.mission)
	end
end

function closeMentoringWindow()
	p_mentoringWindow:hide()
	p_studentPopup:hide()
end

function showRecruitWindow(id, student)
	p_recruitWindow.itemId = id

	local studentPanel = p_recruitWindow:getChildById("student")

	if student.image then
		studentPanel:setImageSource("images/students/special/" .. student.image)
	else
		studentPanel:setImageSource("images/students/cards_" .. student.clan)
	end

	studentPanel:getChildById("name"):setText(student.name)
	studentPanel:getChildById("level"):setText(tr("Lv. %d", student.level))
	studentPanel:getChildById("experience"):setPercent(student.exp)
	studentPanel:getChildById("experience"):setTooltip(string.format("%d / 100 EXP", student.exp))
	studentPanel:getChildById("outfit"):setOutfit(student.outfit)
	studentPanel:getChildById("lockButton"):setVisible(false)

	for j = 1, 3 do
		local pokemon = student.pokemons[j]
		local pokemonItem = studentPanel:getChildById("pokemon" .. j)

		pokemonItem:setImageSource(student.capturingDuration and "" or gameutil.getPokeImage(pokemon.pokemonId, pokemon.shinyId))
		pokemonItem:setTooltip(pokemon.name)
	end

	p_recruitWindow:show()
	p_recruitWindow:raise()
	p_recruitWindow:focus()
end

function closeRecruitWindow()
	p_recruitWindow:hide()
end

function closeAll()
	closeMentoringWindow()
	g_settings.set("mentoring-notifications", s_allowReceiveNotifications)

	if p_msgBox then
		p_msgBox:destroy()

		p_msgBox = nil
	end
end

function createStudentMiniPanel(studentId, studentBonus, parent)
	parent = parent or g_gameRootPanel

	local studentsPanel = p_mentoringWindowBody:getChildById("students")
	local studentPanel = studentsPanel:getChildByIndex(studentId)

	if not studentPanel then
		error(string.format("createStudentMiniPanel could not find student panel id: %d", studentId))

		return
	end

	local student = studentPanel.student
	local studentMiniPanel = e_styler:createWidget("MentoringStudentMiniPanel", parent)

	studentMiniPanel:getChildById("outfit"):setOutfit(student.outfit)
	studentMiniPanel:getChildById("name"):setText(student.name)

	local chanceLabel = studentMiniPanel:getChildById("chance")

	if studentBonus > 0 then
		chanceLabel:setText("+" .. studentBonus * 100 .. "%")
		chanceLabel:setColor("green")
	elseif studentBonus < 0 then
		chanceLabel:setText(studentBonus * 100 .. "%")
		chanceLabel:setColor("red")
	else
		chanceLabel:setText("")
	end

	studentMiniPanel:setImageSource("images/students_mini/cards_" .. student.clan)

	studentMiniPanel.studentId = studentId
	studentMiniPanel.studentBonus = studentBonus

	connect(studentMiniPanel, "onHoverChange", _onHoverChange)

	return studentMiniPanel
end

function createPokemonPortraitMini(pokemonId, shinyId)
	local studentItemMoveable = e_styler:createWidget("MentoringStudentPortraitMini", g_gameRootPanel)

	studentItemMoveable:setImageSource(gameutil.getPokeImage(pokemonId, shinyId))

	return studentItemMoveable
end

function sendRemoveStudentFromMission(slot)
	if not slot.studentId then
		g_game.displayErrorBox(tr("Drag a student to this mission slot"))

		return
	end

	local missionPanel = slot:getParent()

	sendMoveStudent(slot.studentId, missionPanel.missionId, -1)
	p_studentPopup:hide()
end

function updateStudentsInMission()
	local studentsPanel = p_mentoringWindowBody:getChildById("students")

	_.each(studentsPanel:getChildren(), function(studentId, studentPanel)
		local found = false
		local missionsPanel = p_mentoringWindowBody:getChildById("missions")

		for missionId, missionPanel in pairs(missionsPanel:getChildren()) do
			if missionPanel.mission.remainingTime then
				for slotId = 1, 3 do
					local slot = missionPanel:getChildById("slot" .. slotId)

					if slot.studentId == studentId then
						found = true

						break
					end
				end
			end

			if found then
				break
			end
		end

		local inMission = studentPanel:getChildById("inMission")

		if inMission then
			inMission:setVisible(found)
		end
	end)
end

function requestDismissStudent(studentId)
	g_game.sendExtended(p_opCode, "request-dismiss-student", studentId)
end

function lockStudent(widget)
	local studentId = widget:getParent().studentId

	if not widget:isOn() then
		sendLockStudent(studentId)
	else
		sendUnlockStudent(studentId)
	end
end

function sendRecruitStudent(studentId)
	g_game.sendExtended(p_opCode, "recruit-student", studentId)
end

function sendRecruitSpecialStudent()
	local itemId = p_recruitWindow.itemId

	g_game.sendExtended(p_opCode, "recruit-special-student", itemId)
end

function sendLockStudent(studentId)
	g_game.sendExtended(p_opCode, "lock-student", studentId)
end

function sendUnlockStudent(studentId)
	g_game.sendExtended(p_opCode, "unlock-student", studentId)
end

function sendMoveStudent(studentId, missionId, slotId)
	g_game.sendExtended(p_opCode, "move-student", studentId, missionId, slotId)
end

function sendMovePokemon(studentId, pokemon1, pokemon2)
	g_game.sendExtended(p_opCode, "move-pokemon", studentId, pokemon1, pokemon2)
end

function sendFollowerStudent(studentId)
	g_game.sendExtended(p_opCode, "follower-student", studentId)
end

function sendReplacePokemon(studentId, pokemonId)
	g_game.sendExtended(p_opCode, "replace-pokemon", studentId, pokemonId)
end

function sendBeginMission(missionId)
	g_game.sendExtended(p_opCode, "begin-mission", missionId)
end

function sendReplaceMission(missionId)
	g_game.sendExtended(p_opCode, "replace-mission", missionId)
end

function sendCloseWindow()
	g_game.sendExtended(p_opCode, "close")
end

function onNotificationChanged()
	local isChecked = p_mentoringWindowBody:getChildById("notification"):isChecked()

	g_game.sendExtended(p_opCode, "change-notification", isChecked)

	s_allowReceiveNotifications = isChecked
end

function sendCollectLoot()
	g_game.sendExtended(p_opCode, "collect-loot")
end

function _formatTime(secs)
	local hours = math.floor(secs / 3600)

	secs = secs - hours * 3600

	local minutes = math.floor(secs / 60)

	secs = secs - minutes * 60

	return string.format("%01d:%02d:%02d", hours, minutes, secs)
end

function _updatePopupStudentInfo(self)
	local studentId = self.studentId
	local studentBonus = self.studentBonus
	local studentsPanel = p_mentoringWindowBody:getChildById("students")
	local studentPanel = studentsPanel:getChildByIndex(studentId)

	if not studentPanel then
		error(string.format("updatePopupStudentInfo could not find student panel id: %d", studentId))

		return
	end

	local student = studentPanel.student

	p_studentPopup:getChildById("name"):setText(student.name)

	local chanceLabel = p_studentPopup:getChildById("chance")

	if studentBonus > 0 then
		chanceLabel:setText("+" .. studentBonus * 100 .. "%")
		chanceLabel:setColor("green")
	elseif studentBonus < 0 then
		chanceLabel:setText(studentBonus * 100 .. "%")
		chanceLabel:setColor("red")
	else
		chanceLabel:setText(tr("No bonus"))
		chanceLabel:setColor("white")
	end

	p_studentPopup:setImageSource("images/students_mini/cards_" .. student.clan)
end

function _onHoverChange(self, hovered)
	if not p_draggingStudent and hovered then
		if not p_isTrackingMouse then
			p_isTrackingMouse = true

			e_guarderTrack:connect(g_mouse, "onMouseMove", _onWindowMouseMove)
		end

		_updatePopupStudentInfo(self)

		local mousePos = g_mouse.getCursorPosition()

		_onWindowMouseMove(mousePos)
		p_studentPopup:show()
		p_studentPopup:raise()
	else
		p_studentPopup:hide()
	end
end

function _onWindowMouseMove(mousePos)
	p_studentPopup:move(mousePos.x - p_studentPopup:getWidth(), mousePos.y - p_studentPopup:getHeight())
end
