# examples/ueb-mine.janet - an example table: UEB with rules of one's
# own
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

# A personal table: UEB as in ueb.janet, plus my own rules and a hook.
# Table modules are plain Janet, so they can define helpers and import
# each other.

(import ../braille :as b)
(import ../braille/tables/ueb-g2 :as ueb)

(defn- at-line-start? [m]
  (or (= (m :start) 0) (= (get-in m [:ctx :cps (dec (m :start))]) 10)))

(def table
  (b/table
    :modules [ueb/table]
    :rules [# Spell out "dot" in full, even where a contraction could apply.
            {:here "dot" :at :word :to "145-135-2345" :tags [:name]}
            # A dash at the start of a line becomes a bullet.
            {:here "- " :when at-line-start? :to "456-256-0" :tags [:bullet]
             # A rule with a :when doesn't reverse itself; say how.
             :back {:here "⠸⠲⠀" :to "- " :tags [:bullet]}}]))
