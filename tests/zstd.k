// `ZstdDecoder` against `zstdDecompress`: fed a byte, odd numbers of bytes or all at once, over
// whole, cut and damaged data, the two give the same bytes or both give the same error
#include <stdlib::{core, string, vec, option, result, fmt, io, codec, basenc}>
#include <zstd::zstd>

local unpacked b:str -> Vec<u8> {
    match runAll(Base64Decode.new(), b as [u8]) { Ok(v) { return v; } Err(e) { panic("base64"); } }
}

// words
local s0 -> Vec<u8> {
    t: String;
    t.pushStr("KLUv/WD7EoUbAOQCYmxvY2sgbWF0Y2h3aW5kb3dsaXRlcmFsIG9mZnJhbWV0aGVvZm9mb2ZibG9ja4HBqLEHKWQ6IQQIQ4Egx9gN");
    t.pushStr("ETAIxEjQIQmZSJIkhdbwXBaamw8fI0h3iB48Zkrr24khC4TRUhq9kOjWBjdpGyMBwtedk4PMPfYmJNPoRDl4xlavBtk5TgNuo8b+");
    t.pushStr("nCczrZMbCfOJq8QzqNTKfIfqkijUBp7raG0xCPAO6kfU8WQvI3qyjNJOrIDaJ75FRZv2JOUDaMYrvuppYZ5h03aUW0fUOrsF1zXV");
    t.pushStr("gjt/Rrdo2IDBzfTFFnO4lYrdkMPuMxuWYdvFgABelgyxm8jkNLQdk7ZaqBcicWWsU0nG20clCI0GGYWdB+gJhcSSnaI7QAXdqctH");
    t.pushStr("OOqBAFzLDBvsdhvSni6mIx0YMxnt81fi6NlqL4BCkpB7ia+u2V/6r/QN+YA/HwCTxcK5hp8xgUqaEGUQ3yJWpU8egMNiu1gHhWrY");
    t.pushStr("HNGgVDH70za7AtpfwLHytwPNOixFZ2/4QflsCNUqmCxrCe0b99gSNVGloOzXwrZbSBj+zy1BNN++2aj6lAsBxGnP9oG/JMOP3sIS");
    t.pushStr("aDYOMi4Sk/DBTj4CXerU7/iMeiT80KR1aOXsn1jJcXcfm6KB1zfOfVIOSNTz+gRHJc+JFTzQH1vk3yRgAYCQqy5St16tfhaoSNim");
    t.pushStr("zoR4Jjvj7u4bYfgOCilNUIVJsBGPRVgUeixHZDEMol+uC3iIEwxzBC+zc7QErWhrMw85gyof9SWpjyzOBZwnBpQ10VpO83a4zBBh");
    t.pushStr("kc8/0Y19GUX+J6jz0ha6xdMYbIAmHQ204j77VpAzDJJkIR/rEsn+hdY4hiUpd6AGfU3wBi5Z++07rycfrcgIbBeGQ/WVcnQLatdu");
    t.pushStr("h8zAuXchd1zFS2E5lf8zuwBJ4XRjfna9kDgeCGqax2F+GsTXGPUvM+XrVEj0lwmw/nMdk0HtnC3MDVm0mRYGqCpP+wu5jcW4dkNQ");
    t.pushStr("iWRr0QBTnnOkitzwiYAz6BiDRAyjUP4a4AoshAtks8gNQQX904liAVmL8+GemnnTPj7KHUkeiXvJ3G80CS23UtwnLwUqg8SVv/V2");
    t.pushStr("0SD+lLZ+QxZSsyBeoAZ0VwdDItnHdxKjXY0YLSPI00VBYD4CtMGaNpmrdrJDTnKS+amRIk4fjyIRqokscYsIQRU=");
    unsafe { return unpacked(t.view()); }
}

// words with a checksum, in blocks
local s1 -> Vec<u8> {
    t: String;
    t.pushStr("KLUv/QRgrAYA0sQNEtClAyBdIZGdhCkkSfYCaERpAaNXcSqrfjRN03RP9z1dffV09VXIkB4hUx/kOBjGqTiVCcIECEuogEMpZDog");
    t.pushStr("AoIQY+kBEaggowyCUBEJkYsB+PiO9k9yGWTw6LjpFU3tJuk8JvYVimVMhI+lmg8eTmKWyIAZaVSqtNVrBMciUQns+lA9eLJW4eX+");
    t.pushStr("4dq0B/KOXGKBkknjLLtPqr881QGJRoHrLICwDKUNK/tfdYVSt+pgoGhZBUj2aaOB2wV684KaDz1Vyn2KUmc7G6FMmljTk7ekbAUA");
    t.pushStr("8G9mb2ZvZm9mdGhvZnRob2Z0aGUgbWF0Y2ggd2luZD+g0OMwAiIwhhzkA2dCgIniXqiSlisUyz4Ed5IcJNFmlPcuduw28lYv+6V+");
    t.pushStr("oXJOkjiInlB8CTfNha0sPOQgk+Doc+pIvBUIn1mkLHkleUIiWVkhcXkmCLIcGY6AAxiwWzGQhjVx+BXZlZf5cFJsDoftJw+sDh3s");
    t.pushStr("5qEzJ4hcquWj44rb4e46ud9gbb7b0yL0BAB4b2ZvZm9mdGh0aG9mIHdpPuAQFIIMc3cDrJSA/f8NbOpB+HZp6biMAEByduftZAna");
    t.pushStr("/G2gpHeUKUIuozNT8hMOj78B7gnP1WYOhD0D2yfI4e5jmtm87zUNl3cGI4KWKrwiPyFbYSfPxjkJZsxb25M1fIDwvK7IdXeEe+7y");
    t.pushStr("YJLyplyB2fAnPNNwxzHi0Q/uZ1GFzBJONvnP29pxhI/BAtQEAHhvZmZyYW1vZm9mdGh0aGU6oODFYiCCI1AoYQ9t00PcImOT30FP");
    t.pushStr("6EfbSZAOaaY4IgPTR7wW+mV8y9rhECa7U2x9ODJ9rXJfJMMo5/5XoLy+MqD/WXpGjrqV2IFLDbrrlMAiIObtxJdGX0z1lTCmPrMI");
    t.pushStr("lFFEb53OT3Rl6Q3Sbh+bLuRAvCVX9pxAvm4net4TpMcAbLsQgCCa2Qj8BACAb2ZvZm9mb2YgYmxvY2sgbT3gEBJDELIqeuTXpW9y");
    t.pushStr("5hfLUBVXCBb4lJkCAQoZaX5EsVKjGG4CieOKI8lDsovdRvEulswVf0/+4BxpvCDg0ZEzMo5ibtIjs+SkeZt4DEvuHvqikNlAhBLc");
    t.pushStr("VbHJ4+E1GTjcQcdAllyy3E+0gnM7hEWU9PTSsRD38yzCGDF3dBKmE9pk9LObcpJzod1Puau8AAAoYmxvY2sGcAA3txh0AyGtE3Dn");
    t.pushStr("e/hAZAEAAP3GiwM=");
    unsafe { return unpacked(t.view()); }
}

