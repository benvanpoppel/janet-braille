# braille/modules/escape.janet - liblouis's escape for characters no
# rule writes, both ways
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

# A character no rule writes, as liblouis writes it: '\xhhhh', its code
# point in hex (four digits at least), each character of that through
# the table's own signs. This module writes it and reads it back, both
# rule by rule and by search, so a table that copies liblouis's escape
# gets its characters back.
#
#   (escape/module dots-of)
#
# dots-of is (fn [c] dots) for the one-character strings ' \ x 0-9 a-f,
# the table's own signs for them. With :capital-dot, that dot on the
# escape's first cell (a capital, in dot-capitals) reads as a capital.

(import ../cells)
(import ../table :as tb)
(import ../grammar :as g)

(def- hex-chars "0123456789abcdef")

(defn- braille-of [dots-of s]
  (cells/utf8-encode (mapcat |(tb/units (dots-of (string/from-bytes $)) :forward) s)))

(defn module
  "The escape for characters no rule writes, both ways (see the top of
  this file). opts: :capital-dot, the dot a capital puts on the first
  cell (0x40, as G3M's dot 7), or nil."
  [dots-of &opt opts]
  (def opts (or opts {}))
  (def open (braille-of dots-of "'\\x"))
  (def close (braille-of dots-of "'"))
  (def cap (opts :capital-dot))
  # The open with the capital's dot on its first cell
  (def cap-open
    (when cap
      (def cps (cells/utf8-decode open))
      (cells/utf8-encode [(bor (in cps 0) cap) ;(slice cps 1)])))
  (def hex-of (tabseq [c :in hex-chars] (braille-of dots-of (string/from-bytes c)) (string/from-bytes c)))
  (defn read-hex
    "The character for the braille between open and close, or nil."
    [inner capital]
    (def cps (cells/utf8-decode inner))
    (when (<= 4 (length cps) 6)
      (def digits (map |(hex-of (cells/utf8-encode [$])) cps))
      (when (all identity digits)
        (def cp (scan-number (string ;digits) 16))
        (when (<= cp 0x10FFFF)
          (cells/utf8-encode [(if capital (g/upper-cp cp) cp)])))))
  (def hex-peg ~(+ ,;(keys hex-of)))
  {:undefined (fn [m]
                (def hex (string/format "'\\x%04x'" (first (cells/utf8-decode (m :match)))))
                (string/join (map |(dots-of (string/from-bytes $)) hex) "-"))
   # Rule by rule. A table whose capitals are a dot folds it off before
   # its rules match, and its hook puts the capital back.
   :back-rules [{:here ~(* ,open (<- (between 4 6 ,hex-peg)) ,close)
                 :when (fn [m] (read-hex (first (m :captures)) false))
                 :to (fn [m] (read-hex (first (m :captures)) false))
                 :tags [:undefined :escape]}]
   # By search: a piece of its own, however many cells it takes.
   :search-pieces-at
   (let [opens (map cells/utf8-decode (if cap-open [open cap-open] [open]))
         close-cps (cells/utf8-decode close)]
     (fn [cps i]
       (def n (length cps))
       (defn at? [xs k] (and (<= (+ k (length xs)) n)
                             (deep= (tuple/slice cps k (+ k (length xs))) (tuple ;xs))))
       (seq [o :in opens
             :when (at? o i)
             len :range [4 7]
             :let [from (+ i (length o))
                   to (+ from len)]
             :when (at? close-cps to)
             :let [c (read-hex (cells/utf8-encode (slice cps from to)) (not= o (first opens)))]
             :when c]
         [(+ (length o) len (length close-cps)) c])))})
