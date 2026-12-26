"""Build the public static website in build/site/ from the game data and docs.

Pages: index.html (landing, VI first with an EN toggle), en.html (the same page opened in English, so a shared English link
has an English preview card), teacher.html, privacy.html, credits.html, 404.html,
worksheets/index.html and worksheets/<episode>.html (printable A4, answer key on its own page).
If build/web/ holds a Godot web export it is copied to build/site/play/; otherwise play/ gets a short notice page.
No cookies, no trackers, no external fonts/scripts: everything is local files.
Ends with a check that every internal link and image in the site resolves (exit code 1 if not).

The PWA files of the export (manifest, service worker, offline page, icons) use relative paths, so they work
under any base path; the build stops if one is missing.

Usage: python tools/make_site.py
Env:   SITE_BASE  absolute path the site is served from (default "/su-viet/"), used only by 404.html,
                  because GitHub Pages serves 404.html for missing URLs at any depth.
"""
import hashlib
import html
import json
import os
import random
import re
import shutil
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import size_report  # noqa: E402  (tools/size_report.py)

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "build" / "site"
WEB = ROOT / "build" / "web"
EPS = ROOT / "src" / "data" / "episodes"
ART = ROOT / "assets" / "art"
STATIC = ROOT / "site"
DOCS = ROOT / "docs"
BASE = os.environ.get("SITE_BASE", "/su-viet/")
SITE_URL = "https://vdat-18.github.io/su-viet/"
SHARE = "share.jpg"  # 1200x630 link preview (Zalo, Facebook, X ...): the game's title picture, from site/
SHARE_ALT = {"vi": "Cảnh trong game Sử Việt: thuyền nhỏ trên sông, cọc nhọn nhô lên mặt nước, đoàn thuyền chiến phía xa.",
             "en": "A scene from the game Sử Việt: a small boat on a river, sharp stakes above the water, a war fleet far away."}
SITE_DESC = {"vi": "Game hành động miễn phí về lịch sử Việt Nam, có tiếng Việt và tiếng Anh.",
             "en": "A free action game about Vietnamese history, in Vietnamese and English."}

UI = json.loads((ROOT / "src" / "data" / "ui.json").read_text(encoding="utf-8"))
KIND_LABEL = {k: UI.get("kind_" + k, {"vi": k, "en": k}) for k in ("true", "legend", "fiction")}
DRAFT = UI.get("draft_tag", {"vi": "Bản nháp AI", "en": "AI draft"})

esc = html.escape


# ---------- small helpers ----------

def bi(vi, en, tag="span"):
    """Both languages in the page; CSS shows one (html.lang-en toggles). Arguments are HTML, not escaped here."""
    if vi == en:
        return vi
    return '<%s class="vi" lang="vi">%s</%s><%s class="en" lang="en">%s</%s>' % (tag, vi, tag, tag, en, tag)


def bi_text(d, tag="span"):
    """Bilingual {"vi","en"} dict from the data -> escaped bilingual HTML."""
    if isinstance(d, str):
        return esc(d)
    vi = esc(str(d.get("vi", "")))
    en = esc(str(d.get("en", d.get("vi", ""))))
    return bi(vi, en, tag)


def kind_badge(kind):
    lab = KIND_LABEL.get(kind, KIND_LABEL["true"])
    return '<span class="kind kind-%s">%s</span>' % (esc(kind), bi_text(lab))


LANG_JS = """<script>
// Language toggle without cookies or storage: the choice lives in the URL (#en) and is carried by internal links.
(function () {
  var root = document.documentElement;
  // The landing page has two addresses (index.html, en.html) so that a shared link shows a card in its own language.
  var homeEn = root.getAttribute('data-home') === 'en', isHome = root.hasAttribute('data-home');
  function setUrl(en) {
    var url = isHome ? (en ? 'en.html' : 'index.html') : (en ? '#en' : location.pathname + location.search);
    try { history.replaceState(null, '', url); } catch (e) { /* opened as a local file */ }
  }
  function apply(en) {
    root.classList.toggle('lang-en', en);
    root.lang = en ? 'en' : 'vi';
    var links = document.querySelectorAll('a[data-in]');
    for (var i = 0; i < links.length; i++) {
      var h = links[i].getAttribute('href').split('#')[0];
      links[i].setAttribute('href', en ? h + '#en' : h);
    }
  }
  apply(homeEn || location.hash === '#en');
  if (isHome && location.hash === '#en') setUrl(true);
  var b = document.getElementById('lang');
  if (b) b.addEventListener('click', function () {
    var en = !root.classList.contains('lang-en');
    setUrl(en);
    apply(en);
  });
})();
</script>"""


def link(href, label, cls=""):
    """Internal link: keeps the language choice (see LANG_JS)."""
    c = ' class="%s"' % cls if cls else ""
    return '<a href="%s" data-in%s>%s</a>' % (href, c, label)


# Teacher guide and worksheets are still built but not linked (see src/core/features.gd).
SCHOOL = False

SCHOOL_SECTION = """<section id="giao-vien">
<h2>{th}</h2>
<div class="box teacher-box">
<p>{t1}</p>
<ul>
<li>{t2}</li>
<li>{t3}</li>
<li>{t4}</li>
</ul>
<p>{tlinks}</p>
</div>
</section>
"""


