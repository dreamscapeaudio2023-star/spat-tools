"""Check script/toolbar coverage and three-state REAPER icon sizes."""
import re
import struct
from pathlib import Path

root = Path(__file__).resolve().parent
installer, = root.glob('Dreamscape_*Install.lua')
entries = re.findall(r"src = '([^']+)',\s*toolbar = '([^']+)',\s*icon = '([^']+)'", installer.read_text())
sources = {f.relative_to(root).as_posix() for f in root.glob('*/Dreamscape_*.lua')}
assert entries and sources == {s for s, _, _ in entries}, "All actions need toolbar entries"
for col in zip(*entries):
    assert len(set(col)) == len(entries), "Duplicate action, label or icon"
for sub, size in [('', 30), ('150', 45), ('200', 60)]:
    folder = root / 'icons' / 'toolbar_icons' / sub
    assert {i for _, _, i in entries} == {p.name for p in folder.glob('dreamscape_*.png')}
    for _, _, icon in entries:
        data = (folder / icon).read_bytes()
        assert data.startswith(b'\x89PNG\r\n\x1a\n')
        assert struct.unpack('>II', data[16:24]) == (size * 3, size), icon
print(f'{len(entries)} actions, each with a distinct button and 3 icon sizes')
