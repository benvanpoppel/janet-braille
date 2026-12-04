# braille/compat.janet - Dot's louis-* functions, backed by
# janet-braille tables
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

# Dot's louis-* functions, backed by janet-braille tables.
#
# Dot names tables by strings. Register a janet-braille table under the
# name a mode uses and Dot's calls translate with it:
#
#   (compat/register "en-ueb-g2.ctb" ueb/table)
#
# and in dot/native.janet, after the native shim:
#
#   (import braille/compat :prefix "" :export true)

(import ../braille :as b)

(def registry "Table name -> janet-braille table." @{})
(def- log @"")

(defn register [name t] (put registry name t) t)

(defn- table-for [name]
  # A registered name, or the path of a table module.
  (or (registry name)
      (when (string/has-suffix? ".janet" name) (b/load-table name))
      (errorf "no janet-braille table registered as %s" name)))

(defn louis-version [] (string "janet-braille " b/version))

(defn braille-use-spellchecker
  "Set back-translation by search (G3M) to prefer words a spellchecker
  knows: known? is (fn [word] true-or-false), word in lower case; nil to
  stop. The table's own word list still says how English spells, for
  words the checker doesn't know. Not a liblouis function: for Dot."
  [known?]
  (b/use-lexicon (when known? (b/word-source :known? known?)))
  true)

(defn braille-use-words
  "Set the word list that back-translation by search uses (G3M): a
  word-list file's path, false for none, or nil for each table's own.
  Not a liblouis function: for Dot's settings."
  [path]
  (b/use-lexicon path)
  true)
(defn louis-messages [] (def s (string log)) (buffer/clear log) s)
(defn louis-check-table [name]
  (try (do (table-for name) true)
    ([err] (buffer/push log (string err) "\n") false)))
(defn louis-list-tables [] (sort (keys registry)))
(defn louis-free
  "Forget loaded table modules and what was kept for them, so edits to
  them take effect."
  []
  (b/forget-tables))
(defn louis-compile-string [name rule]
  (buffer/push log "rules are Janet data here; add them to the table\n")
  false)

(defn louis-translate [name text &opt cursor modes]
  (def r (b/translate (table-for name) text cursor modes))
  (def res @{:braille (r :braille) :dots (r :dots)
             :input-pos (r :input-pos) :output-pos (r :output-pos)})
  (when cursor (put res :cursor (r :cursor)))
  res)

(defn louis-back-translate
  "Braille to print. A table read back by search (G3M) gives no cursor
  and empty position maps: its readings aren't made sign by sign."
  [name braille &opt cursor modes]
  (def t (table-for name))
  # A table read back by search (G3M) says so; it has no position maps.
  (def r (if (t :back-by-search)
           (let [x (b/back-search t braille)]
             @{:text (x :text) :input-pos @[] :output-pos @[]})
           (b/back-translate t braille cursor modes)))
  (def res @{:text (r :text) :input-pos (r :input-pos) :output-pos (r :output-pos)})
  (when cursor (put res :cursor (r :cursor)))
  res)
