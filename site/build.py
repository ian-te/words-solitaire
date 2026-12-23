#!/usr/bin/env python3
"""Builds the game's small website: a home page, support and the privacy policy, in
English, Russian and Dutch. The App Store's support and privacy links point here.

    python3 site/build.py <out dir>

English lives at /, the others under /ru/ and /nl/. All addresses are relative, so
the site works under any path (GitHub Pages serves it at /words-solitaire/). When the
web build is copied to <out dir>/play/, the home page's Play button opens it.
"""
import html
import shutil
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
ISSUES = "https://github.com/ian-te/words-solitaire/issues"
## A support mailbox, when there is one; until then support goes through ISSUES.
SUPPORT_EMAIL = ""
LANGS = {"en": "", "ru": "ru/", "nl": "nl/"}
NAMES = {"en": "English", "ru": "Русский", "nl": "Nederlands"}

T = {
    "en": {
        "title": "Word Patience", "tagline": "A word-sorting solitaire. No ads.",
        "intro": "Coloured cards are categories, the rest are words. Put a category into a slot, collect its words, and clear the table. It starts with fruit and birds and ends with wordplay.",
        "points": ["1200 levels in four difficulties, all open, each one checked to be winnable", "Russian, English and Dutch, or two languages at once to learn words",
                   "Free undo and hints, no timers unless you ask for them", "No ads, no purchases, no account, works offline"],
        "play": "Play in the browser", "home": "Home", "support": "Support", "privacy": "Privacy",
        "support_h": "Support", "support_p": "Found a wrong word, a bug, or have an idea? Write to us and we will answer.",
        "support_how": "How to play: put a coloured category card into a free slot at the top, then move the words that belong to it into that slot. Words of one category can be stacked in the columns, and any card may go into an empty column. Tap the deck for the next card. Undo and Hint are always free.",
        "contact_issues": "Open an issue on GitHub", "contact_mail": "Write to",
        "privacy_h": "Privacy policy", "privacy_date": "Last updated: 6 December 2026",
        "privacy_p": ["Word Patience does not collect, store or share any personal data.",
                      "The game has no accounts, no ads, no analytics and no purchases, and it does not use the network. Your progress and settings are kept only on your device and are removed when you delete the game.",
                      "If you take part in a TestFlight test, Apple may share crash reports and the feedback you choose to send with the developer, under Apple's own terms.",
                      "If you write to support, your message is used only to answer you.",
                      "Questions about this policy can be sent through the support page."],
    },
    "ru": {
        "title": "Словесный пасьянс", "tagline": "Пасьянс из слов. Без рекламы.",
        "intro": "Цветные карты — категории, остальные — слова. Положите категорию в ячейку, соберите её слова и разберите стол. Начинается с фруктов и птиц, заканчивается игрой слов.",
        "points": ["1200 уровней четырёх сложностей, все открыты, каждый проверен на проходимость", "Русский, английский и нидерландский — или два языка сразу, чтобы учить слова",
                   "Отмена хода и подсказки бесплатны, таймер только по желанию", "Без рекламы, покупок и регистрации, работает без интернета"],
        "play": "Играть в браузере", "home": "Главная", "support": "Поддержка", "privacy": "Конфиденциальность",
        "support_h": "Поддержка", "support_p": "Нашли неверное слово или ошибку, есть идея? Напишите нам, мы ответим.",
        "support_how": "Как играть: положите цветную карту категории в свободную ячейку наверху, затем переносите в неё подходящие слова. Слова одной категории можно складывать в столбцах, а в пустой столбец можно положить любую карту. Нажмите на колоду, чтобы открыть следующую карту. Отмена и подсказка всегда бесплатны.",
        "contact_issues": "Написать на GitHub", "contact_mail": "Написать на",
        "privacy_h": "Политика конфиденциальности", "privacy_date": "Обновлено: 6 декабря 2026 г.",
        "privacy_p": ["«Словесный пасьянс» не собирает, не хранит и не передаёт персональные данные.",
                      "В игре нет учётных записей, рекламы, аналитики и покупок, и она не использует сеть. Прогресс и настройки хранятся только на вашем устройстве и удаляются вместе с игрой.",
                      "Если вы участвуете в тестировании через TestFlight, Apple может передавать разработчику отчёты о сбоях и отзывы, которые вы сами отправили, на условиях Apple.",
                      "Если вы пишете в поддержку, ваше сообщение используется только для ответа вам.",
                      "Вопросы об этой политике можно задать через страницу поддержки."],
    },
    "nl": {
        "title": "Woordpatience", "tagline": "Patience met woorden. Zonder reclame.",
        "intro": "Gekleurde kaarten zijn categorieën, de rest zijn woorden. Leg een categorie in een vak, verzamel de woorden en maak de tafel leeg. Het begint met fruit en vogels en eindigt met woordspel.",
        "points": ["1200 levels in vier moeilijkheden, allemaal open en gecontroleerd op oplosbaarheid", "Nederlands, Engels en Russisch, of twee talen tegelijk om woorden te leren",
                   "Gratis terugzetten en hints, alleen een timer als je dat wilt", "Geen reclame, aankopen of account, werkt offline"],
        "play": "Speel in de browser", "home": "Home", "support": "Hulp", "privacy": "Privacy",
        "support_h": "Hulp", "support_p": "Een fout woord of een bug gevonden, of een idee? Schrijf ons en we antwoorden.",
        "support_how": "Zo speel je: leg een gekleurde categoriekaart in een vrij vak bovenaan en verplaats daarna de woorden die erbij horen naar dat vak. Woorden van dezelfde categorie mag je in de kolommen stapelen, en in een lege kolom mag elke kaart. Tik op de stapel voor de volgende kaart. Terug en Hint zijn altijd gratis.",
        "contact_issues": "Open een issue op GitHub", "contact_mail": "Schrijf naar",
        "privacy_h": "Privacybeleid", "privacy_date": "Laatst bijgewerkt: 6 december 2026",
        "privacy_p": ["Woordpatience verzamelt, bewaart en deelt geen persoonsgegevens.",
                      "Het spel heeft geen accounts, reclame, analyse of aankopen en gebruikt het netwerk niet. Je voortgang en instellingen staan alleen op je apparaat en verdwijnen als je het spel verwijdert.",
                      "Doe je mee aan een TestFlight-test, dan kan Apple crashrapporten en de feedback die je zelf verstuurt met de ontwikkelaar delen, onder de voorwaarden van Apple.",
                      "Schrijf je naar de hulp, dan gebruiken we je bericht alleen om je te antwoorden.",
                      "Vragen over dit beleid kun je stellen via de hulppagina."],
    },
}
CSS = """*{box-sizing:border-box}body{margin:0;font:17px/1.55 system-ui,-apple-system,Segoe UI,Roboto,sans-serif;background:#f3f1ec;color:#23262b}
@media(prefers-color-scheme:dark){body{background:#15171c;color:#ecedef}a{color:#6fbfe0}.card{background:#21242c}}
main{max-width:720px;margin:0 auto;padding:24px 20px 60px}nav{display:flex;flex-wrap:wrap;gap:14px;align-items:center;margin-bottom:28px;font-size:15px}
nav .sp{flex:1}a{color:#1f6f93}h1{font-size:34px;line-height:1.15;margin:.2em 0}h2{font-size:20px}
.lead{font-size:20px;opacity:.8;margin-top:0}.btn{display:inline-block;background:#2e86ab;color:#fff;text-decoration:none;font-weight:700;padding:14px 22px;border-radius:14px;margin:10px 0}
.shots{display:flex;gap:12px;overflow-x:auto;padding:8px 0 16px}.shots img{height:420px;border-radius:18px;flex:none}
.card{background:#fff;border-radius:18px;padding:18px 22px}img.icon{width:84px;height:84px;border-radius:19px}footer{opacity:.6;font-size:14px;margin-top:40px}"""


