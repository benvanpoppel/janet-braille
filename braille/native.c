/* braille/native.c - word lists for back-translation by search, in C
 *
 * This file is part of janet-braille.
 *
 * janet-braille is free software; you are free to copy and/or modify
 * it under the terms of the GNU General Public License (GPL) as
 * published by the Free Software Foundation - version 3 or, at your
 * option, any later version.
 *
 * janet-braille is distributed in the hope that it will be useful, but
 * without any warranty; without even the implied warranty of
 * merchantability or fitness for a particular purpose. See the file
 * COPYING for further details.
 */

/* A word list (a lexicon: word -> cost) kept outside Janet's heap.
 *
 * Janet's garbage collector walks everything live at every collection.
 * A word list of 160,000 words as a Janet table made each collection
 * some 40 ms; as one of these it is one object the collector doesn't
 * look into. It answers what back-search asks of a word list: a
 * word's cost ((words w), or get), whether some word starts with a
 * string (prefix?), and the surprise of a spelling under a model of
 * the words' letters (bits). It is also put (put words w cost),
 * counted (length) and walked in sorted order (eachk, next). */

#include <janet.h>
#include <math.h>
#include <stdlib.h>
#include <string.h>

/* Counts keyed by a number: open addressing, linear probing. Key 0 is
 * never used (keys have a nonzero high byte: see model_key). */
typedef struct {
    uint32_t *keys;
    uint32_t *counts;
    uint32_t cap; /* a power of two */
    uint32_t n;
} Counts;

static void counts_init(Counts *c) {
    c->cap = 1024;
    c->n = 0;
    c->keys = janet_calloc(c->cap, sizeof(uint32_t));
    c->counts = janet_calloc(c->cap, sizeof(uint32_t));
    if (!c->keys || !c->counts) JANET_OUT_OF_MEMORY;
}

static void counts_free(Counts *c) {
    janet_free(c->keys);
    janet_free(c->counts);
    c->keys = c->counts = NULL;
    c->cap = c->n = 0;
}

static uint32_t mix(uint32_t k) {
    k ^= k >> 16;
    k *= 0x45d9f3bU;
    k ^= k >> 16;
    return k;
}

static void counts_add(Counts *c, uint32_t key) {
    if (2 * (c->n + 1) > c->cap) {
        Counts big;
        big.cap = c->cap * 2;
        big.n = 0;
        big.keys = janet_calloc(big.cap, sizeof(uint32_t));
        big.counts = janet_calloc(big.cap, sizeof(uint32_t));
        if (!big.keys || !big.counts) JANET_OUT_OF_MEMORY;
        for (uint32_t i = 0; i < c->cap; i++) {
            if (!c->keys[i]) continue;
            uint32_t j = mix(c->keys[i]) & (big.cap - 1);
            while (big.keys[j]) j = (j + 1) & (big.cap - 1);
            big.keys[j] = c->keys[i];
            big.counts[j] = c->counts[i];
            big.n++;
        }
        counts_free(c);
        *c = big;
    }
    uint32_t j = mix(key) & (c->cap - 1);
    while (c->keys[j] && c->keys[j] != key) j = (j + 1) & (c->cap - 1);
    if (!c->keys[j]) {
        c->keys[j] = key;
        c->n++;
    }
    c->counts[j]++;
}

static uint32_t counts_get(const Counts *c, uint32_t key) {
    if (!c->cap) return 0;
    uint32_t j = mix(key) & (c->cap - 1);
    while (c->keys[j]) {
        if (c->keys[j] == key) return c->counts[j];
        j = (j + 1) & (c->cap - 1);
    }
    return 0;
}

typedef struct {
    /* The words, each NUL-ended, one after another in text */
    char *text;
    size_t text_len, text_cap;
    uint32_t *start;    /* word i's offset in text */
    uint32_t *len;      /* and its length */
    double *cost;
    uint32_t n, cap;
    /* Hash of word indices (+1; 0 is empty) */
    uint32_t *slots;
    uint32_t nslots;    /* a power of two */
    /* The words in byte order, made when first needed */
    uint32_t *sorted;
    int sorted_ok;
    /* The letter model: counts of each two and three bytes in
     * "^^" word "$", made when first needed */
    Counts bi, tri;
    int model_ok;
} Words;

