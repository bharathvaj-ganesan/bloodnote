# Licenses

Bloodnote itself is under the MIT License, in [`../LICENSE`](../LICENSE). This folder holds the license texts of other people's work that it uses. [`../THIRD-PARTY-NOTICES.md`](../THIRD-PARTY-NOTICES.md) gives the overview.

| File | What it covers | Where Bloodnote uses it | License |
|---|---|---|---|
| [`Blood-LICENSE.txt`](Blood-LICENSE.txt) | [Blood 0.0.30](https://github.com/anomalyco/blood/blob/v0.0.30/LICENSE), its standard library and packages | App | MIT |
| [`Blood-THIRD-PARTY-NOTICES.md`](Blood-THIRD-PARTY-NOTICES.md) | [Work inside Blood](https://github.com/anomalyco/blood/blob/v0.0.30/THIRD-PARTY-NOTICES.md). It lists all of Blood, and the app contains only a part of that | App | Several |
| [`Blood-UNICODE-LICENSE.txt`](Blood-UNICODE-LICENSE.txt) | [Unicode data in Blood](https://github.com/anomalyco/blood/blob/v0.0.30/UNICODE-LICENSE.txt) | App | Unicode License V3 |
| [`Zmij-LICENSE.txt`](Zmij-LICENSE.txt) | [Żmij](https://github.com/vitaut/zmij/blob/4287ea92df0a8b205f51011b545573d718aca304/LICENSE) | App, through Blood | MIT |
| [`Dragonbox-LICENSE-Apache2-LLVM.txt`](Dragonbox-LICENSE-Apache2-LLVM.txt) | [Dragonbox](https://github.com/jk-jeon/dragonbox/blob/beeeef91cf6fef89a4d4ba5e95d47ca64ccb3a44/LICENSE-Apache2-LLVM) | App, through Blood | Apache 2.0 with LLVM exceptions |
| [`FDLIBM-LICENSE.txt`](FDLIBM-LICENSE.txt) | [FDLIBM](https://www.netlib.org/fdlibm/), the notices from its source files | App, through Blood | FDLIBM notice |
| [`musl-COPYRIGHT.txt`](musl-COPYRIGHT.txt) | [musl 1.2.6](https://musl.libc.org/releases/musl-1.2.6.tar.gz) | App, through Blood | MIT |
| [`JetBrains-Mono-OFL.txt`](JetBrains-Mono-OFL.txt) | [JetBrains Mono 2.304](https://github.com/JetBrains/JetBrainsMono/blob/v2.304/OFL.txt) | App | SIL OFL 1.1 |
| [`exchange-api-LICENSE.txt`](exchange-api-LICENSE.txt) | [exchange-api](https://github.com/fawazahmed0/exchange-api/blob/c979420d8eee9e2eb5ad7714b058622c50d27eba/LICENSE), the exchange rates | The app downloads them, and contains none | CC0 1.0 |
| [`Bricolage-Grotesque-OFL.txt`](Bricolage-Grotesque-OFL.txt) | [Bricolage Grotesque](https://github.com/ateliertriay/bricolage/blob/84745e5b96261ae5f8c6c856e262fe78d1d6efdd/OFL.txt) | Film (the font), wordmark on the website and in the film (outlines) | SIL OFL 1.1 |
| [`Funnel-OFL.txt`](Funnel-OFL.txt) | [Funnel Display](https://github.com/google/fonts/blob/f788e4777244983204dfd364d6dca2a1fab7d6b8/ofl/funneldisplay/OFL.txt) and Funnel Sans | Website | SIL OFL 1.1 |
| [`DejaVu-LICENSE.txt`](DejaVu-LICENSE.txt) | [DejaVu Sans Mono 2.37](https://github.com/dejavu-fonts/dejavu-fonts/blob/version_2_37/LICENSE) | Film | Bitstream Vera and Arev licenses |
| [`Freesound-CC0-LICENSE.txt`](Freesound-CC0-LICENSE.txt) | [Recordings from Freesound](../film/README.md#sources), with [CC0's text from Creative Commons](https://creativecommons.org/publicdomain/zero/1.0/legalcode.txt) | Film | CC0 1.0 |

The files are unchanged copies from the links in the second column. Only `FDLIBM-LICENSE.txt` is put together here, because FDLIBM has no license file. Blood's notices link to `LICENSE` and `UNICODE-LICENSE.txt`, which here are `Blood-LICENSE.txt` and `Blood-UNICODE-LICENSE.txt`. The fonts also keep their license beside them, in `docs/fonts/`, `film/assets/fonts/` and `assets/fonts/`.

`tools/bundle.sh` puts the files for what the app contains into the app. When Bloodnote moves to another version of Blood, copy Blood's three files again from that version.
