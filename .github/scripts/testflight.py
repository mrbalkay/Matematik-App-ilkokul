#!/usr/bin/env python3
"""TestFlight gönderiminin App Store Connect adımları.

  testflight.py hazirla           anahtarları, Bundle ID'yi, uygulama kaydını ve iç test grubunu denetler / kurar
  testflight.py sertifika-once    DOSYA: derlemeden önceki sertifika listesini saklar
  testflight.py sertifika-temizle DOSYA: yalnızca bu derlemenin ürettiği geliştirme sertifikasını iptal eder
  testflight.py bekle NUMARA      Apple'ın işlemesini bekler, build'i iç test grubuna açar

Ortam: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH; isteğe bağlı TESTER_EMAIL (boşsa hesap sahibi davet edilir).
Günlüğe tam e-posta yazılmaz.
"""
import os
import sys
import time

import jwt
import requests

API = 'https://api.appstoreconnect.apple.com'
BUNDLE = 'net.balkay.matematik'
AD = 'Matematik Macerasi'
GRUP = 'Dahili Test'


class ApiHatasi(Exception):
    def __init__(self, kod, metin):
        super().__init__(f'{kod}: {metin}')
        self.kod = kod


def istek(yontem, yol, govde=None, params=None):
    simdi = int(time.time())
    with open(os.environ['ASC_KEY_PATH'], encoding='utf-8') as f:
        anahtar = f.read()
    t = jwt.encode({'iss': os.environ['ASC_ISSUER_ID'], 'iat': simdi, 'exp': simdi + 1000, 'aud': 'appstoreconnect-v1'},
                   anahtar, algorithm='ES256', headers={'kid': os.environ['ASC_KEY_ID'], 'typ': 'JWT'})
    r = requests.request(yontem, API + yol, json=govde, params=params, timeout=60, headers={'Authorization': f'Bearer {t}'})
    if r.status_code >= 400:
        try:
            metin = '; '.join(f"{h.get('title', '')} {h.get('detail', '')}".strip() for h in r.json()['errors'])
        except (ValueError, KeyError):
            metin = r.text[:300]
        raise ApiHatasi(r.status_code, metin)
    return r.json() if r.text else {}


def dur(metin):
    print(f'::error::{metin}')
    sys.exit(1)


def maske(eposta):
    ad, _, alan = eposta.partition('@')
    return f'{ad[:2]}***@{alan}'


def cikti(ad, deger):
    if os.environ.get('GITHUB_OUTPUT'):
        with open(os.environ['GITHUB_OUTPUT'], 'a', encoding='utf-8') as f:
            f.write(f'{ad}={deger}\n')


def uygulama():
    v = istek('GET', '/v1/apps', params={'filter[bundleId]': BUNDLE})['data']
    return next((a for a in v if a['attributes']['bundleId'] == BUNDLE), None)


def ic_grup(app_id):
    v = istek('GET', f'/v1/apps/{app_id}/betaGroups', params={'limit': 50})['data']
    ic = [g for g in v if g['attributes'].get('isInternalGroup')]
    return next((g for g in ic if g['attributes'].get('hasAccessToAllBuilds')), ic[0] if ic else None)


def davet(grup_id):
    """Kişiyi iç test grubuna ekler. İç test yalnızca App Store Connect kullanıcılarına açıktır."""
    kisiler = istek('GET', '/v1/users', params={'limit': 200})['data']
    istenen = os.environ.get('TESTER_EMAIL', '').strip().lower()
    if istenen:
        kisi = next((k['attributes'] for k in kisiler if k['attributes'].get('username', '').lower() == istenen), None)
        if not kisi:
            print(f"::warning::{maske(istenen)} App Store Connect kullanıcısı değil; iç test için önce 'Kullanıcılar ve Erişim'den eklenmeli.")
            return
    else:
        kisi = next((k['attributes'] for k in kisiler if 'ACCOUNT_HOLDER' in (k['attributes'].get('roles') or [])), None)
        if not kisi:
            print('::warning::Hesap sahibi bulunamadı; TESTER_EMAIL secretını girin.')
            return
    eposta = kisi['username']
    uyeler = istek('GET', f'/v1/betaGroups/{grup_id}/betaTesters', params={'limit': 200})['data']
    if any((u['attributes'].get('email') or '').lower() == eposta.lower() for u in uyeler):
        print(f'Test eden zaten grupta: {maske(eposta)}')
        return
    try:
        istek('POST', '/v1/betaTesters', {'data': {
            'type': 'betaTesters',
            'attributes': {'email': eposta, 'firstName': kisi.get('firstName') or '', 'lastName': kisi.get('lastName') or ''},
            'relationships': {'betaGroups': {'data': [{'type': 'betaGroups', 'id': grup_id}]}}}})
    except ApiHatasi as e:
        if e.kod != 409:
            raise
        var = istek('GET', '/v1/betaTesters', params={'filter[email]': eposta})['data']
        if not var:
            raise
        istek('POST', f'/v1/betaGroups/{grup_id}/relationships/betaTesters', {'data': [{'type': 'betaTesters', 'id': var[0]['id']}]})
    print(f'Test eden gruba eklendi: {maske(eposta)}')


