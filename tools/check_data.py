"""Read-only consistency checker for the game's JSON content. Changes nothing on disk.

Usage (from the project root):  python tools/check_data.py [--stats] [--no-timeline]

Prints one line per problem:   LEVEL episode_id: message
  ERROR  would break or mislead the game (crash, wrong/blank text, dead reference)
  WARN   cosmetic or a missing optional asset (the game has a fallback)
Problems that do not belong to one episode use the data file name as the id
(index.json, ui.json, upgrades.json, guide.json).
Ends with `CHECK: <n> errors, <m> warnings`; exit code 1 if there are errors, else 0.

  --stats        also print how many problems of each kind were found
  --no-timeline  skip the chronology table printed before the problems

Only episodes listed in src/data/episodes/index.json are checked; `_drafts` is ignored.
The chronology check compares the first 3-4 digit year of each episode's year.vi ("TCN" = BCE,
negative) with the previous episode that has one; labels without such a year are skipped.
What the game engine accepts (mode types, enemy kinds, bark and event keys) is read from
src/game/run.gd at run time, so the checker follows the code instead of a stale copy.
"""
import json
import re
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "src" / "data"
EPISODES = DATA / "episodes"
ART = ROOT / "assets" / "art"
VO = ROOT / "assets" / "audio" / "vo"
SRC = ROOT / "src"

ART_EXTS = ("webp", "png")          # same order as Fx.tex() in src/core/fx.gd
LANGS = ("vi", "en")
CODEX_KINDS = ("true", "legend", "fiction")
SOURCED_KINDS = ("true", "legend")  # these claim to be history/tradition: need a source
QUIZ_CHOICES = 4                    # every question in the shipped data has 4 (import_episodes.py too)
REQUIRED = ("id", "era", "year", "title", "blurb", "objective", "art", "mode", "intro", "outro", "codex", "quiz")
OPTIONAL = ("recap", "tips", "barks", "events")

# Fallbacks, used only when run.gd cannot be parsed.
DEF_KINDS = {"light", "archer", "heavy"}
DEF_BARKS = {"prep", "rise", "high", "ebb", "boss", "boss2", "win"}
DEF_EVENTS = {"first_stake", "first_stuck", "first_armor", "boss_down"}
DEF_MODE_VALUES = {
    "type": {"waves", "tide_stakes"},
    "terrain": {"water", "land"},
    "objective": {"boss", "defend"},
    "modifier": {"fog"},
}
DEF_MODE_KEYS = {"type", "terrain", "objective", "modifier", "faction_color", "waves", "boss", "cycles"}
NEUTRAL = {"", "none"}              # "no modifier": run.gd only compares against the real values

problems = []                        # (level, where, category, message)


def error(where, cat, msg):
    problems.append(("ERROR", where, cat, msg))


def warn(where, cat, msg):
    problems.append(("WARN", where, cat, msg))


# ---------------------------------------------------------------- loading
def load_json(path, where):
    """Parse a JSON file. Reports bad JSON and duplicate keys (the later one silently wins)."""
    try:
        text = path.read_text(encoding="utf-8-sig")
    except OSError as e:
        error(where, "file", "cannot read %s: %s" % (rel(path), e))
        return None
    except UnicodeDecodeError as e:
        error(where, "file", "%s is not valid UTF-8: %s" % (rel(path), e))
        return None
    dups = []

    def pairs(items):
        seen = {}
        for k, v in items:
            if k in seen:
                dups.append(k)
            seen[k] = v
        return seen

    try:
        data = json.loads(text, object_pairs_hook=pairs)
    except json.JSONDecodeError as e:
        error(where, "file", "bad JSON in %s: %s" % (rel(path), e))
        return None
    for k in dups:
        error(where, "duplicate-key", 'duplicate key "%s" in %s (only the last one is used)' % (k, rel(path)))
    return data


def rel(path):
    try:
        return path.relative_to(ROOT).as_posix()
    except ValueError:
        return str(path)


def listing(folder, exts):
    """Exact file names in a folder with one of the extensions, plus a lowercase lookup."""
    names = set()
    if folder.is_dir():
        for p in folder.iterdir():
            if p.is_file() and p.suffix.lower().lstrip(".") in exts:
                names.add(p.name)
    return names, {n.lower(): n for n in names}


