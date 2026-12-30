// Unpacking Zstandard (RFC 8878): the blocks, the checksum, all frames of a whole buffer
// (`zstd_all`) and the same a piece at a time (`Zstd_Stream`).
#include <stdlib::{core, vec, option}>

local BLOCK_MAX: long = 1 << 17;
local ROOM: long = 32;              // copies by eights and sixteens may read and write this far past the end
// Why it failed; 0 while it has not
pkg Z_CUT: long = 1;
pkg Z_BAD: long = 2;
pkg Z_NOT: long = 3;                // no frame begins here, at the start
pkg Z_DICTIONARY: long = 4;
pkg Z_WINDOW: long = 5;
pkg Z_SUM: long = 6;
pkg Z_BIG: long = 7;                // more would come out than allowed
pkg Z_TRAILING: long = 8;           // whole buffers: no frame begins here, after one

local LL_BASE: [long; 36] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 18, 20, 22, 24, 28, 32, 40, 48, 64, 128, 256, 512, 1024, 2048, 4096, 8192, 16384, 32768, 65536];
local LL_BITS: [long; 36] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 3, 3, 4, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16];
local ML_BASE: [long; 53] = [3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 37, 39, 41, 43, 47, 51, 59, 67, 83, 99, 131, 259, 515, 1027, 2051, 4099, 8195, 16387, 32771, 65539];
local ML_BITS: [long; 53] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 3, 3, 4, 4, 5, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16];
// How often each code comes when a block brings no counts of its own
local LL_USUAL: [long; 36] = [4, 3, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 1, 1, 1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 3, 2, 1, 1, 1, 1, 1, -1, -1, -1, -1];
local OF_USUAL: [long; 29] = [1, 1, 1, 1, 1, 1, 2, 2, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, -1, -1, -1, -1, -1];
local ML_USUAL: [long; 53] = [1, 4, 3, 2, 2, 2, 2, 2, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, -1, -1, -1, -1, -1, -1, -1];

local log2 n:long -> long { k: long = 0; while (n >> (k + 1) != 0) { k += 1; } return k; }
// `n` bytes at `at`, low first; the caller knows they are there
local le b:[u8] at:long n:long -> long { v: long = 0; for k in 0..n { v |= (b[at + k] as long) << (8 * k); } return v; }

// ─── bits ───────────────────────────────────────────────────────────────────────

// `n` bits (56 at most) from bit `at` on; zeros past the end
local bitsAt b:[u8] at:long n:long -> long {
    k: long = at >> 3;
    v: long = 0;
    if (k + 8 <= b.len) { unsafe { v = (*((b.ptr as long + k) as *u64) >> (at & 7)) as long; } }
    else { j: long = 0; while (k + j < b.len) { v |= (b[k + j] as long) << (8 * j); j += 1; } v >>= (at & 7); }
    return v & ((1 << n) - 1);
}
// For 64 bits of a stream ending at bit `pos` or a little past it: the place of their lowest one,
// a whole byte when the stream has 64 bits below `pos`. 56 bits or more are then below `pos`.
local lowBit pos:long -> long {
    if (pos >= 64) { return ((pos >> 3) - 7) << 3; }
    return pos - 64;
}

// Those 64 bits, from bit `low` on; bits before the stream read as 0. `low + 64` must be no more
// than 8 * b.len + 7, as it is for `lowBit` of a `pos` inside the stream.
local wordAt b:[u8] low:long -> u64 {
    v: u64 = 0;
    if (low >= 0) {
        // low is a multiple of 8 here, and low + 64 <= pos + 7 with pos < 8 * b.len
        unsafe { v = *((b.ptr as long + (low >> 3)) as *u64); }
        return v;
    }
    j: long = 0;
    while (j < 8 && j < b.len) { v |= (b[j] as u64) << (8 * j); j += 1; }
    if (low <= -64) { return 0; }
    return v << (-low);
}
// Most streams are read from their end to their start. `pos` counts the bits left, and goes below 0
// when more were asked for than there were; those read as 0.
local endOf b:[u8] -> long {
    if (b.len == 0 || b[b.len - 1] == 0) { return -1; }
    return (b.len - 1) * 8 + log2(b[b.len - 1] as long);
}
local take b:[u8] inout pos:long n:long -> long {
    pos -= n;
    if (pos >= 0) { return bitsAt(b, pos, n); }
    if (n + pos <= 0) { return 0; }
    return bitsAt(b, 0, n + pos) << -pos;
}

// ─── FSE, the code for lengths and distances ────────────────────────────────────

// Each step packs a symbol (8 bits), how many bits to read (8) and what to add to them (the rest)
local struct Table { log: long, steps: Vec<long> }