// noise, stored
local s2 -> Vec<u8> {
    t: String;
    t.pushStr("KLUv/WS8AeEVAN5AXshLB9fNceRo89BiUI3nlU+if/qHr7RM5dyqeweZMLqiABvFwak7fSyGoHUyMciHNgnQgO2l8nEckEj1qOQn");
    t.pushStr("InfKFp/sDAZcnjuBE3+JBO5WUlTeWLGxIhTb1pnG7Qi3FL3+V//ONO4Q3DNvssE4fFAbyQpoE9gztClkf3mzEYnabDWmfU0FdnXB");
    t.pushStr("sGZwLnTmCbhBXdlecodcmGY5+ADNNULIXiTadYgxKDUFK5VngCuiByMcmytxfS8P1wVnclFoCLS2DT1nCmV+Buj34jg9GGN5MCpV");
    t.pushStr("nx1Y6R+YDc66Skb7yfF3yu72TH0/j0QH0Fah/lhRFw6ub/gWl54AGgeuFwQrgAl7DTCnguZUM+b5wXpXzXrqWfCoCGFOwJuh8mQW");
    t.pushStr("8ksv2WkdgWOMVYmux+1nLNa93bti1fCNW+wvXM1qcDpxx7N7WETSK4G4wJvqtbJj83wKJyu1wAXSdxfCsa2pGFE8mdfNpA7gnN8M");
    t.pushStr("c3fl3rulVf9eABIxZsn06hpWkU8ccxTSpjU9sAz6J++lJJX8Ahw6Sfc1ONmPg2uBx+iaUcniicgwdy2fFArTzhyZBtv3GTPx5EEV");
    t.pushStr("G3dmOdPUrp0bpHzCq9+zWGeaqXLHHErV8Zhx0GE0HYoBdky6pBNXWDF8wBLsja+8XWzIpRGbhDY/Wdb+D1U8bnAVQDdSKr/uNLk3");
    t.pushStr("3+D8vJx27raJ2mte8jDnn/Noe+TG+2h4/5brCEr17wQv5BgHuCZLgIQPo3gKMb41Rn1uCVh3vTK/yEkkGnFM6GlxEzQnfMPPs0j5");
    t.pushStr("YPrO4KJf8SluT/B2eYb/ijhc9NpJSQd2X+NbztRMvz7uzoUCAyGhhyaJBSrzDAA0+8XLd1r698lc+o0IfS89A0Zu51bVDZqLzxhz");
    t.pushStr("T0M/rM1/a7lCVgsHbQmg/qwq6cLOkD/0Ir7C18ppgsDUVo1+6OeC");
    unsafe { return unpacked(t.view()); }
}

// one byte repeated
local s3 -> Vec<u8> {
    t: String;
    t.pushStr("KLUv/aTgkwQAVAAAEHp6AQD7/znAAgIAEHoDnwR6jcc3sg==");
    unsafe { return unpacked(t.view()); }
}

// nothing
local s4 -> Vec<u8> {
    t: String;
    t.pushStr("KLUv/SAAAQAA");
    unsafe { return unpacked(t.view()); }
}

// frames and skippable ones
local s5 -> Vec<u8> {
    t: String;
    t.pushStr("UypNGAUAAAAAAAAAACi1L/1k9AAtBQCUAmJsb2NrIG1hdGNod2luZG93bGl0ZXJhbCBvZmZyYW1ldGhlb2ZvZm9mNCAgAoKYZD3a");
    t.pushStr("zfAIGe50gOcB4uIgkw8bCRJbcDFAfeBPwKUc1BkAqQOUkaByMB6MPvhyYHuEDRgKJcAh4TNoFggDeoCQM6QD4tnAgBED9BlYyjDP");
    t.pushStr("hzRAYANQw5E3zAQyGdRgcFYwHCE1wOcARcV4RxMysueqDJDMeQHTvWETKLUv/SAAAQAAUypNGAAAAAAotS/9IGQhAwDeQF7ISwfX");
    t.pushStr("zXHkaPPQYlCN55VPon/6h6+0TOXcqnsHmTC6ogAbxcGpO30shqB1MjHIhzYJ0IDtpfJxHJBI9ajkJyJ3yhaf7AwGXJ47gRN/iQTu");
    t.pushStr("VlJU3lixsSIU29aZxu0ItxS9UypNGCgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA");
    unsafe { return unpacked(t.view()); }
}