ART_FILES, ART_LOWER = listing(ART, ART_EXTS)
VO_FILES, VO_LOWER = listing(VO, ("mp3",))


def art_status(name):
    """'ok', 'case:<real file>' (works on Windows, fails in an exported build) or 'missing'."""
    if not isinstance(name, str) or not name:
        return "missing"
    for ext in ART_EXTS:
        if "%s.%s" % (name, ext) in ART_FILES:
            return "ok"
    for ext in ART_EXTS:
        real = ART_LOWER.get(("%s.%s" % (name, ext)).lower())
        if real:
            return "case:" + real
    return "missing"


# ---------------------------------------------------------------- what the engine accepts
def read_engine():
    """Enemy kinds, mode values/keys, bark keys and event keys that src/game/run.gd handles."""
    eng = {"kinds": set(DEF_KINDS), "barks": set(DEF_BARKS), "events": set(DEF_EVENTS),
           "values": {k: set(v) for k, v in DEF_MODE_VALUES.items()}, "keys": set(DEF_MODE_KEYS)}
    path = SRC / "game" / "run.gd"
    try:
        text = path.read_text(encoding="utf-8")
    except OSError:
        warn("run.gd", "engine", "cannot read %s, using built-in lists of kinds/modes" % rel(path))
        return eng
    m = re.search(r"^const KINDS\s*:?=\s*\{(.*?)^\}", text, re.S | re.M)
    kinds = set(re.findall(r'^\s*"(\w+)"\s*:', m.group(1), re.M)) if m else set()
    if kinds:
        eng["kinds"] = kinds
    barks = set(re.findall(r'\b_bark\(\s*"(\w+)"\s*\)', text))
    if barks:
        eng["barks"] = barks
    # flagship_boss.gd says its own keys through _line(): _line("snag"), _line("boss%d" % phase) for phases 2 and 3
    try:
        fb = (SRC / "game" / "flagship_boss.gd").read_text(encoding="utf-8")
        eng["barks"].update(re.findall(r'\b_line\(\s*"(\w+)"\s*\)', fb))
        if '_line("boss%d"' in fb:
            eng["barks"].update({"boss2", "boss3"})
    except OSError:
        pass
    events = set(re.findall(r'\b_first_event\(\s*"(\w+)"\s*\)', text))
    if events:
        eng["events"] = events
    # mode.get("type", "waves") == "tide_stakes"  /  str(mode.get("rule", "")) == "line"
    for field, default, value in re.findall(
            r'\bmode\.get\(\s*"(\w+)"(?:\s*,\s*"([^"]*)")?\s*\)\s*\)?\s*[=!]=\s*"([^"]*)"', text):
        eng["values"].setdefault(field, set()).update(v for v in (default, value) if v)
    eng["keys"].update(re.findall(r'\bmode\.get\(\s*"(\w+)"', text))
    eng["keys"].update(re.findall(r'\bmode\[\s*"(\w+)"\s*\]', text))
    # per-episode rule modules: mode.rule = "<name>" loads src/game/rules/<name>.gd; they may read more mode keys
    rules_dir = SRC / "game" / "rules"
    if rules_dir.is_dir():
        for f in rules_dir.glob("*.gd"):
            eng["values"].setdefault("rule", set()).add(f.stem)
            rt = f.read_text(encoding="utf-8")
            eng["keys"].update(re.findall(r'\bmode\.get\(\s*"(\w+)"', rt))
            eng["keys"].update(re.findall(r'\bmode\[\s*"(\w+)"\s*\]', rt))
    return eng


# ---------------------------------------------------------------- small checks
# 3-4 digit numbers that read as years/dates: not part of 1.000 / 10,000 and not a duration
# ("350 years", "350 năm"), which one language may spell out in words.
YEARLIKE = re.compile(r"(?<![\d.,])\d{3,4}(?![.,]?\d)(?!\s*(?:years?|năm)\b)")


