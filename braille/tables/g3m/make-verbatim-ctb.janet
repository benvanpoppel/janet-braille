# braille/tables/g3m/make-verbatim-ctb.janet - write en-g3m-verbatim.ctb, the
# verbatim table's liblouis twin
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

# Write the liblouis twin of braille/tables/g3m-verbatim.janet: G3M's verbatim
# layer (letters, dot-7 capitals, dot-8 digits, §2's punctuation and
# symbols; no contractions, no indicators), from the same definitions.
#
#   janet braille/tables/g3m/make-verbatim-ctb.janet OUT.ctb

(import ../../../braille :as b)
(import ./signs :as s)
(import ../g3m-verbatim :as v)

(def [_ out] (dyn :args))
(def f (file/open (or out "en-g3m-verbatim.ctb") :w))
(defn line [& xs] (file/write f (string ;xs "\r\n")))

(each l (string/split "\n" ``# liblouis: English G3M verbatim layer, 8-dot, computer braille
#
# Copyright (c) 2026 by Ben van Poppel <benvanpoppel@gmail.com>
#
#  This file is part of liblouis.
#
#  liblouis is free software: you can redistribute it and/or modify it
#  under the terms of the GNU Lesser General Public License as
#  published by the Free Software Foundation, either version 2.1 of the
#  License, or (at your option) any later version.
#
#  liblouis is distributed in the hope that it will be useful, but
#  WITHOUT ANY WARRANTY; without even the implied warranty of
#  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU
#  Lesser General Public License for more details.
#
#  You should have received a copy of the GNU Lesser General Public
#  License along with liblouis. If not, see
#  <http://www.gnu.org/licenses/>.

# G3M's verbatim layer: every character as G3M (en-g3m.ctb) writes it
# on its own, with no contractions and no indicators, for typing and
# reading source code, web addresses and the like. One cell for each
# character, but for a few non-ASCII signs: letters
# a-z as in grade 1, capitals with dot 7, digits a-j with dot 8,
# punctuation and symbols as in G3M. ? is plain ⠦ only after a letter or
# digit and takes dot 8 elsewhere, since ⠦ is also “.
#
# Generated from janet-braille's braille/tables/g3m-verbatim.janet by
# braille/tables/g3m/make-verbatim-ctb.janet; change that, not this.

#-name: English G3M verbatim layer, 8-dot
#-index-name: English, computer braille, G3M verbatim layer, 8-dot
#-display-name: English 8-dot G3M verbatim braille

#+language: en
#+type: computer
#+contraction: no
#+dots: 8
#+system: g3m
#+direction: both

include unicode.dis
include spaces.uti
``) (line l))

(line "# Letters; capitals are the letter with dot 7")
(each c (sort (keys v/letters))
  (line "lowercase " c " " (v/letters c)))
(each c (sort (keys v/capitals))
  (line "uppercase " c " " (v/capitals c)))
(line "")
(line "# Digits: a-j with dot 8, no number sign")
(each c (sort (keys v/digits))
  (line "digit " c " " (v/digits c)))
(line "")

# The ASCII cells, as v/ascii-shaped? reckons them
(def ascii-cells
  (tabseq [m :in [v/letters v/capitals v/digits v/symbols]
           [c d] :pairs m :when (< (first c) 128)]
    (first (string/split "-" d)) true))
(defn ascii-shaped? [d] (all ascii-cells (string/split "-" d)))
(defn esc [c] (if (= c "\\") "\\\\" c))

(line "# Punctuation and symbols")
(line "punctuation ? 236")
(line "match - ? %[a#] 2368")
(line "match ^|!%[a#] ? - 2368")
(line "nofor always ? 2368")
(def seen @{"?" true})
(each [kind c d] s/characters
  (unless (or (seen c) (v/letters c) (= d "0") (= c "“"))
    (put seen c true)
    (if (and (>= (first c) 128) (ascii-shaped? d))
      # its braille is ASCII's (— is --): forward only, so -- reads back
      (line "noback always " c " " d)
      (line (string kind) " " (esc c) " " d))))
(line "# “ is ⠦ too: ⠦ starting a word reads back as “, since ? there is 2368")
(line "noback always “ 236")
(line "nofor begword “ 236")
(file/close f)
(eprint "wrote " (or out "en-g3m-verbatim.ctb"))
