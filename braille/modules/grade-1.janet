# braille/modules/grade-1.janet - the grade 1 indicator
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

# The grade 1 indicator, as a module. Defaults are UEB's.
#
#   (grade-1/module letter-of)
#   (grade-1/module letter-of {:number-sign false})   ; no numeric indicator
#
# A hook puts the indicator before every segment tagged :needs-grade-1,
# whoever tagged it (the numbers module tags a letter after a number;
# rules tag single letters that would read as word signs), and back
# rules read an indicated cell as a plain letter. letter-of is
# (fn [cell-string] letter-or-nil), for that.

(import ../cells)
(import ../segments :as sg)
(import ../table :as tb)

(defn- braille [dots] (cells/utf8-encode (tb/units dots :forward)))

(def ueb
  "UEB's: the indicator, the capital letter indicator that may follow
  it, and the numeric indicator."
  {:indicator "56" :capital "6" :number-sign "3456"})

(defn module
  "The grade 1 module, with opts (default UEB's): :indicator, :capital
  (the capital indicator, which may come between it and the letter),
  and :number-sign, after which the indicator can only be this one
  (false for a code without one)."
  [letter-of &opt opts]
  (def o (merge ueb (or opts {})))
  (def ind (braille (o :indicator)))
  (def cap (braille (o :capital)))
  # The numeric indicator's last cell: where a number starts.
  (def num (when (o :number-sign) (last (cells/utf8-decode (braille (o :number-sign))))))
  {:hooks [(fn [segs ctx]
             # Before any capital indicator already there: UEB writes ⠰⠠.
             (each seg (filter |(sg/tagged? $ :needs-grade-1) segs)
               (sg/insert-before segs (seg :start)
                                 (sg/indicator (seg :start) ind [:indicator :grade-1])))
             segs)]
   :back-rules [{:here ~(* ,ind (? (<- (* ,cap (? ,cap)))) (<- :cell))
                 :when (fn [m] (letter-of (last (m :captures))))
                 :to (fn [m]
                       (def l (letter-of (last (m :captures))))
                       (if (= 2 (length (m :captures))) (string/ascii-upper l) l))
                 :tags [:grade-1]}
                # Straight after a number it can only be this indicator,
                # whatever longer sign the cells could also start.
                ;(if num
                   [{:here ~(* ,ind (<- :cell))
                     :when (fn [m]
                             (def cps (get-in m [:ctx :cps]))
                             (var i (dec (m :start)))
                             (while (and (>= i 0) (not= (in cps i) 0x2800) (not= (in cps i) num))
                               (-- i))
                             (and (>= i 0) (= (in cps i) num)
                                  (letter-of (last (m :captures)))))
                     :to (fn [m] (letter-of (last (m :captures))))
                     :tags [:grade-1] :priority 1}]
                   [])]})
