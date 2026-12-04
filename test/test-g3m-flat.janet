# test/test-g3m-flat.janet - tests: G3M without sequencing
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

# The experimental no-sequencing G3M variant: lower word signs only with
# daylight; nothing joins; is, at, an written out. Checked both ways.
(import ../braille :as b)
(def t (b/load-table "braille/tables/g3m-flat.janet"))

(def cases
  [["He was to be in it." "⡈⠦⠀⠴⠀⠖⠀⠆⠀⠔⠀⠭⠲"]
   ["in!" "⠊⠝⠖"] ["Come in!" "⡐⠤⠀⠊⠝⠖"]
   ["were--straw" "⠺⠻⠑⠤⠤⠌⠗⠁⠺"] ["well-to-do" "⠺⠇⠤⠞⠕⠤⠙"]
   ["Wow ! no" "⡺⠕⠺⠀⢖⠀⠈⠝"] ["Wow . no" "⡺⠕⠺⠀⢲⠀⠈⠝"] ["'to'" "⠄⠞⠕⠄"]
   ["It is at an end." "⡭⠀⠊⠎⠀⠁⠞⠀⠁⠝⠀⠢⠙⠲"]])

(var failures 0)
(each [print-text braille] cases
  (def got ((b/translate t print-text) :braille))
  (def back ((b/back-search t braille) :text))
  (unless (= got braille)
    (++ failures) (eprintf "forward %s: want %s got %s" print-text braille got))
  (unless (= back print-text)
    (++ failures) (eprintf "back %s: got %s" braille back)))
(if (zero? failures)
  (printf "g3m-flat: %d cases passed both ways" (length cases))
  (do (eprint failures " failed") (os/exit 1)))
