#!/usr/bin/env python3
"""Parse config formats; no code execution or writes to real configuration."""
import ast
import json
import sys
import tomllib
from pathlib import Path

root = Path(sys.argv[1])
files = [*sorted((root / 'alacritty/.config/alacritty').glob('*.toml')),
         root / 'aerospace/.config/aerospace/aerospace.toml',
         root / 'mise/.config/mise/config.toml',
         root / 'nvim/.config/nvim/lazyvim.json',
         root / 'nvim/.config/nvim/lazy-lock.json',
         root / 'nvim/.config/nvim/.neoconf.json',
         root / 'nvim/.config/nvim/stylua.toml',
         root / 'ranger/.config/ranger/commands.py',
         root / 'lazygit/.config/lazygit/config.yml',
         root / '.github/workflows/bootstrap-test.yml']
assert (root / 'alacritty/.config/alacritty/alacritty.toml') in files
for path in files:
    data = path.read_text(encoding='utf-8')
    if path.suffix == '.toml':
        parsed = tomllib.loads(data)
        if path.name == 'config.toml' and 'mise' in path.parts:
            required = {'python','uv','node','bun','pnpm','go','deno','npm:neovim'}
            assert required <= set(parsed['tools']), f'Missing runtime definitions: {required-set(parsed["tools"])}'
            assert {'common','pynvim','tpm'} <= set(parsed['tasks'])
    elif path.suffix == '.json':
        parsed = json.loads(data)
        if path.name == 'lazy-lock.json':
            assert {'LazyVim','denops.vim','skkeleton','nvim-cmp','cmp-skkeleton'} <= set(parsed)
    elif path.suffix == '.py':
        ast.parse(data, filename=str(path))
    elif path.suffix in {'.yaml', '.yml'}:
        import yaml
        parsed = yaml.safe_load(data)
        assert isinstance(parsed, dict)
        if path.name == 'bootstrap-test.yml':
            # YAML 1.1 safe_load treats `on` as True; BaseLoader preserves key text.
            workflow = yaml.load(data, Loader=yaml.BaseLoader)
            assert {'on','jobs'} <= set(workflow)
            assert {'archlinux','macos','workflow-lint'} <= set(workflow['jobs'])
        else:
            assert isinstance(parsed.get('gui'), dict)
    print('[PASS]', path.relative_to(root))
