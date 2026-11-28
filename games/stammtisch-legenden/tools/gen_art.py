#!/usr/bin/env python3
"""Erzeugt die gemalte Grafik für Stammtisch-Legenden.

Bilder kommen vom freien Dienst pollinations.ai (Modell "sana"), werden freigestellt
(rembg), zugeschnitten und als WebP nach assets/ geschrieben. Rohbilder liegen im
Cache-Ordner und werden nicht erneut geladen.

  python3 tools/gen_art.py --cache /pfad/zum/cache [--only heroes,monsters,bgs,cards] [--ids jan,wirt]
"""
import argparse
import hashlib
import io
import json
import sys
import time
import urllib.parse
import urllib.request
from pathlib import Path

from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets"

# Einheitlicher Stil: flach und von Hand gezeichnet statt glatt gerendert.
LOOK = (", 2D hand drawn cartoon video game art, thick uneven black ink outlines, flat cel shaded colors with simple hard shadows, "
        "limited muted color palette, simple chunky shapes, slightly crude charming indie game style, no gradients, no photorealism, "
        "no 3d render, no text")
CHAR_STYLE = ("full body cartoon character {facing}, {subject}, standing, single figure, chunky cartoon proportions with a big head, "
              "bright saturated colors, clearly lit, plain flat white background" + LOOK)
CREATURE_STYLE = "cartoon monster facing left, {subject}, the whole creature visible, single creature, plain flat white background" + LOOK
CARD_STYLE = "{subject}, large and centered, bright saturated colors, simple flat colored background" + LOOK
# Karten, deren erstes Bild das Motiv verfehlt hat: anderer Seed
CARD_RETRY = {k: 1 for k in "b_truck b_klebeband b_flinte b_blattschuss b_lasso b_falle f_plan f_hektik f_ducken f_doppel j_doppelt j_torkel n_kopfnuss n_flasche n_luft l_durchblick s_brute deckung".split()}
BG_STYLE = "side view stage background of {subject}, flat empty ground in the lower third, no characters, no creatures" + LOOK

