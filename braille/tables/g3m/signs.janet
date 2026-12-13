# braille/tables/g3m/signs.janet - G3M's signs, as data, in alphabetical order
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

# G3M signs: every contraction, word sign and phrase of the code, in
# alphabetical order of the print it stands for. g3m.janet turns each into
# a rule; letters, digits and punctuation are there too, as character maps.
#
# Each sign is one struct:
#
#   :here    the print it stands for
#   :to      its braille, as dot numbers, or true: the letters written
#            out, uncontracted
#
# Where it applies (all optional; a sign applies wherever all hold):
#
#   :at      :word         a whole word
#            :word-start   starts a word (may be all of it)
#            :word-end     ends a word (may be all of it)
#            :begins       starts a word, more follows
#            :ends         ends a word, some came before
#            :inside       inside a word, letters on both sides
#            :not-start    not at the start of a word
#            :not-end      not at the end of a word
#            :part         part of a word, not a whole word
#            :spaced       a whole word with a space or the edge of the
#                          text (not punctuation) on both sides
#   :before / :after       what comes just before or after it: a list of
#                          strings (any one), a class (:vowel, :vowely,
#                          :consonant, :consonanty, :letter, :digit,
#                          :space), or a pattern for what words can't say
#   :not-before / :not-after   none of these comes just before or after
#   :word-starts   the word starts with one of these, then this sign ("":
#                  the sign starts the word)
#   :word-ends     after this sign the word ends with one of these
#   :previous-word / :next-word   the word before or after it (past
#                  spaces) is one of these
#   :between-words true    a word, one space, this, one space, a word
#   :needs-next-word true  only where another word follows
#   :when    a predicate on the match, from predicates.janet
#
# How it joins its neighbours (§3; the library's joining module,
# braille/modules/joining):
#
#   :joins        :next      the space after it goes when a word follows
#                 :previous  the space before it goes
#                 :both      both
#   :join-only    it joins only these next words (strings), or signs with
#                 these tags (keywords)
#   :join-except  it never joins these next words or tagged signs, even
#                 when the next sign joins backwards
#
#   :tags    :lower-prefix  BE-, CON-, DIS- and words that look like them
#                           (§3.3a)
#            :silent-e      a stem whose e is dropped from what follows
#                           (§6.3)
#            :special       AND, FOR, OF, THE, WITH and the signs that
#                           join onto them (§3.3, §3.3d)
#   :forward-only true      not read back by back-translation
#
# Ties: where two signs match the same print at the same place, the one
# listed first wins.

(use ./predicates)
(import ./endings)

(defn- ends
  "A suffix or infix sign's closed list of endings (endings.janet), as
  what may follow it to the end of the word."
  [k]
  (def here (first (string/split " " k)))
  (map |(string/slice $ (length here)) (endings/endings k)))

# ------------------------------------------------------------------
# Word lists the signs refer to

(def after-be
  ["calm" "cloud" "dabble" "daub" "dazzl" "deck" "devil" "dew" "dim"
   "dizen" "draggl" "fall" "fell" "fit" "fog" "fool" "foul" "friend"
   "fuddl" "get" "gird" "gone" "got" "gotten" "grim" "grudg" "guil"
   "half" "halves" "head" "held" "hemoth" "hest" "hold" "hoove" "hove"
   "jewel" "kn" "labor" "labour" "late" "laud" "lay" "leaguer" "littl"
   "lov" "lying" "mean" "mire" "moan" "mock" "muse" "night" "numb"
   "queath" "quest" "rate" "rating" "reav" "reft" "seech" "seem" "set"
   "shit" "siege" "smear" "smirch" "sot" "sought" "spangle" "spatter"
   "speak" "spectacled" "spoke" "spread" "sprinkle" "stir" "stow"
   "strew" "strid" "strod" "take" "think" "thought" "tide" "time"
   "token" "took" "tray" "tread" "trod" "troth" "twixt" "wail" "ware"
   "whiskered" "wigged" "wilder" "witch"])

(def after-ic
  ["al" "ate" "ati" "iti" "ity" "ly" "s"])

(def after-memor
  ["abil" "abl" "and" "ial" "isa" "ise" "isi" "iza" "ize" "izi"])

(def non-not-prefix
  "Words starting non whose non isn't the prefix NON-."
  (tabseq [w :in ["nona" "nonage" "nonages" "nonagenarian" "nonagenarians"
                  "nonagon" "nonagons" "nonaries" "nonary" "nonce" "nonchalance"
                  "nonchalant" "nonchalantly" "none" "nones" "nonesuch"
                  "nonesuches" "nonet" "nonets" "nonetheless" "nonillion"
                  "nonillions" "nonillionth" "nonillionths"]]
    w true))

(def after-rein
  ["b" "deer" "f" "h" "k" "l" "m" "p" "r" "w" "z"])

(def after-systemat
  ["ic" "isa" "ise" "isi" "iza" "ize" "izi"])

(def after-typ
  ["abil" "abl" "e" "eabil" "eabl" "ic" "ing" "o"])

(def after-ural
  ["isa" "ise" "isi" "ism" "ist" "iza" "ize" "izi" "ly"])

(def before-al
  # and after ATUR/E (natural ⠝⠠⠗⠇), as after URE (cultural ⠉⠥⠇⠞⠗⠇)
  ["b" "c" "d" "g" "m" "n" "p" "t" "v" "x" "atur"])

(def before-ifi
  # the letter before -ify; clar for clarify, the one r that takes it
  ["b" "c" "d" "g" "l" "m" "p" "s" "t" "v" "x" "clar" "ver"])

(def ends-after-ag
  ["e" "ed" "ely" "ement" "ements" "er" "es" "ing"])

(def ends-after-al
  ["" "isa" "ise" "isi" "ism" "iza" "ize" "izi" "ly" "s"])

(def ends-after-best
  ["" "ed" "er" "ers" "ies" "ing" "s" "y"])

(def ends-after-mist
  ["" "er" "ily" "iness" "ress" "s" "y"])

(def pronouns
  ["a" "an" "he" "her" "hers" "him" "his" "it" "its" "my" "our" "ours"
   "that" "the" "their" "theirs" "them" "these" "they" "this" "those"
   "us" "we" "you" "your" "yours"])

(def starts-before-act
  ["" "en" "in" "inter" "over" "pre" "re" "under"])

(def starts-before-com
  ["" "de" "dis" "in" "mis" "non" "re" "un"])

(def starts-before-con
  ["" "de" "dis" "in" "irre" "mis" "re" "un" "unre"])

(def starts-before-pre
  ["" "com" "de" "im" "mis" "re" "un"])

(def words-after-in
  ["all" "among" "amongst" "fact" "general" "her" "here" "hers" "him"
   "his" "many" "me" "more" "most" "my" "one" "order" "our" "ours"
   "part" "short" "that it" "that the" "theese" "their" "theirs" "theose"
   "there" "time" "what" "which" "whom" "whose" "you" "your" "yours"])

(def as-pronouns
  "The personal and demonstrative pronouns, which AS joins (it and this
  are special words already), and the possessives with signs of their
  own (as his ⠵⠐⠦, as whose ⠵⠘⠱)."
  ["i" "me" "you" "he" "him" "she" "her" "we" "us" "they" "them"
   "that" "these" "those"
   "his" "hers" "my" "our" "ours" "their" "theirs" "your" "yours" "whose"])

(def words-after-it
  ["can" "can't" "cannot" "could" "couldn't" "did" "didn't" "does"
   "doesn't" "may" "might" "mightn't" "must" "mustn't" "need" "needn't"
   "needs" "needsn't" "shall" "shan't" "should" "shouldn't" "will"
   "won't" "would" "wouldn't"])

(def words-before-it
  ["can" "can't" "cannot" "could" "couldn't" "did" "didn't" "do" "does"
   "doesn't" "don't" "donen't" "have" "haven't" "must" "mustn't" "need"
   "needn't" "needs" "needsn't" "shall" "should" "shouldn't" "will"
   "won't" "would" "wouldn't"])

(def words-before-not
  ["could" "did" "do" "does" "have" "must" "need" "shall" "should"
   "will" "would"])

(def words-before-of
  ["couple" "each" "enough" "few" "less" "more" "much" "one" "out"])


# Short forms: the words of the manual's compoundable two-cell word
# signs and multi-cell abbreviations. Before -able, -ably, -ability,
# -abilities, or the same with i, a short form drops that a or i
# (dependable ⠙⠏⠘, definable ⠙⠋⠘, achievability ⠁⠡⠧⠘⠞): see
# able-rules in g3m.janet.
(def able-stems
  ["ability" "above" "absolut" "accord" "achiev" "acquir" "acquisition"
   "across" "act" "after" "again" "agree" "allow" "almost" "alone"
   "already" "although" "altogether" "always" "answer" "appear"
   "appoint" "approach" "approv" "ask" "attribut" "avoid" "away" "back"
   "bear" "became" "because" "becom" "before" "begin" "behav" "behind"
   "belief" "believ" "belong" "below" "beneath" "beside" "best"
   "better" "between" "beyond" "blind" "body" "book" "both" "braill"
   "break" "brief" "bring" "broken" "build" "cannot" "caus" "certain" "chang"
   "character" "check" "chief" "child" "choice" "choos" "chose"
   "chosen" "circumstanc" "clar" "clear" "clos" "comes" "coming"
   "conceiv" "concern" "consider" "consist" "continu" "control"
   "controll" "copi" "copy" "could" "coupl" "cours" "day" "deceiv"
   "decept" "decid" "defin" "depend" "design" "detail" "determin"
   "develop" "did" "difficult" "direct" "does"
   "down" "either" "enquir" "enter" "environment" "equal" "ever"
   "everyone" "everywhere" "exact" "example" "except" "exist" "expect"
   "fac" "fact" "failure" "family" "father" "favor" "fear" "feel"
   "felt" "few" "figur" "find" "firm" "first" "five" "follow" "forc"
   "fore" "fortun" "forward" "found" "frequent" "friend" "fuck"
   "function" "further" "gam" "general" "get" "gett" "giv" "goes"
   "good" "gotten" "govern" "gram" "gramm" "great" "group" "half"
   "happen" "hear" "help" "herself" "himself" "hold" "hom" "hop" "hour"
   "human" "idea" "identity" "importanc" "important" "indeed"
   "individual" "inquir" "inquisition" "inquisitiv" "interest" "into"
   "issu" "its" "itself" "join" "judg" "justic" "keep" "kind"
   "knowledg" "known" "language" "larg" "last" "learn" "leav" "left"
   "length" "less" "let" "letter" "level" "likewise" "littl" "liv"
   "long" "look" "lov" "made" "mak" "manag" "material" "maybe" "mean"
   "meet" "member" "memory" "messag" "method" "middl" "mind" "month"
   "moreover" "mother" "mov" "much" "multitud" "must" "myself" "nam"
   "near" "necessary" "necessit" "need" "new" "next" "nic" "nobody"
   "non" "norm" "not" "nowhere" "object" "occur" "off" "offer" "offic"
   "one" "order" "ordinari" "ordinary" "organ" "origin" "ought"
   "ourselves" "over" "paid" "part" "particular" "past" "peopl"
   "perceiv" "perhaps" "person" "piec" "plac" "point" "practica"
   "practice" "practis" "present" "press" "prevent" "prior" "procedur"
   "proceed" "prov" "provid" "purpos" "quality" "query" "quest"
   "question" "quick" "rang" "reach" "read" "ready" "real" "reason"
   "receipt" "receiv" "recent" "recept" "record" "refer" "regard"
   "report" "requir" "requisite" "requisition" "respond" "revision"
   "right" "room" "rul" "said" "satisfy" "search" "second" "seem"
   "sequel" "sequenc" "servic" "sex" "shalt" "shar" "short" "should"
   "sight" "sign" "singl" "singularit" "siz" "sleep" "slept" "social"
   "somebody" "somehow" "someone" "sometimes" "somewhat" "somewhere"
   "soon" "sourc" "speak" "spec" "special" "spoke" "stood" "stop"
   "stopp" "straight" "strang" "strength" "strong" "stuff" "subject"
   "such" "sudden" "suggest" "system" "tak" "taken" "talk" "tell"
   "text" "themselves" "therefore" "think" "third" "thus" "thyself"
   "tim" "today" "together" "told" "tomorrow" "tonight" "took" "toward"
   "true" "typ" "under" "usual" "valu" "vary" "view" "vocal" "voic"
   "wait" "walk" "want" "watch" "weak" "wear" "week" "well" "whatever"
   "whatsoever" "whil" "whom" "woman" "women" "word" "work" "world"
   "worse" "worst" "worth" "would" "writ" "written" "wrong" "year"
   "yesterday" "young" "yourself"])

# ------------------------------------------------------------------
# The signs, alphabetically by print

