"""Collecte des taux -> data/rates.json
ATTENTION : les parseurs HTML dépendent de la structure des sites sources.
Vérifiez/ajustez après le premier run (voir logs GitHub Actions)."""
import json, re, os, datetime, sys, requests

H = {"User-Agent": "Mozilla/5.0 (DZFxBot)"}
OUT = "data/rates.json"

def official_reference():
    """Taux de référence multi-devises vs DZD (API publique, FALLBACK, pas Banque d'Algérie)."""
    r = requests.get("https://open.er-api.com/v6/latest/DZD", headers=H, timeout=20).json()
    return {c: {"buy": round(1 / v, 2), "sell": round(1 / v, 2), "source": "open.er-api (référence)"}
            for c, v in r["rates"].items() if v}

def bank_of_algeria():
    """Cours officiels Banque d'Algérie. URL/sélecteur A VALIDER."""
    html = requests.get("https://www.bank-of-algeria.dz/html/marche_change.php", headers=H, timeout=20).text
    out = {}
    for code, val in re.findall(r"\b(USD|EUR|GBP|CHF|CAD|JPY|CNY|SAR|AED|TND)\b[^0-9]{0,80}([0-9]{2,3}[.,][0-9]{2,4})", html):
        v = float(val.replace(",", "."))
        out[code] = {"buy": v, "sell": v, "source": "Banque d'Algérie"}
    return out

def parallel_market():
    """Marché parallèle. Source : forexalgerie.com (parseur A CALIBRER)."""
    html = requests.get("https://www.forexalgerie.com/", headers=H, timeout=20).text
    text = re.sub(r"<[^>]+>", " ", html)
    out = {}
    for code in ["EUR", "USD", "GBP", "CAD", "CHF", "TRY", "AED", "SAR"]:
        m = re.search(code + r"\D{0,40}(\d{2,3}(?:[.,]\d+)?)\D{1,20}(\d{2,3}(?:[.,]\d+)?)", text)
        if m:
            b, s = (float(x.replace(",", ".")) for x in m.groups())
            if 50 < b < 600 and 50 < s < 600:
                out[code] = {"buy": b, "sell": s, "source": "forexalgerie.com"}
    return out

def safe(f):
    try:
        return f()
    except Exception as e:
        print(f"[WARN] {f.__name__}: {e}", file=sys.stderr)
        return {}

official = {**safe(official_reference), **safe(bank_of_algeria)}  # BA prioritaire
parallel = safe(parallel_market)
if not official and not parallel:
    sys.exit("Aucune donnée collectée - fichier non écrasé")

os.makedirs("data", exist_ok=True)
json.dump({"updated": datetime.datetime.utcnow().strftime("%Y-%m-%d %H:%M UTC"),
           "official": official, "parallel": parallel},
          open(OUT, "w"), ensure_ascii=False, indent=1)
print("OK", len(official), "officiels,", len(parallel), "parallèles")