def share_tags(title, desc, lang="vi"):
    """Open Graph and Twitter card tags. Crawlers need absolute URLs; write() puts the page's own address at @@URL@@."""
    tags = [("property", "og:type", "website"), ("property", "og:site_name", "Sử Việt"),
            ("property", "og:title", title), ("property", "og:description", desc),
            ("property", "og:url", "@@URL@@"),
            ("property", "og:locale", "en_US" if lang == "en" else "vi_VN"),
            ("property", "og:locale:alternate", "vi_VN" if lang == "en" else "en_US"),
            ("property", "og:image", SITE_URL + SHARE), ("property", "og:image:type", "image/jpeg"),
            ("property", "og:image:width", "1200"), ("property", "og:image:height", "630"),
            ("property", "og:image:alt", SHARE_ALT[lang]),
            ("name", "twitter:card", "summary_large_image"), ("name", "twitter:title", title),
            ("name", "twitter:description", desc), ("name", "twitter:image", SITE_URL + SHARE),
            ("name", "twitter:image:alt", SHARE_ALT[lang])]
    return "\n".join('<meta %s="%s" content="%s">' % (k, n, esc(v)) for k, n, v in tags)


def page(title, body, depth=0, desc="", lang="vi", home=False):
    """Full HTML page. depth = folder depth below the site root, for relative links. home = the landing page, which
    exists once per language (index.html, en.html)."""
    desc = desc or SITE_DESC[lang]
    head = share_tags(title, desc, lang)
    if home:
        head += ('\n<link rel="canonical" href="@@URL@@">\n<link rel="alternate" hreflang="vi" href="%s">'
                 '\n<link rel="alternate" hreflang="en" href="%sen.html">' % (SITE_URL, SITE_URL))
    up = "../" * depth
    nav = " ".join([
        link(up + "index.html", bi("Trang chủ", "Home")),
        link(up + "play/index.html", bi("Chơi", "Play")),
    ] + ([
        link(up + "teacher.html", bi("Giáo viên", "Teachers")),
        link(up + "worksheets/index.html", bi("Phiếu bài tập", "Worksheets")),
    ] if SCHOOL else []))
    foot = " ".join([
        link(up + "privacy.html", bi("Quyền riêng tư", "Privacy")),
        link(up + "credits.html", bi("Ghi công và giấy phép", "Credits and licenses")),
    ])
    return """<!DOCTYPE html>
<html lang="{lang}"{root}>
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="referrer" content="no-referrer">
<title>{title}</title>
<meta name="description" content="{desc}">
{head}
<link rel="icon" href="{up}favicon.svg" type="image/svg+xml">
<link rel="stylesheet" href="{up}style.css">
</head>
<body>
<header class="top"><div class="wrap">
<a class="brand" href="{up}index.html" data-in>Sử Việt</a>
<nav>{nav}</nav>
<button class="lang-btn" id="lang" type="button" aria-label="Language / Ngôn ngữ"><span class="vi">English</span><span class="en">Tiếng Việt</span></button>
</div></header>
<main class="wrap">
{body}
</main>
<footer class="wrap">{foot}
<p class="small">{lic}</p>
</footer>
{js}
</body>
</html>
""".format(title=esc(title), desc=esc(desc), up=up, nav=nav, foot=foot, body=body, js=LANG_JS,
           lang=lang, head=head,
           root=(' class="lang-en"' if lang == "en" else "") + (' data-home="%s"' % lang if home else ""),
           lic=bi("Mã nguồn: MIT. Nội dung gốc: CC BY 4.0. Miễn phí, không quảng cáo, không cookie.",
                  "Code: MIT. Original content: CC BY 4.0. Free, no ads, no cookies."))


# ---------- tiny Markdown -> HTML (enough for our docs: headings, lists, tables, quotes, code, links) ----------

def md_inline(s):
    s = esc(s, quote=False)
    s = re.sub(r"`([^`]+)`", r"<code>\1</code>", s)
    s = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", s)
    s = re.sub(r"(?<![\w*])\*([^*\s][^*]*)\*(?!\w)", r"<em>\1</em>", s)
    s = re.sub(r"\[([^\]]+)\]\(([^)\s]+)\)", lambda m: '<a href="%s">%s</a>' % (m.group(2), m.group(1)), s)
    # bare URLs (not already inside an href)
    s = re.sub(r'(?<!href=")(?<!">)(https?://[^\s<)]+)', r'<a href="\1">\1</a>', s)
    return s