(def signs
  [{:here " – " :to "6-36" :at :inside}
   # ! and ? are plain only ending a word (word! word)!); elsewhere dot 8
   {:here "!" :to "2358" :when (complement word-final-mark?)}
   # a straight quote that neither opens nor closes a quote takes dot 8
   {:here "\"" :to "23568" :when (fn [m] (not (plain-quote? m)))}
   # E then NESS after a word's E (completeness ⠉⠍⠏⠇⠑⠞⠑⠰⠎), where EN
   # took the E N (⠢⠑⠮)
   {:here "avoid" :to "1-1236-145"}
   {:here "consist" :to "25-234-34"}
   {:here "eness" :to "15-56-234" :at :not-start :word-ends ["" "es"]}
   # STH not starting a word before -ete, -etic is S then TH
   # (aesthetic ⠁⠑⠎⠹⠑⠞⠉), not ST then H
   # OLIV- keeps its I (olive ⠕⠇⠊⠧⠑): no IV/E sign
   # -MATIC not starting a word (automatically ⠡⠞⠕⠍⠞⠉⠇⠸)
   {:here "matic" :to "134-2345-14" :at :not-start}
   {:here "oliv" :to true :at :word-start}
   # REST then ROOM, not the RE prefix
   {:here "restroom" :to "1235-15-34-1235-134" :at :word-start}
   {:here "sth" :to "234-1456" :at :not-start :after ["ete" "etic"]}
   {:here "variation" :to "4-1236-6-3456"}
   {:here "'ll" :to "3-123456" :at :ends}
   {:here "'re" :to "3-1235" :at :ends}
   {:here "'s" :to "3-234" :at :ends}
   {:here "'ve" :to "3-1236" :at :ends}
   {:here "," :to "28" :at :not-end}
   # . , : between digits are plain, so decimals, thousands and times
   # read cleanly (3.14 ⢉⠲⢁⢙, 2,000, 5:15); other marks there take dot 8
   {:here "," :to "2" :before '(range "09") :after '(range "09") :priority 1}
   # TO between numbers joins both (9 to 5 ⢊⠖⢑)
   {:here " to " :to "235" :before '(range "09") :after '(range "09")}
   {:here "-" :to "36"}
   {:here "." :to "2568" :at :not-end}
   {:here "." :to "2568" :before :space :after :space}
   {:here "." :to "256" :before '(range "09") :after '(range "09") :priority 1}
   {:here "." :to "2568" :when starts-text?}
   # three full stops, or the ellipsis character, are an ellipsis
   {:here "..." :to "3-3-3"}
   # exactly three full stops spaced apart, as some print writes it: not
   # in a longer run (. . . .)
   {:here ". . ." :to "3-3-3"
    :when (fn [m]
            (def cps ((m :ctx) :cps))
            (def a (m :start)) (def z (m :end))
            (not (or (= 46 (get cps (dec a)))
                     (and (= 32 (get cps (dec a))) (= 46 (get cps (- a 2))))
                     (= 46 (get cps z))
                     (and (= 32 (get cps z)) (= 46 (get cps (inc z)))))))}
   {:here "/" :to "5-2" :at :inside}
   {:here ":" :to "258" :at :not-end}
   {:here ":" :to "25" :before '(range "09") :after '(range "09") :priority 1}
   {:here ";" :to "6-23" :at :not-end}
   {:here ";" :to "6-23" :before :space}
   # > not after a letter or digit takes the dot-6 escape: ⡢ there is a
   # capital EN or ENOUGH
   {:here ">" :to "6-267" :before '(+ :bot (* (! (+ :letter (range "09"))) :char))}
   {:here "?" :to "2368" :when (complement word-final-mark?)}
   {:here "a" :to "1" :at :word :joins :next :join-only ["the"]}
   {:here "a" :to "1"}
   {:here "abilities" :to "45-2345-234"}
   {:here "ability" :to "45-2345"}
   {:here "about" :to "45-1256" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "about" :to "45-1256" :before ["here" "ound" "play"]}
   {:here "above" :to "1-12-1236" :at :word-end}
   {:here "absolut" :to "1-12-2345" :after ["e" "i"] :tags [:silent-e]}
   {:here "accord" :to "1-14-145"}
   {:here "achiev" :to "1-16-1236" :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "acquir" :to "1-12345" :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "acquisition" :to "1-12345-3456"}
   {:here "across" :to "1-14-1235" :at :word}
   {:here "act" :to "4-1" :word-starts starts-before-act}
   # ACT after de- in deactivat/e, before EA can take the e and a
   {:here "deactiv" :to "145-15-4-1-1236" :at :word-start :after ["a" "e" "i"]
    :tags [:silent-e]}
   {:here "activ" :to "4-1-1236" :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "after" :to "1-124" :at :word-start}
   {:here "after" :to "1-124" :before ["here" "herein"]}
   {:here "afternoon" :to "1-124-1345" :at :word-start}
   {:here "afterward" :to "1-124-2456" :at :word-start}
   {:here "ag" :to "245" :at :not-start :before :consonanty
    :word-ends ends-after-ag :tags [:silent-e]}
   {:here "again" :to "1-1245" :at :word}
   {:here "against" :to "1-1245-34" :at :word}
   {:here "agree" :to "4-2356"}
   {:here "agreed" :to "4-2356-1246"}
   {:here "al" :to "123" :before before-al :word-ends ends-after-al}
   {:here "alit" :to "46" :at :not-start :word-ends (ends "alit 46")}
   {:here "all" :to "456-1" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "allow" :to "456-346" :at :word-start}
   {:here "allow" :to "456-346" :at :inside}
   {:here "almost" :to "1-123-134" :at :word}
   {:here "alone" :to "1-135" :at :word}
   {:here "aloneness" :to "1-135-56-234"}
   {:here "along" :to "456-2" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "already" :to "1-123-1235" :at :word}
   {:here "also" :to "456-3" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "although" :to "1-123-1456" :at :word}
   {:here "altogether" :to "1-2345-1245" :at :word}
   {:here "always" :to "1-123-2456" :at :word}
   # AM I joins the word before (where am I ⠐⠱⠂⠊), and keeps its sign
   # where nothing does, at a line's end too
   {:here "am i" :to "2-247" :at :word :previous-word '(some :letter)
    :joins :previous :when capital-i? :print "am I"}
   {:here "am i" :to "2-247" :at :word :when capital-i? :print "am I"}
   {:here "am i" :to "2-24" :at :word :previous-word '(some :letter)
    :joins :previous}
   {:here "am i" :to "2-24" :at :word}
   {:here "among" :to "5-1" :at :word :joins :next
    :join-except ["still" :lower-prefix]}
   {:here "amongst" :to "5-1-34" :at :word}
   # not before the pronoun I, where ⠂⡊ is AM I: an I is written out
   {:here "an" :to "2" :at :word :needs-next-word true :joins :next
    :not-after '(* (some :space) (set "iI") (! :letter))}
   {:here "anc" :to "1345-14" :before :consonant :after ["ial" "ies" "y"]}
   {:here "anc" :to "46" :at :not-start :word-ends (ends "anc 46")}
   {:here "and" :to "12346" :at :word :joins :next
    :join-except [:lower-prefix] :tags [:special]}
   {:here "and" :to "12346" :at :not-start :before :consonanty}
   {:here "another" :to "45-2" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "answer" :to "4-12456"}
   # after a consonant, wherever it falls in the word (romantic, advantage)
   {:here "ant" :to "1345-2345" :before :consonant}
   # in SUBSTANT-, whatever follows: substantive, substantiate
   {:here "ant" :to "1345-2345" :before ["subst"]}
   {:here "any" :to "4-12346" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "any how" :to "4-12346-0-4-346" :at :word}
   {:here "any where" :to "4-12346-0-5-156" :at :word}
   {:here "anybody" :to "45-12346" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "anyhow" :to "4-12346-4-346" :at :word}
   {:here "anyone" :to "5-12346" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "anything" :to "456-12346" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "anywhere" :to "4-12346-5-156" :at :word}
   {:here "appear" :to "45-1"}
   {:here "appoint" :to "1-12346-2345"}
   {:here "approach" :to "1-12346-16"}
   {:here "approv" :to "1-12346-1236" :after ["a" "e" "i"]
    :tags [:silent-e]}
   {:here "approximat" :to "1-12346-1346" :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "ar" :to "345" :at :part}
   {:here "are" :to "256" :between-words true :joins :both
    :when not-after-the-or-into?}
   {:here "are" :to "256" :at :word :next-word pronouns :joins :next}
   # ARE, BE, IS and WAS start a run with THERE (are there ⠲⠐⠮), as
   # with a pronoun; not WERE or HAS
   {:here "are" :to "256" :at :word :next-word ["there"] :joins :next}
   {:here "are" :to "256" :at :spaced :joins :next :join-only ["the"]
    :when not-after-the-or-into?}
   {:here "are not" :to "256-1345" :at :word :joins :both
    :join-only ["the"]}
   {:here "aren't" :to "256-3" :at :word :tags [:lower-prefix]}
   {:here "arise" :to "345-24-1356"}
   {:here "arising" :to "345-24-234-346"}
   {:here "around" :to "4-2" :at :word :joins :next
    :join-except [:lower-prefix]}
   # AS keeps its space before AN and a consonant: ⠵⠂ joined to a word
   # would read as zea- (as an lot, zealot), and ⠵⠂ spaced as "as,".
   # Not before a silent h (as an hour), where zeah- is written out.
   {:here "as" :to "1356" :at :word
    :after '(* (some :space) (+ "an" "An" "AN") (some :space)
               (! (* (set "hH") (+ "our" "onest" "onor" "onour" "eir" "erb")))
               (set "bcdfghjklmnpqrstvwxzBCDFGHJKLMNPQRSTVWXZ"))}
   # AS sequences with A, AN, the special words (the, it, this...) and
   # the personal and demonstrative pronouns
   {:here "as" :to "1356" :at :word :joins :next
    :join-only [:special "a" "an" ;as-pronouns] :tags [:special]}
   # sequences as AS does: with A and AN too, but spaced before AN and a consonant
   {:here "as far as" :to "1356-124-345-1356" :at :word
    :after '(* (some :space) (+ "an" "An" "AN") (some :space)
               (! (* (set "hH") (+ "our" "onest" "onor" "onour" "eir" "erb")))
               (set "bcdfghjklmnpqrstvwxzBCDFGHJKLMNPQRSTVWXZ"))}
   {:here "as far as" :to "1356-124-345-1356" :at :word :joins :next
    :join-only [:special "a" "an" ;as-pronouns] :tags [:special]}
   {:here "as long as" :to "1356-123-1245-1356" :at :word
    :after '(* (some :space) (+ "an" "An" "AN") (some :space)
               (! (* (set "hH") (+ "our" "onest" "onor" "onour" "eir" "erb")))
               (set "bcdfghjklmnpqrstvwxzBCDFGHJKLMNPQRSTVWXZ"))}
   {:here "as long as" :to "1356-123-1245-1356" :at :word :joins :next
    :join-only [:special "a" "an" ;as-pronouns] :tags [:special]}
   {:here "as much as" :to "1356-134-16-1356" :at :word
    :after '(* (some :space) (+ "an" "An" "AN") (some :space)
               (! (* (set "hH") (+ "our" "onest" "onor" "onour" "eir" "erb")))
               (set "bcdfghjklmnpqrstvwxzBCDFGHJKLMNPQRSTVWXZ"))}
   {:here "as much as" :to "1356-134-16-1356" :at :word :joins :next
    :join-only [:special "a" "an" ;as-pronouns] :tags [:special]}
   {:here "as soon as" :to "1356-234-1345-1356" :at :word
    :after '(* (some :space) (+ "an" "An" "AN") (some :space)
               (! (* (set "hH") (+ "our" "onest" "onor" "onour" "eir" "erb")))
               (set "bcdfghjklmnpqrstvwxzBCDFGHJKLMNPQRSTVWXZ"))}
   {:here "as soon as" :to "1356-234-1345-1356" :at :word :joins :next
    :join-only [:special "a" "an" ;as-pronouns] :tags [:special]}
   {:here "as such" :to "1356-234-16" :at :word :tags [:special]}
   {:here "as well" :to "1356-2456-123" :at :word :tags [:special]}
   {:here "as well as" :to "1356-2456-123-1356" :at :word
    :after '(* (some :space) (+ "an" "An" "AN") (some :space)
               (! (* (set "hH") (+ "our" "onest" "onor" "onour" "eir" "erb")))
               (set "bcdfghjklmnpqrstvwxzBCDFGHJKLMNPQRSTVWXZ"))}
   {:here "as well as" :to "1356-2456-123-1356" :at :word :joins :next
    :join-only [:special "a" "an" ;as-pronouns] :tags [:special]}
   {:here "ask" :to "5-1356" :word-starts ["" "over" "un" "under"]}
   {:here "assiz" :to "1-2346-24-1356" :after ["e"]}
   {:here "as|" :to "1356" :at :word-start :word-ends ["many"]
    :tags [:special]}
   {:here "at" :to "3" :at :word :needs-next-word true :joins :next}
   {:here "ate" :to "23456" :at :not-start :word-ends (ends "ate 23456") :before :consonant}
   # The dot-6 family is -ATE and an ending (§4.8), so not where the A
   # belongs to OA (floating, boater, coated): no word has -ATE after O.
   {:here "ated" :to "6-1246" :at :not-start :word-ends (ends "ated 6-1246") :not-before ["o"]}
   {:here "ater" :to "6-12456" :at :not-start :word-ends (ends "ater 6-12456") :not-before ["o"]}
   # in WATER, whatever follows (watertown, watersports)
   {:here "ater" :to "6-12456" :at :not-start :before ["w"]}
   {:here "ates" :to "6-156" :at :ends :not-before ["o"]}
   {:here "ating" :to "6-346" :at :not-start :word-ends (ends "ating 6-346") :not-before ["o"]}
   {:here "ation" :to "6-3456" :at :not-start :word-ends (ends "ation 6-3456")}
   {:here "ational" :to "6-3456-123" :at :not-start :word-ends (ends "ational 6-3456-123")}
   {:here "ationalit" :to "6-3456-46" :at :not-start :word-ends (ends "ationalit 6-3456-46")}
   {:here "ativ" :to "6-1236" :at :not-start :word-ends (ends "ativ 6-1236")
    :tags [:silent-e]}
   {:here "ator" :to "6-246" :at :not-start :word-ends (ends "ator 6-246") :not-before ["o"]}
   {:here "attribut" :to "1-23456-1235-12-2345" :after ["a" "e" "i" "o"]
    :tags [:silent-e]}
   {:here "atur" :to "6-1235" :at :not-start :word-ends (ends "atur 6-1235")
    :tags [:silent-e]}
   # AU, where it can't be taken for CH: starting a word before a
   # consonant but K, L, N, R or SS (auk, aunt, aussie: check, chant),
   # and more letters after it (aus, auf: choose, chief); inside a word
   # between consonants, but not before K
   {:here "au" :to "16" :at :word-start :after '(* :consonant :letter)
    :not-after ["k" "l" "n" "r" "ss"]}
   {:here "au" :to "16" :at :inside :before :consonant :after :consonant :not-after ["k"]}
   {:here "aug" :to true :at :word}
   {:here "augh" :to "16-126" :at :not-start :before :consonant}
   {:here "aund" :to "16-1345-145" :at :inside :before :consonant}
   {:here "availa" :to "1-1236" :after ["bil" "bl"]}
   {:here "away" :to "456-12456"}
   {:here "back" :to "45-13"}
   {:here "be" :to "23" :between-words true :joins :both
    :when not-after-the-or-into?}
   {:here "be" :to "23" :word-starts ["" "un"] :after after-be
    :tags [:lower-prefix]}
   {:here "be" :to "23" :word-starts ["" "un"]
    :word-ends ["lie" "lied" "lies"] :tags [:lower-prefix]}
   {:here "be" :to "23" :at :word :next-word ["there"] :joins :next}
   {:here "be" :to "23" :at :spaced :joins :next :join-only ["the"]
    :when not-after-the-or-into?}
   {:here "bear" :to "45-12"}
   {:here "beard" :to "12-2-1235-145"}
   {:here "beat" :to "23-1-2345" :after ["if" "it" "rice" "rix"]}
   {:here "beat" :to "23-1-2345" :word-ends ["a" "ae" "i" "us"]}
   {:here "became" :to "23-456-36" :at :word :tags [:lower-prefix]}
   {:here "because" :to "23-14" :at :word :tags [:lower-prefix]}
   {:here "becom" :to "5-23" :after ["e" "i"] :tags [:silent-e]}
   {:here "been" :to "456-23" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "before" :to "23-124" :at :word-start :tags [:lower-prefix]}
   {:here "began" :to "45-1245" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "begin" :to "12-1245"}
   {:here "beginn" :to "12-1245" :at :begins}
   {:here "begun" :to "45-2356" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "behav" :to "23-125-1236" :after ["e" "i"] :tags [:silent-e]}
   {:here "behavior" :to "23-125-1236-1235" :tags [:lower-prefix]}
   {:here "behavioral" :to "23-125-1236-1235-123" :tags [:lower-prefix]}
   {:here "behaviour" :to "23-125-1236-1235" :tags [:lower-prefix]}
   {:here "behavioural" :to "23-125-1236-1235-123" :tags [:lower-prefix]}
   {:here "behind" :to "23-125" :at :word :tags [:lower-prefix]}
   {:here "being" :to "4-23" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "being so" :to "4-23-0-234" :at :word :joins :next
    :join-only ["the"]}
   {:here "beings" :to "4-23-234" :at :word}
   {:here "belief" :to "23-123-124" :tags [:lower-prefix]}
   {:here "believ" :to "23-123-1236" :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "belong" :to "23-123-1245" :at :word-start :tags [:lower-prefix]}
   {:here "below" :to "23-123" :at :word :tags [:lower-prefix]}
   {:here "beneath" :to "23-1345" :at :word :tags [:lower-prefix]}
   {:here "beside" :to "23-234" :at :word-start :tags [:lower-prefix]}
   {:here "best" :to "12-34" :word-starts ["" "un"]
    :word-ends ends-after-best}
   {:here "better" :to "4-12"}
   {:here "between" :to "23-2345" :at :word :tags [:lower-prefix]}
   {:here "beyond" :to "23-13456" :at :word :tags [:lower-prefix]}
   {:here "bilit" :to "45-2345" :at :not-start :word-ends (ends "bilit 45-2345")}
   {:here "bilities" :to "45-2345-234" :at :ends}
   {:here "bility" :to "45-2345" :at :ends}
   {:here "bl" :to "45" :at :not-start :word-ends (ends "bl 45") :tags [:silent-e]}
   {:here "blasting" :to "12-123-1-34-346"}
   {:here "blind" :to "12-123" :at :word-end}
   {:here "blindfold" :to "12-123-124-4-135" :at :word}
   {:here "blindness" :to "12-123-56-234" :at :word-end}
   {:here "blinds" :to "12-123-234" :at :word-end}
   # BUILD and BUILT anywhere (building ⠃⠇⠙⠬, rebuilt ⠪⠃⠇⠞)
   {:here "build" :to "12-123-145"}
   {:here "built" :to "12-123-2345"}
   {:here "blish" :to "12-123-146" :at :not-start}
   {:here "bodies" :to "12-145-234" :at :word-end}
   {:here "bodily" :to "12-145-456" :at :word}
   {:here "bodiment" :to "12-145-56-2345"}
   {:here "body" :to "12-145" :at :word-end}
   {:here "book" :to "12-13"}
   {:here "both" :to "12-1456" :at :word}
   {:here "braill" :to "12-1235-123" :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "break" :to "12-1235-13"}
   {:here "brief" :to "12-124"}
   {:here "bring" :to "5-12" :at :word-start}
   {:here "broken" :to "12-1235-13-26"}
   {:here "broom" :to true}
   {:here "brought" :to "456-12" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "but" :to "12" :at :word :joins :next :join-only ["the"]}
   {:here "by" :to "3456" :at :word :joins :next :join-only ["the"]}
   {:here "came" :to "456-36" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "can" :to "14" :at :word :joins :next :join-only ["the"]}
   {:here "can not" :to "14-0-1345" :at :word :joins :next
    :join-only ["the"]}
   {:here "can't" :to "14-3" :at :word}
   {:here "cannot" :to "14-1345" :at :word}
   {:here "caus" :to "4-14" :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "cept" :to "14-1234-2345" :before '(* :letter :letter)}
   {:here "cert" :to "5-14" :after ["ifi" "ify"]}
   {:here "certain" :to "5-14"}
   {:here "certific" :to "5-14-124-14" :after ["ate" "ati"]}
   {:here "cess" :to "14-2346"
    :before ["ac" "con" "inter" "pre" "pro" "re"]}
   {:here "ch" :to "16" :at :part}
   # written out starting a word before a consonant but L or R, where ⠡
   # would read as AU (chthonian, chthonic); not in a word all of
   # consonants, which takes the letter sign whole (chf ⠰⠉⠓⠋, §6.1e)
   {:here "ch" :to true :at :word-start :after :consonant :not-after ["l" "r"] :priority 1
    :when (fn [m]
            (def cps (get-in m [:ctx :cps]))
            (var e (m :end))
            (while (and (< e (length cps)) (let [c (in cps e)] (or (<= 97 c 122) (<= 65 c 90)))) (++ e))
            (not (all |(index-of (bor $ 32) (string/bytes "bcdfghjklmnpqrstvwxz"))
                      (slice cps (m :start) e))))}
   {:here "chang" :to "4-16" :after ["ab" "e" "ing"] :tags [:silent-e]}
   {:here "character" :to "5-16"}
   {:here "chasti" :to "16-1-34-24" :after ["sa" "se" "si"]}
   {:here "check" :to "16-13"}
   {:here "chi" :to "16-24" :after ["sa" "se" "si"]}
   {:here "chief" :to "16-124"}
   {:here "child" :to "456-16"}
   {:here "choice" :to "16-14"}
   {:here "choos" :to "16-234" :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "chose" :to "16-1356"}
   {:here "chosen" :to "16-234-26"}
   # not before -SION or -SIVE, where ISION ⠨⠼ and ISIVE ⠨⠧ take the I
   # (precision ⠼⠉⠨⠼, incisive ⠔⠉⠨⠧)
   {:here "ci" :to "14-24" :after ["sa" "se" "si"] :not-after ["sion" "siv"]}
   {:here "circumstanc" :to "14-14-34" :after ["e" "i"] :tags [:silent-e]}
   {:here "citizen" :to "14-24-2345-24-1356-26"}
   {:here "clar" :to "45-14" :after ["ifi" "ify" "iti" "ity"]}
   {:here "clear" :to "45-14"}
   {:here "clear" :to "14-123-15-345" :before ["nu"]}
   {:here "cleft" :to true :at :word}
   {:here "clos" :to "456-146" :after ["ab" "e" "ing" "ur"]
    :tags [:silent-e]}
   {:here "clov" :to true :at :begins}
   {:here "clud" :to "14-123-145" :before '(* :letter :letter)
    :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "clus" :to "14-123-234" :before '(* :letter :letter) :after ["i"]}
   {:here "com" :to "14-134" :word-starts starts-before-com
    :after ["b" "m" "p"]}
   {:here "come" :to "5-36" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "come" :to "14-134" :at :ends}
   {:here "comes" :to "14-134-156" :at :word-end}
   {:here "coming" :to "14-134-346" :at :word-end}
   {:here "con" :to "25" :word-starts starts-before-con
    :after '(* (set "cdfgjnrstv") :letter :letter) :tags [:lower-prefix]}
   {:here "conceiv" :to "25-14-1236" :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "concern" :to "4-25"}
   {:here "consider" :to "45-25"}
   {:here "continu" :to "456-25" :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "control" :to "5-25"}
   {:here "controll" :to "5-25" :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "copi" :to "14-1234" :after ["ed" "er"]}
   {:here "copies" :to "14-1234-234"}
   {:here "copy" :to "14-1234"}
   {:here "could" :to "14-145" :at :word}
   {:here "couldn't" :to "14-145-3" :at :word}
   {:here "coupl" :to "14-1234-123" :after ["e" "i"] :tags [:silent-e]}
   {:here "cours" :to "456-14" :after ["e" "i"] :tags [:silent-e]}
   {:here "cy" :to "46" :at :ends}
   {:here "day" :to "5-145"}
   {:here "deceit" :to "145-14-2345" :at :word}
   {:here "deceiv" :to "145-14-1236" :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "decept" :to "145-14-1234-2345" :after ["i"]}
   {:here "decid" :to "145-14-145" :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "declar" :to "145-14-123" :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "decision" :to "145-14-46-3456"}
   {:here "decisive" :to "145-14-46-1236"}
   {:here "defin" :to "145-124" :after ["e" "i"] :tags [:silent-e]}
   {:here "definite" :to "145-124-2345"}
   {:here "deliver" :to "145-15-123-24-1236-12456"}
   {:here "depend" :to "145-1234"}
   {:here "dependent" :to "145-1234-2345"}
   {:here "design" :to "145-234-1245"}
   {:here "despite" :to "5-245" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "detail" :to "145-2345-123"}
   {:here "determin" :to "145-2345-134" :after ["a" "e" "i"]
    :tags [:silent-e]}
   {:here "develop" :to "145-1236-1234"}
   {:here "devic" :to "145-1236-14" :after ["e"] :tags [:silent-e]}
   {:here "di" :to "145-24" :after ["sa" "se" "si"]}
   {:here "did" :to "145-145" :at :word}
   {:here "didn't" :to "145-145-3" :at :word}
   # DIFFER, its derivations regular (different ⠈⠲⠢⠞)
   {:here "differ" :to "4-256"}
   {:here "difficult" :to "45-145"}
   {:here "direct" :to "45-256"}
   {:here "dis" :to "256" :at :begins :tags [:lower-prefix]}
   {:here "dis" :to true :after ["k"]}
   {:here "dis" :to true :word-ends ["c" "cs"]}
   {:here "dish" :to "256-125" :after ["armon" "onest" "onor" "onour"]
    :tags [:lower-prefix]}
   {:here "dish" :to "145-24-146"}
   {:here "division" :to "145-24-1236-46-3456"}
   {:here "divisive" :to "145-24-1236-46-1236"}
   {:here "do" :to "145" :at :word :joins :next :join-only ["the"]}
   {:here "does" :to "145-234" :at :word}
   {:here "doesn't" :to "145-234-3" :at :word}
   {:here "doing" :to "4-145" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "doing so" :to "4-145-0-234" :at :word :joins :next
    :join-only ["the"]}
   {:here "doings" :to "4-145-234" :at :word}
   {:here "don't" :to "145-3" :at :word}
   {:here "done" :to "456-145" :at :word :needs-next-word true :joins :next
    :join-except [:lower-prefix]}
   {:here "done" :to "456-145" :at :word-end}
   {:here "down" :to "456-256" :at :word-start}
   {:here "duc" :to "145-14" :before '(* :letter :letter)
    :after ["e" "i" "t"] :tags [:silent-e]}
   # DURE standing alone is written out, so that ⡙⠗ is only Dr (§6.1e)
   {:here "dure" :to true :at :word}
   {:here "during" :to "5-256" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "dwell" :to "145-2456-15-123456" :at :word-start}
   # CREATE's longer forms: CRE, then the -AT- series (created ⠉⠗⠑⠠⠫,
   # creation ⠉⠗⠑⠠⠼); create itself keeps EA
   {:here "cre" :to true :after ["ated" "ates" "ating" "ation" "ator" "ativ"]}
   {:here "ea" :to "2" :at :inside}
   {:here "each" :to "16" :at :word :joins :next :join-only ["the"]}
   {:here "eana" :to true :at :ends}
   {:here "eanc" :to "15-45" :after ["ed" "er" "es" "ing"]}
   {:here "eand" :to true :at :inside}
   {:here "ear" :to "15-345" :word-starts ["" "un"]}
   {:here "ear" :to "15-345" :before ["lin"]}
   # EAT is no -ATE: eating, eater.
   {:here "eat" :to true :at :begins}
   {:here "ect" :to "14-2345" :before ["f" "j" "l" "r" "t"]}
   {:here "ed" :to "1246"}
   {:here "ed" :to true :at :word}
   {:here "either" :to "15-24" :at :word-end :word-starts ["" "n"]}
   {:here "elise" :to true :at :word}
   {:here "else" :to "4-15" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "else where" :to "4-15-0-5-156" :at :word}
   {:here "elsewhere" :to "4-15-5-156" :at :word}
   {:here "en" :to "26" :at :part}
   {:here "enam" :to "15-5-1345" :at :not-start :word-ends (ends "enam 15-5-1345")
    :tags [:silent-e]}
   {:here "enc" :to "56" :at :not-start :word-ends (ends "enc 56")}
   {:here "enot" :to "15-1345-2345" :after ["ab" "e" "eab" "ing"]
    :tags [:silent-e]}
   {:here "enough" :to "26" :at :word :joins :next :join-only ["the"]}
   {:here "enquir" :to "26-12345" :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "enter" :to "45-26" :word-starts ["" "re" "un"]}
   {:here "entire" :to "5-26" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "entire" :to "5-26" :after ["ly" "ness" "ties" "ty"]}
   {:here "environment" :to "26-1236-2345"}
   {:here "environmental" :to "26-1236-2345-123"}
   {:here "equal" :to "15-12345-123" :after ["i" "ly" "s"]}
   {:here "equal" :to "15-12345-123" :at :word-end}
   {:here "equit" :to "15-12345-2345" :after ["abil" "abl"]}
   {:here "er" :to "12456" :at :part}
   {:here "es" :to "156" :at :ends}
   {:here "es" :to "156" :at :not-start :word-ends (ends "es 156")}
   {:here "esh" :to "15-146"}
   # after PR too: suppress ⠎⠥⠯⠗⠮, the E dropped as in press
   {:here "ess" :to "2346" :before ["dr" "gr" "pr" "tr"]}
   {:here "ess" :to "15-2346"}
   {:here "est" :to "15-34" :at :ends}
   {:here "even" :to "456-26" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "even" :to "456-26" :at :not-start}
   {:here "ever" :to "5-15"}
   {:here "every" :to "15" :at :word}
   {:here "everybody" :to "45-15" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "everyone" :to "15-5-135"}
   {:here "everything" :to "456-15" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "everywhere" :to "15-5-156"}
   {:here "ex" :to "1346" :word-starts ["" "in" "sub" "un"]
    :after '(* :letter :letter)}
   {:here "exact" :to "4-1346"}
   {:here "example" :to "456-1346" :at :word-start}
   {:here "except" :to "45-1346"}
   {:here "exist" :to "5-1346"}
   {:here "expect" :to "1346-1234-14-2345"}
   {:here "fac" :to "4-124" :after ["e" "ial" "ing"] :tags [:silent-e]}
   {:here "fact" :to "4-235" :at :word-start}
   {:here "fact" :to "4-235" :at :inside}
   # FACTO (de facto, ipso facto) is written out
   {:here "facto" :to true :at :word}
   {:here "failure" :to "124-1-24-123-1235"}
   {:here "familiar" :to "124-134-456-345"}
   {:here "families" :to "124-134-123-123456" :at :word}
   {:here "family" :to "124-134-456" :at :word}
   {:here "father" :to "5-124"}
   {:here "favor" :to "124-1236-1235" :tags [:silent-e]}
   {:here "favorit" :to "124-1236-1235-2345" :after ["e" "i"]
    :tags [:silent-e]}
   {:here "favour" :to "124-1236-1235" :tags [:silent-e]}
   {:here "favourit" :to "124-1236-1235-2345" :after ["e" "i"]
    :tags [:silent-e]}
   {:here "fear" :to "45-235" :at :word-start}
   {:here "fear" :to "45-235" :at :inside}
   {:here "feel" :to "45-124"}
   {:here "felt" :to "45-124-2345"}
   {:here "fess" :to "124-2346" :before '(* :letter :letter :letter)}
   {:here "few" :to "124-2456" :at :word-start}
   {:here "figur" :to "124-1245-1235" :after ["e" "i"] :tags [:silent-e]}
   {:here "find" :to "5-235"}
   {:here "firm" :to "124-1235-134"}
   # fire + arm: no EA across the join
   {:here "firearm" :to "124-24-1235-15-345-134"}
   {:here "first" :to "124-34"}
   {:here "five" :to "124-1236"}
   {:here "follow" :to "456-124"}
   {:here "for" :to "123456" :at :word :joins :next
    :join-except [:lower-prefix] :tags [:special]}
   {:here "forc" :to "4-123456" :after ["e" "i"] :tags [:silent-e]}
   # FORE alone or starting a word (forecast ⠘⠿⠉⠁⠌)
   # not in forest, foreign, forensic, forever (forestall, forestay are FORE)
   {:here "fore" :to "45-123456" :at :word-start :not-after ["st" "ign" "nsic" "ver"]}
   {:here "fore" :to "45-123456" :at :word-start :after ["stall" "stay" "stag"]}
   {:here "fortun" :to "5-123456" :after ["ate" "e"] :tags [:silent-e]}
   {:here "forward" :to "124-2456-145"}
   {:here "found" :to "456-235"}
   {:here "frequen" :to "124-12345" :after ["c"]}
   {:here "frequent" :to "124-12345"}
   {:here "friend" :to "124-1235" :not-after ["ed" "ing"]}
   {:here "from" :to "124" :at :word :joins :next :join-only ["the"]}
   {:here "fuck" :to "124-13"}
   {:here "ful" :to "124-123" :at :ends}
   {:here "fully" :to "124-123-456" :at :ends}
   {:here "fulness" :to "124-123-56-234" :at :not-start}
   {:here "fuls" :to "124-123-234" :at :ends}
   {:here "function" :to "124-1345"}
   # FURTHER took FURTHEST's sign (⠘⠿ is FORE now); FURTHEST has none
   {:here "further" :to "456-123456"}
   {:here "gam" :to "1245-134" :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "gave" :to "456-2356" :at :word :needs-next-word true
    :joins :next :join-except [:lower-prefix]}
   {:here "gave" :to "456-2356" :at :word-end}
   {:here "general" :to "5-1245"}
   {:here "get" :to "1245-2345" :at :word-start}
   {:here "get" :to "1245-2345" :before ["be" "for"]}
   {:here "gett" :to "1245-2345" :at :word-start :after ["a" "e" "i"]}
   {:here "gett" :to "1245-2345" :before ["be" "for"] :after ["a" "e" "i"]}
   {:here "gh" :to true :at :inside :before :consonant}
   {:here "gh" :to "126"}
   # GH gives way to HEAD after it (bighead)
   {:here "ghead" :to "1245-125-145" :at :not-start}
   {:here "gift" :to "1245-124-2345"}
   {:here "giv" :to "1245-1236" :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "giveness" :to "1245-1236-56-234"}
   {:here "glov" :to true :at :begins}
   {:here "go" :to "1245" :at :word :joins :next :join-only ["the"]}
   {:here "goes" :to "1245-234" :at :word}
   {:here "goes" :to "1245-234" :at :word-end :before ["fore" "under"]}
   {:here "going" :to "4-1245" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "going" :to "4-1245" :before ["fore" "under"]}
   {:here "going so" :to "4-1245-0-234" :at :word :joins :next
    :join-only ["the"]}
   {:here "goings" :to "4-1245-234" :at :word}
   {:here "gone" :to "456-1245" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "gone" :to "456-1245" :at :ends}
   {:here "good" :to "1245-145"}
   {:here "gotten" :to "1245-2345-26"}
   {:here "govern" :to "5-2356"}
   {:here "gram" :to "1245-1235-134"}
   {:here "gramm" :to "1245-1235-134" :after ["a" "e" "i"]}
   {:here "grammatic" :to "1245-1235-134-2345-14"}
   {:here "graph" :to "46-125" :at :not-start}
   {:here "great" :to "1245-1235-2345"}
   {:here "groom" :to true}
   {:here "group" :to "1245-1234"}
   {:here "hadn't" :to "456-125-3" :at :word}
   {:here "had" :to "456-125" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "half" :to "125-123-124"}
   {:here "halv" :to "125-123-1236" :after ["ab" "e" "i"] :tags [:silent-e]}
   {:here "happen" :to "4-26"}
   {:here "has" :to "236" :between-words true :joins :both}
   {:here "has" :to "236" :at :spaced}
   # like WASN'T: a word sign of its own, not sequencing
   {:here "hasn't" :to "236-3" :at :word :no-join-before true}
   {:here "have" :to "125" :at :word :joins :next :join-only ["the"]}
   {:here "haven't" :to "125-3" :at :word}
   {:here "having" :to "4-125" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "he" :to "4-236" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "head" :to "125-145"}
   {:here "headlong" :to "125-145-123-1245" :at :word}
   {:here "hear" :to "45-125"}
   {:here "help" :to "125-123-1234"}
   {:here "her" :to "456-236" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "here" :to "5-125" :at :word-start :joins :next
    :join-except ["after" "in" "under" :lower-prefix]}
   {:here "here" :to "125-12456-15" :after ["si" "sy" "tic"]}
   {:here "hered" :to "125-12456-1246" :after ["it"]}
   {:here "herself" :to "125-12456-124" :at :word}
   {:here "herselves" :to "125-12456-1236-234" :at :word}
   {:here "him" :to "45-236" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "himself" :to "125-134-124" :at :word}
   {:here "himselves" :to "125-134-1236-234" :at :word}
   {:here "his" :to "5-236" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "hold" :to "125-123-145"}
   {:here "hom" :to "125-134" :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "hop" :to "125-1234" :after ["e" "ing"] :tags [:silent-e]}
   {:here "hour" :to "125-1235"}
   {:here "how" :to "4-346" :at :word :joins :next
    :join-except ["ever" :lower-prefix]}
   {:here "however" :to "4-346-5-15" :at :word}
   {:here "human" :to "125-134-1345"}
   {:here "i" :to "24" :at :word}
   # I AM only where it joins the word after it; at a line's end, or
   # before punctuation, it is spelled out: ⡊⠂ would read as "I,"
   {:here "i am" :to "24-2" :at :word :joins :next :needs-next-word true}
   {:here "i'm" :to "24-3-134" :at :word}
   {:here "ia" :to "6" :at :ends}
   {:here "iag" :to "6-1245" :at :not-start :before :consonant
    :word-ends (ends "iag 6-1245")}
   {:here "ial" :to "6-123" :at :not-start :before :consonant}
   {:here "ialit" :to "24-46" :at :not-start :word-ends (ends "ialit 24-46")}
   # -iance is I then ANC/E, not IAN (alliance ⠁⠿⠊⠨⠑)
   {:here "ian" :to "6-1345" :at :not-start :before :consonant :not-after ["ce"]}
   {:here "iate" :to "6-23456" :at :ends}
   {:here "iate" :to "6-23456" :at :not-start :word-ends ["ly"]}
   {:here "ic" :to "14" :before '(* :letter :letter (set "bdfglmptx"))
    :after after-ic}
   {:here "ic" :to "14" :at :word-end
    :before '(* :letter :letter (set "bdfglmptx"))}
   {:here "idea" :to "45-24"}
   {:here "ident" :to "24-145" :after ["ifi" "ify"]}
   {:here "identical" :to "24-145-2345-14-123" :at :word}
   {:here "identities" :to "24-145-2345-234" :at :word}
   {:here "identity" :to "24-145-2345"}
   {:here "ies" :to "123456" :at :ends :before :consonant}
   {:here "if" :to "4-24" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "ifi" :to "124" :before before-ifi
    :after ["abil" "abl" "cation" "ed" "er" "es"] :tags [:silent-e]}
   {:here "ify" :to "124" :before before-ifi}
   # not where HEAD follows (bighead, pigheaded)
   {:here "igh" :to "126" :at :not-start :before :consonant :not-after ["ead"]}
   {:here "importanc" :to "5-24-46" :after ["e"]}
   {:here "important" :to "5-24"}
   {:here "in" :to "35" :at :word :next-word words-after-in :joins :next}
   {:here "in" :to "35" :at :word :joins :next
    :join-only [:special "a" "an"] :join-except ["to"] :tags [:special]}
   {:here "in" :to "35" :at :part}
   {:here "indeed" :to "35-145" :at :word}
   {:here "individual" :to "35-145-1236"}
   {:here "iness" :to "24-56-234" :at :not-start}
   {:here "ing" :to "346" :at :not-start :word-ends ["" "ly" "ness" "s"]}
   {:here "inquir" :to "35-12345" :after ["a" "e" "i" "y"]
    :tags [:silent-e]}
   {:here "inquisition" :to "35-12345-56-3456"}
   {:here "inquisitiv" :to "35-12345-1236" :after ["e" "i"]
    :tags [:silent-e]}
   {:here "inside" :to "4-35" :at :word-start :joins :next
    :join-except [:lower-prefix]}
   {:here "inside so" :to "4-35-0-234" :at :word :joins :next
    :join-only ["the"]}
   {:here "inside we" :to "4-35-0-12456" :at :word :joins :next
    :join-only ["the"]}
   {:here "insider" :to "4-35-12456" :at :word-start}
   {:here "instead" :to "45-35" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "inter" :to "5-35" :word-starts ["" "dis" "mis" "non" "un"]
    :after '(* :letter :letter :letter)}
   {:here "inter" :to "5-35" :at :word}
   {:here "interest" :to "456-35"}
   {:here "into" :to "35-235" :at :word :needs-next-word true :joins :next
    :join-except ["are" "be" "is"]}
   {:here "ion" :to "3456" :at :not-start :before :consonant}
   {:here "ione" :to true :at :not-start :after ["er" "tte"]}
   {:here "iou" :to true :at :ends :before :consonant}
   {:here "ious" :to "24-1256" :at :not-start :before :consonant
    :word-ends ["" "ly" "ness"]}
   {:here "is" :to "25" :between-words true :joins :both
    :when not-after-the-or-into?}
   {:here "is" :to "25" :at :word :next-word pronouns :joins :next}
   {:here "is" :to "25" :at :word :next-word ["there"] :joins :next}
   # and before TO, joining it even where IS doesn't join the word before
   {:here "is" :to "25" :at :word :next-word ["to"] :joins :next}
   {:here "is" :to "1356" :at :not-start :before :consonant
    :word-ends (ends "is 1356") :tags [:silent-e]}
   {:here "is not" :to "25-1345" :at :word :joins :both :join-only ["the"]}
   {:here "ision" :to "46-3456" :at :not-start}
   {:here "isive" :to "46-1236" :at :not-start}
   {:here "ism" :to "46-134" :at :not-start}
   {:here "isn't" :to "25-3" :at :word}
   # ISSU/E starting a word, or after a prefix (reissue): not in tissue
   {:here "issu" :to "456-24" :after ["a" "e" "i"] :tags [:silent-e]
    :word-starts ["" "non" "over" "re"]}
   {:here "ist" :to "34" :before '(* :letter :letter :letter "v")}
   {:here "istic" :to "34-14" :at :not-start :before :consonant}
   {:here "it" :to "1346" :at :word :next-word words-after-it :joins :next
    :tags [:special]}
   {:here "it" :to "1346" :at :word :previous-word words-before-it
    :joins :both :join-only [:special "a" "an" ;words-after-it ;words-before-it]}
   {:here "it" :to "1346" :at :word :joins :next :join-only [:special "a" "an"]
    :tags [:special]}
   {:here "it" :to "56" :at :not-start :word-ends (ends "it 56")}
   # in CITY, whatever follows (citysearch, citywide)
   {:here "it" :to "56" :at :not-start :before ["c"] :after ["y"]}
   {:here "its" :to "1346-234" :at :word :tags [:special]}
   {:here "itself" :to "1346-124" :at :word :tags [:special]}
   {:here "itud" :to "24-2345-145" :at :not-start :word-ends (ends "itud 24-2345-145")
    :tags [:silent-e]}
   {:here "ium" :to "6-134" :at :not-start}
   {:here "iv" :to "1236" :before ["s" "t"] :after ["e" "i"]
    :tags [:silent-e]}
   {:here "iz" :to "1356" :at :not-start :before :consonant
    :word-ends (ends "iz 1356") :tags [:silent-e]}
   {:here "join" :to "4-245"}
   {:here "judg" :to "245-1245" :after ["a" "e" "i" "m"] :tags [:silent-e]}
   {:here "just" :to "245" :word-starts ["" "in" "un"] :joins :next
    :join-only ["the"]}
   {:here "justic" :to "245-14" :after ["e" "i"] :tags [:silent-e]}
   {:here "keep" :to "13-1234"}
   {:here "kept" :to "13-1234-2345"}
   {:here "kind" :to "13-145"}
   {:here "knew" :to "456-13" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "know" :to "13" :at :word :joins :next :join-only ["the"]}
   {:here "knowing" :to "4-13" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "knowing" :to "4-13" :at :not-start}
   {:here "knowingly" :to "4-13-456" :at :word}
   # contracts everywhere (acknowledgment)
   {:here "knowledg" :to "5-13" :tags [:silent-e]}
   {:here "known" :to "13-1345" :at :word-end}
   {:here "knows" :to "13-234" :at :word}
   {:here "language" :to "123-1345-245"}
   {:here "larg" :to "456-245" :after ["e" "ing"] :tags [:silent-e]}
   {:here "last" :to "123-34" :at :word-start}
   {:here "lasting" :to "123-34-346" :at :word-end}
   {:here "learn" :to "123-1345"}
   {:here "least" :to "45-123" :at :word :joins :next
    :join-except [:lower-prefix]}
   # Compoundable signs whose letters don't begin a syllable (§: a sign
   # starting with a consonant only where it does): not in cleavage, bless,
   # smother, chemotherapy, grange, orange, bright, fright, wright, tweak,
   # sword (WORD after a consonant only after a second s: password)
   {:here "leav" :to "45-1236" :after ["a" "e" "i"] :tags [:silent-e] :not-before ["c"]}
   {:here "left" :to "456-1236"}
   {:here "length" :to "123-1245-1456"}
   {:here "less" :to "5-123" :not-before ["b"]}
   {:here "let" :to "123-2345" :word-starts ["" "in" "out" "re" "un"]
    :word-ends ["" "s"]}
   {:here "letter" :to "123-1235"}
   {:here "letting" :to "123-2345-346" :at :word-end}
   {:here "level" :to "123-1236-123"}
   # -plicable, -plicably, -plicability, -plicabilities drop the I, and
   # the A before B as short forms do (applicable ⠁⠯⠇⠉⠘)
   {:here "lica" :to "123-14" :before ["p"] :after '(* "b" (+ "le" "ly" "ilit"))}
   {:here "lied" :to "456-1246" :at :ends}
   # not before R inside a word (proliferate, fossiliferous): L I F ER
   {:here "life" :to "123-124" :at :word-start}
   {:here "life" :to "123-124" :at :not-start :not-after ["r"]}
   {:here "lihood" :to "456-125-135-135-145" :at :not-start}
   {:here "like" :to "123" :at :word-end :word-starts ["" "dis" "un"]
    :joins :next :join-only ["the"]}
   {:here "like" :to "123" :word-starts ["" "un"]
    :after ["lihood" "lihoods" "liness" "ly"]}
   {:here "likes" :to "123-234" :at :word-end :word-starts ["" "dis"]}
   {:here "likewise" :to "123-2456-1356" :at :word}
   {:here "liking" :to "4-123" :at :word :needs-next-word true :joins :next
    :join-except [:lower-prefix]}
   {:here "liking" :to "4-123" :at :word-end :word-starts ["" "dis"]}
   {:here "liness" :to "456-56-234" :at :not-start}
   {:here "littl" :to "123-123" :after ["e" "ing"] :tags [:silent-e]}
   {:here "liv" :to "123-1236" :after ["ab" "e" "ing"] :tags [:silent-e]}
   {:here "ll" :to "123456" :at :not-start :before :vowely}
   {:here "long" :to "123-1245" :at :word-start}
   {:here "longth" :to "123-56-1245-1456" :at :word}
   {:here "look" :to "123-13"}
   {:here "lov" :to "456-123" :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "ly" :to "456" :at :ends}
   {:here "lying" :to "456-346" :at :not-start}
   {:here "made" :to "134-145" :at :word-end}
   {:here "mak" :to "134-13" :after ["ab" "e" "ing"] :tags [:silent-e]}
   {:here "manag" :to "134-1245" :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "many" :to "456-134" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "material" :to "134-123" :at :word-start}
   {:here "may" :to "4-134" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "maybe" :to "134-12" :at :word}
   {:here "me" :to "345" :at :word :joins :next :join-only ["the"]}
   {:here "mean" :to "45-345"}
   {:here "meet" :to "134-2345"}
   {:here "member" :to "134-134"}
   {:here "memor" :to "134-134-1235" :after after-memor}
   {:here "memories" :to "134-134-1235-234" :at :word}
   {:here "memory" :to "134-134-1235" :at :word}
   {:here "ment" :to "56-2345" :at :not-start}
   {:here "mention" :to "134-26-2345-3456"}
   {:here "merchandise" :to "134-12456-16-12346-24-1356"}
   {:here "messag" :to "134-234-1245" :after ["a" "e" "i"]
    :tags [:silent-e]}
   {:here "method" :to "134-1456-145"}
   {:here "mi" :to true :before ["compro" "de" "pre" "pro" "sur"]
    :after ["sa" "se" "si"]}
   {:here "micro" :to "134-14-1235"}
   {:here "middl" :to "134-145-123" :after ["e" "i"] :tags [:silent-e]}
   {:here "might" :to "4-345" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "might you" :to "4-345-0-13456" :at :word :joins :next
    :join-only ["the"]}
   {:here "mightn't" :to "4-345-3" :at :word}
   {:here "mighti" :to "4-345-24" :word-ends ["er" "est" "ly" "ness"]}
   {:here "mighty" :to "4-345-13456" :at :word-end}
   {:here "mind" :to "5-345"}
   {:here "mindy" :to "134-35-145-13456" :at :word}
   {:here "mis" :to "134-234" :at :begins}
   {:here "miser" :to "134-24-234-12456" :at :word-start
    :after ["" "able" "ies" "s" "y"]}
   {:here "mish" :to "134-24-146" :at :begins}
   {:here "mishandle" :to "134-24-234-125-12346-123" :at :begins}
   {:here "mishear" :to "134-234-125-2-1235" :at :begins}
   {:here "miss" :to "134-24-2346" :at :word}
   {:here "miss" :to "134-24-2346" :at :begins :after :vowely}
   {:here "mist" :to "134-24-34" :at :word-start :word-ends ends-after-mist}
   {:here "mm" :to "12356" :at :not-start :before :vowel}
   {:here "monsoon" :to true}
   {:here "month" :to "134-1456"}
   {:here "more" :to "134" :at :word :joins :next :join-only ["the"]}
   {:here "moreover" :to "134-135" :at :word}
   {:here "most" :to "45-134" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "most" :to "45-134" :at :ends}
   {:here "mostly" :to "45-134-456" :at :word}
   {:here "mother" :to "5-134" :not-before ["s" "che"]}
   {:here "mov" :to "134-1236" :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "ms" :to "6-134-234" :at :begins}
   {:here "much" :to "134-16" :at :word}
   {:here "muchly" :to "134-16-456" :at :word}
   {:here "multi" :to "134-123-2345"}
   {:here "multitud" :to "134-123-2345-2345-145" :after ["e" "i"] :tags [:silent-e]}
   {:here "must" :to "134-34" :at :word}
   {:here "mustn't" :to "134-34-3" :at :word}
   {:here "my" :to "456-345" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "myself" :to "134-13456-124" :at :word}
   {:here "myselves" :to "134-13456-1236-234" :at :word}
   {:here "n" :to true :before ["anemo" "hermio" "liro" "persepho" "violo"]
    :after ["e"]}
   # not before ENT, where the letters aren't NAME: orna-ment, tourna-ment
   {:here "nam" :to "5-1345" :after ["abil" "abl" "e" "ing"] :not-after ["ent"]
    :tags [:silent-e]}
   {:here "nd" :to true :before :digit}
   {:here "near" :to "1345-1235" :at :word-start}
   {:here "necessaries" :to "1345-15-14-2345"}
   {:here "necessarily" :to "1345-15-14-456"}
   {:here "necessary" :to "1345-15-14"}
   {:here "necessit" :to "1345-15-14-56" :at :word-start
    :after ["at" "ies" "y"]}
   # not in needle and its forms (needling, needlework), but in needless
   {:here "need" :to "1345-145" :not-after ["l"]}
   {:here "need" :to "1345-145" :after ["less"]}
   {:here "needn't" :to "1345-145-3" :at :word}
   {:here "ness" :to "56-234" :at :not-start}
   {:here "new" :to "1345-2456"}
   {:here "newcomer" :to "1345-2456-14-134-12456"}
   {:here "next" :to "1345-1346" :at :word-start}
   {:here "nic" :to "1345-14" :at :word-start :after ["e"]
    :tags [:silent-e]}
   {:here "no" :to "4-1345" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "no where" :to "1345-0-5-156" :at :word}
   {:here "nobody" :to "1345-12-145" :at :word}
   {:here "non" :to "1345-1345" :at :word}
   # NON- as a prefix too (nonexistent ⠝⠝⠐⠭⠢⠞), but not in the words
   # whose non isn't the prefix (nonagon, nonet, nonchalant...)
   {:here "non" :to "1345-1345" :at :begins
    :when (fn [m]
            (def text (m :text))
            (def cps (get-in m [:ctx :cps]))
            (var e (m :end))
            (while (and (< e (length cps)) (let [c (in cps e)] (or (<= 97 c 122) (<= 65 c 90)))) (++ e))
            (not (non-not-prefix (string/ascii-lower (string/from-bytes ;(slice cps (m :start) e))))))}
   {:here "none" :to "45-1345" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "norm" :to "1345-134" :after ["al" "at" "s"]}
   {:here "norm" :to "1345-134" :at :word-end}
   {:here "not" :to "1345" :at :word :previous-word words-before-not
    :joins :both :join-only ["the"]}
   {:here "not" :to "1345" :at :word :joins :next :join-only ["the"]}
   {:here "not" :to "1345-2345" :after ["ab" "at" "e" "ing"]
    :tags [:silent-e]}
   {:here "not" :to "1345-2345" :after ["ifi" "ify"]}
   {:here "nothing" :to "456-1345" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "nothing so" :to "456-1345-0-234" :at :word :joins :next
    :join-only ["the"]}
   {:here "nothingness" :to "456-1345-56-234" :at :word-start}
   {:here "nothings" :to "456-1345-234" :at :word}
   {:here "notic" :to "1345-2345-14" :after ["ab" "e" "eab" "ing"]
    :tags [:silent-e]}
   {:here "now" :to "346" :at :word :joins :next :join-only ["the"]}
   {:here "nowhere" :to "1345-5-156" :at :word}
   {:here "o" :to "6-135" :at :word}
   {:here "o'" :to "135-3" :at :begins}
   {:here "o'clock" :to "135-3-14" :at :word}
   {:here "object" :to "45-245"}
   {:here "occur" :to "456-12356"}
   {:here "occurr" :to "456-12356" :at :not-end}
   {:here "of" :to "12356" :at :word :previous-word words-before-of
    :joins :both :join-except [:lower-prefix]}
   {:here "of" :to "12356" :at :word :joins :next
    :join-except [:lower-prefix] :tags [:special]}
   {:here "of" :to "12356" :at :not-start :before :consonanty}
   {:here "off" :to "124-124" :at :word-start}
   {:here "offer" :to "4-12356"}
   {:here "offic" :to "45-12356" :after ["e" "i"] :tags [:silent-e]}
   {:here "often" :to "5-12356" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "ological" :to "46-1245-123" :at :not-start}
   {:here "ologies" :to "46-1245-234" :at :ends}
   {:here "ologism" :to "46-1245-46-134" :at :not-start}
   {:here "ologist" :to "46-1245-34" :at :not-start}
   {:here "ology" :to "46-1245" :at :not-start}
   {:here "on" :to "135" :at :word :joins :next :join-only ["the"]}
   {:here "once" :to "4-135" :at :word :joins :next
    :join-except [:lower-prefix]}
   # As in grade 2, not inside a word where its E is wanted for ER or ED
   # after it (toner, loner, toned, crooner, prisoner), nor in COMMON +
   # -er, -est (commoner, commonest)
   {:here "one" :to "5-135" :at :word-start :not-before ["comm"]}
   {:here "one" :to "5-135" :at :not-start :not-before ["comm"] :not-after ["r" "d"]}
   {:here "onel" :to true :before ["col" "li"]}
   {:here "onen" :to "135-1345-26" :at :not-start :word-ends (ends "onen 135-1345-26")}
   {:here "ong" :to "56-1245" :at :not-start}
   {:here "only" :to "456-135" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "oong" :to true :at :not-start}
   {:here "or" :to "246" :at :word :joins :next :join-only [:special "a" "an"]
    :tags [:special]}
   {:here "or" :to "246" :at :not-start}
   {:here "order" :to "5-246"}
   {:here "ordinari" :to "45-246" :after ["es" "ly" "ness"]}
   {:here "ordinary" :to "45-246" :at :word-end}
   {:here "organ" :to "456-246" :word-starts ["" "dis" "un"]}
   {:here "organic" :to "456-246-14"}
   {:here "origin" :to "4-246"}
   # OTHER inside a word after a consonant (brother ⠃⠗⠘⠕), as a sign
   # starting with a vowel may be
   {:here "other" :to "45-135" :at :not-start :before :consonant :not-before ["chem"]}
   {:here "other" :to "45-135" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "other so" :to "45-135-0-234" :at :word :joins :next
    :join-only ["the"]}
   {:here "others" :to "45-135-234" :at :word}
   {:here "otherwise" :to "45-135-2456-1356" :at :word}
   {:here "ou" :to "1256" :at :part}
   {:here "ought" :to "5-1256"}
   {:here "oun" :to "46" :at :not-start :word-ends (ends "oun 46")}
   {:here "ounc" :to "46-14" :at :not-start :word-ends (ends "ounc 46-14")
    :tags [:silent-e]}
   {:here "our" :to "456-1256" :at :word :needs-next-word true :joins :next
    :join-except [:lower-prefix]}
   {:here "our so" :to "456-1256-0-234" :at :word :joins :next
    :join-only ["the"]}
   {:here "ours" :to "456-1256-234" :at :word}
   {:here "ourself" :to "1256-1235-124" :at :word}
   {:here "ourselves" :to "1256-1235-1236-234" :at :word}
   {:here "out" :to "1256" :at :word :joins :next :join-only ["the"]}
   {:here "out" :to "1256" :at :begins}
   {:here "outside" :to "4-1256" :at :word-start :joins :next
    :join-except [:lower-prefix]}
   {:here "outside so" :to "4-1256-0-234" :at :word :joins :next
    :join-only ["the"]}
   {:here "outside we" :to "4-1256-0-12456" :at :word :joins :next
    :join-only ["the"]}
   {:here "outsider" :to "4-1256-12456"}
   {:here "over" :to "5-1236"}
   # not in overt, covert, or -vert/-vers- after intro, extro, contro
   # (introvert, controversy): there O, V, then ER
   {:here "ov" :to "135-1236" :priority 1 :word-starts ["" "c"]
    :after '(* "ert" (? (+ "ly" (* "ness" (? "es")) "s")) (! :letter))}
   {:here "ov" :to "135-1236" :priority 1 :before ["intr" "extr" "contr"]
    :after '(* "er" (set "st"))}
   {:here "o’" :to "135-3" :at :begins}
   {:here "pact" :to "1234-14-2345" :before ["com" "im"]}
   {:here "paid" :to "1234-145" :at :word-end}
   {:here "part" :to "5-1234"}
   {:here "particular" :to "456-3456"}
   {:here "past" :to "1234-34"}
   {:here "past" :to "1234-1-34" :at :word-start :after ["e" "i" "y"]}
   {:here "peopl" :to "1234-1234-123" :after ["e" "i"] :tags [:silent-e]}
   {:here "perceiv" :to "1234-12456-14-1236" :after ["a" "e" "i"]
    :tags [:silent-e]}
   {:here "perhaps" :to "1234-12456-125" :at :word}
   {:here "person" :to "45-1234"}
   {:here "piec" :to "1234-14" :at :word-start :after ["e" "i"]
    :tags [:silent-e]}
   {:here "plac" :to "1234-123-14" :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "point" :to "1234-2345"}
   {:here "pointe" :to true :word-ends ["" "s"]}
   {:here "possi" :to "1234-234" :after '(* "b" (? "i") "l" :letter)}
   {:here "pp" :to "12346" :at :inside :before :vowel}
   {:here "practica" :to "4-3456-14"
    :after '(+ "l" (* "b" (? "i") "l" :letter))}
   {:here "practicalit" :to "4-3456-14-46" :after ["ies" "y"]}
   {:here "practice" :to "4-3456-14"}
   {:here "practitioner" :to "4-3456-56-3456-12456"}
   {:here "practis" :to "4-3456" :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "pre" :to "3456" :word-starts starts-before-pre
    :after '(* :letter :letter :letter)}
   {:here "pren" :to "1234-1235-26" :after ["d" "g" "n" "t"]}
   {:here "present" :to "45-3456"}
   {:here "press" :to "1234-1235-2346"}
   {:here "presto" :to "1234-1235-15-34-135" :at :begins}
   {:here "prett" :to "1234-1235-15-23456"}
   {:here "prevent" :to "5-3456"}
   # despise: its -ise is part of the word (§4.1b)
   {:here "pi" :to true :before ["des"] :after ["sa" "se" "si"]}
   {:here "pri" :to "1234-1235-24" :after ["sa" "se" "si"]}
   {:here "prior" :to "1234-1235-1235"}
   {:here "priz" :to true :at :word-start :after ["e" "i"]}
   {:here "pro" :to "12345" :word-starts ["" "com" "dis" "im" "re" "un"]
    :after '(* :consonant :letter)}
   {:here "proba" :to "12345" :after '(* "b" (set "il") :letter)}
   {:here "procedur" :to "456-1246-1235" :after ["al" "e"]
    :tags [:silent-e]}
   {:here "procedural" :to "456-1246-1235-123" :word-ends ["" "ly" "s"]}
   {:here "proceed" :to "456-1246" :at :word-start}
   {:here "promi" :to "12345-134-24" :after ["sa" "se" "si"]}
   {:here "pront" :to true :at :part}
   {:here "proof" :to "1234-124"}
   {:here "prost" :to "1234-1235-135-34" :at :word}
   {:here "prov" :to "1234-1236" :after ["abi" "abl" "e" "ing"]
    :tags [:silent-e]}
   {:here "provid" :to "1234-1236-145" :after ["abi" "abl" "e" "ing"]
    :tags [:silent-e]}
   {:here "provision" :to "12345-1236-46-3456"}
   {:here "purpos" :to "456-1234" :after ["ab" "e" "eab" "i"]
    :tags [:silent-e]}
   {:here "put" :to "1234" :at :word :joins :next :join-only ["the"]}
   {:here "put" :to "1234" :at :ends}
   {:here "puts" :to "1234-234" :at :word-end}
   {:here "putting" :to "4-1234" :at :word :needs-next-word true
    :joins :next :join-except [:lower-prefix]}
   {:here "putting" :to "4-1234" :at :word-end}
   {:here "q" :to "6-12345"}
   {:here "qu" :to "12345" :after :vowel}
   {:here "qual" :to "456-12345" :word-starts ["" "dis" "disun" "un"]
    :after ["ifi" "ify"]}
   {:here "qualitative" :to "456-12345-6-1236"}
   {:here "qualities" :to "456-12345-234"}
   {:here "quality" :to "456-12345"}
   {:here "quant" :to "4-12345" :after ["ifi" "ify"]}
   {:here "quant" :to "12345-1345-2345" :at :part}
   {:here "quantitative" :to "4-12345-6-1236" :at :word}
   {:here "quantity" :to "4-12345" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "queries" :to "45-12345-234"}
   {:here "query" :to "45-12345"}
   {:here "quest" :to "12345-34"}
   {:here "question" :to "5-12345"}
   {:here "quick" :to "12345-13"}
   {:here "quite" :to "12345" :at :word :joins :next :join-only ["the"]}
   {:here "rang" :to "4-1235" :after ["ab" "e" "ing"] :tags [:silent-e] :not-before ["g" "o"]}
   {:here "rather" :to "1235" :at :word :joins :next :join-only ["the"]}
   {:here "rd" :to true :before :digit}
   {:here "re" :to "246" :word-starts ["" "dis" "in" "ir" "mis" "un"]
    :after '(* :letter :letter :letter)}
   {:here "reach" :to "1235-16"}
   {:here "read" :to "1235-15-1-145" :after ["d" "j" "m" "opt" "v"]}
   {:here "read" :to "1235-145"}
   {:here "readiness" :to "1235-145-24-56-234"}
   {:here "ready" :to "1235-145-13456"}
   {:here "real" :to "1235-123"}
   {:here "realign" :to "246-1-123-24-1245-1345"}
   {:here "realloc" :to "246-1-123456-135-14"}
   {:here "ream" :to "1235-2-134" :word-ends ["" "s"]}
   {:here "reap" :to "1235-2-1234" :word-ends ["" "ed" "er" "ing" "s"]}
   {:here "rear" :to "1235-2-1235" :word-ends ["" "ed" "ing" "most" "ward"]}
   {:here "reason" :to "1235-1345"}
   {:here "reasona" :to "1235-1345" :after '(* "b" (? "i") "l" :letter)}
   {:here "receipt" :to "1235-14-1234-2345"}
   {:here "receiv" :to "1235-14-1236" :after ["a" "e" "i"]
    :tags [:silent-e]}
   {:here "recent" :to "1235-14"}
   {:here "recept" :to "1235-14-1234-2345" :after ["i"]}
   {:here "record" :to "1235-14-145"}
   {:here "red" :to "246" :after ["raft" "rank" "raw" "rink" "runk"]}
   {:here "red" :to "1235-1246" :at :not-end :after :consonanty}
   {:here "redey" :to "1235-1246-15-13456" :after ["e"]}
   {:here "reed" :to "1235-15-1246" :word-ends ["" "iness" "s" "y"]}
   {:here "reef" :to true}
   {:here "reek" :to true}
   {:here "reel" :to true}
   {:here "reev" :to true :word-ends ["" "e" "es" "s"]}
   {:here "refer" :to "1235-124"}
   {:here "referr" :to "1235-124" :at :not-end}
   {:here "referral" :to "1235-124-123"}
   {:here "regard" :to "1235-1245"}
   {:here "rehears" :to "1235-125-2-1235-234" :at :begins}
   # REIGN is written out, no RE (reignite is RE + ignite)
   {:here "reign" :to true :at :word-start :word-ends ["" "s" "ed" "ing"]}
   {:here "rein" :to "1235-15-35" :at :word-start :word-ends ["" "s"]}
   {:here "rein" :to "1235-15-35" :after after-rein}
   # REI that isn't the prefix RE: Reich, reiki, Reilly, Reims, reify
   {:here "rei" :to "1235-15-24" :at :word-start :after ["ch" "ki" "lly" "fy"]}
   {:here "rei" :to "1235-15-24" :at :word-start :word-ends ["ms"]}
   # REM is written out before B (remember), but the B is left to what
   # follows (trembled ⠞⠗⠑⠍⠘⠫)
   {:here "rem" :to true :after ["b"]}
   {:here "remeny" :to "1235-15-134-26-13456"}
   {:here "remm" :to true}
   {:here "ren" :to "1235-26" :at :not-end :after :consonant}
   {:here "ren" :to "1235-26" :after ["ata" "ault" "ee"]}
   {:here "report" :to "1235-1234"}
   {:here "requir" :to "1235-12345" :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "requisite" :to "1235-12345-2345"}
   {:here "requisition" :to "1235-12345-56-3456"}
   {:here "respond" :to "45-1235"}
   {:here "response" :to "45-1235-1356"}
   {:here "responsi" :to "45-1235-234" :after ["bil" "bl"]}
   {:here "responsiv" :to "45-1235-234-1236" :after ["e" "i"]
    :tags [:silent-e]}
   {:here "rest" :to "1235-15-34" :after ["ing" "itut" "iv" "s"]}
   {:here "rest" :to "1235-15-34" :at :word-end}
   {:here "reuters" :to "1235-15-136-2345-12456-234" :at :word}
   {:here "rever" :to "246-1236-12456" :at :begins}
   {:here "revision" :to "246-1236-46-3456"}
   {:here "ri" :to "1235-24" :after ["sa" "se" "si"]}
   {:here "right" :to "5-1235" :not-before ["b" "f" "w"]}
   {:here "room" :to "1235-134"}
   {:here "rul" :to "456-1235" :after ["abil" "abl" "e" "ing"]
    :tags [:silent-e]}
   {:here "said" :to "234-145" :at :word-end}
   {:here "same" :to "4-234" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "sameness" :to "4-234-56-234" :at :word}
   {:here "satis" :to "234-2345-234" :after ["fact"]}
   {:here "satisfi" :to "234-2345-234-124" :after ["a" "e" "i"]
    :tags [:silent-e]}
   {:here "satisfy" :to "234-2345-234-124"}
   {:here "scrib" :to "234-14-1235-12" :before '(* :letter :letter)
    :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "script" :to "234-14-1235-1234-2345"}
   {:here "se" :to "1356" :at :ends :before :vowel}
   # and before -ful and -ly (useful ⠥⠵⠋⠇, precisely ⠼⠉⠊⠵⠸)
   {:here "se" :to "1356" :at :inside :before :vowel
    :word-ends ["ful" "fully" "fulness" "fuls" "ly"]}
   {:here "search" :to "45-16"}
   {:here "second" :to "234-14-145"}
   {:here "sect" :to "234-14-2345"}
   {:here "seem" :to "234-134"}
   {:here "sequel" :to "234-12345-123"}
   {:here "sequenc" :to "234-12345" :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "sequent" :to "234-12345-2345" :at :not-start}
   {:here "servic" :to "234-1236-14" :after ["abi" "abl" "e" "ing"]
    :tags [:silent-e]}
   {:here "sever" :to "234-15-1236-12456" :at :word-start
    :word-ends ["" "e" "ely" "ities" "ity"]}
   {:here "several" :to "456-1356" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "severally" :to "456-1356-456" :at :word}
   {:here "sex" :to "234-1346"}
   {:here "sh" :to "146" :at :part}
   {:here "shan't" :to "146-3" :at :word}
   {:here "shall" :to "146" :at :word :joins :next :join-only ["the"]}
   {:here "shalt" :to "146-2345" :at :word}
   {:here "shar" :to "45-146" :after ["abil" "abl" "e" "ing"]
    :tags [:silent-e]}
   {:here "she" :to "4-146" :at :word :joins :next
    :join-except [:lower-prefix]}
   # SH gives way to HEAD after it (hogshead)
   {:here "shead" :to "234-125-145" :at :not-start}
   {:here "ship" :to "146-1234" :at :not-start :word-ends ["" "s"]}
   {:here "short" :to "5-146"}
   {:here "should" :to "146-145" :at :word}
   {:here "shouldn't" :to "146-145-3" :at :word}
   {:here "sight" :to "5-126"}
   {:here "sign" :to "234-1245"}
   {:here "signific" :to "234-1245-124-14" :after ["ance" "ant"]}
   {:here "similar" :to "4-1356" :at :word :needs-next-word true
    :joins :next :join-except [:lower-prefix]}
   {:here "similar" :to "4-1356"}
   {:here "since" :to "45-234" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "singl" :to "45-1356" :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "singularit" :to "45-1356-345-56" :after ["ies" "y"]}
   # SINGULAR as SINGLE's sign and AR (singularly ⠘⠵⠜⠸)
   {:here "singular" :to "45-1356-345"}
   {:here "siz" :to "234-1356"
    :word-starts ["" "cap" "over" "re" "super" "under"] :after ["a" "e" "i"]
    :tags [:silent-e]}
   {:here "sleep" :to "234-123-1234"}
   {:here "slept" :to "234-123-1234-2345"}
   {:here "slov" :to true :after ["ak" "en"]}
   # SO joins THAT (so that ⠎⠞), which goes on joining THE or IT
   {:here "so" :to "234" :at :word :joins :next :join-only ["the" "that"]}
   # sequences as the other phrases ending in AS do (such as, as long as)
   {:here "so long as" :to "234-123-1245-1356" :at :word
    :after '(* (some :space) (+ "an" "An" "AN") (some :space)
               (! (* (set "hH") (+ "our" "onest" "onor" "onour" "eir" "erb")))
               (set "bcdfghjklmnpqrstvwxzBCDFGHJKLMNPQRSTVWXZ"))}
   {:here "so long as" :to "234-123-1245-1356" :at :word :joins :next
    :join-only [:special "a" "an" ;as-pronouns]}
   {:here "social" :to "234-14"}
   {:here "some" :to "5-234" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "somebody" :to "234-12-145" :at :word}
   {:here "somehow" :to "234-4-346" :at :word}
   {:here "someone" :to "234-5-135"}
   {:here "something" :to "456-234" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "sometimes" :to "234-2345-234" :at :word}
   {:here "somewhat" :to "234-1246" :at :word}
   {:here "somewhere" :to "234-5-156"}
   {:here "soon" :to "234-1345"}
   {:here "sourc" :to "234-1235-14" :after ["e" "i"] :tags [:silent-e]}
   {:here "speak" :to "45-126"}
   {:here "spec" :to "126-14" :after ["ifi" "ify"]}
   {:here "special" :to "456-126"}
   {:here "specialist" :to "456-126-34"}
   {:here "spect" :to "126-14-2345" :at :part}
   {:here "spoke" :to "126-13" :at :word-end}
   {:here "spoken" :to "126-13-26"}
   {:here "ss" :to "2346" :at :not-start :before :vowely}
   # st standing alone (saint, street) takes the escape: ⠎⠞ is SO THAT
   {:here "st" :to "6-234-2345" :at :word}
   {:here "st" :to "34" :at :part}
   {:here "st" :to "34" :before :digit}
   {:here "still" :to "34" :at :word :joins :next :join-only ["the"]}
   {:here "stitut" :to "34-2345" :before '(* :letter :letter)
    :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "stood" :to "34-145"}
   {:here "stop" :to "34-1234"}
   {:here "stopp" :to "34-1234" :after ["a" "e" "i"]}
   {:here "straight" :to "5-34"}
   {:here "strang" :to "4-34" :after ["e" "ing"] :tags [:silent-e]}
   {:here "strct" :to true :at :word}
   {:here "strength" :to "45-34"}
   {:here "strong" :to "456-34"}
   {:here "struct" :to "34-1235-14-2345"}
   {:here "stuff" :to "34-124"}
   {:here "sub" :to "234-12" :at :not-end}
   # and before a hyphen (sub-heading), though that ends a word
   {:here "sub" :to "234-12" :at :word-start :after '(* "-" :letter)}
   {:here "subject" :to "126-245"}
   {:here "such" :to "234-16" :at :word}
   {:here "such as" :to "234-16-1356" :at :word
    :after '(* (some :space) (+ "an" "An" "AN") (some :space)
               (! (* (set "hH") (+ "our" "onest" "onor" "onour" "eir" "erb")))
               (set "bcdfghjklmnpqrstvwxzBCDFGHJKLMNPQRSTVWXZ"))}
   {:here "such as" :to "234-16-1356" :at :word :joins :next
    :join-only [:special "a" "an" ;as-pronouns]}
   {:here "sudden" :to "234-145-26"}
   {:here "suggest" :to "234-1245-34"}
   {:here "swear" :to "234-2456-2-1235"}
   {:here "swell" :to "234-2456-15-123456" :word-starts ["" "ground" "up"]}
   {:here "system" :to "234-34-134"}
   {:here "systemat" :to "234-34-134-2345" :after after-systemat}
   {:here "tak" :to "4-2345" :after ["abil" "abl" "e" "ing"]
    :tags [:silent-e]}
   {:here "taken" :to "2345-13-26"}
   {:here "talk" :to "2345-123-13"}
   {:here "tect" :to "2345-14-2345" :at :not-start}
   {:here "teenage" :to "2345-15-26-1-1245-15" :at :word}
   {:here "teenaged" :to "2345-15-26-1-1245-1246" :at :word}
   {:here "television" :to "2345-15-123-15-1236-46-3456"}
   {:here "tell" :to "2345-123"}
   {:here "text" :to "2345-1346-2345"}
   {:here "th" :to "1456" :at :part}
   {:here "th" :to "1456" :before :digit}
   {:here "than" :to "4-1456" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "that" :to "2345" :at :word :joins :next :join-only ["the"]}
   {:here "that it" :to "2345-1346" :at :word :joins :next
    :join-only [:special ;words-after-it]}
   # by analogy with THAT IT; like ITS, it doesn't join what follows
   {:here "that its" :to "2345-1346-234" :at :word}
   {:here "the" :to "2346" :at :word :joins :next
    :join-except ["are" "be" "is"] :tags [:special]}
   # TH gives way to HEAD after it (hothead)
   {:here "thead" :to "2345-125-145" :at :not-start}
   {:here "their" :to "456-2346" :at :word-start :joins :next
    :join-except [:lower-prefix]}
   {:here "their so" :to "456-2346-0-234" :at :word :joins :next
    :join-only ["the"]}
   {:here "them" :to "126" :at :word :joins :next :join-only ["the"]}
   {:here "themself" :to "126-124" :at :word}
   {:here "themselves" :to "126-1236-234" :at :word}
   {:here "then" :to "4-2346" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "there" :to "5-2346" :at :word-start :joins :next
    :join-except ["after" "in" "under" "upon" :lower-prefix]}
   {:here "therefore" :to "1456-124" :at :word}
   {:here "thereupon" :to "5-2346-45-136" :at :word}
   {:here "these" :to "45-2346" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "they" :to "4-126" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "think" :to "1456-13"}
   {:here "third" :to "1456-145"}
   {:here "this" :to "1456" :at :word :joins :next :join-only ["the"]
    :tags [:special]}
   {:here "those" :to "45-1456" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "though" :to "456-1456" :at :word :needs-next-word true
    :joins :next :join-except [:lower-prefix]}
   {:here "though" :to "456-1456" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "through" :to "5-1456" :at :word-start :joins :next
    :join-except [:lower-prefix]}
   {:here "through out" :to "5-1456-0-1256" :at :word :joins :next
    :join-only ["the"]}
   {:here "thus" :to "1456-234" :at :word}
   {:here "thyself" :to "1456-13456-124" :at :word}
   {:here "ti" :to "2345-24" :after ["sa" "se" "si"]}
   # not the tim of sentiment, centimetre
   {:here "tim" :to "5-2345" :after ["abil" "abl" "e" "ing"] :not-after ["ent"]
    :tags [:silent-e]}
   {:here "timeshare" :to "5-2345-45-146"}
   {:here "timet" :to true :before '(* :letter :letter) :after ["er" "re"]}
   {:here "to" :to "235" :between-words true :joins :both}
   {:here "to" :to "235" :at :word :needs-next-word true :joins :next}
   {:here "today" :to "2345-145" :at :word}
   {:here "together" :to "2345-1245" :at :word}
   {:here "told" :to "2345-123-145"}
   {:here "tomorrow" :to "2345-134" :at :word-start}
   {:here "tonight" :to "2345-1345" :at :word}
   {:here "too" :to "456-2345" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "took" :to "2345-13" :at :word-end}
   {:here "toward" :to "2345-2456"}
   {:here "tract" :to "2345-1235-14-2345"}
   {:here "trans" :to "4-356" :at :not-end}
   {:here "treacher" :to "2345-2-16-12456" :at :not-end}
   {:here "treason" :to "2345-1235-2-16-135-1345"}
   {:here "tribut" :to "2345-1235-12-2345" :after ["a" "e" "i"]
    :tags [:silent-e]}
   {:here "true" :to "2345-1235" :at :word-end}
   {:here "truly" :to "2345-1235-456" :at :word-end}
   {:here "trust" :to "2345-1235-34"}
   {:here "truth" :to "2345-1235-1456"}
   {:here "tt" :to "23456" :at :not-start :before :vowel}
   {:here "ty" :to "56" :at :ends}
   {:here "typ" :to "2345-1234" :after after-typ :tags [:silent-e]}
   {:here "ual" :to "56-123" :at :not-start}
   {:here "ualit" :to "136-46" :at :not-start :word-ends (ends "ualit 136-46")}
   {:here "uate" :to "56-23456" :at :ends}
   {:here "un" :to "346" :at :not-end :forward-only true}
   {:here "under" :to "5-136"}
   {:here "unless" :to "45-346" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "unly" :to "136-1345-456" :at :ends}
   {:here "uns" :to true :at :ends}
   {:here "until" :to "5-346" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "up" :to "4-136" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "upon" :to "45-136" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "ur" :to "123456" :at :inside :before :consonant}
   {:here "ural" :to "1235-123" :before ["d" "s" "t"] :word-ends ["" "s"]}
   {:here "ural" :to "1235-123" :before ["d" "s" "t"] :after after-ural}
   {:here "ure" :to "1235" :before ["d" "s" "t"] :word-ends ["" "s"]}
   # -SURE also before -ly and -ment (surely ⠎⠗⠸, measurement ⠍⠂⠎⠗⠰⠞)
   {:here "ure" :to "1235" :before ["s"] :word-ends ["ly" "ment" "ments"]}
   {:here "ures" :to "1235-234" :at :word-end :before ["d" "s" "t"]}
   {:here "us" :to "136" :at :word :joins :next :join-only ["the"]}
   {:here "usual" :to "456-136"}
   # VALU, then ATE as after a consonant: evaluate ⠑⠧⠇⠾ (the U is VALU's)
   {:here "valuate" :to "1236-123-23456" :word-ends [""]}
   {:here "valu" :to "1236-123" :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "varia" :to "4-1236" :after ["b" "d"]}
   {:here "varia" :to "4-1236" :after '(* "n" (! "c"))}
   # -iance: VARI then ANC/E (variance ⠈⠧⠨⠑)
   {:here "vari" :to "4-1236" :after ["ance"]}
   {:here "varie" :to "4-1236" :after ["t"]}
   {:here "varied" :to "4-1236-1246" :at :word-end}
   {:here "varies" :to "4-1236-234" :at :word}
   {:here "vary" :to "4-1236" :at :word-start}
   {:here "ver" :to "1236" :after ["ifi" "ify"] :word-starts ["" "un"]}
   {:here "very" :to "1236" :at :word}
   {:here "vi" :to "1236-24" :after ["sa" "se" "sing"]}
   {:here "vietnam" :to true}
   {:here "view" :to "1236-2456"}
   {:here "vocal" :to "1236-14-123"}
   {:here "voic" :to "1236-14" :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "volution" :to "1236-2345-3456" :before ["de" "e" "re"]}
   {:here "volv" :to "1236-1236" :before ["de" "e" "in" "re"]
    :after ["a" "e" "i"] :tags [:silent-e]}
   {:here "wait" :to "2456-2345"}
   {:here "walk" :to "2456-123-13"}
   {:here "want" :to "4-2456"}
   # the suffix only: not in sward (greensward), where W is the stem's,
   # nor in warden (churchwarden), nor in the names whose -ward is a
   # guardian (Edward, Woodward, Durward)
   {:here "ward" :to "2456" :at :not-start :before :consonant
    :not-before ["s" "ed" "wood" "dur"] :not-after ["en"]}
   {:here "was" :to "356" :between-words true :joins :both}
   {:here "was" :to "356" :at :word :next-word pronouns :joins :next}
   {:here "was" :to "356" :at :word :next-word ["there"] :joins :next}
   {:here "was" :to "356" :at :spaced :joins :next :join-only ["the"]}
   {:here "was not" :to "356-1345" :at :word :joins :both
    :join-only ["the"]}
   {:here "wasn't" :to "356-3" :at :word :no-join-before true}
   {:here "watch" :to "2456-16"}
   {:here "we" :to "12456" :at :word :joins :next :join-only ["the"]}
   {:here "weak" :to "45-12456" :not-before ["t"]}
   {:here "wear" :to "45-356"}
   {:here "week" :to "2456-13"}
   {:here "well" :to "2456-123"}
   {:here "went" :to "5-12456" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "were" :to "2356" :between-words true :joins :both}
   {:here "were" :to "2356" :at :spaced}
   {:here "weren't" :to "2356-3" :at :word}
   {:here "wh" :to "156" :at :not-end :after :vowely}
   {:here "what" :to "1246" :at :word :joins :next :join-only ["the"]}
   {:here "whatever" :to "1246-5-15" :at :word}
   {:here "whatsoever" :to "1246-234-5-15" :at :word}
   # WH gives way to HEAD after it (towhead)
   {:here "whead" :to "2456-125-145" :at :not-start}
   {:here "when" :to "4-1246" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "where" :to "5-156" :at :word-start :joins :next
    :join-except ["about" "after" "as" "in" "under" "upon" :lower-prefix]}
   # WHEREAS sequences as AS does, keeping its space before AN and a
   # consonant (whereas an hotel); where as is two words, spaced
   {:here "whereas" :to "5-156-1356" :at :word
    :after '(* (some :space) (+ "an" "An" "AN") (some :space)
               (! (* (set "hH") (+ "our" "onest" "onor" "onour" "eir" "erb")))
               (set "bcdfghjklmnpqrstvwxzBCDFGHJKLMNPQRSTVWXZ"))}
   {:here "whereas" :to "5-156-1356" :at :word :joins :next
    :join-only [:special "a" "an" ;as-pronouns] :tags [:special]}
   {:here "whether" :to "45-1246" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "which" :to "156" :at :word :joins :next :join-only ["the"]
    :tags [:special]}
   {:here "which it" :to "156-1346" :at :word :joins :next
    :join-only [:special] :tags [:special]}
   {:here "whil" :to "156-123" :after ["e" "i"] :tags [:silent-e]}
   {:here "whilst" :to "156-123-34" :at :word}
   {:here "who" :to "4-156" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "whole" :to "456-156" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "wholly" :to "456-156-456"}
   {:here "whom" :to "156-134" :at :word}
   {:here "whomsoever" :to "156-134-234-5-15" :at :word}
   {:here "whomever" :to "156-134-5-15" :at :word}
   {:here "whose" :to "45-156" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "why" :to "5-1246" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "wi" :to "2456-24" :after ["sa" "se" "si"]}
   {:here "will" :to "2456" :at :word :joins :next :join-only ["the"]}
   {:here "wise" :to "2456-1356" :at :ends}
   {:here "with" :to "23456" :at :word :joins :next
    :join-except [:lower-prefix] :tags [:special]}
   {:here "within" :to "4-23456" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "without" :to "45-23456" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "woman" :to "2456-134-1345"}
   {:here "women" :to "2456-134-26"}
   {:here "won't" :to "2456-3" :at :word}
   {:here "word" :to "45-2456" :not-before :consonant}
   {:here "word" :to "45-2456" :before ["ss"]}
   {:here "work" :to "5-2456"}
   {:here "world" :to "456-2456"}
   {:here "worse" :to "2456-234" :at :word}
   {:here "worsen" :to "2456-234-26"}
   {:here "worst" :to "2456-34" :at :word-start}
   {:here "worth" :to "2456-1456"}
   {:here "would" :to "2456-145" :at :word}
   {:here "wouldn't" :to "2456-145-3" :at :word}
   {:here "writ" :to "5-356" :after ["ab" "e" "eab" "ing"]
    :tags [:silent-e]}
   {:here "written" :to "456-356"}
   {:here "wrong" :to "5-23456"}
   {:here "wrote" :to "456-23456" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "x" :to "6-1346" :at :begins}
   {:here "year" :to "45-13456"}
   {:here "yesterday" :to "13456-145" :at :word-start}
   {:here "yet" :to "4-13456" :at :word :joins :next
    :join-except [:lower-prefix]}
   {:here "you" :to "13456" :at :word :joins :next :join-only ["the"]}
   {:here "young" :to "5-13456"}
   {:here "your" :to "456-13456" :at :word-start :joins :next
    :join-except [:lower-prefix]}
   {:here "your so" :to "456-13456-0-234" :at :word :joins :next
    :join-only ["the"]}
   {:here "yourself" :to "13456-1235-124" :at :word}
   # ends in V S like the other -selves (was ⠧⠱)
   {:here "yourselves" :to "13456-1235-1236-234" :at :word}
   {:here "z" :to "6-1356" :at :ends}
   # zeah- is written out: ⠵⠂⠓ starting a word is AS AN H- (as an hour)
   {:here "zeah" :to "1356-15-1-125" :at :begins}
   {:here "zz" :to true :at :ends}
   {:here "—" :to "36-36" :before '(some :space)
    :after '(some :space)}
   {:here "’s" :to "3-234" :at :ends}
   {:here "…" :to "3-3-3"}])

# ------------------------------------------------------------------
# Characters: [kind character dots]. The first for a character wins.

(def characters
  [[:punctuation "!" "235"]
   [:punctuation "\"" "2356"]
   [:sign "#" "345678"]
   [:sign "$" "14578"]
   [:sign "%" "4678"]
   [:sign "&" "1234678"]
   [:punctuation "'" "3"]
   [:punctuation "(" "238"]
   [:punctuation ")" "567"]
   [:sign "*" "3578"]
   [:math "+" "23578"]
   [:punctuation "," "2"]
   [:punctuation "-" "36"]
   [:punctuation "." "256"]
   [:punctuation "/" "3478"]
   [:punctuation ":" "25"]
   [:punctuation ";" "23"]
   [:math "<" "358"]
   [:punctuation "<" "358"]
   [:punctuation ">" "267"]
   [:math "=" "235678"]
   [:math ">" "267"]
   [:punctuation "?" "236"]
   [:sign "@" "178"]
   [:lowercase "a" "1"]
   [:lowercase "b" "12"]
   [:lowercase "c" "14"]
   [:lowercase "d" "145"]
   [:lowercase "e" "15"]
   [:lowercase "f" "124"]
   [:lowercase "g" "1245"]
   [:lowercase "h" "125"]
   [:lowercase "i" "24"]
   [:lowercase "j" "245"]
   [:lowercase "k" "13"]
   [:lowercase "l" "123"]
   [:lowercase "m" "134"]
   [:lowercase "n" "1345"]
   [:lowercase "o" "135"]
   [:lowercase "p" "1234"]
   [:lowercase "q" "12345"]
   [:lowercase "r" "1235"]
   [:lowercase "s" "234"]
   [:lowercase "t" "2345"]
   [:lowercase "u" "136"]
   [:lowercase "v" "1236"]
   [:lowercase "w" "2456"]
   [:lowercase "x" "1346"]
   [:lowercase "y" "13456"]
   [:lowercase "z" "1356"]
   [:punctuation "[" "23678"]
   [:punctuation "]" "35678"]
   [:punctuation "{" "123478"]
   [:punctuation "}" "145678"]
   [:sign "\\" "1678"]
   [:sign "|" "45678"]
   [:punctuation "_" "3678"]
   [:sign "_" "3678"]
   [:sign "^" "38"]
   [:sign "`" "48"]
   [:sign "~" "67"]
   [:sign "¢" "2578"]
   [:sign "©" "1478"]
   [:sign "€" "1578"]
   [:sign "®" "123578"]
   [:sign "™" "234578"]
   [:sign "¥" "1345678"]
   [:sign "°" "24578"]
   [:sign "£" "12378"]
   [:sign "§" "23478"]
   [:sign "←" "358-36"]
   [:sign "→" "36-6-267"]
   [:sign "⇐" "358-3678"]
   [:sign "⇒" "3678-6-267"]
   # cells of their own, which nothing else uses: ⠦ and ⠴ are word
   # signs, and a quote read as one (or one read as a quote) was wrong
   [:punctuation "“" "2378"]
   [:punctuation "”" "5678"]
   [:punctuation "‘" "378"]
   [:punctuation "’" "678"]
   [:punctuation "—" "36-36"]
   [:punctuation "–" "6-36"]
   # the filled bullet shaded, the hollow one hollow
   [:sign "•" "234568-123567"]
   [:sign "◦" "2348-1567"]
   [:math "½" "18-348-128"]
   [:math "¼" "18-348-1458"]
   [:math "¾" "148-348-1458"]])

# Letter groups that take the letter sign when they stand alone (§5)

(def letter-groups
  ["sgh" "abt" "abts" "abv" "acd" "acding" "acds" "achv" "achvs" "aq" "aqs"
   "acr" "af" "afn" "afns" "afw" "afws" "ag" "agst" "alm" "ao" "alr"
   "alth" "atg" "alw" "appch" "appv" "appvs" "appx" "z" "avb" "avbt"
   "behv" "behvs" "behvr" "behvrl" "bst" "bsts" "bl" "bls" "bd" "bds"
   "bk" "bks" "bth" "brl" "brls" "brk" "brks" "bf" "bfs" "b" "cn" "chg"
   "chgs" "chk" "chks" "chf" "chfs" "concv" "concvs" "cp" "cps" "cd"
   "cpl" "cpls" "dcpt" "dcpts" "dcv" "dcvs" "df" "dfs" "dft" "dp" "dpt"
   "dsg" "dsgs" "dtl" "dtls" "dtm" "dtms" "dvp" "dvps" "dd" "d" "ds"
   "ei" "nei" "enq" "enqs" "enqy" "envt" "envtl" "eql" "eqls" "e" "f"
   "fmlies" "fmly" "fvr" "fvrs" "fvrt" "fvrts" "fw" "fwer" "fg" "fgs"
   "frm" "frms" "fst" "fsts" "fv" "fvs" "fwd" "fwds" "fq" "fqcy" "fqs"
   "fr" "frly" "frs" "fk" "fks" "fn" "fnl" "fns" "gm" "gms" "gt" "gts"
   "gft" "gfts" "gv" "gvs" "g" "gs" "gd" "gds" "gten" "grm" "grms"
   "grmtc" "grmtcl" "grt" "grts" "gp" "gps" "hlf" "hlfs" "h" "hlp"
   "hlps" "herf" "hervs" "hmf" "hmvs" "hld" "hlds" "hm" "hms" "hp" "hps"
   "hpfl" "hr" "hrs" "hmn" "hmns" "idtcl" "idf" "idfs" "idts" "idt"
   "ind" "inq" "inqs" "inqy" "x" "xs" "xf" "jg" "jgs" "j" "inj" "unj"
   "jf" "jfs" "jly" "jc" "jcs" "injc" "kp" "kps" "kpt" "kd" "kds" "k"
   "kn" "ks" "lgj" "lgjs" "lst" "ln" "lns" "lt" "lts" "lr" "lrs" "lvl"
   "lvls" "lf" "l" "lly" "lwz" "ls" "lv" "lvs" "lg" "lgs" "lgth" "lk"
   "lks" "md" "mk" "mks" "mg" "mgs" "ml" "mls" "mb" "mt" "mts" "mm"
   "mms" "mmr" "mmrs" "mmrz" "mmrzs" "msg" "msgs" "mthd" "mthds" "mcr"
   "mcrs" "mdl" "mdls" "mth" "mths" "m" "mo" "mv" "mvs" "mch" "mlt"
   "mst" "myf" "myvs" "nr" "nrs" "necs" "necly" "nec" "nd" "nds" "nw"
   "nws" "nx" "nbd" "nn" "nm" "nml" "nms" "n" "nt" "nts" "ntc" "ntcs"
   "ntf" "ntfs" "ourf" "ourvs" "pd" "pst" "pstr" "ppl" "ppls" "perh"
   "pc" "pcs" "plc" "plcs" "pt" "pts" "appt" "appts" "prr" "prrs" "pf"
   "pfs" "pvd" "pvds" "pv" "pvs" "ps" "qk" "qkly" "qks" "q" "r" "rch"
   "rchs" "rd" "rds" "rdy" "rn" "rns" "rcv" "rcvs" "rcpt" "rcpts" "rc"
   "rcs" "rcly" "rcd" "rcds" "rf" "rfs" "rfl" "rfls" "rg" "rgs" "rp"
   "rps" "rq" "rqs" "rm" "rms" "sd" "stsf" "stsfs" "scrpt" "scd" "scds"
   "sct" "scts" "sm" "sms" "sql" "sqls" "sq" "sqs" "svc" "svcs" "sx"
   "sh" "sht" "shd" "sg" "sgs" "sgf" "sgfs" "sgl" "sgls" "sgfcnt" "sz"
   "szs" "slp" "slps" "slpt" "s" "sc" "scs" "scz" "sczs" "sbd" "sts"
   "sed" "sn" "src" "srcs" "ghcf" "ghcfs" "std" "stp" "stps" "stf"
   "stfs" "ghj" "ghjs" "ghjv" "sch" "sden" "sgst" "sgsts" "sstm" "sstms"
   "sstmtc" "sstmtz" "sstmtzs" "tken" "tlk" "tlks" "tl" "tls" "txt"
   "txts" "t" "ghf" "ghvs" "thf" "thk" "thks" "thd" "thds" "thdly" "ths"
   "thyf" "td" "tg" "tld" "tm" "tn" "tk" "tw" "tws" "trct" "trbt"
   "trbts" "tr" "trst" "trsts" "trth" "trths" "tp" "tps" "tpcl" "u" "vl"
   "vls" "v" "vw" "vws" "vc" "vcs" "vcl" "vcls" "vclz" "vclzs" "wt"
   "wts" "wlk" "wlks" "wch" "wk" "wks" "wl" "whl" "whls" "whlst" "whm"
   "w" "wmn" "wmen" "ws" "wsen" "wst" "wth" "wd" "yd" "y" "yrf" "yrvs"
   "zfarz" "zlgz" "zmchz" "zsch" "schz" "zsnz" "zwl" "zwlz" "slgz" "cdn"
   "ddn" "dn" "dsn" "hn" "mstn" "ndn" "shn" "shdn" "wn" "wdn" "cx" "cdx"
   "dx" "ddx" "dnx" "dsx" "hx" "mstx" "ndx" "shx" "shdx" "wx" "wdx" "xc"
   "xcd" "xd" "xdd" "xdn" "xds" "xdsn" "xmst" "xmstn" "xnd" "xndn" "xsh"
   "xshn" "xshd" "xshdn" "xw" "xwn" "xwd" "xwdn"])
