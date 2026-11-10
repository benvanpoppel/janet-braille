# To do

## UEB grade 2

- **Shortforms inside longer words, back-translation.** A shortform of two
  plain letters reads back as its letters when it isn't at the start of a
  word: ⠆⠋⠗⠎ gives "befrs", not befriends. The same goes for girlfriend(s),
  goodwill, newsletter, hereafter and similar. Fix: accept the shortform
  reading when the whole word is in the word list (`known-word?`), as
  `shortform-word-ok?` already does for a shortform starting a word plus
  a suffix. befriends and girlfriends are in test/test-ueb.janet's
  `forward-only` list; move them to `cases` once this works.
- Underlined text (`_yours_` reads back as `_yrs_`).
- True ambiguities (yrs, todays): probably leave as they are.

## G3M

- **Opening single quote read as AT.** ⠄ before a word reads back as AT
  joined to it ('And -> at And): 28 of 51 failures on prose-held. A
  capital straight after, with no closing quote later, points to a quote.
- Shared back-translation bugs: didn't -> did', I've -> I'very, accented
  letters.
- **No-sequencing variant** (tables/g3m-flat.janet, experimental): no sign
  joins another word; is, at, an written out. prose-held 98.2% exact
  against 96.6%, +13% cells. To do: lower signs only with a space on both
  sides (in! reads into, were-- reads "—, well-to-do reads well-!-do);
  then a proper table or a `sequencing` setting.

- Profile back-translation by search; it is slow (deferred).