def md_to_html(text):
    lines = text.replace("\r\n", "\n").split("\n")
    out, i = [], 0
    para = []

    def flush():
        if para:
            out.append("<p>%s</p>" % md_inline(" ".join(para)))
            para.clear()

    while i < len(lines):
        ln = lines[i]
        st = ln.strip()
        if st.startswith("```"):
            flush()
            code = []
            i += 1
            while i < len(lines) and not lines[i].strip().startswith("```"):
                code.append(lines[i])
                i += 1
            out.append("<pre><code>%s</code></pre>" % esc("\n".join(code)))
            i += 1
            continue
        if not st:
            flush()
            i += 1
            continue
        m = re.match(r"^(#{1,4})\s+(.*)$", st)
        if m:
            flush()
            n = len(m.group(1))
            out.append("<h%d>%s</h%d>" % (n, md_inline(m.group(2)), n))
            i += 1
            continue
        if re.match(r"^-{3,}$", st):
            flush()
            out.append("<hr>")
            i += 1
            continue
        if st.startswith(">"):
            flush()
            q = []
            while i < len(lines) and lines[i].strip().startswith(">"):
                q.append(lines[i].strip()[1:].strip())
                i += 1
            out.append("<blockquote>%s</blockquote>" % md_inline(" ".join(q)))
            continue
        if st.startswith("|"):
            flush()
            rows = []
            while i < len(lines) and lines[i].strip().startswith("|"):
                rows.append([c.strip() for c in lines[i].strip().strip("|").split("|")])
                i += 1
            h = "<table><thead><tr>%s</tr></thead><tbody>" % "".join("<th>%s</th>" % md_inline(c) for c in rows[0])
            for r in rows[1:]:
                if all(re.match(r"^:?-+:?$", c) for c in r):
                    continue
                h += "<tr>%s</tr>" % "".join("<td>%s</td>" % md_inline(c) for c in r)
            out.append(h + "</tbody></table>")
            continue
        lm = re.match(r"^(\s*)([-*]|\d+\.)\s+(.*)$", ln)
        if lm:
            flush()
            ordered = lm.group(2)[0].isdigit()
            items = []
            while i < len(lines):
                m2 = re.match(r"^(\s*)([-*]|\d+\.)\s+(.*)$", lines[i])
                if m2:
                    items.append(m2.group(3))
                elif lines[i].startswith("  ") and lines[i].strip() and items:
                    items[-1] += " " + lines[i].strip()  # continuation line
                else:
                    break
                i += 1
            tag = "ol" if ordered else "ul"
            out.append("<%s>%s</%s>" % (tag, "".join("<li>%s</li>" % md_inline(t) for t in items), tag))
            continue
        para.append(st)
        i += 1
    flush()
    return "\n".join(out)


def md_bilingual(text):
    """Our docs are Vietnamese first, then '---' and an English section. Split them for the toggle."""
    m = re.search(r"\n-{3,}\n\s*\n(##[^\n]*English[^\n]*\n)", text)
    if not m:
        return md_to_html(text)
    vi, en = text[:m.start()], text[m.start(1):]
    return '<div class="vi" lang="vi">%s</div><div class="en" lang="en">%s</div>' % (md_to_html(vi), md_to_html(en))


# ---------- data ----------

def load_episodes():
    ids = json.loads((EPS / "index.json").read_text(encoding="utf-8"))
    return [json.loads((EPS / ("%s.json" % i)).read_text(encoding="utf-8")) for i in ids]


def art_file(name):
    for ext in ("webp", "png"):
        p = ART / ("%s.%s" % (name, ext))
        if p.exists():
            return p
    return None


def thumb(ep):
    """Small copy of the episode card art for the landing page; None if no art or no Pillow."""
    src = art_file(str(ep.get("art", {}).get("card", "")))
    if src is None:
        return None
    dst = OUT / "img" / ("%s.webp" % ep["id"])
    try:
        from PIL import Image
        with Image.open(src) as im:
            im = im.convert("RGB")
            im.thumbnail((420, 280))
            dst.parent.mkdir(parents=True, exist_ok=True)
            im.save(dst, "WEBP", quality=72)
    except Exception as e:  # Pillow missing or odd file: the page works without pictures
        print("  (no thumbnail for %s: %s)" % (ep["id"], e))
        return None
    return "img/%s.webp" % ep["id"]


def eras(episodes):
    """Group consecutive episodes by era, keeping timeline order."""
    groups = []
    for ep in episodes:
        if groups and groups[-1][0] == ep["era"]:
            groups[-1][1].append(ep)
        else:
            groups.append((ep["era"], [ep]))
    return groups


# ---------- pages ----------

# First sentence of the landing page and of the link preview. Must stay exact: the chronicles credit Ngô Quyền with stakes hidden
# in the river and an attack at ebb tide (cards c938_stakes, c938_tide); it says nothing about where the stakes are today.
HOOK = ("Năm 938, Ngô Quyền giấu cọc nhọn dưới sông Bạch Đằng: ông chờ điều gì rồi mới đánh?",
        "In 938, Ngô Quyền hid sharp stakes under the Bạch Đằng River: what was he waiting for before he struck?")