# Helden: nur Aussehen, keine Namen. seed wählt die beste von mehreren Varianten.
HEROES = {
    "lukas": dict(seed=21, subject="a tall very broad muscular young man with a very short dark brown buzz cut, thick black rectangular glasses, a dark chin goatee with a thin moustache, tanned skin and a calm friendly smile, mountain guardsman in a red tabard with a white cross over steel plate armor, huge shoulders, holding a tall halberd"),
    "jan": dict(seed=41, subject="a tall pale young man standing, full body from head to shoes with both feet visible on the ground, raising a big wooden beer mug with foam, short blond hair, small blond chin beard, thin rectangular glasses, slight beer belly, teal outdoor jacket with zipper, grey trousers, cheerful tipsy grin, nothing else in the picture"),
    "felix": dict(seed=22, subject="a short small young man with short ginger red hair combed up in a quiff, a ginger goatee beard with moustache, freckles, round translucent amber glasses, bright friendly grin, nimble rogue in a green hooded cloak and leather vest, holding a dagger"),
    "jason": dict(seed=22, subject="a tall slim young korean man with short straight black hair in a neat bowl cut, thin round black metal glasses, clean shaven smart focused face, rune mage in a long dark indigo robe with glowing teal runes, holding a wooden staff with a glowing teal crystal"),
    "brian": dict(seed=21, subject="a tall broad young man with short curly dark brown hair, a short full dark beard, thin metal glasses and a wide friendly grin, frontier hunter with a leather hat pushed back on his head, red plaid shirt with suspenders, holding a blunderbuss gun"),
}
MONSTERS = {
    "tourist": dict(seed=11, subject="one drunk mercenary with a red nose and messy hair, wobbling on his feet, holding a bottle in one hand and a sword in the other"),
    "dart": dict(creature=True, subject="a small hunched green goblin with huge pointed ears, yellow eyes and a wicked grin, holding throwing knives"),
    "taube": dict(creature=True, subject="a big black crow bird with glowing red eyes, sharp beak, wings spread wide"),
    "ratte": dict(creature=True, flip=True, subject="a giant mangy grey sewer rat on four legs with red eyes, long teeth and a long naked tail"),
    "karaoke": dict(seed=13, creature=True, subject="a creepy pale blue ghost bard with hollow eyes and a huge open singing mouth, wearing a feathered hat, clutching a lute, wispy tail instead of legs"),
    "tuersteher": dict(seed=21, subject="a huge muscular grey green ogre bouncer with tusks holding a spiked wooden club"),
    "koch": dict(seed=22, subject="a furious fat tavern cook with a bloodstained apron and chef hat swinging a giant meat cleaver"),
    "wirt": "a massive horned demonic innkeeper with a huge black beard, leather apron, glowing red eyes, holding a giant beer keg over his shoulder",
    "kontrolleur": dict(seed=23, subject="a hooded highwayman bandit in a dark green cloak holding a curved sword, yellow eyes glowing in the shadow of the hood"),
    "scooter": dict(creature=True, subject="a floating ball of teal ghostly fire with a mischievous glowing face, will-o-wisp spirit, no body"),
    "musiker": dict(seed=12, creature=True, subject="a grumpy mushroom creature with a big purple spotted cap, an angry little face on its stem, tiny arms holding a wooden staff"),
    "waschbaer": dict(creature=True, subject="a snarling wolf on four legs with dark blue black fur and glowing blue eyes"),
    "baer": dict(creature=True, flip=True, subject="a huge brown cave bear rearing up on its hind legs and roaring, claws out"),
    "polizist": dict(seed=21, subject="a towering black knight in dark spiked plate armor with a red plume, glowing red visor, holding a sword and a shield"),
    "hexe": dict(seed=22, subject="an old green skinned swamp witch with a crooked pointed hat, tattered purple robe, gnarled staff with green glow"),
    "kater": dict(creature=True, subject="a giant ferocious orange tiger striped cat monster with a huge head, roaring with long fangs, glowing green eyes, thick orange fur, big paws with claws, standing on four legs"),
    "wecker": dict(seed=13, creature=True, subject="a walking brass alarm clock monster, its body is a big round clock face with angry eyes, two bells on top, small legs, arms holding a hammer"),
    "beamter": dict(seed=23, subject="a gaunt sinister tax collector in purple robes with small spectacles, holding a very long scroll and a quill, glowing eyes"),
    "pendler": dict(seed=23, subject="a hurried hooded messenger running with a leather satchel and a dagger, cloak flying"),
    "mailflut": dict(seed=13, creature=True, subject="a monster made of a swirling pile of paper letters and envelopes with angry glowing eyes and jagged paper teeth"),
    "gargoyle": dict(creature=True, flip=True, subject="a crouching grey stone gargoyle with bat wings, horns and glowing blue eyes"),
    "chef": dict(seed=21, subject="a cruel castle steward lord in dark crimson armor with a golden crown and black beard, pointing a sword forward"),
    "inquisitor": dict(seed=22, subject="a tall grand inquisitor in crimson hooded robes with golden armor plates, holding a burning staff"),
    "montag": dict(seed=21, subject="a towering dark lord of dawn, shadowy purple skin, black robes with glowing orange trim, a crown shaped like a rising sun, glowing orange eyes, holding a staff"),
}
BGS = {
    "bg0": "a torch lit stone tavern cellar with brick arches, wooden barrels and kegs, warm orange light, wooden plank floor",
    "bg1": "a dark misty night forest with tall pine trees, a big pale full moon, blue moonlight and fireflies, mossy forest ground",
    "bg2": "the courtyard of a gothic citadel at sunrise, dark towers and battlements against an orange and purple dawn sky, stone tile floor",
}
CARDS = {
    "hieb": "a steel sword slashing diagonally with a bright arc of motion",
    "deckung": "a round wooden shield with iron rim, a sword bouncing off it with sparks, no people",
    "l_praezision": "the spear tip of a halberd thrusting precisely at a glowing weak point",
    "l_fondue": "a bubbling pot of cheese fondue over a flame with bread on long forks, no people",
    "l_festung": "a stone fortress on a snowy mountain peak, unbreakable, no people",
    "l_alphorn": "a huge alpine horn blasting a visible shockwave of sound across a valley, no people",
    "l_schoggi": "a bar of dark chocolate partly unwrapped from golden foil with one bite missing, warm glow, no people",
    "l_kraftakt": "a muscular arm flexing with red glowing veins, raw power",
    "l_hosenlupf": "two wrestlers in a sawdust ring, one throwing the other over his hip",
    "l_uhrwerk": "intricate brass clockwork gears forming a protective shield, no people",
    "l_durchblick": "a pair of round glasses with shining lenses and a sparkle, no people",
    "l_neutral": "a red shield with a white cross standing untouched in the ground while arrows rain around it, no people",
    "l_lawine": "a gigantic avalanche of snow thundering down a mountain, no people",
    "l_stich": "a halberd thrust combined with a shield block, sparks flying",
    "l_raclette": "melted raclette cheese scraped onto a plate by a warm fire, no people",
    "l_schwinger": "a huge wrestler lifting an opponent high overhead about to slam him down",
    "l_bollwerk": "massive alpine stone ramparts doubling in a mirror like glow, no people",
    "j_pivo": "a foaming glass mug of golden beer raised in a toast, no people",
    "j_wissen": "an open ancient book with glowing letters floating out of it, no people",
    "j_torkel": "a dizzy drunk man swinging a wild punch, spiral eyes, stars around his head",
    "j_bierbauch": "a huge round beer belly in a tight shirt deflecting a sword like a shield, comic",
    "j_schnaps": "a small bottle of green herbal liquor glowing, corked, no people",
    "j_knedlik": "three round bread dumplings flying through the air like cannonballs with steam trails, no people",
    "j_vortrag": "a tipsy scholar lecturing with a raised finger while listeners fall asleep",
    "j_bauchklatscher": "a heavy man belly flopping onto an enemy from above",
    "j_doppelt": "two big fists punching forward side by side, comic impact stars",
    "j_philosophie": "a candle lit tavern table with books, beer mugs and a thinking skull",
    "j_runde": "a wooden tray full of foaming beer mugs, golden light, no people",
    "j_fass": "a wooden beer barrel being tapped, beer spraying out in golden jets, no people",
    "j_absacker": "a single small shot glass of amber liquor on a wooden bar counter at night, candle light, no people",
    "j_schnapsidee": "a glowing lightbulb shaped bottle exploding with a crazy idea, no people",
    "j_streit": "two scholars hitting each other with heavy books",
    "j_vollrausch": "a swirling golden vortex of beer foam and spinning tavern lanterns, dizzy double vision, no people",
    "f_tritt": "a fast flying kick with motion lines, small boot",
    "f_wut": "a small furious red haired bearded man with glasses, fists clenched, surrounded by flames of rage",
    "f_ducken": "a small red haired man ducking low while a huge axe swings over his head",
    "f_schienbein": "a boot kicking an armored shin three times, pain stars",
    "f_effizienz": "a tidy desk with perfectly ordered scrolls and a ticking pocket watch, no people",
    "f_weizen": "a tall glass of golden wheat beer with a thick white foam crown on a wooden table, no people",
    "f_puenktlich": "a golden pocket watch striking exactly twelve, glowing, no people",
    "f_buero": "a towering stack of stamped paper forms and scrolls with a big red wax seal and a rubber stamp, no people",
    "f_klein": "a tiny warrior landing a giant uppercut on a huge ogre",
    "f_wirbel": "a spinning whirlwind of daggers and green cloak",
    "f_plan": "a treasure map with a red dotted line, pins and a dagger stuck in it, no people",
    "f_ordnung": "perfectly aligned rows of labelled potion bottles on a shelf, glowing order, no people",
    "f_konter": "a dagger parrying a sword and striking back in one motion",
    "f_zettel": "a wooden card index box bursting with flying paper notes, no people",
    "f_hektik": "two hands frantically shuffling many playing cards flying through the air",
    "f_doppel": "two crossed daggers striking with sparks, x shape, no people",
    "s_bug": "a glowing teal scarab beetle crawling into a crack in armor, no people",
    "s_debug": "a mage inspecting a glowing rune through a magnifying glass, sparks",
    "s_firewall": "a wall of roaring fire forming a protective barrier, no people",
    "s_ctrlz": "an hourglass with sand flowing upward, time reversing, teal glow, no people",
    "s_kimchi": "a clay jar of red kimchi steaming with magical energy, no people",
    "s_brute": "a giant stone fist smashing through a wooden door, splinters, no people",
    "s_virus": "a cloud of green plague spores spreading between figures",
    "s_ddos": "a storm of thousands of glowing beetles engulfing a battlefield",
    "s_phishing": "a glowing fishing hook with a shiny lure dangling in the dark, no people",
    "s_overclock": "a mage crackling with dangerous teal lightning, overloaded",
    "s_overflow": "a nest overflowing with hundreds of hatching glowing beetles, no people",
    "s_botnet": "a web of glowing teal threads connecting many beetles into one mind, no people",
    "s_panzer": "a suit of armor made of shiny beetle shells, no people",
    "s_schluepfen": "glowing beetles bursting out of cracking eggs, no people",
    "s_blitz": "chain lightning arcing between three targets, teal, no people",
    "s_plage": "a sky darkened by a plague of locusts over a field, no people",
    "b_flinte": "an old blunderbuss gun firing with a big orange muzzle flash and smoke, no people",
    "b_spruch": "a bearded man winking and tipping his hat with a cheeky grin, hearts floating",
    "b_truck": "a heavy wooden battering ram on wheels smashing a castle gate, splinters flying, no people",
    "b_bbq": "a big roast of meat on a spit over a campfire, no people",
    "b_bart": "a comb and scissors grooming a magnificent thick beard",
    "b_dosenbier": "a drinking horn overflowing with mead, no people",
    "b_klebeband": "an arm wrapped in white bandages with a red cross, no face",
    "b_yeehaw": "a cowboy hat thrown in the air with a triumphant shout, fiery glow",
    "b_charme": "a bearded hunter holding a red rose with a smug irresistible smile",
    "b_doppellauf": "a double barreled gun firing both barrels at once, huge muzzle flash, no people",
    "b_stiernacken": "a bull necked brawler headbutting while bracing behind his shoulder",
    "b_freiheit": "an eagle soaring over a campfire at sunset, tattered banner flying, no people",
    "b_falle": "a rusty iron bear trap with sharp teeth lying open on the ground, no people",
    "b_lasso": "a spinning rope lasso loop in the air, cowboy rope, no people",
    "b_blattschuss": "a bullet hitting the red center of a round archery target, bullseye, no people",
    "b_feuerwerk": "fireworks exploding in the night sky over a battlefield, no people",
    "n_rundum": "a warrior spinning with a sword hitting enemies all around",
    "n_kopfnuss": "a bald brawler headbutting, big impact star and cracks",
    "n_deckel": "a round wooden barrel lid used as an improvised shield, no people",
    "n_flasche": "a clay jug flying through the air and shattering, shards and splash, no people",
    "n_espresso": "a small steaming cup of magical black potion, energizing sparks, no people",
    "n_hilfe": "a red healing potion bottle with a glowing heart inside, no people",
    "n_luft": "a tired knight taking a deep breath with swirling wind around him",
    "n_schrei": "a warrior roaring a battle cry, visible shockwave",
    "n_tat": "a desperate bloodied warrior making an all or nothing lunge",
    "n_cockschelle": "an angry rooster slapping a surprised goblin across the face with its wing, big comic impact star",
    "n_stinkefinger": "a cheeky grinning goblin sticking out its tongue and making a rude gesture with its hand",
    "n_arschtritt": "a big leather boot kicking a goblin in the butt, the goblin flying through the air",
    "n_nippel": "a hand pinching and twisting a screaming ogre by the ear, comic spiral motion lines and pain stars",
    "n_tiefschlag": "an armored knight doubled over in pain with crossed eyes and comic pain stars after a low blow",
    "l_schildstoss": "a round shield smashing into a goblin face, big comic impact star",
    "l_eidgenosse": "three raised hands swearing an oath on a mountain meadow under a red flag with a white cross",
    "l_stachel": "a coil of barbed wire with sharp spikes, no people",
    "l_urschrei": "a muscular bearded man roaring with a wide open mouth, veins popping",
    "l_hammer": "a giant sledgehammer smashing the ground, cracks and dust, no people",
    "l_barrikade": "a sturdy barricade made of wooden tables, barrels and shields, no people",
    "j_sliwo": "a bottle of plum brandy with purple plums beside it, no people",
    "j_kater": "a plate with fried eggs, pickles and a glass of water, hangover breakfast, no people",
    "j_kampftrinker": "a drunk brawler swinging two beer mugs as weapons",
    "j_trinkspruch": "many raised beer mugs clinking together in a toast, foam splashing, no faces",
    "j_pegel": "a wooden beer barrel with a brass gauge showing full, no people",
    "j_filmriss": "a torn strip of film with a black hole in the middle and dizzy spiral stars, no people",
    "f_nadel": "a single sharp sewing needle stabbing forward with a small spark, no people",
    "f_reflex": "a small agile cat jumping aside from a flying arrow",
    "f_endspurt": "running legs in boots sprinting with speed lines and dust clouds",
    "f_uhr": "an open golden pocket watch with a chain, no people",
    "f_akkord": "a hand stamping a row of papers very fast, motion lines, ink splashes",
    "f_finale": "a huge firework rocket exploding in a colorful starburst, no people",
    "s_larven": "three small green glowing larvae crawling, no people",
    "s_schadcode": "an ancient scroll with glowing green runes and a tiny beetle crawling out, no people",
    "s_kokon": "a glowing silk cocoon hanging from a branch, no people",
    "s_infektion": "a monster arm with a green glowing infected wound and spreading veins",
    "s_schwarmangriff": "a huge swarm of beetles forming a giant fist",
    "s_metamorph": "a beetle transforming into a glowing scarab with shining wings, no people",
    "b_markieren": "a red crosshair target painted on a goblin forehead",
    "b_bourbon": "a glass of amber whiskey with ice and a bottle beside it, no people",
    "b_kopfgeld": "a wanted poster with a goblin face nailed to a wooden wall next to a bag of gold coins",
    "b_nachladen": "hands reloading an old gun with bullets, close-up",
    "b_sperrfeuer": "a hail of bullets and orange muzzle flashes filling the air, no people",
    "b_zielfernrohr": "a brass rifle scope with a crosshair lens, no people",
}


