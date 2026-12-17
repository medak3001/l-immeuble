"""Detourage des voisins (rembg isnet) : figurines sur fond transparent, recadrees au plus pres.
Entrees : sortie/immeuble/v_<id>_<pose>_0_*.png (poses) et outils/immeuble/in_imm_v_<id>.png (pose debout)."""
import glob, os, re
from rembg import remove, new_session
from PIL import Image
src = r'D:\usine\studio\sortie\immeuble'; dst = os.path.join(src, 'detoure'); os.makedirs(dst, exist_ok=True)
s = new_session('isnet-general-use')
travaux = []
for f in sorted(glob.glob(src + r'\v_*_*_0_0000*_.png')):
    m = re.match(r'v_([a-z]+)_([a-z0-9]+)_0_', os.path.basename(f))
    if m: travaux.append((f, f'v_{m.group(1)}_{m.group(2).replace("froid2", "froid")}.png'))
for f in glob.glob(src + r'\res_*_0_0000*_.png'):
    travaux.append((f, os.path.basename(f).split('_0_')[0] + '.png'))
for f in glob.glob(r'D:\usine\outils\immeuble\in_imm_v_*.png'):
    travaux.append((f, os.path.basename(f).replace('in_imm_v_', 'v_').replace('.png', '_debout.png')))
for f, nom in sorted(travaux, key=lambda x: ('froid2' in x[0], x[0])):
    o = os.path.join(dst, nom)
    if os.path.exists(o) and os.path.getmtime(o) > os.path.getmtime(f) and 'froid2' not in f and '_froid.png' != nom[-10:]: continue
    im = remove(Image.open(f).convert('RGB'), session=s, alpha_matting=True)
    bb = im.getbbox()
    if bb: im = im.crop(bb)
    im.save(o); print('ok', nom, im.size, flush=True)
print('FINI_DETOURE', flush=True)