def build_index(episodes):
    n = len(episodes)
    # The title picture (light: about 100 KB, about 40 KB on a phone); the page also works without Pillow.
    hero_img = ""
    src = art_file("title")
    if src is not None:
        try:
            from PIL import Image
            with Image.open(src) as im:
                im = im.convert("RGB")
                w, h = im.size
                im.save(OUT / "img" / "hero.webp", "WEBP", quality=70, method=6)
                im.resize((640, round(h * 640 / w)), Image.LANCZOS).save(OUT / "img" / "hero_s.webp", "WEBP", quality=66, method=6)
            hero_img = ('<img src="img/hero.webp" srcset="img/hero_s.webp 640w, img/hero.webp %dw" sizes="(max-width: 720px) 60vw, 660px" '
                        'alt="" width="%d" height="%d" fetchpriority="high">' % (w, w, h))
        except Exception as e:
            print("  (no hero picture: %s)" % e)

    # Real screenshots of the game, one set per language (site/shots/); the hidden language is never downloaded.
    shots = []
    for name, vi, en in (
            ("tide", "Nhử thuyền lớn qua bãi cọc trên sông Bạch Đằng", "Lure the big ship across the stakes on the Bạch Đằng River"),
            ("land", "Chỉ huy quân giữ thành Cổ Loa", "Lead your troops and hold Cổ Loa citadel"),
            ("quiz", "Trả lời câu hỏi của Ông Sử giữa trận", "Answer Ông Sử's questions between waves"),
            ("map", "Đi từng bài theo dòng lịch sử", "Travel through history, one episode at a time")):
        pics = "".join('<img class="{0}" src="shots/{1}_{0}.webp" alt="{2}" width="720" height="405" loading="lazy">'.format(
            lg, name, esc(alt)) for lg, alt in (("vi", "Ảnh chụp trong game: " + vi), ("en", "Screenshot from the game: " + en)))
        shots.append("<figure>%s<figcaption>%s</figcaption></figure>" % (pics, bi(esc(vi), esc(en))))

    ep_html = []
    for era, eps in eras(episodes):
        ep_html.append('<h3 class="era-title">%s</h3><ul class="eps">' % bi_text(era))
        for ep in eps:
            t = thumb(ep)
            img = '<img src="%s" alt="" loading="lazy">' % t if t else ""
            draft = ' <span class="draft">%s</span>' % bi_text(DRAFT) if ep.get("status") == "draft" else ""
            ep_html.append(
                '<li>%s<div class="t"><div class="y">%s</div><div class="n">%s</div>%s'
                '<div class="ws">%s</div></div></li>' % (
                    img, bi_text(ep["year"]), bi_text(ep["title"]), draft,
                    link("worksheets/%s.html" % ep["id"], bi("Phiếu bài tập", "Worksheet")) if SCHOOL else ""))
        ep_html.append("</ul>")

    body = """
<section class="hero">
<div class="pic">{img}</div>
<div class="say">
<h1>Sử Việt</h1>
<p class="hook">{hook}</p>
<p class="tagline">{tag}</p>
<a class="play" href="play/index.html" data-in>{play}</a>
<p class="small">{play_note}</p>
</div>
</section>

<section aria-label="{shots_label}">
<div class="shots">{shots}</div>
<p class="small shots-note">{shots_note}</p>
</section>

<section class="cards3">
<div class="box"><h3>{f1h}</h3><p>{f1}</p></div>
<div class="box"><h3>{f2h}</h3><p>{f2}</p></div>
<div class="box"><h3>{f3h}</h3><p>{f3}</p></div>
</section>

{school}
<section><div class="box warn"><p>{ai}</p></div></section>
<section id="cac-tap">
<h2>{eh}</h2>
{eps}
</section>
""".format(
        hook=bi(*HOOK),
        shots="\n".join(shots),
        shots_label="Ảnh trong game / Pictures from the game",
        shots_note=bi("Ảnh chụp từ game. Chiêu thức và diễn biến từng trận là thiết kế của trò chơi.",
                      "Pictures from the game. Moves and the course of each battle are game design."),
        tag=bi("Game hành động miễn phí, đi qua %d tập từ thời Hùng Vương đến thời Đổi Mới. "
               "Có tiếng Việt và tiếng Anh, cho mọi lứa tuổi." % n,
               "A free action game: %d episodes from the Hùng kings to Đổi Mới, "
               "in Vietnamese and English, for all ages." % n),
        play=bi("▶ Chơi ngay", "▶ Play now"),
        play_note=bi("Chơi trên trình duyệt máy tính, máy tính bảng hoặc điện thoại. Không cần cài đặt, không cần tài khoản. "
                     "Lần đầu tải hơi lâu.",
                     "Runs in the browser on a computer, tablet or phone. No install, no account. The first load takes a moment."),
        img=hero_img,
        f1h=bi("Nghe truyện, vào trận", "Story, then battle"),
        f1=bi("Mỗi tập có truyện mở đầu, một màn chơi và phần kết. Em có thể chọn chỉ xem truyện.",
              "Each episode has a story, a battle and an ending. You can choose to only watch the story."),
        f2h=bi("Sử Ký có nhãn rõ ràng", "Labelled knowledge cards"),
        f2=bi("Mỗi thẻ Sử Ký ghi rõ là <b>Sử thật</b>, <b>Truyền thuyết</b> hay <b>Hư cấu của game</b>, kèm nguồn.",
              "Every card says if it is <b>Historical</b>, a <b>Legend</b> or <b>Fiction in this game</b>, with its source."),
        f3h=bi("Câu hỏi và từ vựng", "Quiz and vocabulary"),
        f3=bi("Trả lời câu hỏi giữa các đợt quân, ôn tập, xếp dòng thời gian và học từ vựng tiếng Anh.",
              "Answer questions between waves, review, put events in order and learn English words."),
        school=SCHOOL_SECTION.format(
            th=bi("Dành cho giáo viên", "For teachers"),
            t1=bi("Game được làm để dùng trong lớp học và hoàn toàn miễn phí. Chế độ lớp học không cần tài khoản.",
                  "The game is made for classrooms and is completely free. Classroom mode needs no accounts."),
            t2=bi("<b>Mã bài và mã kết quả:</b> thầy cô chọn tập và tạo mã bài; học sinh vào lớp bằng biệt danh; "
                  "chơi xong, học sinh đưa mã kết quả để thầy cô xem tổng kết cả lớp. Không cần tài khoản.",
                  "<b>Lesson and result codes:</b> pick episodes and make a lesson code; pupils join with a nickname; "
                  "afterwards they hand in a result code and you see a class summary. No accounts."),
            t3=bi("<b>Phiếu bài tập A4</b> cho từng tập, có đáp án ở trang riêng.",
                  "<b>Printable A4 worksheets</b> for every episode, with the answer key on a separate page."),
            t4=bi("<b>Quyền riêng tư:</b> không tài khoản, dữ liệu không rời khỏi máy, chỉ dùng biệt danh.",
                  "<b>Privacy:</b> no accounts, no data leaves the device, nicknames only."),
            tlinks=" · ".join([
                link("teacher.html", bi("Hướng dẫn giáo viên", "Teacher guide"), "btn"),
                link("worksheets/index.html", bi("Phiếu bài tập", "Worksheets"), "btn"),
                link("privacy.html", bi("Quyền riêng tư", "Privacy"), "btn"),
            ]),
        ) if SCHOOL else "",
        ai=bi("<b>Lưu ý:</b> truyện, thẻ Sử Ký và câu hỏi do AI soạn thảo từ các nguồn tra cứu và chưa được "
              "nhà sử học duyệt. Các tập ghi \"Bản nháp AI\" càng cần kiểm tra. Màn chơi là trò chơi đã đơn giản hóa. "
              "Hãy đối chiếu với sách giáo khoa và tài liệu tin cậy.",
              "<b>Note:</b> the stories, cards and quiz questions were drafted by AI from reference sources and have "
              "not yet been reviewed by a historian. Episodes tagged \"AI draft\" especially need checking. "
              "Battles are simplified game mechanics. Please check against your textbook before teaching."),
        eh=bi("Các tập theo dòng thời gian", "Episodes on the timeline"),
        eps="\n".join(ep_html),
    )
    write("index.html", page("Sử Việt — game lịch sử Việt Nam", body, 0, HOOK[0] + " " + SITE_DESC["vi"], "vi", True))
    write("en.html", page("Sử Việt — a game of Vietnamese history", body, 0, HOOK[1] + " " + SITE_DESC["en"], "en", True))


