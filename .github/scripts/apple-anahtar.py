#!/usr/bin/env python3
"""Apple secret'larını denetler, .p8 dosyasını geçici klasöre yazar, sonraki adımların ortamını kurar.

İki biçim: tek APPLE_DEVELOPER secret'ı (satır satır APPLE_TEAM_ID=, ASC_ISSUER_ID=, ASC_KEY_ID=, ASC_KEY_P8=)
ya da bu adlarla dört ayrı secret. Değerler günlüğe yazılmaz.
"""
import os
import re
import sys
import textwrap

ADLAR = ['APPLE_TEAM_ID', 'ASC_ISSUER_ID', 'ASC_KEY_ID', 'ASC_KEY_P8']
d = {a: os.environ.get('S_' + a, '').strip() for a in ADLAR}
simdiki = None
for satir in os.environ.get('APPLE_DEVELOPER', '').replace('\r', '').split('\n'):
    m = re.match(r'\s*(' + '|'.join(ADLAR) + r')\s*[=:]\s*(.*)$', satir)
    if m:
        simdiki = m.group(1)
        d[simdiki] = m.group(2).strip()
    elif simdiki == 'ASC_KEY_P8':
        d[simdiki] += '\n' + satir.strip()
eksik = [a for a in ADLAR if not d[a]]
if eksik:
    for a in eksik:
        print(f"::error::GitHub secret eksik: {a} (docs/TESTFLIGHT.md)")
    sys.exit(1)
for a in ADLAR[:3]:
    d[a] = d[a].strip('"\' ')
    if not re.fullmatch(r'[A-Za-z0-9-]+', d[a]):
        sys.exit(f'::error::{a} beklenmeyen karakter içeriyor')
govde = re.sub(r'[^A-Za-z0-9+/=]', '', re.sub(r'-----(BEGIN|END) PRIVATE KEY-----', '', d['ASC_KEY_P8']))
klasor = os.path.join(os.environ['RUNNER_TEMP'], 'asc')
os.makedirs(klasor, mode=0o700, exist_ok=True)
yol = os.path.join(klasor, f"AuthKey_{d['ASC_KEY_ID']}.p8")
with open(os.open(yol, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), 'w') as f:
    f.write('-----BEGIN PRIVATE KEY-----\n' + '\n'.join(textwrap.wrap(govde, 64)) + '\n-----END PRIVATE KEY-----\n')
with open(os.environ['GITHUB_ENV'], 'a') as f:
    for a in ADLAR[:3]:
        print(f'::add-mask::{d[a]}')
        f.write(f'{a}={d[a]}\n')
    f.write(f'ASC_KEY_PATH={yol}\n')
print('Apple anahtarları hazır.')
