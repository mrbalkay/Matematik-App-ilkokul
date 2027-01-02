#!/usr/bin/env python3
"""App Store Connect'teki alanları app/magaza/ altındaki metin, ayar ve görsellerle doldurur.

Yaptıkları: ad, alt başlık, gizlilik adresi, kategoriler, içerik hakları, yaş derecelendirmesi, telif, sürüm metinleri,
ekran görüntüleri, ücretsiz fiyat, ülkeler, inceleme bilgisi, TestFlight metinleri ve test inceleme bilgisi.

Kurallar:
  - Tekrar çalıştırılabilir; doğru olana dokunmaz. Uygulama kaydını açmaz, incelemeye GÖNDERMEZ.
  - App Store Connect'te elle değiştirilmiş alanı ezmez, "KORUNDU" diye bildirir. Bir değerin bizim olup olmadığı
    dosyaların git geçmişinden anlaşılır (iş akışı depoyu tam geçmişle alır). --zorla bu korumayı kaldırır.
  - Bir bölüm hata verirse ötekiler yine denenir; sonunda çıkış kodu 1 olur.

Ortam: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH (apple-anahtar.py yazar). İsteğe bağlı secret'lar: GERI_BILDIRIM_EPOSTA,
INCELEME_AD, INCELEME_SOYAD, INCELEME_TELEFON, INCELEME_EPOSTA. Ad, soyad ve e-posta boşsa inceleme bilgisine hesap
sahibininki yazılır (yalnızca Apple görür). Telefon ve geri bildirim e-postası boşsa aynı hesaptaki öteki uygulamalarda
kayıtlı olan kullanılır. Bu değerler günlüğe yazılmaz.

  asc_doldur.py             doldurur
  asc_doldur.py --zorla     elle değiştirilenleri de depodaki değerlere çevirir
  asc_doldur.py --denetle   yalnızca dosyaları denetler, Apple'a bağlanmaz
"""
import hashlib
import json
import os
import re
import struct
import subprocess
import sys
import time

import requests

import testflight as tf

KOK = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
DIL = 'tr'
DUZENLENIR = {'PREPARE_FOR_SUBMISSION', 'DEVELOPER_REJECTED', 'REJECTED', 'METADATA_REJECTED', 'INVALID_BINARY'}
EKRAN_BOYUT = {'APP_IPHONE_67': {(1320, 2868), (1290, 2796), (1260, 2736)}, 'APP_IPAD_PRO_3GEN_129': {(2064, 2752), (2048, 2732)}}
SINIR = {'alt_baslik': 30, 'anahtar_kelimeler': 100, 'tanitim': 170, 'aciklama': 4000,
         'inceleme_notlari': 4000, 'testflight_aciklama': 4000, 'testflight_denenecekler': 4000}
# Boş kalması normal olan yaş alanları
YAS_ISTEGE_BAGLI = {'ageRatingOverride', 'ageRatingOverrideV2', 'koreaAgeRatingOverride', 'gracRatingClassificationNumber',
                    'developerAgeRatingInfoUrl'}
GORSEL_BEKLE = 300  # saniye
ARALIK = 5


def telefon(s):
    """0532 …, 0090 …, (532) … yazımlarını + ve rakamlara çevirir"""
    r = re.sub(r'\D', '', s)
    if s.strip().startswith('+'):
        return '+' + r
    return '+' + r[2:] if r.startswith('00') else '+90' + r.lstrip('0') if len(r.lstrip('0')) == 10 else '+' + r


