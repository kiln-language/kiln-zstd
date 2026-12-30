# zstd

Zstandard (RFC 8878) for Kiln: unpacking `.zst` data, whole or a piece at a time. Written in Kiln,
no C library needed. There is no compressor yet.

Whole:

```
#include <stdlib::{core, vec, result, io, codec, basenc}>
#include <zstd::zstd>

main -> int {
    // "hello" as `zstd` packs it, in base64
    match runAll(Base64Decode.new(), "KLUv/SQFKQAAaGVsbG+jbZ+I" as [u8]) {
        Err(e) { return 1; }
        Ok(packed) {
            match zstdDecompress(packed.asSlice(), 1 << 20) {
                Ok(data) { println("{}", data.len()); }
                Err(why) { println("{}", why); }
            }
        }
    }
    return 0;
}
```

A piece at a time, with `CodecReader` (here over a file, so memory stays small however large it is):

```
#include <stdlib::{core, vec, result, io, file, codec}>
#include <zstd::zstd>

main -> int {
    match File.openRead("data.zst") {
        Err(e) { println("no data.zst"); }
        Ok(f) {
            r: CodecReader<ZstdDecoder, File> = CodecReader.of(ZstdDecoder.new(1 << 27), f);
            buf: [u8; 4096];
            total: long = 0;
            loop {
                n: long = r.read(&buf[..]);
                if (n <= 0) { break; }
                total += n;
            }
            println("{} bytes", total);
        }
    }
    return 0;
}
```

`zstdDecompress` is strict: every frame and then nothing, so cut input and trailing bytes are
errors, and at most `max` bytes come out. `ZstdDecoder` stops at the end of the data, and
`unused()` says how many of the bytes it took lie beyond. Its `memory` bounds the window a frame may
ask for, not the output: a small file can unpack to very much, so count what comes out when you do
not trust the file, or use `ZstdDecoder.upTo`. Checksums are checked where a frame has one. Frames
packed with a dictionary are refused as `Unsupported`. `kilnc interface` prints every public name.

## Installing

    kiln add zstd

needs Kiln (https://github.com/kiln-language/kiln).

## Tests

    bash tests/run.sh [compiler]

## License

Mozilla Public License 2.0, see [LICENSE](LICENSE). Written from RFC 8878.
