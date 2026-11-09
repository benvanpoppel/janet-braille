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

- Profile back-translation by search; it is slow (deferred).
