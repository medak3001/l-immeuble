"""Construit les imagesets de L'Immeuble a partir des images retenues (choix verifies a l'oeil, notes dans CHOIX).
usage : python3 importer_assets.py   (ecrit dans app/Sources/Assets.xcassets/{Pieces,Coque,Voisins,Illus})"""
import os, json, glob, sys, shutil
import cv2, numpy as np
from PIL import Image

S = os.path.expanduser("~/usine/immeuble/studio")
A = os.path.expanduser("~/usine/immeuble/app/Sources/Assets.xcassets")
PIECES = {"salon": "salon", "loge": "loge", "atelier": "atelier", "cabinet": "cabinet", "cuisine": "cuisine", "musique": "musique",
          "horlogerie": "horlogerie", "studio": "studio", "classe": "classe", "grandappart": "grandAppart", "couture": "couture", "mansarde": "mansarde"}
GENS = ["odile", "gaston", "marius", "ines", "bako", "lila", "fournier", "sofia", "karim", "victor", "petrov", "pablo"]
POSES = ["debout", "content", "froid", "triste", "valise", "faim", "dort"]
CHOIX = json.load(open(os.path.join(S, "choix.json")))   # nom d'asset -> fichier source (relatif a studio/)

def imageset(dossier, nom, img, jpg=True, q=88):
    d = os.path.join(A, dossier, nom + ".imageset"); os.makedirs(d, exist_ok=True)
    for f in glob.glob(os.path.join(d, "*.*")):
        if not f.endswith("Contents.json"): os.remove(f)
    fichier = nom + (".jpg" if jpg else ".png")
    if jpg: img.convert("RGB").save(os.path.join(d, fichier), quality=q, optimize=False)
    else: img.save(os.path.join(d, fichier))
    json.dump({"images": [{"filename": fichier, "idiom": "universal"}], "info": {"author": "xcode", "version": 1}}, open(os.path.join(d, "Contents.json"), "w"))

def dossier(nom):
    os.makedirs(os.path.join(A, nom), exist_ok=True)
    json.dump({"info": {"author": "xcode", "version": 1}}, open(os.path.join(A, nom, "Contents.json"), "w"))

# --- pieces : interieur de la boite, 640x605, jour et soir, 4 etats
X0, X1, Y0, Y1 = 0.1075, 0.8925, 0.075, 0.905
dossier("Pieces")
manque = []
for g, asset in PIECES.items():
    for k in range(4):
        for m, pre in (("j", "e"), ("n", "n")):
            f = os.path.join(S, "retenues", f"imm_{g}_{pre}{k + 1}.png")
            if not os.path.exists(f): manque.append(f); continue
            im = Image.open(f).convert("RGB"); W, H = im.size
            im = im.crop((int(X0 * W), int(Y0 * H), int(X1 * W), int(Y1 * H))).resize((640, 605), Image.LANCZOS)
            imageset("Pieces", f"p_{asset}_{k}_{m}", im)
# --- coque : 3 moments, 1152x1472 -> largeur 1440 (iPad 13 pouces)
dossier("Coque")
for nom in ["coque_jour", "coque_soir", "coque_tempete"]:
    f = os.path.join(S, CHOIX[nom])
    im = Image.open(f).convert("RGB"); im = im.resize((1440, int(1440 * im.height / im.width)), Image.LANCZOS)
    imageset("Coque", nom, im, q=90)
# --- voisins detoures : hauteur 520 px, PNG transparent
dossier("Voisins")
for g in GENS:
    for p in POSES:
        f = os.path.join(S, "detoure", f"v_{g}_{p}.png")
        if not os.path.exists(f):
            f = os.path.join(S, "detoure", f"v_{g}_debout.png"); manque.append(f"v_{g}_{p}")
        im = Image.open(f).convert("RGBA"); im = im.resize((int(im.width * 520 / im.height), 520), Image.LANCZOS)
        imageset("Voisins", f"v_{g}_{p}", im, jpg=False)
# --- illustrations, objets, icones
dossier("Illus")
for nom, f in CHOIX.items():
    if nom.startswith("coque"): continue
    im = Image.open(os.path.join(S, f))
    png = nom.startswith("res_")
    if png:
        im = Image.open(os.path.join(S, f)).convert("RGBA")
        im.thumbnail((256, 256))
    else:
        largeur = 1200 if nom.startswith(("accueil", "fin_", "ville")) else 1000
        im = im.convert("RGB"); im = im.resize((largeur, int(largeur * im.height / im.width)), Image.LANCZOS)
    imageset("Illus", nom, im, jpg=not png)
print("manque :", len(manque)); [print(" ", m) for m in manque[:40]]
