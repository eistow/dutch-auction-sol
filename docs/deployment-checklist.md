# Deployment checklist

- Confirm `seller` is a payable address controlled by the seller.
- Confirm `startPrice >= reservePrice > 0`.
- Confirm `duration` is between 1 second and 365 days.
- Confirm `startTime` is the intended Unix timestamp.
- Compile with `solc --bin --abi src/DutchAuction.sol`.
- Verify the deployed bytecode matches the local build.
- Publish `startPrice`, `reservePrice`, `startTime`, and `duration`.
- Check `price()` and `status()` against the published curve.
- Confirm `buy()` reverts before `startTime`.
- Confirm `buy()` refunds excess ETH.
- Confirm seller receives exactly `paidPrice`.
- Confirm a second `buy()` reverts with `AlreadySettled`.
- Keep the item transfer process outside this contract.