def build_doc(md_name, out_name, title):
    p = DOCS / md_name
    text = p.read_text(encoding="utf-8")
    write(out_name, page(title, md_bilingual(text), 0))


def build_credits():
    cred = (DOCS / "credits.md").read_text(encoding="utf-8") if (DOCS / "credits.md").exists() else "# Credits\n"
    lic = (ROOT / "LICENSE-content.md").read_text(encoding="utf-8") if (ROOT / "LICENSE-content.md").exists() else ""
    intro = bi("<p>Trang này liệt kê ảnh và tài liệu của bên thứ ba cùng giấy phép của chúng, "
               "và giấy phép của chính game. Phần ghi công gốc viết bằng tiếng Anh.</p>",
               "<p>Third-party images and material with their licenses, and the game's own licenses.</p>", "div")
    tools = bi(
        "<h2>Công cụ</h2><p>Làm bằng Godot Engine (giấy phép MIT). Nhạc và tiếng động được tạo bằng code. "
        "Phần lớn chữ, tranh minh họa và giọng đọc được làm với sự hỗ trợ của AI.</p>",
        "<h2>Tools</h2><p>Made with the Godot Engine (MIT license). Music and sound effects are generated with code. "
        "Most texts, illustrations and the narration voice were made with the help of AI tools.</p>", "div")
    body = intro + md_to_html(cred) + tools + "<hr>" + md_to_html(lic)
    write("credits.html", page("Sử Việt — Ghi công / Credits", body, 0))


def build_404():
    body = """<h1>404</h1>
<p>{msg}</p>
<p><a class="btn" href="{base}index.html">{home}</a> <a class="btn" href="{base}play/index.html">{play}</a></p>""".format(
        msg=bi("Không tìm thấy trang này.", "This page was not found."),
        home=bi("Về trang chủ", "Home"), play=bi("Chơi game", "Play"), base=BASE)
    # absolute links: GitHub Pages serves this file for missing URLs at any depth
    pg = page("Sử Việt — 404", body, 0).replace('href="style.css"', 'href="%sstyle.css"' % BASE) \
        .replace('href="favicon.svg"', 'href="%sfavicon.svg"' % BASE)
    pg = re.sub(r'href="(?!https?:|/|#)([^"]*)"', lambda m: 'href="%s%s"' % (BASE, m.group(1)), pg)
    write("404.html", pg)


