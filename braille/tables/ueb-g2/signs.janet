# braille/tables/ueb-g2/signs.janet - UEB grade 2's contractions, as data, in
# alphabetical order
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

# UEB grade 2 signs: every contraction, in alphabetical order of the
# print it stands for, from The Rules of Unified English Braille (ICEB,
# 3rd edition 2024), §10. ueb-g2.janet turns each into rules, and holds what
# isn't a sign: letters, punctuation, capitals, numbers, the grade 1
# indicator.
#
# Each sign is one struct:
#
#   :here    the print it stands for
#   :to      its braille, as dot numbers, or true: the letters written
#            out, uncontracted
#   :at      where in a word it applies:
#              :alone        standing alone (§2.6): a word on its own,
#                            perhaps with punctuation or 's, 'd ... (a
#                            wordsign). Read back only as a whole word.
#              :begins, :inside, :not-start, ...: as for any rule (see
#                            braille/table.janet)
#   :when    a predicate on the match, from predicates.janet, for the
#            rules that need judgement (syllables, overlapping signs)
#   :tags    what kind of sign it is: :wordsign, :strong, :groupsign,
#            :lower, :initial, :final, :shortform, :letters (written
#            out). All but :letters are also :contraction.
#   :shortform   (§10.9) a shortform, used standing alone and in longer
#            words: true at the start of one or (four letters or more)
#            at its end; :not-before-vowel the same, but not before a
#            vowel; :alone-only only standing alone (and before n't).
#   :back    how it reads back, where that differs from the reverse of
#            the above: false for not at all, or keys that replace the
#            reverse's (:when, :not-after ...)
#
# Where two signs match the same print at the same place, the one listed
# first wins.

(use ./predicates)