def bi(x, where, what, cat="text"):
    """A bilingual text object must be {"vi": non-empty, "en": non-empty}."""
    if not isinstance(x, dict):
        error(where, cat, "%s: expected {vi, en}, found %s" % (what, "nothing" if x is None else type(x).__name__))
        return False
    ok = True
    for lang in LANGS:
        v = x.get(lang)
        if not isinstance(v, str) or not v.strip():
            error(where, cat, '%s: missing or empty "%s"' % (what, lang))
            ok = False
        elif v != v.strip():
            warn(where, "whitespace", '%s: "%s" has leading/trailing whitespace' % (what, lang))
    if ok:
        nums = [sorted(YEARLIKE.findall(x[lang])) for lang in LANGS]
        if nums[0] != nums[1]:
            warn(where, "number-mismatch", "%s: vi and en mention different numbers (vi: %s / en: %s)"
                 % (what, ", ".join(nums[0]) or "none", ", ".join(nums[1]) or "none"))
    return ok


def as_list(x, where, what):
    if isinstance(x, list):
        return x
    if x is not None:
        error(where, "schema", "%s: expected a list, found %s" % (what, type(x).__name__))
    return []


def as_dict(x, where, what):
    if isinstance(x, dict):
        return x
    if x is not None:
        error(where, "schema", "%s: expected an object, found %s" % (what, type(x).__name__))
    return {}


def check_art(name, where, what, level, fallback=""):
    st = art_status(name)
    if st == "ok":
        return True
    if st.startswith("case:"):
        error(where, "art-case", '%s "%s": file is named %s (different upper/lower case fails in an exported build)'
              % (what, name, st[5:]))
        return True
    msg = '%s "%s": no assets/art/%s.webp or .png%s' % (what, name, name, fallback)
    (error if level == "ERROR" else warn)(where, "art-missing", msg)
    return False


def check_who(who, where, what, npcs):
    """A speaker needs an npcs.json entry or a portrait assets/art/p_<who>.*"""
    if not isinstance(who, str) or not who:
        return
    if who in npcs:
        return
    st = art_status("p_" + who)
    if st == "missing":
        warn(where, "portrait-missing", '%s: who "%s" has no npcs.json entry and no portrait assets/art/p_%s.webp/.png'
             % (what, who, who))
    elif st.startswith("case:"):
        error(where, "art-case", '%s: portrait for "%s" is named %s (case differs, fails in an exported build)'
              % (what, who, st[5:]))


def parse_years(text):
    """3-4 digit years in a year label; anything written before 'TCN' (BCE) is negative."""
    if not isinstance(text, str):
        return []
    cut = text.upper().rfind("TCN")
    out = []
    for m in re.finditer(r"(?<!\d)\d{3,4}(?!\d)", text):
        y = int(m.group(0))
        out.append(-y if m.start() < cut else y)
    return out


# ---------------------------------------------------------------- one episode
def check_beats(ep, eid, kind, codex_ids, npcs, names, card_ok, vo_prefix=None):
    beats = as_list(ep.get(kind), eid, kind)
    if not beats and kind in ep:
        warn(eid, "empty", "%s has no beats (the story screen is skipped)" % kind)
    for i, b in enumerate(beats):
        what = "%s[%d]" % (kind, i)
        if not isinstance(b, dict):
            error(eid, "schema", "%s: expected an object" % what)
            continue
        bi(b.get("text"), eid, what + ".text")
        if "name" in b:
            bi(b["name"], eid, what + ".name")
        # story.gd falls back to the episode card when the beat picture is missing
        check_art(b.get("art"), eid, what + ".art", "WARN", " (the episode card is shown instead)" if card_ok
                  else " (and art.card is missing too, so the story screen has no picture)")
        who = b.get("who")
        if who is None:
            pass                     # story.gd defaults to ong_su
        elif not isinstance(who, str) or not who:
            error(eid, "schema", "%s.who: expected a non-empty string" % what)
        else:
            check_who(who, eid, what, npcs)
            if "name" not in b and who not in names and who not in npcs:
                warn(eid, "speaker-unnamed", '%s: who "%s" has no "name" and is not in guide.json names, '
                     'so the speaker label is blank' % (what, who))
        for u in as_list(b.get("unlock"), eid, what + ".unlock"):
            if u not in codex_ids:
                error(eid, "codex-ref", '%s.unlock: unknown codex id "%s"' % (what, u))
        vo = "%s_%s%d.mp3" % (vo_prefix or eid, kind, i)
        if vo not in VO_FILES:
            if vo.lower() in VO_LOWER:
                warn(eid, "narration-missing", "%s: narration is named %s, expected %s (case differs)"
                     % (what, VO_LOWER[vo.lower()], vo))
            else:
                warn(eid, "narration-missing", "%s: no narration assets/audio/vo/%s" % (what, vo))
    # narration left over from beats that no longer exist
    pat = re.compile(r"^%s_%s(\d+)\.mp3$" % (re.escape(vo_prefix or eid), re.escape(kind)))
    for f in sorted(VO_FILES):
        m = pat.match(f)
        if m and int(m.group(1)) >= len(beats):
            warn(eid, "narration-stale", "assets/audio/vo/%s has no matching %s beat (only %d beats)"
                 % (f, kind, len(beats)))


