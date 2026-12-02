"""Adds (or replaces) the "PF2012 <fighter>" tab in every frame data sheet that is copied from a
Psychic Force 2012 fighter (the name in brackets in the file name).

    python tools/frame_data/add_pf_tabs.py docs/frame_data <out folder>

Writes the changed files to <out folder>; recalculate them (LibreOffice) before copying back.
To refresh the wiki data: download the pages, run parse_swiki.py, and copy its swiki.json over
pf2012_swiki.json."""
import glob
import os
import re
import sys

from openpyxl import load_workbook
from openpyxl.styles import Font, Alignment

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pf_tab  # noqa: E402

src, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
for f in sorted(glob.glob(os.path.join(src, '*.xlsx'))):
    m = re.search(r'\((.+)\) Frame Data\.xlsx$', os.path.basename(f))
    if not m:
        continue
    pf = m.group(1)
    wb = load_workbook(f)
    for ws in list(wb.worksheets):
        if ws.title.startswith('PF2012 '):
            wb.remove(ws)
    pf_tab.add_tab(wb, pf)
    # The Read Me says where it is (line 3, once).
    rd = wb['Read Me']
    note = ('The "PF2012 %s" tab has the original arcade move data from the Japanese wiki '
            'pf.swiki.jp, for comparing with ours.' % pf)
    if not str(rd['A3'].value or '').startswith('The "PF2012'):
        rd.insert_rows(3)
    rd['A3'] = note
    rd['A3'].font = Font(name='Arial', size=11)
    rd['A3'].alignment = Alignment(wrap_text=True)
    wb.save(os.path.join(out, os.path.basename(f)))
    print('added', pf)
