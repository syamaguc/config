-- Run with actual plugins loaded in the isolated copy, after Lazy restore.
local function fail(message)
  io.stderr:write(message .. "\n")
  vim.cmd("cquit 1")
end
local ok, err = pcall(function()
  local plugins = require("lazy.core.config").plugins
  for _, name in ipairs({ "LazyVim", "denops.vim", "skkeleton", "nvim-cmp", "cmp-skkeleton", "noice.nvim" }) do
    assert(plugins[name] and vim.fn.isdirectory(plugins[name].dir) == 1, "missing plugin: " .. name)
  end
  local lock = vim.json.decode(table.concat(vim.fn.readfile(vim.env.DOTFILES_TEST_LOCK), "\n"))
  for name, plugin in pairs(plugins) do
    if lock[name] and vim.fn.isdirectory(plugin.dir .. "/.git") == 1 then
      local result = vim.system({ "git", "-C", plugin.dir, "rev-parse", "HEAD" }, { text = true }):wait()
      assert(result.code == 0 and vim.trim(result.stdout) == lock[name].commit, "lock mismatch: " .. name)
    end
  end
  assert(vim.fn.executable(vim.g.python3_host_prog or "") == 1, "Python provider missing")
  assert(vim.fn.executable(vim.g.node_host_prog or "") == 1, "Node provider missing")
  assert(vim.fn.executable(vim.g["denops#deno"] or "") == 1, "Deno missing")
  assert(vim.fn.maparg("<C-j>", "i"):find("skkeleton%-toggle"), "SKK toggle missing")
  assert(vim.wait(90000, function()
    local success, status = pcall(vim.fn["denops#server#status"])
    return success and status == "running"
  end, 200), "Denops did not reach running state")
  assert(vim.wait(90000, function()
    local success, loaded = pcall(vim.fn["denops#plugin#is_loaded"], "skkeleton")
    return success and (loaded == 1 or loaded == true)
  end, 200), "SKK Denops plugin did not load")
  assert(vim.fn.filereadable(vim.fn.stdpath("data") .. "/skk/user.dict") == 1, "SKK dictionary migration failed")
  require("lazy").load({ plugins = { "nvim-cmp", "noice.nvim" } })
  local sources = require("cmp").get_config().sources
  assert(vim.iter(sources):any(function(source) return source.name == "skkeleton" end), "SKK completion source missing")
  assert(vim.v.errmsg == "", "Neovim error: " .. vim.v.errmsg)
end)
if not ok then fail(tostring(err)) end
print("[PASS] Neovim startup, providers, plugins, Denops, SKK mapping, dictionary and completion")
