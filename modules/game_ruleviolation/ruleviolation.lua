-- chunkname: @/assets/modules/game_ruleviolation/ruleviolation.klua

function init()
	e_styler = g_styler:fork("ruleviolation")
	e_ruleViolationWindow = e_styler:createWidget("RuleViolationWindow", g_gameRootPanel)
	e_guarder = guarder.new(e_ruleViolationWindow)
end

function terminate()
	e_guarder:destroy()
end

function toggle()
	if not e_ruleViolationWindow:isVisible() then
		if g_game.isOnline() and g_game.isGM() then
			e_ruleViolationWindow:activate()
			e_ruleViolationWindow:raise()
		end
	else
		e_ruleViolationWindow:hide()
	end
end

function hide()
	e_ruleViolationWindow:hide()
	clearForm()
end

function report()
	local target = e_ruleViolationWindow:getChildById("nameText"):getText()
	local reason = 1
	local action = 0
	local comment = e_ruleViolationWindow:getChildById("commentText"):getText()
	local statement = ""
	local statementId = 0
	local ipBanishment = false
	local msgError

	if target == "" then
		msgError = tr("You must enter a name.")
	elseif comment == "" then
		msgError = tr("You must enter a comment.")
	else
		g_game.reportRuleViolation(target, reason, action, comment, statement, statementId, ipBanishment)
		hide()
	end

	if msgError then
		UIMessageBox.displayOkBox("MessageBox", "xf128", msgError)
	end
end

function clearForm()
	e_ruleViolationWindow:getChildById("nameText"):clearText()
	e_ruleViolationWindow:getChildById("commentText"):clearText()
end
