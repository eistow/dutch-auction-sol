# Design notes

## Curve

`priceAt(t)` is piecewise:

- `t < startTime`: `startPrice`
- `t >= startTime + duration`: `reservePrice`
- otherwise: `startPrice - ((startPrice - reservePrice) * (t - startTime)) / duration`

Integer division floors the discount, so the quote never drops below reserve. `startPrice` is capped at `1e30` and `duration` at 365 days to keep multiplication bounded.

## Settlement

`buy()` requires `msg.value >= price()`. It writes `settled`, `buyer`, and `paidPrice` before external calls. Excess ETH is refunded first; seller proceeds are sent second. Any failed transfer reverts the whole purchase.

## Views

`status()` bundles live state for frontends. `quoteBatch()` caps input at 64 timestamps to keep gas predictable for off-chain callers.

## Edge cases

- Before `startTime`, `price()` returns `startPrice` and `buy()` reverts.
- After the curve, `price()` returns `reservePrice`; the item remains available until settled.
- A settled auction rejects further buys.
