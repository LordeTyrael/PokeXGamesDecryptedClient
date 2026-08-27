-- chunkname: @/assets/modules/menu_characters/johto.klua

function initJohtoPreregister()
	e_styler:import("johto")
end

function terminateJohtoPreregister()
	return
end

function showJohtoPreregister()
	if e_johtoMenu then
		local scrollablePanel = e_johtoMenu:rchild("explainJohtoPanel")
		local currentWidget = scrollablePanel:getFocusedChild()

		if not currentWidget then
			return
		end

		local currentIndex = currentWidget:getIndex()
		local change = 1 - currentIndex

		if change ~= 0 then
			changeCurrentPanel(change)
		end
	else
		e_johtoMenu = e_styler:createRootWidget("JohtoRegisterMenu")

		e_moduleGuard:acquire(e_johtoMenu)

		e_participationRadioGroup = UIRadioGroup.create()

		local optionsPanel = e_johtoMenu:rchild("optionsPanel")

		for child in ivalues(optionsPanel:getChildren()) do
			e_participationRadioGroup:addWidget(child)
		end

		e_moduleGuard:connect(e_participationRadioGroup, "onSelectionChange", onChangeJohtoParticipation)
	end

	e_participationRadioGroup:selectWidgetByIndex(g_account.johto_preregister)
	e_johtoMenu:raiseActivate()
end

function changeCurrentPanel(value)
	local scrollablePanel = e_johtoMenu:rchild("explainJohtoPanel")
	local currentWidget = scrollablePanel:getFocusedChild()

	if not currentWidget then
		return
	end

	local currentIndex = currentWidget:getIndex()
	local newIndex = currentIndex + value
	local newWidget = scrollablePanel:getChildByIndex(newIndex)

	if not newWidget then
		return
	end

	local previousButton = e_johtoMenu:rchild("previousButton")

	previousButton:setEnabled(newIndex > 1)

	local nextButton = e_johtoMenu:rchild("nextButton")

	nextButton:setEnabled(newIndex < scrollablePanel:getChildCount())
	newWidget:focus()
	scrollablePanel:ensureChildVisibleOnCenter(newWidget, true)
end

function onChangeJohtoParticipation(radioGroup, choice, previousChoice)
	local confirmButton = e_johtoMenu:rchild("confirmButton")

	confirmButton:setEnabled(choice)

	if not choice then
		return
	end

	local finishPanel = e_johtoMenu:rchild("finish")
	local finishSticker = finishPanel:rchild("sticker")

	finishSticker:setChecked(not choice.answer)

	local rewardsPanel = finishPanel:rchild("rewardsPanel")

	rewardsPanel:setEnabled(choice.answer)
end

function finishJohtoPreregister()
	e_johtoMenu:hide()

	local selectedWidget = e_participationRadioGroup:getSelectedWidget()

	if not selectedWidget then
		return
	end

	local answer = selectedWidget:getIndex()

	if answer == g_account.johto_preregister then
		return
	end

	local credentials = {
		answer = answer
	}

	coroutine.try(function()
		e_web:asyncPost("/api/account/johtopreregister", cjson.encode(credentials), true)

		g_account.johto_preregister = answer

		updateJohtoPreregisterIcon()
		g_settings.set("seen-johto-preregister", true)
	end, function(e)
		UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", tr("Pre-registration failed: %s", e:getMessage()))
	end, function()
		return
	end)
end

function updateJohtoPreregisterIcon()
	e_preregisterButton:setChecked(g_account.johto_preregister == 1)
end

function updatePanelsAlignment()
	local scrollablePanel = e_johtoMenu:rchild("explainJohtoPanel")
	local currentWidget = scrollablePanel:getFocusedChild()

	if not currentWidget then
		return
	end

	scrollablePanel:ensureChildVisibleOnCenter(currentWidget)
end
