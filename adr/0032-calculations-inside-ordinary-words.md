# 0032: Drop the words, but give no answer when what's left is ambiguous

- Status: accepted
- Date: 2026-12-30
- Decided by: the project's brief (calculations among ordinary words); the engine's author (the rules below)

## Context

`$4.25 for lychee + $21 for moon cakes =` should give 25.25. The reference manual says that words, punctuation and currency symbols are stripped, but not what to do with `5 apples 3 pears =`, `covid-19 tests 5 * 3 =` or `$5/person * 3 =`. Variables may have spaces in their names.

## Decision

Each line is cut into tokens from left to right and evaluated with two stacks.

- At every word, the longest known variable name is tried first; then functions, `ans`, `x` and `of`; any other word is dropped.
- `x` multiplies only between two values. Digits inside words (`O2`) and signs inside words (`w/Serenity`) belong to the word. Brackets with only words in them go.
- A sign followed only by words before the next sign is dropped, so `$60 / week * 4` is 240.
- Two values with nothing between them, or a line ending on a sign, have no answer.
- Variables are read from the top down; a line sees the value set last above it.

## Options considered

- **A strict grammar with units and nouns.** Precise, but it rejects the ordinary sentences this is for.
- **Guess an operator between two values** (add them). Handy at times, silently wrong at others.
- **A recursive parser.** Shorter, but a line of brackets could exhaust the stack.

## Consequences

- Evaluation takes time in proportion to the line and always ends; lines of up to hundreds of kilobytes of hostile text are tested.
- A mistyped variable is just a word: `gusets + 5 =` shows 5.00. It isn't coloured as a variable, which is the only sign of it.
- `Lunch - 5 =` is minus five, since the hyphen can't be told from a sign.
- Conversions can't be part of a longer calculation, as in the reference.
- A variable can't be used above the line that sets it.
