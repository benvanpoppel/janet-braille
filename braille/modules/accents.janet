# braille/modules/accents.janet - accented and modified Latin letters,
# as UEB writes them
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

# Accented and other modified Latin letters, as UEB writes them
# (Rules of Unified English Braille, 3rd edition 2024, §4.2, §4.3,
# §4.6): a modifier, then the plain letter. Tables that have no way of
# their own to write them can take these.
#
#   (accents/chars letters)  -> character -> dots, for b/char-map
#
# letters maps "a" ... "z" to the table's dots for them. Only lower case
# is given: a table that folds case writes capitals its own way (UEB's
# capital indicator, or G3M's dot 7, goes on the first cell, before the
# modifier, as UEB §8 has it).

(def modifiers
  "UEB's modifiers, by name, as dots."
  {:acute "45-34" :grave "45-16" :circumflex "45-146" :diaeresis "45-25"
   :tilde "45-12456" :caron "45-346" :ring "45-1246" :cedilla "45-12346"
   :breve "4-346" :macron "4-36" :solidus "4-16" :stroke "4-25"
   # UEB has no double acute: its first transcriber-defined modifier
   # (§4.2), which a transcriber's note should explain.
   :double-acute "45-56-2"})

(def letters-with-modifiers
  "Each modified letter: its modifier and its plain letter. From
  Unicode's decompositions, for Latin-1 and Latin Extended-A."
  {"à" [:grave "a"] "á" [:acute "a"] "â" [:circumflex "a"] "ã" [:tilde "a"]
   "ä" [:diaeresis "a"] "å" [:ring "a"] "ç" [:cedilla "c"] "è" [:grave "e"]
   "é" [:acute "e"] "ê" [:circumflex "e"] "ë" [:diaeresis "e"]
   "ì" [:grave "i"] "í" [:acute "i"] "î" [:circumflex "i"]
   "ï" [:diaeresis "i"] "ñ" [:tilde "n"] "ò" [:grave "o"] "ó" [:acute "o"]
   "ô" [:circumflex "o"] "õ" [:tilde "o"] "ö" [:diaeresis "o"]
   "ù" [:grave "u"] "ú" [:acute "u"] "û" [:circumflex "u"]
   "ü" [:diaeresis "u"] "ý" [:acute "y"] "ÿ" [:diaeresis "y"]
   "ā" [:macron "a"] "ă" [:breve "a"] "ć" [:acute "c"] "ĉ" [:circumflex "c"]
   "č" [:caron "c"] "ď" [:caron "d"] "ē" [:macron "e"] "ĕ" [:breve "e"]
   "ě" [:caron "e"] "ĝ" [:circumflex "g"] "ğ" [:breve "g"]
   "ģ" [:cedilla "g"] "ĥ" [:circumflex "h"] "ĩ" [:tilde "i"]
   "ī" [:macron "i"] "ĭ" [:breve "i"] "ĵ" [:circumflex "j"]
   "ķ" [:cedilla "k"] "ĺ" [:acute "l"] "ļ" [:cedilla "l"] "ľ" [:caron "l"]
   "ń" [:acute "n"] "ņ" [:cedilla "n"] "ň" [:caron "n"] "ō" [:macron "o"]
   "ŏ" [:breve "o"] "ő" [:double-acute "o"] "ŕ" [:acute "r"]
   "ŗ" [:cedilla "r"] "ř" [:caron "r"] "ś" [:acute "s"]
   "ŝ" [:circumflex "s"] "ş" [:cedilla "s"] "š" [:caron "s"]
   "ţ" [:cedilla "t"] "ť" [:caron "t"] "ũ" [:tilde "u"] "ū" [:macron "u"]
   "ŭ" [:breve "u"] "ů" [:ring "u"] "ű" [:double-acute "u"]
   "ŵ" [:circumflex "w"] "ŷ" [:circumflex "y"] "ź" [:acute "z"]
   "ž" [:caron "z"]
   # Letters drawn with a stroke through them: a slash (UEB's solidus
   # overlay) or a level bar (its horizontal stroke).
   "ø" [:solidus "o"] "ł" [:solidus "l"] "đ" [:stroke "d"] "ħ" [:stroke "h"]})

(def ligatures
  "Letters printed joined (§4.3): the two, with the ligature indicator
  between."
  {"æ" ["a" "e"] "œ" ["o" "e"]})

(def others
  "Letters with signs of their own: ß (§4.6)."
  {"ß" "46-2346"})

(defn chars
  "Character -> dots for every letter above, with letters (a map of
  \"a\" ... \"z\" to dots) for the plain letters."
  [letters]
  (def t @{})
  (eachp [c [m l]] letters-with-modifiers
    (put t c (string (modifiers m) "-" (letters l))))
  (eachp [c [a b]] ligatures
    (put t c (string (letters a) "-45-235-" (letters b))))
  (merge-into t others))
