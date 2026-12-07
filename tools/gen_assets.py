"""Generate art for the game with the image API. Skips files that already exist. Usage: python gen_assets.py [name ...]"""
import sys, concurrent.futures as cf
from pathlib import Path
import ai

OUT = ai.ROOT / "assets" / "art"
STYLE = ("Vietnamese Dong Ho woodblock folk-art style mixed with silk painting, bold black outlines, flat limited palette "
         "of vermilion red, turmeric yellow, indigo, leaf green and cream paper texture, friendly and suitable for children aged 8-14, "
         "no blood, no gore, no text, no letters, no watermark. ")
CHROMA = "Isolated on a perfectly flat solid pure magenta (#FF00FF) background with no shadow on the background, no border. "

W = "1536x1024"
S = "1024x1024"
ITEMS = {
    # name: (size, prompt)
    "title": (W, STYLE + "Wide epic scene: Bach Dang river estuary in 10th century Vietnam at dusk, a small wooden river boat with a conical-hat boatman in the foreground, rows of sharpened wooden stakes just visible under the water, tall war junks silhouettes in the far distance, big red sun, tide lines. Leave the upper third calm for a title."),
    "bg_arena": (W, STYLE + "Top-down aerial view looking straight down at a wide river with calm blue-green water texture and ripple patterns running through the middle, muddy riverbanks with reeds and mangrove trees on the left and right edges, no boats, no people. Simple pattern, low contrast in the middle so gameplay objects stand out."),
    "bg_hub": (W, STYLE + "A riverside ferry wharf village (Ben Do) at dawn: wooden pier, moored boats, a banyan tree, thatched houses, villagers preparing wooden stakes, warm morning light."),
    "bg_menu_paper": (W, STYLE + "Plain aged cream rice-paper background with a subtle red border of traditional patterns and cloud motifs, empty center."),
    "p_ha": (S, STYLE + "Portrait of Ha, a brave 14-year-old Vietnamese river pilot, short messy hair tied with a red cloth, simple brown tunic, holding a wooden oar, confident smile, 10th century. Bust portrait, plain cream background."),
    "p_ngo_quyen": (S, STYLE + "Portrait of Ngo Quyen, 10th century Vietnamese general, dignified, strong jaw, black topknot, red-and-indigo robe with simple armor shoulder, calm determined expression. Bust portrait, plain cream background."),
    "p_duong_dinh_nghe": (S, STYLE + "Portrait of Duong Dinh Nghe, elderly 10th century Vietnamese governor-general, grey beard, wise serious face, indigo robe. Bust portrait, plain cream background."),
    "p_kieu_cong_tien": (S, STYLE + "Portrait of Kieu Cong Tien, 10th century Vietnamese official turned traitor, sly narrow eyes, thin mustache, fancy dark robe with gold trim, scheming expression (villain but child-friendly). Bust portrait, plain cream background."),
    "p_hoang_thao": (S, STYLE + "Portrait of Liu Hongcao, young prince and admiral of the Southern Han navy, 10th century Chinese-style armor with red plume helmet, proud arrogant expression (villain but child-friendly). Bust portrait, plain cream background."),
    "p_luu_nghiem": (S, STYLE + "Portrait of Liu Yan, emperor of Southern Han, ornate golden crown with hanging beads, heavy robe, cruel proud expression (villain but child-friendly). Bust portrait, plain cream background."),
    "p_ba_lai": (S, STYLE + "Portrait of a cheerful middle-aged Vietnamese woman boat merchant, brown scarf, conical hat on her back, basket of goods, warm smile. Bust portrait, plain cream background."),
    "p_ong_thay": (S, STYLE + "Portrait of an old Vietnamese man, tide reader and fortune teller at the ferry, white beard, black turban, holding a bamboo stick with a tide chart scroll, kind knowing smile. Bust portrait, plain cream background."),
    "p_be_do": (S, STYLE + "Portrait of a 8-year-old Vietnamese boy who guards the ferry, round face, tuft of hair, big curious eyes, holding a small paddle, giggling. Bust portrait, plain cream background."),
    "s1_dai_la": (W, STYLE + "Scene: The citadel of Dai La in 937. A schemer in a dark robe (Kieu Cong Tien) stands at the gate with soldiers while an elderly governor's empty seat is draped in white mourning cloth; villagers look worried. Sad, tense, no violence shown."),
    "s2_meet": (W, STYLE + "Scene: A young boatman (Ha) kneels beside his boat on a river bank at night, a general (Ngo Quyen) with torch-lit officers gives him a map. Hopeful mood."),
    "s3_stakes": (W, STYLE + "Scene: Villagers and soldiers together carving long wooden stakes tipped with iron on a riverbank, others carrying them on boats at low tide. Teamwork, busy, warm."),
    "s4_tide": (W, STYLE + "Scene: Battle at the river mouth. Many large enemy war junks stuck on a field of sharpened stakes as the tide goes out, Vietnamese small fast boats rowing around them, dramatic red sky. No people harmed, dramatic and heroic."),
    "s5_victory": (W, STYLE + "Scene: Cổ Loa 939, Ngo Quyen crowned as king on an ancient spiral citadel terrace, crowd of villagers cheering, flags, drums, golden dawn. Triumphant."),
    # chroma-key sprites (top-down)
    "spr_player": (S, STYLE + CHROMA + "Top-down view (looking straight down) of a small slim wooden river boat pointing UP, red hull with yellow trim, a boy with conical hat rowing in the middle, oars on both sides."),
    "spr_enemy_small": (S, STYLE + CHROMA + "Top-down view (looking straight down) of a small enemy scout boat pointing UP, dark indigo hull with grey sail, one soldier archer with helmet, Southern Han style."),
    "spr_enemy_big": (S, STYLE + CHROMA + "Top-down view (looking straight down) of a large heavy war junk pointing UP, indigo and black hull, battened sails, red flags, shields along the sides, Southern Han style."),
    "spr_boss": (S, STYLE + CHROMA + "Top-down view (looking straight down) of a huge ornate admiral flagship pointing UP, gold and crimson, big red banner, dragon figurehead, multiple decks and soldiers, Southern Han style."),
    "spr_stake": (S, STYLE + CHROMA + "Top-down view of a cluster of three long sharpened wooden stakes tipped with dark iron, brown wood grain, lying in a small fan shape."),
    "spr_stake_ghost": (S, STYLE + CHROMA + "Top-down view of a single sharpened wooden stake tip with an iron cap, brown, simple icon."),
    "p_ong_su": (S, STYLE + "Portrait of Ong Su, a gentle elderly Vietnamese chronicler scholar with a long white beard, black scholar's hat and indigo robe, holding a glowing old bamboo-and-silk book, wise and kind smile. Bust portrait, plain cream background."),
    "p_minh": (S, STYLE + "Portrait of Minh, a cheerful modern 12-year-old Vietnamese schoolchild with a backpack and a red scarf, curious bright eyes, short black hair, slight surprised smile. Bust portrait, plain cream background."),
    "spr_land_light": (S, STYLE + CHROMA + "Top-down view (looking straight down) of a light infantry soldier with round shield and spear, simple dark indigo uniform, standing, arms visible, facing UP."),
    "spr_land_archer": (S, STYLE + CHROMA + "Top-down view (looking straight down) of an archer soldier with a bow drawn, grey-blue uniform, facing UP."),
    "spr_land_heavy": (S, STYLE + CHROMA + "Top-down view (looking straight down) of a heavily armoured soldier with a big shield and helmet with red plume, dark armor, broad shoulders, facing UP."),
    "spr_land_boss": (S, STYLE + CHROMA + "Top-down view (looking straight down) of a commander general on a decorated war elephant or armored warhorse with banner, gold and crimson, imposing but child-friendly, facing UP."),
    "spr_hero_land": (S, STYLE + CHROMA + "Top-down view (looking straight down) of a young Vietnamese hero warrior with conical-hat-free red headband, holding a sword, red and yellow tunic, facing UP."),
    "spr_target": (S, STYLE + CHROMA + "Top-down view of a round wooden citadel gate / banner standard symbol, red flag on a pole in a circular wooden base, simple icon."),
}


