"""asc_doldur.py testleri: yerel sahte sunucuya karşı, gerçek anahtar ve ağ yok.

  python3 -m unittest discover -s .github/scripts/testler
"""
import contextlib
import io
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest

from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric import ec

BURASI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [BURASI, os.path.dirname(BURASI)]
import asc_doldur  # noqa: E402
import testflight as tf  # noqa: E402
from sahte_asc import SahteAsc  # noqa: E402

KISI = {'GERI_BILDIRIM_EPOSTA': 'geri@ornek.test', 'INCELEME_AD': 'Denizhan', 'INCELEME_SOYAD': 'Örnekoğlu',
        'INCELEME_TELEFON': '+90 555 000 00 00', 'INCELEME_EPOSTA': 'inceleme@ornek.test'}


class Test(unittest.TestCase):
    def setUp(self):
        self.t = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.t)
        self.kok = os.path.join(self.t, 'depo')
        os.makedirs(os.path.join(self.kok, 'app'))
        shutil.copytree(os.path.join(asc_doldur.KOK, 'app/magaza'), os.path.join(self.kok, 'app/magaza'))
        shutil.copy(os.path.join(asc_doldur.KOK, 'app/pubspec.yaml'), os.path.join(self.kok, 'app'))
        self.git('init', '-q')
        self.kaydet()
        anahtar = os.path.join(self.t, 'a.p8')
        with open(anahtar, 'wb') as f:
            f.write(ec.generate_private_key(ec.SECP256R1()).private_bytes(
                serialization.Encoding.PEM, serialization.PrivateFormat.PKCS8, serialization.NoEncryption()))
        eski = dict(os.environ)
        self.addCleanup(lambda: (os.environ.clear(), os.environ.update(eski)))
        for a in ('GITHUB_STEP_SUMMARY', 'GITHUB_ACTIONS', 'ZORLA'):
            os.environ.pop(a, None)
        os.environ.update(KISI, ASC_KEY_ID='K', ASC_ISSUER_ID='I', ASC_KEY_PATH=anahtar)
        self.asc = self.sahte()
        asc_doldur.ARALIK = 0

    def sahte(self, **p):
        asc = SahteAsc(**p)
        self.addCleanup(asc.kapat)
        api = tf.API
        self.addCleanup(setattr, tf, 'API', api)
        tf.API = asc.adres
        return asc

    def git(self, *p):
        subprocess.run(['git', '-C', self.kok, '-c', 'user.name=t', '-c', 'user.email=t@t', '-c', 'commit.gpgsign=false', *p], check=True, capture_output=True)

    def kaydet(self):
        self.git('add', '-A')
        self.git('commit', '-qm', 'x')

    def dosya(self, ad, metin):
        with open(os.path.join(self.kok, 'app/magaza', ad), 'w', encoding='utf-8') as f:
            f.write(metin)
        self.kaydet()

    def calistir(self, kod=0, zorla=False):
        d = asc_doldur.Doldur(self.kok, zorla)
        self.assertEqual(d.denetle(), [])
        self.asc.yazma.clear()
        c = io.StringIO()
        with contextlib.redirect_stdout(c):
            self.assertEqual(d.calistir(), kod, c.getvalue() or d.hata)
        self.cikti = c.getvalue()
        for v in [*KISI.values(), 'sahip@ornek.test']:
            self.assertNotIn(v, self.cikti, 'kişisel bilgi günlüğe yazılmaz')
        return d

    def test_yeni_kayit_tamamen_dolar(self):
        self.asc.ekle('builds', {'version': '7', 'processingState': 'VALID', 'usesNonExemptEncryption': None}, no='B7')
        d = self.calistir()
        a = self.asc
        self.assertEqual(a.al('appInfoLocalizations', 'BILGI')['privacyPolicyUrl'], 'https://maths.balkay.net/gizlilik')
        self.assertEqual(a.al('appInfoLocalizations', 'BILGI')['name'], 'Maths: Matematik Maceram')
        m = a.al('appStoreVersionLocalizations', 'METIN')
        self.assertEqual(m['description'], d.metin('aciklama'))
        self.assertEqual(m['supportUrl'], 'https://maths.balkay.net/destek')
        self.assertEqual(a.al('appStoreVersions', 'SURUM')['copyright'], '2027 Mehmet BALKAY')
        il = a.kayit['appInfos']['INFO']['relationships']
        self.assertEqual([il[k]['data']['id'] for k in ('primaryCategory', 'secondaryCategory')], ['EDUCATION', 'GAMES'])
        yas = a.al('ageRatingDeclarations', 'YAS')
        self.assertEqual((yas['kidsAgeBand'], yas['parentalControls'], yas['advertising'], yas['contests']), ('SIX_TO_EIGHT', True, False, 'NONE'))
        self.assertEqual({k for k, v in yas.items() if v is None}, asc_doldur.YAS_ISTEGE_BAGLI, 'bütün sorular yanıtlı')
        self.assertEqual(a.al('apps', 'APP')['contentRightsDeclaration'], 'DOES_NOT_USE_THIRD_PARTY_CONTENT')
        self.assertTrue(list(a.kayit['appPriceSchedules'].values())[0]['nokta'].endswith('-0.0'))
        self.assertEqual(len(a.kayit['territoryAvailabilities']), 4)
        tf1 = list(a.kayit['betaAppLocalizations'].values())[0]['attributes']
        self.assertEqual(tf1['feedbackEmail'], KISI['GERI_BILDIRIM_EPOSTA'])
        for k in (a.al('betaAppReviewDetails', 'TFI'), list(a.kayit['appStoreReviewDetails'].values())[0]['attributes']):
            self.assertEqual((k['contactPhone'], k['contactLastName'], k['demoAccountRequired']), (KISI['INCELEME_TELEFON'], KISI['INCELEME_SOYAD'], False))
        self.assertIs(a.al('builds', 'B7')['usesNonExemptEncryption'], False)
        self.assertEqual(a.cocuk('betaBuildLocalizations', 'B7')[0]['attributes']['whatsNew'], d.metin('testflight_denenecekler'))
        # Görseller iki sette, dosya sırasıyla ve eksiksiz
        for s in a.kayit['appScreenshotSets'].values():
            g = a.cocuk('appScreenshots', s['id'])
            self.assertEqual([x['attributes']['fileName'] for x in g], [os.path.basename(x) for x in d.gorseller(s['attributes']['screenshotDisplayType'])])
            self.assertTrue(all(x['attributes']['assetDeliveryState']['state'] == 'COMPLETE' for x in g))
        self.assertEqual(len(a.kayit['appScreenshotSets']), 2)
        self.assertEqual(d.korundu, [])
        self.assertIn('APP-PRIVACY.md', self.cikti)
        # İncelemeye gönderme yolu hiç kullanılmaz
        self.assertFalse([y for _, y in a.cagri if 'ubmission' in y and 'GET' not in _])

        # İkinci çalıştırma hiçbir şey yazmaz
        d = self.calistir()
        self.assertEqual((a.yazma, d.yapildi), ([], []))

    def test_depodaki_metin_degisince_yenilenir_elle_degisen_korunur(self):
        self.calistir()
        self.dosya('tr/tanitim.txt', 'Yeni tanıtım metni.')
        self.asc.al('appStoreVersionLocalizations', 'METIN')['description'] = 'Elle yazılmış açıklama'
        self.asc.al('ageRatingDeclarations', 'YAS')['parentalControls'] = False
        d = self.calistir()
        m = self.asc.al('appStoreVersionLocalizations', 'METIN')
        self.assertEqual((m['promotionalText'], m['description']), ('Yeni tanıtım metni.', 'Elle yazılmış açıklama'))
        self.assertEqual(len(self.asc.yazma), 1)
        self.assertEqual(len(d.korundu), 2)
        d = self.calistir(zorla=True)
        self.assertEqual(m['description'], d.metin('aciklama'))
        self.assertIs(self.asc.al('ageRatingDeclarations', 'YAS')['parentalControls'], True)

    def test_gorseller(self):
        self.calistir()
        a, tur = self.asc, 'APP_IPHONE_67'
        kume = next(s['id'] for s in a.kayit['appScreenshotSets'].values() if s['attributes']['screenshotDisplayType'] == tur)
        # Depoda bir görsel değişince yalnızca o set yenilenir
        k = os.path.join(self.kok, 'app/magaza/ekran', tur)
        shutil.copy(os.path.join(k, '2-carpma.png'), os.path.join(k, '1-harita.png'))
        self.kaydet()
        d = self.calistir()
        self.assertEqual(len(d.yapildi), 1)
        self.assertEqual(len(a.cocuk('appScreenshots', kume)), 6)
        # Yarım kalmış yükleme toparlanır
        a.cocuk('appScreenshots', kume)[2]['attributes'].update(sourceFileChecksum=None, assetDeliveryState={'state': 'AWAITING_UPLOAD'})
        self.assertEqual(len(self.calistir().yapildi), 1)
        # Elle yüklenmiş görsel varsa sete dokunulmaz
        a.ekle('appScreenshots', {'fileName': 'elle.png', 'sourceFileChecksum': 'baska', 'assetDeliveryState': {'state': 'COMPLETE'}}, {'appScreenshotSet': kume})
        d = self.calistir()
        self.assertEqual((a.yazma, len(d.korundu)), ([], 1))
        self.calistir(zorla=True)
        self.assertEqual(len(a.cocuk('appScreenshots', kume)), 6)

    def test_ad_alinmissa_siradaki(self):
        del self.asc.kayit['appInfoLocalizations']['BILGI']
        self.asc.ekle('appInfoLocalizations', {'locale': 'en-US', 'name': 'x', 'privacyPolicyUrl': None}, {'appInfo': 'INFO'})
        self.asc.alinmis_adlar = {'Maths: Matematik Maceram'}
        d = self.calistir()
        k = next(k['attributes'] for k in self.asc.kayit['appInfoLocalizations'].values() if k['attributes']['locale'] == 'tr')
        self.assertEqual(k['name'], 'Matematik Maceram')
        self.assertTrue(any('en-US' in e for e in d.eksik))
        # Elle verilmiş ad korunur; zorla ile adaylar denenir
        k['name'] = 'Başka Ad'
        self.assertIn('Ad elle girilmiş', ' '.join(self.calistir().korundu))
        self.calistir(zorla=True)
        self.assertEqual(k['name'], 'Matematik Maceram')
        self.asc.alinmis_adlar = set(d.metin('ad').split('\n'))
        k['name'] = 'Başka Ad'
        self.assertTrue(any('hepsi' in e for e in self.calistir(zorla=True).eksik))

    def test_secret_yoksa_hesap_sahibi(self):
        for a in KISI:
            os.environ[a] = ''
        d = self.calistir()
        k = self.asc.al('betaAppReviewDetails', 'TFI')
        self.assertEqual((k['contactEmail'], k['contactFirstName'], k['contactPhone']), ('sahip@ornek.test', 'Deneme', None))
        self.assertTrue(any('INCELEME_TELEFON' in e for e in d.eksik))
        self.assertTrue(any('GERI_BILDIRIM_EPOSTA' in e for e in d.eksik))
        self.assertNotIn('feedbackEmail', list(self.asc.kayit['betaAppLocalizations'].values())[0]['attributes'])

    def test_telefon_ve_geri_bildirim_oteki_uygulamalardan(self):
        os.environ['INCELEME_TELEFON'] = os.environ['GERI_BILDIRIM_EPOSTA'] = ''
        for no, tel in (('A', '0555 111 11 11'), ('B', '+90 555 222 22 22'), ('C', '+90 (555) 222-22-22')):
            self.asc.ekle('apps', {'bundleId': f'net.ornek.{no}'}, no=no)
            self.asc.ekle('betaAppReviewDetails', {'contactPhone': tel}, no=f'TFI-{no}')
            self.asc.ekle('betaAppLocalizations', {'locale': 'tr', 'feedbackEmail': 'geri@ornek.test'}, {'app': no})
        d = self.calistir()
        self.assertEqual(self.asc.al('betaAppReviewDetails', 'TFI')['contactPhone'], '+905552222222')
        bizim = [k for k in self.asc.kayit['betaAppLocalizations'].values() if k['relationships']['app']['data']['id'] == 'APP']
        self.assertEqual(bizim[0]['attributes']['feedbackEmail'], 'geri@ornek.test')
        self.assertFalse(any('TELEFON' in e or 'EPOSTA' in e for e in d.eksik))
        self.assertNotIn('2222222', self.cikti)
        self.assertNotIn('geri@ornek.test', self.cikti)
        self.assertFalse([y for _, y, _ in self.asc.yazma if '-A' in y or '-B' in y or '-C' in y], 'öteki uygulamalara yazılmaz')

    def test_cocuk_bandi_bilerek_kapatildiysa_acilmaz(self):
        self.calistir()
        self.asc.al('ageRatingDeclarations', 'YAS')['kidsAgeBand'] = None
        d = self.calistir()
        self.assertEqual((self.asc.yazma, len(d.korundu)), ([], 1))

    def test_apple_degisiklikleri(self):
        yas = self.asc.al('ageRatingDeclarations', 'YAS')
        del yas['socialMediaAgeRestricted']  # kaldırılmış soru
        yas['yeniSoru'] = None
        self.asc.kategoriler.remove('GAMES_PUZZLE')
        d = self.calistir()
        self.assertTrue(any('yeniSoru' in e for e in d.eksik))
        self.assertTrue(any('GAMES_PUZZLE' in e for e in d.eksik))
        self.assertEqual(self.asc.al('ageRatingDeclarations', 'YAS')['advertising'], False)

    def test_gecici_hata_ve_tek_bolumun_dusmesi(self):
        self.asc.gecici_hata = 2
        self.asc.hata_yolu = 'betaAppReviewDetail'
        d = self.calistir(1)
        self.assertEqual(len(d.hata), 1)
        self.assertTrue(self.asc.al('appStoreVersionLocalizations', 'METIN')['description'], 'öteki bölümler yapıldı')
        self.assertIn('::error::', self.cikti)

    def test_incelemedeki_surume_dokunulmaz(self):
        self.asc.al('appStoreVersions', 'SURUM')['appVersionState'] = 'WAITING_FOR_REVIEW'
        self.asc.al('appInfos', 'INFO')['state'] = 'WAITING_FOR_REVIEW'
        self.calistir()
        for tur in ('appStoreVersions', 'appInfo', 'appScreenshot', 'ageRating', 'appStoreReview'):
            self.assertFalse([y for _, y, _ in self.asc.yazma if f'/{tur}' in y], tur)

    def test_kapali_ulke_ve_ucretli_fiyat_korunur(self):
        self.calistir()
        self.asc.al('territoryAvailabilities', 'DEU')['available'] = False
        self.asc.al('territoryAvailabilities', 'KOR')['contentStatuses'] = ['MISSING_GRN']
        fiyat = list(self.asc.kayit['appPriceSchedules'].values())[0]
        fiyat['nokta'] = 'TUR-4.99'
        d = self.calistir()
        self.assertEqual((self.asc.yazma, len(d.korundu)), ([], 2))
        self.assertTrue(any('MISSING_GRN' in e for e in d.eksik))
        self.calistir(zorla=True)
        self.assertTrue(self.asc.al('territoryAvailabilities', 'DEU')['available'])

    def test_uygulama_kaydi_yoksa_yol_gosterir(self):
        self.asc = self.sahte(uygulama=False)
        self.calistir(1)
        self.assertEqual(self.asc.yazma, [])
        self.assertIn('Yeni Uygulama', self.cikti)

    def test_dosya_denetimi(self):
        self.dosya('tr/anahtar_kelimeler.txt', 'a, ' + 'b' * 100)
        k = os.path.join(self.kok, 'app/magaza/ekran/APP_IPHONE_67/1-harita.png')
        with open(k, 'r+b') as f:
            f.seek(25)
            f.write(b'\x06')
        s = asc_doldur.Doldur(self.kok).denetle()
        self.assertEqual(len(s), 3, s)

    def test_ayar_dosyasi_semaya_uyar(self):
        with open(os.path.join(asc_doldur.KOK, 'app/magaza/magaza.json'), encoding='utf-8') as f:
            a = json.load(f)
        from sahte_asc import SEMA
        sorular = SEMA['AgeRatingDeclarationUpdateRequest']['properties']['data']['properties']['attributes']['properties']
        self.assertEqual(set(sorular) - set(a['yas']), asc_doldur.YAS_ISTEGE_BAGLI)


if __name__ == '__main__':
    unittest.main()
