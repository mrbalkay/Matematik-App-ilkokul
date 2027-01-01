"""guncelle.bat denemeleri: sahte GitHub'a (127.0.0.1) karşı. Gerçek GitHub'a istek gitmez.

  python araclar/testler/test_guncelle.py

Windows'ta dosya çift tıklamadaki gibi çalışır (PowerShell 5.1). Başka sistemde PWSH ortam değişkenindeki ya da
PATH'teki PowerShell 7 ile, yalnızca PowerShell bölümü denenir.
"""
import io
import json
import os
import re
import shutil
import subprocess
import tempfile
import threading
import unittest
import zipfile
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlsplit

BAT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'guncelle.bat')
WIN = os.name == 'nt'
PWSH = os.environ.get('PWSH') or shutil.which('pwsh')
ANAHTAR, DAL = 'dogru-anahtar-123', 'claude/deneme-dali'


def zipla(**dosya):
    b = io.BytesIO()
    with zipfile.ZipFile(b, 'w') as z:
        for ad, metin in dosya.items():
            z.writestr(ad.replace('__', '/'), metin)
    return b.getvalue()


class SahteGitHub:
    """Depo gizlidir: anahtarsız API isteği 404, yanlış anahtar 401. İndirme adresleri Authorization gelirse 400 verir."""

    def __init__(self):
        self.surum, self.ciktilar, self.dosya, self.gunluk = {}, [], {}, []
        s = self

        class Isleyici(BaseHTTPRequestHandler):
            def log_message(self, *a):
                pass

            def yanit(self, kod, b=b'', **ek):
                self.send_response(kod)
                self.send_header('Content-Type', 'application/json; charset=utf-8')
                self.send_header('Content-Length', str(len(b)))
                for k, v in ek.items():
                    self.send_header(k, v)
                self.end_headers()
                self.wfile.write(b)

            def do_GET(self):
                u, yetki = urlsplit(self.path), self.headers.get('Authorization')
                s.gunluk.append((u.path, yetki is not None))
                if u.path.startswith('/indir/'):
                    return self.yanit(400) if yetki else self.yanit(200, s.dosya[u.path[7:]])
                if yetki != f'Bearer {ANAHTAR}':
                    return self.yanit(401 if yetki else 404, b'{}')
                yol = re.sub(r'^/repos/[^/]+/[^/]+/', '', u.path)
                if yol == 'releases/tags/sunucu-son' and s.surum:
                    return self.yanit(200, json.dumps({'assets': [{'id': i, 'name': a} for i, a in enumerate(s.surum)]}).encode())
                if yol == 'actions/artifacts':
                    ad = parse_qs(u.query)['name'][0]
                    return self.yanit(200, json.dumps({'artifacts': [c for c in s.ciktilar if c['name'] == ad]}).encode())
                if m := re.fullmatch(r'releases/assets/(\d+)', yol):
                    return self.git(list(s.surum.values())[int(m[1])])
                if m := re.fullmatch(r'actions/artifacts/(\d+)/zip', yol):
                    return self.git(next(c['b'] for c in map(s.tam, s.ciktilar) if c['id'] == int(m[1])))
                if yol == f'zipball/{DAL}':
                    return self.git(zipla(**{'depo-abc__README.md': 'zip kaynak'}))
                self.yanit(404, b'{}')

            def git(self, b):
                ad = str(len(s.dosya))
                s.dosya[ad] = b
                self.yanit(302, Location=f'{s.adres}/indir/{ad}?imza=x')

        self.icerik = {}
        self.http = ThreadingHTTPServer(('127.0.0.1', 0), Isleyici)
        self.adres = f'http://127.0.0.1:{self.http.server_port}'
        threading.Thread(target=self.http.serve_forever, daemon=True).start()

    def tam(self, c):
        return {**c, 'b': self.icerik[c['id']]}

    def cikti(self, no, ad, b, dal=DAL, bitti=False):
        self.icerik[no] = b
        self.ciktilar.append({'id': no, 'name': ad, 'expired': bitti, 'workflow_run': {'head_branch': dal, 'head_sha': f'c{no}'}})


