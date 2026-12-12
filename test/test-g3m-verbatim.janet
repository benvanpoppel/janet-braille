# test/test-g3m-verbatim.janet - tests: G3M's verbatim layer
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

# G3M's verbatim layer: one cell per character, both ways.
(import ../braille :as b)
(def t (b/load-table "braille/tables/g3m-verbatim.janet"))

(def cases
  [["Hello, World!" "⡓⠑⠇⠇⠕⠂⠀⡺⠕⠗⠇⠙⠖"]
   ["https://example.com/a?b=1&c=2" "⠓⠞⠞⠏⠎⠒⣌⣌⠑⠭⠁⠍⠏⠇⠑⠲⠉⠕⠍⣌⠁⢦⠃⣶⢁⣯⠉⣶⢃"]
   ["if (x > 5) { y[i] = \"z\"; }" "⠊⠋⠀⢆⠭⠀⡢⠀⢑⡰⠀⣏⠀⠽⣦⠊⣴⠀⣶⠀⠶⠵⠶⠆⠀⣹"]
   ["Ben_van-Poppel@gmail.com" "⡃⠑⠝⣤⠧⠁⠝⠤⡏⠕⠏⠏⠑⠇⣁⠛⠍⠁⠊⠇⠲⠉⠕⠍"]
   # nothing contracts: and, the, ing, -ation
   ["and the singing nation" "⠁⠝⠙⠀⠞⠓⠑⠀⠎⠊⠝⠛⠊⠝⠛⠀⠝⠁⠞⠊⠕⠝"]
   # ? is plain only after a letter or digit, and not before one; the
   # curly quotes are ⣆ and ⣰
   ["“Hi?” a?b x ? y (q?) x?1" "⣆⡓⠊⠦⣰⠀⠁⢦⠃⠀⠭⠀⢦⠀⠽⠀⢆⠟⠦⡰⠀⠭⢦⢁"]
   ["regex (?:a|b)?" "⠗⠑⠛⠑⠭⠀⢆⢦⠒⠁⣸⠃⡰⢦"]
   ["--“there” “_You_”" "⠤⠤⣆⠞⠓⠑⠗⠑⣰⠀⣆⣤⡽⠕⠥⣤⣰"]])

(var failures 0)
(defn check [what got want]
  (unless (= got want) (++ failures) (eprintf "%s: want %j got %j" what want got)))
(each [print-text braille] cases
  (check (string "forward " print-text) ((b/translate t print-text) :braille) braille)
  (check (string "back " braille) ((b/back-translate t braille) :text) print-text))
# Every printable ASCII character, one cell each, and back.
(def ascii (string/from-bytes ;(range 33 127)))
(def br ((b/translate t ascii) :braille))
(check "one cell per ASCII character" (length (b/cells/utf8-decode br)) (length ascii))
(check "ASCII back" ((b/back-translate t br) :text) ascii)
# — is two hyphens' cells: it reads back as --, so code reads back exactly.
(check "— forward" ((b/translate t "a—b") :braille) "⠁⠤⠤⠃")
(check "-- back" ((b/back-translate t "⠁⠤⠤⠃") :text) "a--b")
(if (zero? failures)
  (printf "g3m-verbatim: %d cases and ASCII passed both ways" (length cases))
  (do (eprint failures " failed") (os/exit 1)))
