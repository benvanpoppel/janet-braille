# tools/run-search.janet - translate a corpus and read it back by
# search, for check-search.py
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

# For check-search: translate each line forward with the table, then
# back-translate that braille by search; print the result.
# usage: TABLE CORPUS [LEXICON]
(import ../braille :as b)
(def [_ path corpus lexpath] (dyn :args))
(def t (b/load-table path))
(def lexicon (when lexpath (b/read-lexicon (slurp lexpath))))
(each line (filter |(not (empty? $)) (string/split "\n" (slurp corpus)))
  (def braille ((b/translate t line) :braille))
  (def r (b/back-search t braille :lexicon lexicon))
  (print (string/replace-all "\n" " " (r :text))))