def comic(img, strength=1.0):
    """Comic-Look: Flächen glätten, Farben auf wenige Stufen reduzieren, schwarze Tuschelinien darüber.
    strength < 1 (Kulissen): nur flächiger, ohne Linien."""
    import cv2
    import numpy as np
    bgr = cv2.cvtColor(np.array(img.convert("RGB")), cv2.COLOR_RGB2BGR)
    flat = bgr.copy()
    for _ in range(3 if strength >= 1 else 2):
        flat = cv2.bilateralFilter(flat, 9, 60, 9)
    if strength >= 1:
        flat = cv2.pyrMeanShiftFiltering(flat, 10, 24)
    hsv = cv2.cvtColor(flat, cv2.COLOR_BGR2HSV).astype(np.float32)
    hsv[..., 2] = 255.0 * np.power(hsv[..., 2] / 255.0, 0.72 if strength >= 1 else 0.8)  # dunkle Bilder aufhellen
    step = 255.0 / (7 if strength >= 1 else 14)
    hsv[..., 2] = np.clip((np.floor(hsv[..., 2] / step) + 0.5) * step, 0, 255)
    hsv[..., 1] = np.clip(hsv[..., 1] * 1.25, 0, 255)
    out = cv2.cvtColor(hsv.astype(np.uint8), cv2.COLOR_HSV2BGR)
    if strength >= 1:
        gray = cv2.cvtColor(cv2.medianBlur(bgr, 5), cv2.COLOR_BGR2GRAY)
        edges = cv2.adaptiveThreshold(gray, 255, cv2.ADAPTIVE_THRESH_MEAN_C, cv2.THRESH_BINARY, 9, 7)
        edges = cv2.medianBlur(cv2.erode(edges, np.ones((2, 2), np.uint8)), 3)
        out = cv2.bitwise_and(out, out, mask=edges)
    return Image.fromarray(cv2.cvtColor(out, cv2.COLOR_BGR2RGB))


