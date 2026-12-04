# braille/grammar.janet - the PEG grammar every rule can use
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

# Latin Extended-A pairs its cases unevenly: capital then small from
# U+0100 to U+0137 and U+014A to U+0177, small then capital from U+0139
# to U+0148 and U+0179 to U+017E; Ÿ (U+0178) is the capital of ÿ
# (U+00FF), and İ and ı pair with i and I.
(defn- ext-a-upper? [c]
  (cond
    (<= 0x100 c 0x12F) (even? c)
    (<= 0x132 c 0x137) (even? c)
    (<= 0x139 c 0x148) (odd? c)
    (<= 0x14A c 0x177) (even? c)
    (<= 0x179 c 0x17E) (odd? c)
    false))

(defn- ext-a-lower? [c]
  (cond
    (<= 0x101 c 0x12F) (odd? c)
    (<= 0x133 c 0x137) (odd? c)
    (<= 0x13A c 0x148) (even? c)
    (<= 0x14B c 0x177) (odd? c)
    (<= 0x17A c 0x17E) (even? c)
    false))

(defn upper-cp? [c]
  (or (<= 65 c 90)
      (and (<= 0xC0 c 0xDE) (not= c 0xD7))
      (ext-a-upper? c) (= c 0x130) (= c 0x178)
      (<= 0x391 c 0x3AB) (<= 0x400 c 0x42F)))

(defn upper? "Is c a capital letter?" [c]
  (and c (letter-cp? c) (upper-cp? c)))

(defn lower-cp
  "Lower case of a code point, for the scripts letter-cp? knows."
  [c]
  (cond
    (<= 65 c 90) (+ c 32)
    (and (<= 0xC0 c 0xDE) (not= c 0xD7)) (+ c 32)
    (ext-a-upper? c) (inc c)
    (= c 0x130) 0x69
    (= c 0x178) 0xFF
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
    (= c 0xFF) 0x178
    (ext-a-lower? c) (dec c)
    (= c 0x131) 0x49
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