// past a small window
local s6 -> Vec<u8> {
    t: String;
    t.pushStr("KLUv/QRIBAgAQsgUEbAV5AEQyGJLuEhocidJskl5UQ+bdVJa6+YoNuu0vTlKWstmnbZBtpTWorQWpbWifnMUso26bT1ujhI3RyFb");
    t.pushStr("SmvVA620AYMDAiGIm6PYrDNujhJTqEADEZWCQhoDMEKEGLsbETgsjjKTbEFBmzG/rPXPxTZCjrkstliK0CIxjVQM1Q5K6qCB+9Fj");
    t.pushStr("4DsV1JrQB+dIphJxkxMGTzAcuyNwjCKyVq9OjkBLs7h1UM/+lzdRUNfYuYA9MPOpDUc15jTQE8eYkbCTv2srUAkYgi1Sm9Jbg/lD");
    t.pushStr("fuFttOA6HFDIXcZoOiON08wM/tmt1cAkoJ91Tr8Pqp1vIiliExmh7DQGAJhvZiBvZm9mb2ZtYXRjaCB3aW5kYKjwhTUgQqKgMesB");
    t.pushStr("ESg0CS2S0CwHTZBF9sson1lbT2EBABfU+Xwwo3zzOA3ssDE3kf561ZwfOg3V04BKfOUsScobTm/KvtPE0GU/8ihJtEIinGcj1dl9");
    t.pushStr("5CVaX5KgaEONGE/gzsO/gXRDCnfIoh3A7aY0abf6I/SoFo3cL1KPVmB23cx715bBpZTRIew58aN9ecyscDN126i57Odx+qJaBfUC");
    t.pushStr("3UOJQT3+tcCH8eSBqn0GD8wFADhvZm9mIHdpWajgxyBCQoyCSjsRKChISeOdKWnSAYl3zNqbvoVIF9iovaFPDDpJiXT25A/xBjJg");
    t.pushStr("vNUyozkhpdggsR2vwCmMPpkyC8Hjke3xSUt0w2QiOeQ1n2cWPH3EFyPdZ5/iRP81n7XAs4IM98zsQ/PPuILz3P/aS5ObEhoZXxys");
    t.pushStr("llaYLax3JAqNdaRAe7HRNC6ty1AYRk0d39glGN0GH9Nc+kyPDYO0H64mlUDuv8OQ9FpH2IwllAUASGJsb2NrIHRoZVhoABAUZJi7");
    t.pushStr("HhHMgRxWmFnQJm0G0Cikx8kGyHOCTayu9ByMVlHGKxuF7FOn7U5GMVpCDAloOADAFZIwydbbQntW6Lx6tKUSlUpYZ4zTTf26wUKU");
    t.pushStr("KpSCUMiy0ArI/xysYBqF5Q0beBcs8ttUYAbGEFOXlaCyEFO8F+pqrNBbqwroT0vZZbAXEVA8qmRDgNktvXxvHLKwyujUeuyFnl0t");
    t.pushStr("usEkJ6I3JIlgCNwFADhibG9jayBtXmgAIEKDEDorDxHMkkCGJJxmOBZpA8kD3AyWbQ2TNlMTk/Bju1wmOag4xx5VhUZTHhVbm0m3");
    t.pushStr("ObNNP7IBF2wWgZlOc8TaD/Ocq3nuSrYyQ9BHEupowtP2LlYRAC6yI0pSW5iJevrDQU4wShzxt/BMU2P4vFGjfMmYFvQZiIobNSuN");
    t.pushStr("0ayfUmCWqUKV+7N1O+KInBHUbsG1ACfuTgTCqzg52HZb0nQ6SvJsN5lc15zLNUNlNhLEBQAoYmxvY2taqOA3AyBCQhQyvDkRKCyJ");
    t.pushStr("OSJeBWmmA2Io0UBgKYAOQFIs99nVs/bx33rnUlXuHKjJLQyW74TFKBTx1KoDCI6Q7w3q6UxMbyRkEN0VfmRe0wXEzZDuYALNlLJT");
    t.pushStr("i+O9gYyRNoRSalNCXJcEogVe3XaO4YuVFBeEvf8X2jc2HosVD0znVeRZEoC9GUqb9wGNI6NhSsubbzH+gDLjhRBQL4Z5VvqQ+4od");
    t.pushStr("4zxNDrWrkilmHJR35AQACHc8ICBCwpQqO2OD/hMFfzxoQg0MH2hmsE4GhciBl+GgBZIp0AobRt5gVDkAy+DqCakbA3TAUB8wZaAB");
    t.pushStr("h1IGVw+UdcBqAXBzeCDQbkj9CzCsDaIMzghgZ7BlHJJQgJRxIBgZ3g9QIwDFhlYGKyeQZRDuIME5eBhQm+Fig5c5oF1AYw6UBM7t");
    t.pushStr("DTuBjASYJx70DOQZPI4JAkgNA7gCRAAACGEBAOQrIAREAAAIbAEA5CsgBEQAAAhoAQDkKyAERAAACCABAOQrIAREAAAIIAEA5Csg");
    t.pushStr("BEQAAAhlAQDkKyAERAAACCABAOQrIAREAAAIIAEA5CsgBEQAAAhlAQDkKyAERAAACG0BAOQrIAREAAAIdAEA5CsgBEQAAAhyAQDk");
    t.pushStr("KyAERAAACCABAOQrIAREAAAIbgEA5CsgBEQAAAhvAQDkKyAERAAACGIBAOQrIAREAAAIbgEA5CsgBEQAAAggAQDkKyAERAAACGgB");
    t.pushStr("AOQrIAREAAAIaQEA5CsgBEQAAAggAQDkKyAERAAACGYBAOQrIAREAAAIcgEA5CsgBEQAAAhvAQDkKyAERAAACHIBAOQrIAREAAAI");
    t.pushStr("dAEA5CsgBEQAAAhmAQDkKyAERAAACGwBAOQrIAREAAAIbQEA5CsgBEQAAAhhAQDkKyAERAAACHIBAOQrIAREAAAIbAEA5CsgBEQA");
    t.pushStr("AAh0AQDkKyAERAAACG8BAOQrIAREAAAIcgEA5CsgBEQAAAhtAQDkKyAERAAACHIBAOQrIAREAAAIbQEA5CsgBEQAAAhlAQDkKyAE");
    t.pushStr("RAAACG0BAOQrIAREAAAIIAEA5CsgBEQAAAhuAQDkKyAERAAACGgBAOQrIAREAAAIIAEA5CsgBEQAAAhtAQDkKyAERAAACGgBAOQr");
    t.pushStr("IAREAAAIbwEA5CsgBEQAAAhoAQDkKyAERAAACGwBAOQrIAREAAAIbQEA5CsgBEQAAAhtAQDkKyAERAAACGgBAOQrIAREAAAIdAEA");
    t.pushStr("5CsgBEQAAAhvAQDkKyAERAAACCABAOQrIAREAAAIbQEA5CsgBEQAAAh0AQDkKyAERAAACG8BAOQrIAREAAAIIAEA5CsgBEQAAAhk");
    t.pushStr("AQDkKyAERAAACGYBAOQrIAREAAAIZQEA5CsgBEQAAAhpAQDkKyAERAAACGgBAOQrIAREAAAIaAEA5CsgBEQAAAhuAQDkKyAERAAA");
    t.pushStr("CHIBAOQrIAREAAAIZQEA5CsgBEQAAAhhAQDkKyAERAAACGgBAOQrIAREAAAIaQEA5CsgBEQAAAh3AQDkKyAERAAACGkBAOQrIARE");
    t.pushStr("AAAIYQEA5CsgBEQAAAhlAQDkKyAERAAACGwBAOQrIAREAAAIYwEA5CsgBEQAAAhyAQDkKyAERAAACGUBAOQrIAREAAAIYQEA5Csg");
    t.pushStr("BEQAAAhvAQDkKyAERAAACCABAOQrIAREAAAIbAEA5CsgBEQAAAhlAQDkKyAERAAACHQBAOQrIAREAAAIIAEA5CsgBEQAAAh3AQDk");
    t.pushStr("KyAERAAACHQBAOQrIAREAAAIIAEA5CsgBEQAAAggAQDkKyAERAAACCABAOQrIAREAAAIdwEA5CsgBEQAAAhlAQDkKyAERAAACG0B");
    t.pushStr("AOQrIAREAAAIdwEA5CsgBEQAAAggAQDkKyAERAAACHcBAOQrIAREAAAIIAEA5CsgBEQAAAhmAQDkKyAERAAACHIBAOQrIAREAAAI");
    t.pushStr("awEA5CsgBEQAAAhsAQDkKyAERAAACGYBAOQrIAREAAAIaQEA5CsgBEQAAAhyAQDkKyAERAAACGwBAOQrIAREAAAIYQEA5CsgBEQA");
    t.pushStr("AAggAQDkKyAERAAACGEBAOQrIAREAAAIIAEA5CsgBEQAAAhoAQDkKyAERAAACCABAOQrIAREAAAIbwEA5CsgBEQAAAhuAQDkKyAE");
    t.pushStr("RAAACGEBAOQrIAREAAAIaAEA5CsgBEQAAAhlAQDkKyAERAAACGEBAOQrIAREAAAIZQEA5CsgBEQAAAh0AQDkKyAERAAACGwBAOQr");
    t.pushStr("IAREAAAIIAEA5CsgBEQAAAhhAQDkKyAERAAACGUBAOQrIAREAAAIZgEA5CsgBEQAAAhtAQDkKyAERAAACGgBAOQrIAREAAAIZQEA");
    t.pushStr("5CsgBEQAAAhoAQDkKyAERAAACCABAOQrIAREAAAIbwEA5CsgBEQAAAhhAQDkKyAERAAACGMBAOQrIAREAAAIYQEA5CsgBEQAAAgg");
    t.pushStr("AQDkKyAERAAACG8BAOQrIAREAAAIIAEA5CsgBEQAAAhkAQDkKyAERAAACGkBAOQrIAREAAAIbgEA5CsgBEQAAAhsAQDkKyAERAAA");
    t.pushStr("CGkBAOQrIAREAAAIdAEA5CsgBEQAAAhlAQDkKyAERAAACCABAOQrIAREAAAIIAEA5CsgBEQAAAhvAQDkKyAERAAACGQBAOQrIARE");
    t.pushStr("AAAIcgEA5CsgBEQAAAhhAQDkKyAERAAACG0BAOQrIAREAAAIIAEA5CsgBEQAAAhjAQDkKyAERAAACGQBAOQrIAREAAAIYgEA5Csg");
    t.pushStr("BEQAAAhhAQDkKyAERAAACHQBAOQrIAREAAAIbAEA5CsgBEQAAAggAQDkKyAERAAACGUBAOQrIAREAAAIcgEA5CsgBEQAAAhmAQDk");
    t.pushStr("KyAERAAACGUBAOQrIAREAAAIIAEA5CsgBEQAAAhlAQDkKyAERAAACCABAOQrIAREAAAIcgEA5CsgBEQAAAggAQDkKyAERAAACG8B");
    t.pushStr("AOQrIAREAAAIbQEA5CsgBEQAAAhlAQDkKyAERAAACG4BAOQrIAREAAAIaAEA5CsgBEQAAAggAQDkKyAERAAACCABAOQrIAREAAAI");
    t.pushStr("aAEA5CsgBEQAAAhvAQDkKyAERAAACG8BAOQrIAREAAAIbwEA5CsgBEQAAAhmAQDkKyAERAAACGUBAOQrIAREAAAIIAEA5CsgBEQA");
    t.pushStr("AAhvAQDkKyAERAAACGEBAOQrIAREAAAIdAEA5CsgBEQAAAhsAQDkKyAERAAACCABAOQrIAREAAAIYwEA5CsgBEQAAAhpAQDkKyAE");
    t.pushStr("RAAACGYBAOQrIAREAAAIZgEA5CsgBEQAAAggAQDkKyAERAAACG8BAOQrIAREAAAIdwEA5CsgBEQAAAh0AQDkKyAERAAACGQBAOQr");
    t.pushStr("IAREAAAIYQEA5CsgBEQAAAhyAQDkKyAERAAACHQBAOQrIAREAAAIdAEA5CsgBEQAAAh3AQDkKyAERAAACGEBAOQrIAREAAAIdAEA");
    t.pushStr("5CsgBEQAAAhjAQDkKyAERAAACGYBAOQrIAREAAAIYgEA5CsgBEQAAAggAQDkKyAERAAACGEBAOQrIAREAAAIIAEA5CsgBEQAAAhr");
    t.pushStr("AQDkKyAERAAACHcBAOQrIAREAAAIIAEA5CsgBEQAAAggAQDkKyAERAAACHIBAOQrIAREAAAIYwEA5CsgBEQAAAhhAQDkKyAERAAA");
    t.pushStr("CCABAOQrIAREAAAIdAEA5CsgBEQAAAhjAQDkKyAERAAACGUBAOQrIAREAAAIIAEA5CsgBEQAAAhlAQDkKyAERAAACGgBAOQrIARE");
    t.pushStr("AAAIZAEA5CsgBEQAAAhtAQDkKyAERAAACCABAOQrIAREAAAIbAEA5CsgBEQAAAh0AQDkKyAERAAACGEBAOQrIAREAAAIdAEA5Csg");
    t.pushStr("BEQAAAhhAQDkKyAERAAACGgBAOQrIAREAAAIdAEA5CsgBEQAAAggAQDkKyAERAAACGUBAOQrIAREAAAIdAEA5CsgBEQAAAhrAQDk");
    t.pushStr("KyAERAAACG8BAOQrIAREAAAIYQEA5CsgBEQAAAhhAQDkKyAERAAACG8BAOQrIAREAAAIaAEA5CsgBEQAAAhmAQDkKyAERAAACHQB");
    t.pushStr("AOQrIAREAAAIbQEA5CsgBEQAAAhjAQDkKyAERAAACCABAOQrIAREAAAIZQEA5CsgBEQAAAhyAQDkKyAERAAACGgBAOQrIAREAAAI");
    t.pushStr("YQEA5CsgBEQAAAhlAQDkKyAERAAACGMBAOQrIAREAAAIYQEA5CsgBEQAAAggAQDkKyAERAAACHcBAOQrIAREAAAIdAEA5CsgBEQA");
    t.pushStr("AAhvAQDkKyAERAAACHIBAOQrIAREAAAIbwEA5CsgBEQAAAhlAQDkKyAERAAACHIBAOQrIAREAAAIbQEA5CsgBEQAAAh0AQDkKyAE");
    t.pushStr("RAAACGkBAOQrIAREAAAIZQEA5CsgBEQAAAhmAQDkKyAERAAACG4BAOQrIAREAAAIcgEA5CsgBEQAAAggAQDkKyAERAAACHcBAOQr");
    t.pushStr("IAREAAAIZAEA5CsgBEQAAAhhAQDkKyAERAAACCABAOQrIAREAAAIcgEA5CsgBEQAAAhsAQDkKyAERAAACG8BAOQrIAREAAAIbQEA");
    t.pushStr("5CsgBEQAAAh0AQDkKyAERAAACGwBAOQrIAREAAAIbQEA5CsgBEQAAAhlAQDkKyAERAAACHIBAOQrIAREAAAIIAEA5CsgBEQAAAhv");
    t.pushStr("AQDkKyAERAAACGUBAOQrIAREAAAIYgEA5CsgBEQAAAhlAQDkKyAERAAACGwBAOQrIAREAAAIIAEA5CsgBEQAAAhhAQDkKyAERAAA");
    t.pushStr("CGQBAOQrIAREAAAIZgEA5CsgBEQAAAggAQDkKyAERAAACGkBAOQrIAREAAAIcgEA5CsgBEQAAAggAQDkKyAERAAACGUBAOQrIARE");
    t.pushStr("AAAIIAEA5CsgBEQAAAh3AQDkKyAERAAACGMBAOQrIAREAAAIaQEA5CsgBEQAAAhhAQDkKyAERAAACGEBAOQrIAREAAAIIAEA5Csg");
    t.pushStr("BEQAAAh0AQDkKyAERAAACGYBAOQrIAREAAAIIAEA5CsgBEQAAAggAQDkKyAERAAACGYBAOQrIAREAAAIbAEA5CsgBEQAAAhsAQDk");
    t.pushStr("KyAERAAACHIBAOQrIAREAAAIYgEA5CsgBEQAAAhjAQDkKyAERAAACGwBAOQrIAREAAAIcgEA5CsgBEQAAAhvAQDkKyAERAAACG4B");
    t.pushStr("AOQrIAREAAAIZAEA5CsgBEQAAAhyAQDkKyAERAAACCABAOQrIAREAAAIaAEA5CsgBEQAAAhmAQDkKyAERAAACGMBAOQrIAREAAAI");
    t.pushStr("aQEA5CsgBEQAAAhjAQDkKyAERAAACCABAOQrIAREAAAIdwEA5CsgBEQAAAhmAQDkKyAERAAACG4BAOQrIAREAAAIbwEA5CsgBEQA");
    t.pushStr("AAhhAQDkKyAERAAACCABAOQrIAREAAAIbQEA5CsgBEQAAAhsAQDkKyAERAAACHIBAOQrIAREAAAIdwEA5CsgBEQAAAhmAQDkKyAE");
    t.pushStr("RAAACGQBAOQrIAREAAAIYQEA5CsgBEQAAAh0AQDkKyAERAAACCABAOQrIAREAAAIbgEA5CsgBEQAAAhoAQDkKyAERAAACGEBAOQr");
    t.pushStr("IAREAAAIIAEA5CsgBEQAAAhsAQDkKyAERAAACHIBAOQrIAREAAAIIAEA5CsgBEQAAAh3AQDkKyAERAAACGUBAOQrIAREAAAIbAEA");
    t.pushStr("5CsgBEQAAAh3AQDkKyAERAAACGEBAOQrIAREAAAIZQEA5CsgBEQAAAhmAQDkKyAERAAACHIBAOQrIAREAAAIcgEA5CsgBEQAAAgg");
    t.pushStr("AQDkKyAERAAACG8BAOQrIAREAAAIdwEA5CsgBEQAAAhsAQDkKyAERAAACHQBAOQrIAREAAAIbwEA5CsgBEQAAAhtAQDkKyAERAAA");
    t.pushStr("CGIBAOQrIAREAAAIbgEA5CsgBEQAAAhsAQDkKyAERAAACGkBAOQrIAREAAAIYwEA5CsgBEQAAAhtAQDkKyAERAAACGwBAOQrIARE");
    t.pushStr("AAAIZQEA5CsgBEQAAAhlAQDkKyAERAAACGUBAOQrIAREAAAIbwEA5CsgBEQAAAhpAQDkKyAERAAACHcBAOQrIAREAAAIYwEA5Csg");
    t.pushStr("BEQAAAh3AQDkKyAERAAACCABAOQrIAREAAAIaAEA5CsgBEQAAAggAQDkKyAERAAACG8BAOQrIAREAAAIYQEA5CsgBEQAAAhvAQDk");
    t.pushStr("KyAERAAACGkBAOQrIAREAAAIdAEA5CsgBEQAAAhsAQDkKyAERAAACCABAOQrIAREAAAIdwEA5CsgBEQAAAggAQDkKyAERAAACG4B");
    t.pushStr("AOQrIAREAAAIIAEA5CsgBEQAAAhjAQDkKyAERAAACCABAOQrIAREAAAIIAEA5CsgBEQAAAhvAQDkKyAERAAACGEBAOQrIAREAAAI");
    t.pushStr("IAEA5CsgBEQAAAhhAQDkKyAERAAACHQBAOQrIAREAAAIYwEA5CsgBEQAAAhlAQDkKyAERAAACHIBAOQrIAREAAAIZAEA5CsgBEQA");
    t.pushStr("AAh0AQDkKyAERAAACG8BAOQrIAREAAAIbgEA5CsgBEQAAAhsAQDkKyAERAAACCABAOQrIAREAAAIdwEA5CsgBEQAAAhoAQDkKyAE");
    t.pushStr("RAAACGEBAOQrIAREAAAIdwEA5CsgBEQAAAhsAQDkKyAERAAACGwBAOQrIAREAAAIIAEA5CsgBEQAAAhoAQDkKyAERAAACGEBAOQr");
    t.pushStr("IAREAAAIYQEA5CsgBEQAAAggAQDkKyAERAAACGEBAOQrIAREAAAIdwEA5CsgBEQAAAh3AQDkKyAERAAACGIBAOQrIAREAAAIbQEA");
    t.pushStr("5CsgBEQAAAggAQDkKyAERAAACHcBAOQrIAREAAAIbAEA5CsgBEQAAAggAQDkKyAERAAACGkBAOQrIAREAAAIZgEA5CsgBEQAAAhl");
    t.pushStr("AQDkKyAERAAACHcBAOQrIAREAAAIZQEA5CsgBEQAAAhyAQDkKyAERAAACGIBAOQrIAREAAAIaAEA5CsgBEQAAAggAQDkKyAERAAA");
    t.pushStr("CG8BAOQrIAREAAAIawEA5CsgBEQAAAhvAQDkKyAERAAACGEBAOQrIAREAAAIdAEA5CsgBEQAAAhyAQDkKyAERAAACCABAOQrIARE");
    t.pushStr("AAAIdAEA5CsgBEQAAAhhAQDkKyAERAAACGgBAOQrIAREAAAIdAEA5CsgBEQAAAhsAQDkKyAERAAACCABAOQrIAREAAAIbAEA5Csg");
    t.pushStr("BEQAAAhuAQDkKyAERAAACHQBAOQrIAREAAAIaQEA5CsgBEQAAAhjAQDkKyAERAAACGwBAOQrIAREAAAIIAEA5CsgBEQAAAhtAQDk");
    t.pushStr("KyAERAAACGIBAOQrIAREAAAIIAEA5CsgBEQAAAhkAQDkKyAERAAACG8BAOQrIAREAAAIIAEA5CsgBEQAAAhyAQDkKyAERAAACGYB");
    t.pushStr("AOQrIAREAAAIIAEA5CsgBEQAAAhjAQDkKyAERAAACHIBAOQrIAREAAAIdAEA5CsgBEQAAAh3AQDkKyAERAAACGwBAOQrIAREAAAI");
    t.pushStr("IAEA5CsgBEQAAAhhAQDkKyAERAAACG8BAOQrIAREAAAIIAEA5CsgBEQAAAggAQDkKyAERAAACG4BAOQrIAREAAAIIAEA5CsgBEQA");
    t.pushStr("AAhyAQDkKyAERAAACGMBAOQrIAREAAAIbAEA5CsgBEQAAAh0AQDkKyAERAAACGMBAOQrIAREAAAIIAEA5CsgBEQAAAhiAQDkKyAE");
    t.pushStr("RAAACHIBAOQrIAREAAAIIAEA5CsgBEQAAAhhAQDkKyAERAAACCABAOQrIAREAAAIbAEA5CsgBEQAAAggAQDkKyAERAAACGUBAOQr");
    t.pushStr("IAREAAAIIAEA5CsgBEQAAAhtAQDkKyAERAAACG8BAOQrIAREAAAIbQEA5CsgBEQAAAh3AQDkKyAERAAACGwBAOQrIAREAAAIbQEA");
    t.pushStr("5CsgBEQAAAhpAQDkKyAERAAACGsBAOQrIAREAAAIdwEA5CsgBEQAAAggAQDkKyAERAAACHQBAOQrIAREAAAIIAEA5CsgBEQAAAgg");
    t.pushStr("AQDkKyAERAAACGMBAOQrIAREAAAIIAEA5CsgBEQAAAggAQDkKyAERAAACGQBAOQrIAREAAAIIAEA5CsgBEQAAAhkAQDkKyAERAAA");
    t.pushStr("CHcBAOQrIAREAAAIdAEA5CsgBEQAAAhhAQDkKyAERAAACGYBAOQrIAREAAAIdAEA5CsgBEQAAAhoAQDkKyAERAAACHQBAOQrIARE");
    t.pushStr("AAAIbQEA5CsgBEQAAAhvAQDkKyAERAAACGUBAOQrIAREAAAIYQEA5CsgBEQAAAh0AQDkKyAERAAACGUBAOQrIAREAAAIYwEA5Csg");
    t.pushStr("BEQAAAhtAQDkKyAERAAACHcBAOQrIAREAAAIZQEA5CsgBEQAAAhpAQDkKyAERAAACGUBAOQrIAREAAAIZgEA5CsgBEQAAAhyAQDk");
    t.pushStr("KyAERAAACHcBAOQrIAREAAAIbAEA5CsgBEQAAAh3AQDkKyAERAAACGYBAOQrIAREAAAIdwEA5CsgBEQAAAh3AQDkKyAERAAACHQB");
    t.pushStr("AOQrIAREAAAIIAEA5CsgBEQAAAggAQDkKyAERAAACCABAOQrIAREAAAIIAEA5CsgBEQAAAhkAQDkKyAERAAACCABAOQrIAREAAAI");
    t.pushStr("dwEA5CsgBEQAAAh0AQDkKyAERAAACGIBAOQrIAREAAAIbAEA5CsgBEQAAAhiAQDkKyAERAAACCABAOQrIAREAAAIaQEA5CsgBEQA");
    t.pushStr("AAggAQDkKyAERAAACGMBAOQrIAREAAAIcgEA5CsgBEQAAAggAQDkKyAERAAACCABAOQrIAREAAAIbAEA5CsgBEQAAAggAQDkKyAE");
    t.pushStr("RAAACGMBAOQrIAREAAAIZQEA5CsgBEQAAAhtAQDkKyAERAAACHIBAOQrIAREAAAIIAEA5CsgBEQAAAggAQDkKyAERAAACGUBAOQr");
    t.pushStr("IAREAAAIIAEA5CsgBEQAAAggAQDkKyAERAAACGEBAOQrIAREAAAIbQEA5CsgBEQAAAhvAQDkKyAERAAACGwBAOQrIAREAAAIdwEA");
    t.pushStr("5CsgBEQAAAhsAQDkKyAERAAACGYBAOQrIAREAAAIIAEA5CsgBEQAAAhoAQDkKyAERAAACGgBAOQrIAREAAAIZAEA5CsgBEQAAAhv");
    t.pushStr("AQDkKyAERAAACHIBAOQrIAREAAAIZAEA5CsgBEQAAAhuAQDkKyAERAAACGgBAOQrIAREAAAIbQEA5CsgBEQAAAhrAQDkKyAERAAA");
    t.pushStr("CG8BAOQrIAREAAAIZQEA5CsgBEQAAAggAQDkKyAERAAACGwBAOQrIAREAAAIawEA5CsgBEQAAAhiAQDkKyAERAAACGwBAOQrIARE");
    t.pushStr("AAAIawEA5CsgBEQAAAggAQDkKyAERAAACGwBAOQrIAREAAAIIAEA5CsgBEQAAAhpAQDkKyAERAAACGkBAOQrIAREAAAIYwEA5Csg");
    t.pushStr("BEQAAAh0AQDkKyAERAAACG4BAOQrIAREAAAIIAEA5CsgBEQAAAhpAQDkKyAERAAACGEBAOQrIAREAAAIaQEA5CsgBEQAAAhhAQDk");
    t.pushStr("KyAERAAACGkBAOQrIAREAAAIIAEA5CsgBEQAAAhmAQDkKyAERAAACCABAOQrIAREAAAIbQEA5CsgBEQAAAggAQDkKyAERAAACG0B");
    t.pushStr("AOQrIAREAAAIYgEA5CsgBEQAAAh0AQDkKyAERAAACGsBAOQrIAREAAAIIAEA5CsgBEQAAAhtAQDkKyAERAAACGwBAOQrIAREAAAI");
    t.pushStr("bQEA5CsgBEQAAAhhAQDkKyAERAAACCABAOQrIAREAAAIdAEA5CsgBEQAAAhjAQDkKyAERAAACGkBAOQrIAREAAAIaQEA5CsgBEQA");
    t.pushStr("AAhoAQDkKyAERAAACGEBAOQrIAREAAAIcgEA5CsgBEQAAAhhAQDkKyAERAAACGIBAOQrIAREAAAIZgEA5CsgBEQAAAggAQDkKyAE");
    t.pushStr("RAAACG0BAOQrIAREAAAIbAEA5CsgBEQAAAhsAQDkKyAERAAACGQBAOQrIAREAAAIbwEA5CsgBEQAAAhyAQDkKyAERAAACGUBAOQr");
    t.pushStr("IAREAAAIbAEA5CsgBEQAAAhuAQDkKyAERAAACGwBAOQrIAREAAAIZAEA5CsgBEQAAAggAQDkKyAERAAACGYBAOQrIAREAAAIbAEA");
    t.pushStr("5CsgBEQAAAhiAQDkKyAERAAACCABAOQrIAREAAAIdwEA5CsgBEQAAAhtAQDkKyAERAAACGkBAOQrIAREAAAIdAEA5CsgBEQAAAhm");
    t.pushStr("AQDkKyAERAAACGwBAOQrIAREAAAIYgEA5CsgBEQAAAhmAQDkKyAERAAACGgBAOQrIAREAAAIYwEA5CsgBEQAAAhoAQDkKyAERAAA");
    t.pushStr("CGUBAOQrIAREAAAIcgEA5CsgBEQAAAhrAQDkKyAERAAACHcBAOQrIAREAAAIbQEA5CsgBEQAAAhvAQDkKyAERAAACGUBAOQrIARE");
    t.pushStr("AAAIcgEA5CsgBEQAAAhlAQDkKyAERAAACG8BAOQrIAREAAAIIAEA5CsgBEQAAAhhAQDkKyAERAAACGYBAOQrIAREAAAIbwEA5Csg");
    t.pushStr("BEQAAAhjAQDkKyAERAAACCABAOQrIAREAAAIYQEA5CsgBEQAAAhhAQDkKyAERAAACGwBAOQrIAREAAAIbwEA5CsgBEQAAAhhAQDk");
    t.pushStr("KyAERAAACHIBAOQrIAREAAAIYwEA5CsgBEQAAAhlAQDkKyAERAAACGUBAOQrIAREAAAIbQEA5CsgBEQAAAhvAQDkKyAEAQAAiRUi");
    t.pushStr("wQ==");
    unsafe { return unpacked(t.view()); }
}

