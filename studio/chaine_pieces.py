"""Chaine de production des 4 etats + soirs des 11 pieces (la salle de musique, pilote, est deja faite).
Chaque etape part de l'image retenue a l'etape precedente ; parmi les variantes, on retient celle dont le cadre
(piliers, plafond, plancher) colle le mieux a l'image de depart ET qui a bien change a l'interieur.
Journal : ~/usine/immeuble/studio/chaine.log ; images retenues : retenues/imm_<piece>_e<k>.png / _n<k>.png"""
import json, os, subprocess, glob, shutil, time
import cv2, numpy as np

D = os.path.expanduser("~/usine/immeuble/studio")
os.chdir(D)
PIECES = ["salon", "loge", "atelier", "cabinet", "cuisine", "horlogerie", "studio", "classe", "grandappart", "couture", "mansarde"]
LOG = open("chaine.log", "a")
def log(*a):
    print(time.strftime("%H:%M:%S"), *a, file=LOG, flush=True)

GARDE = (" Keep exactly the same room, same camera, same framing, same brick frame, same walls and wall colour, same window, same black wood stove "
         "and copper flue pipe, same soft white winter daylight, no light on. Photorealistic miniature diorama.")
P_E3 = ("The floorboards have been pried up and taken away: the floor is now bare rough wooden joists and subfloor beams with dark gaps between them, "
        "a few bent nails, splinters and sawdust, a thin layer of dust. The stove still stands on its slate hearth." + GARDE)
P_E4 = ("Same room, now abandoned to the cold: the window sashes and glass have been taken out, leaving the empty rectangular window opening exactly "
        "where the window was, same size and position, the wind blows snow in through it; patches of plaster and wallpaper have fallen off the walls "
        "showing bare brick and laths; a drift of snow lies on the bare floor joists under the window; frost on the walls and on the cold stove; "
        "cold steel-blue and white daylight. Keep exactly the same room geometry, same camera, same framing, same brick frame, same stove and copper "
        "flue pipe. Realistic, restrained, photorealistic miniature diorama.")
P_NUIT = ("It is now a deep winter night: the sky outside the window is deep petrol blue with falling snow, the room is plunged into deep cool "
          "petrol-blue darkness, only faint moonlight and the glow of snow, the wood stove is cold, dark and unlit, no fire, no lamp. "
          "Keep exactly the same room, same camera, same framing, same objects and their positions, same brick frame. Photorealistic miniature diorama.")

def anneau(im):
    H, W = im.shape[:2]
    g = cv2.GaussianBlur(cv2.cvtColor(im, cv2.COLOR_BGR2GRAY), (5, 5), 0)
    e = cv2.Canny(g, 40, 120).astype(np.float32)
    m = np.zeros_like(e); m[:int(H * .09)] = 1; m[int(H * .9):] = 1; m[:, :int(W * .09)] = 1; m[:, int(W * .91):] = 1
    return cv2.GaussianBlur(e * m, (0, 0), 3)

def score(ref, cand):
    a, b = cv2.imread(ref), cv2.imread(cand)
    if b.shape != a.shape: b = cv2.resize(b, (a.shape[1], a.shape[0]))
    (dx, dy), r = cv2.phaseCorrelate(anneau(a), anneau(b))
    H, W = a.shape[:2]
    inter = np.abs(a[int(H*.2):int(H*.85), int(W*.15):int(W*.85)].astype(int) - b[int(H*.2):int(H*.85), int(W*.15):int(W*.85)].astype(int)).mean()
    return r - 0.01 * (abs(dx) + abs(dy)), inter

def lancer(nom_lot, lot, images):
    json.dump(lot, open(nom_lot, "w"), ensure_ascii=False, indent=1)
    log("lot", nom_lot, len(lot), "travaux")
    subprocess.run(["./pc_lot.sh", nom_lot] + images, capture_output=True)

def retenir(ref, prefixe, sortie, n):
    cands = sorted(glob.glob(f"sortie/{prefixe}_[0-9]_0000*_.png"), key=os.path.getmtime)[-n:]
    if not cands: log("AUCUNE sortie pour", prefixe); return False
    notes = [(score(ref, c), c) for c in cands]
    # il faut que l'interieur ait change (sinon la retouche n'a rien fait) ; parmi celles-la, le meilleur cadre
    bons = [x for x in notes if x[0][1] > 6] or notes
    (s, inter), c = max(bons, key=lambda x: x[0][0])
    shutil.copy(c, sortie)
    log("retenu", sortie, os.path.basename(c), "cadre %.2f interieur %.1f" % (s, inter))
    return True

def etape(code, prompt, source_k, n=2, api_alterne=False):
    lot, imgs = [], []
    for i, p in enumerate(PIECES):
        src = f"retenues/imm_{p}_{source_k}.png"
        if not os.path.exists(src): log("manque", src); continue
        if len(glob.glob(f"sortie/{p}_{code}_[0-9]_0000*_.png")) >= n: continue   # deja produit
        lot.append({"nom": f"{p}_{code}", "image": os.path.basename(src), "n": n, "seed": 90000 + i * 37 + sum(map(ord, code)),
                    "prompt": prompt, "api": "http://127.0.0.1:8188"})
        imgs.append(src)
    if lot: lancer(f"lot_ch_{code}.json", lot, imgs)
    for p in PIECES:
        retenir(f"retenues/imm_{p}_{source_k}.png", f"{p}_{code}", f"retenues/imm_{p}_{code}.png", n)

if __name__ == "__main__":
    log("=== debut chaine")
    # e1 : version lampes eteintes quand elle existe
    for p in ["salon", "atelier", "studio", "grandappart"]:
        if not os.path.exists(f"retenues/.{p}_e1off"):
            retenir(f"retenues/imm_{p}_e1.png", f"{p}_e1off", f"retenues/imm_{p}_e1.png", 2); open(f"retenues/.{p}_e1off", "w").close()
    # e2 : deja produit par lot_e2_tous.json
    for p in PIECES:
        retenir(f"retenues/imm_{p}_e1.png", f"{p}_e2", f"retenues/imm_{p}_e2.png", 2)
    etape("e3", P_E3, "e2", api_alterne=True)
    etape("e4", P_E4, "e3", api_alterne=True)
    for k in range(1, 5):
        etape(f"n{k}", P_NUIT, f"e{k}", n=1, api_alterne=True)
    log("=== fin chaine")
