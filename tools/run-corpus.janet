# tools/run-corpus.janet - translate a corpus both ways, for check.py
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

# For check.py: translate each line of CORPUS with the table module at
# TABLE; print braille TAB back-translation.
(import ../braille :as b)
(def [_ path corpus] (dyn :args))
(def t (b/load-table path))
(each line (string/split "\n" (slurp corpus))
  (unless (empty? line)
    (def r (try (b/translate t line) ([e] (eprint line ": " e) @{:braille "ERROR"})))
    (def back (try ((b/back-translate t (r :braille)) :text) ([e] "ERROR")))
    (print (r :braille) "\t" (string/replace-all "\t" " " back))))
