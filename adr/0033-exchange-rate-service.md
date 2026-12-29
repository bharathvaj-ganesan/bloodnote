# 0033: Exchange rates from fawazahmed0/exchange-api

- Status: accepted
- Date: 2026-12-30
- Decided by: the project's brief (free, without a key, with cryptocurrencies, never invent a rate); the engine's author (the service)

## Context

Notes convert currencies and the main cryptocurrencies. The app is open source and has no server, so a key would be public and a paid plan has nobody to pay for it. The service's terms must allow an app to fetch, keep and show its rates.

## Decision

Use <https://github.com/fawazahmed0/exchange-api>: one JSON file with units of every currency for one US dollar, from jsDelivr, or from `currency-api.pages.dev` when that fails. The app asks at most once a day and keeps the reply. The engine only reads it, in `bloodnote_engine.rates`, and works out any pair through the dollar.

The repository is under CC0 1.0, which allows any use without credit. It states no rate limit and daily updates.

A conversion without a rate shows `no rate for XYZ` and has no value. No rates are built in.

## Options considered

Checked on 2026-12-30:

- **open.er-api.com.** No key, 166 currencies, but it requires a visible credit, forbids passing the data on, limits requests and has no Bitcoin.
- **frankfurter.dev.** No key, but 29 currencies against the dollar and no Bitcoin.
- **Services with a key.** The key would have to be in the app, or every person would need their own.
- **Rates built into the app.** They work offline, but are wrong soon and look right.

## Consequences

- One request of about 6 KB covers 341 currencies and cryptocurrencies. It names no amounts or notes; the hosts do see an IP address.
- One volunteer's project: no promise that it stays up or is right. The parser rejects what isn't a rates table and skips rates that aren't positive numbers, but can't tell a wrong rate from a right one.
- Rates are a day old, and older when offline. They are good for a note, not for trading. The table's date is kept so that the app can show it.
- Before the first download no currency converts.
- Changing the service means a new address and parser, and nothing else in the engine.