// What the decoder gives of `src`, offered `step` bytes at a time with `room` to write, into out;
// "" or why it stopped. What follows the last frame counts as damage, as it does for the other.
local streamed z:&ZstdDecoder src:[u8] step:long room:long inout out:Vec<u8> -> str {
    z.reset();
    out.clear();
    piece: Vec<u8> = zeroedRoom(room);
    at: long = 0;
    end: long = 0;
    loop {
        if (end <= at) { end = (at + step).min(src.len); }
        s: CodecStep = z.step(src[at..end], &piece.asSlice(), end == src.len);
        at += s.read;
        out.extendSlice(piece.asSlice()[..s.wrote]);
        match s.status {
            NeedOutput { }
            NeedInput {
                if (end == src.len) { return "asked for more at the end"; }
                end = (end + step).min(src.len);
            }
            Done { break; }
            Failed { return z.why(); }
        }
    }
    if (z.unused() > 0 || at < src.len) { return "data left over"; }
    return "";
}
// Which error, 0 for none
local kind e:ZstdError -> long {
    match e { Damaged { return 1; } Truncated { return 2; } TooLarge { return 3; } MemoryLimit { return 4; } Checksum { return 5; } Unsupported(w) { return 6; } Trailing { return 7; } _ { return 8; } }
}
local failureOf z:&ZstdDecoder -> long { match z.failure() { Some(e) { return kind(e); } None { return 0; } } }
local zeroedRoom n:long -> Vec<u8> {
    v: Vec<u8>;
    v.growTo(n, 0);
    return v;
}
local same a:&Vec<u8> b:&Vec<u8> -> bool {
    if (a.len() != b.len()) { return false; }
    for i in 0..a.len() { if (a.get(i) != b.get(i)) { return false; } }
    return true;
}