def check_mode(ep, eid, eng):
    mode = as_dict(ep.get("mode"), eid, "mode")
    if not mode:
        return
    t = mode.get("type")
    if t not in eng["values"]["type"]:
        error(eid, "mode", 'mode.type "%s" is not supported by run.gd (%s)' % (t, ", ".join(sorted(eng["values"]["type"]))))
    for field in sorted(eng["values"]):
        if field == "type" or field not in mode:
            continue
        v = mode[field]
        if v not in eng["values"][field] and v not in NEUTRAL:
            warn(eid, "mode", 'mode.%s "%s" is not a value run.gd checks for (%s); it is silently ignored'
                 % (field, v, ", ".join(sorted(eng["values"][field]))))
    for k in mode:
        if k not in eng["keys"]:
            warn(eid, "mode", 'mode.%s is never read by run.gd' % k)
    col = mode.get("faction_color")
    if col is not None and not (isinstance(col, str) and re.fullmatch(r"#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?", col)):
        warn(eid, "mode", 'mode.faction_color "%s" is not a #rrggbb colour' % col)

    def counts(spec, what):
        spec = as_dict(spec, eid, what)
        for k, n in spec.items():
            if k not in eng["kinds"]:
                error(eid, "mode", '%s: unknown enemy kind "%s" (run.gd knows %s)' % (what, k, ", ".join(sorted(eng["kinds"]))))
            if isinstance(n, bool) or not isinstance(n, (int, float)) or n < 0 or n != int(n):
                error(eid, "mode", "%s.%s: count must be a whole number >= 0, found %r" % (what, k, n))
        return spec

    waves = as_list(mode.get("waves"), eid, "mode.waves")
    if not waves:
        error(eid, "mode", "mode.waves is missing or empty")
    for i, w in enumerate(waves):
        spec = counts(w, "mode.waves[%d]" % i)
        if isinstance(w, dict) and not any(isinstance(n, (int, float)) and n > 0 for n in spec.values()):
            warn(eid, "mode", "mode.waves[%d] spawns no enemies" % i)
    boss = mode.get("boss")
    if not isinstance(boss, dict):
        error(eid, "mode", "mode.boss is missing")
        return
    bi(boss.get("name"), eid, "mode.boss.name")
    hp = boss.get("hp")
    if isinstance(hp, bool) or not isinstance(hp, (int, float)) or hp <= 0:
        error(eid, "mode", "mode.boss.hp must be a number > 0, found %r" % (hp,))
    if "escort" in boss:
        counts(boss["escort"], "mode.boss.escort")