def fetch(prompt, width, height, seed, cache, key):
    raw = cache / f"{key}_{seed}.jpg"
    if raw.exists() and raw.stat().st_size > 5000:
        return raw
    url = "https://image.pollinations.ai/prompt/" + urllib.parse.quote(prompt) + "?" + urllib.parse.urlencode(
        dict(width=width, height=height, seed=seed, nologo="true", model="sana"))
    for attempt in range(6):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": "game-art-pipeline"})
            with urllib.request.urlopen(req, timeout=120) as r:
                data = r.read()
            Image.open(io.BytesIO(data)).verify()
            raw.write_bytes(data)
            return raw
        except Exception as e:  # Dienst drosselt oder hakt: warten und erneut versuchen
            print(f"  {key}: Versuch {attempt + 1} fehlgeschlagen ({e})", flush=True)
            time.sleep(8 + attempt * 8)
    return None


def cut_out(raw, out, height, flip, session):
    from rembg import remove
    src = Image.open(raw).convert("RGB")
    # Logo-Ecke des Dienstes mit der Hintergrundfarbe daneben übermalen, damit sie nicht an der Figur hängen bleibt
    w0, h0 = src.size
    src.paste(src.getpixel((int(w0 * 0.55), int(h0 * 0.975))), (int(w0 * 0.6), int(h0 * 0.95), w0, h0))
    cut = remove(src, session=session)
    alpha = cut.getchannel("A").point(lambda v: 255 if v > 110 else 0).filter(ImageFilter.GaussianBlur(0.8))
    rgb = comic(cut)
    box = alpha.point(lambda v: 255 if v > 24 else 0).getbbox()
    if box:
        rgb, alpha = rgb.crop(box), alpha.crop(box)
    if flip:
        rgb, alpha = rgb.transpose(Image.FLIP_LEFT_RIGHT), alpha.transpose(Image.FLIP_LEFT_RIGHT)
    w = round(rgb.width * height / rgb.height)
    rgb, alpha = rgb.resize((w, height), Image.LANCZOS), alpha.resize((w, height), Image.LANCZOS)
    pad = 8  # Platz für die Tuschekontur
    canvas = Image.new("RGBA", (w + 2 * pad, height + 2 * pad), (0, 0, 0, 0))
    mask = Image.new("L", canvas.size, 0)
    mask.paste(alpha, (pad, pad))
    ink = mask.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(0.6))
    canvas.paste(Image.new("RGBA", canvas.size, (18, 10, 6, 255)), (0, 0), ink)
    canvas.alpha_composite(Image.merge("RGBA", (*rgb.split(), alpha)), (pad, pad))
    canvas.save(out, "WEBP", quality=90, method=6)


