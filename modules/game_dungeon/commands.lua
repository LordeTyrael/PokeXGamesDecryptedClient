-- chunkname: @/assets/modules/game_dungeon/commands.klua

local _sendChanges, _checkAll, _uncheckAll, _manageDungeons
local p_dungeonsInfos = {}

function _manageDungeons()
	local function callback(...)
		local dungeons = {
			...
		}
		local changes = {}

		for i, v in pairs(dungeons) do
			local dg = p_dungeonsInfos[i]

			if dg.checked ~= v then
				table.insert(changes, dg.text)
			end
		end

		_sendChanges(changes)
	end

	local inputBox = e_styler:createRootWidget("InputBox")

	inputBox:setText(tr("Change Dungeon State"))
	inputBox:setCallbacks(callback)

	local boxes = inputBox:addScrollableCheckBoxes(p_dungeonsInfos)

	for _, box in ipairs(boxes) do
		if box:getText() == "open all" then
			e_guarderEvents:reconnect("openAll", box, "onCheckedChange", function()
				_checkAll(boxes)
			end)
		elseif box:getText() == "close all" then
			e_guarderEvents:reconnect("closeAll", box, "onCheckedChange", function()
				_uncheckAll(boxes)
			end)
		end
	end

	inputBox:setDestroyOnLoseFocus(true)
	inputBox:display()
end

function _checkAll(boxes)
	for _, box in ipairs(boxes) do
		if box:getText() ~= "open all" then
			if box:getText() == "close all" then
				box:setChecked(false)
			else
				box:setChecked(true)
			end
		end
	end
end

function _uncheckAll(boxes)
	for _, box in ipairs(boxes) do
		if box:getText() ~= "close all" then
			box:setChecked(false)
		end
	end
end

function _sendChanges(changes)
	g_game.sendExtended(AdditionalExtendedIds.Dungeon, "change-dungeon-state", changes)
end

function parseManageCommand(params)
	p_dungeonsInfos = params.dungeons

	_manageDungeons()
end
