# braille/modules/joining.janet - signs written joined to the word
# before or after them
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

# Joining words: for codes that write some signs joined to the word
# before or after them, with no space (G3M's sequencing, §3). A rule
# says how it joins with these keys, and this module's hook removes the
# spaces:
#
#   :joins :next          the space(s) after it go when a word follows
#          :previous      the space(s) before it go
#          :both          both
#   :join-only [...]      it joins only these next words (strings) or
#                         signs with these tags (keywords)
#   :no-join-before true  nothing joins it to the word before, though
#                         that word joins whatever follows (HASN'T)
#   :join-except [...]    it never joins these next words or tagged
#                         signs, even when the next sign joins backwards
#
# and where it applies, with two keys the library knows (braille/table):
#
#   :needs-next-word true  only where another word follows
#   :between-words true    a word, one space, this, one space, a word
#
# The module also tells back-translation by search where a space may
# leave no blank (:search-space-ok).

(import ../cells)
(import ../grammar :as g)

(defn- blank? [seg]
  (def out (seg :out))
  (and (= 1 (length out)) (= (first out) 0x2800)))

(defn- names?
  "Does item (a word, or a tag) name what starts at segment R: the word
  or words there (any case), or a tag of R's?"
  [item R ctx]
  (if (keyword? item)
    (index-of item (get R :tags []))
    (let [cps (ctx :cps)
          ws (cells/utf8-decode item)
          i (R :start)]
      (and (deep= (map g/lower-cp (slice cps i (min (length cps) (+ i (length ws))))) ws)
           (not (g/letter-cp? (get cps (+ i (length ws)) 32)))))))

(defn- excepted? [L R ctx]
  (or (get-in R [:rule :no-join-before])
   (some |(names? $ R ctx) (get-in L [:rule :join-except] []))))

(defn- may-join-next? [L R ctx]
  (def only (get-in L [:rule :join-only]))
  (or (nil? only) (some |(names? $ R ctx) only)))

(defn- joins? [seg side]
  (def j (get-in seg [:rule :joins]))
  (or (= j :both) (= j side)))

(defn hook
  "Remove the spaces between signs that join (see the top of this file)."
  [segs ctx]
  (def drop @{})
  (def n (length segs))
  (for i 0 n
    (def L (in segs i))
    (unless (blank? L)
      # The blanks after L, and the sign after them
      (var j (inc i))
      (while (and (< j n) (blank? (in segs j))) (++ j))
      (def R (get segs j))
      (when (and R (> j (inc i)))
        (def word-after (g/letter-cp? (get (ctx :cps) (R :start) 32)))
        # A change of emphasis between them stops them joining.
        (def em (ctx :emphasis))
        (when (and (not (excepted? L R ctx))
                   (not (and em (not= (get em (max 0 (dec (L :end))) false)
                                      (get em (R :start) false))))
                   (or (and (joins? L :next) word-after (may-join-next? L R ctx))
                       (joins? R :previous)))
          (for k (inc i) j (put drop (in segs k) true))))))
  (filter |(not (drop $)) segs))

(defn space-ok?
  "For back-translation by search: can a space between these two pieces
  leave no blank? Where one joins the other (whatever its lists say)."
  [L R]
  (defn joins [piece sides] (some |(index-of ($ :joins) sides) (get piece :rules [])))
  (or (joins L [:next :both]) (joins R [:previous :both])))

(defn module
  "The joining hook, and the matching option for back-search. Put the
  hook among a table's own :hooks instead where its order matters."
  []
  {:hooks [hook] :search-space-ok space-ok?})
