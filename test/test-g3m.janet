# test/test-g3m.janet - tests: G3M, forward and by search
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

# G3M: the reference's worked examples (§3), and the corrections made
# to v0.90, as the table writes them.
(import ../braille :as b)
(def t (b/load-table "braille/tables/g3m.janet"))
(var failures 0)
(defn cases [file]
  (filter |(not (or (empty? $) (string/has-prefix? "#" $)))
          (string/split "\n" (slurp file))))
(def all-cases (array/concat @[] (cases "test/data/g3m-examples.txt")
                             (cases "test/data/g3m-corrections.txt")))
(each line all-cases
  (def [p want] (string/split "\t" line))
  (def got ((b/translate t p) :braille))
  (unless (= got want) (++ failures) (eprintf "%s: want %s got %s" p want got)))
# Back-translation by search, with the table's own word list: the
# natural reading wins where the braille allows several (§3.3b; see
# braille/tables/g3m/NOTES.md).
(def back-cases
  ["lovable" "one of them" "she; for" "you'd better" "Lizzy is not a bit"
   "THE BIG CAT sat" "O" "Q" "Xylophone" "Became" "and I am glad to find"
   "You are over-scrupulous, surely." "“Do you not want to know who has taken it?” cried his wife."
   "and some of his servants are to be in the house by the end of next week."
   "A SCANDAL IN BOHEMIA" "AUSTRALIA'S FAVOURITE!" "SEE JULIA." "“THE BIG CAT,” she said."
   "Mr. Smith and the gh sound"
   # Titles: no letter sign where nothing else reads them, and kept where it does
   "Mrs Smith" "Ms Smith" "Mx Smith" "St Paul" "Mr's hat" "Dr Smith" "Fr Brown" "Lt Col"
   "MRS SMITH WENT" "Dr Smith" "Dr's" "dure" "Dure"
   # Braille quoted verbatim, between full cells
   "see ⠞⠁⠃ here" "A ⡍⠗ b" "“⠞⠁⠘⠱⠲” came through" "x⠁y" "the cells ⠀⠿⠀ and"
   "THE BIG ⠃ CAT" "(⠁⠃)" "Mrs ⠍⠗⠎, Dr ⡙⠗." "# and ⠁" "⠁" "HE SAID ⣰⢀⡂⠠⠠⠄ OK"
   # Signs that could also be a word and an apostrophe (could')
   "watchlist" "pause" "caution" "head" "ahead" "shithead" "bighead" "childhood" "likelihood" "I am" "so I am." "I am happy" "created" "creation" "create" "latent" "concatenate" "statement" "latest" "evaluate" "evaluates" "nonexistent" "nonsense" "nonagon" "precision" "concision" "sward" "warden" "backward" "suppressed" "singular" "trembled" "useful" "precisely" "surely" "measurement" "romantic" "advantage" "as he said" "as I" "As they" "such as we" "as those" "that its owner" "needle" "needles" "needless" "tissue" "reissue" "device" "devices" "Device" "devoice" "couldn't" "haven't" "hadn't" "shan't" "I haven't been" "didn't" "doesn't" "mightn't" "mustn't" "needn't" "shouldn't" "wouldn't"
   "Couldn't" "I couldn't go." "He didn't, but she won't." "the dogs' bowls"
   # Letters after a digit are written out, so each reads as itself
   "g3m" "g3more" "3m" "3more" "3b" "3but" "x3y" "mp3s" "4x4" "4chan" "2nd" "3rd" "1st" "5th"
   "b2b" "10km" "h2o" "fish2" "fish2more" "3 more" "the 3 of us"
   # Words that start with an apostrophe, not AT joined to the next
   "'tis" "'twas" "'em" "at this" "at the"])
(each p back-cases
  (def braille ((b/translate t p) :braille))
  (def got ((b/back-search t braille) :text))
  (unless (= got p) (++ failures) (eprintf "back %s: got %s" p got)))

# A spellchecker in place of the word list: its words win
(defn back-with [known? braille]
  (b/use-lexicon (b/word-source :known? known?))
  (def r ((b/back-search t braille) :text))
  (b/use-lexicon nil)
  r)
(each [known? want] [[|(= $ "loveble") "loveble"] [|(= $ "lovable") "lovable"]]
  (def got (back-with known? "⠸⠇⠘"))
  (unless (= got want) (++ failures) (eprintf "word-source: want %s got %s" want got)))

# A writer may decline any contraction, in a word or part of one: the
# characters a caller marks are written without them...
(each [text spans want] [["please" [[0 6]] "⠏⠇⠑⠁⠎⠑"] ["think" [[4 5]] "⠹⠔⠅"]
                         ["Please" [[0 6]] "⡏⠇⠑⠁⠎⠑"] ["please make" [[0 6]] "⠏⠇⠑⠁⠎⠑⠀⠍⠅"]]
  (def got ((b/translate t text nil [{:uncontracted spans}]) :braille))
  (unless (= got want) (++ failures) (eprintf "uncontracted %j %s: want %s got %s" spans text want got)))
