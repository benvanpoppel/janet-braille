# braille/unicode.janet - the extent of an emoji or other sequence typed
# as one character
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

# Characters a table has no braille for, shown as a mark, left out or
# in compact form (translate's {:unhandled ...} mode): how far one
# reaches. An emoji with a skin tone, a flag's two letters, people
# joined into a family are one. (Their names are an editor's business:
# Dot's describe-char reads them from the system's Unicode lists.)

(import ./cells)

# ------------------------------------------------------------------
# One character as typed

(defn- joins-previous?
  "Does code point cp belong to the character before it? Variation
  selectors (U+FE0E, U+FE0F ...), skin tones, the keycap's U+20E3, and
  the tag characters of a subdivision flag."
  [cp]
  (or (<= 0xFE00 cp 0xFE0F) (<= 0xE0100 cp 0xE01EF)
      (<= 0x1F3FB cp 0x1F3FF) (= cp 0x20E3) (<= 0xE0020 cp 0xE007F)))

(defn- regional? [cp] (<= 0x1F1E6 cp 0x1F1FF))

(defn invisible?
  "Is cp something that only changes the character before it, with
  nothing to show of its own: a variation selector, a skin tone, a
  joiner (U+200D), a tag character?"
  [cp]
  (or (joins-previous? cp) (= cp 0x200D)))

(defn cluster-end
  "Where the character starting at index i of cps (code points) ends,
  taken as a reader takes it: an emoji with its skin tone or variation
  selector, people joined by U+200D, a flag's two regional letters or
  its tag characters. Exclusive."
  [cps i]
  (def n (length cps))
  (var e (inc i))
  (when (and (regional? (in cps i)) (< e n) (regional? (in cps e)))
    (++ e))
  (var more true)
  (while (and more (< e n))
    (def cp (in cps e))
    (cond
      (joins-previous? cp) (++ e)
      (and (= cp 0x200D) (< (inc e) n)) (+= e 2)
      (set more false)))
  e)
