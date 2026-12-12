// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title DutchAuction
/// @notice Sells one item at a price that decreases linearly from startPrice to reservePrice.
/// @dev Self-contained. Prices and payments are denominated in wei.
contract DutchAuction {
    /// @notice Highest price at the start of the curve.
    uint256 public constant MAX_PRICE = 1e30;
    /// @notice Longest supported auction curve.
    uint256 public constant MAX_DURATION = 365 days;

    address payable public immutable seller;
    uint256 public immutable startPrice;
    uint256 public immutable reservePrice;
    uint256 public immutable startTime;
    uint256 public immutable duration;

    bool public settled;
    address public buyer;
    uint256 public paidPrice;

    event Purchased(address indexed buyer, uint256 price, uint256 timestamp);
    event ProceedsReleased(address indexed seller, uint256 amount);
    event ExcessRefunded(address indexed buyer, uint256 amount);

    error InvalidSeller();
    error InvalidPriceRange();
    error InvalidDuration();
    error PriceTooHigh();
    error AuctionNotStarted();
    error AlreadySettled();
    error InsufficientPayment(uint256 required, uint256 sent);
    error TransferFailed();
    error BatchTooLarge();

    /// @notice Deploys an auction for one item.
    /// @param seller_ Receives the settlement payment.
    /// @param startPrice_ Price at startTime_.
    /// @param reservePrice_ Floor price after the curve ends.
    /// @param startTime_ Unix timestamp when the price starts falling.
    /// @param duration_ Seconds for the full linear decrease.
    constructor(
        address payable seller_,
        uint256 startPrice_,
        uint256 reservePrice_,
        uint256 startTime_,
        uint256 duration_
    ) {
        if (seller_ == address(0)) revert InvalidSeller();
        if (startPrice_ == 0 || startPrice_ < reservePrice_) revert InvalidPriceRange();
        if (startPrice_ > MAX_PRICE) revert PriceTooHigh();
        if (duration_ == 0 || duration_ > MAX_DURATION) revert InvalidDuration();

        seller = seller_;
        startPrice = startPrice_;
        reservePrice = reservePrice_;
        startTime = startTime_;
        duration = duration_;
    }

    /// @notice Current price at block.timestamp.
    /// @return The live quote in wei.
    function price() public view returns (uint256) {
        return priceAt(block.timestamp);
    }

    /// @notice Price at a specific timestamp.
    /// @param timestamp Unix timestamp to quote.
    /// @return The quote in wei, clamped to the configured range.
    function priceAt(uint256 timestamp) public view returns (uint256) {
        if (timestamp < startTime) return startPrice;
        uint256 elapsed = timestamp - startTime;
        if (elapsed >= duration) return reservePrice;

        uint256 drop = startPrice - reservePrice;
        uint256 discount = (drop * elapsed) / duration;
        return startPrice - discount;
    }

    /// @notice Seconds until the curve reaches reservePrice.
    /// @return Zero before startTime and after the curve ends, otherwise the remaining seconds.
    function timeRemaining() external view returns (uint256) {
        return _remaining();
    }

    /// @notice Returns true while the item is unsold and the auction has started.
    /// @return live Whether buy() can settle now.
    function isLive() public view returns (bool) {
        return !settled && block.timestamp >= startTime;
    }

    /// @notice Returns a compact snapshot of auction state.
    /// @return live Whether the item is still available.
    /// @return currentPrice Live quote in wei.
    /// @return remaining Seconds until the reserve price is reached.
    /// @return currentBuyer Winner after settlement, otherwise address(0).
    /// @return settlementPrice Final paid price after settlement, otherwise zero.
    function status()
        external
        view
        returns (
            bool live,
            uint256 currentPrice,
            uint256 remaining,
            address currentBuyer,
            uint256 settlementPrice
        )
    {
        live = isLive();
        currentPrice = price();
        remaining = _remaining();
        currentBuyer = buyer;
        settlementPrice = paidPrice;
    }

    /// @notice Quotes several timestamps in one call.
    /// @param timestamps Unix timestamps to quote.
    /// @return quotes Price for each timestamp, in the same order.
    function quoteBatch(uint256[] calldata timestamps) external view returns (uint256[] memory quotes) {
        if (timestamps.length > 64) revert BatchTooLarge();
        quotes = new uint256[](timestamps.length);
        for (uint256 i = 0; i < timestamps.length; i++) {
            quotes[i] = priceAt(timestamps[i]);
        }
    }

    /// @notice Buys the item at the current price.
    /// @dev Excess payment is refunded. State is finalized before external calls.
    function buy() external payable {
        if (settled) revert AlreadySettled();
        if (block.timestamp < startTime) revert AuctionNotStarted();

        uint256 currentPrice = price();
        if (msg.value < currentPrice) revert InsufficientPayment(currentPrice, msg.value);

        settled = true;
        buyer = msg.sender;
        paidPrice = currentPrice;
        emit Purchased(msg.sender, currentPrice, block.timestamp);

        uint256 excess = msg.value - currentPrice;
        if (excess > 0) {
            (bool refunded, ) = payable(msg.sender).call{value: excess}("");
            if (!refunded) revert TransferFailed();
            emit ExcessRefunded(msg.sender, excess);
        }

        (bool paid, ) = seller.call{value: currentPrice}("");
        if (!paid) revert TransferFailed();
        emit ProceedsReleased(seller, currentPrice);
    }

    /// @notice Internal remaining-time helper.
    /// @return Seconds until the reserve price is reached.
    function _remaining() internal view returns (uint256) {
        if (block.timestamp <= startTime) return duration;
        uint256 elapsed = block.timestamp - startTime;
        if (elapsed >= duration) return 0;
        return duration - elapsed;
    }
}