static uint32_t hash_bytes(const uint8_t *s, int32_t n) {
    uint32_t h = 2166136261U;
    for (int32_t i = 0; i < n; i++) {
        h ^= s[i];
        h *= 16777619U;
    }
    return h;
}

static const char *word_at(const Words *w, uint32_t i) {
    return w->text + w->start[i];
}

/* Index of the word s, or -1 */
static int64_t words_find(const Words *w, const uint8_t *s, int32_t n) {
    if (!w->nslots) return -1;
    uint32_t j = hash_bytes(s, n) & (w->nslots - 1);
    while (w->slots[j]) {
        uint32_t i = w->slots[j] - 1;
        if (w->len[i] == (uint32_t) n && !memcmp(word_at(w, i), s, n)) return i;
        j = (j + 1) & (w->nslots - 1);
    }
    return -1;
}

static void words_rehash(Words *w, uint32_t nslots) {
    janet_free(w->slots);
    w->nslots = nslots;
    w->slots = janet_calloc(nslots, sizeof(uint32_t));
    if (!w->slots) JANET_OUT_OF_MEMORY;
    for (uint32_t i = 0; i < w->n; i++) {
        uint32_t j = hash_bytes((const uint8_t *) word_at(w, i), w->len[i]) & (nslots - 1);
        while (w->slots[j]) j = (j + 1) & (nslots - 1);
        w->slots[j] = i + 1;
    }
}

static void words_put(Words *w, const uint8_t *s, int32_t n, double cost) {
    int64_t found = words_find(w, s, n);
    if (found >= 0) {
        w->cost[found] = cost;
        return;
    }
    if (w->n == w->cap) {
        w->cap = w->cap ? 2 * w->cap : 1024;
        w->start = janet_realloc(w->start, w->cap * sizeof(uint32_t));
        w->len = janet_realloc(w->len, w->cap * sizeof(uint32_t));
        w->cost = janet_realloc(w->cost, w->cap * sizeof(double));
        if (!w->start || !w->len || !w->cost) JANET_OUT_OF_MEMORY;
    }
    if (w->text_len + n + 1 > w->text_cap) {
        while (w->text_len + n + 1 > w->text_cap)
            w->text_cap = w->text_cap ? 2 * w->text_cap : 65536;
        w->text = janet_realloc(w->text, w->text_cap);
        if (!w->text) JANET_OUT_OF_MEMORY;
    }
    if (w->text_len + n + 1 > UINT32_MAX) janet_panic("word list too large");
    memcpy(w->text + w->text_len, s, n);
    w->text[w->text_len + n] = 0;
    w->start[w->n] = (uint32_t) w->text_len;
    w->len[w->n] = (uint32_t) n;
    w->cost[w->n] = cost;
    w->text_len += n + 1;
    w->n++;
    w->sorted_ok = 0;
    if (w->model_ok) {
        counts_free(&w->bi);
        counts_free(&w->tri);
        w->model_ok = 0;
    }
    if (2 * w->n > w->nslots) {
        words_rehash(w, w->nslots ? 2 * w->nslots : 2048);
    } else {
        uint32_t j = hash_bytes(s, n) & (w->nslots - 1);
        while (w->slots[j]) j = (j + 1) & (w->nslots - 1);
        w->slots[j] = w->n;
    }
}

/* Byte order, as Janet compares strings */
static int cmp_bytes(const uint8_t *a, uint32_t na, const uint8_t *b, uint32_t nb) {
    uint32_t m = na < nb ? na : nb;
    int c = memcmp(a, b, m);
    if (c) return c;
    return na < nb ? -1 : (na > nb ? 1 : 0);
}

static const Words *sort_words;

static int cmp_index(const void *x, const void *y) {
    uint32_t i = *(const uint32_t *) x, j = *(const uint32_t *) y;
    return cmp_bytes((const uint8_t *) word_at(sort_words, i), sort_words->len[i],
                     (const uint8_t *) word_at(sort_words, j), sort_words->len[j]);
}

