# braille/modules/numbers.janet - numbers, with a numeric indicator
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

# Numbers, as a module. Defaults are UEB's.
#
#   (numbers/module)                     ; UEB's
#   (numbers/module {:sign "3456-3456"})
#
# A rule for whole numbers (digits with . or , between them), which
# outputs the numeric indicator and the digits, and reads them back; and
# a hook that tags a letter straight after a number :needs-grade-1 where
# it could be read as a digit (see braille/modules/grade-1).

(import ../cells)
(import ../segments :as sg)
(import ../table :as tb)

(defn- braille [dots] (cells/utf8-encode (tb/units dots :forward)))

(def ueb
  "UEB's numbers: the numeric indicator, the digits a-j and the
  separators."
  {:sign "3456"
   :digits {"1" "1" "2" "12" "3" "14" "4" "145" "5" "15" "6" "124" "7" "1245"
            "8" "125" "9" "24" "0" "245" "." "256" "," "2"}
   :separators ".,"
   :letters "abcdefghij"})

(defn module
  "The numbers module with opts (default UEB's): :sign (the numeric
  indicator), :digits (character -> dots, the separators included),
  :separators, :letters (those that need a grade 1 indicator after a
  number)."
  [&opt opts]
  (def o (merge ueb (or opts {})))
  (def fwd (tabseq [[k v] :pairs (o :digits)] k (braille v)))
  (def back (tabseq [[k v] :pairs fwd] v k))
  (def sign (braille (o :sign)))
  (def digit-cells ~(+ ,;(seq [[k v] :pairs fwd :when (not (string/check-set (o :separators) k))] v)))
  (def sep-cells ~(+ ,;(seq [[k v] :pairs fwd :when (string/check-set (o :separators) k)] v)))
  (def letters (cells/utf8-decode (o :letters)))
  (def sign-length (length (cells/utf8-decode sign)))
  {:rules [{:here ~(* :d (any (+ :d (* (set ,(o :separators)) (if :d 0)))))
            :to (fn [m] (string sign ;(map |(fwd (string/from-bytes $)) (m :match-folded))))
            :tags [:number]}]
   :hooks [(fn [segs ctx]
             (def cps (ctx :cps))
             (for i 1 (length segs)
               (def seg (segs i))
               (when (and (sg/tagged? (segs (dec i)) :number)
                          (< (seg :start) (length cps))
                          (index-of (in cps (seg :start)) letters))
                 (sg/tag! seg :needs-grade-1)))
             segs)]
   :back-rules [{:here ~(* ,sign (some (+ ,digit-cells (* ,sep-cells (if ,digit-cells 0)))))
                 :to (fn [m]
                       (def cs (slice (cells/utf8-decode (m :match)) sign-length))
                       (string ;(map |(back (cells/utf8-encode [$])) cs)))
                 :tags [:number]}]})
