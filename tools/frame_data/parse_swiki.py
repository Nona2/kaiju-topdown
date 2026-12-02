import sys, json, re, glob, os
from bs4 import BeautifulSoup
sys.stdout.reconfigure(encoding='utf-8')
D = sys.argv[1]
out = {}
for f in sorted(glob.glob(D + '/*.html')):
    key = os.path.basename(f)[:-5]
    soup = BeautifulSoup(open(f, encoding='utf-8', errors='replace').read(), 'html.parser')
    body = soup
    moves = []
    for t in body.find_all('table'):
        rows = [[c.get_text(' ', strip=True) for c in r.find_all(['td', 'th'], recursive=False)] for r in t.find_all('tr')]
        rows = [r for r in rows if any(x for x in r)]
        if not rows or rows[0][0].startswith('▼'):
            continue
        if t.find('table') is not None:
            continue  # (A layout table round the page, not a move's table.)
        h = t.find_previous(['h2', 'h3', 'h4', 'h5'])
        head = re.sub(r'\s*†\s*$', '', h.get_text(' ', strip=True)) if h else ''
        moves.append({'heading': head, 'rows': rows})
    out[key] = moves
    print(key, len(moves), '|', ' / '.join(dict.fromkeys(m['heading'] for m in moves))[:400])
json.dump(out, open(D + '/swiki.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