// 0 if the two agree on `src` for this way of feeding
local agree t:&Test z:&ZstdDecoder src:[u8] step:long room:long -> long {
    out: Vec<u8>;
    why: str = streamed(z, src, step, room, &out);
    failed: long = failureOf(z);
    match zstdDecompress(src, 1 << 24) {
        Ok(v) {
            if (why.len > 0) { t.fail(String.format("fed {} read {}: only the pieces failed: {}", step, room, why)); return 1; }
            if (!same(&v, &out)) { t.fail(String.format("fed {} read {}: the bytes differ", step, room)); return 1; }
        }
        Err(e) {
            if (why.len == 0) { t.fail(String.format("fed {} read {}: only the whole failed: {}", step, room, e)); return 1; }
            k: long = kind(e);
            // the pieces limit the window, the whole what comes out: each may meet its own first
            if (failed != 0 && failed != k && k != 3 && failed != 4) { t.fail(String.format("fed {} read {}: {} against {}", step, room, why, e)); return 1; }
            if (failed == 0 && k != 7) { t.fail(String.format("fed {} read {}: {} against {}", step, room, why, e)); return 1; }
        }
    }
    return 0;
}

local disagreements t:&Test src:Vec<u8> -> long {
    z: ZstdDecoder = ZstdDecoder.new(1 << 24);
    bad: long = 0;
    whole: long = src.len().max(1);
    bad += agree(t, &z, src.asSlice(), whole, 65536);
    bad += agree(t, &z, src.asSlice(), 1, 4096);
    bad += agree(t, &z, src.asSlice(), 7, 1);
    bad += agree(t, &z, src.asSlice(), 1021, 333);
    // cut short and damaged, at places spread over it
    jump: long = src.len() / 60 + 1;
    for (i: long = 0; i < src.len() && bad == 0; i += jump) {
        d: Vec<u8> = src.clone();
        d.set(i, d.get(i) ^ (1 << (i % 8)) as u8);
        bad += agree(t, &z, d.asSlice(), whole, 65536);
        d.set(i, 0xFF);
        bad += agree(t, &z, d.asSlice(), 13, 4096);
        d.truncate(i);
        bad += agree(t, &z, d.asSlice(), 5, 4096);
    }
    return bad;
}

