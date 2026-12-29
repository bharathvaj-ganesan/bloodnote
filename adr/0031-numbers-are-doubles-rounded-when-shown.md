# 0031: Numbers are 64-bit floats, rounded only when shown

- Status: accepted
- Date: 2026-12-30
- Decided by: the engine's author

## Context

A math note mixes prices, percentages, roots, logarithms, factorials, unit conversions and tiny cryptocurrency amounts. Results show two digits after the point unless the person sets 0 to 7. People notice a wrong cent, and binary fractions can't hold most cents exactly.

## Decision

Values are `f64` throughout and rounded only for display, half away from zero.

- The value is nudged up by two units in the last place before rounding, so `8.5 * 1.15`, held as 9.77499.., shows as 9.78.
- A result that isn't zero but would show as zero gets more digits: `0.0023`, not `0.00`. Below a trillionth it is what binary arithmetic leaves over and shows as zero.
- Infinite and impossible results show `undefined`.
- Variables, `ans` and `total` use the unrounded value. The one exception is a length in inches or feet, which is rounded to a sixteenth, shown and kept so, as the reference manual's example does.

## Options considered

- **Decimal arithmetic.** Exact for sums of prices, but roots, logarithms and conversions need rounding anyway, and Blood 0.0.25 offers the functions we need on `f64`.
- **Fractions.** Exact for the four operations, but numbers can grow without limit, which a call at every keystroke can't afford.

## Consequences

- One type for everything, with fast functions from the standard library.
- Whole numbers are exact only up to 2^53; `gcd` and `lcm` give no value beyond it.
- Shown figures may not add up to the shown total, since the total adds unrounded values.
- The nudge can in principle round up a value that truly lies just under a half. That needs about 16 significant digits.
- Small results have more digits than the person's setting asks for.
- This isn't suitable for accounting, and the app shouldn't claim it is.
