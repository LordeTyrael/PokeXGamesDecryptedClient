-- Script designed to repair the client using the minimum amount of resources.

UPDATER_HOSTS = { 'asset-na.hopto.me', 'asset-sa.hopto.me', 'asset-eu.hopto.me', 'asset-as.hopto.me', 'asset-sa.sytes.net', 'asset-eu.sytes.net', 'asset-as.sytes.net', 'asset-na.sytes.net' }
UPDATER_PORT = 4541
CLIENT_PATH = (g_app.isMobile() and not g_app.isSimulatingMobile()) and '/downloaded' or '/'

e_updateProgress = {
  activity = '',
  totalFiles = 0,
  totalBytes = 0,
  startedActions = 0,
  doneFiles = 0,
  receivedBytes = 0,
  eta = 0,
  speed = 0,
  instantSpeed = 0
}

local _onPullError
local _onPullStartRebuildIndexHash
local _onPullIndexState
local _onPullUpdateEnd
local _onPullFileHash
local _onPullUpdateBegin
local _onPullFinishSendingAssets
local _onPullUpdateAction
local _onPullUpdateActionDone
local _onPullUpdateReceiveData
local _onProtocolError

local p_updaters
local p_disabledUpdaters
local p_updateTries

function math.round(num, idp)
  local mult = 10^(idp or 0)
  if num >= 0 then
    return math.floor(num * mult + 0.5) / mult
  else
    return math.ceil(num * mult - 0.5) / mult
  end
end

local function _getTranslatedScaleByRatio(scale)
  -- rough estimation from the display width
  local ratio = g_window.getDisplaySize().width / 1280
  if ratio < 0.7 then
    -- very small
    scale = scale - 2
  elseif ratio < 0.9 then
    -- small
    scale = scale - 1
  elseif ratio >= 1.1 and ratio < 1.35 then
    -- big
    scale = scale + 1
  elseif ratio >= 1.35 then
    -- very big, increase scale every 0.25 extra
    scale = scale + math.round((ratio - 0.974) / 0.25)
  end

  -- change the final scale according to the PPI
  ratio = DPUnit.getGlobalPPI() / 268
  if ratio < 0.4 then
    scale = scale - 2
  elseif ratio < 0.7 then
    scale = scale - 1
  elseif ratio >= 1.3 and ratio < 1.5 then
    scale = scale + 1
  elseif ratio >= 1.5 then
    -- increase scale every 0.15 extra
    scale = scale + math.round((ratio - 1.274) / 0.15)
  end

  return scale
end

function globalInit()
  -- Load fonts, so we can render feedback to user.
  local fontFamily = 'Droid Sans'
  if g_resources.directoryExists('fonts') then
    g_fonts.loadFonts('fonts')
    if g_resources.guessFileExists('fonts/game', 'lfont') or g_resources.guessFileExists('fonts/cambria', 'lfont') then
      if g_resources.guessFileExists('fonts/cambria', 'lfont') then
        fontFamily = 'Cambria'
      else
        fontFamily = 'Game'
      end

      local fontSize = 16
      if g_app.isMobile() then
        local scale = _getTranslatedScaleByRatio(3)
        fontSize = 32 * (0.625 + scale * 0.125)
      end
      g_fonts.setDefaultFont(fontFamily, 'normal', fontSize .. 'px')
    elseif g_resources.guessFileExists('fonts/droidsans', 'lfont') then
      g_fonts.setDefaultFont(fontFamily, 'normal', '10pt')
    end
  end

  -- Setup initial user feedback
  local rootWidget = g_ui.getRootWidget()
  rootWidget:setFontFamily(fontFamily)
  rootWidget:setBackgroundColor(g_app.isMobile() and '#141313' or '#000000')
  rootWidget:setColor('#ffffff')

  -- Update
  p_updateTries = 0
  p_updaters = {}
  p_disabledUpdaters = {}
  for _,host in ipairs(UPDATER_HOSTS) do
    p_updaters[host] = { host = host, ips = {}, lastResolveDns = 0 }
  end

  setUpdateMessage('Initializing repair...')
  resetUpdate()
  checkUpdate()

  g_window.show()

  local mydataFiles = g_resources.listDirectoryFiles('/mydata')
  for _,file in ipairs(mydataFiles) do
    if file:ends('.png') then
      g_resources.removeFile('/mydata/' .. file)
    end
  end
end

function globalTerminate()
  cancelUpdates()
end

function setUpdateMessage(message)
  if g_app.isMobile() then
    message = string.format("- Repair Mode -\n%s", message)
  end

  local rootWidget = g_ui.getRootWidget()
  rootWidget:setText(message)
end

