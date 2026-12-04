# test/test-ueb.janet - tests: UEB grade 2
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

# UEB grade 2: cases for each placement rule, checked both ways.
# Braille from the Rules of UEB and checked against liblouis.
(import ../braille :as b)
(def t (b/load-table "braille/tables/ueb-g2.janet"))

(def cases
  [# accented and modified letters (§4.2, §4.3, §4.6)
   ["café" "⠉⠁⠋⠘⠌⠑"] ["Øresund" "⠠⠈⠡⠕⠗⠑⠎⠥⠝⠙"] ["Straße" "⠠⠌⠗⠁⠨⠮⠑"]
   ["Łodz" "⠠⠈⠡⠇⠕⠙⠵"] ["ædile" "⠁⠘⠖⠑⠙⠊⠇⠑"]
   # be- as a syllable before a consonant pair; bed- compounds are not
   ["befriending" "⠆⠋⠗⠊⠢⠙⠬"] ["begrudge" "⠆⠛⠗⠥⠙⠛⠑"] ["bedroom" "⠃⠫⠗⠕⠕⠍"]
   ["bedraggled" "⠆⠙⠗⠁⠶⠇⠫"] ["bethel" "⠃⠑⠮⠇"]
   # wordsigns standing alone, and not
   ["but" "⠃"] ["but." "⠃⠲"] ["but's" "⠃⠄⠎"] ["so-called" "⠎⠤⠉⠁⠇⠇⠫"] ["butter" "⠃⠥⠞⠞⠻"]
   ["it's" "⠭⠄⠎"] ["x-ray" "⠰⠭⠤⠗⠁⠽"] ["x" "⠰⠭"] ["a" "⠁"] ["I" "⠠⠊"]
   # lower wordsigns and their contact rule
   ["was" "⠴"] ["was." "⠺⠁⠎⠲"] ["(was)" "⠐⠣⠴⠐⠜"] ["in-law" "⠔⠤⠇⠁⠺"] ["was-it" "⠺⠁⠎⠤⠭"]
   ["in," "⠊⠝⠂"] ["enough's" "⠢⠄⠎"] ["his own" "⠦⠀⠪⠝"]
   # strong contractions and groupsigns
   ["the" "⠮"] ["other" "⠕⠮⠗"] ["thence" "⠹⠰⠑"] ["asthma" "⠁⠎⠹⠍⠁"] ["suggestion" "⠎⠥⠶⠑⠎⠰⠝"]
   ["shade" "⠩⠁⠙⠑"] ["thing" "⠹⠬"] ["ingot" "⠔⠛⠕⠞"]
   # lower groupsigns
   ["year" "⠽⠑⠜"] ["effort" "⠑⠋⠿⠞"] ["read" "⠗⠂⠙"] ["business" "⠃⠥⠎⠊⠰⠎"]
   ["become" "⠆⠉⠕⠍⠑"] ["best" "⠃⠑⠌"] ["benefit" "⠃⠢⠑⠋⠊⠞"] ["being" "⠆⠬"] ["bestow" "⠆⠌⠪"]
   ["control" "⠒⠞⠗⠕⠇"] ["display" "⠲⠏⠇⠁⠽"] ["dish" "⠙⠊⠩"] ["dishonest" "⠲⠓⠐⠕⠌"]
   # initial- and final-letter contractions
   ["someone" "⠐⠎⠐⠕"] ["toner" "⠞⠕⠝⠻"] ["gathered" "⠛⠁⠮⠗⠫"] ["named" "⠐⠝⠙"]
   ["wherever" "⠱⠻⠐⠑"] ["severe" "⠎⠑⠧⠻⠑"] ["believer" "⠆⠇⠊⠑⠧⠻"] ["clever" "⠉⠇⠐⠑"] ["ornament" "⠕⠗⠝⠁⠰⠞"] ["lessen" "⠇⠑⠎⠎⠢"]
   # shortforms, alone and in longer words
   ["about" "⠁⠃"] ["friends" "⠋⠗⠎"] ["quickly" "⠟⠅⠇⠽"] ["received" "⠗⠉⠧⠙"]
   ["wouldn't" "⠺⠙⠝⠄⠞"] ["shoulder" "⠩⠳⠇⠙⠻"] ["blinded" "⠃⠇⠔⠙⠫"] ["all" "⠁⠇⠇"] ["well" "⠺⠑⠇⠇"]
   # grade 1 indicator for letters that look like contractions
   ["st" "⠎⠞"] ["ed" "⠫"] ["cd" "⠰⠉⠙"] ["sch" "⠎⠉⠓"] [":hello" "⠰⠒⠓⠑⠇⠇⠕"]
   # numbers
   ["123" "⠼⠁⠃⠉"] ["3.5" "⠼⠉⠲⠑"] ["10,000" "⠼⠁⠚⠂⠚⠚⠚"] ["15th" "⠼⠁⠑⠞⠓"] ["3a" "⠼⠉⠰⠁"]
   # capitals
   ["The" "⠠⠮"] ["WORLD" "⠠⠠⠸⠺"] ["CDs" "⠠⠠⠉⠙⠠⠄⠎"] ["macOS" "⠍⠁⠉⠠⠠⠕⠎"]
   ["THE END NOW" "⠠⠠⠠⠮⠀⠢⠙⠀⠝⠪⠠⠄"] ["His" "⠠⠦"] ["Was" "⠠⠴"]
   # punctuation and quotes
   ["\"Hi!\"" "⠦⠠⠓⠊⠖⠴"] ["‘hi’" "⠠⠦⠓⠊⠠⠴"] ["it,’" "⠭⠂⠠⠴"] ["a/b" "⠁⠸⠌⠃"] ["50%" "⠼⠑⠚⠨⠴"]
   ["café" "⠉⠁⠋⠘⠌⠑"]])

# Forward only: a no-break space reads back as a plain space, and a
# two-letter shortform ending a longer word reads back as its letters
# (fr), since braille alone can't tell it from plain letters.
(def forward-only
  [# a shortform ending a word may take s
   ["befriends" "⠆⠋⠗⠎"] ["girlfriends" "⠛⠊⠗⠇⠋⠗⠎"]
   # a no-break space is a blank (it reads back as a space)
   ["a\u00A0b" "⠁⠀⠰⠃"] ["the\u00A0end\u00A0" "⠮⠀⠢⠙⠀"]])

(var failures 0)
(each [print-text braille] forward-only
  (def got ((b/translate t print-text) :braille))
  (unless (= got braille)
    (++ failures) (eprintf "forward %s: want %s got %s" print-text braille got)))
(each [print-text braille] cases
  (def got ((b/translate t print-text) :braille))
  (def back ((b/back-translate t braille) :text))
  (def plain |(string/replace-all "’" "'" (string/replace-all "‘" "'" $)))
  (unless (= got braille)
    (++ failures) (eprintf "forward %s: want %s got %s" print-text braille got))
  (unless (= (plain back) (plain print-text))
    (++ failures) (eprintf "back %s: got %s" braille back)))
(if (zero? failures)
  (printf "ueb: %d cases passed both ways" (+ (length cases) (length forward-only)))
  (do (eprint failures " failed") (os/exit 1)))
