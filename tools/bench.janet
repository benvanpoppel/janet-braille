# tools/bench.janet - time a table forward and back on a corpus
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

# usage: janet tools/bench.janet TABLE.janet CORPUS
(import ../braille :as b)
(def [_ path corpus] (dyn :args))
(def t0 (os/clock))
(def t (b/load-table path))
(def built (- (os/clock) t0))
(def lines (filter |(not (empty? $)) (string/split "\n" (slurp corpus))))
(def t1 (os/clock))
(def outs (map |((b/translate t $) :braille) lines))
(def fwd (- (os/clock) t1))
(def t2 (os/clock))
(each o outs (b/back-translate t o))
(def back (- (os/clock) t2))
(printf "%s: loaded in %.0f ms; %.1f ms per line forward, %.1f back (%d lines, %d chars on average)"
        path (* 1000 built) (* 1000 (/ fwd (length lines))) (* 1000 (/ back (length lines)))
        (length lines) (div (sum (map length lines)) (length lines)))
