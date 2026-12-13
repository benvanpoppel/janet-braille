# braille/tables/g3m/able-vowels.janet - the short forms that drop the a
# or i of -able, -ible and their forms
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

# Which short forms (signs/able-stems) take -able, -ably, -ability,
# -abilities, or the same with i, and with which vowel: each stem, and
# "a", "i" or "ai". able-rules in g3m.janet makes rules only for these
# (dependable ⠙⠏⠘), not for every short form: most (abovea, todaya)
# begin no word, and each rule costs time.
#
# Made from the word lists (braille/data/words-en-au.tsv, the test
# corpora and test data): every short form whose stem with a or i comes
# before ble, bly or bilit somewhere in them. Edit by hand: a short
# form added here (it must be in signs/able-stems) contracts before
# -able or -ible with the vowel given.

(def able-vowels
  {"achiev" "a" "acquir" "a" "act" "ai" "agree" "a" "allow" "a"
   "answer" "a" "approach" "a" "attribut" "a" "avoid" "a" "back" "a"
   "bear" "a" "believ" "a" "book" "a" "break" "a" "build" "a" "certain" "a"
   "check" "a" "clar" "a" "clos" "a" "conceiv" "a" "consider" "a"
   "controll" "a" "copi" "a" "copy" "a" "deceiv" "a" "decid" "a"
   "defin" "a" "depend" "a" "determin" "a" "develop" "a" "down" "a"
   "ever" "a" "exact" "a" "expect" "a" "favor" "a" "figur" "a" "find" "a"
   "firm" "a" "forc" "i" "get" "a" "gett" "a" "giv" "a" "govern" "a"
   "gramm" "a" "hom" "a" "issu" "a" "knowledg" "a" "learn" "a" "leav" "a"
   "liv" "a" "lov" "ai" "mak" "a" "member" "a" "mov" "a" "nam" "a"
   "new" "a" "nic" "a" "not" "a" "order" "a" "over" "a" "part" "i"
   "perceiv" "a" "person" "a" "plac" "a" "present" "a" "press" "i"
   "prevent" "a" "prov" "a" "question" "a" "rang" "i" "reach" "a"
   "read" "a" "reason" "a" "receiv" "a" "record" "a" "refer" "a"
   "report" "a" "search" "a" "sign" "a" "siz" "a" "speak" "a" "stopp" "a"
   "suggest" "i" "tak" "a" "think" "a" "tim" "a" "valu" "a" "view" "a"
   "walk" "a" "watch" "a" "wear" "a" "work" "a" "writ" "a"})
