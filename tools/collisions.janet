# tools/collisions.janet - words a table writes the same way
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

# Words a table writes the same way: braille that can't be read back
# without knowing which word is meant. usage: TABLE WORDLIST
(import ../braille :as b)
(def [_ path words] (dyn :args))
(def t (b/load-table path))
(def by @{})
(each w (filter |(not (empty? $)) (string/split "\n" (slurp words)))
  (def br ((b/translate t w) :braille))
  (array/push (or (by br) (do (def a @[]) (put by br a) a)) w))
(def groups (sort (filter |(> (length $) 1) (values by)) (fn [a b] (< (string/join a) (string/join b)))))
(each g groups (print ((b/translate t (first g)) :braille) "\t" (string/join g " ")))
(eprintf "%d words, %d written alike in %d groups" (length (string/split "\n" (slurp words))) (sum (map length groups)) (length groups))