def hazirla():
    try:
        v = istek('GET', '/v1/bundleIds', params={'filter[identifier]': BUNDLE, 'limit': 50})['data']
    except ApiHatasi as e:
        dur(f'App Store Connect anahtarı kabul edilmedi ({e}). Key ID, Issuer ID ve .p8 aynı anahtara ait mi? Erişim: Admin.')
    if any(b['attributes']['identifier'] == BUNDLE for b in v):
        print(f'Bundle ID var: {BUNDLE}')
    else:
        istek('POST', '/v1/bundleIds', {'data': {'type': 'bundleIds', 'attributes': {'identifier': BUNDLE, 'name': AD, 'platform': 'IOS'}}})
        print(f'Bundle ID oluşturuldu: {BUNDLE}')
    app = uygulama()
    cikti('kayit', 'var' if app else 'yok')
    if not app:
        # Apple'ın API'si uygulama kaydı açmaz. Derleme ve imza yine de yapılır; imzalı IPA hazır bekler.
        print(f"::warning::App Store Connect'te {BUNDLE} için uygulama kaydı yok; derleme yine de hazırlanıyor (docs/TESTFLIGHT.md).")
        return
    print(f"Uygulama kaydı var: {app['attributes'].get('name')}")
    grup = ic_grup(app['id'])
    if not grup:
        grup = istek('POST', '/v1/betaGroups', {'data': {
            'type': 'betaGroups', 'attributes': {'name': GRUP, 'isInternalGroup': True, 'hasAccessToAllBuilds': True},
            'relationships': {'app': {'data': {'type': 'apps', 'id': app['id']}}}}})['data']
        print(f'İç test grubu oluşturuldu: {GRUP}')
    try:
        davet(grup['id'])
    except ApiHatasi as e:  # derlemeyi davet yüzünden durdurma; 'bekle' adımı yeniden dener
        print(f'::warning::Test eden eklenemedi ({e})')


def sertifikalar():
    v = istek('GET', '/v1/certificates', params={'limit': 200})['data']
    return {c['id']: c['attributes'] for c in v}


def sertifika_temizle(dosya):
    if not os.path.exists(dosya):
        return
    with open(dosya, encoding='utf-8') as f:
        once = set(f.read().split())
    for no, a in sertifikalar().items():
        ad = f"{a.get('name', '')} {a.get('displayName', '')}"
        if no not in once and a.get('certificateType') in ('DEVELOPMENT', 'IOS_DEVELOPMENT') and 'Created via API' in ad:
            istek('DELETE', f'/v1/certificates/{no}')
            print('Bu derlemenin geçici geliştirme sertifikası iptal edildi.')


def bekle(numara, sinir=40 * 60):
    app = uygulama()
    son = time.time() + sinir
    while True:
        v = istek('GET', '/v1/builds', params={'filter[app]': app['id'], 'filter[version]': numara, 'limit': 5})['data']
        durum = v[0]['attributes'].get('processingState') if v else 'henüz görünmüyor'
        print(f'Build {numara}: {durum}', flush=True)
        if durum == 'VALID':
            break
        if durum in ('FAILED', 'INVALID'):
            dur(f'Apple build {numara} için {durum} dedi. Ayrıntı hesap sahibine e-postayla gelir.')
        if time.time() > son:
            dur(f"Apple build {numara} işlemesini bitirmedi. Yükleme tamam; App Store Connect > TestFlight'tan izleyin.")
        time.sleep(45)
    b = v[0]
    if b['attributes'].get('usesNonExemptEncryption') is None:
        istek('PATCH', f"/v1/builds/{b['id']}", {'data': {'type': 'builds', 'id': b['id'], 'attributes': {'usesNonExemptEncryption': False}}})
    grup = ic_grup(app['id'])
    davet(grup['id'])
    if not grup['attributes'].get('hasAccessToAllBuilds'):
        istek('POST', f"/v1/betaGroups/{grup['id']}/relationships/builds", {'data': [{'type': 'builds', 'id': b['id']}]})
    d = (istek('GET', f"/v1/builds/{b['id']}/buildBetaDetail").get('data') or {}).get('attributes') or {}
    print(f"Build {numara} iç test durumu: {d.get('internalBuildState')}")


def main():
    komut, *p = sys.argv[1:]
    if komut == 'hazirla':
        hazirla()
    elif komut == 'sertifika-once':
        with open(p[0], 'w', encoding='utf-8') as f:
            f.write('\n'.join(sertifikalar()))
    elif komut == 'sertifika-temizle':
        sertifika_temizle(p[0])
    elif komut == 'bekle':
        bekle(p[0])
    else:
        sys.exit(f'bilinmeyen komut: {komut}')


if __name__ == '__main__':
    try:
        main()
    except ApiHatasi as e:
        dur(f'App Store Connect: {e}')
