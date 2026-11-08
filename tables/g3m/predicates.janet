# Predicates G3M signs use in :when (see signs.janet). Each takes the
# match m (see braille/table.janet).

(import ../../braille/grammar :as g)

(defn previous-word
  "The word before the match, past spaces, in lower case (\"\" if none)."
  [m]
  (def cps (get-in m [:ctx :cps]))
  (var i (dec (m :start)))
  (while (and (>= i 0) (index-of (in cps i) [32 9 10 13 0xA0])) (-- i))
  (def end (inc i))
  (while (and (>= i 0) (g/letter-cp? (in cps i))) (-- i))
  (string/ascii-lower (string/from-bytes ;(slice cps (inc i) end))))

(defn not-after-the-or-into?
  "ARE, BE and IS are written out after THE or INTO (§3.3a)."
  [m]
  (not (index-of (previous-word m) ["the" "into"])))

(defn- joining-words
  "Words with a sign that joins whatever word follows (cached per table)."
  [t]
  (or (t :g3m/joining-words)
      (let [ws @{}]
        (each r (get-in t [:forward :rules])
          (when (and (= (r :joins) :next) (nil? (r :join-only)) (nil? (r :next-word))
                     (index-of (r :at) [:word :word-start]))
            (put ws (r :here) true)))
        (put t :g3m/joining-words ws)
        ws)))

(defn previous-word-stands-apart?
  "Is the word before the match one that doesn't join the next word
  anyway? (\"when am I\": WHEN joins AM already.)"
  [m]
  (not ((joining-words (get-in m [:ctx :table])) (previous-word m))))
