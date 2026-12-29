# Third-party notices

Bloodnote is under the [MIT License](LICENSE). The app you download also contains the work below, under its own terms. Except for one font, all of it comes in through Blood 0.0.25: its standard library, its `ui`, `ui.desktop`, `bsqlite`, `regex` and `syntax` packages, and the small packages those use. Apple's frameworks are part of macOS and aren't included.

If Bloodnote starts to use another package, it belongs here too. `package.lock` lists them, and [Blood's own notices](https://github.com/anomalyco/blood/blob/v0.0.25/THIRD-PARTY-NOTICES.md) say what each contains.

| Work | Where it is used | License |
|---|---|---|
| [Blood](https://github.com/anomalyco/blood) | Standard library, runtime, window (`ui`), save dialog (`ui.desktop`), the notes file (`bsqlite`, written in Blood, not SQLite's own code), find and replace (`regex`) and coloured code (`syntax`) | MIT |
| [Unicode data](https://www.unicode.org/) | Text handling, also in `regex` | Unicode License V3 |
| [Żmij](https://github.com/vitaut/zmij) | Writing numbers as text | MIT |
| [Dragonbox](https://github.com/jk-jeon/dragonbox) | Writing numbers as text | Apache 2.0 with LLVM exceptions |
| [FDLIBM](https://www.netlib.org/fdlibm/) | Logarithms and other maths | FDLIBM notice |
| [musl](https://musl.libc.org/) | Logarithms and other maths | MIT |
| [JetBrains Mono](https://github.com/JetBrains/JetBrainsMono) 2.304 | The text of notes | SIL Open Font License 1.1 |

Not every build contains all of them, because the compiler leaves out what isn't used.

## MIT License

For these works:

- Blood: Copyright (c) 2026 Anomaly
- Żmij: Copyright (c) 2025 Victor Zverovich
- musl: Copyright © 2005-2020 Rich Felker, et al.

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

## Unicode License V3

UNICODE LICENSE V3

COPYRIGHT AND PERMISSION NOTICE

Copyright © 1991-2026 Unicode, Inc.

NOTICE TO USER: Carefully read the following legal agreement. BY
DOWNLOADING, INSTALLING, COPYING OR OTHERWISE USING DATA FILES, AND/OR
SOFTWARE, YOU UNEQUIVOCALLY ACCEPT, AND AGREE TO BE BOUND BY, ALL OF THE
TERMS AND CONDITIONS OF THIS AGREEMENT. IF YOU DO NOT AGREE, DO NOT
DOWNLOAD, INSTALL, COPY, DISTRIBUTE OR USE THE DATA FILES OR SOFTWARE.

Permission is hereby granted, free of charge, to any person obtaining a
copy of data files and any associated documentation (the "Data Files") or
software and any associated documentation (the "Software") to deal in the
Data Files or Software without restriction, including without limitation
the rights to use, copy, modify, merge, publish, distribute, and/or sell
copies of the Data Files or Software, and to permit persons to whom the
Data Files or Software are furnished to do so, provided that either (a)
this copyright and permission notice appear with all copies of the Data
Files or Software, or (b) this copyright and permission notice appear in
associated Documentation.

THE DATA FILES AND SOFTWARE ARE PROVIDED "AS IS", WITHOUT WARRANTY OF ANY
KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT OF
THIRD PARTY RIGHTS.

IN NO EVENT SHALL THE COPYRIGHT HOLDER OR HOLDERS INCLUDED IN THIS NOTICE
BE LIABLE FOR ANY CLAIM, OR ANY SPECIAL INDIRECT OR CONSEQUENTIAL DAMAGES,
OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS,
WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION,
ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THE DATA
FILES OR SOFTWARE.

Except as contained in this notice, the name of a copyright holder shall
not be used in advertising or otherwise to promote the sale, use or other
dealings in these Data Files or Software without prior written
authorization of the copyright holder.

## Dragonbox

Copyright 2020-2025 Junekey Jeon

Licensed under the [Apache License, Version 2.0](https://www.apache.org/licenses/LICENSE-2.0) with the LLVM Exceptions, which say:

> As an exception, if, as a result of your compiling your source code, portions
> of this Software are embedded into an Object form of such source code, you
> may redistribute such embedded portions in such Object form without complying
> with the conditions of Sections 4(a), 4(b) and 4(d) of the License.

## FDLIBM

Copyright (C) 1993 by Sun Microsystems, Inc. All rights reserved.

Developed at SunPro, a Sun Microsystems, Inc. business.
Permission to use, copy, modify, and distribute this software
is freely granted, provided that this notice is preserved.

## JetBrains Mono

Copyright 2020 The JetBrains Mono Project Authors (https://github.com/JetBrains/JetBrainsMono)

The app contains four faces of it, cut down to the characters of European languages and common symbols by `assets/fonts/make_fonts.sh`. The font is under the [SIL Open Font License, Version 1.1](https://openfontlicense.org/open-font-license-official-text/), whose whole text is `OFL.txt` next to the fonts, in `assets/fonts/` and in the app's `Contents/Resources/fonts/`. JetBrains Mono is a trademark of JetBrains s.r.o.

The other fonts in Settings (SF Mono, San Francisco and Menlo) are part of macOS and aren't included.

## Exchange rates, from the network

Rates for currencies come from [exchange-api](https://github.com/fawazahmed0/exchange-api) by fawazahmed0, which is dedicated to the public domain under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). CC0 asks for no credit; this is a thank you. Bloodnote downloads the rates while it runs, and contains none of that project's code.

## Bricolage Grotesque, in the wordmark

The Bloodnote wordmark in `assets/` is drawn from the letters of [Bricolage Grotesque](https://github.com/ateliertriay/bricolage) Bold, with one letter changed. It is a picture made of outlines. The font itself is not in the repository, and the app contains neither the font nor the wordmark.

Copyright 2022 The Bricolage Grotesque Project Authors (https://github.com/ateliertriay/bricolage)

The font is under the [SIL Open Font License, Version 1.1](https://openfontlicense.org/open-font-license-official-text/).
