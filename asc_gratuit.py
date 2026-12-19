#!/usr/bin/env python3
"""L'Immeuble passe gratuit (décision de Mohamed, 19/12) : textes FR/EN sans achat, notes de vérification, prix gratuit,
tous les pays, captures sans l'écran d'achat, page produit personnalisée, build rattaché s'il est prêt. Rien n'est soumis.
L'achat intégré reste préparé dans App Store Connect mais n'est pas rattaché à cette version.
Usage : asc_gratuit.py [build]"""
import sys, os, glob, hashlib, urllib.request
sys.path.insert(0, '/Users/mohamed/usine')
from asc_lib import req, get

AID = '6848352383'
BUILD = sys.argv[1] if len(sys.argv) > 1 else '2026121902'
CAP = '/Users/mohamed/usine/immeuble/cap_as'
log = []
def note(e, r): log.append((e, r.get('erreur') or 'ok', (r.get('msg') or '')[:250]))

PROMO = {'fr-FR': "Douze voisins, trente jours de gel. Démontez, sortez en ville, cuisinez, chauffez : tout se fait au doigt. Entièrement gratuit, hors ligne, sans pub.",
         'en-US': "Twelve neighbours, thirty frozen days. Dismantle, scavenge, cook, keep the stoves lit: all by hand. Completely free, offline, no ads."}
FIN = {'fr-FR': ("PRIX CLAIR\nTéléchargement gratuit. Les 10 premiers jours sont offerts. Un seul achat débloque l'hiver entier, pour toujours. Pas d'abonnement.",
                 "ENTIÈREMENT GRATUIT\nLes trente jours, les trois hivers, le défi du jour et toutes les fins : tout est inclus. Pas d'achat, pas d'abonnement, pas de pub."),
       'en-US': ("CLEAR PRICE\nFree download. The first 10 days are free. One single purchase unlocks the whole winter, forever. No subscription.",
                 "COMPLETELY FREE\nAll thirty days, the three winters, the daily challenge and every ending: everything is included. No purchase, no subscription, no ads.")}
NOTES = """How to test L'Immeuble (fully offline, no account, no ads, no data collection, no in-app purchase: the whole game is free):
1. On the home screen tap "New winter" (Nouvel hiver), pick a mode and start. Language can be changed in Settings (French / English).
2. Each day has three phases. Day: pick an action (dismantle, go out to town, craft, cook, comfort). "Go out to town" opens the frozen-town map: choose a neighbour, a place, then search further or come back.
3. Evening: tap a room's flame to light its stove, tap a neighbour then a room to move them (max 3 per room). Then "Spend the night".
4. Night: answer the incidents (e.g. a dying stove), then read the night report.
All 30 days, the three difficulties and every ending are available for free.
A rating request may appear through Apple's system prompt only."""

# Textes de la version
vid = [v for v in get(f'apps/{AID}/appStoreVersions?limit=3')['data'] if v['attributes']['appStoreState'] in ('PREPARE_FOR_SUBMISSION', 'DEVELOPER_REJECTED', 'REJECTED', 'METADATA_REJECTED')][0]['id']
locs = {l['attributes']['locale']: l for l in get(f'appStoreVersions/{vid}/appStoreVersionLocalizations')['data']}
for loc, l in locs.items():
    d = l['attributes']['description']
    ancien, nouveau = FIN[loc]
    if ancien in d: d = d.replace(ancien, nouveau)
    elif nouveau not in d: log.append(('description ' + loc, 'paragraphe prix introuvable', '')); continue
    note('textes ' + loc, req('PATCH', f"appStoreVersionLocalizations/{l['id']}", {'data': {'type': 'appStoreVersionLocalizations', 'id': l['id'],
        'attributes': {'description': d, 'promotionalText': PROMO[loc]}}}))
# Notes de vérification
rd = get(f'appStoreVersions/{vid}/appStoreReviewDetail').get('data')
note('notes verification', req('PATCH', f"appStoreReviewDetails/{rd['id']}", {'data': {'type': 'appStoreReviewDetails', 'id': rd['id'], 'attributes': {'notes': NOTES}}}))
# Prix gratuit
pp = get(f'apps/{AID}/appPricePoints?filter[territory]=FRA&limit=200')['data']
gratuit = [p for p in pp if float(p['attributes']['customerPrice']) == 0][0]
note('prix gratuit', req('POST', 'appPriceSchedules', {'data': {'type': 'appPriceSchedules', 'relationships': {
    'app': {'data': {'type': 'apps', 'id': AID}}, 'baseTerritory': {'data': {'type': 'territories', 'id': 'FRA'}},
    'manualPrices': {'data': [{'type': 'appPrices', 'id': '${p0}'}]}}},
    'included': [{'type': 'appPrices', 'id': '${p0}', 'attributes': {'startDate': None},
                  'relationships': {'appPricePoint': {'data': {'type': 'appPricePoints', 'id': gratuit['id']}}}}]}))
# Tous les pays
ters = []; u = 'territories?limit=200'
while u:
    d = get(u); ters += [t['id'] for t in d['data']]; u = d.get('links', {}).get('next')
inc = [{'type': 'territoryAvailabilities', 'id': f'${{{t}}}', 'attributes': {'available': True},
        'relationships': {'territory': {'data': {'type': 'territories', 'id': t}}}} for t in ters]