static void words_sort(Words *w) {
    if (w->sorted_ok) return;
    janet_free(w->sorted);
    w->sorted = janet_malloc((w->n ? w->n : 1) * sizeof(uint32_t));
    if (!w->sorted) JANET_OUT_OF_MEMORY;
    for (uint32_t i = 0; i < w->n; i++) w->sorted[i] = i;
    sort_words = w;
    qsort(w->sorted, w->n, sizeof(uint32_t), cmp_index);
    sort_words = NULL;
    w->sorted_ok = 1;
}

/* Position of the first word not before s, in sorted order */
static uint32_t lower_bound(Words *w, const uint8_t *s, int32_t n) {
    words_sort(w);
    uint32_t lo = 0, hi = w->n;
    while (lo < hi) {
        uint32_t mid = lo + (hi - lo) / 2;
        uint32_t i = w->sorted[mid];
        if (cmp_bytes((const uint8_t *) word_at(w, i), w->len[i], s, n) < 0) lo = mid + 1;
        else hi = mid;
    }
    return lo;
}

/* Two or three bytes as one key, each byte plus one so that no key is
 * 0 and ^^ differs from a shorter key */
static uint32_t key2(uint8_t a, uint8_t b) {
    return ((uint32_t) a + 1) << 9 | ((uint32_t) b + 1);
}

static uint32_t key3(uint8_t a, uint8_t b, uint8_t c) {
    return (((uint32_t) a + 1) << 18) | (((uint32_t) b + 1) << 9) | ((uint32_t) c + 1);
}

static void words_model(Words *w) {
    if (w->model_ok) return;
    counts_init(&w->bi);
    counts_init(&w->tri);
    for (uint32_t i = 0; i < w->n; i++) {
        const uint8_t *s = (const uint8_t *) word_at(w, i);
        uint32_t n = w->len[i];
        /* p = "^^" s "$" */
        uint32_t plen = n + 3;
        for (uint32_t k = 0; k + 2 < plen; k++) {
            uint8_t a = k < 2 ? '^' : s[k - 2];
            uint8_t b = k + 1 < 2 ? '^' : s[k - 1];
            uint8_t c = k + 2 < 2 ? '^' : (k + 2 - 2 < n ? s[k] : '$');
            counts_add(&w->bi, key2(a, b));
            counts_add(&w->tri, key3(a, b, c));
        }
    }
    w->model_ok = 1;
}

static int words_gc(void *p, size_t size) {
    (void) size;
    Words *w = (Words *) p;
    janet_free(w->text);
    janet_free(w->start);
    janet_free(w->len);
    janet_free(w->cost);
    janet_free(w->slots);
    janet_free(w->sorted);
    if (w->model_ok) {
        counts_free(&w->bi);
        counts_free(&w->tri);
    }
    return 0;
}

static int words_get(void *p, Janet key, Janet *out) {
    Words *w = (Words *) p;
    if (!janet_checktypes(key, JANET_TFLAG_BYTES) || janet_checktype(key, JANET_KEYWORD))
        return 0;
    JanetByteView v = janet_getbytes(&key, 0);
    int64_t i = words_find(w, v.bytes, v.len);
    if (i < 0) return 0;
    *out = janet_wrap_number(w->cost[i]);
    return 1;
}

static void words_put_method(void *p, Janet key, Janet value) {
    if (!janet_checktypes(key, JANET_TFLAG_STRING | JANET_TFLAG_BUFFER))
        janet_panicf("expected a word, got %v", key);
    if (!janet_checktype(value, JANET_NUMBER))
        janet_panicf("expected a number for a word's cost, got %v", value);
    JanetByteView v = janet_getbytes(&key, 0);
    words_put((Words *) p, v.bytes, v.len, janet_unwrap_number(value));
}

static Janet words_call(void *p, int32_t argc, Janet *argv) {
    janet_fixarity(argc, 1);
    Janet out;
    return words_get(p, argv[0], &out) ? out : janet_wrap_nil();
}

static size_t words_length(void *p, size_t size) {
    (void) size;
    return ((Words *) p)->n;
}

