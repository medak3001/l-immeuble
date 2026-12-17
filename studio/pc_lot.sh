#!/bin/zsh
# Lance un lot d'images de L'Immeuble sur le PC (ComfyUI) et rapatrie les sorties dans ~/usine/immeuble/studio/sortie
# usage : pc_lot.sh lot.json [images d'entree pour la retouche...]
set -e
cd ~/usine/immeuble/studio
LOT=$1; shift
PC=MEDAK@192.168.1.106
PY='C:\Users\MEDAK\AppData\Local\Programs\Python\Python312\python.exe'
scp -q studio_immeuble_v2.py $PC:D:/usine/outils/immeuble/studio_immeuble.py
scp -q $LOT $PC:D:/usine/outils/immeuble/
for f in "$@"; do
  scp -q $f $PC:D:/usine/outils/immeuble/in_$(basename $f)
  ssh $PC "Copy-Item -Force D:\\usine\\outils\\immeuble\\in_$(basename $f) 'C:\\Users\\MEDAK\\ComfyUI-Installs\\ComfyUI (1)\\ComfyUI\\input\\$(basename $f)'" 2>/dev/null
done
ssh $PC "cd D:\\usine\\outils\\immeuble; & '$PY' studio_immeuble.py $(basename $LOT)" 2>/dev/null | tail -3
NOMS=$(python3 -c "import json,sys;print(' '.join(i['nom'] for i in json.load(open('$LOT'))))")
for n in ${=NOMS}; do scp -q "$PC:D:/usine/studio/sortie/immeuble/${n}_*.png" sortie/ 2>/dev/null || true; done
for n in ${=NOMS}; do ls sortie | grep "^${n}_" ; done