@test theStreamAgreesWithTheWholeOnWords t:&Test -> void {
    bad: long = disagreements(t, s0());
    check!(t, bad == 0);
}

@test theStreamAgreesWithTheWholeOnWordsWithAChecksumInBlocks t:&Test -> void {
    bad: long = disagreements(t, s1());
    check!(t, bad == 0);
}

@test theStreamAgreesWithTheWholeOnStoredNoise t:&Test -> void {
    bad: long = disagreements(t, s2());
    check!(t, bad == 0);
}

@test theStreamAgreesWithTheWholeOnOneByteRepeated t:&Test -> void {
    bad: long = disagreements(t, s3());
    check!(t, bad == 0);
}

@test theStreamAgreesWithTheWholeOnNothing t:&Test -> void {
    bad: long = disagreements(t, s4());
    check!(t, bad == 0);
}

@test theStreamAgreesWithTheWholeOnFramesAndSkippableFrames t:&Test -> void {
    bad: long = disagreements(t, s5());
    check!(t, bad == 0);
}

@test theStreamAgreesWithTheWholeOnDataPastASmallWindow t:&Test -> void {
    bad: long = disagreements(t, s6());
    check!(t, bad == 0);
}

@test aWindowLargerThanAskedForIsRefused t:&Test -> void {
    small: ZstdDecoder = ZstdDecoder.new(1024);
    out: Vec<u8>;
    why: str = streamed(&small, s1().asSlice(), 100, 100, &out);
    check!(t, why == "zstd: the window is larger than allowed");
    k: long = failureOf(&small);
    check!(t, k == 4);
}