function resetUpdate()
  g_lamConfig.clear()
  g_resources.removeFile(CLIENT_PATH .. '/.lam')

  -- remove any temporary file
  for _,file in pairs(g_resources.listDirectoryFilesRecursive(CLIENT_PATH)) do
    if string.ends(file, '.old')  then
      g_resources.removeFile(CLIENT_PATH .. '/' .. file)
    end
  end
end

function getAvailableUpdaters()
  local updaters = {}
  local now = os.time()
  for host,updater in pairs(p_updaters) do
    local found = false
    for _,ip in ipairs(updater.ips) do
      if now > (p_disabledUpdaters[ip] or 0) then
        table.insert(updaters, ip)
        found = true
        break
      end
    end

    if not found then
      if now > updater.lastResolveDns + 60 then
        table.insert(updaters, host)
       end
    end
  end

  if #updaters == 0 then
    lWarning("No more updaters to try. Enabling them all and trying again.")
    p_disabledUpdaters = {}
    for host,updater in pairs(p_updaters) do
      updater.lastResolveDns = 0
      updater.ips = {}
    end
    return getAvailableUpdaters()
  else
    return updaters
  end
end

function disconnectProtocols()
  if not e_protocols then return end

  for _, protocol in pairs(e_protocols) do
    if protocol ~= e_protocol then
      protocol:disconnect()
      disconnect_all(protocol)
    end
  end

  e_protocols = {}
end

function checkUpdate()
  e_checkingUpdate = false

  local updaters = getAvailableUpdaters()
  e_availableUpdaters = #updaters
  e_protocols = {}
  for _,updater in ipairs(updaters) do
    local protocol = ProtocolAssetsClient.create()
    table.insert(e_protocols, protocol)
    connect(protocol, 'onHandshakeComplete', function()
      if e_protocol then
        protocol:disconnect()
        disconnect_all(protocol)
      else
        e_protocol = protocol
        setUpdateMessage('Checking updates...')
        startUpdate()

        -- remove all other protocols
        disconnectProtocols()
      end
    end)
    connect(protocol, 'onError', _onProtocolError)
    connect(protocol, 'onResolve', function(self, ips)
      local host = self:getConnectingHost()
      if #ips > 0 and host ~= ips[1] then
        p_updaters[host].ips = ips
        p_updaters[host].lastResolveDns = os.time()
      end
    end)

    protocol:connect(updater, UPDATER_PORT, 10000)
  end
end

function tryUpdate(message, step)
  if p_updateTries >= 5 then
    setUpdateMessage(tr('Update is failing constantly. Try to reinstall the client.'))
    return
  end

  setUpdateMessage(message .. ', ' .. tr('trying again in %d seconds', step) .. '...')

  step = step - 1
  if step < 0 then
    checkUpdate()
  else
    e_tryEvent = g_eventDispatcher.schedule(function() tryUpdate(message, step) end, 1000)
  end
end

function startUpdate()
  if not e_protocol then return end

  local repo = g_app.getAssetsIndexName()
  if g_app.hasStartupOption('-branch') then
    repo = repo .. "-" .. g_app.getStartupOption('-branch')
  elseif g_app.getBuildCommit() == 'insider' or ((not g_app.isMobile() or g_app.isSimulatingMobile()) and (g_app.hasStartupOption('-insider') or g_settings.getBoolean('insider')) and not g_settings.getBoolean('disableInsider')) then
    repo = repo .. "-insider"
  end

  e_pull = e_protocol:createClientSession(repo, CLIENT_PATH)
  e_pull:setVerbose(false)
  connect(e_pull, 'onStartRebuildIndexHash', _onPullStartRebuildIndexHash)
  connect(e_pull, 'onIndexState', _onPullIndexState)
  connect(e_pull, 'onError', _onPullError)
  connect(e_pull, 'onUpdateBegin', _onPullUpdateBegin)
  connect(e_pull, 'onFinishSendingAssets', _onPullFinishSendingAssets)
  connect(e_pull, 'onUpdateEnd', _onPullUpdateEnd)
  connect(e_pull, 'onUpdateAction', _onPullUpdateAction)
  connect(e_pull, 'onUpdateActionDone', _onPullUpdateActionDone)
  connect(e_pull, 'onUpdateReceiveData', _onPullUpdateReceiveData)
  connect(e_pull, 'onFileHash', _onPullFileHash)

  e_pull:update(function() end)
end

function cancelUpdates()
  disconnectProtocols()

  if e_protocol then
    e_protocol:disconnect()
    disconnect_all(e_protocol)
    e_protocol = nil
  end

  if e_pull then
    disconnect_all(e_pull)
    e_pull = nil
  end

  if e_tryEvent then
    e_tryEvent:cancel()
    e_tryEvent = nil
  end

  if e_checkSpeedEvent then
    e_checkSpeedEvent:cancel()
    e_checkSpeedEvent = nil
  end

  refreshLabels()
