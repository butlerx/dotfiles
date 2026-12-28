-- setup Copilot
require("copilot").setup({
  panel = { enabled = false },
})
-- copilot-cmp's latest revision still uses client.is_stopped(), deprecated in
-- Neovim 0.13. Keep completion working until upstream adopts the method call.
local source = require("copilot_cmp.source")
source.is_available = function(self)
  if self.client:is_stopped() or self.client.name ~= "copilot" then
    return false
  end
  return next(vim.lsp.get_clients({ bufnr = vim.api.nvim_get_current_buf(), id = self.client.id })) ~= nil
end
require("copilot_cmp").setup()

require("render-markdown").setup({
  file_types = { "markdown" },
  latex = { enabled = false },
  yaml = { enabled = false },
})
