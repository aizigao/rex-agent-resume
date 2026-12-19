-- agents/pi-bolt/pi-bolt.lua: Pi-Bolt, which keeps its sessions in Pi's
-- folders, so detection is Pi's. Only its name, program and resume command
-- differ, so a Pi-Bolt pane is recorded and resumed as Pi-Bolt.
-- Implements the Agent protocol (core/agent_protocol.lua).

local shell, folder = ...

local pi = assert(loadfile(folder .. "/../pi/pi.lua"))(shell, folder .. "/../pi")

local pi_bolt = {
  name = "pi-bolt",
  programs = { "pi-bolt" },
  is_valid_id = pi.is_valid_id,
  resume_command = function(id) return "pi-bolt --session " .. id end,
  detect = pi.detect,
}

return pi_bolt