/* Keys in sorted order: after key, the next word */
static Janet words_next(void *p, Janet key) {
    Words *w = (Words *) p;
    uint32_t pos;
    words_sort(w);
    if (janet_checktype(key, JANET_NIL)) {
        pos = 0;
    } else {
        JanetByteView v = janet_getbytes(&key, 0);
        pos = lower_bound(w, v.bytes, v.len);
        if (pos < w->n) {
            uint32_t i = w->sorted[pos];
            if (w->len[i] == (uint32_t) v.len && !memcmp(word_at(w, i), v.bytes, v.len)) pos++;
        }
    }
    if (pos >= w->n) return janet_wrap_nil();
    uint32_t i = w->sorted[pos];
    return janet_stringv((const uint8_t *) word_at(w, i), w->len[i]);
}

static void words_tostring(void *p, JanetBuffer *b) {
    janet_formatb(b, "%d words", ((Words *) p)->n);
}

static const JanetAbstractType words_type = {
    "braille/words",
    words_gc,
    NULL,
    words_get,
    words_put_method,
    NULL,
    NULL,
    words_tostring,
    NULL,
    NULL,
    words_next,
    words_call,
    words_length,
    JANET_ATEND_LENGTH
};

static Words *getwords(Janet *argv, int32_t n) {
    return (Words *) janet_getabstract(argv, n, &words_type);
}

JANET_FN(cfun_words,
         "(native/words)",
         "A new, empty word list: put words in with their costs.") {
    janet_fixarity(argc, 0);
    (void) argv;
    Words *w = janet_abstract(&words_type, sizeof(Words));
    memset(w, 0, sizeof(Words));
    return janet_wrap_abstract(w);
}

JANET_FN(cfun_words_p,
         "(native/words? x)",
         "Is x a word list made by native/words?") {
    janet_fixarity(argc, 1);
    return janet_wrap_boolean(janet_checkabstract(argv[0], &words_type) != NULL);
}

JANET_FN(cfun_prefix,
         "(native/prefix? words s)",
         "Does some word in the list start with s (or is s)?") {
    janet_fixarity(argc, 2);
    Words *w = getwords(argv, 0);
    JanetByteView s = janet_getbytes(argv, 1);
    uint32_t pos = lower_bound(w, s.bytes, s.len);
    if (pos >= w->n) return janet_wrap_false();
    uint32_t i = w->sorted[pos];
    return janet_wrap_boolean(w->len[i] >= (uint32_t) s.len &&
                              !memcmp(word_at(w, i), s.bytes, s.len));
}

JANET_FN(cfun_bits,
         "(native/bits words s ended)",
         "Bits of surprise in the spelling of the letters s, from the word's "
         "start, under a model of the list's words: for each byte, after the "
         "two before it (^ for the start), -log2 (n3 + 1) / (n2 + 28); with "
         "the word's end ($) if ended.") {
    janet_fixarity(argc, 3);
    Words *w = getwords(argv, 0);
    JanetByteView s = janet_getbytes(argv, 1);
    int ended = janet_truthy(argv[2]);
    words_model(w);
    uint32_t n = (uint32_t) s.len;
    uint32_t plen = n + 2 + (ended ? 1 : 0);
    double bits = 0;
    for (uint32_t k = 0; k + 2 < plen; k++) {
        uint8_t a = k < 2 ? '^' : s.bytes[k - 2];
        uint8_t b = k + 1 < 2 ? '^' : s.bytes[k - 1];
        uint8_t c = k < n ? s.bytes[k] : '$';
        uint32_t c3 = counts_get(&w->tri, key3(a, b, c));
        uint32_t c2 = counts_get(&w->bi, key2(a, b));
        bits += -log2(((double) c3 + 1) / ((double) c2 + 28));
    }
    return janet_wrap_number(bits);
}

JANET_MODULE_ENTRY(JanetTable *env) {
    JanetRegExt cfuns[] = {
        JANET_REG("words", cfun_words),
        JANET_REG("words?", cfun_words_p),
        JANET_REG("prefix?", cfun_prefix),
        JANET_REG("bits", cfun_bits),
        JANET_REG_END
    };
    janet_cfuns_ext(env, "native", cfuns);
    janet_register_abstract_type(&words_type);
}
