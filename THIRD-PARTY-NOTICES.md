# Third-party notices

Bloodnote is under the [MIT License](LICENSE). It also uses the work below, under its own terms. The full license texts are in [`licenses/`](licenses). The app carries the ones for the work it contains, and [the repository](https://github.com/bharathvaj-ganesan/bloodnote/tree/main/licenses) has them all.

## In the app

Except for the font, all of this comes in through Blood 0.0.30: its standard library, its `ui`, `ui.app`, `ui.desktop`, `ui.tokens`, `motion`, `bsqlite`, `regex` and `syntax` packages, and the small packages those use. Apple's frameworks, and the other fonts in Settings, are part of macOS and aren't included.

If Bloodnote starts to use another package, it belongs here too. `package.lock` lists them, and [Blood's own notices](licenses/Blood-THIRD-PARTY-NOTICES.md) say what each contains.

| Work | Where it is used | Copyright | License |
|---|---|---|---|
| [Blood](https://github.com/anomalyco/blood) | Standard library, runtime, window (`ui`), save dialog (`ui.desktop`), the notes file (`bsqlite`, written in Blood, not SQLite's own code), find and replace (`regex`) and coloured code (`syntax`) | Copyright (c) 2026 Anomaly | [MIT](licenses/Blood-LICENSE.txt) |
| [Unicode data](https://www.unicode.org/) | Text handling, also in `regex` | Copyright © 1991-2026 Unicode, Inc. | [Unicode License V3](licenses/Blood-UNICODE-LICENSE.txt) |
| [Żmij](https://github.com/vitaut/zmij) | Writing numbers as text | Copyright (c) 2025 Victor Zverovich | [MIT](licenses/Zmij-LICENSE.txt) |
| [Dragonbox](https://github.com/jk-jeon/dragonbox) | Writing numbers as text | Copyright 2020-2025 Junekey Jeon | [Apache 2.0 with LLVM exceptions](licenses/Dragonbox-LICENSE-Apache2-LLVM.txt) |
| [FDLIBM](https://www.netlib.org/fdlibm/) | Logarithms, angles and other maths | Copyright (C) 1993, 2004 by Sun Microsystems, Inc. All rights reserved. | [FDLIBM notice](licenses/FDLIBM-LICENSE.txt) |
| [musl](https://musl.libc.org/) | Logarithms and other maths | Copyright © 2005-2020 Rich Felker, et al. | [MIT](licenses/musl-COPYRIGHT.txt) |
| [JetBrains Mono](https://github.com/JetBrains/JetBrainsMono) 2.304 | The text of notes, in four faces cut down to European letters and common symbols by `assets/fonts/make_fonts.sh`. A trademark of JetBrains s.r.o. | Copyright 2020 The JetBrains Mono Project Authors (https://github.com/JetBrains/JetBrainsMono) | [SIL Open Font License 1.1](licenses/JetBrains-Mono-OFL.txt) |

Not every build contains all of them, because the compiler leaves out what isn't used.

## Exchange rates, from the network

Rates for currencies come from [exchange-api](https://github.com/fawazahmed0/exchange-api) by fawazahmed0, which is dedicated to the public domain under [CC0 1.0](licenses/exchange-api-LICENSE.txt). CC0 asks for no credit; this is a thank you. Bloodnote downloads the rates while it runs, and contains none of that project's code.

## In the wordmark, the website and the film

The app contains none of this.

| Work | Where it is used | Copyright | License |
|---|---|---|---|
| [Bricolage Grotesque](https://github.com/ateliertriay/bricolage) | The wordmark in `assets/`, drawn from the outlines of its Bold letters with one letter changed. The film's titles use its ExtraBold, included in `film/assets/fonts/` | Copyright 2022 The Bricolage Grotesque Project Authors (https://github.com/ateliertriay/bricolage) | [SIL Open Font License 1.1](licenses/Bricolage-Grotesque-OFL.txt) |
| [Funnel Display and Funnel Sans](https://github.com/Dicotype/Funnel) | The website's text, included in `docs/fonts/` | Copyright 2024 The Funnel Project Authors (https://github.com/Dicotype/Funnel) | [SIL Open Font License 1.1](licenses/Funnel-OFL.txt) |
| [DejaVu Sans Mono](https://dejavu-fonts.github.io/) | The film's stand-in for the app's text, included in `film/assets/fonts/` | Copyright (c) 2003 by Bitstream, Inc. All Rights Reserved. Copyright (c) 2006 by Tavmjong Bah. All Rights Reserved. DejaVu changes are in public domain | [Bitstream Vera and Arev licenses](licenses/DejaVu-LICENSE.txt) |
| Recordings from [Freesound](https://freesound.org/) | The film's music and effects. [`film/README.md`](film/README.md#sources) names each one and its author | Dedicated to the public domain | [CC0 1.0](licenses/Freesound-CC0-LICENSE.txt) |

[GSAP](https://gsap.com/) moves things in the film. Its page loads GSAP from the network while the film is made, under [GSAP's standard license](https://gsap.com/standard-license). It isn't in this repository, so there is no copy of that license here.
