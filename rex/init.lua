-- Migrated from ~/.tmux.conf. The tmux prefix is ctrl+b.

-- Press the prefix twice to send ctrl+b to the program in the pane.
rex.bind("ctrl+b>ctrl+b", "pane.send_key", { key = "ctrl+b" })

-- Splits
rex.bind("ctrl+b>shift+\\", "pane.split", { direction = "right" })
rex.bind("ctrl+b>-", "pane.split", { direction = "down" })

-- Pane focus, without the prefix
rex.bind("ctrl+shift+left", "pane.focus", { direction = "left" })
rex.bind("ctrl+shift+right", "pane.focus", { direction = "right" })
rex.bind("ctrl+shift+up", "pane.focus", { direction = "up" })
rex.bind("ctrl+shift+down", "pane.focus", { direction = "down" })

-- Project picker: lists mission control's projects and opens the chosen one in
-- a session of its own, or goes back to that session if it's already open.
-- mc's own launcher needs tmux, so inside Rex this does that half.
local function exists(dir)
  local handle = io.open(dir)
  if handle then handle:close() end
  return handle ~= nil
end

local function projects()
  local home = os.getenv("HOME")
  local file = io.open(home .. "/.config/mission-control/progress.toml")
  if file == nil then error("mission control's progress.toml was not found", 0) end
  local order = { active = 1, blocked = 2, paused = 3, ignored = 4, done = 5 }
  local found, current = {}, nil
  for line in file:lines() do
    local name = line:match('^%[projects%."(.-)"%]')
    if name then
      current = { name = name }
      found[#found + 1] = current
    elseif line:match("^%[") then
      current = nil
    elseif current then
      local key, value = line:match('^(%w+)%s*=%s*"(.-)"')
      if key then current[key] = value end
    end
  end
  file:close()

  local items = {}
  for _, p in ipairs(found) do
    -- Archived projects and folders that no longer exist are left out.
    local dir = p.path and p.path:gsub("^~", home)
    if dir and order[p.status] and exists(dir) then
      items[#items + 1] = {
        id = dir, title = p.name, icon = "folder",
        subtitle = p.phase, detail = p.status, rank = order[p.status],
      }
    end
  end
  table.sort(items, function(a, b)
    if a.rank ~= b.rank then return a.rank < b.rank end
    return a.title < b.title
  end)
  for _, item in ipairs(items) do item.rank = nil end
  return items
end

-- Claude may rename a session after its task, so the sessions opened here are
-- remembered as well. A config reload clears this, and the name is used instead.
local opened = {}

local function find_session(name, dir)
  local list, err = rex.call("session.list")
  if list == nil then error(err, 0) end
  local remembered
  for _, s in ipairs(list.sessions or {}) do
    if s.label == name then return s.session_id end
    if s.session_id == opened[dir] then remembered = s.session_id end
  end
  return remembered
end

local function create_session(name, dir)
  local created, err = rex.call("session.create", {
    label = name,
    initial_windows = { {
      layout = rex.layout.block{
        flavor  = "com.superlogical.terminal.shell",
        options = { cwd = dir },
      },
    } },
  })
  if created == nil then error(err, 0) end
  return created.session_id
end

rex.action{
  name  = "open_project",
  title = "Open Project…",
  keywords = "mission control mc",
  run   = function()
    local items = projects()
    local dir = rex.ui.pick{
      title = "Open project", placeholder = "Filter projects", items = items,
    }
    if dir == nil then return end
    local name
    for _, item in ipairs(items) do
      if item.id == dir then name = item.title end
    end
    opened[dir] = find_session(name, dir) or create_session(name, dir)
    rex.client.queue("session.select", { session_id = opened[dir] })
  end,
}

rex.bind("shift+cmd+o", "open_project")
