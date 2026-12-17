"""Retire de la file ComfyUI (8188) les travaux en attente dont la sortie commence par le prefixe donne. usage : retirer_file.py perso_"""
import json, sys, urllib.request
API = "http://127.0.0.1:8188"
q = json.loads(urllib.request.urlopen(API + "/queue").read())
ids = []
for it in q["queue_pending"]:
    pid, prompt = it[1], it[2]
    for n in prompt.values():
        if n.get("class_type") == "SaveImage" and n["inputs"]["filename_prefix"].startswith("immeuble/" + sys.argv[1]):
            ids.append(pid)
if ids:
    urllib.request.urlopen(urllib.request.Request(API + "/queue", json.dumps({"delete": ids}).encode(), {"Content-Type": "application/json"}))
print("retires", len(ids))
