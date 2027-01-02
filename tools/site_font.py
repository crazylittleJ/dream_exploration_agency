"""說明網站標題用的字型：只留 docs/index.html 裡用到的字。  python tools/site_font.py"""
import os, re
from fontTools import subset
from fontTools.ttLib import TTFont
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); t = re.sub(r'<[^>]+>', '', open(root + '/docs/index.html', encoding='utf-8').read())
f = TTFont(root + '/game/assets/fonts/NotoSerifTC.ttf'); o = subset.Options(); o.flavor = 'woff2'; o.layout_features = ['kern', 'palt']; s = subset.Subsetter(o); s.populate(unicodes={ord(c) for c in t} | set(range(32, 127))); s.subset(f); f.flavor = 'woff2'
p = root + '/docs/site/serif.woff2'; f.save(p); print(os.path.getsize(p) // 1024, 'kB')