note(f'disponibilite {len(ters)} pays', req('POST', 'https://api.appstoreconnect.apple.com/v2/appAvailabilities', {'data': {'type': 'appAvailabilities',
    'attributes': {'availableInNewTerritories': True}, 'relationships': {'app': {'data': {'type': 'apps', 'id': AID}},
    'territoryAvailabilities': {'data': [{'type': 'territoryAvailabilities', 'id': x['id']} for x in inc]}}}, 'included': inc}))
# Build
b = (get(f"builds?filter[app]={AID}&filter[version]={BUILD}&fields[builds]=version,processingState").get('data') or [None])[0]
if b and b['attributes']['processingState'] == 'VALID':
    note('build ' + BUILD, req('PATCH', f'appStoreVersions/{vid}/relationships/build', {'data': {'type': 'builds', 'id': b['id']}}))
else:
    log.append(('build ' + BUILD, 'pas encore pret', ''))

def envoyer(sid, f):
    data = open(f, 'rb').read()
    sc = req('POST', 'appScreenshots', {'data': {'type': 'appScreenshots', 'attributes': {'fileName': os.path.basename(f), 'fileSize': len(data)},
        'relationships': {'appScreenshotSet': {'data': {'type': 'appScreenshotSets', 'id': sid}}}}})
    if 'erreur' in sc: return 'erreur'
    for op in sc['data']['attributes']['uploadOperations']:
        urllib.request.urlopen(urllib.request.Request(op['url'], data=data[op['offset']:op['offset'] + op['length']], method=op['method'],
            headers={h['name']: h['value'] for h in op['requestHeaders']})).read()
    return req('PATCH', f"appScreenshots/{sc['data']['id']}", {'data': {'type': 'appScreenshots', 'id': sc['data']['id'],
        'attributes': {'uploaded': True, 'sourceFileChecksum': hashlib.md5(data).hexdigest()}}}).get('erreur', 'ok')
def poser(rel_type, rel_id, lang, ordre=None):
    sets = get(f'{rel_type}/{rel_id}/appScreenshotSets')['data']
    for sous, typ in (('ASiPhone', 'APP_IPHONE_67'), ('ASiPad', 'APP_IPAD_PRO_3GEN_129')):
        fs = [f for f in sorted(glob.glob(f'{CAP}/{lang}/{sous}/*.png')) if '99_achat' not in f]   # jamais l'écran d'achat
        if ordre: fs = sorted(fs, key=lambda f: ordre.index(os.path.basename(f)[:-4]) if os.path.basename(f)[:-4] in ordre else 99)
        s = [x for x in sets if x['attributes']['screenshotDisplayType'] == typ]
        if s:
            sid = s[0]['id']
            for old in get(f'appScreenshotSets/{sid}/appScreenshots')['data']: req('DELETE', f"appScreenshots/{old['id']}")
        else:
            rel = 'appStoreVersionLocalization' if rel_type == 'appStoreVersionLocalizations' else 'appCustomProductPageLocalization'
            sid = req('POST', 'appScreenshotSets', {'data': {'type': 'appScreenshotSets', 'attributes': {'screenshotDisplayType': typ},
                'relationships': {rel: {'data': {'type': rel_type, 'id': rel_id}}}}})['data']['id']
        res = [envoyer(sid, f) for f in fs]
        log.append((f'captures {rel_type[:12]} {lang} {sous}', f"{res.count('ok')}/{len(res)}", ''))
for loc, l in locs.items():
    poser('appStoreVersionLocalizations', l['id'], loc[:2])
# Page produit personnalisée : la survie au quotidien (sortir en ville, la nuit), pour les campagnes
CPP = {'fr-FR': "Survivre à l'hiver avec vos douze voisins : sortez en ville, cuisinez, tenez les poêles allumés la nuit. Entièrement gratuit, hors ligne.",
       'en-US': "Survive the winter with your twelve neighbours: scavenge the town, cook, keep the stoves lit through the night. Completely free, offline."}
if not get(f'apps/{AID}/appCustomProductPages').get('data'):
    inc = [{'type': 'appCustomProductPageVersions', 'id': '${v}', 'relationships': {'appCustomProductPageLocalizations': {'data': [
        {'type': 'appCustomProductPageLocalizations', 'id': '${l0}'}, {'type': 'appCustomProductPageLocalizations', 'id': '${l1}'}]}}},
        {'type': 'appCustomProductPageLocalizations', 'id': '${l0}', 'attributes': {'locale': 'fr-FR', 'promotionalText': CPP['fr-FR']}},
        {'type': 'appCustomProductPageLocalizations', 'id': '${l1}', 'attributes': {'locale': 'en-US', 'promotionalText': CPP['en-US']}}]
    r = req('POST', 'appCustomProductPages', {'data': {'type': 'appCustomProductPages', 'attributes': {'name': 'Survie - ville gelée et nuits'},
        'relationships': {'app': {'data': {'type': 'apps', 'id': AID}}, 'appCustomProductPageVersions': {'data': [{'type': 'appCustomProductPageVersions', 'id': '${v}'}]}}}, 'included': inc})
    note('page personnalisee', r)
p = get(f'apps/{AID}/appCustomProductPages')['data'][0]
ver = get(f"appCustomProductPages/{p['id']}/appCustomProductPageVersions")['data'][0]['id']
for l in get(f'appCustomProductPageVersions/{ver}/appCustomProductPageLocalizations')['data']:
    poser('appCustomProductPageLocalizations', l['id'], l['attributes']['locale'][:2], ordre=['04_ville', '05_nuit', '02_soir', '01_journee', '03_voisin', '06_accueil'])
log.append(('url page', p['attributes'].get('url'), ''))
for x in log: print(' | '.join(str(y) for y in x if y != ''))
