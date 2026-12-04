# test/test-rules.janet - tests: the rule model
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

# The rule model: every field, hooks, guards, modes and positions.
(import ../braille :as b)
(import ../braille/segments :as sg)

(var failures 0)
(defmacro check [form want]
  ~(let [got ,form]
     (unless (deep= got ,want)
       (++ failures)
       (eprintf "FAIL %q\n  want %q\n  got  %q" ',form ,want got))))

(def letters {"a" "1" "b" "12" "c" "14" "d" "145" "e" "15" "h" "125" "i" "24"
              "n" "1345" "o" "135" "r" "1235" "s" "234" "t" "2345" " " "0"})
(defn tr [t s &opt cur modes] ((b/translate t s cur modes) :braille))
(defn bk [t s] ((b/back-translate t s) :text))

# :here as a string, :at
(def t1 (b/table :rules [(b/char-map letters)
                         (b/rule "the" "2346" :at :word)
                         (b/rule "st" "34")]))
(check (tr t1 "the cat") "⠮⠀⠉⠁⠞")
(check (tr t1 "then") "⠞⠓⠑⠝")
(check (tr t1 "best") "⠃⠑⠌")
(check (bk t1 "⠮⠀⠃⠑⠌") "the best")

# :here as a PEG with captures, :to as a function
(def t2 (b/table :rules [(b/char-map letters)
                         {:here ~(* "<" (<- (some :a)) ">")
                          :to (fn [m] (string "⠣" (tr t1 (first (m :captures))) "⠜"))
                          :tags [:tag]}]))
(check (tr t2 "a <the> b") "⠁⠀⠣⠮⠜⠀⠃")

# :before and :after as PEGs
(def t3 (b/table :rules [(b/char-map letters)
                         {:here "a" :before "r" :after "t" :to "123456"}]))
(check (tr t3 "rat ra at") "⠗⠿⠞⠀⠗⠁⠀⠁⠞")

# :when, with access to the whole text
(def t4 (b/table :rules [(b/char-map letters)
                         {:here "s" :when (fn [m] (= (m :end) (length (m :text)))) :to "456"}]))
(check (tr t4 "ss") "⠎⠸")

# A :to function can decline by returning false
(def t5 (b/table :rules [(b/char-map letters)
                         {:here :a :to (fn [m] (if (= (m :match) "e") "6" false)) :priority 2}]))
(check (tr t5 "be") "⠃⠠")

# :to true writes the match out through the character maps; nil, nothing
(def t5b (b/table :rules [(b/char-map letters)
                          {:here "ab" :to "6"}
                          {:here "cab" :to true}
                          {:here ~(* "h" (some "e")) :to true :priority 1}
                          {:here "-" :to nil}]))
(check (tr t5b "ab cab") "⠠⠀⠉⠁⠃")
(check (tr t5b "-ab") "⠠")
(check (tr t5b "hee") "⠓⠑⠑")
(check ((b/back-translate t5b "⠉⠁⠃") :text) "cab")

# Longest match across all rules, literal or pattern, in any order
(def t6b (b/table :rules [(b/char-map letters)
                          {:here ~(* "t" (some (set "aeiou"))) :to "123456"}
                          (b/rule "th" "1456")]))
(check (tr t6b "tea") "⠿")
(check (tr t6b "the") "⠹⠑")

# Ties: :priority wins over length; otherwise longer, then conditions
(def t6 (b/table :rules [(b/char-map letters) (b/rule "th" "1456") (b/rule "the" "2346")]))
(check (tr t6 "the") "⠮")
(def t7 (b/table :rules [(b/char-map letters) (b/rule "th" "1456" :priority 9) (b/rule "the" "2346")]))
(check (tr t7 "the") "⠹⠑")

# Tags reach hooks; a hook adds an indicator segment
(def t8 (b/table :rules [(b/char-map letters) (b/rule "the" "2346" :tags [:contraction])]
                 :hooks [(fn [segs ctx]
                           (each s (filter |(sg/tagged? $ :contraction) segs)
                             (sg/insert-before segs (s :start) (sg/indicator (s :start) "6" [:mark]))))]))
(check (tr t8 "a the") "⠁⠀⠠⠮")
(check ((b/translate t8 "a the") :output-pos) @[0 1 2 2 2])
(check ((b/translate t8 "a the") :input-pos) @[0 1 2 2])

# Modes: :no-contractions and :compbrl-at-cursor skip rules tagged :contraction
(check (tr t8 "the" nil [:no-contractions]) "⠞⠓⠑")
(check (tr t8 "the the" 5 [:compbrl-at-cursor]) "⠠⠮⠀⠞⠓⠑")

# Guards apply to every rule
(def t9 (b/table :rules [(b/char-map letters) (b/rule "the" "2346")]
                 :guards [(fn [m] (not= (m :match) "the"))]))
(check (tr t9 "the") "⠞⠓⠑")

# Fold: rules match lower case, the original case is kept for hooks
(def t10 (b/table :fold :lower :rules [(b/char-map letters) (b/rule "the" "2346")]))
(check (tr t10 "THE") "⠮")

# Grammar: redefine word boundaries
(def t11 (b/table :rules [(b/char-map (merge letters {"-" "36"})) (b/rule "the" "2346" :at :word)]
                  :grammar {:bow ~(+ :bot (look -1 " ")) :eow ~(+ :eot " ")}))
(check (tr t11 "the-the the") "⠞⠓⠑⠤⠞⠓⠑⠀⠮")

# Undefined characters
(def t12 (b/table :rules [(b/char-map letters)] :undefined (fn [m] "123456")))
(check (tr t12 "a?") "⠁⠿")

# Cursor
(check ((b/translate t1 "a the" 3) :cursor) 2)

# Back rules written by hand, and :back false
(def t13 (b/table :rules [(b/char-map letters) (b/rule "the" "2346" :back false)]
                  :back-rules [{:here "⠮" :to "THE"}]))
(check (bk t13 "⠮") "THE")

# Lookahead: a :when can ask what would match next
(def t14 (b/table :rules [(b/char-map letters)
                          (b/rule "ar" "345" :tags [:groupsign])
                          {:here "ea" :to "2" :tags [:groupsign]
                           # Leave "ea" alone when "ar" would follow: n-e-ar
                           :when (fn [m]
                                   (def nx (b/match-at m (inc (m :start))))
                                   (not (and nx (= "ar" (nx :match)))))}]))
(check (tr t14 "tea") "⠞⠂")
(check (tr t14 "near") "⠝⠑⠜")
(check (map |($ :match) (b/following ((b/candidates (b/translate t14 "the cat") 0) 0) 2))
       @["h" "e"])

# sub: a :to built from translated parts keeps their positions
(def t15 (b/table :rules [(b/char-map letters)
                          (b/rule "the" "2346")
                          {:here ~(* "(" (to ")") ")") :priority 1
                           :to (fn [m]
                                 (def inner (b/sub m (inc (m :start)) (dec (m :end))))
                                 {:segments [(b/segments/indicator (m :start) "5-126" [:open])
                                             ;(inner :segments)
                                             (b/segments/indicator (dec (m :end)) "5-345" [:close])]})}]))
(def r15 (b/translate t15 "a (the) b"))
(check (r15 :braille) "⠁⠀⠐⠣⠮⠐⠜⠀⠃")
(check (r15 :output-pos) @[0 1 2 4 4 4 5 7 8])

# Lookahead nests, with a limit
(var depth 0)
(def t16 (b/table :max-depth 3
                  :rules [(b/char-map letters)
                          {:here "a" :to "6" :when (fn [m] (++ depth) (b/next-match m) true)}]))
(check (tr t16 "aaaaaaaa") "⠠⠠⠠⠠⠠⠠⠠⠠")

# Backtracking patterns: (+ :bot ...) would commit under PEG
(def t17 (b/table :rules [(b/char-map (merge letters {"(" "5-126"}))
                          {:here "the" :to "2346" :before (b/re '(+ :bot (* (! :letter) :char)))}]))
(check (tr t17 "(the") "⠐⠣⠮")
(check (tr t17 "athe") "⠁⠞⠓⠑")
(def t18 (b/table :rules [(b/char-map letters)
                          {:here "a" :to "6" :after (b/re '(* (+ "e" (* "e" "s")) :eot))}]))
(check (tr t18 "aes") "⠠⠑⠎")    # PEG's (+ "e" ...) would take "e" and fail at :eot

# Markers and output passes: a marker cell (virtual dot 9) lets a pass
# join a word to the next; markers never reach the output
(def t19 (b/table :rules [(b/char-map letters) {:here "the" :at :word :to "2346-9"}]
                  :passes [[{:here (string (b/cells/utf8-encode (b/cells/units-of "9")) "⠀") :to ""}]]))
(check (tr t19 "the cat") "⠮⠉⠁⠞")
(check (tr t19 "the") "⠮")
(check ((b/translate t19 "the cat") :input-pos) @[0 4 5 6])

# :length: a rule that takes the spaces after a word ranks by the word
(def t20 (b/table :rules [(b/char-map letters)
                          {:here ~(* "a" (some " ")) :to "1" :length 1}
                          {:here "a " :to "123456"}]))
(check (tr t20 "a b") "⠿⠃")

# :contexts :original: patterns see case as written
(def t21 (b/table :fold :lower :contexts :original
                  :rules [(b/char-map letters) {:here "he" :to "125" :before (b/re '(set "t"))}]))
(check (tr t21 "the") "⠞⠓")
(check (tr t21 "The") "⠞⠓⠑")   # T is not t: no match, plain letters

# Search: back-translation checked by translating forward
(def t22 (b/table :rules [(b/char-map letters)
                          {:here "the " :to "2346"}   # joins the next word
                          (b/rule "the" "2346" :at :word)]))
(check ((b/back-search t22 "⠮⠉⠁⠞") :text) "the cat")
(check ((b/back-search t22 "⠮") :text) "the")

# Named markers: {name} in dot notation tags the segment, outputs nothing
(def t23 (b/table :rules [(b/char-map letters)
                          {:here "the" :at :word :to "{joins}2346{joins-end}" :tags [:word]}
                          {:here "x" :to (fn [m] "1346{fn-mark}")}]))
(def r23 (b/translate t23 "the x"))
(check (r23 :braille) "⠮⠀⠭")
(check ((first (r23 :segments)) :tags) [:word :joins :joins-end])
(check ((last (r23 :segments)) :tags) [:fn-mark])

# Contexts as words
(def alphabet
  (tabseq [[i d] :pairs ["1" "12" "14" "145" "15" "124" "1245" "125" "24" "245" "13" "123" "134"
                         "1345" "135" "1234" "12345" "1235" "234" "2345" "136" "1236" "2456"
                         "1346" "13456" "1356"]]
    (string/from-bytes (+ 97 i)) d))
(def t24 (b/table :fold :lower
                  :rules [(b/char-map alphabet) (b/char-map {" " "0"})
                          {:here "be" :to "23" :word-starts ["" "un"] :after ["calm" "set"]}
                          {:here "not" :to "1345" :previous-word ["could"]}
                          {:here "in" :to "35" :next-word ["time"]}
                          {:here "fr" :to "1235" :not-after ["ed" "ing"]}]))
(check (tr t24 "becalm") "⠆⠉⠁⠇⠍")
(check (tr t24 "unbeset") "⠥⠝⠆⠎⠑⠞")
(check (tr t24 "rebeset") "⠗⠑⠃⠑⠎⠑⠞")      # re isn't listed
(check (tr t24 "could not") "⠉⠕⠥⠇⠙⠀⠝")
(check (tr t24 "would not") "⠺⠕⠥⠇⠙⠀⠝⠕⠞")
(check (tr t24 "in time") "⠔⠀⠞⠊⠍⠑")
(check (tr t24 "in timely") "⠊⠝⠀⠞⠊⠍⠑⠇⠽")    # the whole next word
(check (tr t24 "fred") "⠋⠗⠑⠙")
(check (tr t24 "fro") "⠗⠕")   # fr, then o

# :at :alone, :part, :spaced
(def t25 (b/table :rules [(b/char-map alphabet) (b/char-map {" " "0" "," "2" "(" "5-126" ")" "5-345"})
                          {:here "but" :to "12" :at :alone}
                          {:here "en" :to "26" :at :part}
                          {:here "so" :to "234" :at :spaced}]))
(check (tr t25 "but, (but) butter") "⠃⠂⠀⠐⠣⠃⠐⠜⠀⠃⠥⠞⠞⠑⠗")
(check (tr t25 "en ten") "⠑⠝⠀⠞⠢")
(check (tr t25 "so so,") "⠎⠀⠎⠕⠂")

# The joining module
(import ../braille/modules/joining)
(def t26 (b/table :modules [(joining/module)]
                  :rules [(b/char-map alphabet) (b/char-map {" " "0"})
                          {:here "and" :to "12346" :at :word :joins :next :join-except ["be"]}
                          {:here "is" :to "25" :between-words true :joins :both}]))
(check (tr t26 "and cats") "⠯⠉⠁⠞⠎")
(check (tr t26 "and be") "⠯⠀⠃⠑")
(check (tr t26 "and") "⠯")
(check (tr t26 "she is a") "⠎⠓⠑⠒⠁")

# Case pairs, including Latin Extended-A, whose capitals are at odd code
# points in places (Ł U+0141, ł U+0142), and Ÿ with ÿ.
(import ../braille/grammar :as g)
(import ../braille/cells)
(each [u l] [["É" "é"] ["Ā" "ā"] ["Ł" "ł"] ["Ň" "ň"] ["Ŋ" "ŋ"] ["Ž" "ž"] ["Ÿ" "ÿ"] ["Œ" "œ"]]
  (def U (first (cells/utf8-decode u)))
  (def L (first (cells/utf8-decode l)))
  (check [(g/lower-cp U) (g/upper-cp L) (g/upper-cp? U) (g/upper-cp? L)] [L U true false]))

(if (zero? failures) (print "rules: all passed") (do (eprint failures " failed") (os/exit 1)))
