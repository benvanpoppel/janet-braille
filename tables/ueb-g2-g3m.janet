# UEB grade 2 with G3M's characters: UEB's contractions as they are
# (tables/ueb-g2.janet), with G3M's 8-dot way of writing everything
# else, for readers who don't mind UEB's contractions but would rather
# not read its symbols:
#
# - capitals with dot 7, capital words spelt out and capital phrases
#   between ⠠⠠ and ⠠⠄ (G3M §1.2), not UEB's indicators;
# - digits a-j with dot 8 (§1.3), with no numeric indicator;
# - punctuation and symbols as G3M writes them (§2), one cell each
#   (@ ⣁, & ⣯, ( ⢆), with dot 8 on a mark where it could be misread,
#   inside a word or spaced (google.com ⠛⠕⠕⠛⠇⠑⢲⠉⠕⠍), and the dot-6
#   escape for ; and >;
# - " is always ⠶; ‘ and ’ are ⣄ and ⣠.
#
# Letters standing alone take UEB's grade 1 indicator ⠰, and accented
# letters UEB's modifiers. A character neither defines is written as
# liblouis writes it, '\xhhhh'.

(import ../braille :as b)
(import ../braille/grammar :as g)
(import ../braille/modules/dot-capitals)
(import ../braille/modules/indicators)
(import ./ueb-g2 :as ueb)
(import ./g3m :as g3m)
(import ./g3m/signs :as g3m-signs)
(use ./ueb-g2/predicates)

(defn- ubr "Unicode braille for dot notation." [dots]
  (b/cells/cells->unicode (b/cells/parse-cells dots)))

# ------------------------------------------------------------------
# Characters

(def digits g3m/digits)

(def symbols
  "G3M's punctuation and symbols (§2), less the letters, the other
  spaces (below) and ’ (a rule of its own)."
  (tabseq [[c d] :pairs g3m/symbols
           :unless (or (ueb/letters c) (and (= d "0") (not= c " ")) (= c "’"))]
    c d))

# Non-ASCII signs whose braille is ASCII's (— is --, → is ->): forward
# only, so code reads back exactly.
(def- ascii-shaped ["—" "←" "→" "⇐" "⇒"])

(def- g3m-punctuation
  "G3M's rules for punctuation in context: dot 8 inside a word or when
  spaced, the dot-6 escapes, the spaced dash; each reads back as its
  mark wherever it stands."
  (seq [sn :in g3m-signs/signs
        :unless (some |(or (<= 97 $ 122) (<= 65 $ 90)) (sn :here))]
    (merge (g3m/sign-rule sn)
           {:back (if (index-of (string/trim (sn :here)) ascii-shaped) false
                    {:here (ubr (sn :to)) :to (sn :here) :tags [:symbol]})})))

(defn- not-after-letter-or-digit? [m]
  (def c (get-in m [:ctx :cps (dec (m :start))]))
  (not (and c (or (g/letter-cp? c) (<= 48 c 57)))))

(defn- before-text? [m]
  (def c (get-in m [:ctx :cps (m :end)]))
  (and c (not (index-of c [32 9 10 13]))))

(defn- plain-quote?
  "Is a straight double quote an ordinary opening or closing one: after a
  space (or the start) with something other than a closing mark next,
  or before a space (or the end) with something before it?"
  [m]
  (def cps (get-in m [:ctx :cps]))
  (def before (get cps (dec (m :start))))
  (def after (get cps (m :end)))
  (def gap? |(or (nil? $) (index-of $ [32 9 10 13])))
  (or (and (gap? before) (not (gap? after)) (not (index-of after closing)) (not= after 34))
      (and (gap? after) (not (gap? before)))))

(def- verbatim-marks
  # §2's dot 8 where a mark could be misread: " anywhere but opening or
  # closing a quote (" " would read as WERE, \"x as GG); ” standing
  # alone (WAS); . starting a word (./x, as DIS); punctuation between
  # digits (5:15 as 5cc15).
  [{:here "\"" :to "23568" :when (fn [m] (not (plain-quote? m))) :tags [:symbol]
    :back {:here (ubr "23568") :to "\"" :tags [:symbol]}}
   ;(seq [[c d] :in [["," "28"] [":" "258"] ["." "2568"] ["!" "2358"]]]
      {:here c :to d :before '(range "09") :after '(range "09") :tags [:symbol] :back false})
   {:here "”" :to "3568" :before '(+ :bot :space) :after '(+ :eot :space) :tags [:symbol]
    :back {:here (ubr "3568") :to "”" :tags [:symbol]}}
   {:here "." :to "2568" :tags [:symbol] :back false
    :when (fn [m] (and (not-after-letter-or-digit? m) (before-text? m)))}])

