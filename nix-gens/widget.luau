function update()
  barWidget.render(ui.image({
    path = "nixos.svg",
    width = 18,
    height = 18,
    colorize = true,
  }))
end

function onClick()
  noctalia.togglePanel("devourerofuretra/nix-gens:panel")
end
