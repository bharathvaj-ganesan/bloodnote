# bloodnote_engine

What a Bloodnote note computes: modes, colours, answers, lists, links, edits, timers and exchange
rates. Pure Blood, `caps: []`, no FFI. It reads no clock, file or network; the caller passes in the
time, the rates and the settings. Any text is accepted, and no call fails on one.

Offsets are bytes into the note's UTF-8 text, always on a character boundary, and ranges are half
open (`[start, end)`).

```blood
let o = bloodnote_engine.Options.default()
let a = bloodnote_engine.analyze("math: Party\n$$4.25 for lychee + $$21 for moon cakes =", caret, o)
// a.mode is .Math, a.title == "Party"
// a.virtuals[0].text == " 25.25", drawn at a.virtuals[0].at
```

(`$$` is a dollar sign in a Blood string.)

## The main call

`analyze(text, caret, options) -> Analysis`. Pass `NO_CARET` when the note has no text cursor.

| Field | Holds |
|---|---|
| `mode`, `keyword`, `title` | `Plain`, `List`, `Math`, `Sum`, `Avg`, `Count`, `Code`, `Paste` or `Timer`; the keyword as typed; the text after its colon |
| `spans` | `{ start, end, role }`, sorted by start, the longer first. Roles: `Keyword Title Variable Operator Result Link Comment Heading Bold Italic Underline Strike Dimmed` |
| `virtuals` | text to draw that isn't in the note: `{ place, line, at, text, role, copy }`. `AfterLine` goes behind the line, or where a tab after `=` marks its place in a line that goes on (see below), `End` below the note, one row each. `copy` is what a click copies, "" for nothing |
| `lines` | one for each line: `kind` (`Text Keyword Heading Comment Code Fence`), `marker` (`None Checkbox Bullet Number`), `checked`, `indent`, `label` (`3.`, `b.`, `iv.`) and the ranges to hide |
| `links` | `{ start, end, url, display }`; draw `display` in place of the text unless it's empty |
| `variables` | name, value and line of each math variable |
| `hint` | help to show dimmed below an otherwise empty `paste` or `timer` note |

Spans may lie inside one another: the letters' styles add up and the later colour wins.
`runs(a.spans)` gives the same as flat, non-overlapping runs, each with one colour and its styles.
`Operator` marks the colon behind a variable's name and punctuation in code; signs in a calculation
keep the text colour.

To draw an item, hide `start..content_start` and `content_end..end` of its line and draw its box,
bullet or label at `indent`.

`text_with_results(text, analysis)` writes the answers into the text, for exports.

## Text behind an answer

A line that ends in `=` shows its answer at the end. To write on behind the answer, put a tab after
the `=`: in `a + b =\t for two` the part before the tab is worked out, `at` is the tab's place, and
the rest is only text, whatever it says. Draw the answer in place of that tab. Without a calculation
before it the tab means nothing, and `5 + 3 = 8` typed out has no answer of its own, as ever.

## Settings

`Options.default()` gives them all; change the fields you need: `keywords_on`, `keywords` (several
words for a mode, the first is the main one), `check_trigger`, `list_style`, `on_check`, a switch
for each marker, `detect_links`, `shorten_links`, `expanded_links`, `digits`, `thousands`,
`decimal_comma`, `currency_symbol`, `currency`, `second_currency`, `answer_word`, `code_language`,
`rates`.

Keywords are matched as written, so `Code: 1234` stays an ordinary note.

## Edits

Each takes the text and selection and returns `Edited { text, from, to, changed }`.

| Call | For |
|---|---|
| `toggle_line(text, from, to, line, o)`, `toggle_check(text, from, to, o)` | a click on a box; ⌘⇧K |
| `apply_trigger(text, caret, o)` | right after typing completes `/x` in a list note |
| `new_line`, `indent`, `outdent` | Return, Tab, ⇧Tab |
| `cycle_list` | ⌘⇧M |
| `move_lines(text, from, to, down, o)` | ⌥↑ and ⌥↓; a fenced block moves whole |
| `cut_line(text, caret, o) -> (Edited, str)` | ⌘X without a selection |
| `toggle_mark(text, from, to, style, o)`, `cycle_heading`, `toggle_comment` | ⌘B ⌘I ⌘U ⌘⇧X, ⌘⇧H, ⌘/ |
| `renumber` | after any other edit that touched a numbered list |
| `slash_menu(text, caret, o)`, `insert_keyword(text, caret, keyword, o)` | the "/" menu and a choice from it |
| `completions(text, caret, analysis)` | variable names for the popup; put one in with `insert(text, c.from, c.to, name)` |
| `insert(text, from, to, with)` | everything else |