local tableFrom norm:[long] log:long -> Option<Table> {
    size: long = 1 << log;
    sym: Vec<long>;
    for _ in 0..size { sym.push(0); }
    next: Vec<long>;
    high: long = size;
    for s in 0..norm.len {
        next.push(norm[s].max(1));
        if (norm[s] < 0) { high -= 1; if (high < 0) { return Option.None; } sym.set(high, s); }
    }
    at: long = 0;
    for s in 0..norm.len {
        for _ in 0..norm[s] {
            sym.set(at, s);
            loop { at = (at + (size >> 1) + (size >> 3) + 3) & (size - 1); if (at < high || high == 0) { break; } }
        }
    }
    if (at != 0) { return Option.None; }
    t: Table = Table { log: log };
    for i in 0..size {
        s: long = sym.get(i);
        n: long = next.get(s);
        next.set(s, n + 1);
        bits: long = log - log2(n);
        t.steps.push(s | bits << 8 | ((n << bits) - size) << 16);
    }
    return Option.Some(t);
}
// The counts at the start of `b`, `used` bytes of it
local readTable b:[u8] mostLog:long symbols:long inout used:long -> Option<Table> {
    if (b.len == 0) { return Option.None; }
    log: long = (b[0] as long & 15) + 5;
    if (log > mostLog) { return Option.None; }
    at: long = 4;
    left: long = 1 << log;
    norm: Vec<long>;
    while (left > 0) {
        if (norm.len() >= symbols || at > b.len * 8) { return Option.None; }
        bits: long = log2(left + 1) + 1;
        v: long = bitsAt(b, at, bits);
        at += bits;
        low: long = (1 << (bits - 1)) - 1;
        edge: long = (1 << bits) - 2 - left;
        if ((v & low) < edge) { at -= 1; v &= low; } else if (v > low) { v -= edge; }
        v -= 1;
        norm.push(v);
        if (v < 0) { left -= 1; } else { left -= v; }
        if (v == 0) {
            loop {
                more: long = bitsAt(b, at, 2);
                at += 2;
                for _ in 0..more { norm.push(0); }
                if (more != 3) { break; }
                if (norm.len() > symbols) { return Option.None; }
            }
        }
    }
    used = (at + 7) >> 3;
    if (left != 0 || used > b.len || norm.len() > symbols) { return Option.None; }
    return tableFrom(norm.asSlice(), log);
}

// ─── Huffman, the code for literals ─────────────────────────────────────────────

// `log` bits look up a symbol (8 bits) and its length
local struct Huffman { log: long, steps: Vec<u16> }

// The last `left` literals of a stream `b` of which `pos` bits are unread, to the address `to`,
// where there is room for them; true if the stream ends with them
local rest steps:[u16] log:long b:[u8] pos:long to:long left:long -> bool {
    mask: long = (1 << log) - 1;
    look: long = 0;                         // `steps` has 1 << log of them
    unsafe { look = steps.ptr as long; }
    // five codes, 55 bits at most, out of each eight bytes
    while (left >= 5 && pos >= 64) {
        k: long = (pos >> 3) - 7;
        v: long = 0;
        at: long = pos - k * 8;
        unsafe {
            v = *((b.ptr as long + k) as *u64) as long;
            for j in 0..5 {
                e: long = *((look + ((v >> (at - log)) & mask) * 2) as *u16) as long;
                *((to + j) as *u8) = e as u8;
                at -= e >> 8;
            }
        }
        to += 5;
        pos = k * 8 + at;
        left -= 5;
    }
    while (left > 0) {
        p: long = pos;
        e: long = steps[take(b, &p, log)] as long;
        unsafe { *(to as *u8) = e as u8; }
        to += 1;
        pos -= e >> 8;
        if (pos < 0) { return false; }
        left -= 1;
    }
    return pos == 0;
}

local readHuffman b:[u8] inout used:long -> Option<Huffman> {
    if (b.len == 0) { return Option.None; }
    w: Vec<long>;
    head: long = b[0] as long;
    if (head >= 128) {
        n: long = head - 127;
        used = 1 + ((n + 1) >> 1);
        if (used > b.len) { return Option.None; }
        for k in 0..n { x: long = b[1 + (k >> 1)] as long; if ((k & 1) == 0) { w.push(x >> 4); } else { w.push(x & 15); } }
    } else {
        used = 1 + head;
        if (used > b.len) { return Option.None; }
        mine: [u8] = b[1..used];
        skip: long = 0;
        match readTable(mine, 6, 256, &skip) {
            None { return Option.None; }
            Some(t) {
                s: [u8] = mine[skip..];
                pos: long = endOf(s);
                if (pos < 0) { return Option.None; }
                // two states take turns
                one: long = take(s, &pos, t.log);
                two: long = take(s, &pos, t.log);
                if (pos < 0) { return Option.None; }
                loop {
                    if (w.len() > 254) { return Option.None; }
                    e: long = t.steps.get(one);
                    w.push(e & 255);
                    one = (e >> 16) + take(s, &pos, (e >> 8) & 255);
                    if (pos < 0) { w.push(t.steps.get(two) & 255); break; }
                    x: long = one;
                    one = two;
                    two = x;
                }
            }
        }
    }
    // the last weight isn't written: it is what makes the sum a power of two
    sum: long = 0;
    for x in w { if (x > 12) { return Option.None; } if (x > 0) { sum += 1 << (x - 1); } }
    if (sum == 0 || w.len() > 255) { return Option.None; }
    log: long = log2(sum) + 1;
    rest: long = (1 << log) - sum;
    if (log > 11 || (rest & (rest - 1)) != 0) { return Option.None; }
    w.push(log2(rest) + 1);
    h: Huffman = Huffman { log: log };
    for x in 1..log + 1 {
        for s in 0..w.len() { if (w.get(s) == x) { for k in 0..1 << (x - 1) { h.steps.push((s | (log + 1 - x) << 8) as u16); } } }
        if (x == 1 && h.steps.len() < 2) { return Option.None; }
    }
    if (h.steps.len() != 1 << log) { return Option.None; }
    return Option.Some(h);
}
// `n` literals out of one stream, onto `out`, which has room for them
local literals h:&Huffman b:[u8] n:long inout out:Vec<u8> -> bool {
    pos: long = endOf(b);
    if (pos < 0) { return false; }
    to: long = 0;
    unsafe { to = out.rawPtr() as long + out.len(); }
    if (!rest(h.steps.asSlice(), h.log, b, pos, to, n)) { return false; }
    unsafe { out.setLen(out.len() + n); }
    return true;
}

