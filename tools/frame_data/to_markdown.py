"""Writes a Markdown copy of every frame data spreadsheet (all its tabs, as tables), so it can be
read as text, e.g. by Claude chat from the GitHub repo.

    python tools/frame_data/to_markdown.py docs/frame_data

Reads cached values, so run it on recalculated files. Output: docs/frame_data/markdown/<name>.md"""
import glob
import os
import sys

from openpyxl import load_workbook

src = sys.argv[1]
out = os.path.join(src, 'markdown')
os.makedirs(out, exist_ok=True)


def cell(v):
    if v is None:
        return ''
    if isinstance(v, float) and v.is_integer():
        v = int(v)
    return str(v).replace('|', '\\|').replace('\n', ' ').strip()


for f in sorted(glob.glob(os.path.join(src, '*.xlsx'))):
    name = os.path.basename(f)[:-5]
    wb = load_workbook(f, data_only=True)
    lines = ['# ' + name, '']
    for ws in wb.worksheets:
        lines += ['## ' + ws.title, '']
        rows = [[cell(v) for v in r] for r in ws.iter_rows(values_only=True)]
        rows = [r for r in rows if any(r)]
        if not rows:
            continue
        width = max(len(r) for r in rows)
        # Trim empty columns on the right.
        while width > 1 and not any(len(r) >= width and r[width - 1] for r in rows):
            width -= 1
        rows = [(r + [''] * width)[:width] for r in rows]
        if ws.title == 'Read Me':
            lines += [r[0] for r in rows if r[0]]
            lines.append('')
            continue
        # Lines before the table's header row (a title, a key) as text; the table from its header.
        head_i = 0
        for i, r in enumerate(rows):
            if sum(1 for x in r if x) >= min(3, width):
                head_i = i
                break
        for r in rows[:head_i]:
            lines.append(' - '.join(x for x in r if x))
        if head_i:
            lines.append('')
        table = rows[head_i:]
        lines.append('| ' + ' | '.join(table[0]) + ' |')
        lines.append('|' + '---|' * width)
        for r in table[1:]:
            lines.append('| ' + ' | '.join(r) + ' |')
        lines.append('')
    open(os.path.join(out, name + '.md'), 'w', encoding='utf-8', newline='\n').write('\n'.join(lines))
    print('wrote', name)
