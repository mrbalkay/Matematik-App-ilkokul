"""Testler için yerel sahte App Store Connect (127.0.0.1). Gerçek Apple'a istek gitmez.

Kayıtları bellekte tutar. Yazma isteklerinin gövdesini Apple'ın yayımladığı şemanın özetiyle (asc_sema.json) denetler:
bilinmeyen alan, yanlış tür, yanlış seçenek ya da eksik zorunlu alan 422 döner.
"""
import hashlib
import json
import os
import re
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qsl, unquote, urlsplit

with open(os.path.join(os.path.dirname(__file__), 'asc_sema.json'), encoding='utf-8') as _f:
    SEMA = json.load(_f)
GUNCELLE = {'apps': 'App', 'appInfos': 'AppInfo', 'appInfoLocalizations': 'AppInfoLocalization', 'appStoreVersions': 'AppStoreVersion',
            'appStoreVersionLocalizations': 'AppStoreVersionLocalization', 'ageRatingDeclarations': 'AgeRatingDeclaration',
            'appScreenshots': 'AppScreenshot', 'appScreenshotSets': 'AppScreenshotSet', 'appStoreReviewDetails': 'AppStoreReviewDetail',
            'betaAppLocalizations': 'BetaAppLocalization', 'betaAppReviewDetails': 'BetaAppReviewDetail', 'builds': 'Build',
            'betaBuildLocalizations': 'BetaBuildLocalization', 'appPriceSchedules': 'AppPriceSchedule', 'appAvailabilities': 'AppAvailabilityV2',
            'territoryAvailabilities': 'TerritoryAvailability'}
# çocuk türü -> (ilişki adı, üst yol parçası)
UST = {'appInfos': 'app', 'appInfoLocalizations': 'appInfo', 'appStoreVersions': 'app', 'appStoreVersionLocalizations': 'appStoreVersion',
       'appScreenshotSets': 'appStoreVersionLocalization', 'appScreenshots': 'appScreenshotSet', 'betaAppLocalizations': 'app',
       'betaBuildLocalizations': 'build'}


def uyumsuz(s, v, yol=''):
    """Şemaya uymayan ilk yer; uyuyorsa None"""
    if not s:
        return None
    if v is None:
        return None if s.get('nullable') else f'{yol}: null olamaz'
    if 'enum' in s and v not in s['enum']:
        return f'{yol}: {v} seçenek değil'
    tur = {'object': dict, 'array': list, 'string': str, 'boolean': bool, 'integer': int}.get(s.get('type'), object)
    if not isinstance(v, tur):
        return f'{yol}: tür yanlış'
    if isinstance(v, dict) and 'properties' in s:
        for k in s.get('required', []):
            if k not in v:
                return f'{yol}.{k}: eksik'
        for k, x in v.items():
            if k not in s['properties']:
                return f'{yol}.{k}: bilinmeyen alan'
            if h := uyumsuz(s['properties'][k], x, f'{yol}.{k}'):
                return h
    if isinstance(v, list):
        for i, x in enumerate(v):
            if h := uyumsuz(s.get('items'), x, f'{yol}[{i}]'):
                return h
    return None


class Hata(Exception):
    def __init__(self, kod, metin):
        super().__init__(metin)
        self.kod = kod