// The four streams of `size` literals, `each` of them in the first three, onto `out`, which has
// room for them. They are independent, so they are read side by side while all have eight bytes
// and five literals left, and each is then finished alone. Every fault is the same fault.
local fourStreams h:&Huffman b0:[u8] b1:[u8] b2:[u8] b3:[u8] each:long size:long inout out:Vec<u8> -> bool {
    p0: long = endOf(b0);
    p1: long = endOf(b1);
    p2: long = endOf(b2);
    p3: long = endOf(b3);
    if (p0 < 0 || p1 < 0 || p2 < 0 || p3 < 0) { return false; }
    steps: [u16] = h.steps.asSlice();
    log: long = h.log;
    mask: long = (1 << log) - 1;
    look: long = 0;
    to: long = 0;
    s0: long = 0;
    s1: long = 0;
    s2: long = 0;
    s3: long = 0;
    unsafe {
        look = steps.ptr as long;
        to = out.rawPtr() as long + out.len();
        s0 = b0.ptr as long;
        s1 = b1.ptr as long;
        s2 = b2.ptr as long;
        s3 = b3.ptr as long;
    }
    // the last stream is the shortest
    left: long = size - 3 * each;
    done: long = 0;
    while (left - done >= 5 && p0 >= 64 && p1 >= 64 && p2 >= 64 && p3 >= 64) {
        k0: long = (p0 >> 3) - 7;
        k1: long = (p1 >> 3) - 7;
        k2: long = (p2 >> 3) - 7;
        k3: long = (p3 >> 3) - 7;
        a0: long = p0 - k0 * 8;
        a1: long = p1 - k1 * 8;
        a2: long = p2 - k2 * 8;
        a3: long = p3 - k3 * 8;
        // as in `rest`: each k is 1 or more and its eight bytes are inside its stream; the four
        // write positions are inside the `size` literals, as done + 5 <= left <= each
        unsafe {
            v0: long = *((s0 + k0) as *u64) as long;
            v1: long = *((s1 + k1) as *u64) as long;
            v2: long = *((s2 + k2) as *u64) as long;
            v3: long = *((s3 + k3) as *u64) as long;
            d: long = to + done;
            for j in 0..5 {
                e0: long = *((look + ((v0 >> (a0 - log)) & mask) * 2) as *u16) as long;
                e1: long = *((look + ((v1 >> (a1 - log)) & mask) * 2) as *u16) as long;
                e2: long = *((look + ((v2 >> (a2 - log)) & mask) * 2) as *u16) as long;
                e3: long = *((look + ((v3 >> (a3 - log)) & mask) * 2) as *u16) as long;
                *((d + j) as *u8) = e0 as u8;
                *((d + each + j) as *u8) = e1 as u8;
                *((d + 2 * each + j) as *u8) = e2 as u8;
                *((d + 3 * each + j) as *u8) = e3 as u8;
                a0 -= e0 >> 8;
                a1 -= e1 >> 8;
                a2 -= e2 >> 8;
                a3 -= e3 >> 8;
            }
        }
        p0 = k0 * 8 + a0;
        p1 = k1 * 8 + a1;
        p2 = k2 * 8 + a2;
        p3 = k3 * 8 + a3;
        done += 5;
    }
    if (!rest(steps, log, b0, p0, to + done, each - done)) { return false; }
    if (!rest(steps, log, b1, p1, to + each + done, each - done)) { return false; }
    if (!rest(steps, log, b2, p2, to + 2 * each + done, each - done)) { return false; }
    if (!rest(steps, log, b3, p3, to + 3 * each + done, left - done)) { return false; }
    unsafe { out.setLen(out.len() + size); }
    return true;
}

// ─── blocks ─────────────────────────────────────────────────────────────────────

// What later blocks of a frame may use again
local struct State { huffman: Option<Huffman>, ll: Option<Table>, of: Option<Table>, ml: Option<Table>, rep: long, rep2: long, rep3: long }

// A step of one of the three sequence tables, from a step of `tableFrom`: the next state's base
// (16 bits), how many bits it takes (8), how many extra bits the value has (8), and the value's
// base (32). `base` and `extra` are by symbol; offsets have neither, a code being its own count.
local seqStep step:long base:[long] extra:[long] -> long {
    s: long = step & 255;
    from: long = 0;
    bits: long = s;
    if (base.len == 0) { from = 1 << s; } else { from = base[s]; bits = extra[s]; }
    return (step >> 16) | ((step >> 8) & 255) << 16 | bits << 24 | from << 32;
}
local seqTable inout t:Option<Table> base:[long] extra:[long] -> void {
    match &t {
        None { }
        Some(one) { for i in 0..one.steps.len() { one.steps.set(i, seqStep(one.steps.get(i), base, extra)); } }
    }
}

// The table for one of the three codes, by its mode; true if all went well
local pick b:[u8] mode:long mostLog:long usual:[long] usualLog:long symbols:long base:[long] extra:[long] inout at:long inout t:Option<Table> -> bool {
    if (mode == 3) { return t.isSome(); }
    if (mode == 0) { t = tableFrom(usual, usualLog); seqTable(&t, base, extra); return true; }
    if (mode == 1) {
        if (at >= b.len || b[at] as long >= symbols) { return false; }
        one: Table = Table { log: 0 };
        one.steps.push(seqStep(b[at] as long, base, extra));
        t = Option.Some(one);
        at += 1;
        return true;
    }
    used: long = 0;
    t = readTable(b[at..], mostLog, symbols, &used);
    seqTable(&t, base, extra);
    at += used;
    return t.isSome();
}

// n bytes from s to d by eights, front to back, writing and reading up to 7 bytes too far (8 when
// n is 0 or less). s must be 8 bytes or more behind d, or apart from what is written.
local unsafe copy d:long s:long n:long -> void {
    i: long = 0;
    loop { *((d + i) as *u64) = *((s + i) as *u64); i += 8; if (i >= n) { break; } }
}

// For an offset below 8: the least multiple of it that is 8 or more, so that a byte that far back
// is the same as the one the offset back
local PERIOD: [long; 8] = [0, 8, 8, 9, 8, 10, 12, 14];

