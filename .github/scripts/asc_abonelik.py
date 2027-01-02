#!/usr/bin/env python3
"""App Store Connect'te üyelik aboneliklerini app/magaza/abonelik/ içindekilerle kurar.

Tekrar çalıştırılabilir: olanı bulur, eksiği tamamlar. Fiyatı olan aboneliğin fiyatına dokunmaz (fiyat değişikliği
abonelere bildirim gerektirir, elle yapılır). Sürüm sayfasının numarasını pubspec'e eşitler. İncelemeye GÖNDERMEZ.
"""
import hashlib
import json
import os
import re
import sys
import time

import requests

import testflight as tf
from asc_doldur import DUZENLENIR, KOK, Doldur

KLASOR = os.path.join(KOK, 'app/magaza/abonelik')


class Abonelik:
    def __init__(self):
        self.d = Doldur()
        with open(os.path.join(KLASOR, 'abonelik.json'), encoding='utf-8') as f:
            self.a = json.load(f)
        self.bolge = self.a['ana_bolge']

    def olustur(self, tur, nitelik, iliski):
        return self.d.istek('POST', f'/v1/{tur}', {'data': {'type': tur, 'attributes': nitelik, 'relationships': {
            k: {'data': [{'type': t, 'id': i} for i in v] if isinstance(v, list) else {'type': t, 'id': v}} for k, (t, v) in iliski.items()}}})['data']

    def dil(self, yol, tur, nitelik, iliski):
        var = next((k for k in self.d.hepsi(yol) if k['attributes']['locale'] == 'tr'), None)
        if not var:
            self.olustur(tur, {'locale': 'tr', **nitelik}, iliski)
        elif any(var['attributes'].get(k) != v for k, v in nitelik.items()):
            self.d.istek('PATCH', f"/v1/{tur}/{var['id']}", {'data': {'type': tur, 'id': var['id'], 'attributes': nitelik}})

    def calistir(self):
        uyg = self.d.hepsi('/v1/apps', {'filter[bundleId]': 'net.balkay.matematik'})[0]['id']
        self.surum(uyg)
        gruplar = self.d.hepsi(f'/v1/apps/{uyg}/subscriptionGroups')
        grup = next((g for g in gruplar if g['attributes']['referenceName'] == self.a['grup']), None) or \
            self.olustur('subscriptionGroups', {'referenceName': self.a['grup']}, {'app': ('apps', uyg)})
        self.dil(f"/v1/subscriptionGroups/{grup['id']}/subscriptionGroupLocalizations", 'subscriptionGroupLocalizations',
                 {'name': self.a['grup_gorunen']}, {'subscriptionGroup': ('subscriptionGroups', grup['id'])})
        bolgeler = [t['id'] for t in self.d.hepsi('/v1/territories')]
        var = {s['attributes']['productId']: s for s in self.d.hepsi(f"/v1/subscriptionGroups/{grup['id']}/subscriptions")}
        for u in self.a['urunler']:
            s = var.get(u['kimlik']) or self.olustur('subscriptions', {
                'name': u['referans'], 'productId': u['kimlik'], 'subscriptionPeriod': u['sure'], 'groupLevel': u['duzey'],
                'familySharable': False, 'reviewNote': self.a['inceleme_notu']}, {'group': ('subscriptionGroups', grup['id'])})
            self.dil(f"/v1/subscriptions/{s['id']}/subscriptionLocalizations", 'subscriptionLocalizations',
                     {'name': u['ad'], 'description': u['aciklama']}, {'subscription': ('subscriptions', s['id'])})
            self.ulkeler(s['id'], bolgeler)
            self.fiyat(s['id'], u)
            self.gorsel(s['id'])
            n = self.d.istek('GET', f"/v1/subscriptions/{s['id']}")['data']['attributes']
            print(f"{u['kimlik']}: {n['state']}", flush=True)

    def surum(self, uyg):
        with open(os.path.join(KOK, 'app/pubspec.yaml'), encoding='utf-8') as f:
            no = re.search(r'^version:\s*([\d.]+)', f.read(), re.M).group(1)
        for v in self.d.hepsi(f'/v1/apps/{uyg}/appStoreVersions', {'filter[platform]': 'IOS'}):
            n = v['attributes']
            if (n.get('appVersionState') or n.get('appStoreState')) in DUZENLENIR and n['versionString'] != no and int(no.split('.')[0]) >= 1:
                self.d.istek('PATCH', f"/v1/appStoreVersions/{v['id']}", {'data': {'type': 'appStoreVersions', 'id': v['id'], 'attributes': {'versionString': no}}})
                print(f"Sürüm sayfası: {n['versionString']} → {no}")

    def ulkeler(self, s, bolgeler):
        try:
            if self.d.istek('GET', f'/v1/subscriptions/{s}/subscriptionAvailability').get('data'):
                return
        except tf.ApiHatasi as e:
            if e.kod != 404:
                raise
        self.olustur('subscriptionAvailabilities', {'availableInNewTerritories': True},
                     {'subscription': ('subscriptions', s), 'availableTerritories': ('territories', bolgeler)})

    def fiyat(self, s, u):
        if self.d.hepsi(f'/v1/subscriptions/{s}/prices'):
            print(f"{u['kimlik']}: fiyatı var, dokunulmadı")
            return
        noktalar = self.d.hepsi(f'/v1/subscriptions/{s}/pricePoints', {'filter[territory]': self.bolge})
        nokta = next((p for p in noktalar if float(p['attributes']['customerPrice']) == float(u['fiyat'])), None)
        if not nokta:
            yakin = sorted((abs(float(p['attributes']['customerPrice']) - float(u['fiyat'])), p['attributes']['customerPrice']) for p in noktalar)[:5]
            raise SystemExit(f"{u['kimlik']}: {u['fiyat']} fiyatı yok, en yakınları {[f for _, f in yakin]}")
        esit = self.d.hepsi(f"/v1/subscriptionPricePoints/{nokta['id']}/equalizations", {'include': 'territory'})
        hepsi = [(nokta['id'], self.bolge)] + [(p['id'], p['relationships']['territory']['data']['id']) for p in esit]
        hepsi = list({b: (p, b) for p, b in reversed(hepsi)}.values())
        self.d.istek('PATCH', f'/v1/subscriptions/{s}', {
            'data': {'type': 'subscriptions', 'id': s, 'relationships': {'prices': {'data': [{'type': 'subscriptionPrices', 'id': '${f%d}' % i} for i in range(len(hepsi))]}}},
            'included': [{'type': 'subscriptionPrices', 'id': '${f%d}' % i, 'attributes': {'startDate': None}, 'relationships': {
                'subscription': {'data': {'type': 'subscriptions', 'id': s}},
                'territory': {'data': {'type': 'territories', 'id': b}},
                'subscriptionPricePoint': {'data': {'type': 'subscriptionPricePoints', 'id': p}}}} for i, (p, b) in enumerate(hepsi)]})
        print(f"{u['kimlik']}: {u['fiyat']} {self.bolge}, {len(hepsi)} ülke")

    def gorsel(self, s):
        yol = os.path.join(KLASOR, 'inceleme.png')
        if not os.path.exists(yol):
            return
        try:
            if self.d.istek('GET', f'/v1/subscriptions/{s}/appStoreReviewScreenshot').get('data'):
                return
        except tf.ApiHatasi as e:
            if e.kod != 404:
                raise
        with open(yol, 'rb') as f:
            b = f.read()
        tur = 'subscriptionAppStoreReviewScreenshots'
        g = self.olustur(tur, {'fileName': 'inceleme.png', 'fileSize': len(b)}, {'subscription': ('subscriptions', s)})
        for i in g['attributes']['uploadOperations']:
            requests.request(i['method'], i['url'], data=b[i['offset']:i['offset'] + i['length']], timeout=180,
                             headers={h['name']: h['value'] for h in i.get('requestHeaders') or []}).raise_for_status()
        self.d.istek('PATCH', f"/v1/{tur}/{g['id']}", {'data': {'type': tur, 'id': g['id'], 'attributes': {'uploaded': True, 'sourceFileChecksum': hashlib.md5(b).hexdigest()}}})
        for _ in range(24):
            d = (self.d.istek('GET', f"/v1/{tur}/{g['id']}")['data']['attributes'].get('assetDeliveryState') or {})
            if d.get('state') in ('COMPLETE', 'FAILED'):
                break
            time.sleep(5)
        print(f"  inceleme görseli: {d.get('state')} {d.get('errors') or ''}")


if __name__ == '__main__':
    sys.exit(Abonelik().calistir())
