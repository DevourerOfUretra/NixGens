local SYSTEM_PROFILE = "/nix/var/nix/profiles/system"
local PROFILE_PREFIX = SYSTEM_PROFILE .. "-"
local FLAKE = "/etc/nixos#nixos"
local KEEP_GENERATIONS = 5
local TERMINAL_SUFFIX = "; printf '\\nPress Enter to close '; read _"

local status = "loading"
local gens = {}
local errorText = nil

local view = "list"
local diffStatus = "loading"
local diffFrom = nil
local diffTo = nil
local diffText = ""
local diffError = nil

local cleanConfirm = false

local showDiff

local function flakeRef()
  local value = noctalia.getConfig("flake")
  if type(value) == "string" then
    local trimmed = noctalia.string.trim(value)
    if trimmed ~= "" then
      return trimmed
    end
  end
  return FLAKE
end

local function keepCount()
  local value = tonumber(noctalia.getConfig("keep_generations"))
  if value and value >= 1 then
    return math.floor(value)
  end
  return KEEP_GENERATIONS
end

local function renderLoading()
  panel.render(ui.column({
    fill = "surface_container/0.6",
    padding = 16,
    gap = 12,
    flexGrow = 1,
    align = "center",
    justify = "center",
  }, {
    ui.glyph({ name = "loader", size = 28, color = "primary" }),
    ui.label({ text = "Loading generations…", color = "on_surface" }),
  }))
end

local function renderError()
  panel.render(ui.column({
    fill = "surface_container/0.6",
    padding = 16,
    gap = 12,
    flexGrow = 1,
  }, {
    ui.label({ text = "Error", fontSize = 18, fontWeight = "bold", color = "primary" }),
    ui.label({ text = errorText or "Failed to load generations", color = "on_surface" }),
    ui.button({ text = "Retry", variant = "primary", onClick = "onRetry" }),
  }))
end

local function renderList()
  local rows = {}
  for i, gen in ipairs(gens) do
    local current = gen.current == true
    local color = current and "primary" or "on_surface"
    local prev = gens[i + 1]
    local children = {
      ui.label({
        text = tostring(gen.generation),
        fontSize = 18,
        fontWeight = "bold",
        color = color,
        width = 48,
      }),
      ui.column({ gap = 2, flexGrow = 1 }, {
        ui.label({ text = tostring(gen.date or ""), color = color }),
        ui.label({
          text = "NixOS " .. tostring(gen.nixosVersion or "?") .. " · kernel " .. tostring(gen.kernelVersion or "?"),
          color = "on_surface",
          fontSize = 12,
        }),
      }),
    }
    if current then
      table.insert(children, ui.label({ text = "current", color = "primary" }))
    end
    if prev then
      local fromGen = prev.generation
      local toGen = gen.generation
      table.insert(children, ui.button({
        key = "diff-" .. tostring(toGen),
        text = "Changes",
        variant = "ghost",
        controlSize = "sm",
        onClick = function()
          showDiff(fromGen, toGen)
        end,
      }))
    end
    table.insert(rows, ui.row({
      key = tostring(gen.generation),
      gap = 12,
      align = "center",
      padding = 10,
      radius = 8,
      fill = "surface_container/0.6",
    }, children))
  end
  panel.render(ui.column({
    fill = "surface_container/0.6",
    padding = 16,
    gap = 12,
    flexGrow = 1,
  }, {
    ui.label({ text = "NixOS Generations", fontSize = 18, fontWeight = "bold", color = "primary" }),
    ui.scroll({ flexGrow = 1, gap = 8 }, rows),
    ui.separator({ spacing = 4 }),
    ui.row({ gap = 8, align = "center" }, {
      ui.button({ text = "Switch", variant = "primary", onClick = "onSwitch" }),
      ui.button({ text = "Boot", onClick = "onBoot" }),
      ui.button({
        text = cleanConfirm and ("Are you sure? The last " .. tostring(keepCount()) .. " will remain") or "Clean up",
        variant = "destructive",
        onClick = "onClean",
      }),
    }),
  }))
end