// A match, `len` bytes (3 or more) from `far` (1 or more) bytes back, so it may run into what it
// writes and then repeats it. May write 16 bytes past its end.
local unsafe repeated d:long far:long len:long -> void {
    s: long = d - far;
    if (far >= 16) {
        // each sixteen bytes read end where the sixteen written start, or before
        *(d as *u64) = *(s as *u64);
        *((d + 8) as *u64) = *((s + 8) as *u64);
        if (len > 16) { copy(d + 16, s + 16, len - 16); }
    } else if (far >= 8) {
        copy(d, s, len);
    } else {
        // eight bytes one at a time, then by eights from a whole number of periods back: that
        // many are at least 8, so only written bytes are read, and at most far + 8, so none from
        // before the match's source
        for i in 0..8 { *((d + i) as *u8) = *((s + i) as *u8); }
        if (len > 8) { copy(d + 8, d + 8 - PERIOD[far], len - 8); }
    }
}

// A packed block onto `out`, whose frame began at `base`, to make no more than `most` bytes of
// it: 0, Z_CUT or Z_BAD
local block b:[u8] base:long reach:long most:long inout st:State inout out:Vec<u8> -> long {
    if (b.len < 2) { return Z_CUT; }
    kind: long = b[0] as long & 3;
    form: long = (b[0] as long >> 2) & 3;
    lits: Vec<u8>;
    size: long = 0;
    at: long = 0;
    if (kind < 2) {
        at = 1;
        if (form == 1) { at = 2; }
        if (form == 3) { at = 3; }
        if (at >= b.len) { return Z_CUT; }
        size = le(b, 0, at) >> 4;
        if (at == 1) { size = b[0] as long >> 3; }
        if (size > most) { return Z_BAD; }
        lits.reserve(size + ROOM);
        if (kind == 0) { if (size > b.len - at) { return Z_CUT; } lits.extendSlice(b[at..at + size]); at += size; }
        else { for k in 0..size { lits.push(b[at]); } at += 1; }
    } else {
        at = 3;
        bits: long = 10;
        if (form == 2) { at = 4; bits = 14; }
        if (form == 3) { at = 5; bits = 18; }
        if (at > b.len) { return Z_CUT; }
        v: long = le(b, 0, at) >> 4;
        size = v & ((1 << bits) - 1);
        packed: long = v >> bits;
        if (size > most) { return Z_BAD; }
        if (packed > b.len - at) { return Z_CUT; }
        mine: [u8] = b[at..at + packed];
        at += packed;
        if (kind == 2) {
            used: long = 0;
            st.huffman = readHuffman(mine, &used);
            if (!st.huffman.isSome()) { return Z_BAD; }
            mine = mine[used..];
        }
        lits.reserve(size + ROOM);
        match &st.huffman {
            None { return Z_BAD; }
            Some(h) {
                if (form == 0) { if (!literals(h, mine, size, &lits)) { return Z_BAD; } }
                else {
                    if (mine.len < 6 || size < 6) { return Z_BAD; }
                    each: long = (size + 3) >> 2;
                    last: long = size - 3 * each;
                    end1: long = 6 + le(mine, 0, 2);
                    end2: long = end1 + le(mine, 2, 2);
                    end3: long = end2 + le(mine, 4, 2);
                    if (end3 > mine.len || last < 0) { return Z_BAD; }
                    if (!fourStreams(h, mine[6..end1], mine[end1..end2], mine[end2..end3], mine[end3..], each, size, &lits)) { return Z_BAD; }
                }
            }
        }
    }
    if (at >= b.len) { return Z_CUT; }
    count: long = b[at] as long;
    at += 1;
    if (count >= 128) {
        more: long = 1;
        if (count == 255) { more = 2; }
        if (more > b.len - at) { return Z_CUT; }
        if (more == 1) { count = (count - 128) << 8 | b[at] as long; } else { count = le(b, at, 2) + 0x7F00; }
        at += more;
    }
    out.reserve(BLOCK_MAX + ROOM);
    start: long = out.len();
    stop: long = start + most;              // at most BLOCK_MAX past `start`
    done: long = start;
    to: long = 0;
    from: long = 0;
    unsafe { to = out.rawPtr() as long; from = lits.rawPtr() as long; }
    lit: long = 0;
    if (count == 0) { if (at != b.len) { return Z_BAD; } }
    else {
        if (at >= b.len) { return Z_CUT; }
        modes: long = b[at] as long;
        at += 1;
        if ((modes & 3) != 0) { return Z_BAD; }
        if (!pick(b, modes >> 6, 9, LL_USUAL[..], 6, 36, LL_BASE[..], LL_BITS[..], &at, &st.ll)) { return Z_BAD; }
        none: [long; 1];
        if (!pick(b, (modes >> 4) & 3, 8, OF_USUAL[..], 5, 32, none[..0], none[..0], &at, &st.of)) { return Z_BAD; }
        if (!pick(b, (modes >> 2) & 3, 9, ML_USUAL[..], 6, 53, ML_BASE[..], ML_BITS[..], &at, &st.ml)) { return Z_BAD; }
        s: [u8] = b[at..];
        first: long = endOf(s);
        if (first < 0) { return Z_BAD; }
        rep: long = st.rep;
        rep2: long = st.rep2;
        rep3: long = st.rep3;
        left: long = 0;
        match &st.ll { None { return Z_BAD; } Some(ll) { match &st.of { None { return Z_BAD; } Some(of) { match &st.ml { None { return Z_BAD; } Some(ml) {
            llt: [long] = ll.steps.asSlice();
            oft: [long] = of.steps.asSlice();
            mlt: [long] = ml.steps.asSlice();
            a: long = take(s, &first, ll.log);
            o: long = take(s, &first, of.log);
            m: long = take(s, &first, ml.log);
            pos: long = first;
            sp: long = 0;
            unsafe { sp = s.ptr as long; }
            // `word` holds the 64 bits of the stream from bit `low` on, zeros for those before the
            // stream, so bits are taken as `pos -= n` and (word >> (pos - low)) while pos - low >= 0.
            // One sequence takes at most 31 bits of offset, then 16 and 16 of the two lengths, then
            // 9, 9 and 8 for the next states: 89, more than one word. So there is a refill at the
            // start (56 bits or more then, enough for the offset), one before the lengths if their
            // bits are not all held (32 at most), and one before the states if 26 are not.
            word: u64 = 0;
            low: long = 0;
            for k in 0..count {
                le1: long = llt[a];
                oe: long = oft[o];
                me: long = mlt[m];
                // `lowBit` and `wordAt` in line
                if (pos >= 64) {
                    low = ((pos >> 3) - 7) << 3;
                    // as in `wordAt`
                    unsafe { word = *((sp + (low >> 3)) as *u64); }
                } else { low = pos - 64; word = wordAt(s, low); }
                n: long = (oe >> 24) & 255;
                pos -= n;
                far: long = ((oe >> 32) & 0xFFFFFFFF) + ((word >> (pos - low)) as long & ((1 << n) - 1));
                mb: long = (me >> 24) & 255;
                lb: long = (le1 >> 24) & 255;
                if (pos - low < mb + lb) { low = lowBit(pos); word = wordAt(s, low); }
                pos -= mb;
                len: long = (me >> 32) + ((word >> (pos - low)) as long & ((1 << mb) - 1));
                pos -= lb;
                n = (le1 >> 32) + ((word >> (pos - low)) as long & ((1 << lb) - 1));
                if (k + 1 < count) {
                    if (pos - low < 26) { low = lowBit(pos); word = wordAt(s, low); }
                    w: long = (le1 >> 16) & 255;
                    pos -= w;
                    a = (le1 & 0xFFFF) + ((word >> (pos - low)) as long & ((1 << w) - 1));
                    w = (me >> 16) & 255;
                    pos -= w;
                    m = (me & 0xFFFF) + ((word >> (pos - low)) as long & ((1 << w) - 1));
                    w = (oe >> 16) & 255;
                    pos -= w;
                    o = (oe & 0xFFFF) + ((word >> (pos - low)) as long & ((1 << w) - 1));
                }
                if (pos < 0) { return Z_BAD; }
                // 1 to 3 name one of the last three distances; with no literals, the one after it
                if (far > 3) { far -= 3; rep3 = rep2; rep2 = rep; rep = far; }
                else {
                    if (n == 0) { far += 1; }
                    match far {
                        1 { far = rep; }
                        2 { far = rep2; rep2 = rep; rep = far; }
                        _ { if (far == 3) { far = rep3; } else { far = rep - 1; } rep3 = rep2; rep2 = rep; rep = far; }
                    }
                }
                if (n > lits.len() - lit || n + len > stop - done) { return Z_BAD; }
                // `out` has room for BLOCK_MAX + ROOM past `start`, and `lits` for ROOM past its
                // end, so the first sixteen go whatever n is; what is past n is written over or
                // never counted
                unsafe {
                    d: long = to + done;
                    f: long = from + lit;
                    *(d as *u64) = *(f as *u64);
                    *((d + 8) as *u64) = *((f + 8) as *u64);
                    if (n > 16) { copy(d + 16, f + 16, n - 16); }
                }
                done += n;
                lit += n;
                if (far < 1 || far > done - base || far > reach) { return Z_BAD; }
                unsafe { repeated(to + done, far, len); }
                done += len;
            }
            left = pos;
        } } } } } }
        if (left != 0) { return Z_BAD; }
        st.rep = rep;
        st.rep2 = rep2;
        st.rep3 = rep3;
    }
    tail: long = lits.len() - lit;
    if (tail > stop - done) { return Z_BAD; }
    unsafe { if (tail > 0) { copy(to + done, from + lit, tail); } out.setLen(done + tail); }
    return 0;
}

