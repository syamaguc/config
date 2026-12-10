-- Resolve providers before LazyVim initializes. Never pin a mise Python version.
local python = vim.fn.exepath("pynvim-python")
if python ~= "" then
  vim.g.python3_host_prog = python
end
local node = vim.fn.exepath("neovim-node-host")
if node ~= "" then
  vim.g.node_host_prog = node
end
local deno = vim.fn.exepath("deno")
if deno ~= "" then
  vim.g["denops#deno"] = deno
end
require("config.lazy")
