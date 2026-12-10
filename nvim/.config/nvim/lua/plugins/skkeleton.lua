local function dictionary_paths()
  local config = vim.fn.stdpath("config") .. "/skk"
  local data = vim.fn.stdpath("data") .. "/skk"
  local old = config .. "/user.dict"
  local user = data .. "/user.dict"
  local ok, err = pcall(vim.fn.mkdir, data, "p", 448) -- 0700
  if not ok or vim.fn.isdirectory(data) == 0 then
    vim.notify("SKK: cannot create dictionary directory: " .. tostring(err), vim.log.levels.WARN)
    return config .. "/SKK-JISYO.L", old
  end
  -- Copy the old dictionary only once. Never overwrite an existing new dictionary.
  if not vim.uv.fs_lstat(user) and vim.fn.filereadable(old) == 1 then
    local copied, reason = vim.uv.fs_copyfile(old, user, 1) -- UV_FS_COPYFILE_EXCL
    if not copied and not vim.uv.fs_lstat(user) then
      vim.notify("SKK: dictionary migration failed: " .. tostring(reason), vim.log.levels.WARN)
      return config .. "/SKK-JISYO.L", old
    end
  end
  return config .. "/SKK-JISYO.L", user
end

return {
  {
    "vim-skk/skkeleton",
    dependencies = { "vim-denops/denops.vim" },
    config = function()
      local global_dict, user_dict = dictionary_paths()
      vim.fn["skkeleton#config"]({
        eggLikeNewline = true,
        globalDictionaries = { global_dict },
        userDictionary = user_dict,
      })
      vim.keymap.set({ "i", "c" }, "<C-j>", "<Plug>(skkeleton-toggle)", { desc = "Toggle SKK" })
      vim.api.nvim_create_user_command("DenopsCacheReload", function()
        vim.fn["denops#cache#update"]({ reload = true })
      end, { bang = true })
    end,
  },
  {
    "delphinus/skkeleton_indicator.nvim",
    dependencies = { "vim-skk/skkeleton" },
    config = function()
      local function highlights()
        local colors = {
          Eiji = "#7aa2f7", Hira = "#9ece6a", Kata = "#bb9af7",
          Hankata = "#7dcfff", Zenkaku = "#e0af68", Abbrev = "#f7768e",
        }
        for mode, color in pairs(colors) do
          vim.api.nvim_set_hl(0, "SkkeletonIndicator" .. mode, { fg = color, bg = "#24283b", bold = true })
        end
      end
      highlights()
      vim.api.nvim_create_autocmd("ColorScheme", {
        group = vim.api.nvim_create_augroup("UserSkkeletonIndicator", { clear = true }),
        callback = highlights,
      })
      require("skkeleton_indicator").setup({})
    end,
  },
  {
    "hrsh7th/nvim-cmp",
    dependencies = { "vim-skk/skkeleton", "uga-rosa/cmp-skkeleton" },
    opts = function(_, opts)
      opts.sources = opts.sources or {}
      for _, source in ipairs(opts.sources) do
        if source.name == "skkeleton" then return end
      end
      table.insert(opts.sources, { name = "skkeleton" })
    end,
  },
}