A checked item of a list note is stored as ` /x` at the end of its line. In other notes it is
`[x] ` or `- [x] `.

## Text in and out

- `clean_paste(text, PasteOptions {})` for ⌘V. For ⌘⇧V, and in a code note, paste as is.
- `copy_text(text, from, to, o, CopyOptions {})` for ⌘C. Without a selection it finds the backticks or
  code block around the caret, or takes the whole note.
- `append_captured(text, item, delimiter, first, PasteOptions {})` for each item AutoPaste catches.
- `find_all`, `replace_all`, `replace_one`, with `FindOptions { mode, case_sensitive }`. They fail
  `BadPattern` only for a regular expression that can't be read; `$1` is its first group.
- `link_at(a.links, at)` for the link under the caret or a click.

## Return on a command, and timers

Before `new_line`, ask `run_command(text, caret, o)`. It answers with the command, `Timer` or
`Paste`, and the note without that line.

```blood
let .Some(t) = bloodnote_engine.Timer.start(command, title, now_ms, seconds_since_midnight) else { .. }
let event = t.advance(now_ms)   // Finished, WorkEnded, RestEnded or none; call it about once a second
let v = t.view(now_ms)          // v.text "04:59", v.rows ["04", "59"], v.progress 0 to 1, v.rounds
```

`Timer.start` gives `.None` for `p`, `r`, `s` and `0`, which act on the timer there is:
`pause_or_resume(now_ms)`, `restart(now_ms)`, or drop it. `m:ss` is a length of time, except from
13:00 to 23:59, which is a time of day; so is anything with am or pm.

## Exchange rates

`bloodnote_engine.rates` reads the reply of <https://github.com/fawazahmed0/exchange-api>. It needs no
key, has no rate limit, is updated daily and covers currencies and cryptocurrencies in one file of
about 6 KB. Its repository, data included, is under CC0 1.0, which allows any use without credit.

1. Get `rates.address()`; if that fails, `rates.fallback_address()`. Once a day is enough.
2. `o.rates = rates.parse(reply)?`. Keep the reply and parse it again at the next start. When the reply
   can't be read it fails `Unreadable`; stay with the rates you had.
3. `o.rates.add_custom("NTD:30.23", o.currency)` adds a person's own, as units for one of their currency.

A conversion without a rate shows `no rate for XYZ` and has no value.

The two other free services looked at: open.er-api.com wants a visible credit and has no
cryptocurrencies, and frankfurter.dev has only the central banks' currencies.

## Where the manual leaves room

These are this engine's own readings of Antinote's behaviour, which its manual doesn't settle:

- A minus right before a number counts in `sum` and `avg` (`-5`), one between numbers doesn't (`10-20`).
- Two values with nothing between them have no answer, nor has a line that ends on a sign.
- A result too small for the chosen digits shows more of them, so `0.0023` doesn't become `0.00`.
- Infinite and impossible results show `undefined`.
- Variables are read from the top down: a line sees the value set last above it.
- Inches and feet are rounded to sixteenths, and variables keep the rounded length, as in the manual.
- A bigha is taken as 3,025 square yards; it differs by region.
- `count` shows readability scores for English text of ten words or more.

## Try it

From the repository's root, whose `workspace.blood` must list `engine` and `engine/demo`:

```sh
blood test engine
blood run bloodnote_engine_demo.main -- note.txt            # the analysis of a file
blood run bloodnote_engine_demo.main -- note.txt rates.json # with a saved reply of the rates service
blood run --release bloodnote_engine_demo.main -- --time 2000
```

Medians of 41 calls on made-up notes of 2,000 lines, release build, Apple M4 Pro:

| Note | Size | `analyze` |
|---|---|---|
| math | 45 KB | 0.7 ms |
| sum | 45 KB | 0.7 ms |
| code, Swift | 81 KB | 0.4 ms |
| list | 84 KB | 0.2 ms |
| Markdown, links and lists | 84 KB | 0.2 ms |
