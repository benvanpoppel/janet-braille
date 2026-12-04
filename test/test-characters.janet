# test/test-characters.janet - tests: every table takes any character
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

# Every character of Latin-1 and Latin Extended-A, the common spaces and
# punctuation beyond them, and a few from far off (CJK, emoji), through
# every table both ways: each line must translate, and read back, without
# an error and in reasonable time. A rule that matched part of a
# character once made translation loop for ever on a no-break space.
(import ../braille :as b)

(def tables ["g3m" "g3m-flat" "g3m-verbatim" "ueb-g2" "ueb-g2-g3m"])
(def limit 10)   # seconds a line may take, both ways

(def cps (array/concat (range 0x20 0x7F) (range 0xA0 0x180)
                       [0x2002 0x2003 0x2009 0x2010 0x2013 0x2014 0x2018 0x2019
                        0x201C 0x201D 0x2026 0x20AC 0x2122 0x4E2D 0x1F600]))

# Lines: each character alone, and inside a word, with spaces around.
(def lines @[])
(each c cps
  (def ch (b/cells/utf8-encode [c]))
  (array/push lines ch (string "a" ch "b") (string "word " ch " word")))

(var failures 0)
(each name tables
  (def t (b/load-table (string "braille/tables/" name ".janet")))
  (each l lines
    (def t0 (os/clock))
    (def [ok res] (protect (let [br ((b/translate t l) :braille)]
                             [br ((b/back-translate t br) :text)])))
    (def took (- (os/clock) t0))
    (cond
      (not ok) (do (++ failures) (eprintf "%s: %j: %s" name l res))
      (> took limit) (do (++ failures) (eprintf "%s: %j took %.1f s" name l took)))))
(if (zero? failures)
  (printf "characters: %d lines through %d tables, both ways" (length lines) (length tables))
  (do (eprint failures " failed") (os/exit 1)))
