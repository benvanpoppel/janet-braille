# Data

`words-en-au.tsv`: Australian English words with a cost each (0 for the
commonest), for back-translation by search to prefer real words where
the braille allows several readings. It is the G3M table's default
(`:lexicon-file`); `b/use-lexicon`, the command's `-w` or the
`BRAILLE_WORDS` environment variable set another.

It is made from SCOWL / the English Speller Database
(https://github.com/en-wl/wordlist) by `make-words.py`, which says how
the costs are given. The copyright notices it carries are at the top of
the file; the list may be copied and redistributed under them.

A word list of your own can be words alone, one a line, most common
first, or `word<TAB>cost` lines; lines starting with # are skipped.

`UnicodeData.txt` and `emoji-test.txt`: Unicode's own lists of every
character's name and of every emoji and emoji sequence (Unicode and
Emoji 18.0; https://www.unicode.org/Public/), for `braille/unicode`:
what a character is called, for an editor's describe-char. They are
searched only when a name is asked for, never as a table loads or
translates. Copyright © 1991-2026 Unicode, Inc.; they may be copied and
redistributed under the Unicode License v3, in `UNICODE-LICENSE.txt`
here (also https://www.unicode.org/license.txt).
