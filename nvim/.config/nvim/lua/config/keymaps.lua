-- Preserve the original shortcuts, but use normal quit unless discard is explicit.
local function smart_quit()
  local buf = vim.api.nvim_get_current_buf()
  if not vim.bo[buf].modified then
    vim.cmd.quit()
    return
  end
  local win = vim.api.nvim_get_current_win()
  vim.ui.select({ "Save and quit", "Discard and quit", "Cancel" }, {
    prompt = "Unsaved changes:",
  }, function(choice)
    if not vim.api.nvim_win_is_valid(win) or vim.api.nvim_win_get_buf(win) ~= buf then
      return
    end
    vim.api.nvim_win_call(win, function()
      if choice == "Save and quit" then
        vim.cmd("wq")
      elseif choice == "Discard and quit" then
        vim.cmd("q!")
      end
    end)
  end)
end
vim.keymap.set("n", "<leader><Esc>", smart_quit, { desc = "Quit with confirmation" })
vim.keymap.set("n", "<leader>q", smart_quit, { desc = "Quit with confirmation" })
vim.keymap.set("n", "<leader>fw", function()
  require("fzf-lua").grep_cword()
end, { desc = "Find word under cursor" })
-- The old command-line W mapping invoked sudo tee on an unescaped file name.
-- Use sudoedit from the shell for privileged files instead.