local function renderDiff()
  local body
  if diffStatus == "loading" then
    body = ui.column({
      gap = 12,
      flexGrow = 1,
      align = "center",
      justify = "center",
    }, {
      ui.glyph({ name = "loader", size = 28, color = "primary" }),
      ui.label({ text = "Calculating changes…", color = "on_surface" }),
    })
  elseif diffStatus == "error" then
    body = ui.column({ gap = 12, flexGrow = 1 }, {
      ui.label({ text = "Error", fontSize = 18, fontWeight = "bold", color = "primary" }),
      ui.label({ text = diffError or "Failed to get changes", color = "on_surface" }),
    })
  else
    local lines = {}
    for line in string.gmatch(diffText, "[^\n]+") do
      table.insert(lines, ui.label({ text = line, color = "on_surface", fontSize = 12 }))
    end
    if #lines == 0 then
      table.insert(lines, ui.label({ text = "No changes", color = "on_surface" }))
    end
    body = ui.scroll({ flexGrow = 1, gap = 4 }, lines)
  end

  panel.render(ui.column({
    fill = "surface_container/0.6",
    padding = 16,
    gap = 12,
    flexGrow = 1,
  }, {
    ui.row({ gap = 12, align = "center" }, {
      ui.button({ text = "Back", variant = "ghost", controlSize = "sm", onClick = "onBack" }),
      ui.label({
        text = "Changes: " .. tostring(diffFrom) .. " → " .. tostring(diffTo),
        fontSize = 18,
        fontWeight = "bold",
        color = "primary",
        flexGrow = 1,
      }),
    }),
    body,
  }))
end

local function render()
  if view == "diff" then
    renderDiff()
  elseif status == "loading" then
    renderLoading()
  elseif status == "error" then
    renderError()
  else
    renderList()
  end
end

showDiff = function(fromGen, toGen)
  view = "diff"
  diffStatus = "loading"
  diffFrom = fromGen
  diffTo = toGen
  diffError = nil
  diffText = ""
  render()
  noctalia.runAsync({
    "nix",
    "store",
    "diff-closures",
    PROFILE_PREFIX .. tostring(fromGen) .. "-link",
    PROFILE_PREFIX .. tostring(toGen) .. "-link",
  }, function(result)
    if view ~= "diff" or diffFrom ~= fromGen or diffTo ~= toGen then
      return
    end
    if result.timedOut then
      diffStatus = "error"
      diffError = "Command timed out"
      render()
      return
    end
    if result.exitCode ~= 0 then
      diffStatus = "error"
      diffError = noctalia.string.trim(result.stderr or "")
      if diffError == "" then
        diffError = "Command exited with code " .. tostring(result.exitCode)
      end
      render()
      return
    end
    local out = result.stdout or ""
    out = out:gsub("\27%[[%d;]*m", "")
    diffText = noctalia.string.trim(out)
    diffStatus = "ready"
    render()
  end, 60000)
end

local function load()
  view = "list"
  status = "loading"
  errorText = nil
  render()
  noctalia.runAsync({ "nixos-rebuild", "list-generations", "--json" }, function(result)
    if result.timedOut then
      status = "error"
      errorText = "Command timed out"
      render()
      return
    end
    if result.exitCode ~= 0 then
      status = "error"
      errorText = noctalia.string.trim(result.stderr or "")
      if errorText == "" then
        errorText = "Command exited with code " .. tostring(result.exitCode)
      end
      render()
      return
    end
    local data, err = noctalia.json.decode(result.stdout or "")
    if not data then
      status = "error"
      errorText = "Failed to parse JSON: " .. tostring(err)
      render()
      return
    end
    gens = data
    status = "ready"
    render()
  end, 15000)
end

function onOpen(_context)
  load()
end

function onRetry()
  load()
end

function onBack()
  view = "list"
  render()
end

function onSwitch()
  cleanConfirm = false
  noctalia.runInTerminal("sudo nixos-rebuild switch --flake " .. flakeRef() .. TERMINAL_SUFFIX)
  render()
end

function onBoot()
  cleanConfirm = false
  noctalia.runInTerminal("sudo nixos-rebuild boot --flake " .. flakeRef() .. TERMINAL_SUFFIX)
  render()
end

function onClean()
  if not cleanConfirm then
    cleanConfirm = true
    render()
    return
  end
  cleanConfirm = false
  local cmd = "sudo nix-env -p " .. SYSTEM_PROFILE
    .. " --delete-generations +" .. tostring(keepCount())
    .. " && sudo nix-collect-garbage"
    .. " && sudo " .. SYSTEM_PROFILE .. "/bin/switch-to-configuration boot"
    .. TERMINAL_SUFFIX
  noctalia.runInTerminal(cmd)
  render()
end