// whole and fed a byte at a time: 0 bytes out means both refuse
local bothGive t:&Test src:[u8] want:long -> void {
    z: ZstdDecoder = ZstdDecoder.new(1 << 24);
    out: Vec<u8>;
    for step in 0..2 {
        why: str = streamed(&z, src, 1 + step * src.len, 4096, &out);
        if (want == 0) { check!(t, why.len > 0); } else { check!(t, why.len == 0); require!(t, out.len() == want); }
    }
    match zstdDecompress(src, 1 << 24) {
        Ok(v) { require!(t, v.len() == want); }
        Err(e) { require!(t, want == 0); }
    }
}

// A block makes no more than the window, or 128 KB when that is less (RFC 8878, 3.1.1.2.4)
@test aBlockMakesNoMoreThanASmallWindow t:&Test -> void {
    // window 1 KB; literals of one byte repeated, no sequences: 1024, then 1025
    fits: [u8; 14] = [0x28, 0xB5, 0x2F, 0xFD, 0, 0, 0x2D, 0, 0, 0x0D, 0x40, 0, 'a', 0];
    bothGive(t, fits[..], 1024);
    fits[9] = 0x1D;
    bothGive(t, fits[..], 0);
    // 600 literals and a match of 515 after them
    match_: [u8; 21] = [0x28, 0xB5, 0x2F, 0xFD, 0, 0, 0x65, 0, 0, 0x8D, 0x25, 0, 'a', 1, 0x54, 28, 2, 45, 0x58, 0, 0x10];
    bothGive(t, match_[..], 0);
    match_[5] = 8;                                              // 2 KB
    bothGive(t, match_[..], 1115);
    // a byte, then a match of 515 with 600 literals left over after it
    tail: [u8; 24] = [0x28, 0xB5, 0x2F, 0xFD, 0, 0, 0x08, 0, 0, 'z', 0x5D, 0, 0, 0x8D, 0x25, 0, 'a', 1, 0x54, 0, 2, 45, 0, 0x08];
    bothGive(t, tail[..], 0);
    tail[5] = 8;
    bothGive(t, tail[..], 1116);
}

