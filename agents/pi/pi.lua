-- agents/pi/pi.lua: Pi. Pi opens its session file only to append a message, so
-- its open files tell nothing. The conversation is picked out of the folder's
-- session directory: the one written since the process started, or the one the
-- command line names. Implements the Agent protocol (core/agent_protocol.lua).

local shell, folder = ...

local command_line = assert(loadfile(folder .. "/../codex/command_line.lua"))(shell)

local UUID = "%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x"

-- "mtime name" per session file in the folder given as $1.
local LIST_SESSIONS = [[
for f in "$1"/*.jsonl; do
  [ -e "$f" ] || continue
  m=$(stat -c %Y "$f" 2>/dev/null || stat -f %m "$f" 2>/dev/null) || continue
  printf '%s %s\n' "$m" "${f##*/}"
done
]]

local pi = {
  name = "pi",
  programs = { "pi" },
}

function pi.is_valid_id(id) return shell.is_uuid(id) end

function pi.resume_command(id) return "pi --session " .. id end

-- The value of option `name` in a command line, or nil.
local function option_value(argv, name)
  for i = 2, #argv do
    if argv[i] == name and argv[i + 1] then return argv[i + 1] end
  end
end

-- Whether a command line has flag `name`.
local function has_flag(argv, name)
  for i = 2, #argv do
    if argv[i] == name then return true end
  end
  return false
end

-- The conversation a command line names: `--session <path|id>` or
-- `--session-id <id>`, or nil.
local function named_session(argv)
  local value = option_value(argv, "--session") or option_value(argv, "--session-id")
  if not value then return nil end
  if shell.is_uuid(value) then return value end
  local id = value:match("_(" .. UUID .. ")%.jsonl$")
  if id and shell.is_uuid(id) then return id end
  return nil
end

-- The folder Pi keeps a project's conversations in. A custom folder
-- (--session-dir, or PI_CODING_AGENT_SESSION_DIR) holds them directly.
local function session_dir(host, cwd, argv)
  local custom = option_value(argv, "--session-dir") or host.getenv("PI_CODING_AGENT_SESSION_DIR")
  if custom then return custom end
  local agent_dir = host.getenv("PI_CODING_AGENT_DIR") or (host.home .. "/.pi/agent")
  local encoded = cwd:gsub("^/", ""):gsub("[/\\:]", "-")
  return agent_dir .. "/sessions/--" .. encoded .. "--"
end

-- The session files in `dir`, as { mtime = epoch seconds, id = UUID }.
local function sessions_in(host, dir)
  local result = host.exec({ "/bin/sh", "-c", LIST_SESSIONS, "sh", dir }, { timeout = 5 })
  if not (result and result.ok and type(result.stdout) == "string") then return nil end
  local sessions = {}
  for line in result.stdout:gmatch("[^\n]+") do
    local mtime, name = line:match("^(%d+)%s+(.+)$")
    local id = name and name:match("_(" .. UUID .. ")%.jsonl$")
    if id and shell.is_uuid(id) then sessions[#sessions + 1] = { mtime = tonumber(mtime), id = id } end
  end
  return sessions
end

function pi.detect(_, foreground, _, host)
  local age_seconds, argv = command_line.read(host, foreground.pid)
  if not age_seconds then return nil end

  local named = named_session(argv)
  if named then return { id = named, cwd = foreground.cwd } end

  local sessions = sessions_in(host, session_dir(host, foreground.cwd, argv))
  if not sessions then return nil end

  -- `--continue` picks the most recently written conversation in the folder,
  -- however old.
  if has_flag(argv, "--continue") or has_flag(argv, "-c") then
    local newest
    for _, session in ipairs(sessions) do
      if not newest or session.mtime > newest.mtime then newest = session end
    end
    return newest and { id = newest.id, cwd = foreground.cwd } or nil
  end

  -- Written since the process started (2 seconds' slack). Another Pi in the
  -- folder has written since then too: which one is this process's can't be
  -- told, so it isn't guessed.
  local since = host.now() - age_seconds - 2
  local candidates = {}
  for _, session in ipairs(sessions) do
    if session.mtime >= since then candidates[#candidates + 1] = session end
  end
  if #candidates == 1 then return { id = candidates[1].id, cwd = foreground.cwd } end
  return nil
end

return pi
