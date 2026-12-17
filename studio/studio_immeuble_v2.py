"""Atelier images de L'Immeuble (usine, PC) : Qwen-Image-2512 (creation) et Qwen-Image-Edit-2511 (retouche locale),
Lightning 8 etapes, via les API ComfyUI locales (8188 = creation, 8189 = retouche).
Usage (PC) : python studio_immeuble.py lot.json
lot = [{"nom": "...", "prompt": "...", "w": 1344, "h": 1008, "n": 4, "seed": 1}]                      -> creation
      [{"nom": "...", "image": "nom.png" (dans ComfyUI/input), "prompt": "...", "n": 2, "seed": 1}]   -> retouche
Sortie : D:/usine/studio/sortie/immeuble/<nom>_<k>_00001_.png ; journal des consignes et graines dans immeuble/archive.jsonl"""
import json, sys, time, random, urllib.request, urllib.error, os, datetime

NEG = "text, letters, words, watermark, signature, logo, blurry, lowres, deformed, distorted perspective, people, person, face, hands, red cross"
ARCHIVE = "D:/usine/studio/sortie/immeuble/archive.jsonl"


def wf_creation(item, seed, prefixe):
    w, h = item.get("w", 1344), item.get("h", 1008)
    return {
        "1": {"class_type": "UNETLoader", "inputs": {"unet_name": "qwen_image_2512_fp8_e4m3fn.safetensors", "weight_dtype": "default"}},
        "2": {"class_type": "CLIPLoader", "inputs": {"clip_name": "qwen_2.5_vl_7b_fp8_scaled.safetensors", "type": "qwen_image", "device": "default"}},
        "3": {"class_type": "VAELoader", "inputs": {"vae_name": "qwen_image_vae.safetensors"}},
        "4": {"class_type": "LoraLoaderModelOnly", "inputs": {"model": ["1", 0], "lora_name": "Qwen-Image-2512-Lightning-8steps-V1.0-bf16.safetensors", "strength_model": 1.0}},
        "5": {"class_type": "ModelSamplingAuraFlow", "inputs": {"model": ["4", 0], "shift": 3.1}},
        "6": {"class_type": "CLIPTextEncode", "inputs": {"text": item["prompt"], "clip": ["2", 0]}},
        "7": {"class_type": "CLIPTextEncode", "inputs": {"text": item.get("neg", NEG), "clip": ["2", 0]}},
        "8": {"class_type": "EmptySD3LatentImage", "inputs": {"width": w, "height": h, "batch_size": 1}},
        "9": {"class_type": "KSampler", "inputs": {"model": ["5", 0], "positive": ["6", 0], "negative": ["7", 0], "latent_image": ["8", 0],
              "seed": seed, "steps": 8, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0}},
        "10": {"class_type": "VAEDecode", "inputs": {"samples": ["9", 0], "vae": ["3", 0]}},
        "11": {"class_type": "SaveImage", "inputs": {"images": ["10", 0], "filename_prefix": prefixe}},
    }


def wf_retouche(item, seed, prefixe):
    return {
        "1": {"class_type": "UNETLoader", "inputs": {"unet_name": "qwen_image_edit_2511_fp8mixed.safetensors", "weight_dtype": "default"}},
        "2": {"class_type": "CLIPLoader", "inputs": {"clip_name": "qwen_2.5_vl_7b_fp8_scaled.safetensors", "type": "qwen_image", "device": "default"}},
        "3": {"class_type": "VAELoader", "inputs": {"vae_name": "qwen_image_vae.safetensors"}},
        "4": {"class_type": "LoraLoaderModelOnly", "inputs": {"model": ["1", 0], "lora_name": "Qwen-Image-Edit-2511-Lightning-8steps-V1.0-bf16.safetensors", "strength_model": 1.0}},
        "5": {"class_type": "ModelSamplingAuraFlow", "inputs": {"model": ["4", 0], "shift": 3.0}},
        "6": {"class_type": "CFGNorm", "inputs": {"model": ["5", 0], "strength": 1.0}},
        "7": {"class_type": "LoadImage", "inputs": {"image": item["image"]}},
        "8": {"class_type": "ImageScale", "inputs": {"image": ["7", 0], "upscale_method": "lanczos", "width": item.get("w", 1216), "height": item.get("h", 1088), "crop": "disabled"}},
        "9": {"class_type": "VAEEncode", "inputs": {"pixels": ["8", 0], "vae": ["3", 0]}},
        "10": {"class_type": "TextEncodeQwenImageEditPlus", "inputs": {"clip": ["2", 0], "prompt": item["prompt"], "vae": ["3", 0], "image1": ["8", 0]}},
        "11": {"class_type": "TextEncodeQwenImageEditPlus", "inputs": {"clip": ["2", 0], "prompt": "", "vae": ["3", 0], "image1": ["8", 0]}},
        "12": {"class_type": "KSampler", "inputs": {"model": ["6", 0], "positive": ["10", 0], "negative": ["11", 0], "latent_image": ["9", 0],
               "seed": seed, "steps": 8, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0}},
        "13": {"class_type": "VAEDecode", "inputs": {"samples": ["12", 0], "vae": ["3", 0]}},
        "14": {"class_type": "SaveImage", "inputs": {"images": ["13", 0], "filename_prefix": prefixe}},
    }


def appel(api, chemin, data=None):
    req = urllib.request.Request(api + chemin, json.dumps(data).encode() if data is not None else None, {"Content-Type": "application/json"})
    try:
        return json.loads(urllib.request.urlopen(req).read())
    except urllib.error.HTTPError as e:
        print("REFUS", e.code, e.read().decode()[:1500], flush=True); raise


def main():
    lot = json.load(open(sys.argv[1], encoding="utf-8"))
    os.makedirs(os.path.dirname(ARCHIVE), exist_ok=True)
    attente = []
    with open(ARCHIVE, "a", encoding="utf-8") as arch:
        for item in lot:
            retouche = "image" in item
            api = item.get("api", "http://127.0.0.1:8188")   # 8188 = 5070 Ti, 8189 = 4070 Ti Super
            for k in range(item.get("n", 1)):
                seed = item.get("seed", random.randint(1, 2**31)) + k
                pre = f"immeuble/{item['nom']}_{k}"
                r = appel(api, "/prompt", {"prompt": (wf_retouche if retouche else wf_creation)(item, seed, pre)})
                attente.append((api, r["prompt_id"]))
                arch.write(json.dumps({"date": datetime.datetime.now().isoformat(timespec="seconds"), "sortie": pre, "seed": seed,
                                       "modele": "qwen-image-edit-2511" if retouche else "qwen-image-2512", **item}, ensure_ascii=False) + "\n")
    t0 = time.time()
    while attente and time.time() - t0 < 7200:
        reste = []
        for api, i in attente:
            h = appel(api, f"/history/{i}")
            if i in h:
                st = h[i].get("status", {})
                if st.get("status_str") == "error": print("ERREUR", json.dumps(st.get("messages", []))[:800], flush=True)
            else:
                reste.append((api, i))
        attente = reste
        time.sleep(3)
    print(f"FINI en {int(time.time() - t0)} s", flush=True)


if __name__ == "__main__":
    main()
