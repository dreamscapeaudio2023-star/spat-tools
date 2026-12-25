-- @description Dreamscape SPAT Tools - installer
-- @version 1.0.0
-- @author Dreamscape
-- Run once from REAPER (Actions > Load ReaScript). Installs the toolbox scripts and toolbar icons, registers
-- the actions, adds toolbar buttons with icons.

local TOOLBOX   = 'Dreamscape SPAT Tools'
local VERSION   = '1.0.0'
local SEP       = package.config:sub(1, 1)

-- files shipped next to this installer  ->  installed under <REAPER resource>/Scripts/Dreamscape SPAT Tools/
local FILES = {
  { src = 'spat/Dreamscape_Spat Send overview.lua', toolbar = 'Spat Overview', icon = 'dreamscape_spat_overview.png' },
  { src = 'spat/Dreamscape_Spat automation lanes.lua', toolbar = 'Spat Lanes', icon = 'dreamscape_spat_lanes.png' },
  { src = 'spat/Dreamscape_Spat set Send names.lua', toolbar = 'Spat Set Send Names', icon = 'dreamscape_spat_names.png' },
}

-- toolbar icons -> <resource>/Data/toolbar_icons (+ 150 / 200 % folders)
local ICONS = {}
local seen = {}
for _, tool in ipairs(FILES) do
  assert(tool.toolbar and tool.icon and not seen[tool.icon], 'Each action needs a button and a unique icon: ' .. tool.src)
  ICONS[#ICONS + 1] = tool.icon
  seen[tool.icon] = true
end

local REAVOLUTION_MUTE    = 'Menuing/jlp_Mute toggle.lua'
local REAVOLUTION_SOLO    = 'Menuing/jlp_Solo toggle.lua'

---------------------------------------------------------------------------
local log = {}
local function say(s) log[#log + 1] = s end

local function readFile(path)
  local f = io.open(path, 'rb'); if not f then return nil end
  local d = f:read('*a'); f:close(); return d
end

local function writeFile(path, data)
  local f = io.open(path, 'wb'); if not f then return false end
  f:write(data); f:close(); return true
end

local function exists(path) local f = io.open(path, 'rb'); if f then f:close(); return true end end

local function canWrite(dir)
  local probe = dir .. SEP .. '.dreamscape_write_test'
  if writeFile(probe, 'x') then os.remove(probe); return true end
  return false
end

-- 1. copy + register scripts
---------------------------------------------------------------------------
local function installScripts(pkgDir, res)
  local dest = res .. SEP .. 'Scripts' .. SEP .. TOOLBOX
  reaper.RecursiveCreateDirectory(dest, 0)
  local ids = {}
  for i, f in ipairs(FILES) do
    local data = readFile(pkgDir .. SEP .. f.src)
    if not data then
      say('! Missing in package: ' .. f.src)
    else
      local name = f.src:match('([^/]+)$')
      -- Preserve command IDs and shortcuts on upgrades from the combined toolbox.
      local legacy = res .. SEP .. 'Scripts' .. SEP .. 'Dreamscape REAPER Toolbox' .. SEP .. name
      local target = dest .. SEP .. name
      if not exists(target) and exists(legacy) then target = legacy end
      if writeFile(target, data) then
        local id = reaper.AddRemoveReaScript(true, 0, target, true)
        ids[#ids + 1] = { id = id, label = f.toolbar, icon = f.icon, name = name }
        say(('+ %s (action %s)'):format(name, id ~= 0 and 'registered' or 'NOT registered'))
      else
        say('! Could not write ' .. target)
      end
    end
  end
  return ids
end

---------------------------------------------------------------------------
-- 1b. toolbar icons (also usable from REAPER's own icon picker)
---------------------------------------------------------------------------
local function installIcons(pkgDir, res)
  local n = 0
  for _, sub in ipairs({ '', '150', '200' }) do
    local srcDir = pkgDir .. SEP .. 'icons' .. SEP .. 'toolbar_icons' .. (sub ~= '' and (SEP .. sub) or '')
    local dstDir = res .. SEP .. 'Data' .. SEP .. 'toolbar_icons' .. (sub ~= '' and (SEP .. sub) or '')
    reaper.RecursiveCreateDirectory(dstDir, 0)
    for _, name in ipairs(ICONS) do
      local data = readFile(srcDir .. SEP .. name)
      if data and writeFile(dstDir .. SEP .. name, data) then n = n + 1 end
    end
  end
  if n == #ICONS * 3 then say('+ ' .. #ICONS .. ' toolbar icons installed (Data/toolbar_icons)')
  else say(('! Only %d of %d icon files installed'):format(n, #ICONS * 3)) end
end

---------------------------------------------------------------------------
local function reavolutionRoot()
  local lib = reaper.GetExtState('Reaper Evolution', 'libPath')
  if lib == '' then return nil end
  return (lib:gsub('[/\\]?Library[/\\]?$', ''))
end

-- 3. toolbar buttons
---------------------------------------------------------------------------
local function cmdString(id)
  local s = reaper.ReverseNamedCommandLookup(id)
  return s and ('_' .. s) or tostring(id)
end

local function parseIni(text)
  local sections, order, cur = {}, {}, nil
  for line in (text .. '\n'):gmatch('(.-)\r?\n') do
    local name = line:match('^%[(.-)%]%s*$')
    if name then
      cur = { name = name, lines = {} }; sections[name] = cur; order[#order + 1] = cur
    elseif cur then
      cur.lines[#cur.lines + 1] = line
    else
      order[#order + 1] = { raw = line }
    end
  end
  return sections, order
end

local function iniText(order)
  local out = {}
  for _, s in ipairs(order) do
    if s.raw then out[#out + 1] = s.raw
    else
      out[#out + 1] = '[' .. s.name .. ']'
      for _, l in ipairs(s.lines) do out[#out + 1] = l end
    end
  end
  while out[#out] == '' do out[#out] = nil end
  return table.concat(out, '\n') .. '\n'
end

local function findToolbar(sections, order)
  -- the toolbar that holds the ReaVolution M / S buttons
  local root = reavolutionRoot()
  local wanted = {}
  if root then
    for _, rel in ipairs({ REAVOLUTION_MUTE, REAVOLUTION_SOLO }) do
      local p = root .. SEP .. rel:gsub('/', SEP)
      if exists(p) then
        local id = reaper.AddRemoveReaScript(true, 0, p, false)
        if id ~= 0 then wanted[#wanted + 1] = cmdString(id) end
      end
    end
  end
  for _, s in ipairs(order) do
    if s.name and s.name:lower():find('toolbar') then
      for _, l in ipairs(s.lines) do
        for _, w in ipairs(wanted) do
          if l:match('^item_%d+=' .. w:gsub('%p', '%%%0') .. '[%s]') or l:match('^item_%d+=' .. w:gsub('%p', '%%%0') .. '$') then
            return s
          end
        end
      end
    end
  end
  return sections['Main toolbar'] or sections['Floating toolbar 1']
end

local function addToolbarButtons(res, ids)
  local iniPath = res .. SEP .. 'reaper-menu.ini'
  local text = readFile(iniPath)
  text = text or ''
  local sections, order = parseIni(text)
  local tb = findToolbar(sections, order)
  if not tb then
    -- Avoid replacing REAPER's built-in Main toolbar on a fresh profile.
    tb = { name = 'Floating toolbar 1', lines = { 'title=Dreamscape' } }
    order[#order+1] = tb
  end
  local maxIdx, have, hasIcon = -1, {}, {}
  for _, l in ipairs(tb.lines) do
    local n, cmd = l:match('^item_(%d+)=(%S+)')
    if n then maxIdx = math.max(maxIdx, tonumber(n)); have[cmd] = tonumber(n) end
    local i = l:match('^icon_(%d+)=')
    if i then hasIcon[tonumber(i)] = true end
  end
  local insertAt = #tb.lines
  while insertAt > 0 and tb.lines[insertAt] == '' do insertAt = insertAt - 1 end
  local added, iconed = 0, 0
  for _, t in ipairs(ids) do
    if t.label and t.id ~= 0 then
      local cmd = cmdString(t.id)
      local idx = have[cmd]
      if not idx then
        maxIdx = maxIdx + 1; idx = maxIdx
        insertAt = insertAt + 1
        table.insert(tb.lines, insertAt, ('item_%d=%s %s'):format(idx, cmd, t.label))
        added = added + 1
      end
      -- give our buttons their icon; an icon the user picked is never replaced
      if t.icon and not hasIcon[idx] then
        insertAt = insertAt + 1
        table.insert(tb.lines, insertAt, ('icon_%d=%s'):format(idx, t.icon))
        hasIcon[idx] = true
        iconed = iconed + 1
      end
    end
  end
  if added == 0 and iconed == 0 then say('= Toolbar "' .. tb.name .. '" already has the buttons and icons'); return false end
  if exists(iniPath) and not exists(iniPath .. '.dreamscape-spat-backup') and
      not writeFile(iniPath .. '.dreamscape-spat-backup', text) then
    say('! Toolbar backup failed; menu left unchanged')
    return false
  end
  if writeFile(iniPath, iniText(order)) then
    say(('+ Toolbar "%s": %d button(s) added, %d icon(s) set'):format(tb.name, added, iconed))
    return true
  end
  say('! Could not write reaper-menu.ini (permissions?)')
  return false
end

---------------------------------------------------------------------------
local function main()
  local pkgDir = ({ reaper.get_action_context() })[2]:match('^(.*)[/\\]')
  local res = reaper.GetResourcePath()

  if not canWrite(res) or not canWrite(res .. SEP .. 'Scripts') then
    reaper.MB('REAPER cannot write to its own folder:\n' .. res .. '\n\n' ..
      'Fix the permission once in Terminal, then run this installer again:\n\n' ..
      'sudo chown -R $(whoami) "' .. res .. '"', TOOLBOX, 0)
    return
  end

  local labels = {}
  for _, tool in ipairs(FILES) do labels[#labels+1] = tool.toolbar end
  local ok = reaper.MB(TOOLBOX .. ' ' .. VERSION .. ' will:\n\n' ..
    'Install scripts, icons and toolbar buttons for:\n' .. table.concat(labels, ', ') .. '\n\n' ..
    'Close any open tool windows before installing. Continue?', TOOLBOX, 1)
  if ok ~= 1 then return end

  local ids = installScripts(pkgDir, res)
  installIcons(pkgDir, res)
  local tbChanged = addToolbarButtons(res, ids)
  reaper.SetExtState(TOOLBOX, 'version', VERSION, true)

  reaper.MB(table.concat(log, '\n') ..
    (tbChanged and '\n\nRestart REAPER now to see the new toolbar buttons.\n(Do not edit toolbars before restarting.)' or ''),
    TOOLBOX .. ' - done', 0)
end

main()