def build_worksheet(ep):
    eid = ep["id"]
    cards = ep.get("codex", [])
    quiz = ep.get("quiz", [])
    draft = ep.get("status") == "draft"
    letters = "ABCDEFGH"

    parts = ["""<div class="toolbar no-print">
{back}
<button class="btn" type="button" onclick="window.print()">{print}</button>
<span class="small">{hint}</span>
</div>
<article class="sheet">
<p class="small">Sử Việt · {ws} · {era}</p>
<h1>{title}</h1>
<p><b>{year}</b>{draft}</p>
<div class="fill"><span>{name}</span><span>{cls}</span><span>{date}</span></div>
<p class="small">{note}</p>
""".format(
        back=link("index.html", bi("← Tất cả phiếu", "← All worksheets"), "btn"),
        print=bi("In phiếu", "Print"),
        hint=bi("Mẹo: bấm \"English\" ở trên để in bản tiếng Anh.", "Tip: press \"Tiếng Việt\" above to print in Vietnamese."),
        ws=bi("Phiếu bài tập", "Worksheet"), era=bi_text(ep["era"]),
        title=bi_text(ep["title"]), year=bi_text(ep["year"]),
        draft=(' &nbsp;<span class="draft">%s</span>' % bi_text(DRAFT)) if draft else "",
        name=bi("Tên:", "Name:"), cls=bi("Lớp:", "Class:"), date=bi("Ngày:", "Date:"),
        note=bi("Nội dung do AI soạn thảo, thầy cô cần kiểm tra lại. Nhãn: Sử thật = có trong sử sách; "
                "Truyền thuyết = chuyện kể dân gian hoặc còn tranh cãi; Hư cấu = chi tiết game tự đặt ra.",
                "Content drafted by AI; teachers should check it. Labels: Historical = in the historical record; "
                "Legend = folk tale or disputed; Fiction = made up for the game."),
    )]

    # 1. reading: the episode's cards with their trust label and source
    parts.append("<h2>%s</h2>" % bi("1. Đọc thẻ Sử Ký", "1. Read the Chronicle cards"))
    for c in cards:
        src = str(c.get("source", "")).strip()
        parts.append('<div class="card"><h3>%s %s</h3><p>%s</p>%s</div>' % (
            kind_badge(str(c.get("kind", "true"))), bi_text(c["title"]), bi_text(c["body"]),
            ('<p class="src">%s %s</p>' % (bi("Nguồn:", "Source:"), esc(src))) if src else ""))

    # 2. vocabulary (bilingual by nature, same in both languages)
    vocab, seen = [], set()
    for c in cards:
        for v in c.get("vocab", []):
            key = (v.get("vi", ""), v.get("en", ""))
            if key not in seen and key[0] and key[1]:
                seen.add(key)
                vocab.append(key)
    if vocab:
        parts.append("<h2>%s</h2>" % bi("2. Từ vựng", "2. Vocabulary"))
        parts.append("<table><thead><tr><th>Tiếng Việt</th><th>English</th></tr></thead><tbody>%s</tbody></table>" %
                     "".join("<tr><td>%s</td><td>%s</td></tr>" % (esc(a), esc(b)) for a, b in vocab))

    # 3. quiz
    parts.append("<h2>%s</h2>" % bi("3. Trắc nghiệm: khoanh vào đáp án đúng", "3. Quiz: circle the right answer"))
    # The data keeps the right answer first (the game shuffles at play time), so shuffle here too,
    # seeded by the question id so the sheet and its answer key stay the same on every build.
    orders = {}
    for q in quiz:
        order = list(range(len(q.get("choices", []))))
        random.Random("ws:" + str(q.get("id", ""))).shuffle(order)
        orders[str(q.get("id", ""))] = order
    for n, q in enumerate(quiz, 1):
        ch = q.get("choices", [])
        opts = "".join("<li>%s</li>" % bi_text(ch[i]) for i in orders[str(q.get("id", ""))])
        parts.append('<div class="q"><b>%d.</b> %s<ol>%s</ol></div>' % (n, bi_text(q["q"]), opts))

    # 4. open questions: generic, so they never add historical claims of their own
    kinds = {str(c.get("kind")) for c in cards}
    parts.append("<h2>%s</h2>" % bi("4. Suy nghĩ thêm", "4. Think about it"))
    open_q = [bi("Em nhớ nhất điều gì trong tập này? Vì sao?", "What do you remember most from this episode? Why?")]
    if kinds & {"legend", "fiction"}:
        open_q.append(bi("Chọn một thẻ có nhãn Truyền thuyết hoặc Hư cấu. Nó khác thẻ Sử thật ở điểm nào?",
                         "Pick a card labelled Legend or Fiction. How is it different from a Historical card?"))
    open_q.append(bi("Hãy tìm trong sách giáo khoa một điều nói về sự kiện này. Nó có giống thẻ Sử Ký không?",
                     "Find something about this event in your textbook. Does it match the cards?"))
    for n, oq in enumerate(open_q, 1):
        parts.append('<div class="q"><b>%s</b><div class="lines"></div><div class="lines"></div></div>' % oq)

    # answer key on its own printed page
    parts.append('<section class="answers"><h2>%s</h2><p class="small">%s</p><ol>' % (
        bi("Đáp án (dành cho giáo viên)", "Answer key (for teachers)"),
        bi_text(ep["title"])))
    for q in quiz:
        a = int(q.get("answer", 0))
        ch = q.get("choices", [])
        order = orders[str(q.get("id", ""))]
        pos = order.index(a) if a in order else -1
        ans = bi_text(ch[a]) if 0 <= a < len(ch) else "?"
        expl = q.get("explain")
        parts.append("<li><b>%s.</b> %s%s</li>" % (
            letters[pos] if 0 <= pos < len(letters) else "?", ans, (" — " + bi_text(expl)) if expl else ""))
    parts.append("</ol></section></article>")

    title = "Phiếu bài tập: %s — Sử Việt" % ep["title"]["vi"]
    write("worksheets/%s.html" % eid, page(title, "\n".join(parts), 1))