def load_drafts():
    """Add art listed in episodes/_drafts/*.art.json (and episodes/*.art.json)."""
    import json
    d = ai.ROOT / "src" / "data" / "episodes"
    for f in list(d.glob("_drafts/*.art.json")) + list(d.glob("*.art.json")):
        a = json.loads(f.read_text(encoding="utf-8"))
        if a.get("bg"):
            ITEMS[f.stem.replace(".art", "") + "_bg"] = (W, STYLE + "Top-down aerial view looking straight down at a game arena terrain, low contrast simple pattern in the middle, decorative edges, no people, no boats unless stated. " + a["bg"])
        if a.get("card"):
            ITEMS[f.stem.replace(".art", "") + "_card"] = (W, STYLE + a["card"])
        for k, v in a.get("beats", {}).items():
            ITEMS[k] = (W, STYLE + v)
        for k, v in a.get("portraits", {}).items():
            ITEMS["p_" + k] = (S, STYLE + "Bust portrait, plain cream background. " + v)


def exists(name):
    return any((OUT / (name + e)).exists() for e in (".png", ".webp")) or (ai.ROOT / "tools/.cache/orig" / (name + ".png")).exists()


def run(name):
    size, prompt = ITEMS[name]
    path = OUT / (name + ".png")
    if exists(name):
        return name, "skip"
    last = None
    import time
    for attempt in range(5):
        try:
            ai.image(prompt, path, size=size)
            return name, "ok"
        except Exception as e:  # noqa
            last = e
            time.sleep(15 * (attempt + 1))
    return name, "FAIL %s" % last


if __name__ == "__main__":
    load_drafts()
    names = sys.argv[1:] or list(ITEMS)
    with cf.ThreadPoolExecutor(max_workers=3) as ex:
        for n, st in ex.map(run, names):
            print(n, st, flush=True)
