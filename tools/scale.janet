# tools/scale.janet - how the engine scales with the number of rules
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

# How the engine scales with rule count: the UEB sketch plus N made-up
# whole-word rules (random letter strings, so they rarely match).
(import ../braille :as b)
(import ../braille/tables/ueb-g2 :as ueb)
(def n (scan-number (get (dyn :args) 1 "3000")))
(math/seedrandom 1)
(def junk (seq [_ :range [0 n]]
            {:here (string/from-bytes ;(seq [_ :range [0 (+ 3 (math/rng-int (math/rng) 6))]]
                                         (+ 97 (math/rng-int (math/rng) 26))))
             :to "123456" :at :word}))
(def t0 (os/clock))
(def t (b/table :modules [ueb/table] :rules junk))
(def built (- (os/clock) t0))
(def lines (filter |(not (empty? $)) (string/split "\n" (slurp "test/corpus-prose.txt"))))
(def t1 (os/clock))
(each l lines (b/translate t l))
(printf "+%d rules: built in %.0f ms, %.2f ms per line" n (* 1000 built)
        (* 1000 (/ (- (os/clock) t1) (length lines))))