def crop_scene(raw, out, size, quality):
    img = Image.open(raw).convert("RGB")
    img = img.crop((0, 0, img.width, round(img.height * 0.92)))  # Rand mit Dienst-Logo weg; Quelle steht in CREDITS
    img = comic(img, 1.0 if size[0] < 800 else 0.5)
    tw, th = size
    k = max(tw / img.width, th / img.height)
    img = img.resize((round(img.width * k), round(img.height * k)), Image.LANCZOS)
    left, top = (img.width - tw) // 2, (img.height - th) // 2
    img.crop((left, top, left + tw, top + th)).save(out, "WEBP", quality=quality, method=6)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cache", required=True)
    ap.add_argument("--only", default="heroes,monsters,bgs,cards")
    ap.add_argument("--ids", default="")
    ap.add_argument("--seeds", default="", help="z. B. 1,2,3: Varianten nur in den Cache laden, nichts verarbeiten")
    args = ap.parse_args()
    cache = Path(args.cache)
    cache.mkdir(parents=True, exist_ok=True)
    ASSETS.mkdir(exist_ok=True)
    only = set(args.only.split(","))
    ids = set(filter(None, args.ids.split(",")))
    variants = [int(s) for s in args.seeds.split(",") if s]
    seed_of = lambda key: int(hashlib.md5(key.encode()).hexdigest()[:6], 16) % 100000
    session = None
    jobs = []
    if "heroes" in only:
        for k, v in HEROES.items():
            jobs.append(("char", "hero_" + k, CHAR_STYLE.format(subject=v["subject"], facing="facing right"), v["seed"], v.get("flip", False), 560))
    if "monsters" in only:
        for k, v in MONSTERS.items():
            v = v if isinstance(v, dict) else dict(subject=v)
            style = CREATURE_STYLE.format(subject=v["subject"]) if v.get("creature") else CHAR_STYLE.format(subject=v["subject"], facing="facing left, menacing")
            jobs.append(("char", "mon_" + k, style, v.get("seed", seed_of(k)), v.get("flip", False), 560))
    if "bgs" in only:
        for k, v in BGS.items():
            jobs.append(("bg", k, BG_STYLE.format(subject=v), seed_of(k), False, 0))
    if "cards" in only:
        for k, v in CARDS.items():
            v = v if isinstance(v, dict) else dict(subject=v)
            jobs.append(("card", "card_" + k, CARD_STYLE.format(subject=v["subject"]), v.get("seed", seed_of(k) + CARD_RETRY.get(k, 0)), False, 0))
    done = 0
    for kind, key, prompt, seed, flip, height in jobs:
        short = key.split("_", 1)[-1]
        if ids and short not in ids and key not in ids:
            continue
        size = (768, 1024) if kind == "char" else (1344, 768) if kind == "bg" else (768, 576)
        for s in variants or [seed]:
            raw = fetch(prompt, size[0], size[1], s, cache, key)
            if not raw:
                print("FEHLT", key, flush=True)
                continue
            if variants:
                continue
            out = ASSETS / f"{key}.webp"
            if kind == "char":
                if session is None:
                    from rembg import new_session
                    session = new_session("u2net")
                cut_out(raw, out, height, flip, session)
            elif kind == "bg":
                crop_scene(raw, out, (1600, 820), 82)
            else:
                crop_scene(raw, out, (360, 232), 80)
            done += 1
            print("ok", key, flush=True)
        time.sleep(1.5)
    print("fertig:", done, "Bilder", flush=True)


if __name__ == "__main__":
    sys.exit(main())
