-- Tests for agents/pi-bolt, through the Agent protocol only, with a fake host.

return function(t, core, agents)
  local pi_bolt, pi, fake_host = agents.by_name["pi-bolt"], agents.by_name.pi, core.fakes.host
  local A = core.fakes.A
  local pane = { block_id = "block:1", session = "s" }

  -- A Pi-Bolt host: its process's command line (10 seconds old), nothing
  -- written since it started.
  local function pi_bolt_host(command_line)
    return fake_host({
      commands = {
        ps = { ok = true, stdout = "00:10 " .. command_line .. "\n" },
        ["/bin/sh"] = { ok = true, stdout = "" },
      },
    })
  end

  t("pi-bolt: registered beside Pi and resumes as itself", function(eq)
    eq(pi_bolt ~= nil, true)
    eq(agents.by_program["pi-bolt"], pi_bolt)
    eq(agents.by_program["pi"], pi)
    eq(pi_bolt.name, "pi-bolt")
    eq(pi_bolt.resume_command(A), "pi-bolt --session " .. A)
  end)

  t("pi-bolt: detects the session its command line names", function(eq)
    local found = pi_bolt.detect(pane, { pid = 7, cwd = "/q" }, {}, pi_bolt_host("pi-bolt --session " .. A))
    eq(found and found.id, A)
    eq(found and found.cwd, "/q")
    -- Nothing named and nothing written since it started: no guess.
    eq(pi_bolt.detect(pane, { pid = 7, cwd = "/q" }, {}, pi_bolt_host("pi-bolt")), nil)
  end)
end