(def signs
  [{:here "about" :to "1-12" :shortform :alone-only :tags [:shortform]}
   {:here "above" :to "1-12-1236" :shortform :alone-only :tags [:shortform]}
   {:here "according" :to "1-14" :shortform true :tags [:shortform]}
   {:here "across" :to "1-14-1235" :shortform true :tags [:shortform]}
   {:here "after" :to "1-124" :shortform :not-before-vowel :tags [:shortform]}
   {:here "afternoon" :to "1-124-1345" :shortform true :tags [:shortform]}
   {:here "afterward" :to "1-124-2456" :shortform true :tags [:shortform]}
   {:here "again" :to "1-1245" :shortform true :tags [:shortform]}
   {:here "against" :to "1-1245-34" :shortform true :tags [:shortform]}
   {:here "almost" :to "1-123-134" :shortform true :tags [:shortform]}
   {:here "already" :to "1-123-1235" :shortform true :tags [:shortform]}
   {:here "also" :to "1-123" :shortform true :tags [:shortform]}
   {:here "although" :to "1-123-1456" :shortform true :tags [:shortform]}
   {:here "altogether" :to "1-123-2345" :shortform true :tags [:shortform]}
   {:here "always" :to "1-123-2456" :shortform true :tags [:shortform]}
   {:here "ance" :to "46-15" :at :not-start :tags [:final]}
   {:here "and" :to "12346" :when no-longer-sign-lost? :tags [:strong]}
   {:here "ar" :to true :at :alone :tags [:letters] :back false}
   {:here "ar" :to "345" :when no-groupsign-lost? :tags [:groupsign]}
   {:here "as" :to "1356" :at :alone :tags [:wordsign]}
   {:here "bb" :to true :at :alone :tags [:letters] :back false}
   {:here "bb" :to "23" :at :inside :when no-sign-lost?
    :tags [:groupsign :lower] :back {:not-after ["⠼"]}}
   {:here "be" :to "23" :at :alone :when lower-strict?
    :tags [:wordsign :lower :strict] :back {:when back-contact-strict?}}
   {:here "be" :to "23" :at :begins :when be-syllable?
    :tags [:groupsign :lower]}
   {:here "because" :to "23-14" :shortform true :tags [:shortform]}
   {:here "before" :to "23-124" :shortform true :tags [:shortform]}
   {:here "behind" :to "23-125" :shortform true :tags [:shortform]}
   {:here "below" :to "23-123" :shortform true :tags [:shortform]}
   {:here "beneath" :to "23-1345" :shortform true :tags [:shortform]}
   {:here "beside" :to "23-234" :shortform true :tags [:shortform]}
   {:here "between" :to "23-2345" :shortform true :tags [:shortform]}
   {:here "beyond" :to "23-13456" :shortform true :tags [:shortform]}
   {:here "blind" :to "12-123" :shortform :not-before-vowel :tags [:shortform]}
   {:here "braille" :to "12-1235-123" :shortform true :tags [:shortform]}
   {:here "but" :to "12" :at :alone :tags [:wordsign]}
   {:here "can" :to "14" :at :alone :tags [:wordsign]}
   {:here "cannot" :to "456-14" :when initial-ok? :tags [:initial]}
   {:here "cc" :to true :at :alone :tags [:letters] :back false}
   {:here "cc" :to "25" :at :inside :when no-sign-lost?
    :tags [:groupsign :lower] :back {:not-after ["⠼"]}}
   {:here "ch" :to true :at :alone :tags [:letters] :back false}
   {:here "ch" :to "16" :when no-groupsign-lost? :tags [:groupsign]}
   {:here "character" :to "5-16" :when initial-ok? :tags [:initial]}
   {:here "child" :to "16" :at :alone :tags [:wordsign]}
   {:here "children" :to "16-1345" :shortform true :tags [:shortform]}
   {:here "con" :to true :at :alone :tags [:letters] :back false}
   {:here "con" :to "25" :at :begins :when con-syllable?
    :tags [:groupsign :lower]}
   {:here "conceive" :to "25-14-1236" :shortform true :tags [:shortform]}
   {:here "conceiving" :to "25-14-1236-1245" :shortform true
    :tags [:shortform]}
   {:here "could" :to "14-145" :shortform :alone-only :tags [:shortform]}
   {:here "day" :to "5-145" :when initial-ok? :tags [:initial]}
   {:here "deceive" :to "145-14-1236" :shortform true :tags [:shortform]}
   {:here "deceiving" :to "145-14-1236-1245" :shortform true
    :tags [:shortform]}
   {:here "declare" :to "145-14-123" :shortform true :tags [:shortform]}
   {:here "declaring" :to "145-14-123-1245" :shortform true :tags [:shortform]}
   {:here "dis" :to true :at :alone :tags [:letters] :back false}
   {:here "dis" :to "256" :at :begins :when dis-syllable?
    :tags [:groupsign :lower]}
   {:here "do" :to "145" :at :alone :tags [:wordsign]}
   {:here "ea" :to true :at :alone :tags [:letters] :back false}
   {:here "ea" :to "2" :at :inside :when no-sign-lost?
    :tags [:groupsign :lower] :back {:not-after ["⠼"]}}
   {:here "ed" :to "1246" :when no-groupsign-lost? :tags [:groupsign]}
   {:here "either" :to "15-24" :shortform true :tags [:shortform]}
   {:here "en" :to true :at :alone :tags [:letters] :back false}
   {:here "en" :to "26" :when en-in-groupsign? :tags [:groupsign :lower]}
   {:here "ence" :to "56-15" :at :not-start :tags [:final]}
   {:here "enough" :to "26" :at :alone :when lower-loose?
    :tags [:wordsign :lower] :back {:when back-contact-loose?}}
   {:here "er" :to "12456" :when no-groupsign-lost? :tags [:groupsign]}
   {:here "ever" :to "5-15" :when initial-ok? :tags [:initial]}
   {:here "every" :to "15" :at :alone :tags [:wordsign]}
   {:here "father" :to "5-124" :when initial-ok? :tags [:initial]}
   {:here "ff" :to true :at :alone :tags [:letters] :back false}
   {:here "ff" :to "235" :at :inside :when no-sign-lost?
    :tags [:groupsign :lower] :back {:not-after ["⠼"]}}
   {:here "first" :to "124-34" :shortform true :tags [:shortform]}
   {:here "for" :to "123456" :when no-longer-sign-lost? :tags [:strong]}
   {:here "friend" :to "124-1235" :shortform :not-before-vowel
    :tags [:shortform]}
   {:here "from" :to "124" :at :alone :tags [:wordsign]}
   {:here "ful" :to "56-123" :at :not-start :tags [:final]}
   {:here "gg" :to true :at :alone :tags [:letters] :back false}
   {:here "gg" :to "2356" :at :inside :when no-sign-lost?
    :tags [:groupsign :lower] :back {:not-after ["⠼"]}}
   {:here "gh" :to true :at :alone :tags [:letters] :back false}
   {:here "gh" :to "126" :when no-groupsign-lost? :tags [:groupsign]}
   {:here "go" :to "1245" :at :alone :tags [:wordsign]}
   {:here "good" :to "1245-145" :shortform true :tags [:shortform]}
   {:here "great" :to "1245-1235-2345" :shortform true :tags [:shortform]}
   {:here "had" :to "456-125" :when initial-ok? :tags [:initial]}
   {:here "have" :to "125" :at :alone :tags [:wordsign]}
   {:here "here" :to "5-125" :when initial-ok? :tags [:initial]}
   {:here "herself" :to "125-12456-124" :shortform true :tags [:shortform]}
   {:here "him" :to "125-134" :shortform :alone-only :tags [:shortform]}
   {:here "himself" :to "125-134-124" :shortform true :tags [:shortform]}
   {:here "his" :to "236" :at :alone :when lower-strict?
    :tags [:wordsign :lower :strict] :back {:when back-contact-strict?}}
   {:here "immediate" :to "24-134-134" :shortform true :tags [:shortform]}
   {:here "in" :to "35" :at :alone :when lower-loose? :tags [:wordsign :lower]
    :back {:when back-contact-loose?}}
   {:here "in" :to "35" :when en-in-groupsign? :tags [:groupsign :lower]}
   {:here "ing" :to "346" :at :not-start :tags [:groupsign]}
   {:here "it" :to "1346" :at :alone :tags [:wordsign]}
   {:here "its" :to "1346-234" :shortform :alone-only :tags [:shortform]}
   {:here "itself" :to "1346-124" :shortform :alone-only :tags [:shortform]}
   {:here "ity" :to "56-13456" :at :not-start :tags [:final]}
   {:here "just" :to "245" :at :alone :tags [:wordsign]}
   {:here "know" :to "5-13" :when initial-ok? :tags [:initial]}
   {:here "knowledge" :to "13" :at :alone :tags [:wordsign]}
   {:here "less" :to "46-234" :at :not-start :tags [:final]}
   {:here "letter" :to "123-1235" :shortform true :tags [:shortform]}
   {:here "like" :to "123" :at :alone :tags [:wordsign]}
   {:here "little" :to "123-123" :shortform true :tags [:shortform]}
   {:here "lord" :to "5-123" :when initial-ok? :tags [:initial]}
   {:here "many" :to "456-134" :when initial-ok? :tags [:initial]}
   {:here "ment" :to "56-2345" :at :not-start :tags [:final]}
   {:here "more" :to "134" :at :alone :tags [:wordsign]}
   {:here "mother" :to "5-134" :when initial-ok? :tags [:initial]}
   {:here "much" :to "134-16" :shortform true :tags [:shortform]}
   {:here "must" :to "134-34" :shortform true :tags [:shortform]}
   {:here "myself" :to "134-13456-124" :shortform true :tags [:shortform]}
   {:here "name" :to "5-1345" :when initial-ok? :tags [:initial]}
   {:here "necessary" :to "1345-15-14" :shortform true :tags [:shortform]}
   {:here "neither" :to "1345-15-24" :shortform true :tags [:shortform]}
   {:here "ness" :to "56-234" :at :not-start :tags [:final]}
   {:here "not" :to "1345" :at :alone :tags [:wordsign]}
   {:here "of" :to "12356" :when no-longer-sign-lost? :tags [:strong]}
   {:here "one" :to "5-135" :when initial-ok? :tags [:initial]}
   {:here "oneself" :to "5-135-124" :shortform true :tags [:shortform]}
   {:here "ong" :to "56-1245" :at :not-start :tags [:final]}
   {:here "ou" :to true :at :alone :tags [:letters] :back false}
   {:here "ou" :to "1256" :when no-groupsign-lost? :tags [:groupsign]}
   {:here "ought" :to "5-1256" :when initial-ok? :tags [:initial]}
   {:here "ound" :to "46-145" :at :not-start :tags [:final]}
   {:here "ount" :to "46-2345" :at :not-start :tags [:final]}
   {:here "ourselves" :to "1256-1235-1236-234" :shortform true
    :tags [:shortform]}
   {:here "out" :to "1256" :at :alone :tags [:wordsign]}
   {:here "ow" :to "246" :when no-groupsign-lost? :tags [:groupsign]}
   {:here "paid" :to "1234-145" :shortform true :tags [:shortform]}
   {:here "part" :to "5-1234" :when initial-ok? :tags [:initial]}
   {:here "people" :to "1234" :at :alone :tags [:wordsign]}
   {:here "perceive" :to "1234-12456-14-1236" :shortform true
    :tags [:shortform]}
   {:here "perceiving" :to "1234-12456-14-1236-1245" :shortform true
    :tags [:shortform]}
   {:here "perhaps" :to "1234-12456-125" :shortform true :tags [:shortform]}
   {:here "question" :to "5-12345" :when initial-ok? :tags [:initial]}
   {:here "quick" :to "12345-13" :shortform true :tags [:shortform]}
   {:here "quite" :to "12345" :at :alone :tags [:wordsign]}
   {:here "rather" :to "1235" :at :alone :tags [:wordsign]}
   {:here "receive" :to "1235-14-1236" :shortform true :tags [:shortform]}
   {:here "receiving" :to "1235-14-1236-1245" :shortform true
    :tags [:shortform]}
   {:here "rejoice" :to "1235-245-14" :shortform true :tags [:shortform]}
   {:here "rejoicing" :to "1235-245-14-1245" :shortform true
    :tags [:shortform]}
   {:here "right" :to "5-1235" :when initial-ok? :tags [:initial]}
   {:here "said" :to "234-145" :shortform true :tags [:shortform]}
   {:here "sh" :to true :at :alone :tags [:letters] :back false}
   {:here "sh" :to "146" :when no-groupsign-lost? :tags [:groupsign]}
   {:here "shall" :to "146" :at :alone :tags [:wordsign]}
   {:here "should" :to "146-145" :shortform :alone-only :tags [:shortform]}
   {:here "sion" :to "46-1345" :at :not-start :tags [:final]}
   {:here "so" :to "234" :at :alone :tags [:wordsign]}
   {:here "some" :to "5-234" :when initial-ok? :tags [:initial]}
   {:here "spirit" :to "456-234" :when initial-ok? :tags [:initial]}
   {:here "st" :to true :at :alone :tags [:letters] :back false}
   {:here "st" :to "34" :when no-groupsign-lost? :tags [:groupsign]}
   {:here "still" :to "34" :at :alone :tags [:wordsign]}
   {:here "such" :to "234-16" :shortform true :tags [:shortform]}
   {:here "th" :to true :at :alone :tags [:letters] :back false}
   {:here "th" :to "1456" :when no-groupsign-lost? :tags [:groupsign]}
   {:here "that" :to "2345" :at :alone :tags [:wordsign]}
   {:here "the" :to "2346" :when no-longer-sign-lost? :tags [:strong]}
   {:here "their" :to "456-2346" :when initial-ok? :tags [:initial]}
   {:here "themselves" :to "2346-134-1236-234" :shortform true
    :tags [:shortform]}
   {:here "there" :to "5-2346" :when initial-ok? :tags [:initial]}
   {:here "these" :to "45-2346" :when initial-ok? :tags [:initial]}
   {:here "this" :to "1456" :at :alone :tags [:wordsign]}
   {:here "those" :to "45-1456" :when initial-ok? :tags [:initial]}
   {:here "through" :to "5-1456" :when initial-ok? :tags [:initial]}
   {:here "thyself" :to "1456-13456-124" :shortform true :tags [:shortform]}
   {:here "time" :to "5-2345" :when initial-ok? :tags [:initial]}
   {:here "tion" :to "56-1345" :at :not-start :tags [:final]}
   {:here "today" :to "2345-145" :shortform true :tags [:shortform]}
   {:here "together" :to "2345-1245-1235" :shortform true :tags [:shortform]}
   {:here "tomorrow" :to "2345-134" :shortform true :tags [:shortform]}
   {:here "tonight" :to "2345-1345" :shortform true :tags [:shortform]}
   {:here "under" :to "5-136" :when initial-ok? :tags [:initial]}
   {:here "upon" :to "45-136" :when initial-ok? :tags [:initial]}
   {:here "us" :to "136" :at :alone :tags [:wordsign]}
   {:here "very" :to "1236" :at :alone :tags [:wordsign]}
   {:here "was" :to "356" :at :alone :when lower-strict?
    :tags [:wordsign :lower :strict] :back {:when back-contact-strict?}}
   {:here "were" :to "2356" :at :alone :when lower-strict?
    :tags [:wordsign :lower :strict] :back {:when back-contact-strict?}}
   {:here "wh" :to true :at :alone :tags [:letters] :back false}
   {:here "wh" :to "156" :when no-groupsign-lost? :tags [:groupsign]}
   {:here "where" :to "5-156" :when initial-ok? :tags [:initial]}
   {:here "which" :to "156" :at :alone :tags [:wordsign]}
   {:here "whose" :to "45-156" :when initial-ok? :tags [:initial]}
   {:here "will" :to "2456" :at :alone :tags [:wordsign]}
   {:here "with" :to "23456" :when no-longer-sign-lost? :tags [:strong]}
   {:here "word" :to "45-2456" :when initial-ok? :tags [:initial]}
   {:here "work" :to "5-2456" :when initial-ok? :tags [:initial]}
   {:here "world" :to "456-2456" :when initial-ok? :tags [:initial]}
   {:here "would" :to "2456-145" :shortform :alone-only :tags [:shortform]}
   {:here "you" :to "13456" :at :alone :tags [:wordsign]}
   {:here "young" :to "5-13456" :when initial-ok? :tags [:initial]}
   {:here "your" :to "13456-1235" :shortform true :tags [:shortform]}
   {:here "yourself" :to "13456-1235-124" :shortform true :tags [:shortform]}
   {:here "yourselves" :to "13456-1235-1236-234" :shortform true
    :tags [:shortform]}])
