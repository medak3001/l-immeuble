# 16/12 : achat integre non consommable de L'Immeuble (app ASC 6848352383), prix conseille CDC 2,99 EUR
import asc_lib as a, sys
APP = '6848352383'; PID = 'immeuble.hiver.complet'
V2 = 'https://api.appstoreconnect.apple.com/v2/'
ex = a.get(f'apps/{APP}/inAppPurchasesV2?filter[productId]={PID}')
if ex.get('data'):
    iap = ex['data'][0]['id']; print('existe', iap)
else:
    r = a.req('POST', V2 + 'inAppPurchases', {'data': {'type': 'inAppPurchases', 'attributes': {'name': 'Hiver complet', 'productId': PID, 'inAppPurchaseType': 'NON_CONSUMABLE', 'familySharable': True},
        'relationships': {'app': {'data': {'type': 'apps', 'id': APP}}}}})
    if 'erreur' in r: print(r); sys.exit(1)
    iap = r['data']['id']; print('cree', iap)
for loc, nom, desc in [('fr-FR', "Tout l'hiver", "Les 30 jours, les 3 modes et les fins. Un seul achat, hors ligne."),
                       ('en-US', 'The whole winter', 'All 30 days, the 3 modes and the endings. One purchase, offline.')]:
    r = a.req('POST', 'inAppPurchaseLocalizations', {'data': {'type': 'inAppPurchaseLocalizations', 'attributes': {'locale': loc, 'name': nom, 'description': desc},
        'relationships': {'inAppPurchaseV2': {'data': {'type': 'inAppPurchases', 'id': iap}}}}})
    print(loc, 'ok' if 'data' in r else str(r)[:200])
# prix : point de prix France a 2,99
pts = a.get(f'{V2}inAppPurchases/{iap}/pricePoints?filter[territory]=FRA&limit=200')
pp = [p for p in pts.get('data', []) if p['attributes']['customerPrice'] in ('2.99', '2,99')]
if not pp: print('point de prix introuvable'); sys.exit(1)
r = a.req('POST', 'inAppPurchasePriceSchedules', {'data': {'type': 'inAppPurchasePriceSchedules',
    'relationships': {'inAppPurchase': {'data': {'type': 'inAppPurchases', 'id': iap}},
                      'baseTerritory': {'data': {'type': 'territories', 'id': 'FRA'}},
                      'manualPrices': {'data': [{'type': 'inAppPurchasePrices', 'id': '${p0}'}]}}},
    'included': [{'type': 'inAppPurchasePrices', 'id': '${p0}', 'attributes': {'startDate': None},
                  'relationships': {'inAppPurchasePricePoint': {'data': {'type': 'inAppPurchasePricePoints', 'id': pp[0]['id']}}}}]})
print('prix', 'ok' if 'data' in r else str(r)[:300])
terr = [t['id'] for t in a.get('territories?limit=200')['data']]
r = a.req('POST', 'inAppPurchaseAvailabilities', {'data': {'type': 'inAppPurchaseAvailabilities', 'attributes': {'availableInNewTerritories': True},
    'relationships': {'inAppPurchase': {'data': {'type': 'inAppPurchases', 'id': iap}}, 'availableTerritories': {'data': [{'type': 'territories', 'id': t} for t in terr]}}}})
print('dispo', 'ok' if 'data' in r else str(r)[:300])