// ─── the checksum, XXH64 ────────────────────────────────────────────────────────

local P1: u64 = 0x9E3779B185EBCA87;
local P2: u64 = 0xC2B2AE3D27D4EB4F;
local P3: u64 = 0x165667B19E3779F9;
local P4: u64 = 0x85EBCA77C2B2AE63;
local P5: u64 = 0x27D4EB2F165667C5;
local turn x:u64 n:long -> u64 { return x << n | x >> (64 - n); }
local round acc:u64 v:u64 -> u64 { return turn(acc + v * P2, 31) * P1; }
local word b:[u8] at:long -> u64 { unsafe { w: [u8] = b[at..at + 8]; return *(w.ptr as *u64); } }

local xxh64 b:[u8] -> u64 {
    h: u64 = P5;
    at: long = 0;
    if (b.len >= 32) {
        v1: u64 = P1 + P2;
        v2: u64 = P2;
        v3: u64 = 0;
        v4: u64 = 0 - P1;
        while (at + 32 <= b.len) {
            v1 = round(v1, word(b, at));
            v2 = round(v2, word(b, at + 8));
            v3 = round(v3, word(b, at + 16));
            v4 = round(v4, word(b, at + 24));
            at += 32;
        }
        h = turn(v1, 1) + turn(v2, 7) + turn(v3, 12) + turn(v4, 18);
        h = (h ^ round(0, v1)) * P1 + P4;
        h = (h ^ round(0, v2)) * P1 + P4;
        h = (h ^ round(0, v3)) * P1 + P4;
        h = (h ^ round(0, v4)) * P1 + P4;
    }
    return ending(h + b.len as u64, b[at..]);
}
// What is left after the whole stripes
local ending start:u64 b:[u8] -> u64 {
    h: u64 = start;
    at: long = 0;
    while (at + 8 <= b.len) { h = turn(h ^ round(0, word(b, at)), 27) * P1 + P4; at += 8; }
    if (at + 4 <= b.len) { h = turn(h ^ (le(b, at, 4) as u64 * P1), 23) * P2 + P3; at += 4; }
    while (at < b.len) { h = turn(h ^ (b[at] as u64 * P5), 11) * P1; at += 1; }
    h = (h ^ h >> 33) * P2;
    h = (h ^ h >> 29) * P3;
    return h ^ h >> 32;
}