// Input that stops inside the first bytes of a next frame is cut off; other bytes are left over
@test aNextFrameCutInItsFirstBytesIsRefused t:&Test -> void {
    good: [u8; 14] = [0x28, 0xB5, 0x2F, 0xFD, 0, 0, 0x29, 0, 0, 'h', 'e', 'l', 'l', 'o'];
    starts: [u8; 8] = [0x28, 0xB5, 0x2F, 0xFD, 0x53, 0x2A, 0x4D, 0x18];
    z: ZstdDecoder = ZstdDecoder.new(1 << 24);
    out: Vec<u8>;
    for which in 0..2 {
        for n in 1..5 {
            src: Vec<u8>;
            src.extendSlice(good[..]);
            src.extendSlice(starts[which * 4..which * 4 + n]);
            for step in 0..2 {
                _ = streamed(&z, src.asSlice(), 1 + step * src.len(), 4096, &out);
                cut: long = failureOf(&z);
                check!(t, cut == 2);
            }
        }
    }
    other: [u8; 16] = [0x28, 0xB5, 0x2F, 0xFD, 0, 0, 0x29, 0, 0, 'h', 'e', 'l', 'l', 'o', 'n', 'o'];
    _ = streamed(&z, other[..], 1, 4096, &out);
    failed: long = failureOf(&z);
    require!(t, failed == 0);
    // the two bytes after the frame are left: counted as read and unused, or not read at all
    z.reset();
    big: Vec<u8> = zeroedRoom(100);
    whole: CodecStep = z.step(other[..], &big.asSlice(), true);
    require!(t, whole.read - z.unused() == 14);
}

// A frame of one stored block: "hello"
local hello -> Vec<u8> { v: Vec<u8>; b: [u8; 14] = [0x28, 0xB5, 0x2F, 0xFD, 0, 0, 0x29, 0, 0, 'h', 'e', 'l', 'l', 'o']; v.extendSlice(b[..]); return v; }
local whyWhole src:[u8] max:long -> long { match zstdDecompress(src, max) { Ok(v) { return 0; } Err(e) { return kind(e); } } }

@test theErrorsOfWholeBuffers t:&Test -> void {
    good: Vec<u8> = hello();
    fine: long = whyWhole(good.asSlice(), 5);
    check!(t, fine == 0);
    large: long = whyWhole(good.asSlice(), 4);
    check!(t, large == 3);
    cut: long = whyWhole(good.asSlice()[..13], 100);
    check!(t, cut == 2);
    empty: long = whyWhole("" as [u8], 100);
    check!(t, empty == 2);
    other: long = whyWhole("PK\x03\x04 and more" as [u8], 100);
    check!(t, other == 1);
    v: Vec<u8>;
    v.extendSlice(good.asSlice());
    v.extendSlice("not a frame" as [u8]);
    trailing: long = whyWhole(v.asSlice(), 100);
    check!(t, trailing == 7);
    v.truncate(14);
    v.push('x');
    short_: long = whyWhole(v.asSlice(), 100);
    check!(t, short_ == 7);
    message: String;
    match zstdDecompress(good.asSlice(), 1) { Ok(x) { } Err(e) { message = String.format("{}", e); } }
    unsafe { right: bool = message.view() == "the data is larger than the limit given"; check!(t, right); }
}

// `upTo`: exactly that many bytes come out, then it says why, however the data arrives
@test nothingPastUpToComesOut t:&Test -> void {
    src: Vec<u8> = s1();
    all: Vec<u8>;
    match zstdDecompress(src.asSlice(), 1 << 24) { Ok(v) { all = v; } Err(e) { panic("fixture"); } }
    caps: [long; 4] = [0, 1, 1000, 0];
    caps[3] = all.len() - 1;
    for cap in caps {
        z: ZstdDecoder = ZstdDecoder.upTo(cap, 1 << 24);
        out: Vec<u8>;
        steps: [long; 3] = [1, 333, 100000];
        for step in steps {
            why: str = streamed(&z, src.asSlice(), step, 77, &out);
            check!(t, why == "zstd: longer than allowed");
            require!(t, out.len() == cap);
            for i in 0..cap { require!(t, out.get(i) == all.get(i)); }
        }
    }
    z: ZstdDecoder = ZstdDecoder.upTo(all.len(), 1 << 24);
    out: Vec<u8>;
    why: str = streamed(&z, src.asSlice(), 100, 100, &out);
    check!(t, why.len == 0);
}

// What may come out bounds the history: a wide window is nothing to fear for a small size
@test upToTakesAWideWindowForASmallSize t:&Test -> void {
    // window 128 MB, "hello"
    wide: [u8; 14] = [0x28, 0xB5, 0x2F, 0xFD, 0, 0x88, 0x29, 0, 0, 'h', 'e', 'l', 'l', 'o'];
    out: Vec<u8>;
    none: ZstdDecoder = ZstdDecoder.new(1 << 20);
    why: str = streamed(&none, wide[..], 100, 100, &out);
    k: long = failureOf(&none);
    check!(t, k == 4);
    small: ZstdDecoder = ZstdDecoder.upTo(5, 1 << 20);
    why = streamed(&small, wide[..], 100, 100, &out);
    check!(t, why.len == 0);
    fine: long = whyWhole(wide[..], 100);
    check!(t, fine == 0);
}

@test aCodecForRunAll t:&Test -> void {
    good: Vec<u8> = hello();
    match runAll(ZstdDecoder.new(1 << 20), good.asSlice()) {
        Ok(v) { require!(t, v.len() == 5); }
        Err(e) { t.fail(String.of("runAll failed")); }
    }
}

// Headers no compressor writes: a window of any size is let through where few bytes may come out, so
// nothing may be worked out from it. `size` is of the contents and the window both; -1 leaves it out, and
// the window is the largest a header can name.
local wide size:u64 stated:bool -> Vec<u8> {
    v: Vec<u8>;
    magic: [u8; 4] = [0x28, 0xB5, 0x2F, 0xFD];
    v.extendSlice(magic[..]);
    if (stated) { v.push(0xE0); for k in 0..8 { v.push((size >> ((k * 8) as u8)) as u8); } }
    else { v.push(0); v.push(0xFF); }
    for r in 0..5 {
        last: u8 = 0;
        if (r == 4) { last = 1; }
        v.push(20 << 3 | last);
        v.push(0);
        v.push(0);
        for k in 0..20 { v.push((65 + k) as u8); }
    }
    return v;
}
@test aWindowOfAnySizeIsHarmless t:&Test -> void {
    sizes: [u64; 6] = [100, 1 << 40, 1 << 61, 1 << 62, 0x7FFFFFFFFFFFFFFF, 0];
    for i in 0..6 {
        src: Vec<u8> = wide(sizes[i], i < 5);
        for piece in 1..src.len() + 1 {
            z: ZstdDecoder = ZstdDecoder.upTo(100, 1 << 20);
            for again in 0..2 {
                out: Vec<u8>;
                _ = streamed(&z, src.asSlice(), piece, 33, &out);
                n: long = out.len();
                check!(t, n == 100);
                // only the first and the last keep what the header says
                failed: long = failureOf(&z);
                check!(t, (failed == 0) == (i == 0 || i == 5));
                z.reset();
            }
        }
        // without a limit on the output the window itself has to fit, whatever `memory` says
        if (i > 1 && i < 5) {
            all: ZstdDecoder = ZstdDecoder.new(LONG_MAX);
            out: Vec<u8>;
            _ = streamed(&all, src.asSlice(), 7, 33, &out);
            refused: bool = false;
            match all.failure() { Some(e) { match e { MemoryLimit { refused = true; } _ { } } } None { } }
            check!(t, refused);
        }
    }
}