def check_episode(ep, eid, eng, npcs, names, all_codex, codex_owner, quiz_owner):
    for k in REQUIRED:
        if k not in ep:
            error(eid, "schema", 'missing required key "%s"' % k)
    for k in OPTIONAL:
        if k not in ep:
            warn(eid, "schema", 'no "%s" block' % k)
    for k in ("title", "year", "era", "blurb", "objective"):
        if k in ep:
            bi(ep[k], eid, k)

    # ---- art
    art = as_dict(ep.get("art"), eid, "art")
    # The card is the episode's picture on the timeline and the fallback for every story beat;
    # without a bg run.gd fights on a flat placeholder colour. Both leave a visibly unfinished screen.
    card_ok = check_art(art.get("card"), eid, "art.card", "ERROR", " (blank timeline card, no story fallback)")
    check_art(art.get("bg"), eid, "art.bg", "ERROR", " (the battle is drawn on a flat placeholder colour)")

    # ---- codex (ids of this episode were already collected into all_codex)
    for i, c in enumerate(as_list(ep.get("codex"), eid, "codex")):
        if not isinstance(c, dict):
            error(eid, "schema", "codex[%d]: expected an object" % i)
            continue
        cid = c.get("id")
        what = "codex %s" % (cid if cid else "[%d]" % i)
        if not isinstance(cid, str) or not cid:
            error(eid, "schema", "codex[%d]: missing id" % i)
        elif codex_owner.get(cid, eid) != eid or c is not all_codex.get(cid):
            first = codex_owner.get(cid, eid)
            error(eid, "codex-duplicate", 'codex id "%s" is already used %s (the later card replaces the earlier one)'
                  % (cid, "earlier in this episode" if first == eid else "by " + first))
        if c.get("kind") not in CODEX_KINDS:
            error(eid, "codex", '%s: kind "%s" must be one of %s' % (what, c.get("kind"), ", ".join(CODEX_KINDS)))
        bi(c.get("title"), eid, what + ".title")
        bi(c.get("body"), eid, what + ".body")
        src = c.get("source")
        if c.get("kind") in SOURCED_KINDS and not (isinstance(src, str) and src.strip()):
            error(eid, "codex-source", '%s: kind "%s" needs a non-empty source' % (what, c.get("kind")))
        elif src is not None and not isinstance(src, str):
            error(eid, "schema", "%s.source: expected a string" % what)
        for j, v in enumerate(as_list(c.get("vocab"), eid, what + ".vocab")):
            bi(v, eid, "%s.vocab[%d]" % (what, j))

    # ---- quiz
    quiz = as_list(ep.get("quiz"), eid, "quiz")
    if not quiz and "quiz" in ep:
        warn(eid, "empty", "quiz has no questions")
    for i, q in enumerate(quiz):
        if not isinstance(q, dict):
            error(eid, "schema", "quiz[%d]: expected an object" % i)
            continue
        qid = q.get("id")
        what = "quiz %s" % (qid if qid else "[%d]" % i)
        if not isinstance(qid, str) or not qid:
            error(eid, "schema", "quiz[%d]: missing id" % i)
        elif qid in quiz_owner:
            first = quiz_owner[qid]
            error(eid, "quiz-duplicate", 'quiz id "%s" is already used %s (progress and review are tracked by id)'
                  % (qid, "earlier in this episode" if first == eid else "by " + first))
        else:
            quiz_owner[qid] = eid
        if q.get("topic") != eid:
            error(eid, "quiz", '%s: topic "%s" should be "%s"' % (what, q.get("topic"), eid))
        bi(q.get("q"), eid, what + ".q")
        bi(q.get("explain"), eid, what + ".explain")
        choices = as_list(q.get("choices"), eid, what + ".choices")
        if len(choices) != QUIZ_CHOICES:
            error(eid, "quiz", "%s: has %d choices, expected %d" % (what, len(choices), QUIZ_CHOICES))
        for j, ch in enumerate(choices):
            bi(ch, eid, "%s.choices[%d]" % (what, j))
        ans = q.get("answer")
        if isinstance(ans, bool) or not isinstance(ans, (int, float)) or ans != int(ans) or not 0 <= ans < len(choices):
            error(eid, "quiz", "%s: answer %r is not a valid index into its %d choices" % (what, ans, len(choices)))
        for lang in LANGS:
            seen = {}
            for j, ch in enumerate(choices):
                s = ch.get(lang) if isinstance(ch, dict) else None
                if not isinstance(s, str) or not s.strip():
                    continue
                key = " ".join(s.split()).casefold()
                if key in seen:
                    error(eid, "quiz", '%s: choices %d and %d are identical in "%s" ("%s")' % (what, seen[key], j, lang, s.strip()))
                else:
                    seen[key] = j

    # ---- story beats
    for kind in ("intro", "outro"):
        check_beats(ep, eid, kind, all_codex, npcs, names, card_ok)

    # ---- recap / tips
    for k in ("recap", "tips"):
        for i, x in enumerate(as_list(ep.get(k), eid, k)):
            bi(x, eid, "%s[%d]" % (k, i))

    # ---- barks
    for key, lst in as_dict(ep.get("barks"), eid, "barks").items():
        what = "barks.%s" % key
        if key not in eng["barks"]:
            warn(eid, "bark-key", '%s is never triggered by run.gd (it uses %s)' % (what, ", ".join(sorted(eng["barks"]))))
        lst = as_list(lst, eid, what)
        if not lst:
            warn(eid, "empty", "%s is empty" % what)
        for i, b in enumerate(lst):
            w = "%s[%d]" % (what, i)
            if not isinstance(b, dict):
                error(eid, "schema", "%s: expected an object" % w)
                continue
            bi(b.get("text"), eid, w + ".text")
            bi(b.get("name"), eid, w + ".name")
            who = b.get("who")
            if not isinstance(who, str) or not who:
                error(eid, "schema", '%s: missing "who" (run.gd would show the ngo_quyen portrait)' % w)
            else:
                check_who(who, eid, w, npcs)

    # ---- events
    for key, ev in as_dict(ep.get("events"), eid, "events").items():
        what = "events.%s" % key
        if key not in eng["events"]:
            warn(eid, "event-key", '%s is never triggered by run.gd (it fires %s)' % (what, ", ".join(sorted(eng["events"]))))
        ev = as_dict(ev, eid, what)
        if "tip" in ev:
            bi(ev["tip"], eid, what + ".tip")
        if "codex" in ev and ev["codex"] not in all_codex:
            error(eid, "codex-ref", '%s.codex: unknown codex id "%s"' % (what, ev["codex"]))

    check_mode(ep, eid, eng)


