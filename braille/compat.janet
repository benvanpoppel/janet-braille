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
# Dot names a table by the path of its file (a name ending .janet), and
# routes calls for such a table here, liblouis's to liblouis: its
# dot/native.janet does (require "braille/compat") and calls these by
# name. They take and give what Dot's liblouis functions do.

(import ../braille :as b)
(import ./unicode)

(def- log @"")

(defn- table-for [name]
  # The table module at path name.
  (if (string/has-suffix? ".janet" name)
    (b/load-table name)
    (errorf "%s isn't a janet-braille table (a file ending .janet)" name)))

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
(defn louis-list-tables
  "None: Dot lists the .janet tables in its own folders."
  []
  @[])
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
  (def r (b/back-translate (table-for name) braille cursor modes))
  (def res @{:text (r :text) :input-pos (r :input-pos) :output-pos (r :output-pos)})
  (when cursor (put res :cursor (r :cursor)))
  res)

(defn braille-describe-char
  "What is at code point i of cps (a line, as code points): [start end
  name], end exclusive. An emoji however many characters it takes, by
  its emoji name (\"thumbs up: medium skin tone\"); anything else by
  Unicode's name, in lower case. Nil past the end. Not a liblouis
  function: for Dot's describe-char."
  [cps i]
  (unicode/describe cps i))