def page(lang: str, key: str, depth: int, body: str, has_play: bool) -> str:
    t = T[lang]
    root = "../" * depth
    sub = {"home": "", "support": "support/", "privacy": "privacy/"}
    nav = "".join(f'<a href="{root}{LANGS[lang]}{sub[k]}">{html.escape(t[k])}</a>' for k in sub)
    others = "".join(f'<a href="{root}{LANGS[l]}{sub[key]}" hreflang="{l}">{NAMES[l]}</a>' for l in LANGS if l != lang)
    return f"""<!DOCTYPE html>
<html lang="{lang}"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>{html.escape(t['title'])}{'' if key == 'home' else ' · ' + html.escape(t[key])}</title>
<meta name="description" content="{html.escape(t['tagline'])}"><link rel="icon" href="{root}icon.svg"><style>{CSS}</style></head>
<body><main><nav>{nav}<span class="sp"></span>{others}</nav>
{body}
<footer>© 2026 Ian Te · Emoji graphics: Twemoji, CC BY 4.0</footer></main></body></html>
"""


def contact(t: dict) -> str:
    if SUPPORT_EMAIL:
        return f'<p>{html.escape(t["contact_mail"])} <a href="mailto:{SUPPORT_EMAIL}">{SUPPORT_EMAIL}</a></p>'
    return f'<p><a class="btn" href="{ISSUES}">{html.escape(t["contact_issues"])}</a></p>'