end

function postUpdate()
  if g_app.isMobile() then
    g_eventDispatcher.schedule(function()
      g_app.setAutoRestart(true)
      g_app.quit()
    end, 3000)
  end
end

function string.ends(s, test)
  return test =='' or string.sub(s,-string.len(test)) == test
end

function resetProgress()
  e_updateProgress.totalFiles = 0
  e_updateProgress.totalBytes = 0
  e_updateProgress.startedActions = 0
  e_updateProgress.doneFiles = 0
  e_updateProgress.eta = 0
  e_updateProgress.speed = 0
  e_updateProgress.instantSpeed = 0
  e_updateProgress.receivedBytes = 0
end

function refreshLabels()

  local percent
  local downloadFinished = (e_updateProgress.startedActions == e_updateProgress.totalFiles)

  if e_repairFinished then
    percent = 100
  elseif downloadFinished then
    if e_updateProgress.totalFiles == 0 then
      percent = 0
    else
      percent = (100 * e_updateProgress.doneFiles)/e_updateProgress.totalFiles
    end
  elseif e_updateProgress.totalBytes > 0 then
    percent = (100 * e_updateProgress.receivedBytes)/e_updateProgress.totalBytes
  elseif e_updateProgress.totalFiles > 0 then
    percent = (100 * e_updateProgress.startedActions)/e_updateProgress.totalFiles
  else
    percent = 100
  end
  local message = e_updateProgress.activity .. '\n\n'
  message = message .. string.format('Progress: %.2f%%\n', percent)

  local hours = math.floor(e_updateProgress.eta / 3600)
  local minutes = math.floor((e_updateProgress.eta % 3600) / 60)
  local seconds = (e_updateProgress.eta % 3600) % 60
  percent = math.min(percent, 100)

  if downloadFinished then
    if e_updateProgress.doneFiles ~= 0 or e_updateProgress.totalFiles ~= 0 then
      message = message .. string.format('Files: %d / %d\n', e_updateProgress.doneFiles, e_updateProgress.totalFiles)
    end
  else
    if e_updateProgress.startedActions ~= 0 or e_updateProgress.totalFiles ~= 0 then
      message = message .. string.format('Actions: %d / %d\n', e_updateProgress.startedActions, e_updateProgress.totalFiles)
    end
  end

  if e_updateProgress.eta > 0 then
    message = message .. string.format('ETA: %02d:%02d:%02d\n', hours, minutes, seconds)
  end

  if e_updateProgress.instantSpeed > 0 then
    if e_updateProgress.instantSpeed > 1000 * 1000 * 1000 then
      message = message .. string.format('Speed: %.2f GB/s\n', e_updateProgress.instantSpeed / 1000000000)
    elseif e_updateProgress.instantSpeed > 1000 * 1000 then
      message = message .. string.format('Speed: %.2f MB/s\n', e_updateProgress.instantSpeed / 1000000)
    else
      message = message .. string.format('Speed: %.2f KB/s\n', e_updateProgress.instantSpeed / 1000)
    end
  end

  if e_updateProgress.totalBytes > 0 then
    message = message .. string.format('Size: %.2fMB of %.2fMB\n', e_updateProgress.receivedBytes / 1000000, e_updateProgress.totalBytes / 1000000)
  end
  setUpdateMessage(message)
end

function restoreSettingsBackup()
  local settingsFile = "/mydata/settings.otml"
  local timeSearch = 24 * 60 * 60
  local backupLimit = 50

  local possibleSettingsFile = settingsFile
  local possibleSettingsSize = 0
  if g_resources.fileExists(possibleSettingsFile) then
    possibleSettingsSize = g_resources.getFileSize(possibleSettingsFile)
  end

  local minTime = os.time() - timeSearch
  for i = 0, backupLimit do
    local backupFile = string.gsub(settingsFile, ".otml", string.format(".backup%d", i))
    if g_resources.fileExists(backupFile) then
      local backupTime = g_resources.getFileTime(backupFile)
      if backupTime >= minTime then
        local backupSize = g_resources.getFileSize(backupFile)
        if backupSize > possibleSettingsSize then
          possibleSettingsFile = backupFile
          possibleSettingsSize = backupSize
        end
      end
    end
  end

  if possibleSettingsFile == settingsFile then
    return
  end

  local tmpFile = string.gsub(settingsFile, ".otml", string.format(".backupTmp"))
  if not g_resources.renameFile(settingsFile, tmpFile) then
    return
  end

  if not g_resources.renameFile(possibleSettingsFile, settingsFile) then
    return
  end

  g_resources.renameFile(tmpFile, possibleSettingsFile)
end

