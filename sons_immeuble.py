"""Sons de L'Immeuble (ElevenLabs, abonnement de Mohamed, usage commercial). Pas de musique de fond, pas de voix (partie 10)."""
import os, json, urllib.request
cle = [l.split("=",1)[1].strip().strip('"') for l in open(os.path.expanduser("~/usine/cles/elevenlabs.env")) if l.startswith("ELEVEN_API_KEY=")][0]
dest = os.path.expanduser("~/usine/immeuble/app/Sources/Sons"); os.makedirs(dest, exist_ok=True)
BOUCLE = True
SONS = {
 "amb_vent": ("Cold winter wind howling softly around an old building, gusts through gaps, seamless loop, no music", 20, BOUCLE),
 "amb_feu": ("Small cast-iron wood stove crackling fire, gentle pops, cosy, seamless loop, no music", 15, BOUCLE),
 "amb_craquements": ("Old wooden building creaking in the cold, occasional floorboard creaks and distant footsteps upstairs, quiet, seamless loop", 20, BOUCLE),
 "amb_tempete": ("Violent blizzard wind roaring against windows and a roof, snow hitting glass, seamless loop", 20, BOUCLE),
 "amb_soupe": ("Quiet evening: spoons clinking in soup bowls, a ladle in a pot, soft murmurs without words, fire crackle", 10, BOUCLE),
 "sfx_demonte_meubles": ("Old wooden furniture being taken apart: screws creak, wood panels pulled off, pieces stacked, about two seconds", 2.2, False),
 "sfx_demonte_parquet": ("Old oak floorboards pried up with a crowbar: nails squeak out, wood cracks, boards dropped", 2.2, False),
 "sfx_demonte_volets": ("Wooden shutters and a door torn off their hinges, creak and crack, then cold wind rushing in", 2.4, False),
 "sfx_bois_reserve": ("Firewood logs dropped onto a wooden pile, hollow knocks", 0.9, False),
 "sfx_allumette": ("A match struck, then a small wood stove fire catching with a whoosh and first crackles", 1.6, False),
 "sfx_eteindre": ("A cast-iron stove door closed and a small fire smothered, soft hiss", 1.0, False),
 "sfx_tap": ("Very soft wooden click, subtle user interface tap", 0.5, False),
 "sfx_portail": ("Heavy wrought-iron gate creaking open in the snow, then footsteps leaving in snow", 2.5, False),
 "sfx_coups_portail": ("Three heavy knocks on a wooden and iron gate at night, then silence", 2.5, False),
 "sfx_pas_neige": ("Footsteps crunching away in deep snow, a door closing behind", 2.0, False),
 "sfx_atelier": ("Hammer, saw and metal being worked on a workbench briefly, crafting", 1.8, False),
 "sfx_coeur": ("Warm gentle soft chime, comforting, tender", 1.0, False),
 "sfx_valise": ("An old leather suitcase being picked up, latches clicking shut, a door closing softly", 2.0, False),
 "sfx_matin": ("Early winter morning: distant church bell muffled by snow, a crow, cold silence", 3.0, False),
 "sfx_trouvaille": ("A small wooden drawer pulled open and objects picked up, soft rummaging, pleasant find", 1.0, False),
 "sfx_tresor": ("A bright warm sparkling chime, a lucky precious find, short and rewarding, no melody", 1.4, False),
 "sfx_danger": ("Tense low heartbeat, two slow beats, suspense, with a faint cold wind", 2.0, False),
 "sfx_perdu": ("Someone slips and falls in deep snow, a bag of tins and wood spills and scatters, muffled thud", 2.0, False),
 "sfx_incident": ("A sudden sharp creak and a thud in a sleeping house at night, startling, then silence", 1.5, False),
 "sfx_vitre": ("A window pane cracking and breaking in a quiet room at night, glass tinkling on a wooden floor, wind rushing in", 2.0, False),
 "sfx_etoile": ("A single bright magical bell chime with shimmer, reward star", 1.2, False),
 "amb_horloge": ("An old wall clock ticking slowly in a silent sleeping house at night, faint wind outside, seamless loop", 10, BOUCLE),
 "sfx_clou": ("A single hammer blow driving a nail into a wooden plank, sharp and dry", 0.5, False),
 "sfx_latte": ("A wooden floorboard pried up and snapping off with a crack, nails squeaking out", 1.0, False),
 "sfx_vis": ("A screwdriver turning an old screw in wood, short squeaky twist", 0.6, False),
 "sfx_pelle": ("A heap of snow pushed off a roof and falling with a soft thump", 1.0, False),
 "vlc_lila_1": ("A single solo cello playing a slow tender melancholic melody in a small room, warm, intimate, no other instruments", 12, False),
 "vlc_lila_2": ("Solo cello, slow sad and hopeful lullaby, gentle bowing, intimate room, no other instruments", 12, False),
}
for nom, (prompt, d, boucle) in SONS.items():
    out = os.path.join(dest, nom + ".mp3")
    if os.path.exists(out): continue
    body = {"text": prompt, "duration_seconds": d, "prompt_influence": 0.55, "model_id": "eleven_text_to_sound_v2"}
    if boucle: body["loop"] = True
    rq = urllib.request.Request("https://api.elevenlabs.io/v1/sound-generation", data=json.dumps(body).encode(), headers={"xi-api-key": cle, "Content-Type": "application/json"})
    try:
        open(out, "wb").write(urllib.request.urlopen(rq, timeout=180).read()); print("ok", nom, flush=True)
    except Exception as e:
        print("ERREUR", nom, e, flush=True)
