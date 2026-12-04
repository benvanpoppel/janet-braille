# test/test-escape.janet - tests: characters written as an escape,
# read back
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

# Characters a table doesn't define, written as liblouis's escape
# '\xhhhh' (braille/modules/escape) or UEB's own, read back: rule by
# rule, and by search for G3M.
(import ../braille :as b)

(def cases
  [["braille/tables/g3m.janet"
    ["café" "É" "CAFÉ" "naïve" "Zoë said" "中" "😀 ok" "Ő" "the café is open"
     "I like 中文, really." "smile 😀 or not" "Café Zoë"]]
   ["braille/tables/g3m-verbatim.janet" ["x中y" "café" "😀" "É"]]
   ["braille/tables/ueb-g2-g3m.janet" ["café" "Éclair" "x中y" "😀 ok"]]
   ["braille/tables/ueb-g2.janet" ["x中y" "😀" "😀ab" "中ab" "a😀b😀"]]])

(var failures 0)
(var n 0)
(each [path texts] cases
  (def t (b/load-table path))
  (each s texts
    (++ n)
    (def br ((b/translate t s) :braille))
    (def back (if (t :back-by-search) ((b/back-search t br) :text) ((b/back-translate t br) :text)))
    (unless (= back s)
      (++ failures)
      (eprintf "%s: %s -> %s -> %s" path s br back))))
(if (zero? failures)
  (printf "escape: %d cases passed both ways" n)
  (do (eprint failures " failed") (os/exit 1)))