def main() -> None:
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    shutil.copy(REPO / "icon.svg", out / "icon.svg")
    shots_src = REPO / "docs/store/screenshots"
    shot_loc = {"en": "en-US", "ru": "ru", "nl": "nl-NL"}
    has_play = (out / "play" / "index.html").exists()
    for lang, base in LANGS.items():
        t = T[lang]
        depth = 1 if base else 0
        root = "../" * depth
        shots = sorted((shots_src / shot_loc[lang]).glob("*.jpg")) if (shots_src / shot_loc[lang]).is_dir() else []
        (out / "shots" / lang).mkdir(parents=True, exist_ok=True)
        imgs = ""
        for s in shots:
            shutil.copy(s, out / "shots" / lang / s.name)
            imgs += f'<img src="{root}shots/{lang}/{s.name}" alt="" loading="lazy">'
        play = f'<p><a class="btn" href="{root}play/">{html.escape(t["play"])}</a></p>' if has_play else ""
        home = (f'<img class="icon" src="{root}icon.svg" alt=""><h1>{html.escape(t["title"])}</h1><p class="lead">{html.escape(t["tagline"])}</p>'
                f'<p>{html.escape(t["intro"])}</p>{play}<div class="shots">{imgs}</div><ul>'
                + "".join(f"<li>{html.escape(p)}</li>" for p in t["points"]) + "</ul>")
        support = (f'<h1>{html.escape(t["support_h"])}</h1><p>{html.escape(t["support_p"])}</p>{contact(t)}'
                   f'<div class="card"><p>{html.escape(t["support_how"])}</p></div>')
        privacy = (f'<h1>{html.escape(t["privacy_h"])}</h1><p><small>{html.escape(t["privacy_date"])}</small></p>'
                   + "".join(f"<p>{html.escape(p)}</p>" for p in t["privacy_p"]))
        for key, sub, body in (("home", "", home), ("support", "support/", support), ("privacy", "privacy/", privacy)):
            d = out / base / sub
            d.mkdir(parents=True, exist_ok=True)
            (d / "index.html").write_text(page(lang, key, depth + (1 if sub else 0), body, has_play), encoding="utf-8")
    print("site built in", out)


if __name__ == "__main__":
    main()