class Doldur:
    def __init__(self, kok=KOK, zorla=False):
        self.magaza, self.kok, self.zorla = 'app/magaza', kok, zorla
        self.yapildi, self.korundu, self.eksik, self.hata, self.tamam = [], [], [], [], []
        self.gizli = [os.environ.get(a, '').strip() for a in
                      ('GERI_BILDIRIM_EPOSTA', 'INCELEME_AD', 'INCELEME_SOYAD', 'INCELEME_TELEFON', 'INCELEME_EPOSTA')]
        self.ayar = json.loads(self.oku('magaza.json'))
        self.oteki = None

    # ------------------------------------------------------------ dosyalar
    def oku(self, ad):
        with open(os.path.join(self.kok, self.magaza, ad), encoding='utf-8') as f:
            return sade(f.read())

    def metin(self, ad):
        return self.oku(f'{DIL}/{ad}.txt')

    def _git(self, *p):
        r = subprocess.run(['git', '-C', self.kok, *p], capture_output=True, check=False)
        return r.stdout if r.returncode == 0 else b''

    def gecmis(self, ad):
        """Dosyanın git geçmişindeki bütün hâlleri (bayt)"""
        yol = f'{self.magaza}/{ad}'
        return [b for c in self._git('log', '--format=%H', '--', yol).decode().split() if (b := self._git('show', f'{c}:{yol}'))]

    def metin_gecmisi(self, ad):
        return {sade(b.decode('utf-8', 'replace')) for b in self.gecmis(f'{DIL}/{ad}.txt')}

    def ayar_gecmisi(self, *anahtar):
        sonuc = []
        for b in self.gecmis('magaza.json'):
            try:
                d = json.loads(b)
                for a in anahtar:
                    d = d[a]
                sonuc.append(d)
            except (ValueError, KeyError, TypeError):
                continue
        return sonuc

    def denetle(self):
        """Apple'a göndermeden önce bilinen sınırlar. Sorun listesi döndürür."""
        s = [f'{a}.txt: {len(self.metin(a))} karakter, sınır {n}' for a, n in SINIR.items() if len(self.metin(a)) > n]
        s += [f'{a}.txt boş' for a in SINIR if not self.metin(a)]
        s += [f'ad.txt: "{a}" 2-30 karakter olmalı' for a in self.metin('ad').split('\n') if not 2 <= len(a) <= 30]
        if ', ' in self.metin('anahtar_kelimeler'):
            s.append('anahtar_kelimeler.txt: virgülden sonra boşluk olmaz')
        s += [f'magaza.json: {a} https olmalı' for a, u in self.ayar['urller'].items() if not u.startswith('https://')]
        for tur in self.ayar['ekranlar']:
            dosyalar = self.gorseller(tur)
            if not 1 <= len(dosyalar) <= 10:
                s.append(f'ekran/{tur}: 1-10 görsel olmalı, {len(dosyalar)} var')
            for d in dosyalar:
                with open(d, 'rb') as f:
                    b = f.read(26)
                if b[:8] != b'\x89PNG\r\n\x1a\n':
                    s.append(f'{os.path.basename(d)}: PNG değil')
                elif struct.unpack('>II', b[16:24]) not in EKRAN_BOYUT[tur]:
                    s.append(f'{tur}/{os.path.basename(d)}: boyut uygun değil')
                elif b[25] in (4, 6):
                    s.append(f'{tur}/{os.path.basename(d)}: saydamlık kanalı olamaz')
        return s

    def gorseller(self, tur):
        k = os.path.join(self.kok, self.magaza, 'ekran', tur)
        return [os.path.join(k, a) for a in sorted(os.listdir(k)) if a.endswith('.png')] if os.path.isdir(k) else []

    # ------------------------------------------------------------ ağ
    def istek(self, yontem, yol, govde=None, params=None):
        """Geçici hatada yeniden dener. POST yalnızca hız sınırında yinelenir (aynı kayıt iki kez açılmasın)."""
        for deneme in range(4):
            try:
                return tf.istek(yontem, yol, govde, params)
            except tf.ApiHatasi as e:
                if deneme == 3 or not (e.kod == 429 or (e.kod >= 500 and yontem != 'POST')):
                    raise
            except requests.ConnectionError:
                if deneme == 3 or yontem == 'POST':
                    raise
            time.sleep(ARALIK * 2 ** deneme)

    def hepsi(self, yol, params=None):
        sonuc, r = [], self.istek('GET', yol, params={'limit': 200, **(params or {})})
        while True:
            sonuc += r['data']
            sonraki = (r.get('links') or {}).get('next')
            if not sonraki:
                return sonuc
            r = self.istek('GET', sonraki.removeprefix(tf.API))

    def varsa(self, yol, params=None):
        try:
            return self.istek('GET', yol, params=params)
        except tf.ApiHatasi as e:
            if e.kod == 404:
                return {}
            raise

    # ------------------------------------------------------------ alan karşılaştırma
    def secim(self, baslik, simdiki, istenen, bizim, gizle=False):
        """Yazılacak alanlar: boş olan ya da bizim yazdığımız eski değer. Elle değiştirilen korunur."""
        yaz, bosta = {}, []
        for alan, yeni in istenen.items():
            eski = simdiki.get(alan)
            eski_s = sade(eski) if isinstance(eski, str) else eski
            if eski_s == yeni or (isinstance(yeni, str) and not yeni):
                continue
            if eski_s is None or eski_s == '':
                yaz[alan] = yeni
                bosta.append(alan)
            elif self.zorla or eski_s in bizim.get(alan, ()):
                yaz[alan] = yeni
            else:
                self.korundu.append(f'{baslik}: {alan} elle girilmiş' + ('' if gizle else f' ({kisalt(eski_s)})'))
        return yaz

    def yaz(self, baslik, tur, kayit, istenen, bizim=None, gizle=False):
        yaz = self.secim(baslik, kayit['attributes'], istenen, bizim or {}, gizle)
        if yaz:
            self.istek('PATCH', f"/v1/{tur}/{kayit['id']}", {'data': {'type': tur, 'id': kayit['id'], 'attributes': yaz}})
            self.yapildi.append(f'{baslik}: {", ".join(yaz)}')
        else:
            self.tamam.append(baslik)

    def olustur(self, baslik, tur, nitelik, iliski, yol=None):
        r = self.istek('POST', yol or f'/v1/{tur}', {'data': {
            'type': tur, 'attributes': {k: v for k, v in nitelik.items() if v not in (None, '')},
            'relationships': {k: {'data': {'type': t, 'id': i}} for k, (t, i) in iliski.items()}}})
        self.yapildi.append(f'{baslik}: oluşturuldu')
        return r['data']

    # ------------------------------------------------------------ bölümler
    def icerik_haklari(self):
        # Karakterler, çizimler, sesler ve metinler uygulamaya özgüdür; yazı tipi lisansı gömmeye izin verir (OFL)
        self.yaz('İçerik hakları', 'apps', self.app, {'contentRightsDeclaration': self.ayar['icerik_haklari']},
                 {'contentRightsDeclaration': self.ayar_gecmisi('icerik_haklari')})
        dil = self.app['attributes'].get('primaryLocale')
        if dil != DIL:
            self.eksik.append(f'Ana dil {dil}: App Store Connect > Uygulama Bilgileri > Ana Dil alanından Türkçe yapın')

    def bilgi_kaydi(self):
        liste = self.istek('GET', f"/v1/apps/{self.app['id']}/appInfos", params={
            'include': 'primaryCategory,secondaryCategory,secondarySubcategoryOne,secondarySubcategoryTwo'})['data']
        return next((i for i in liste if (i['attributes'].get('state') or i['attributes'].get('appStoreState')) in DUZENLENIR), None)

    def uygulama_bilgisi(self):
        if not self.bilgi:
            self.korundu.append('Uygulama bilgisi: incelemede ya da yayında, düzenlenebilir kayıt yok')
            return
        adlar = self.metin('ad').split('\n')
        alanlar = {'subtitle': self.metin('alt_baslik'), 'privacyPolicyUrl': self.ayar['urller']['gizlilik']}
        kayitlar = self.hepsi(f"/v1/appInfos/{self.bilgi['id']}/appInfoLocalizations")
        for k in kayitlar:
            if k['attributes']['locale'] != DIL and not k['attributes'].get('privacyPolicyUrl'):
                self.eksik.append(f"Uygulama bilgisi: {k['attributes']['locale']} dili de ekli ve boş. Gerekmiyorsa App Store Connect'ten kaldırın")
        kayit = next((k for k in kayitlar if k['attributes']['locale'] == DIL), None)
        if not kayit:
            def ekle(ad):
                self.olustur(f'Uygulama bilgisi, ad "{ad}"', 'appInfoLocalizations', {'locale': DIL, 'name': ad, **alanlar},
                             {'appInfo': ('appInfos', self.bilgi['id'])})
            self.ad_dene(adlar, ekle)
            return
        self.yaz('Uygulama bilgisi', 'appInfoLocalizations', kayit, alanlar,
                 {'subtitle': self.metin_gecmisi('alt_baslik'), 'privacyPolicyUrl': self.ayar_gecmisi('urller', 'gizlilik')})
        ad = sade(kayit['attributes'].get('name') or '')
        if ad in adlar:
            self.tamam.append(f'Ad "{ad}"')
        elif ad and not self.zorla and ad not in {a for m in self.metin_gecmisi('ad') for a in m.split('\n')}:
            self.korundu.append(f'Ad elle girilmiş ("{ad}")')
        else:
            def degistir(yeni):
                self.istek('PATCH', f"/v1/appInfoLocalizations/{kayit['id']}", {'data': {
                    'type': 'appInfoLocalizations', 'id': kayit['id'], 'attributes': {'name': yeni}}})
                self.yapildi.append(f'Ad: {yeni}')
            self.ad_dene(adlar, degistir)

    def ad_dene(self, adlar, yap):
        for ad in adlar:
            try:
                return yap(ad)
            except tf.ApiHatasi as e:
                if e.kod != 409 or not re.search(r'already (been|being) used', str(e)):
                    raise
                print(f'  ad alınmış: {ad}')
        self.eksik.append('Ad: ad.txt içindeki adların hepsi App Store\'da alınmış, yeni aday ekleyin')

    def kategoriler(self):
        if not self.bilgi:
            return
        r = self.istek('GET', '/v1/appCategories', params={'filter[platforms]': 'IOS', 'include': 'subcategories', 'limit': 200})
        gecerli = {k['id'] for k in r['data'] + r.get('included', [])}
        istenen = dict(self.ayar['kategoriler'])
        for alan in [a for a, k in istenen.items() if k not in gecerli]:
            self.eksik.append(f'Kategori: Apple {istenen.pop(alan)} kategorisini artık sunmuyor ({alan})')
        iliski = self.bilgi.get('relationships') or {}
        simdiki = {a: ((iliski.get(a) or {}).get('data') or {}).get('id') for a in istenen}
        yaz = self.secim('Kategori', simdiki, istenen, {a: self.ayar_gecmisi('kategoriler', a) for a in istenen})
        ikinci = yaz.get('secondaryCategory', simdiki.get('secondaryCategory'))
        if ikinci != istenen.get('secondaryCategory'):  # alt kategoriler başka bir ana kategorinin altına yazılamaz
            yaz = {a: k for a, k in yaz.items() if not a.startswith('secondarySub')}
        if not yaz:
            self.tamam.append('Kategoriler')
            return
        self.istek('PATCH', f"/v1/appInfos/{self.bilgi['id']}", {'data': {
            'type': 'appInfos', 'id': self.bilgi['id'],
            'relationships': {a: {'data': {'type': 'appCategories', 'id': k}} for a, k in yaz.items()}}})
        self.yapildi.append('Kategori: ' + ', '.join(yaz.values()))

    def yas(self):
        if not self.bilgi:
            return
        beyan = self.istek('GET', f"/v1/appInfos/{self.bilgi['id']}/ageRatingDeclaration")['data']
        simdiki = beyan['attributes']
        # Yalnızca Apple'ın bugün sorduğu sorular gönderilir: kaldırılmış bir alan bütün isteği düşürürdü
        istenen = {a: v for a, v in self.ayar['yas'].items() if a in simdiki}
        sorular = [a for a in istenen if a != 'kidsAgeBand']
        if istenen.get('kidsAgeBand') and not simdiki['kidsAgeBand'] and not self.zorla and all(simdiki[a] is not None for a in sorular):
            # Sorular yanıtlı, çocuk bandı boş: biri bilerek kaldırmış. Onaydan sonra geri alınamayan bir seçim.
            del istenen['kidsAgeBand']
            self.korundu.append('Yaş: "Çocuklar İçin" seçimi App Store Connect\'te kapalı bırakılmış')
        self.yaz('Yaş derecelendirmesi', 'ageRatingDeclarations', beyan, istenen, {a: self.ayar_gecmisi('yas', a) for a in istenen})
        yeni = [a for a, v in simdiki.items() if v is None and a not in self.ayar['yas'] and a not in YAS_ISTEGE_BAGLI]
        if yeni:
            self.eksik.append('Yaş derecelendirmesi: Apple yeni soru eklemiş, magaza.json içine yanıtı yazın: ' + ', '.join(sorted(yeni)))

    def surum_bul(self):
        liste = self.hepsi(f"/v1/apps/{self.app['id']}/appStoreVersions", {'filter[platform]': 'IOS'})
        durum = {v['id']: v['attributes'].get('appVersionState') or v['attributes'].get('appStoreState') for v in liste}
        self.yayinda = any(d in ('READY_FOR_DISTRIBUTION', 'READY_FOR_SALE', 'REPLACED_WITH_NEW_VERSION') for d in durum.values())
        with open(os.path.join(self.kok, 'app/pubspec.yaml'), encoding='utf-8') as f:
            uygulama = re.search(r'^version:\s*([\d.]+)', f.read(), re.M).group(1)
        self.surum = next((v for v in liste if durum[v['id']] in DUZENLENIR), None)
        if not self.surum and not liste:
            self.surum = self.olustur(f'Sürüm {uygulama}', 'appStoreVersions', {'platform': 'IOS', 'versionString': uygulama},
                                      {'app': ('apps', self.app['id'])})
        if not self.surum:
            self.korundu.append('Sürüm sayfası: incelemede ya da yayında, düzenlenebilir sürüm yok')
        elif self.surum['attributes']['versionString'] != uygulama:
            self.eksik.append(f"Sürüm numarası: App Store Connect'te {self.surum['attributes']['versionString']}, uygulamada {uygulama}. "
                              'TestFlight\'ı etkilemez; mağazaya göndermeden önce eşitlenmeli')

    def surum_metinleri(self):
        if not self.surum:
            return
        self.yaz('Telif', 'appStoreVersions', self.surum, {'copyright': self.ayar['telif']}, {'copyright': self.ayar_gecmisi('telif')})
        u = self.ayar['urller']
        istenen = {'description': self.metin('aciklama'), 'keywords': self.metin('anahtar_kelimeler'), 'promotionalText': self.metin('tanitim'),
                   'supportUrl': u['destek'], 'marketingUrl': u['tanitim']}
        bizim = {'description': self.metin_gecmisi('aciklama'), 'keywords': self.metin_gecmisi('anahtar_kelimeler'),
                 'promotionalText': self.metin_gecmisi('tanitim'), 'supportUrl': self.ayar_gecmisi('urller', 'destek'),
                 'marketingUrl': self.ayar_gecmisi('urller', 'tanitim')}
        # "Yenilikler" ilk sürümde kabul edilmez
        if self.yayinda and os.path.exists(os.path.join(self.kok, self.magaza, DIL, 'yenilikler.txt')):
            istenen['whatsNew'], bizim['whatsNew'] = self.metin('yenilikler'), self.metin_gecmisi('yenilikler')
        kayitlar = self.hepsi(f"/v1/appStoreVersions/{self.surum['id']}/appStoreVersionLocalizations")
        self.surum_dili = next((k for k in kayitlar if k['attributes']['locale'] == DIL), None)
        if self.surum_dili:
            self.yaz('Sürüm metinleri', 'appStoreVersionLocalizations', self.surum_dili, istenen, bizim)
        else:
            self.surum_dili = self.olustur('Sürüm metinleri', 'appStoreVersionLocalizations', {'locale': DIL, **istenen},
                                           {'appStoreVersion': ('appStoreVersions', self.surum['id'])})

    def ekranlar(self):
        if not self.surum_dili:
            return
        setler = self.hepsi(f"/v1/appStoreVersionLocalizations/{self.surum_dili['id']}/appScreenshotSets")
        for tur in self.ayar['ekranlar']:
            self.ekran_seti(tur, next((s for s in setler if s['attributes']['screenshotDisplayType'] == tur), None))

    def ekran_seti(self, tur, kume):
        yerel = []
        for d in self.gorseller(tur):
            with open(d, 'rb') as f:
                b = f.read()
            yerel.append((os.path.basename(d), b, hashlib.md5(b).hexdigest()))
        eski = self.hepsi(f"/v1/appScreenshotSets/{kume['id']}/appScreenshots") if kume else []
        ozet = [(e['attributes'].get('sourceFileChecksum'), (e['attributes'].get('assetDeliveryState') or {}).get('state')) for e in eski]
        if [o for o, _ in ozet] == [o for _, _, o in yerel] and all(s != 'FAILED' for _, s in ozet):
            self.tamam.append(f'Ekran görüntüleri {tur}')
            return
        adlar = {a for a, _, _ in yerel}
        bizim = {o for _, _, o in yerel} | {hashlib.md5(b).hexdigest() for a in self.gecmis_gorsel_adlari(tur) | adlar
                                            for b in self.gecmis(f'ekran/{tur}/{a}')}
        # Yarım kalmış yüklemenin özeti yoktur; adı bizimse bizimdir
        yabanci = [e for e, (o, _) in zip(eski, ozet) if o not in bizim and not (o is None and e['attributes'].get('fileName') in adlar)]
        if yabanci and not self.zorla:
            self.korundu.append(f'Ekran görüntüleri {tur}: elle yüklenmiş {len(yabanci)} görsel var, sete dokunulmadı')
            return
        if not kume:
            kume = self.istek('POST', '/v1/appScreenshotSets', {'data': {
                'type': 'appScreenshotSets', 'attributes': {'screenshotDisplayType': tur},
                'relationships': {'appStoreVersionLocalization': {'data': {'type': 'appStoreVersionLocalizations', 'id': self.surum_dili['id']}}}}})['data']
        for e in eski:  # sette en çok 10 görsel olabilir: önce yer açılır
            self.istek('DELETE', f"/v1/appScreenshots/{e['id']}")
        kimlikler = [self.ekran_yukle(kume['id'], ad, b, o) for ad, b, o in yerel]
        self.ekran_bekle(tur, kimlikler)
        self.istek('PATCH', f"/v1/appScreenshotSets/{kume['id']}/relationships/appScreenshots",
                   {'data': [{'type': 'appScreenshots', 'id': i} for i in kimlikler]})
        self.yapildi.append(f'Ekran görüntüleri {tur}: {len(kimlikler)} görsel yüklendi')

    def gecmis_gorsel_adlari(self, tur):
        yol = f'{self.magaza}/ekran/{tur}'
        return {os.path.basename(s) for s in self._git('log', '--format=', '--name-only', '--', yol).decode().split('\n') if s.endswith('.png')}

    def ekran_yukle(self, kume_id, ad, b, ozet):
        g = self.istek('POST', '/v1/appScreenshots', {'data': {
            'type': 'appScreenshots', 'attributes': {'fileName': ad, 'fileSize': len(b)},
            'relationships': {'appScreenshotSet': {'data': {'type': 'appScreenshotSets', 'id': kume_id}}}}})['data']
        for i in g['attributes']['uploadOperations']:
            for deneme in range(4):
                r = requests.request(i['method'], i['url'], data=b[i['offset']:i['offset'] + i['length']], timeout=180,
                                     headers={h['name']: h['value'] for h in i.get('requestHeaders') or []})
                if r.ok:
                    break
                if deneme == 3:
                    raise RuntimeError(f'{ad} yüklenemedi (HTTP {r.status_code})')
                time.sleep(ARALIK * 2 ** deneme)
        self.istek('PATCH', f"/v1/appScreenshots/{g['id']}", {'data': {
            'type': 'appScreenshots', 'id': g['id'], 'attributes': {'uploaded': True, 'sourceFileChecksum': ozet}}})
        print(f'  yüklendi: {ad}', flush=True)
        return g['id']

    def ekran_bekle(self, tur, kimlikler):
        son = time.time() + GORSEL_BEKLE
        for i in kimlikler:
            while True:
                a = self.istek('GET', f'/v1/appScreenshots/{i}')['data']['attributes']
                durum = a.get('assetDeliveryState') or {}
                if durum.get('state') == 'COMPLETE':
                    break
                if durum.get('state') == 'FAILED':
                    raise RuntimeError(f"{tur}/{a.get('fileName')}: Apple görseli kabul etmedi ({durum.get('errors')})")
                if time.time() > son:
                    self.eksik.append(f'Ekran görüntüleri {tur}: Apple hâlâ işliyor, birazdan App Store Connect\'ten bakın')
                    return
                time.sleep(ARALIK)

    def fiyat(self):
        takvim = self.varsa(f"/v1/apps/{self.app['id']}/appPriceSchedule", {'include': 'manualPrices'})
        if takvim.get('included') and not self.zorla:
            r = self.istek('GET', f"/v1/appPriceSchedules/{takvim['data']['id']}/manualPrices", params={'include': 'appPricePoint', 'limit': 200})
            ucretli = [p for p in r.get('included', []) if float(p['attributes'].get('customerPrice') or 0) > 0]
            (self.korundu if ucretli else self.tamam).append('Fiyat: elle ücretli yapılmış' if ucretli else 'Fiyat: ücretsiz')
            return
        bolge = self.ayar['fiyat_bolgesi']
        ucretsiz = next(p for p in self.hepsi(f"/v1/apps/{self.app['id']}/appPricePoints", {'filter[territory]': bolge})
                        if float(p['attributes'].get('customerPrice') or 0) == 0)
        self.istek('POST', '/v1/appPriceSchedules', {
            'data': {'type': 'appPriceSchedules', 'relationships': {
                'app': {'data': {'type': 'apps', 'id': self.app['id']}},
                'baseTerritory': {'data': {'type': 'territories', 'id': bolge}},
                'manualPrices': {'data': [{'type': 'appPrices', 'id': '${ucretsiz}'}]}}},
            'included': [{'type': 'appPrices', 'id': '${ucretsiz}', 'attributes': {'startDate': None, 'endDate': None},
                          'relationships': {'appPricePoint': {'data': {'type': 'appPricePoints', 'id': ucretsiz['id']}}}}]})
        self.yapildi.append('Fiyat: ücretsiz')

    def ulkeler(self):
        v = self.varsa(f"/v1/apps/{self.app['id']}/appAvailabilityV2").get('data')
        if not v:
            bolgeler = self.hepsi('/v1/territories')
            self.istek('POST', '/v2/appAvailabilities', {
                'data': {'type': 'appAvailabilities', 'attributes': {'availableInNewTerritories': True}, 'relationships': {
                    'app': {'data': {'type': 'apps', 'id': self.app['id']}},
                    'territoryAvailabilities': {'data': [{'type': 'territoryAvailabilities', 'id': f'${{b{i}}}'} for i in range(len(bolgeler))]}}},
                'included': [{'type': 'territoryAvailabilities', 'id': f'${{b{i}}}', 'attributes': {'available': True},
                              'relationships': {'territory': {'data': {'type': 'territories', 'id': b['id']}}}} for i, b in enumerate(bolgeler)]})
            self.yapildi.append(f'Ülkeler: {len(bolgeler)} ülke açıldı')
            return
        liste = self.hepsi(f"/v2/appAvailabilities/{v['id']}/territoryAvailabilities")
        kapali = [b for b in liste if not b['attributes'].get('available')]
        if kapali and self.zorla:
            for b in kapali:
                self.istek('PATCH', f"/v1/territoryAvailabilities/{b['id']}", {'data': {
                    'type': 'territoryAvailabilities', 'id': b['id'], 'attributes': {'available': True}}})
            self.yapildi.append(f'Ülkeler: kapalı {len(kapali)} ülke açıldı')
        elif kapali:
            self.korundu.append(f'Ülkeler: {len(kapali)} ülke App Store Connect\'te kapalı')
        else:
            self.tamam.append(f'Ülkeler: {len(liste)} ülke açık')
        sorun = {}
        for b in liste:
            for d in b['attributes'].get('contentStatuses') or []:
                if not d.startswith(('AVAILABLE', 'PROCESSING', 'PREORDER')):
                    sorun[d] = sorun.get(d, 0) + 1
        if sorun:
            self.eksik.append('Ülkeler, Apple ek belge istiyor: ' + ', '.join(f'{d} ({n} ülke)' for d, n in sorted(sorun.items())))

    def ote_uygulamalardan(self, alan):
        """Aynı hesabın öteki uygulamalarında en çok geçen değer: her uygulama için yeniden sorulmaz"""
        def al(yol, params=None):
            # Öteki uygulamalar yalnızca okunur; okunamayan atlanır
            try:
                return self.varsa(yol, params).get('data')
            except tf.ApiHatasi:
                return None

        if self.oteki is None:
            self.oteki = {'contactPhone': [], 'feedbackEmail': []}
            for a in self.hepsi('/v1/apps'):
                if a['id'] == self.app['id']:
                    continue
                kayitlar = [al(f"/v1/apps/{a['id']}/betaAppReviewDetail")]
                kayitlar += al(f"/v1/apps/{a['id']}/betaAppLocalizations") or []
                for v in al(f"/v1/apps/{a['id']}/appStoreVersions", {'limit': 3}) or []:
                    kayitlar.append(al(f"/v1/appStoreVersions/{v['id']}/appStoreReviewDetail"))
                for k in filter(None, kayitlar):
                    for n, l in self.oteki.items():
                        if d := (k['attributes'].get(n) or '').strip():
                            bicim = telefon(d) if n == 'contactPhone' else d
                            if os.environ.get('GITHUB_ACTIONS'):
                                print(f'::add-mask::{d}\n::add-mask::{bicim}')
                            l.append(bicim)
        l = self.oteki[alan]
        d = max(l, key=l.count) if l else ''
        if d:
            self.gizli.append(d)
        return d

    def iletisim(self):
        e = {a: os.environ.get('INCELEME_' + a, '').strip() for a in ('AD', 'SOYAD', 'TELEFON', 'EPOSTA')}
        if not (e['AD'] and e['SOYAD'] and e['EPOSTA']):
            # Apple'ın zaten bildiği hesap sahibi; yalnızca Apple'a görünen alana yazılır
            sahip = next((k['attributes'] for k in self.hepsi('/v1/users') if 'ACCOUNT_HOLDER' in (k['attributes'].get('roles') or [])), {})
            for alan, kaynak in (('AD', 'firstName'), ('SOYAD', 'lastName'), ('EPOSTA', 'username')):
                e[alan] = e[alan] or sahip.get(kaynak) or ''
            for v in (e['AD'], e['SOYAD'], e['EPOSTA']):
                if v and os.environ.get('GITHUB_ACTIONS'):
                    print(f'::add-mask::{v}')
            self.gizli += [e['AD'], e['SOYAD'], e['EPOSTA']]
        e['TELEFON'] = e['TELEFON'] or self.ote_uygulamalardan('contactPhone')
        if e['TELEFON'] and not re.fullmatch(r'\+\d[\d ]{7,17}', e['TELEFON']):
            self.eksik.append('INCELEME_TELEFON ülke koduyla yazılmalı: + ve rakamlar')
            e['TELEFON'] = ''
        return {'contactFirstName': e['AD'], 'contactLastName': e['SOYAD'], 'contactPhone': e['TELEFON'], 'contactEmail': e['EPOSTA']}

    def iletisim_eksigi(self, baslik, simdiki, istenen):
        ad = {'contactFirstName': 'INCELEME_AD', 'contactLastName': 'INCELEME_SOYAD', 'contactPhone': 'INCELEME_TELEFON', 'contactEmail': 'INCELEME_EPOSTA'}
        bos = [s for a, s in ad.items() if not simdiki.get(a) and not istenen.get(a)]
        if bos:
            self.eksik.append(f'{baslik}: ' + ', '.join(bos) + ' secret\'ı girilmeli')

    def inceleme_gecmisi(self, d):
        # Apple yeni kayıtta "giriş gerekli"yi işaretli getirebilir: hesap adı boşsa elle seçilmiş sayılmaz
        return {'notes': self.metin_gecmisi('inceleme_notlari'), 'demoAccountRequired': () if d['attributes'].get('demoAccountName') else (True,)}

    def inceleme(self):
        if not self.surum:
            return
        kisi = self.iletisim()
        istenen = {'notes': self.metin('inceleme_notlari'), 'demoAccountRequired': False, **kisi}
        d = self.varsa(f"/v1/appStoreVersions/{self.surum['id']}/appStoreReviewDetail").get('data')
        baslik = 'App Store inceleme bilgisi'
        self.iletisim_eksigi(baslik, d['attributes'] if d else {}, kisi)
        if d:
            self.yaz(baslik, 'appStoreReviewDetails', d, istenen, self.inceleme_gecmisi(d), gizle=True)
            return
        tam = all(kisi.values())
        try:
            self.olustur(baslik, 'appStoreReviewDetails', istenen, {'appStoreVersion': ('appStoreVersions', self.surum['id'])})
        except tf.ApiHatasi as e:
            if tam or e.kod not in (409, 422):
                raise
            print('  Apple iletişim bilgisi eksikken inceleme bilgisini kaydetmedi')

    def testflight(self):
        istenen = {'description': self.metin('testflight_aciklama'), 'feedbackEmail': os.environ.get('GERI_BILDIRIM_EPOSTA', '').strip() or self.ote_uygulamalardan('feedbackEmail'),
                   'marketingUrl': self.ayar['urller']['tanitim'], 'privacyPolicyUrl': self.ayar['urller']['gizlilik']}
        bizim = {'description': self.metin_gecmisi('testflight_aciklama'), 'marketingUrl': self.ayar_gecmisi('urller', 'tanitim'),
                 'privacyPolicyUrl': self.ayar_gecmisi('urller', 'gizlilik')}
        k = next((k for k in self.hepsi(f"/v1/apps/{self.app['id']}/betaAppLocalizations") if k['attributes']['locale'] == DIL), None)
        if k:
            self.yaz('TestFlight bilgisi', 'betaAppLocalizations', k, istenen, bizim, gizle=True)
        else:
            self.olustur('TestFlight bilgisi', 'betaAppLocalizations', {'locale': DIL, **istenen}, {'app': ('apps', self.app['id'])})
        if not istenen['feedbackEmail'] and not (k and k['attributes'].get('feedbackEmail')):
            self.eksik.append('TestFlight geri bildirim e-postası: GERI_BILDIRIM_EPOSTA secret\'ı girilmeli (test edenler görür)')

    def testflight_inceleme(self):
        kisi = self.iletisim()
        d = self.istek('GET', f"/v1/apps/{self.app['id']}/betaAppReviewDetail")['data']
        baslik = 'TestFlight inceleme bilgisi'
        self.iletisim_eksigi(baslik, d['attributes'], kisi)
        try:
            self.yaz(baslik, 'betaAppReviewDetails', d, {'notes': self.metin('inceleme_notlari'), 'demoAccountRequired': False, **kisi},
                     self.inceleme_gecmisi(d), gizle=True)
        except tf.ApiHatasi as e:
            # Telefon yalnızca dışarıdan test eden çağrılırken gerekir; iç testler bununla durmaz
            if all(kisi.values()) or e.kod not in (409, 422):
                raise
            print('  Apple iletişim bilgisi eksikken TestFlight inceleme bilgisini kaydetmedi')

    def build(self):
        liste = self.istek('GET', '/v1/builds', params={'filter[app]': self.app['id'], 'filter[processingState]': 'VALID',
                                                        'filter[expired]': 'false', 'sort': '-uploadedDate', 'limit': 1})['data']
        if not liste:
            self.eksik.append('Henüz işlenmiş build yok: "Neler denenecek" metni ve şifreleme beyanı ilk build gelince, bu akış yeniden çalışınca yazılır')
            return
        b, no = liste[0], liste[0]['attributes'].get('version')
        # Uygulama yalnızca işletim sisteminin HTTPS'ini kullanır: muaf
        self.yaz(f'Build {no} şifreleme beyanı', 'builds', b, {'usesNonExemptEncryption': False})
        metin = self.metin('testflight_denenecekler')
        k = next((k for k in self.hepsi(f"/v1/builds/{b['id']}/betaBuildLocalizations") if k['attributes']['locale'] == DIL), None)
        if k:
            self.yaz(f'Build {no} "Neler denenecek"', 'betaBuildLocalizations', k, {'whatsNew': metin},
                     {'whatsNew': self.metin_gecmisi('testflight_denenecekler')})
        else:
            self.olustur(f'Build {no} "Neler denenecek"', 'betaBuildLocalizations', {'locale': DIL, 'whatsNew': metin}, {'build': ('builds', b['id'])})

    # ------------------------------------------------------------ akış
    def bolum(self, ad, fn):
        print(f'== {ad}', flush=True)
        try:
            fn()
        except (tf.ApiHatasi, requests.RequestException, RuntimeError, KeyError, StopIteration) as e:
            self.hata.append(f'{ad}: {type(e).__name__} {e}' if not isinstance(e, tf.ApiHatasi) else f'{ad}: {e}')

    def calistir(self):
        kayitlar = self.istek('GET', '/v1/apps', params={'filter[bundleId]': tf.BUNDLE})['data']
        self.app = next((k for k in kayitlar if k['attributes']['bundleId'] == tf.BUNDLE), None)
        if not self.app:
            self.hata.append(f"Uygulama kaydı yok. Apple bunu yalnızca elle açtırıyor: appstoreconnect.apple.com > Uygulamalar > + > "
                             f'Yeni Uygulama > iOS, Türkçe, Bundle ID {tf.BUNDLE} (docs/TESTFLIGHT.md). Sonra bu akışı yeniden çalıştırın')
            return self.rapor()
        self.bilgi = self.surum = self.surum_dili = None
        self.yayinda = False

        def bilgi():
            self.bilgi = self.bilgi_kaydi()
        for ad, fn in (('Uygulama kaydı', bilgi), ('İçerik hakları', self.icerik_haklari), ('Uygulama bilgisi', self.uygulama_bilgisi),
                       ('Kategoriler', self.kategoriler), ('Yaş derecelendirmesi', self.yas), ('Sürüm', self.surum_bul),
                       ('Sürüm metinleri', self.surum_metinleri), ('Ekran görüntüleri', self.ekranlar), ('Fiyat', self.fiyat),
                       ('Ülkeler', self.ulkeler), ('App Store inceleme bilgisi', self.inceleme), ('TestFlight bilgisi', self.testflight),
                       ('TestFlight inceleme bilgisi', self.testflight_inceleme), ('Son build', self.build)):
            self.bolum(ad, fn)
        return self.rapor()

    def rapor(self):
        elle = [
            'App Privacy (uygulama gizliliği) yanıtları: Apple API\'ye kapalı tutuyor. Yanıtlar hazır: docs/APP-PRIVACY.md',
            'AB satıcı durumu (Digital Services Act): App Store Connect > İşletme. Yapılmazsa uygulama AB ülkelerinde görünmez',
            'Sürüme build seçip "İncelemeye Gönder": bu akış bilerek yapmaz',
        ]
        bolumler = (('HATA', self.hata), ('YAPILDI', self.yapildi), ('ZATEN DOĞRU', self.tamam),
                    ('KORUNDU (elle değiştirilmiş; ezmek için akışı "zorla" ile çalıştırın)', self.korundu),
                    ('EKSİK', tekil(self.eksik)), ("APPLE'IN YALNIZCA ELLE YAPTIRDIĞI (bir kez)", elle))
        metin = []
        for baslik, liste in bolumler:
            if liste:
                metin += [f'### {baslik}', *(f'- {self.temizle(x)}' for x in liste), '']
        metin = '\n'.join(metin)
        print('\n' + metin)
        for h in self.hata:
            print('::error::' + self.temizle(h).replace('\n', ' '))
        if os.environ.get('GITHUB_STEP_SUMMARY'):
            with open(os.environ['GITHUB_STEP_SUMMARY'], 'a', encoding='utf-8') as f:
                f.write('## App Store Connect\n\n' + metin)
        return 1 if self.hata else 0

    def temizle(self, metin):
        for g in self.gizli:
            if len(g) > 2:
                metin = metin.replace(g, '***')
        return metin


def sade(s):
    return s.replace('\r\n', '\n').strip()


def kisalt(v):
    s = str(v).replace('\n', ' ')
    return s if len(s) <= 40 else s[:39] + '…'


def tekil(liste):
    return list(dict.fromkeys(liste))


def main():
    d = Doldur(zorla='--zorla' in sys.argv or os.environ.get('ZORLA') == 'true')
    sorun = d.denetle()
    if sorun:
        for s in sorun:
            print(f'::error::{s}')
        return 1
    print('Mağaza dosyaları geçerli.')
    return 0 if '--denetle' in sys.argv else d.calistir()


if __name__ == '__main__':
    try:
        sys.exit(main())
    except tf.ApiHatasi as e:
        tf.dur(f'App Store Connect: {e}')
