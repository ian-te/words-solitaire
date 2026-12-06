# App Store: what goes where

The texts of the App Store Connect page of Word Patience: Sort Solitaire, field by field. Generated from
`docs/store/listing.json` by `tools/ci/asc_metadata.py`: change them there. Actions →
"app store metadata" sends them to App Store Connect; this page is for reading and for
pasting by hand.

## Before submitting

- **Version**: x.y.z (e.g. `1.0.0`), as our builds are. A release run (Actions → build,
  "Release version") sets it and attaches the build by itself.
- **Sign-in required**: off, the game has no accounts (the metadata run sets it).
- **Release**: manual: you press release after approval.
- **Screenshots**: 1206×2622, from `docs/store/screenshots/<language>/` (the metadata run uploads them).
- **Age rating**: the lowest; the metadata run sets the answers.
- **Price**: free; the metadata run sets it.
- **App Privacy** "Data Not Collected" has no API: answer it on the website once.

## English (U.S.)

**Name** (30)

```text
Word Patience: Sort Solitaire
```

**Subtitle** (30)

```text
Sort words into categories
```

**Promotional Text** (170)

```text
Solitaire with words instead of suits: put the categories into slots and find the words that belong. Hundreds of levels, three languages, no ads.
```

**Description** (4000)

```text
Word Patience is solitaire played with words instead of suits.

Coloured cards are categories, the rest are words. Put a category into a slot, then find the words that belong to it. Turn over the piles, stack words that go together, and clear the table.

It starts gently with fruit and birds. Later the categories look alike (berries next to fruit, four sets of colour shades), and then the wordplay begins: palindromes, hidden words, things that can all be "golden".

• Hundreds of levels, and every deal is checked to be winnable
• Themes as well as kinds: Sleep, Pirates, Wedding, Detective
• Picture cards, flags and colour swatches, not only words
• English, Russian and Dutch
• Learn a language: categories in one language, words in another
• Free undo and hints, as many as you like
• A move limit and a timer only if you switch them on
• Light, dark and system themes
• No ads, no purchases, no account. Works offline and collects no data.
```

**Keywords** (100; commas, no spaces; no words from the name or subtitle)

```text
associations,connections,puzzle,brain,vocabulary,language,learn,cards,klondike,relaxing,offline
```

**Support URL**

```text
https://ian-te.github.io/words-solitaire/support/
```

**Marketing URL**

```text
https://ian-te.github.io/words-solitaire/
```

**Privacy Policy URL**

```text
https://ian-te.github.io/words-solitaire/privacy/
```

## Russian

**Name** (30)

```text
Словесный пасьянс: категории
```

**Subtitle** (30)

```text
Разложи слова по смыслу
```

**Promotional Text** (170)

```text
Пасьянс, в котором вместо мастей слова: кладите категории в ячейки и находите слова, которые к ним подходят. Сотни уровней, три языка, без рекламы.
```

**Description** (4000)

```text
«Словесный пасьянс» — это пасьянс, в котором вместо мастей слова.

Цветные карты — категории, остальные — слова. Положите категорию в ячейку и найдите слова, которые к ней подходят. Открывайте стопки, складывайте подходящие слова друг на друга и разберите стол.

Начинается всё спокойно: фрукты, птицы. Потом категории становятся похожими (ягоды рядом с фруктами, четыре набора оттенков), а затем начинается игра слов: палиндромы, спрятанные слова, всё, что бывает «золотым».

• Сотни уровней, и каждая раздача проверена на проходимость
• Не только виды, но и темы: «Сон», «Пираты», «Свадьба», «Детектив»
• Карты с картинками, флагами и образцами цвета, а не только слова
• Русский, английский и нидерландский
• Учите язык: категории на одном языке, слова на другом
• Отмена хода и подсказки бесплатны и не ограничены
• Лимит ходов и таймер — только если включить
• Светлая, тёмная и системная тема
• Без рекламы, покупок и регистрации. Работает без интернета и не собирает данные.
```

**Keywords** (100; commas, no spaces; no words from the name or subtitle)

```text
ассоциации,головоломка,карты,косынка,словарь,язык,учить,логика,сортировка,офлайн,солитер
```

**Support URL**

```text
https://ian-te.github.io/words-solitaire/ru/support/
```

**Marketing URL**

```text
https://ian-te.github.io/words-solitaire/ru/
```

**Privacy Policy URL**

```text
https://ian-te.github.io/words-solitaire/ru/privacy/
```

## Dutch

**Name** (30)

```text
Woordpatience: sorteerspel
```

**Subtitle** (30)

```text
Sorteer woorden op betekenis
```

**Promotional Text** (170)

```text
Patience met woorden in plaats van kleuren: leg de categorieën in de vakken en zoek de woorden die erbij horen. Honderden levels, drie talen, geen reclame.
```

**Description** (4000)

```text
Woordpatience is patience met woorden in plaats van kleuren.

Gekleurde kaarten zijn categorieën, de rest zijn woorden. Leg een categorie in een vak en zoek de woorden die erbij horen. Draai de stapels om, leg woorden die bij elkaar horen op elkaar en maak de tafel leeg.

Het begint rustig met fruit en vogels. Daarna gaan de categorieën op elkaar lijken (bessen naast fruit, vier sets kleurtinten) en dan begint het woordspel: palindromen, verstopte woorden, alles wat 'gouden' kan zijn.

• Honderden levels, en elke deling is gecontroleerd op oplosbaarheid
• Ook thema's: Slapen, Piraten, Bruiloft, Detective
• Kaarten met plaatjes, vlaggen en kleurstalen, niet alleen woorden
• Nederlands, Engels en Russisch
• Leer een taal: categorieën in de ene taal, woorden in de andere
• Gratis terugzetten en hints, zo vaak je wilt
• Een zettenlimiet en een timer alleen als je ze aanzet
• Licht, donker en systeemthema
• Geen reclame, aankopen of account. Werkt offline en verzamelt geen gegevens.
```

**Keywords** (100; commas, no spaces; no words from the name or subtitle)

```text
associaties,puzzel,kaarten,solitaire,woordenschat,taal,leren,brein,ontspannen,offline,kaartspel
```

**Support URL**

```text
https://ian-te.github.io/words-solitaire/nl/support/
```

**Marketing URL**

```text
https://ian-te.github.io/words-solitaire/nl/
```

**Privacy Policy URL**

```text
https://ian-te.github.io/words-solitaire/nl/privacy/
```

## Same for every language

**Copyright**

```text
2026 Ian Te
```

**Category**: GAMES (GAMES_WORD, GAMES_CARD)

**App Review Information → Notes**

```text
Word Patience is an offline, single-player card game with words. There is no sign-in, no account, no network use, no ads and no in-app purchases; it collects no data.

How to play: coloured cards are categories. Drag one into a free slot at the top, then drag the word cards that belong to it into that slot (or tap a card and then tap its destination). Words of the same category can be stacked in the columns; any card may go into an empty column. Tap the deck (bottom left) to turn over the next card. Hint shows a good move; Undo takes a move back; both are unlimited.

Settings (from the menu) change the interface language (English, Russian, Dutch), the language of the words, an optional move limit and timer, and the theme. The emoji pictures on the cards are Twemoji, used under CC BY 4.0 (credited on the website).
```

**Contact Information**: from the secrets BETA_CONTACT_* when they are set, otherwise typed on the website.