# UEB rules this table writes its own way: its symbols, its quotes, and
# the grade 1 indicator for : ; . (here they take dot 8 instead).
(defn- ueb-only? [r]
  (or (and (r :pairs) (get (r :pairs) ","))
      (index-of (r :here) ["\"" "‘" "’"])
      (= (r :here) '(set ":;"))
      (and (= (r :here) ".") (index-of :needs-grade-1 (get r :tags [])))))

(def rules
  @[;(filter |(not (ueb-only? $)) ueb/rules)
    (b/char-map digits :tags [:digit])
    (b/char-map (tabseq [[c d] :pairs symbols :unless (index-of c ascii-shaped)] c d) :tags [:symbol])
    (merge (b/char-map (tabseq [[c d] :pairs symbols :when (index-of c ascii-shaped)] c d) :tags [:symbol])
           {:back false})
    ;g3m-punctuation
    ;verbatim-marks
    # ’ closes a quote where UEB says it does (after punctuation, or
    # after a letter with no letter following when ‘ opened it); else it
    # is the apostrophe.
    {:here "’"
     :when (fn [m]
             (def cps (get-in m [:ctx :cps]))
             (def before (get cps (dec (m :start))))
             (and (not (letter? (get cps (m :end))))
                  (or (index-of before closing)
                      (and (letter? before)
                           (let [open (last (keep |(when (index-of (in cps $) [0x2018 0x2019]) (in cps $))
                                                  (range 0 (m :start))))]
                             (= open 0x2018))))))
     :to "678" :tags [:symbol]
     :back {:here (ubr "678") :to "’" :tags [:symbol]}}
    {:here "’" :to "3" :tags [:symbol] :back false}
    # ⠦ starting a word opens a quote; elsewhere it is ? (or HIS, alone).
    {:here "“" :to "236" :tags [:symbol]
     :back {:here (ubr "236") :at :word-start :after '(* (! :blank) :cell) :to "“" :tags [:symbol]}}])

(def back-rules
  # UEB's, but for its own escape for unknown characters
  (filter |(not (index-of :undefined (get $ :tags []))) ueb/back-rules))

# ------------------------------------------------------------------
# Word boundaries in braille, for back-translation: UEB's, with G3M's
# punctuation cells.

(def- closing-cells
  (map ubr ["2" "23" "25" "256" "235" "236" "356" "2356" "3" "36" "567" "35678" "145678" "678"
            "3568"]))
(def- opening-cells (map b/cells/dots ["238" "23678" "123478" "236" "378" "2356" "3" "36" "6" "56"
                                       # the dot-8 marks: :display, ./x, "'Have
                                       "28" "258" "2568" "2358" "2368" "23568" "3568"]))

(def back-grammar
  {:eow ~(+ :eot (if (+ :blank ,(ubr "36")) 0)
            (* (some (+ ,;closing-cells)) (+ :eot (if :blank 0)))
            (if (* (some (+ ,;(filter |(not= $ (ubr "36")) closing-cells)))
                   (+ ,(ubr "36") ,(ubr "36-36"))) 0)
            # 's 'd 't 'll 're 've 'm
            (if (* ,(ubr "3") (+ ,;(map ubr ["234" "145" "2345" "123-123" "1235-15" "1236-15" "134"]))
                   (+ :eot :blank (some (+ ,;closing-cells)))) 0))
   :bow (b/check (fn [ctx p]
                   (var i (dec (g/cp-index ctx p)))
                   (def cps (ctx :cps))
                   (while (and (>= i 0) (index-of (- (in cps i) 0x2800) opening-cells)
                               (not= (in cps i) (+ 0x2800 (b/cells/dots "36"))))
                     (-- i))
                   (or (< i 0) (= (in cps i) 0x2800) (= (in cps i) (+ 0x2800 (b/cells/dots "36"))))))})

# ------------------------------------------------------------------

(defn- plain-cell
  "What one cell means after a grade 1 indicator: a letter, or a
  one-cell punctuation mark."
  [cell]
  (or (ueb/letter-of-cell cell)
      (get {(ubr "25") ":" (ubr "23") ";" (ubr "256") "." (ubr "2") ","} cell)))

(defn- after-digit-guard
  "Letters straight after a number are not contracted (15th, 3rd)."
  [m]
  (def cps (get-in m [:ctx :cps]))
  (not (and (index-of :contraction (m :tags))
            (let [i (do (var i (dec (m :start)))
                      (while (and (>= i 0) (letter? (in cps i))) (-- i))
                      i)]
              (and (>= i 0) (<= 48 (in cps i) 57))))))

(def table
  (b/table
    :name "UEB grade 2 with G3M characters"
    :guards [after-digit-guard]
    :back-grammar back-grammar
    :modules [# > is ⡢ after a letter or digit (anything but a blank or
              # opening mark): there it isn't a capital EN.
              (dot-capitals/module
                {:literal (fn [cp i cps]
                            (def prev (when (> i 0) (- (in cps (dec i)) 0x2800)))
                            (and (= cp (+ 0x2800 (b/cells/dots "267"))) prev
                                 # ⠠⡢ is the escaped >
                                 (or (= prev (b/cells/dots "6"))
                                     (and (not= prev 0) (not (index-of prev opening-cells))))))})
              (indicators/grade-1 plain-cell)]
    :rules rules
    :back-rules back-rules
    :undefined (fn [m]
                 (def hex (string/format "'\\x%04x'" (first (b/cells/utf8-decode (m :match)))))
                 (string/join (map |(let [c (string/from-bytes $)]
                                      (or (ueb/letters c) (digits c) (symbols c) "0")) hex) "-"))))
