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
- Shared back-translation bugs: didn't -> did', I've -> I'very.
- **No-sequencing variant** (braille/tables/g3m-flat.janet, experimental): no sign
  joins another word; is, at, an written out; lower word signs only with
  daylight. prose-held 98.8% exact against 96.6%, +13% cells. Built by
  g3m.janet's `make-table :sequencing false`, so it keeps up with G3M.
- Profile back-translation by search; it is slow (deferred).
- Word index for full G3M: a chunk may be two joined words that read
  the same as one rare word (in a, ina), so the index is off where words
  join. It could offer its word to the search as one candidate instead.
- Back-search of an unreadable chunk inside a capital phrase (an
  accented or broken character) searches to its limit: 68 s for one
  line of prose-held. Give up sooner on a chunk with a cell no piece
  starts with.