// ─── frames ─────────────────────────────────────────────────────────────────────

// `src` unpacked onto the empty `out`, all its frames one after another; 0, or why not when it is
// damaged, cut, has something after its frames or would be longer than `max`.
pkg zstd_all src:[u8] max:long inout out:Vec<u8> -> long {
    at: long = 0;
    if (src.len == 0) { return Z_CUT; }
    while (at < src.len) {
        if (src.len - at < 5) {
            if (at > 0 && !startOfFrame(src[at..])) { return Z_TRAILING; }
            return Z_CUT;
        }
        magic: long = le(src, at, 4);
        at += 4;
        if (magic >> 4 == 0x184D2A5) {                  // a frame of somebody's notes
            if (src.len - at < 4) { return Z_CUT; }
            n: long = le(src, at, 4);
            if (n > src.len - at - 4) { return Z_CUT; }
            at += 4 + n;
            continue;
        }
        if (magic != 0xFD2FB528) {
            if (at > 4) { return Z_TRAILING; }
            return Z_NOT;
        }
        flags: long = src[at] as long;
        at += 1;
        if ((flags & 8) != 0) { return Z_BAD; }
        single: bool = (flags & 32) != 0;
        window: long = 0;
        if (!single) {
            if (at >= src.len) { return Z_CUT; }
            w: long = src[at] as long;
            at += 1;
            window = (1 << (10 + (w >> 3))) / 8 * (8 + (w & 7));
        }
        n: long = (1 << (flags & 3)) >> 1;
        if (n > src.len - at) { return Z_CUT; }
        if (le(src, at, n) != 0) { return Z_DICTIONARY; }
        at += n;
        n = 1 << (flags >> 6);
        if (n == 1 && !single) { n = 0; }
        if (n > src.len - at) { return Z_CUT; }
        size: long = -1;
        if (n > 0) { size = le(src, at, n); if (n == 2) { size += 256; } if (size < 0 || size > max - out.len()) { return Z_BIG; } }
        at += n;
        if (single) { window = size; }
        most: long = window.min(BLOCK_MAX);
        base: long = out.len();
        st: State = State { huffman: Option.None, ll: Option.None, of: Option.None, ml: Option.None, rep: 1, rep2: 4, rep3: 8 };
        loop {
            if (src.len - at < 3) { return Z_CUT; }
            head: long = le(src, at, 3);
            at += 3;
            kind: long = (head >> 1) & 3;
            n = head >> 3;
            if (n > most || kind == 3) { return Z_BAD; }
            took: long = n;
            if (kind == 1) { took = 1; }
            if (took > src.len - at) { return Z_CUT; }
            match kind {
                0 { out.extendSlice(src[at..at + n]); }
                1 { out.reserve(n); for k in 0..n { out.push(src[at]); } }
                2 { why: long = block(src[at..at + n], base, window, most, &st, &out); if (why != 0) { return why; } }
                _ { }
            }
            at += took;
            if (out.len() > max) { return Z_BIG; }
            if ((head & 1) != 0) { break; }
        }
        if (size >= 0 && out.len() - base != size) { return Z_BAD; }
        if ((flags & 4) != 0) {
            if (src.len - at < 4) { return Z_CUT; }
            if (le(src, at, 4) != (xxh64(out.asSlice()[base..]) & 0xFFFFFFFF) as long) { return Z_SUM; }
            at += 4;
        }
    }
    return 0;
}

// ─── a piece at a time ──────────────────────────────────────────────────────────

local WINDOW_MAX: long = 1 << 50;    // no memory holds more, and sums with it stay far from overflowing
local KEPT: long = 1 << 17;         // more than the window kept, so that it moves down seldom
local XXH_STRIPE: long = 32;

// XXH64 of data fed in pieces
local struct Running { v1: u64, v2: u64, v3: u64, v4: u64, buf: [u8; 32], filled: long, length: long }

local running -> Running { return Running { v1: P1 + P2, v2: P2, v3: 0, v4: 0 - P1 }; }

local stripe inout r:Running b:[u8] at:long -> void {
    r.v1 = round(r.v1, word(b, at));
    r.v2 = round(r.v2, word(b, at + 8));
    r.v3 = round(r.v3, word(b, at + 16));
    r.v4 = round(r.v4, word(b, at + 24));
}
local hashed inout r:Running data:[u8] -> void {
    r.length += data.len;
    at: long = 0;
    if (r.filled > 0) {
        while (r.filled < XXH_STRIPE && at < data.len) { r.buf[r.filled] = data[at]; r.filled += 1; at += 1; }
        if (r.filled < XXH_STRIPE) { return; }
        held: [u8; 32] = r.buf;
        stripe(&r, held[..], 0);
        r.filled = 0;
    }
    while (at + XXH_STRIPE <= data.len) { stripe(&r, data, at); at += XXH_STRIPE; }
    while (at < data.len) { r.buf[r.filled] = data[at]; r.filled += 1; at += 1; }
}
local finished r:&Running -> u64 {
    h: u64 = P5;
    if (r.length >= XXH_STRIPE) {
        h = turn(r.v1, 1) + turn(r.v2, 7) + turn(r.v3, 12) + turn(r.v4, 18);
        h = (h ^ round(0, r.v1)) * P1 + P4;
        h = (h ^ round(0, r.v2)) * P1 + P4;
        h = (h ^ round(0, r.v3)) * P1 + P4;
        h = (h ^ round(0, r.v4)) * P1 + P4;
    }
    held: [u8; 32] = r.buf;
    return ending(h + r.length as u64, held[..r.filled]);
}

