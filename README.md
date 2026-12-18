# dutch-auction-sol

Single-item Dutch auction. The ask starts at `startPrice` and falls linearly to `reservePrice` over `duration`; `buy()` settles at the current price.

```
./script/compile.sh
```

`price()` returns the live quote. Before `startTime` it is `startPrice`; after the curve ends it is `reservePrice`.

Deploy with `seller`, `startPrice`, `reservePrice`, `startTime`, `duration` in that order.
