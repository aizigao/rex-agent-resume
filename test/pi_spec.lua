-- Tests for agents/pi, through the Agent protocol only, with a fake host.

return function(t, core, agents)
  local pi, fake_host = agents.by_name.pi, core.fakes.host
  local A, B = core.fakes.A, core.fakes.B
  local pane = { block_id = "block:1", session = "s" }

  -- A Pi host: the process's command line (10 seconds old) and the session
  -- files in the folder, as "mtime name" lines.
  local function pi_host(command_line, session_files)
    local stdout = ""
    for _, session in ipairs(session_files or {}) do
      stdout = stdout .. session.mtime .. " " .. session.mtime .. "_" .. session.id .. ".jsonl\n"
    end
    return fake_host({
      commands = {
        ps = { ok = true, stdout = "00:10 " .. command_line .. "\n" },
        ["/bin/sh"] = { ok = true, stdout = stdout },
      },
    })
  end
  local function in_folder(cwd) return { pid = 7, cwd = cwd } end
  local OLD, FRESH = 100, 995 -- the fake host's now is 1000; the process is 10 seconds old

  t("pi: detect from the folder's session directory", function(eq)
    -- Written since the process started: that one.
    local found = pi.detect(pane, in_folder("/q"), {}, pi_host("pi", { { id = A, mtime = FRESH } }))
    eq(found and found.id, A)
    eq(found and found.cwd, "/q")
    -- Written before it started (the last run's conversation): nothing to record now.
    eq(pi.detect(pane, in_folder("/q"), {}, pi_host("pi", { { id = A, mtime = OLD } })), nil)
    -- Two written since (another Pi in the folder): not guessed.
    eq(pi.detect(pane, in_folder("/q"), {}, pi_host("pi", {
      { id = A, mtime = FRESH }, { id = B, mtime = FRESH } })), nil)
  end)

  t("pi: detect a resumed or continued conversation", function(eq)
    -- `pi --session A`, nothing written since.
    local found = pi.detect(pane, in_folder("/q"), {}, pi_host("pi --session " .. A, { { id = A, mtime = OLD } }))
    eq(found and found.id, A)
    -- `pi --session-id A`.
    found = pi.detect(pane, in_folder("/q"), {}, pi_host("pi --session-id " .. A, {}))
    eq(found and found.id, A)
    -- `pi --session <path>`.
    found = pi.detect(pane, in_folder("/q"), {},
      pi_host("pi --session /x/sessions/--q--/2026-01-01T00-00-00-000Z_" .. B .. ".jsonl", {}))
    eq(found and found.id, B)
    -- `pi --continue`: the most recently written conversation in the folder.
    found = pi.detect(pane, in_folder("/q"), {}, pi_host("pi --continue",
      { { id = A, mtime = OLD }, { id = B, mtime = OLD + 5 } }))
    eq(found and found.id, B)
  end)
end
