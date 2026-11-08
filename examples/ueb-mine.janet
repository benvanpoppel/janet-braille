# A personal table: UEB as in ueb.janet, plus my own rules and a hook.
# Table modules are plain Janet, so they can define helpers and import
# each other.

(import ../braille :as b)
(import ../tables/ueb-g2 :as ueb)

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
