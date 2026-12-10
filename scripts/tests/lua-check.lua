-- nvim -l executes this file without loading user plugins.
local root = assert(arg[1], "missing config root")
local files = vim.fn.globpath(root, "**/*.lua", false, true)
assert(#files > 0, "no Lua config files found")
for _, file in ipairs(files) do
  local fn, err = loadfile(file)
  if not fn then io.stderr:write(err .. "\n"); vim.cmd("cquit 1") end
end
print("[PASS] Lua syntax: " .. #files .. " files")
