# test/test-emphasis.janet - tests: emphasis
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

# Emphasis (braille/modules/emphasis, G3M §1.4): spans in, indicators
# out, and back again.
(import ../braille :as b)
(def t (b/load-table "braille/tables/g3m.janet"))
(defn span [text word] (let [i (string/find word text)] [i (+ i (length word))]))

(def cases
  # text, emphasised words, braille
  [["the cat is here" ["cat"] "⠮⠀⢸⠉⠁⠞⠀⠊⠎⠀⠐⠓"]
   # a change of emphasis stops sequencing
   ["and the dog" ["the"] "⠯⠀⢸⠮⠀⠙⠕⠛"]
   # four words or more: ⢸⢸ before, ⢸ after the last emphasised character
   ["one two three four, five" ["one two three four"] "⢸⢸⠐⠕⠀⠞⠺⠕⠀⠹⠗⠑⠑⠀⠋⠳⠗⢸⠂⠀⠋⠧"]
   ["one two three four, five" ["one two three four,"] "⢸⢸⠐⠕⠀⠞⠺⠕⠀⠹⠗⠑⠑⠀⠋⠳⠗⠂⢸⠀⠋⠧"]
   ["very good indeed" ["very" "indeed"] "⢸⠧⠀⠛⠙⠀⢸⠔⠙"]
   # emphasis stopping inside a word
   ["outstanding work" ["out"] "⢸⠳⢸⠌⠯⠬⠀⠐⠺"]
   ["The Big Cat" ["Big"] "⡮⠀⢸⡃⠊⠛⠀⡉⠁⠞"]
   # words G3M joins take one indicator between them
   ["will insert the contents of" ["the contents"] "⠺⠀⠔⠎⠻⠞⠀⢸⠮⠒⠞⠢⠞⠎⠀⠷"]
   # a sign that only stands joined isn't used across a change
   ["is the cat" ["the cat"] "⠊⠎⠀⢸⠮⠉⠁⠞"]
   # inside a capital phrase, and across one
   ["THE BIG CAT sat" ["BIG"] "⠠⠠⠮⠀⢸⠃⠊⠛⠀⠉⠁⠞⠠⠄⠀⠎⠁⠞"]
   ["THE BIG CAT sat" ["THE BIG CAT"] "⢸⠠⠠⠮⠃⠊⠛⠀⢸⠉⠁⠞⠠⠄⠀⠎⠁⠞"]])

(var failures 0)
(defn check [what got want]
  (unless (deep= got want) (++ failures) (eprintf "%s: want %j got %j" what want got)))
(each [text words braille] cases
  (def em (map |(span text $) words))
  (check (string "forward " text) ((b/translate t text nil nil em) :braille) braille)
  (def r (b/back-search t braille))
  (check (string "back " braille) (r :text) text)
  (check (string "spans " braille) (map tuple/slice (r :emphasis)) (map tuple/slice em)))
# Through translate-text, both ways, with document positions
(def text "a plain line\nthe cat is here")
(def fwd (b/translate-text t text :emphasis [[17 20]]))
(check "translate-text forward" (fwd :output) "⠁⠀⠏⠇⠁⠔⠀⠇⠔⠑\n⠮⠀⢸⠉⠁⠞⠀⠊⠎⠀⠐⠓")
(def bk (b/translate-text t (fwd :output) :back true))
(check "translate-text back" (bk :output) text)
(check "translate-text spans" (map tuple/slice (bk :emphasis)) @[[17 20]])
(if (zero? failures)
  (printf "emphasis: %d cases passed both ways" (length cases))
  (do (eprint failures " failed") (os/exit 1)))