@unittest.skipUnless(WIN or PWSH, 'PowerShell yok')
class Test(unittest.TestCase):
    def setUp(self):
        self.t = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.t, ignore_errors=True)
        self.gh = SahteGitHub()
        self.addCleanup(self.gh.http.server_close)
        self.addCleanup(self.gh.http.shutdown)
        # Uzak depo: main'de yalnızca ilk commit, iş çalışma dalında
        self.uzak = os.path.join(self.t, 'uzak')
        subprocess.run(['git', 'init', '-q', '-b', 'main', self.uzak], check=True)
        self.commit('README.md', 'ilk')
        self.git('checkout', '-qb', DAL)
        self.commit('README.md', 'çalışma dalı')
        self.k = os.path.join(self.t, "b'x y")  # kesme işaretli, boşluklu klasör
        os.makedirs(self.k)
        shutil.copy(BAT, self.k)
        self.gh.surum = {'SURUM.txt': b'surum-1\n', 'public_html.zip': zipla(**{'public_html/index.php': '<?php', 'public_html/.htaccess': 'x'})}
        self.gh.cikti(5, 'android-demo-apk', zipla(**{'app-release.apk': 'apk-5'}))
        self.gh.cikti(9, 'android-demo-apk', zipla(**{'app-release.apk': 'baska-dal'}), dal='main')
        self.gh.cikti(8, 'android-demo-apk', zipla(**{'app-release.apk': 'bitmis'}), bitti=True)

    def git(self, *p):
        subprocess.run(['git', '-C', self.uzak, '-c', 'user.name=t', '-c', 'user.email=t@t', '-c', 'commit.gpgsign=false', *p], check=True, capture_output=True)

    def commit(self, ad, metin):
        with open(os.path.join(self.uzak, ad), 'w', encoding='utf-8') as f:
            f.write(metin)
        self.git('add', '-A')
        self.git('commit', '-qm', metin)

    def calistir(self, kod=0, anahtar=ANAHTAR, klasor=None, git=True, **ek):
        klasor = klasor or self.k
        ortam = {**os.environ, 'MM_SESSIZ': '1', 'MM_DAL': DAL, 'MM_KAYNAK_URL': self.uzak, 'MM_API': self.gh.adres, 'NO_PROXY': '127.0.0.1', 'no_proxy': '127.0.0.1'}
        ortam.pop('MM_GITHUB_ANAHTAR', None)
        if anahtar:
            ortam['MM_GITHUB_ANAHTAR'] = anahtar
        ortam.update(ek)
        bat = os.path.join(klasor, 'guncelle.bat')
        if WIN:
            if not git:
                ortam['PATH'] = r'C:\Windows\system32;C:\Windows;C:\Windows\System32\WindowsPowerShell\v1.0'
            komut = ['cmd', '/d', '/c', bat]
        else:
            if not git:
                ortam['PATH'] = '/yok'
            ortam.update(MM_DIZIN=klasor + '/', MM_BAT=bat)
            komut = [PWSH, '-NoProfile', '-Command', '$s = Get-Content -LiteralPath $env:MM_BAT -Encoding UTF8 -Raw; Invoke-Expression $s']
        self.gh.gunluk.clear()
        r = subprocess.run(komut, env=ortam, capture_output=True, timeout=180, stdin=subprocess.DEVNULL)
        c = r.stdout.decode('utf-8', 'replace') + r.stderr.decode('utf-8', 'replace')
        self.assertEqual(r.returncode, kod, c)
        self.assertNotIn(ANAHTAR, c)
        self.assertFalse([a for a in os.listdir(klasor) if a.startswith('.gecici') or a.endswith('.eski')])
        self.assertFalse([y for y, yetki in self.gh.gunluk if yetki and y.startswith('/indir/')])
        return c

    def oku(self, *yol):
        with open(os.path.join(self.k, *yol), encoding='utf-8-sig') as f:
            return f.read()

    def test_ilk_indirme_ve_guncelleme(self):
        self.calistir()
        self.assertEqual(self.oku('kaynak', 'README.md'), 'çalışma dalı')
        self.assertTrue(os.path.exists(os.path.join(self.k, 'sunucu/public_html/.htaccess')))
        self.assertTrue(os.path.exists(os.path.join(self.k, 'sunucu/public_html.zip')))
        self.assertEqual(self.oku('android', 'MatematikMacerasi-demo.apk'), 'apk-5')
        # Değişmeyen paketler yeniden indirilmez
        c = self.calistir()
        self.assertEqual(c.count('değişmedi'), 2, c)
        # Yeni commit, yeni paket, yeni APK
        self.commit('README.md', 'yeni')
        self.gh.surum['SURUM.txt'] = b'surum-2\n'
        self.gh.cikti(12, 'android-demo-apk', zipla(**{'app-release.apk': 'apk-12'}))
        self.calistir()
        self.assertEqual((self.oku('kaynak', 'README.md'), self.oku('android', 'MatematikMacerasi-demo.apk')), ('yeni', 'apk-12'))
        self.assertIn('surum-2', self.oku('sunucu', 'SURUM.txt'))

    def test_dal_degisir(self):
        self.calistir()
        with open(os.path.join(self.k, 'dal.txt'), 'w', encoding='utf-8-sig') as f:
            f.write('\nmain\n')
        c = self.calistir(MM_DAL='')
        self.assertEqual(self.oku('kaynak', 'README.md'), 'ilk', c)
        self.assertEqual(self.oku('android', 'MatematikMacerasi-demo.apk'), 'baska-dal')

    def test_yerel_degisiklik_ezilmez(self):
        self.calistir()
        with open(os.path.join(self.k, 'kaynak', 'README.md'), 'w', encoding='utf-8') as f:
            f.write('benim notum')
        self.commit('README.md', 'yeni')
        self.assertIn('üzerine yazılmadı', self.calistir(1))
        self.assertEqual(self.oku('kaynak', 'README.md'), 'benim notum')

    def test_gitsiz_zip_ve_anahtar_dosyasi(self):
        with open(os.path.join(self.k, 'github-anahtari.txt'), 'w', encoding='utf-8-sig') as f:
            f.write(ANAHTAR + '\n')
        for _ in range(2):
            self.calistir(anahtar=None, git=False)
        self.assertEqual(self.oku('kaynak', 'README.md'), 'zip kaynak')
        self.assertFalse([a for a in os.listdir(self.k) if a.startswith('kaynak-yedek')])

    def test_clone_basarisizsa_zip_ve_eski_klasor_yedeklenir(self):
        os.makedirs(os.path.join(self.k, 'kaynak'))
        with open(os.path.join(self.k, 'kaynak', 'not.txt'), 'w', encoding='utf-8') as f:
            f.write('x')
        self.assertIn('zip olarak indiriliyor', self.calistir(MM_KAYNAK_URL=os.path.join(self.t, 'yok')))
        yedek = [a for a in os.listdir(self.k) if a.startswith('kaynak-yedek')]
        self.assertTrue(os.path.exists(os.path.join(self.k, yedek[0], 'not.txt')))

    def test_surum_yoksa_cikti_kullanilir(self):
        self.gh.surum = {}
        c = self.calistir()
        self.assertIn('Henüz hazır sunucu paketi yok', c)
        self.gh.cikti(20, 'sunucu-paketi', zipla(**{'public_html/index.php': '<?php 20'}))
        self.calistir()
        self.assertEqual(self.oku('sunucu', 'public_html', 'index.php'), '<?php 20')

    def test_yanlis_anahtar_ve_anahtarsiz(self):
        c = self.calistir(1, anahtar='yanlis-456')
        self.assertIn('Contents', c)
        self.assertNotIn('yanlis-456', c)
        self.assertIn('kaynak indirildi', c)
        self.assertIn('kaynak güncel', self.calistir(anahtar=None))

    def test_guvensiz_adres_ve_depo_ici(self):
        self.assertIn('MM_API', self.calistir(1, MM_API='http://192.0.2.1:9'))
        a = os.path.join(self.t, 'depo', 'araclar')
        os.makedirs(a)
        os.makedirs(os.path.join(self.t, 'depo', '.git'))
        shutil.copy(BAT, a)
        self.calistir(1, klasor=a)
        self.assertEqual(os.listdir(a), ['guncelle.bat'])

    @unittest.skipIf(WIN, 'Windows\'ta gerçek kimlik yöneticisine dokunulmaz')
    def test_git_girisi_paketlere_yeter(self):
        sahte = os.path.join(self.t, 'bin')
        os.makedirs(sahte)
        gercek = shutil.which('git')
        with open(os.path.join(sahte, 'git'), 'w', encoding='utf-8') as f:
            f.write(f'#!/bin/sh\nif [ "$1" = credential ]; then cat >/dev/null; printf "username=x\\npassword={ANAHTAR}\\n"; exit 0; fi\n'
                    f'[ "$1" = clone ] && {{ for s; do :; done; exec {gercek} clone -q -b {DAL} "{self.uzak}" "$s"; }}\nexec {gercek} "$@"\n')
        os.chmod(os.path.join(sahte, 'git'), 0o755)
        self.calistir(anahtar=None, PATH=sahte + ':' + os.environ['PATH'], MM_KAYNAK_URL='https://ornek.test/a/b.git')
        self.assertEqual(self.oku('android', 'MatematikMacerasi-demo.apk'), 'apk-5')


if __name__ == '__main__':
    unittest.main()