// Whether `b`, shorter than 5 bytes and the last there is, is how a frame of either kind begins
local startOfFrame b:[u8] -> bool {
    if (b.len == 0) { return false; }
    want: long = 0xFD2FB528;
    if (b[0] as long >> 4 == 5) { want = 0x184D2A50 | (b[0] as long & 15); }
    n: long = b.len.min(4);
    return le(b, 0, n) == (want & ((1 << (8 * n)) - 1));
}

local enum At { Magic, Skip, Header, Block, Sum, Done }

// Unpacking a piece at a time, in the shape of `InflateStream`: `read` what can be had, and when
// it gives nothing, `feed` more if `needsInput`, else `done` or `why` says how it ended. A read
// may give bytes of a step that also failed; they come first.
//
// Frames one after another and skippable frames are read through, as `zstd_all` does; data after
// a frame that does not begin another is left in `unused`. Input that ends inside the first bytes
// of a next frame is cut off, even after one byte of it. A frame that needs more history than
// `most` is refused: that is its window, or `cap` when fewer bytes than the window may come out.
// The output buffer may reach the window and a quarter of it (128 KB at least) and a block of
// 128 KB more, or for a shorter frame of known size that size and a block.
pkg struct Zstd_Stream {
    pkg buf: Vec<u8>, pkg pos: long, pkg ended: bool, pkg hungry: bool,
    pkg most: long,                         // the most history taken
    pkg cap: long, pkg total: long,         // the most that may come out (-1: no limit), and what has
    pkg step: At,
    pkg why: long,
    pkg any: bool,                          // a frame has been read
    pkg skip: long,
    // the frame
    pkg window: long,                       // as the header says: how far back a match may go
    pkg keep: long,                         // how much history is held: the window, or `cap` if less
    pkg block: long, pkg size: long, pkg made: long, pkg sum: bool,
    pkg hash: Running,
    pkg state: State,
    pkg out: Vec<u8>,                       // history, and what is not yet read from `given` on
    pkg given: long,
    pkg slack: long, pkg limit: long         // how far past the window it goes, and the most it takes
}

local freshState -> State { return State { huffman: Option.None, ll: Option.None, of: Option.None, ml: Option.None, rep: 1, rep2: 4, rep3: 8 }; }

