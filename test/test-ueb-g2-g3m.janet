# test/test-ueb-g2-g3m.janet - tests: UEB grade 2 with G3M's
# characters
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

# UEB grade 2 with G3M's characters: UEB's contractions, G3M's capitals,
# digits, punctuation and symbols. Checked both ways.
(import ../braille :as b)
(def t (b/load-table "braille/tables/ueb-g2-g3m.janet"))

(def cases
  [# UEB's contractions, dot-7 capitals
   ["The cat sat on the mat." "⡮⠀⠉⠁⠞⠀⠎⠁⠞⠀⠕⠝⠀⠮⠀⠍⠁⠞⠲"]
   ["Enough and Enter" "⡢⠀⠯⠀⡢⠞⠻"]
   # a capital word spelt out; a capital phrase
   ["THE BIG CAT sat, and WHAT happened?" "⠠⠠⠮⠀⠃⠊⠛⠀⠉⠁⠞⠠⠄⠀⠎⠁⠞⠂⠀⠯⠀⡺⡓⡁⡞⠀⠓⠁⠏⠏⠢⠫⠦"]
   ["McDonald and iPhone" "⡍⠉⡙⠕⠝⠁⠇⠙⠀⠯⠀⠊⡏⠓⠐⠕"]
   # dot-8 digits; G3M's symbols
   ["(2024) cost $5 & more." "⢆⢃⢚⢃⢙⡰⠀⠉⠕⠌⠀⣙⢑⠀⣯⠀⠍⠲"]
   ["Email Ben@example.com" "⡑⠍⠁⠊⠇⠀⡃⠢⣁⠑⠭⠁⠍⠏⠇⠑⢲⠉⠕⠍"]
   # G3M's curly double quotes, ⣆ and ⣰
   ["“Why?” he asked." "⣆⡱⠽⠦⣰⠀⠓⠑⠀⠁⠎⠅⠫⠲"]
   # dot 8 where a mark could be misread
   ["a;b, x . y, wow ! no, a:b, x?y" "⠁⠠⠆⠃⠂⠀⠰⠭⠀⢲⠀⠰⠽⠂⠀⠺⠪⠀⢖⠀⠝⠕⠂⠀⠁⢒⠃⠂⠀⠭⢦⠽"]
   ["at 5:15, 2,000 men" "⠁⠞⠀⢑⢒⢁⢑⠂⠀⢃⢂⢚⢚⢚⠀⠍⠢"]
   ["Enough > less, 3>2" "⡢⠀⠠⡢⠀⠇⠑⠎⠎⠂⠀⢉⡢⢃"]
   # quotes: " is ⠶, with dot 8 unless it opens or closes a quote
   ["He said \"Hello.\" and \"yes\"!" "⡓⠑⠀⠎⠙⠀⠶⡓⠑⠇⠇⠕⠲⠶⠀⠯⠀⠶⠽⠑⠎⠶⠖"]
   ["(var p \"\") (f \" \")" "⢆⠧⠜⠀⠰⠏⠀⢶⢶⡰⠀⢆⠰⠋⠀⢶⠀⢶⡰"]
   ["(import ./settings) (ed :display)" "⢆⠊⠍⠏⠕⠗⠞⠀⢲⣌⠎⠑⠞⠞⠬⠎⡰⠀⢆⠫⠀⢒⠲⠏⠇⠁⠽⡰"]
   ["It’s ‘quoted’ here" "⡭⠄⠎⠀⣄⠟⠥⠕⠞⠫⣠⠀⠐⠓"]])

(def back-only
  # ’ as an apostrophe reads back as '
  {"It’s ‘quoted’ here" "It's ‘quoted’ here"})

(var failures 0)
(each [print-text braille] cases
  (def got ((b/translate t print-text) :braille))
  (def back ((b/back-translate t braille) :text))
  (unless (= got braille)
    (++ failures) (eprintf "forward %s: want %s got %s" print-text braille got))
  (unless (= back (get back-only print-text print-text))
    (++ failures) (eprintf "back %s: got %s" braille back)))
(if (zero? failures)
  (printf "ueb-g2-g3m: %d cases passed both ways" (length cases))
  (do (eprint failures " failed") (os/exit 1)))