# ...and search reads such braille, once the code's own reading fails.
(each [braille want] [["⠏⠇⠑⠁⠎⠑" "please"] ["⠍⠁⠅⠑" "make"] ["⠹⠔⠅" "think"] ["⠇⠂⠌" "least"]
                      ["⡏⠇⠑⠁⠎⠑⠀⠍⠅⠀⠹⠅" "Please make think"]
                      ["⠊⠀⠹⠔⠅⠀⠞⠀⠋⠊⠭⠫⠀⠭⠂⠀⠁⠞⠀⠇⠂⠌" "i think that fixed it, at least"]
                      ["⠿⠛⠗⠑⠏⠂⠀⠍⠁⠅⠑⠀⠯⠚⠁⠝⠑⠞⠲" "for grep, make and janet."]
                      # A real word spelled out beats a non-word the
                      # code could write the same way (aneed).
                      ["⠁⠝⠙" "and"] ["⠏⠇⠑⠁⠎⠑⠀⠁⠝⠙⠀⠍⠁⠅⠑" "please and make"]]
  (def got ((b/back-search t braille) :text))
  (unless (= got want) (++ failures) (eprintf "spelled out %s: want %s got %s" braille want got)))
# Braille no reading fits is left as it is, and soon: the search for it
# gives up once its budget is spent (it took over a minute).
(let [braille "⡮⠪⠌⠴⠙⠑⠇⠊⠃⠻⠾⠲⣿"
      t0 (os/clock)
      got ((b/back-search t braille) :text)
      secs (- (os/clock) t0)]
  (unless (= got braille) (++ failures) (eprintf "unreadable %s: got %s" braille got))
  (when (> secs 30) (++ failures) (eprintf "unreadable %s: took %.1fs" braille secs)))
# The short-signs-alone setting
(def tpath "braille/tables/g3m.janet")
(each [setting text want] [[true "if he." "⠈⠊⠈⠦⠲"] [false "if he." "⠈⠊⠓⠑⠲"]
                           [false "he went" "⠈⠦⠐⠻"] [false "Up!" "⡥⠏⠖"]]
  (b/set-table-setting tpath "short-signs-alone" setting)
  (def got ((b/translate (b/load-table tpath) text) :braille))
  (unless (= got want) (++ failures) (eprintf "short-signs-alone %j, %s: want %s got %s" setting text want got)))
(b/set-table-setting tpath "short-signs-alone" true)
# The ear-as-ea setting
(each [setting text want] [[true "pearl" "⠏⠂⠗⠇"] [false "pearl" "⠏⠑⠜⠇"]
                           [false "swear" "⠎⠺⠑⠜"] [false "beard" "⠃⠑⠜⠙"]
                           [true "earn" "⠑⠜⠝"] [true "linear" "⠇⠔⠑⠜"]]
  (b/set-table-setting tpath "ear-as-ea" setting)
  (def got ((b/translate (b/load-table tpath) text) :braille))
  (unless (= got want) (++ failures) (eprintf "ear-as-ea %j, %s: want %s got %s" setting text want got)))
(b/set-table-setting tpath "ear-as-ea" true)
# The accented-letters setting, and escapes, which keep their hex digits
(each [setting text want] [["escape" "é" "⠄⣡⠭⢚⢚⠑⢊⠄"] ["escape" "Ł" "⡄⣡⠭⢚⢁⢙⢁⠄"]
                           ["ueb" "café" "⠉⠁⠋⠘⠌⠑"] ["ueb" "Étude" "⡘⠌⠑⠞⠥⠙⠑"]
                           ["ueb" "Łodz" "⡈⠡⠇⠕⠙⠠⠵"] ["ueb" "Ægir" "⡁⠘⠖⠑⠛⠊⠗"]
                           ["ueb" "Straße" "⡌⠗⠁⠨⠮⠑"] ["ueb" "naïve" "⠝⠁⠘⠒⠊⠧⠑"]
                           ["ueb" "☣" "⠄⣡⠭⢃⢋⢃⢉⠄"]]
  (b/set-table-setting tpath "accented-letters" setting)
  (def got ((b/translate (b/load-table tpath) text) :braille))
  (unless (= got want) (++ failures) (eprintf "accented-letters %j, %s: want %s got %s" setting text want got)))
