// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "../CryptoLocking.sol";
import "../MultiSend.sol";
import "../PollingSystem.sol";
import "../SimpleStorage.sol";

interface VmFuzz {
    function deal(address account, uint256 newBalance) external;
    function warp(uint256 newTimestamp) external;
}

contract SimpleStorageStatefulInvariantHandler {
    SimpleStorage public immutable store;
    uint256 public expectedValue;

    constructor() {
        store = new SimpleStorage();
    }

    function recordAction(bool shouldIncrement) external {
        if (shouldIncrement) {
            store.increment();
            expectedValue += 1;
        } else if (expectedValue > 0) {
            store.decrement();
            expectedValue -= 1;
        }
    }
}

contract SimpleStorageInvariantTest {
    function testFuzzStatefulOperationsPreserveStoredValue(bytes calldata actions) external {
        SimpleStorageStatefulInvariantHandler handler =
            new SimpleStorageStatefulInvariantHandler();

        // Bound each generated sequence so invariant checks stay inexpensive.
        uint256 actionCount = actions.length > 128 ? 128 : actions.length;
        for (uint256 i = 0; i < actionCount; i++) {
            handler.recordAction((uint8(actions[i]) & 1) == 1);
            require(
                handler.store().value() == handler.expectedValue(),
                "invariant: stored value diverged from successful operations"
            );
        }
    }
}
