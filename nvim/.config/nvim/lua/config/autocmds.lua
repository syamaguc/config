-- LazyVim already handles yank highlighting and restoring the cursor position.
-- Never assign quit mappings to editable Markdown buffers.
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("UserCloseUtilityWindows", { clear = true }),
  pattern = { "qf", "help", "man", "lspinfo", "lspsaga", "spectre_panel", "DressingSelect" },
  callback = function(event)
    vim.keymap.set("n", "<Esc>", "<cmd>close<CR>", {
      buffer = event.buf, silent = true, desc = "Close utility window",
    })
  end,
})