# ---------------------------------------------------------------- other data files
def check_upgrades(all_codex):
    where = "upgrades.json"
    data = load_json(DATA / where, where)
    if not isinstance(data, dict):
        return
    for group in ("upgrades", "perms"):
        seen = set()
        for i, u in enumerate(as_list(data.get(group), where, group)):
            if not isinstance(u, dict):
                error(where, "schema", "%s[%d]: expected an object" % (group, i))
                continue
            uid = u.get("id")
            what = "%s %s" % (group, uid if uid else "[%d]" % i)
            if not uid:
                error(where, "schema", "%s[%d]: missing id" % (group, i))
            elif uid in seen:
                error(where, "schema", '%s: duplicate id "%s"' % (group, uid))
            seen.add(uid)
            bi(u.get("name"), where, what + ".name")
            bi(u.get("desc"), where, what + ".desc")
            if "codex" in u and u["codex"] not in all_codex:
                error(where, "codex-ref", '%s.codex: unknown codex id "%s"' % (what, u["codex"]))


def check_guide(guide, all_codex, npcs, names):
    where = "guide.json"
    for who, n in as_dict(guide.get("names"), where, "names").items():
        bi(n, where, "names.%s" % who)
    if "prologue" in guide:
        check_beats(guide, where, "prologue", all_codex, npcs, names, art_status("title") == "ok", vo_prefix="guide")


PLACEHOLDER = re.compile(r"%(?:\d+\$)?[-+0]*\d*(?:\.\d+)?[sdf]")


UI_BLOBS = {"yl_data"}