def build_worksheet_index(episodes):
    rows = ["<h1>%s</h1>" % bi("Phiếu bài tập", "Worksheets"),
            "<p>%s</p>" % bi(
                "Mỗi tập có một phiếu khổ A4: thẻ Sử Ký (có nhãn và nguồn), từ vựng, câu hỏi trắc nghiệm, câu hỏi suy nghĩ "
                "và đáp án ở trang riêng. Mở phiếu rồi bấm \"In phiếu\". Nội dung do AI soạn, thầy cô hãy kiểm tra trước khi phát.",
                "One A4 sheet per episode: Chronicle cards (with labels and sources), vocabulary, a quiz, open questions and "
                "an answer key on a separate page. Open a sheet and press \"Print\". Content drafted by AI: please check it first.")]
    for era, eps in eras(episodes):
        rows.append("<h2>%s</h2><ul>" % bi_text(era))
        for ep in eps:
            draft = ' <span class="draft">%s</span>' % bi_text(DRAFT) if ep.get("status") == "draft" else ""
            rows.append("<li>%s — %s%s</li>" % (bi_text(ep["year"]), link("%s.html" % ep["id"], bi_text(ep["title"])), draft))
        rows.append("</ul>")
    write("worksheets/index.html", page("Phiếu bài tập — Sử Việt", "\n".join(rows), 1))


def build_play():
    dst = OUT / "play"
    if (WEB / "index.html").exists():
        shutil.copytree(WEB, dst)
        write_sizes(dst)
        write_pwa(dst)
        check_pwa(dst)
        print("  play/ <- build/web (%d files)" % sum(1 for _ in dst.rglob("*") if _.is_file()))
        return
    body = "<h1>%s</h1><p>%s</p>" % (bi("Bản web chưa sẵn sàng", "The web build is not ready"),
                                     bi("Bản chơi trên web đang được chuẩn bị. Thầy cô vẫn có thể dùng phiếu bài tập.",
                                        "The web version is being prepared. The worksheets are available."))
    write("play/index.html", page("Sử Việt", body, 1))
    print("  play/: build/web/ not found, wrote a notice page (run tools/build_web.sh for the real game)")


def write_sizes(play):
    """play/build_sizes.json: the real byte sizes of wasm, index.pck, the narration packs (and wasm gzip), measured from the
    files that are being published, so docs and the game's size constants can be checked against them
    (tests/web_shell_check.py). Written before write_pwa so the service worker lists it."""
    s = size_report.summary(size_report.measure(play))
    (play / "build_sizes.json").write_text(json.dumps(s, indent=1), encoding="utf-8", newline="\n")
    print("  sizes: wasm %.1f MB (gzip %.1f), index.pck %.1f MB, narration %.1f MB in %d on-demand packs (largest %.1f MB), "
          "first visit %.1f MB (1 MB = 10^6 bytes)" % (
              s["wasm"] / 1e6, s["wasm_gzip"] / 1e6, s["pck"] / 1e6, s["voice"] / 1e6, s["voice_packs"],
              s["voice_pack_max"] / 1e6, s["first_visit"] / 1e6))


# Host headers for Netlify / Cloudflare Pages (GitHub Pages ignores this file). The game files keep fixed names
# (index.pck, index.wasm ...), so they must be revalidated, never "immutable": the service worker holds the real
# offline copy and is keyed by content hash. The ETag the host adds makes revalidation cheap (304).
HEADERS = """/*
  X-Content-Type-Options: nosniff
  Referrer-Policy: no-referrer
  Permissions-Policy: camera=(), microphone=(), geolocation=(), payment=()
/play/*
  Cache-Control: public, max-age=0, must-revalidate
/play/*.wasm
  Content-Type: application/wasm
/img/*
  Cache-Control: public, max-age=86400
/shots/*
  Cache-Control: public, max-age=86400
"""


