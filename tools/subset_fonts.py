"""把 Noto 字型精簡成常用繁中字（Big5 常用字區＋遊戲內所有文字）。  python subset_fonts.py 原始Sans.ttf 原始Serif.ttf
原始字型：https://github.com/google/fonts/tree/main/ofl/notosanstc 與 notoseriftc（SIL OFL 1.1）"""
import sys, glob, os
from fontTools.ttLib import TTFont
from fontTools import subset
from fontTools.varLib import instancer
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); ch = set(map(chr, range(32, 127))) | set('　、。，．：；？！「」『』（）《》〈〉—…－～・％＋－×÷＝／｜→←↑↓★☆○●◎□■％°“”‘’')
for hi in range(0xA4, 0xC7):
    for lo in [*range(0x40, 0x7F), *range(0xA1, 0xFF)]:
        try: ch.add(bytes([hi, lo]).decode('big5'))
        except UnicodeDecodeError: pass
ch |= set(map(chr, range(0x3041, 0x30FF)))
for p in glob.glob(root + '/game/**/*.gd', recursive=True) + glob.glob(root + '/docs/**/*.md', recursive=True): ch |= set(open(p, encoding='utf-8').read())
for src, dst, wght in ((sys.argv[1], 'NotoSansTC', None), (sys.argv[2], 'NotoSerifTC', 800)):
    f = TTFont(src)
    if wght: f = instancer.instantiateVariableFont(f, {'wght': wght})
    o = subset.Options(); o.layout_features = ['kern', 'palt', 'vert', 'ccmp', 'locl']; o.hinting = False; o.name_IDs = ['*']; s = subset.Subsetter(o); s.populate(unicodes=[ord(c) for c in ch]); s.subset(f); p = f'{root}/game/assets/fonts/{dst}.ttf'; f.save(p); print(dst, os.path.getsize(p) // 1024, 'kB')