class SahteAsc:
    def __init__(self, uygulama=True):
        self.kayit, self.cagri, self.yazma, self.sayac = {}, [], [], 0
        self.alinmis_adlar, self.gecici_hata, self.hata_yolu, self.parca = set(), 0, None, 300_000
        self.bolgeler, self.yuklenen = ['TUR', 'USA', 'DEU', 'KOR'], {}
        self.kategoriler = ['EDUCATION', 'GAMES', 'GAMES_FAMILY', 'GAMES_PUZZLE']
        if uygulama:
            # Yeni Uygulama ekranından sonraki hâl
            self.ekle('apps', {'bundleId': 'net.balkay.matematik', 'name': 'Maths: Matematik Maceram', 'primaryLocale': 'tr', 'contentRightsDeclaration': None}, no='APP')
            self.ekle('appInfos', {'state': 'PREPARE_FOR_SUBMISSION'}, {'app': 'APP'}, 'INFO')
            self.ekle('appInfoLocalizations', {'locale': 'tr', 'name': 'Maths: Matematik Maceram', 'subtitle': None, 'privacyPolicyUrl': None}, {'appInfo': 'INFO'}, 'BILGI')
            yas = SEMA['AgeRatingDeclarationUpdateRequest']['properties']['data']['properties']['attributes']['properties']
            self.ekle('ageRatingDeclarations', {a: None for a in yas}, no='YAS')
            self.ekle('appStoreVersions', {'versionString': '1.0', 'platform': 'IOS', 'appVersionState': 'PREPARE_FOR_SUBMISSION', 'copyright': None}, {'app': 'APP'}, 'SURUM')
            self.ekle('appStoreVersionLocalizations', {'locale': 'tr', 'description': None, 'keywords': None, 'promotionalText': None,
                                                       'supportUrl': None, 'marketingUrl': None}, {'appStoreVersion': 'SURUM'}, 'METIN')
            self.ekle('betaAppReviewDetails', {'contactFirstName': None, 'contactLastName': None, 'contactPhone': None, 'contactEmail': None,
                                               'notes': None, 'demoAccountName': None, 'demoAccountRequired': True}, no='TFI')
            self.ekle('users', {'username': 'sahip@ornek.test', 'firstName': 'Deneme', 'lastName': 'Sahip', 'roles': ['ACCOUNT_HOLDER']}, no='KISI')
        sunucu = self

        class Isleyici(BaseHTTPRequestHandler):
            protocol_version = 'HTTP/1.1'

            def log_message(self, *a):
                pass

            def _isle(self):
                b = self.rfile.read(int(self.headers.get('Content-Length') or 0))
                u = urlsplit(self.path)
                try:
                    if u.path.startswith('/yukle/'):
                        kod, govde = sunucu.parca_al(u.path, b, self.headers)
                    else:
                        if not (self.headers.get('Authorization') or '').startswith('Bearer ey'):
                            raise Hata(401, 'jeton yok')
                        kod, govde = sunucu.isle(self.command, unquote(u.path), dict(parse_qsl(u.query)), json.loads(b) if b else None)
                except Hata as e:
                    kod, govde = e.kod, {'errors': [{'title': 'Hata', 'detail': str(e)}]}
                c = json.dumps(govde).encode() if govde is not None else b''
                self.send_response(kod)
                self.send_header('Content-Length', str(len(c)))
                self.end_headers()
                self.wfile.write(c)
            do_GET = do_POST = do_PATCH = do_DELETE = do_PUT = _isle

        self.http = ThreadingHTTPServer(('127.0.0.1', 0), Isleyici)
        self.adres = f'http://127.0.0.1:{self.http.server_port}'
        threading.Thread(target=self.http.serve_forever, daemon=True).start()

    def kapat(self):
        self.http.shutdown()
        self.http.server_close()

    def ekle(self, tur, nitelik, iliski=None, no=None):
        self.sayac += 1
        no = no or f'{tur}-{self.sayac}'
        self.kayit.setdefault(tur, {})[no] = {'type': tur, 'id': no, 'attributes': dict(nitelik),
                                              'relationships': {k: {'data': {'id': v}} for k, v in (iliski or {}).items()}}
        return self.kayit[tur][no]

    def al(self, tur, no):
        return self.kayit[tur][no]['attributes']

    def cocuk(self, tur, ust):
        return [k for k in self.kayit.get(tur, {}).values() if k['relationships'][UST[tur]]['data']['id'] == ust]

    def parca_al(self, yol, b, baslik):
        _, _, no, yer = yol.split('/')
        if baslik.get('X-Parca') != yer or baslik.get('Authorization'):
            raise Hata(400, 'yükleme başlıkları yanlış')
        self.yuklenen.setdefault(no, {})[int(yer)] = b
        return 200, None

    def isle(self, yontem, yol, sorgu, govde):
        self.cagri.append((yontem, yol))
        if yontem != 'GET':
            self.yazma.append((yontem, yol, govde))
        if self.gecici_hata:
            self.gecici_hata -= 1
            raise Hata(429, 'hız sınırı')
        if self.hata_yolu and self.hata_yolu in yol:
            raise Hata(409, 'bu bölüm kapalı')
        if 'limit' in sorgu and int(sorgu['limit']) > 200:
            raise Hata(400, 'limit en çok 200')
        p = yol.strip('/').split('/')[1:]
        return {'GET': self.oku, 'POST': self.olustur, 'PATCH': self.guncelle, 'DELETE': self.sil}[yontem](p, sorgu, govde)

    def sayfala(self, liste, sorgu, yol):
        n, bas = int(sorgu.get('limit', 50)), int(sorgu.get('cursor', 0))
        n = min(n, 3)  # sayfalama her zaman denensin
        r = {'data': liste[bas:bas + n], 'links': {}}
        if bas + n < len(liste):
            r['links']['next'] = f'{self.adres}/{yol}?limit={n}&cursor={bas + n}'
        return 200, r

    def oku(self, p, sorgu, _):
        tur = p[0]
        if tur == 'apps' and len(p) == 1:
            return 200, {'data': list(self.kayit.get('apps', {}).values())}
        if tur == 'appCategories':
            return 200, {'data': [{'type': tur, 'id': k} for k in self.kategoriler if '_' not in k],
                         'included': [{'type': tur, 'id': k} for k in self.kategoriler if '_' in k]}
        if tur == 'territories':
            return self.sayfala([{'type': tur, 'id': b} for b in self.bolgeler], sorgu, 'v1/territories')
        if tur == 'users':
            return self.sayfala(list(self.kayit['users'].values()), sorgu, 'v1/users')
        if tur == 'builds' and len(p) == 1:
            return 200, {'data': [b for b in self.kayit.get('builds', {}).values() if b['attributes']['processingState'] == sorgu['filter[processingState]']][:1]}
        if len(p) == 2:
            return 200, {'data': self.kayit[tur][p[1]]}
        alt, yol = p[2], f'v{2 if tur == "appAvailabilities" else 1}/' + '/'.join(p)
        tekil = {'ageRatingDeclaration': ('ageRatingDeclarations', 'YAS'), 'betaAppReviewDetail': ('betaAppReviewDetails', 'TFI')}
        if alt == 'betaAppReviewDetail' and p[1] != 'APP':
            return 200, {'data': self.kayit[tekil[alt][0]].get(f'TFI-{p[1]}')}
        if alt in tekil:
            t, no = tekil[alt]
            return 200, {'data': self.kayit[t][no]}
        if alt == 'appStoreReviewDetail':
            d = list(self.kayit.get('appStoreReviewDetails', {}).values())
            return 200, {'data': d[0] if d else None}
        if alt in ('appPriceSchedule', 'appAvailabilityV2'):
            d = list(self.kayit.get({'appPriceSchedule': 'appPriceSchedules', 'appAvailabilityV2': 'appAvailabilities'}[alt], {}).values())
            if not d:
                raise Hata(404, 'kayıt yok')
            return 200, {'data': d[0], 'included': d[0].get('ek', [])}
        if alt == 'manualPrices':
            return 200, {'data': [], 'included': [self.fiyat_noktasi(self.kayit[tur][p[1]]['nokta'])]}
        if alt == 'appPricePoints':
            return self.sayfala([self.fiyat_noktasi(f"{sorgu.get('filter[territory]', 'TUR')}-{f}") for f in ('9.99', '4.99', '0.0')][::-1], sorgu, yol)
        if alt == 'territoryAvailabilities':
            return self.sayfala(list(self.kayit['territoryAvailabilities'].values()), sorgu, yol)
        return self.sayfala(self.cocuk(alt, p[1]), sorgu, yol)

    def fiyat_noktasi(self, no):
        return {'type': 'appPricePoints', 'id': no, 'attributes': {'customerPrice': no.split('-')[1]}}

    def denetle(self, tur, is_, govde):
        if h := uyumsuz(SEMA[f'{GUNCELLE[tur]}{is_}Request'], govde):
            raise Hata(422, h)
        ad = (govde['data'].get('attributes') or {}).get('name')
        if tur == 'appInfoLocalizations' and ad in self.alinmis_adlar:
            raise Hata(409, 'The App Name you entered is already being used.')

    def olustur(self, p, _, govde):
        tur = p[0]
        self.denetle(tur, 'Create', govde)
        d = govde['data']
        if tur == 'appPriceSchedules':
            k = self.ekle(tur, {})
            k['ek'], k['nokta'] = [{'type': 'appPrices', 'id': 'x'}], govde['included'][0]['relationships']['appPricePoint']['data']['id']
            return 201, {'data': k}
        if tur == 'appAvailabilities':
            kimlik = [x['id'] for x in d['relationships']['territoryAvailabilities']['data']]
            if kimlik != [x['id'] for x in govde['included']]:
                raise Hata(409, 'included uyuşmuyor')
            for x in govde['included']:
                self.ekle('territoryAvailabilities', {**x['attributes'], 'contentStatuses': ['AVAILABLE']}, no=x['relationships']['territory']['data']['id'])
            return 201, {'data': self.ekle(tur, {})}
        k = self.ekle(tur, d.get('attributes') or {}, {a: v['data']['id'] for a, v in d['relationships'].items()})
        if tur == 'appScreenshots':
            if len(self.cocuk(tur, d['relationships']['appScreenshotSet']['data']['id'])) > 10:
                raise Hata(409, 'en çok 10 görsel')
            n = d['attributes']['fileSize']
            k['attributes'].update(sourceFileChecksum=None, assetDeliveryState={'state': 'AWAITING_UPLOAD'}, uploadOperations=[
                {'method': 'PUT', 'url': f"{self.adres}/yukle/{k['id']}/{i}", 'offset': i, 'length': min(self.parca, n - i),
                 'requestHeaders': [{'name': 'X-Parca', 'value': str(i)}]} for i in range(0, n, self.parca)])
        return 201, {'data': k}

    def guncelle(self, p, _, govde):
        if p[2:] == ['relationships', 'appScreenshots']:
            if h := uyumsuz(SEMA['AppScreenshotSetAppScreenshotsLinkagesRequest'], govde):
                raise Hata(422, h)
            sira = [x['id'] for x in govde['data']]
            self.kayit['appScreenshots'] = dict(sorted(self.kayit['appScreenshots'].items(), key=lambda x: sira.index(x[0]) if x[0] in sira else 99))
            return 204, None
        tur, no = p
        self.denetle(tur, 'Update', govde)
        k, d = self.kayit[tur][no], govde['data']
        if d['id'] != no:
            raise Hata(409, 'kimlik uyuşmuyor')
        nitelik = d.get('attributes') or {}
        if tur == 'appScreenshots':
            b = b''.join(v for _, v in sorted(self.yuklenen.get(no, {}).items()))
            tamam = hashlib.md5(b).hexdigest() == nitelik['sourceFileChecksum'] and len(b) == k['attributes']['fileSize']
            nitelik = {'sourceFileChecksum': nitelik['sourceFileChecksum'], 'assetDeliveryState': {'state': 'COMPLETE' if tamam else 'FAILED', 'errors': []}}
        k['attributes'].update(nitelik)
        k['relationships'].update(d.get('relationships') or {})
        return 200, {'data': k}

    def sil(self, p, *_):
        del self.kayit[p[0]][p[1]]
        return 204, None
