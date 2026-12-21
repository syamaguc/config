#!/usr/bin/env python3
"""Offline invariants for the shared Ghostty and Yazi configurations."""
from pathlib import Path
import tomllib

ROOT = Path(__file__).resolve().parents[2]
config = ROOT / 'ghostty/.config/ghostty/config.ghostty'
alacritty = ROOT / 'alacritty/.config/alacritty'
colors = tomllib.loads((alacritty / 'color.toml').read_text())['colors']
old = tomllib.loads((alacritty / 'alacritty.toml').read_text())
single, palette, bindings = {}, {}, {}
for line in config.read_text().splitlines():
    line = line.strip()
    if not line or line.startswith('#'):
        continue
    key, value = map(str.strip, line.split('=', 1))
    if key in {'palette', 'keybind'}:
        name, item = value.split('=', 1)
        dest = palette if key == 'palette' else bindings
        assert name not in dest, f'Duplicate {key}: {name}'
        dest[name] = item
    else:
        assert key not in single, f'Duplicate {key}'
        single[key] = value

for i, (group, field) in enumerate((g, f) for g in ('normal', 'bright')
                                   for f in ('black', 'red', 'green', 'yellow', 'blue', 'magenta', 'cyan', 'white')):
    assert palette[str(i)] == colors[group][field]
for item in colors['indexed_colors']:
    assert palette[str(item['index'])] == item['color']
assert single['background'] == colors['primary']['background']
assert single['foreground'] == colors['primary']['foreground']
assert single['selection-background'] == colors['selection']['background']
assert single['cursor-color'] == colors['cursor']['cursor']
assert float(single['background-opacity']) == old['window']['opacity']
assert int(single['window-padding-x']) == old['window']['padding']['x']
assert int(single['window-padding-y']) == old['window']['padding']['y']
assert single['font-family'] == old['font']['normal']['family']
# The shared Ghostty profile uses a larger size for 4K displays.
assert float(single['font-size']) == 18, "Expected Ghostty's 18pt 4K setting"
assert single['copy-on-select'] == 'false'
assert bindings['ctrl+shift+c'] == 'copy_to_clipboard'
assert bindings['ctrl+shift+v'] == 'paste_from_clipboard'
assert not any(k in bindings for k in ('ctrl+a', 'ctrl+h', 'ctrl+j', 'ctrl+k', 'ctrl+l', 'ctrl+r'))
print('[PASS] Ghostty preserves the Alacritty palette, geometry, font family and tmux/shell keys')

# Yazi settings are deliberately small, so upstream handlers and keymaps stay intact.
yazi = ROOT / 'yazi/.config/yazi'
settings = tomllib.loads((yazi / 'yazi.toml').read_text())
theme = tomllib.loads((yazi / 'theme.toml').read_text())
assert set(settings) == {'mgr', 'preview'}
assert settings['mgr']['ratio'] == [1, 3, 4]
assert settings['preview']['max_width'] == 1920
assert settings['preview']['max_height'] == 1080
assert theme['indicator']['current']['bg'] == colors['selection']['background']
assert theme['tabs']['active']['bg'] == colors['normal']['blue']
assert theme['status']['overall']['fg'] == colors['primary']['foreground']
print('[PASS] Yazi preview layout and Tokyo Night theme')