def check_ui():
    where = "ui.json"
    ui = load_json(DATA / where, where)
    if not isinstance(ui, dict):
        if ui is not None:
            error(where, "schema", "expected an object of key -> {vi, en}")
        return
    # feature string files src/data/ui/*.json are merged on top of ui.json by Loc
    for extra in sorted((DATA / "ui").glob("*.json")) if (DATA / "ui").is_dir() else []:
        more = load_json(extra, "ui/" + extra.name)
        if isinstance(more, dict):
            ui.update(more)
    for key, v in ui.items():
        if key in UI_BLOBS:   # data tables stored in the ui files (yearline numbers), not texts
            continue
        if bi(v, where, key, "ui-text"):
            ph = [sorted(PLACEHOLDER.findall(v[lang])) for lang in LANGS]
            if ph[0] != ph[1]:
                error(where, "ui-text", "%s: vi and en use different %% placeholders (%s vs %s); formatting will fail"
                      % (key, " ".join(ph[0]) or "none", " ".join(ph[1]) or "none"))
    # keys the scripts ask for: Loc.t("key"), Loc.t("prefix_" + x) and Loc.t(variable)
    used, prefixes, dynamic = {}, {}, {}     # key -> "file:line"
    variables = {}                           # (file, variable passed to Loc.t) -> "file:line"
    # A local variable counts only inside its own function (0 = member or not declared there).
    assigned = {}                            # (file or None, function line, variable) -> [(literal, "file:line")]
    assigned_pre = {}                        # the same for `"prefix_" + x`
    texts = {}
    for f in sorted(SRC.rglob("*.gd")):
        try:
            texts[f] = f.read_text(encoding="utf-8").splitlines()
        except (OSError, UnicodeDecodeError):
            warn(where, "engine", "cannot read %s" % rel(f))
    call = re.compile(r'''\bLoc\.t\(\s*(?:(?:"([^"]*)"|'([^']*)')\s*([)+])|([A-Za-z_]\w*)\s*\))''')
    for f, lines in texts.items():
        func, own = 0, set()     # line of the top-level function we are in, and the variables it declares
        for n, line in enumerate(lines, 1):
            if line.lstrip().startswith("#"):
                continue
            if re.match(r"(?:static\s+)?func\s", line):
                func, own = n, set()
            m = re.match(r"\s+(?:var|const)\s+(\w+)", line)
            if m and func:
                own.add(m.group(1))
            at = "%s:%d" % (rel(f), n)
            for m in call.finditer(line):
                if m.group(4):
                    variables.setdefault((f, func if m.group(4) in own else 0, m.group(4)), at)
                else:
                    key = m.group(1) if m.group(1) is not None else m.group(2)
                    (used if m.group(3) == ")" else prefixes).setdefault(key, at)
            # `var title_key := "quiz_title"`, `msg = "a" if x else "b"` (same file as the Loc.t call)
            m = re.match(r'\s*(?:var\s+|const\s+)?([A-Za-z_]\w*)\s*(?::\s*\w+\s*)?:?=(?!=)(.*)$', line)
            if m:
                scope = (f, func if m.group(1) in own else 0, m.group(1))
                lead = re.match(r'"([^"]+_)"\s*\+', m.group(2).strip())
                if lead:     # `var key := "prefix_" + id`: checked as a prefix
                    assigned_pre.setdefault(scope, []).append((lead.group(1), at))
                else:
                    assigned.setdefault(scope, []).extend((k, at) for k in value_literals(m.group(2)))
            # `panel.set("title_key", "a" if x else "b")` (sets a member of another script)
            m = re.search(r'\.set\(\s*"(\w+)"\s*,(.*)$', line)
            if m:
                assigned.setdefault((None, 0, m.group(1)), []).extend((k, at) for k in value_literals(m.group(2)))
    for (f, func, var), _at in variables.items():
        for pre, at in assigned_pre.get((f, func, var), []):
            prefixes.setdefault(pre, at)
        for key, at in assigned.get((f, func, var), []) + assigned.get((None, 0, var), []):
            dynamic.setdefault(key, at)
            # numbered families such as rank_0 .. rank_4 picked from a table in the same file
            m = re.match(r"(.*_)\d+$", key)
            if m:
                for n, line in enumerate(texts.get(f, []), 1):
                    for other in re.findall(r'"(%s\d+)"' % re.escape(m.group(1)), line):
                        dynamic.setdefault(other, "%s:%d" % (rel(f), n))
    for key in sorted(used):
        if key not in ui:
            error(where, "ui-key", 'Loc.t("%s") at %s: key is not in ui.json (shows as raw text)' % (key, used[key]))
    for pre in sorted(prefixes):
        if not any(k.startswith(pre) for k in ui):
            error(where, "ui-key", 'Loc.t("%s" + ...) at %s: no ui.json key starts with "%s"' % (pre, prefixes[pre], pre))
    for key in sorted(dynamic):
        if key not in ui and key not in used:
            error(where, "ui-key", 'key "%s" (%s) reaches Loc.t() through a variable but is not in ui.json'
                  % (key, dynamic[key]))


def value_literals(rhs):
    """String literals an expression can evaluate to: drops dict literals, subscripts,
    compared-to strings and call arguments, e.g. `"a" if str(ep["id"]) == "x" else "b"` -> a, b."""
    q = r'''(?:"[^"]*"|'[^']*')'''
    rhs = re.sub(r"\{[^{}]*\}", " ", rhs)
    rhs = re.sub(r"\[\s*%s\s*\]" % q, " ", rhs)
    rhs = re.sub(r"[=!]=\s*%s" % q, " ", rhs)
    rhs = re.sub(r"%s\s*[=!]=" % q, " ", rhs)
    rhs = re.sub(r"[A-Za-z_][\w.]*\(\s*%s" % q, " ", rhs)
    return [k[1:-1] for k in re.findall(q, rhs) if re.fullmatch(r"[A-Za-z0-9_]+", k[1:-1])]


