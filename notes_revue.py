#!/usr/bin/env python3
"""L'Immeuble : notes pour la revue Apple (version 1.0 et achat intégré). Contact repris d'une autre app de l'usine. Ne soumet rien."""
import os, sys
sys.path.insert(0, os.path.expanduser('~/usine'))
import asc_lib as a
NOTES = """How to test L'Immeuble (fully offline, no account, no ads, no data collection):
1. On the home screen tap "New winter" (Nouvel hiver), pick a mode and start. Language can be changed in Settings (French / English).
2. Each day has three phases. Day: pick an action (dismantle, go out to town, craft, cook, comfort). "Go out to town" opens the frozen-town map: choose a neighbour, a place, then search further or come back.
3. Evening: tap a room's flame to light its stove, tap a neighbour then a room to move them (max 3 per room). Then "Spend the night".
4. Night: answer the incidents (e.g. a dying stove), then read the night report.
In-app purchase "The whole winter" (immeuble.hiver.complet, non-consumable): days 1 to 10 are free. After the report of night 10 the unlock screen appears (screenshot attached to the IAP). It unlocks days 11 to 30, all difficulties and every ending; the game in progress is kept. "Restore purchase" is on that screen and in Settings.
A rating request may appear through Apple's system prompt only."""
IAP_NOTE = "Non-consumable. Days 1-10 are free; after the report of night 10 the game shows this unlock screen. Buying unlocks days 11-30, all difficulty modes and every ending. Restore purchase is available on the same screen and in Settings. Offline, no account."
vid = a.get('apps/6848352383/appStoreVersions')['data'][0]['id']
# contact : celui d'une app déjà en vente (Le Phare)
modele = None
for ap in a.get('apps?limit=50')['data']:
    if ap['id'] == '6848352383': continue
    for v in a.get(f"apps/{ap['id']}/appStoreVersions")['data']:
        d = a.get(f"appStoreVersions/{v['id']}/appStoreReviewDetail").get('data')
        if d and d['attributes'].get('contactEmail'): modele = d['attributes']; break
    if modele: break
att = {k: modele[k] for k in ('contactFirstName', 'contactLastName', 'contactPhone', 'contactEmail')}
att.update({'demoAccountRequired': False, 'notes': NOTES})
ex = a.get(f'appStoreVersions/{vid}/appStoreReviewDetail').get('data')
if ex: r = a.req('PATCH', f"appStoreReviewDetails/{ex['id']}", {'data': {'type': 'appStoreReviewDetails', 'id': ex['id'], 'attributes': att}})
else: r = a.req('POST', 'appStoreReviewDetails', {'data': {'type': 'appStoreReviewDetails', 'attributes': att,
        'relationships': {'appStoreVersion': {'data': {'type': 'appStoreVersions', 'id': vid}}}}})
print('notes version', r.get('erreur', 'ok'), r.get('msg', '')[:200])
r = a.req('PATCH', 'https://api.appstoreconnect.apple.com/v2/inAppPurchases/6848352697', {'data': {'type': 'inAppPurchases', 'id': '6848352697', 'attributes': {'reviewNote': IAP_NOTE}}})
print('note achat', r.get('erreur', 'ok'), r.get('msg', '')[:200])
i = a.get('v2/inAppPurchases/6848352697')['data']['attributes']; print('achat etat', i['state'])
b = a.get(f'appStoreVersions/{vid}/build').get('data'); print('build rattache', b and b['attributes']['version'])
