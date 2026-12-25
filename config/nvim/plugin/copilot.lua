-- setup Copilot
require("copilot").setup({
  panel = { enabled = false },
})
require("copilot_cmp").setup()

require("render-markdown").setup({
  file_types = { "markdown" },
  latex = { enabled = false },
  yaml = { enabled = false },
})