methods Zstd_Stream {
    pkg new cap:long most:long -> Zstd_Stream {
        return Zstd_Stream { most: most.min(WINDOW_MAX), cap: cap, step: At.Magic, hash: running(), state: freshState() };
    }
    // Ready for another stream, its memory kept
    pkg reset &self -> void {
        self.buf.clear();
        self.out.clear();
        self.pos = 0;
        self.given = 0;
        self.ended = false;
        self.hungry = false;
        self.step = At.Magic;
        self.why = 0;
        self.any = false;
        self.total = 0;
    }
    pkg feed &self data:[u8] -> void {
        left: long = self.buf.len() - self.pos;
        if (left == 0) { self.buf.clear(); self.pos = 0; }
        else if (self.pos >= left && self.pos >= 65536) {
            unsafe { memcpy(self.buf.rawPtr(), self.buf.rawPtr() + self.pos, left); }
            self.buf.truncate(left);
            self.pos = 0;
        }
        self.buf.extendSlice(data);
        self.hungry = false;
    }
    // No more will come
    pkg endInput &self -> void { self.ended = true; self.hungry = false; }
    pkg needsInput &self -> bool { return self.why == 0 && self.hungry; }
    pkg done &self -> bool {
        match self.step { Done { return self.why == 0 && self.given == self.out.len(); } _ { return false; } }
    }
    // Once `done`: the bytes fed that belong to no frame
    pkg unused &self -> long { return self.buf.len() - self.pos; }
    pkg why &self -> long { return self.why; }
    // Whether output waits to be read
    pkg holds &self -> bool { return self.given < self.out.len(); }

    // What has been unpacked, into dst: how many bytes, 0 when there is nothing to be had
    pkg read &self inout dst:[u8] -> long {
        while (true) {
            if (self.given < self.out.len()) {
                n: long = dst.len.min(self.out.len() - self.given);
                if (n > 0) { unsafe { memcpy(dst.ptr, self.out.rawPtr() as long + self.given, n); } }
                self.given += n;
                return n;
            }
            if (self.why != 0 || self.hungry) { return 0; }
            match self.step {
                Magic { self.magic(); }
                Skip {
                    k: long = self.skip.min(self.buf.len() - self.pos);
                    self.pos += k;
                    self.skip -= k;
                    if (self.skip == 0) { self.step = At.Magic; } else { self.starve(); }
                }
                Header { self.header(); }
                Block { self.nextBlock(); }
                Sum {
                    if (self.buf.len() - self.pos < 4) { self.starve(); }
                    else {
                        if (le(self.buf.asSlice(), self.pos, 4) != (finished(&self.hash) & 0xFFFFFFFF) as long) { self.why = Z_SUM; }
                        self.pos += 4;
                        self.step = At.Magic;
                    }
                }
                Done { return 0; }
            }
        }
        return 0;
    }

    local starve &self -> void {
        if (self.ended) { self.why = Z_CUT; } else { self.hungry = true; }
    }
    local magic &self -> void {
        left: long = self.buf.len() - self.pos;
        if (left < 5) {
            if (!self.ended) { self.hungry = true; }
            else if (self.any && !startOfFrame(self.buf.asSlice()[self.pos..])) { self.step = At.Done; }
            else { self.why = Z_CUT; }
            return;
        }
        m: long = le(self.buf.asSlice(), self.pos, 4);
        if (m >> 4 == 0x184D2A5) {
            if (left < 8) { self.starve(); return; }
            self.skip = le(self.buf.asSlice(), self.pos + 4, 4);
            self.pos += 8;
            self.any = true;
            self.step = At.Skip;
        } else if (m == 0xFD2FB528) {
            self.pos += 4;
            self.step = At.Header;
        } else if (self.any) { self.step = At.Done; }
        else { self.why = Z_NOT; }
    }
    local header &self -> void {
        left: long = self.buf.len() - self.pos;
        if (left < 1) { self.starve(); return; }
        src: [u8] = self.buf.asSlice()[self.pos..];
        flags: long = src[0] as long;
        if ((flags & 8) != 0) { self.why = Z_BAD; return; }
        single: bool = (flags & 32) != 0;
        at: long = 1;
        window: long = 0;
        if (!single) {
            if (at >= left) { self.starve(); return; }
            w: long = src[at] as long;
            at += 1;
            window = (1 << (10 + (w >> 3))) / 8 * (8 + (w & 7));
        }
        n: long = (1 << (flags & 3)) >> 1;
        if (n > left - at) { self.starve(); return; }
        if (le(src, at, n) != 0) { self.why = Z_DICTIONARY; return; }
        at += n;
        n = 1 << (flags >> 6);
        if (n == 1 && !single) { n = 0; }
        if (n > left - at) { self.starve(); return; }
        size: long = -1;
        if (n > 0) { size = le(src, at, n); if (n == 2) { size += 256; } if (size < 0) { self.why = Z_BAD; return; } }
        at += n;
        if (single) { window = size; }
        reach: long = window;                   // the history it can come to need
        if (self.cap >= 0) { reach = reach.min(self.cap); }
        if (reach > self.most) { self.why = Z_WINDOW; return; }
        self.pos += at;
        self.window = window;
        self.keep = reach;                      // the rest works with this: a window can be any number
        self.block = window.min(BLOCK_MAX);
        self.size = size;
        self.made = 0;
        self.sum = (flags & 4) != 0;
        self.hash = running();
        self.state = freshState();
        self.out.clear();                   // all of it has been read
        self.given = 0;
        self.slack = (reach / 4).max(KEPT);
        history: long = reach + self.slack;
        if (size >= 0) { history = history.min(size); }
        self.limit = history + BLOCK_MAX + ROOM;
        // a smaller buffer of an earlier frame would double past the limit: start again
        if (self.out.capacity() < self.limit && 2 * self.out.capacity() > self.limit) {
            empty: Vec<u8>;
            self.out = empty;
        }
        self.step = At.Block;
    }
    // Room for `need` bytes of output. The capacities taken are the limit, its half, a quarter and
    // so on, so that doubling never goes past the limit.
    local room &self need:long -> void {
        if (need <= self.out.capacity()) { return; }
        take: long = self.limit.max(need);
        while ((take + 1) / 2 >= need) { take = (take + 1) / 2; }
        self.out.reserve(take - self.out.len());
    }
    local nextBlock &self -> void {
        left: long = self.buf.len() - self.pos;
        if (left < 3) { self.starve(); return; }
        head: long = le(self.buf.asSlice(), self.pos, 3);
        kind: long = (head >> 1) & 3;
        n: long = head >> 3;
        if (n > self.block || kind == 3) { self.why = Z_BAD; return; }
        took: long = n;
        if (kind == 1) { took = 1; }
        if (took > left - 3) { self.starve(); return; }
        // drop what is beyond the window's reach, once it is enough not to overlap what stays. Where
        // `keep` is `cap`, no more than that has come out and nothing is dropped.
        have: long = self.out.len();
        if (have >= self.keep + self.slack) {
            // in pieces no longer than the way they move, so that none overlaps itself
            shift: long = have - self.keep;
            moved: long = 0;
            while (moved < self.keep) {
                k: long = shift.min(self.keep - moved);
                unsafe { memcpy(self.out.rawPtr() + moved, self.out.rawPtr() + moved + shift, k); }
                moved += k;
            }
            self.out.truncate(self.keep);
            self.given = self.keep;
        }
        start: long = self.out.len();
        self.room(start + BLOCK_MAX + ROOM);
        at: long = self.pos + 3;
        match kind {
            0 { self.out.extendSlice(self.buf.asSlice()[at..at + n]); }
            1 { v: u8 = self.buf.get(at); self.out.reserve(n); for k in 0..n { self.out.push(v); } }
            _ {
                why: long = block(self.buf.asSlice()[at..at + n], 0, self.window, self.block, &self.state, &self.out);
                if (why != 0) {
                    self.why = why;
                    self.out.truncate(start);
                    return;
                }
            }
        }
        self.pos = at + took;
        self.made += self.out.len() - start;
        if (self.size >= 0 && self.made > self.size) { self.why = Z_BAD; self.out.truncate(start); return; }
        got: long = self.out.len() - start;
        if (self.cap >= 0 && got > self.cap - self.total) {
            self.why = Z_BIG;
            self.out.truncate(start + self.cap - self.total);      // what may come out still does
            return;
        }
        self.total += got;
        if (self.sum) { hashed(&self.hash, self.out.asSlice()[start..]); }
        if ((head & 1) != 0) {
            if (self.size >= 0 && self.made != self.size) { self.why = Z_BAD; return; }
            self.any = true;
            self.step = At.Magic;
            if (self.sum) { self.step = At.Sum; }
        }
    }
}
