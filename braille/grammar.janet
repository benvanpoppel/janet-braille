# The PEG grammar every rule can use.
#
# Rules match with Janet's PEG on UTF-8 text. These named patterns are
# in scope in every rule's :here, :before and :after, alongside Janet's
# own (:a :d :s :w ...), and a table can add or replace them with its
# :grammar.
#
#   :char    one code point (any UTF-8 sequence)
#   :letter  :upper  :lower   one letter (ASCII, Latin-1, Latin Extended,
#                             Greek, Cyrillic; tables can widen this)
#   :cell    one Unicode braille cell     :blank  the blank cell ⠀
#   :wordc   one word character: a letter in print, a non-blank cell in
#            braille
#   :bow :eow   at the beginning / end of a word (takes nothing)
#   :bot :eot   at the beginning / end of the text (takes nothing)
#
# (check f) makes a pattern from a Janet predicate (f ctx pos), where pos
# is a byte offset into the text being matched. It takes nothing, so it
# works as lookbehind or lookahead of any kind: see :bow.

(defn letter-cp? [c]
  (or (<= 65 c 90) (<= 97 c 122)
      (and (<= 0xC0 c 0x24F) (not= c 0xD7) (not= c 0xF7))
      (<= 0x386 c 0x3FF) (<= 0x400 c 0x4FF)))

(defn upper-cp? [c]
  (or (<= 65 c 90)
      (and (<= 0xC0 c 0xDE) (not= c 0xD7))
      (and (<= 0x100 c 0x17F) (even? c))
      (<= 0x391 c 0x3AB) (<= 0x400 c 0x42F)))

(defn lower-cp
  "Lower case of a code point, for the scripts letter-cp? knows."
  [c]
  (cond
    (<= 65 c 90) (+ c 32)
    (and (<= 0xC0 c 0xDE) (not= c 0xD7)) (+ c 32)
    (and (<= 0x100 c 0x17F) (even? c)) (inc c)
    (<= 0x391 c 0x3AB) (+ c 32)
    (<= 0x410 c 0x42F) (+ c 32)
    (<= 0x400 c 0x40F) (+ c 80)
    c))

(defn upper-cp
  "Upper case of a code point: the inverse of lower-cp."
  [c]
  (cond
    (<= 97 c 122) (- c 32)
    (and (<= 0xE0 c 0xFE) (not= c 0xF7)) (- c 32)
    (and (<= 0x101 c 0x17F) (odd? c)) (dec c)
    (<= 0x3B1 c 0x3CB) (- c 32)
    (<= 0x430 c 0x44F) (- c 32)
    (<= 0x450 c 0x45F) (- c 80)
    c))

(defn braille-cp? [c] (and c (<= 0x2800 c 0x28FF)))

# ------------------------------------------------------------------
# Position helpers. The translator binds :braille/ctx while matching;
# ctx has :cps (code points of the text matched) and :b2c (byte offset
# -> code point index).

(defn cp-index "Code point index at byte offset p." [ctx p] (in (ctx :b2c) p))
(defn cp-at "Code point at byte offset p, or nil at the end." [ctx p]
  (get (ctx :cps) (cp-index ctx p)))
(defn cp-before "Code point before byte offset p, or nil at the start." [ctx p]
  (def i (cp-index ctx p))
  (when (> i 0) (in (ctx :cps) (dec i))))

(defn word-cp?
  "Is c a word character in the direction being translated?"
  [ctx c]
  (and c ((ctx :word-cp?) c)))

(defn check
  "A pattern that takes nothing and succeeds when (f ctx pos) is truthy."
  [f]
  ~(drop (cmt ($) ,(fn [p] (f (dyn :braille/ctx) p)))))

(defn- cp-class [pred]
  ~(* ,(check (fn [ctx p] (let [c (cp-at ctx p)] (and c (pred c))))) :char))

(def base
  "The grammar rules are compiled with."
  {:char ~(+ (range "\x00\x7f") (* (range "\xc0\xdf") 1)
             (* (range "\xe0\xef") 2) (* (range "\xf0\xf7") 3))
   :letter (cp-class letter-cp?)
   :upper (cp-class |(and (letter-cp? $) (upper-cp? $)))
   :lower (cp-class |(and (letter-cp? $) (not (upper-cp? $))))
   :cell ~(* "\xe2" (range "\xa0\xa3") 1)
   :blank "⠀"
   :space ~(+ (set " \t\n\r") "\u00A0")
   :wordc ~(* ,(check (fn [ctx p] (word-cp? ctx (cp-at ctx p)))) :char)
   :bow (check (fn [ctx p] (not (word-cp? ctx (cp-before ctx p)))))
   :eow (check (fn [ctx p] (not (word-cp? ctx (cp-at ctx p)))))
   :bot (check (fn [ctx p] (= p 0)))
   :eot (check (fn [ctx p] (nil? (cp-at ctx p))))})
