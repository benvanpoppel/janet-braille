# test/test-text.janet - tests: translate-text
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

# translate-text: line by line, cached, with position maps.
(import ../braille :as b)
(var failures 0)
(defn check [what ok] (unless ok (++ failures) (eprint "text: " what)))
(def t (b/load-table "braille/tables/g3m.janet"))
(def text0 "THE BIG\n\nCAT SAT. the\r\n\ndog is here\n")
(def cache @{})
(def r (b/translate-text t text0 :cache cache))
# The same as each line on its own, line breaks kept
(def want (string/join (map |(if (empty? $) "" ((b/translate t (string/trimr $ "\r")) :braille))
                            (string/split "\n" text0)) "\n"))
(check "lines as translate gives them" (= (string/replace-all "\r" "" (r :output)) want))
(check "carriage return kept" (string/find "\r\n" (r :output)))
# Nothing joins across a line break
(check "no join across lines" (not (string/find "⠮⠙⠕⠛" (r :output))))
# Positions: the d of dog, and back
(def d (string/find "dog" text0))
(def dcp (length (b/cells/utf8-decode (string/slice text0 0 d))))
(def o (b/output-pos-of r dcp))
(check "output position" (= (string/slice (b/cells/utf8-encode (slice (b/cells/utf8-decode (r :output)) o (+ o 1)))) "⠙"))
(check "input position" (= (b/input-pos-of r o) dcp))
# Only changed lines are translated again; the cache follows the text
(def r2 (b/translate-text t (string/replace "dog" "dogs" text0) :cache cache))
(check "edit seen" (string/find "⠙⠕⠛⠎" (r2 :output)))
(check "old line dropped" (nil? (get-in cache [:lines "dog is here"])))
# A setting change empties the cache
(b/set-table-setting "braille/tables/g3m.janet" "short-signs-alone" false)
(def r3 (b/translate-text t "if he." :cache cache))
(check "setting change seen" (= (r3 :output) "⠈⠊⠓⠑⠲"))
(b/set-table-setting "braille/tables/g3m.janet" "short-signs-alone" true)
(check "and back" (= ((b/translate-text t "if he." :cache cache) :output) "⠈⠊⠈⠦⠲"))
# Back by search, line by line
(def back (b/translate-text t (r :output) :back true))
(check "read back" (= (back :output) "THE BIG\n\nCAT SAT. the\r\n\ndog is here\n"))
(if (zero? failures) (print "text: all passed") (do (eprint failures " failed") (os/exit 1)))
