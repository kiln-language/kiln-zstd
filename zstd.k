// Zstandard (RFC 8878), unpacking: what `zstd` files, many Parquet files and newer web servers use.
//
//     #include <zstd::zstd>
//     back: Result<Vec<u8>, ZstdError> = zstdDecompress(packed, 1 << 30);
//
// `ZstdDecoder` is stdlib's `Codec`, so `CodecReader`, `Chain` and `runAll` work with it.
// Checksums are checked where a frame has one. There is no compressor yet.
#include <stdlib::{core, vec, option, result, fmt, io, codec}>
#include <zstdunpack>

// Why unpacking failed. `Display` gives the sentence.
@open pub enum ZstdError {
    Damaged,
    Truncated,              // the data ends before it is complete
    TooLarge,               // it unpacks to more than `max`, or than `upTo` was given
    MemoryLimit,            // it needs more history than the decoder's `memory` allows
    Checksum,               // a frame does not match its checksum
    Unsupported(str),       // what is not supported
    Trailing                // whole buffers: something follows the data
}

methods ZstdError for Display {
    display &self w:Write -> void {
        match self {
            Damaged { putStr(w, "the data is damaged"); }
            Truncated { putStr(w, "the data is cut short"); }
            TooLarge { putStr(w, "the data is larger than the limit given"); }
            MemoryLimit { putStr(w, "the window needs more than the memory allowed"); }
            Checksum { putStr(w, "the data does not match its check value"); }
            Unsupported(what) { writeTo(w, "{} is not supported", what); }
            Trailing { putStr(w, "something follows the end of the data"); }
        }
    }
}

local PIECE: long = 65536;                  // the input taken in at a time

local errorOf why:long -> ZstdError {
    if (why == Z_CUT) { return ZstdError.Truncated; }
    if (why == Z_BIG) { return ZstdError.TooLarge; }
    if (why == Z_WINDOW) { return ZstdError.MemoryLimit; }
    if (why == Z_SUM) { return ZstdError.Checksum; }
    if (why == Z_DICTIONARY) { return ZstdError.Unsupported("a dictionary"); }
    if (why == Z_TRAILING) { return ZstdError.Trailing; }
    return ZstdError.Damaged;
}

// A whole `.zst` file, at most `max` bytes out: every frame, skippable ones passed over, and
// nothing else. Beside the output it holds little, whatever window the data names.
pub zstdDecompress src:[u8] max:long -> Result<Vec<u8>, ZstdError> {
    out: Vec<u8>;
    why: long = zstd_all(src, max, &out);
    if (why != 0) { return Result.Err(errorOf(why)); }
    return Result.Ok(out);
}

// ─── a piece at a time ───────────────────────────────────────────────────────
// Unpacks `.zst` data: every frame one after another. It stops at the end of the last one; what
// follows is left to the caller (see `unused`).
//
// Between two steps: `ahead` bytes of the next input are held already. A step that answers
// NeedOutput does not count what it has not used as read, so that `read` stops where the data
// does; only bytes of a step that asked for more input can end up beyond the data, `past` of them.
pub struct ZstdDecoder {
    pkg z: Zstd_Stream,
    pkg ahead: long,
    pkg past: long,
    pkg over: bool,
    pkg ended: CodecStatus
}

methods ZstdDecoder {
    // `memory` bounds the window, the history a frame may ask to have kept: what `zstd` writes by
    // default needs 1 << 23, its highest levels 1 << 27. The decoder holds up to the window and a
    // quarter of it (128 KB at least), a block of 128 KB, and about 200 KB of input. It sets no
    // limit on what comes out, and a small file can unpack to very much: count it, or use `upTo`.
    new memory:long -> ZstdDecoder { return ZstdDecoder.upTo(-1, memory); }
    // The same with at most `size` bytes out: more is `TooLarge`. No more history than that is
    // then needed, so a larger window is taken when `size` is within `memory`. -1: no limit.
    upTo size:long memory:long -> ZstdDecoder {
        return ZstdDecoder { z: Zstd_Stream.new(size, memory), ended: CodecStatus.Done };
    }
    // Once `Done`: how many of the bytes counted as read lie beyond the data
    unused &self -> long { return self.past; }
    failure &self -> Option<ZstdError> {
        if (self.z.why() == 0) { return Option.None; }
        return Option.Some(errorOf(self.z.why()));
    }

    // The answer to a step that was offered `offered` bytes. From its first byte on `held` have
    // been fed by now, and the unpacker has not used the last `left` of them.
    local settle &self status:CodecStatus offered:long held:long wrote:long last:bool -> CodecStep {
        end: long = held - self.z.unused();
        read: long = end.max(0).min(offered);
        match status {
            NeedOutput { self.ahead = held - read; }
            NeedInput { read = offered; self.ahead = held - offered; }
            Done {
                if (end > offered && !last) {
                    // the data ends in bytes held from before that this step was not offered
                    self.ahead = held - offered;
                    return CodecStep { read: offered, wrote: wrote, status: CodecStatus.NeedInput };
                }
                self.past = (-end).max(0);
                self.over = true;
                self.ended = status;
            }
            Failed {
                if (self.z.why() == Z_CUT) { read = offered; }
                self.over = true;
                self.ended = status;
            }
        }
        return CodecStep { read: read, wrote: wrote, status: status };
    }
}

methods ZstdDecoder for Codec {
    step &self input:[u8] inout out:[u8] last:bool -> CodecStep {
        if (self.over) { return CodecStep { read: 0, wrote: 0, status: self.ended }; }
        ahead: long = self.ahead;
        i: long = ahead.min(input.len);
        o: long = 0;
        status: CodecStatus = CodecStatus.NeedOutput;
        loop {
            if (o < out.len) {
                n: long = self.z.read(&out[o..]);
                o += n;
                if (n > 0) { continue; }
            }
            if (self.z.why() != 0 && !self.z.holds()) { status = CodecStatus.Failed; break; }
            if (self.z.needsInput()) {
                if (i < input.len) {
                    k: long = (input.len - i).min(PIECE);
                    self.z.feed(input[i..i + k]);
                    i += k;
                    continue;
                }
                if (last) { self.z.endInput(); continue; }
                status = CodecStatus.NeedInput;
                break;
            }
            if (self.z.done()) { status = CodecStatus.Done; }
            break;
        }
        return self.settle(status, input.len, i.max(ahead), o, last);
    }
    why &self -> str {
        why: long = self.z.why();
        if (why == 0) { return ""; }
        if (why == Z_CUT) { return "zstd: cut off"; }
        if (why == Z_NOT) { return "zstd: not Zstandard data"; }
        if (why == Z_DICTIONARY) { return "zstd: packed with a dictionary, which is not supported"; }
        if (why == Z_WINDOW) { return "zstd: the window is larger than allowed"; }
        if (why == Z_SUM) { return "zstd: the checksum is wrong"; }
        if (why == Z_BIG) { return "zstd: longer than allowed"; }
        return "zstd: damaged";
    }
    reset &self -> void {
        self.z.reset();
        self.ahead = 0;
        self.past = 0;
        self.over = false;
    }
}
