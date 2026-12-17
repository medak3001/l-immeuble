"""17/12 : images du garde-manger (choix vus a l'oeil : fourneau 0 — le 1 a une lampe allumee en pleine coupure de courant ; garde-manger 1)."""
import os, json, glob
from PIL import Image
S = os.path.expanduser("~/usine/immeuble/studio"); A = os.path.expanduser("~/usine/immeuble/app/Sources/Assets.xcassets/Illus")
def imageset(nom, img, jpg):
    d = os.path.join(A, nom + ".imageset"); os.makedirs(d, exist_ok=True)
    for f in glob.glob(os.path.join(d, "*.*")):
        if not f.endswith("Contents.json"): os.remove(f)
    fichier = nom + (".jpg" if jpg else ".png")
    if jpg: img.convert("RGB").save(os.path.join(d, fichier), quality=88)
    else: img.save(os.path.join(d, fichier))
    json.dump({"images": [{"filename": fichier, "idiom": "universal"}], "info": {"author": "xcode", "version": 1}}, open(os.path.join(d, "Contents.json"), "w"))
for nom, src in (("lieu_fourneau", "lieu_fourneau_0_00001_.png"), ("lieu_table", "lieu_table_0_00001_.png"), ("lieu_gardemanger", "lieu_gardemanger_1_00001_.png")):
    im = Image.open(os.path.join(S, "sortie", src)); im.thumbnail((1000, 1000), Image.LANCZOS); imageset(nom, im, True)
for n in ("bocal", "bocalplein", "patate", "carotte", "oignon", "louche", "bol"):
    im = Image.open(os.path.join(S, "detoure", f"res_{n}.png")).convert("RGBA"); im.thumbnail((512, 512), Image.LANCZOS); imageset("res_" + n, im, False)
print("images du garde-manger importees")