# ---------------------------------------------------------------- main
def main():
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    show_timeline = "--no-timeline" not in sys.argv
    show_stats = "--stats" in sys.argv
    eng = read_engine()

    index = load_json(EPISODES / "index.json", "index.json")
    if not isinstance(index, list):
        if index is not None:
            error("index.json", "schema", "expected a list of episode ids")
        index = []
    ids = []
    for x in index:
        if not isinstance(x, str) or not x:
            error("index.json", "schema", "entry %r is not an episode id" % (x,))
        elif x in ids:
            error("index.json", "index", 'episode "%s" is listed more than once' % x)
        else:
            ids.append(x)
    on_disk = sorted(p.stem for p in EPISODES.glob("*.json") if p.name != "index.json") if EPISODES.is_dir() else []
    for stem in on_disk:
        if stem not in ids:
            error(stem, "index", "%s exists but is not listed in index.json (players never see it)"
                  % rel(EPISODES / (stem + ".json")))

    episodes = []                    # (id, data) in index order
    for eid in ids:
        path = EPISODES / (eid + ".json")
        if not path.is_file():
            error(eid, "index", "listed in index.json but %s does not exist" % rel(path))
            continue
        ep = load_json(path, eid)
        if ep is None:
            continue
        if not isinstance(ep, dict):
            error(eid, "schema", "episode file must contain one object")
            continue
        if ep.get("id") != eid:
            error(eid, "index", 'file %s has "id": "%s" (must equal the file name)' % (path.name, ep.get("id")))
        episodes.append((eid, ep))

    npcs = load_json(DATA / "npcs.json", "npcs.json") if (DATA / "npcs.json").is_file() else {}
    npcs = npcs if isinstance(npcs, dict) else {}
    guide = load_json(DATA / "guide.json", "guide.json") if (DATA / "guide.json").is_file() else {}
    guide = guide if isinstance(guide, dict) else {}
    names = guide.get("names") if isinstance(guide.get("names"), dict) else {}

    # codex ids from every episode first, so references may point across episodes
    all_codex, codex_owner = {}, {}
    for eid, ep in episodes:
        for c in ep.get("codex") if isinstance(ep.get("codex"), list) else []:
            if isinstance(c, dict) and isinstance(c.get("id"), str) and c["id"] not in all_codex:
                all_codex[c["id"]] = c
                codex_owner[c["id"]] = eid

    quiz_owner = {}
    for eid, ep in episodes:
        check_episode(ep, eid, eng, npcs, names, all_codex, codex_owner, quiz_owner)

    # ---- timeline: index order must be chronological
    rows, prev = [], None
    for eid, ep in episodes:
        year = ep.get("year") if isinstance(ep.get("year"), dict) else {}
        label = year.get("vi") if isinstance(year.get("vi"), str) else ""
        ys = parse_years(label)
        rows.append((eid, label, ys))
        if not ys:
            continue
        if prev and ys[0] < prev[1]:
            warn(eid, "timeline", 'year %d ("%s") is earlier than %d of the previous episode %s ("%s"): check the order in index.json'
                 % (ys[0], label, prev[1], prev[0], prev[2]))
        prev = (eid, ys[0], label)
    if show_timeline:
        print("TIMELINE (index.json order, year.vi; parsed start year in brackets, BCE negative)")
        width = max([len(r[0]) for r in rows] or [0])
        for n, (eid, label, ys) in enumerate(rows, 1):
            print("  %2d. %-*s  %-34s [%s]" % (n, width, eid, label, ys[0] if ys else "no 3-4 digit year"))
        print()

    check_upgrades(all_codex)
    check_guide(guide, all_codex, npcs, names)
    check_ui()

    for level, where, _cat, msg in problems:
        print("%s %s: %s" % (level, where, msg))
    n_err = sum(1 for p in problems if p[0] == "ERROR")
    n_warn = len(problems) - n_err
    if show_stats:
        print()
        for (level, cat), n in sorted(Counter((p[0], p[2]) for p in problems).items()):
            print("  %-5s %-18s %d" % (level, cat, n))
    print("CHECK: %d errors, %d warnings" % (n_err, n_warn))
    return 1 if n_err else 0


if __name__ == "__main__":
    sys.exit(main())