function disableUpdaterIP(host, ip)
  if ip ~= "" then
    lWarning('Received a protocol error from host %s (%s) and disabled it for 60 seconds.', host, ip)
    p_disabledUpdaters[ip] = os.time() + 60
  else
    local updater = p_updaters[host]
    if updater then
      lWarning('Received a protocol error from host %s and disabled all its ips for 60 seconds.', host)
      for _,hostIp in ipairs(updater.ips) do
        p_disabledUpdaters[hostIp] = os.time() + 60
      end
    end
  end
end

function disableProtocol(protocol)
  local ip = protocol:getStringIp()
  local host = protocol:getConnectingHost()
  disableUpdaterIP(host, ip)

  e_availableUpdaters = e_availableUpdaters - 1
  if e_availableUpdaters > 0 and protocol ~= e_protocol then
    return true
  end
  return false
end

function _onPullError(pull, code, message)
  if disableProtocol(e_protocol) then
    return
  end

  local desc = string.format('Update failed: %s (error %d)', message, code)
  lError(desc)

  resetProgress()
  e_updateProgress.activity = desc
  refreshLabels()
  cancelUpdates()

  p_updateTries = p_updateTries + 1
  tryUpdate(desc, 5)
end

function _onPullStartRebuildIndexHash(pull, indexCount)
  e_updateProgress.activity = 'Checking files integrity...'
  e_updateProgress.totalFiles = indexCount
  e_updateProgress.startedActions = indexCount
  e_updateProgress.doneFiles = 0
  refreshLabels()
end

function _onPullIndexState(pull, needsUpdate, known)
  if needsUpdate then
    if e_checkingUpdate then
      if not known then -- corrupted lam or files
        e_updateProgress.activity = 'Repair failed. Try again or download the game again from the website and reinstall.'
        refreshLabels()
      else -- new update while updating (it's ok, client will update it)
        e_updateProgress.activity = 'Repair successful! You can now close this window and start the game again.'
        e_repairFinished = true
        g_app.justRepaired()
        refreshLabels()
        restoreSettingsBackup()
      end
    else -- before update
      e_updateProgress.activity = 'Calculating updates...'
      e_updateProgress.totalFiles = 0
      e_updateProgress.startedActions = 0
      e_updateProgress.doneFiles = 0
      refreshLabels()
    end
  else
    g_settings.setBoolean('firstUpdate', false)
    e_updateProgress.activity = 'Repair successful! You can now close this window and start the game again.'
    e_repairFinished = true
    g_app.justRepaired()
    refreshLabels()
    postUpdate()
    restoreSettingsBackup()
  end
end

function _onPullUpdateEnd(pull, changed)
  e_checkingUpdate = true
  pull:checkIsUpdated()
end

function _onPullFileHash(pull)
  e_updateProgress.doneFiles = e_updateProgress.doneFiles + 1
  refreshLabels()
end

function _onPullUpdateBegin(pull, totalBytes, totalFiles)
  e_updateProgress.activity = 'Updating...'

  resetProgress()
  e_updateProgress.totalFiles = totalFiles
  e_updateProgress.totalBytes = totalBytes
  e_updateProgress.speed = e_protocol:getReceivedBytesSpeed()
  e_updateProgress.instantSpeed = e_protocol:getInstantReceivedBytesSpeed()

  e_checkSpeedEvent = g_eventDispatcher.cycle(function()
    e_updateProgress.speed = e_protocol:getReceivedBytesSpeed()
    e_updateProgress.instantSpeed = e_protocol:getInstantReceivedBytesSpeed()
    if e_updateProgress.speed > 0 then
      e_updateProgress.eta = math.ceil((e_updateProgress.totalBytes - e_updateProgress.receivedBytes) / e_updateProgress.speed)
    else
      e_updateProgress.eta = 0
    end
    refreshLabels()
  end, 100)

  e_protocol:restartTrafficCounter()
  e_protocol:trackTraffic()

  refreshLabels()
end

function _onPullFinishSendingAssets(pull)
  e_updateProgress.activity = 'Writing files to the disk...'
  e_checkSpeedEvent:cancel()
  e_checkSpeedEvent = nil
  refreshLabels()
end

function _onPullUpdateAction(pull, path)
  e_updateProgress.startedActions = e_updateProgress.startedActions + 1
end

function _onPullUpdateActionDone(pull, path, success, file)
  e_updateProgress.doneFiles = e_updateProgress.doneFiles + 1
  refreshLabels()
end

function _onPullUpdateReceiveData(pull, size)
  e_updateProgress.receivedBytes = e_updateProgress.receivedBytes + size
end

function _onProtocolError(self, code, message)
  if disableProtocol(self) then
    return
  end

  local desc = string.format('Updater connection failed: %s (error %d)', message, code)
  resetProgress()
  e_updateProgress.activity = desc
  refreshLabels()
  cancelUpdates()
  tryUpdate(desc, 5)
end
