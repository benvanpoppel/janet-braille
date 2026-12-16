# test/test-unicode.janet - tests: characters a table has no braille
# for, as a mark, left out, or in compact form
#
# This file is part of janet-braille.
#
# janet-braille is free software; you are free to copy and/or modify
# it under the terms of the GNU General Public License (GPL) as
# published by the Free Software Foundation - version 3 or, at your
# option, any later version.
#
# janet-braille is distributed in the hope that it will be useful, but
# without any warranty; without even the implied warranty of
# merchantability or fitness for a particular purpose. See the file
# COPYING for further details.

(import ../braille :as b)
(import ../braille/cells)

(var failures 0)
(var n 0)
(defn check [what got want]
  (++ n)
  (unless (deep= got want)
    (++ failures)
    (eprintf "%s: want %j got %j" what want got)))

(def t (b/load-table "braille/tables/g3m.janet"))
(defn tr [text &opt mode]
  ((b/translate t text nil (if mode [{:unhandled mode}] [])) :braille))

# Characters written as escapes here: some are invisible.
(def party "go \U01f389 now")
(def zwj "\u200d")
(def vs16 "\ufe0f")

# The modes
(check "no mode: the table's escape" (tr party) (tr party :code))
(check "mark: the full cell, once" (length (string/find-all "⣿" (tr party :mark))) 1)
(check "omit: nothing" (truthy? (string/find "⣿" (tr party :omit))) false)
(check "compact: ⢥ and the value's bytes" (truthy? (string/find "⠀⢥⠁⣳⢉⠀" (tr party :compact))) true)
(check "compact, always three bytes: a zero byte is a blank cell"
       (truthy? (string/find "⢥⠀⠀⣩" (tr "caf\u00e9" :compact))) true)

# A sequence typed as one character is one mark
(each [what s] [["skin tone" "\U01f44d\U01f3fd"]
                ["flag" "\U01f1e6\U01f1fa"]
                ["family" (string "\U01f468" zwj "\U01f469" zwj "\U01f467")]
                ["subdivision flag" "\U01f3f4\U0e0067\U0e0062\U0e0073\U0e0063\U0e0074\U0e007f"]]
  (check (string what ", one mark") (tr (string "a " s " b") :mark) (tr "a \U01f389 b" :mark)))
(check "a keycap whose character the table writes is that character"
       (tr (string "a #" vs16 "\u20e3 b") :mark) (tr "a # b"))
(check "a selector after a character the table writes leaves no mark"
       (tr (string "\u00a9" vs16) :mark) (tr "\u00a9"))
(check "text without such characters is as it was"
       (tr "The quick brown fox, \u201cquoted\u201d \u2013 3.14" :mark)
       (tr "The quick brown fox, \u201cquoted\u201d \u2013 3.14"))

(if (zero? failures)
  (printf "unicode: %d cases passed" n)
  (do (eprint failures " failed") (os/exit 1)))