def write_pwa(play):
    """Replace Godot's service worker with ours (tools/sw_template.js) and complete the manifest.
    Godot's worker is only registered after the game has started, so it misses wasm/pck on the first visit, and it
    never stores voice.pck. The cache name is a hash of the files, so every new build gets a new cache."""
    mf = play / "index.manifest.json"
    manifest = json.loads(mf.read_text(encoding="utf-8"))
    manifest.update({"id": "./index.html", "scope": "./", "short_name": "Sử Việt", "lang": "vi",
                     "theme_color": "#2a1a0f", "description": "Game lịch sử Việt Nam cho học sinh"})
    mf.write_text(json.dumps(manifest, ensure_ascii=False), encoding="utf-8")

    files = {}
    for f in sorted(play.iterdir()):
        if f.is_file() and f.name != "index.service.worker.js":
            files[f.name] = hashlib.sha256(f.read_bytes()).hexdigest()[:16]
    # core = wasm + index.pck, stored on the first visit; voice_*.pck / voice.pck are LAZY in the worker (see sw_template.js)
    big = [n for n in files if n.endswith((".wasm", ".pck")) and not re.match(r"^voice[\w.-]*\.pck$", n)]
    sw = (ROOT / "tools" / "sw_template.js").read_text(encoding="utf-8")
    version = hashlib.sha256((sw + json.dumps(files, sort_keys=True)).encode("utf-8")).hexdigest()[:16]
    for mark, value in (("/*FILES*/{}", json.dumps(files)), ("/*BIG*/[]", json.dumps(big)),
                        ("/*VERSION*/'dev'", "'%s'" % version)):
        if mark not in sw:
            sys.exit("ERROR: %s not found in tools/sw_template.js" % mark)
        sw = sw.replace(mark, value)
    (play / "index.service.worker.js").write_text(sw, encoding="utf-8", newline="\n")
    print("  offline cache suviet-%s: %d files" % (version, len(files)))


def check_pwa(play):
    """The game must stay installable and work offline: manifest, service worker, offline page and icons.
    Links point at play/index.html, the manifest's start page."""
    missing = [n for n in ("index.manifest.json", "index.service.worker.js", "index.offline.html")
               if not (play / n).exists()]
    if not missing:
        manifest = json.loads((play / "index.manifest.json").read_text(encoding="utf-8"))
        missing = [i["src"] for i in manifest.get("icons", []) if not (play / i["src"]).exists()]
    if missing:
        sys.exit("ERROR: PWA files missing from play/: %s (re-export with tools/build_web.sh)" % ", ".join(missing))


def write(rel, text):
    p = OUT / rel
    p.parent.mkdir(parents=True, exist_ok=True)
    text = text.replace("@@URL@@", SITE_URL + ("" if rel == "index.html" else rel))
    p.write_text(text, encoding="utf-8", newline="\n")


# ---------- link check ----------

def check_links():
    bad = []
    for f in OUT.rglob("*.html"):
        if f.parent.name == "play" and (WEB / "index.html").exists() and f.name == "index.html" and f.parent == OUT / "play":
            continue  # Godot's own shell page
        text = f.read_text(encoding="utf-8")
        # share cards use absolute addresses of our own site: they must exist too
        for url in re.findall(r'(?:href|content)="(%s[^"]*)"' % re.escape(SITE_URL), text):
            if not (OUT / (url[len(SITE_URL):] or "index.html")).is_file():
                bad.append((f, url))
        for url in re.findall(r'(?:href|src)="([^"]+)"', text):
            if re.match(r"^(https?:|mailto:|#|data:)", url):
                continue
            path = url.split("#")[0].split("?")[0]
            if not path:
                continue
            if path.startswith("/"):
                if not path.startswith(BASE):
                    bad.append((f, url))
                    continue
                target = OUT / path[len(BASE):]
            else:
                target = (f.parent / path)
            target = target.resolve()
            if target.is_dir() or path.endswith("/"):
                target = target / "index.html"
            if not target.exists():
                bad.append((f, url))
    return bad


def main():
    # build/ sits inside the Godot project: without .gdignore the editor and every test run would import
    # the site's pictures and the copied web export (slow, and it leaves .import files in the site).
    (ROOT / "build").mkdir(exist_ok=True)
    (ROOT / "build" / ".gdignore").write_text("", encoding="utf-8")
    if OUT.exists():
        shutil.rmtree(OUT)
    OUT.mkdir(parents=True)
    (OUT / "img").mkdir()
    for f in STATIC.iterdir():
        # skip .gdignore and any Godot .import side files
        if f.is_file() and not f.name.startswith(".") and f.suffix != ".import" and f.name != "web_shell.html":  # Godot export template, not a page
            shutil.copy2(f, OUT / f.name)
    shutil.copytree(STATIC / "shots", OUT / "shots", ignore=shutil.ignore_patterns("*.import"))
    (OUT / ".nojekyll").write_text("", encoding="utf-8")  # GitHub Pages: serve files as they are
    (OUT / "_headers").write_text(HEADERS, encoding="utf-8", newline="\n")

    episodes = load_episodes()
    build_play()
    build_index(episodes)
    build_doc("teacher-guide.md", "teacher.html", "Hướng dẫn giáo viên — Sử Việt")
    build_doc("privacy.md", "privacy.html", "Quyền riêng tư — Sử Việt")
    build_credits()
    build_404()
    build_worksheet_index(episodes)
    for ep in episodes:
        build_worksheet(ep)

    bad = check_links()
    n = sum(1 for _ in OUT.rglob("*.html"))
    if bad:
        for f, u in bad:
            print("BROKEN LINK in %s: %s" % (f.relative_to(OUT), u))
        print("Site written to %s (%d pages) with %d broken links" % (OUT, n, len(bad)))
        sys.exit(1)
    print("Site written to %s (%d pages), all internal links OK" % (OUT, n))
    print("Public URL (planned): " + SITE_URL)


if __name__ == "__main__":
    main()
