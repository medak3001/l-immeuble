#!/usr/bin/env python3
"""L'Immeuble : prépare cap_store (ordre vitrine), envoie captures + rattache le build via asc_captures.py,
puis pose la capture de revue de l'achat intégré (écran d'achat réel, iPhone). Ne soumet rien."""
import os, shutil, subprocess, sys, glob
sys.path.insert(0, os.path.expanduser('~/usine'))
H = os.path.expanduser('~/usine/immeuble')
SRC, DST = f'{H}/cap_as', f'{H}/cap_store'
ORDRE = ['06_accueil', '01_journee', '02_soir', '04_ville', '05_nuit', '03_voisin']
shutil.rmtree(DST, ignore_errors=True)
for lg in ('fr', 'en'):
    for t in ('ASiPhone', 'ASiPad'):
        os.makedirs(f'{DST}/{lg}/{t}')
        for k, n in enumerate(ORDRE):
            shutil.copy(f'{SRC}/{lg}/{t}/{n}.png', f'{DST}/{lg}/{t}/{k+1:02d}_{n[3:]}.png')
print(subprocess.run(['python3', os.path.expanduser('~/usine/asc_captures.py'), 'com.akrimi.immeuble', DST, sys.argv[1] if len(sys.argv) > 1 else '2026121801'],
                     capture_output=True, text=True, cwd=os.path.expanduser('~/usine')).stdout)
# capture de revue de l'achat
import asc_lib as a, hashlib, urllib.request
IAP = '6848352697'; f = f'{SRC}/en/ASiPhone/99_achat.png'
old = a.get(f'v2/inAppPurchases/{IAP}/appStoreReviewScreenshot').get('data')
if old: a.req('DELETE', f"inAppPurchaseAppStoreReviewScreenshots/{old['id']}")
data = open(f, 'rb').read()
sc = a.req('POST', 'inAppPurchaseAppStoreReviewScreenshots', {'data': {'type': 'inAppPurchaseAppStoreReviewScreenshots', 'attributes': {'fileName': 'achat.png', 'fileSize': len(data)},
    'relationships': {'inAppPurchaseV2': {'data': {'type': 'inAppPurchases', 'id': IAP}}}}})
if 'erreur' in sc: print('IAP capture', sc); sys.exit(1)
for op in sc['data']['attributes']['uploadOperations']:
    urllib.request.urlopen(urllib.request.Request(op['url'], data=data[op['offset']:op['offset'] + op['length']], method=op['method'],
        headers={h['name']: h['value'] for h in op['requestHeaders']})).read()
r = a.req('PATCH', f"inAppPurchaseAppStoreReviewScreenshots/{sc['data']['id']}", {'data': {'type': 'inAppPurchaseAppStoreReviewScreenshots', 'id': sc['data']['id'],
    'attributes': {'uploaded': True, 'sourceFileChecksum': hashlib.md5(data).hexdigest()}}})
print('IAP capture', r.get('erreur', 'ok'))