(b/set-table-setting tpath "accented-letters" "escape")
# Back-translation's spelling settings: dropped-e and ise-ize
(each [setting value text want]
      [["dropped-e" "keep" "knowledgably, acknowledgments" "knowledgeably, acknowledgements"]
       ["dropped-e" "keep" "manageably, receivably" "manageably, receivably"]
       ["dropped-e" "drop" "knowledgeably, Judgement" "knowledgably, Judgment"]
       ["dropped-e" "drop" "manageably, noticeably" "manageably, noticeably"]
       ["ise-ize" "ize" "Realise the organisations" "Realize the organizations"]
       ["ise-ize" "ize" "wise surprise, revise" "wise surprise, revise"]
       ["ise-ize" "ise" "realized" "realised"]]
  (b/set-table-setting tpath setting value)
  (def t2 (b/load-table tpath))
  (def got ((b/back-search t2 ((b/translate t2 text) :braille)) :text))
  (unless (= got want) (++ failures) (eprintf "%s %s, %s: want %s got %s" setting value text want got)))
(b/set-table-setting tpath "dropped-e" "keep")

# A word in capitals is letter for letter: read so, not as signs (REPAl)
(each [braille want] [["⡗⡑⡏⡇" "REPL"] ["⠮⡗⡑⡏⡇⠀⠊⠎" "the REPL is"] ["⡮⡗⡑⡏⡇" "The REPL"]
                      ["⢆⡗⡑⡏⡇⡰" "(REPL)"] ["⡙⠧⠉" "Device"] ["⡞⡧" "TV"]]
  (def got ((b/back-search t braille) :text))
  (unless (= got want) (++ failures) (eprintf "capitals %s: want %s got %s" braille want got)))

# A letter sign typed before letters that need none reads as the letters
(each [braille want] [["⠰⠝⠑" "ne"] ["⠰⠎⠑" "se"] ["⠰⠎⠺" "sw"] ["⠝⠑" "ne"] ["⠛⠀⠰⠝⠑" "go ne"]
                      ["⢆⠰⠝⠑⡰" "(ne)"] ["⠦⠰⠎⠺⠴" "“sw”"] ["⠰⡝⡑" "NE"]
                      # and left out where the table writes one
                      ["⠎⠺" "sw"] ["⠛⠀⠎⠺" "go sw"] ["⢆⠎⠺⡰" "(sw)"] ["⠝⠺" "new"]
                      # letters read as nonsense signs give way to a known word
                      ["⠓⠞⠍⠇" "html"] ["⠃⠍⠺" "bmw"] ["⠉⠙" "could"]]
  (def got ((b/back-search t braille) :text))
  (unless (= got want) (++ failures) (eprintf "optional letter sign %s: want %s got %s" braille want got)))

# The dot-6 escape (§6.1) typed where a run of letters starts but the
# table wouldn't write it: an escaped letter standing alone, without
# the letter sign or for it; a needless one before more letters
(each [braille want] [["⠠⠟" "q"] ["⠠⠚" "j"] ["⠠⠵" "z"] ["⠠⠭" "x"] ["⠰⠠⠟" "q"] ["⠠⠟⠀⠊⠎" "q is"]
                      ["⠁⠀⠠⠟⠀⠃" "a q but"] ["⠠⠚⠁⠵⠵" "jazz"] ["⢆⠠⠚⠁⠵⠵⡰" "(jazz)"] ["⠠⠵⠊⠏" "zip"]
                      ["⠠⠭⠤⠗⠁⠽" "x-ray"]
                      # where the table writes it, as before
                      ["⠊⠗⠁⠠⠟" "iraq"] ["⠠⠭⠽⠇⠕⠏⠓⠐⠕" "xylophone"] ["⠠⡟⠁⠞⠜" "Qatar"]
                      # dropped only if the letter still reads as itself:
                      # ⠟⠅ is quick, so ⠠⠟⠅ isn't
                      ["⠠⠟⠅" "⠠⠟⠅"] ["⠟" "quite"]]
  (def got ((b/back-search t braille) :text))
  (unless (= got want) (++ failures) (eprintf "escape %s: want %s got %s" braille want got)))

# A slash typed as ⣌ between letters reads as the ⠐⠂ G3M writes there;
# elsewhere ⣌ is the slash as written
(each [braille want] [["⠙⠑⠧⠊⠉⣌⠰⠑" "devic/e"] ["⠯⣌⠪" "and/or"] ["⠽⠱⣌⠈⠝" "yes/no"]
                      ["⠠⠠⠙⠑⠧⠊⠉⣌⠰⠑⠀⠮⠠⠄" "DEVIC/E THE"] ["⢲⣌⠗⠥⠝" "./run"] ["⣌" "/"]]
  (def got ((b/back-search t braille) :text))
  (unless (= got want) (++ failures) (eprintf "typed slash %s: want %s got %s" braille want got)))
(b/set-table-setting tpath "ise-ize" "word-list")

(if (zero? failures)
  (printf "g3m: %d cases pass (reference examples and corrections), %d back by search" (length all-cases) (length back-cases))
  (do (eprint failures " failed") (os/exit 1)))
