# Helpers for hooks, which work on the list of segments a translation
# made (see braille/translate). Code point indices are into the input.

(import ./cells)
(import ./table :as tb)

(defn tagged? "Does the segment carry tag?" [seg tag]
  (truthy? (index-of tag (get seg :tags []))))

(defn tag! "Add a tag to a segment." [seg tag]
  (unless (tagged? seg tag) (put seg :tags [;(get seg :tags []) tag]))
  seg)

(defn indicator
  "A segment that covers nothing, giving output just before code point
  `at`. out is anything a rule's :to may be (dots, braille, cells)."
  [at out tags &opt dir]
  @{:start at :end at :out (tb/units out (or dir :forward)) :tags tags})

(defn index-at
  "Where a segment marking code point i goes: before the first segment
  that starts at or after i, or that contains it."
  [segs i]
  (or (find-index |(or (>= ($ :start) i) (> ($ :end) i)) segs) (length segs)))

(defn insert-before
  "Insert seg just before code point i. Inserting twice at the same
  place puts the later one first, so a hook that runs later wraps the
  marks of earlier ones."
  [segs i seg]
  (array/insert segs (index-at segs i) seg)
  segs)

(defn insert-after
  "Insert seg just after code point i - 1, i.e. after what ends at i."
  [segs i seg]
  (def j (or (find-index |(and (>= ($ :start) i) (not= ($ :start) ($ :end))) segs)
             (length segs)))
  (array/insert segs j seg)
  segs)

(defn runs
  "[start end] of each maximal run of code points satisfying pred."
  [cps pred]
  (def out @[])
  (var s nil)
  (for i 0 (inc (length cps))
    (def ok (and (< i (length cps)) (pred (in cps i))))
    (cond
      (and ok (nil? s)) (set s i)
      (and (not ok) s) (do (array/push out [s i]) (set s nil))))
  out)

(defn upcase-units
  "Upper-case the letters of a segment's output, all or just the first."
  [seg upper &opt first-only]
  (var done false)
  (put seg :out (map (fn [u]
                       (if (and (not done) (not= (upper u) u))
                         (do (when first-only (set done true)) (upper u))
                         u))
                     (seg :out)))
  seg)
