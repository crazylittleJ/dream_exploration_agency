"""下載 GodotSteam 外掛並安裝到 game/addons/godotsteam/。  python tools/get_godotsteam.py [已下載的.zip]

來源是 Godot 官方商店：https://store.godotengine.org/asset/godotsteam/godotsteam-gdextension/
外掛內含 Valve 的程式庫，.gitignore 已排除，不會進到公開 repo。"""
import io, os, re, shutil, sys, urllib.request, zipfile
VERSION, ID = '4.24', 8276
URL = f'https://store.godotengine.org/asset/godotsteam/godotsteam-gdextension/download/{ID}/'
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); dst = os.path.join(root, 'game', 'addons', 'godotsteam')
if len(sys.argv) > 1: data = open(sys.argv[1], 'rb').read()
else:
    print('下載', URL, '（約 27 MB，商店有時要等一分鐘）')
    for n in range(4):
        try: data = urllib.request.urlopen(urllib.request.Request(URL, headers={'User-Agent': 'Mozilla/5.0 (addon installer)'}), timeout=180).read(); break
        except OSError as e: print('  第', n + 1, '次失敗：', e)
    else: sys.exit('下載失敗。請改用瀏覽器從商店頁面下載 zip，再執行：python tools/get_godotsteam.py 檔案.zip')
z = zipfile.ZipFile(io.BytesIO(data)); names = [n for n in z.namelist() if n.startswith('addons/godotsteam/') and '..' not in n and not n.endswith('/')]
if not names: sys.exit('這個 zip 裡沒有 addons/godotsteam/')
shutil.rmtree(dst, ignore_errors=True)
for n in names:
    p = os.path.join(root, 'game', *n.split('/')); os.makedirs(os.path.dirname(p), exist_ok=True); open(p, 'wb').write(z.read(n))
cfg = os.path.join(dst, 'godotsteam.gdextension'); s = open(cfg, encoding='utf-8').read(); fixed = []
for lib in re.findall(r'= "res://addons/godotsteam/([^"]+)"', s):        # 4.23.2 的 macOS 檔名寫錯，順手修正
    if not os.path.exists(os.path.join(dst, lib)):
        alt = lib.replace('.dylib', '.universal.dylib')
        if os.path.exists(os.path.join(dst, alt)): s = s.replace(lib, alt); fixed.append(alt)
        else: print('警告：缺少', lib)
if fixed: open(cfg, 'w', encoding='utf-8').write(s); print('已修正檔名', fixed)
print('安裝完成', dst, '（%d 個檔案）' % len(names)); print('請重新開啟 Godot 專案，並先啟動、登入 Steam。')
