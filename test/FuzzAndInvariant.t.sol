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

interface VmInvariant {
    function targetContract(address target) external;
}

contract FuzzEtherReceiver {
    receive() external payable {}
}

contract SmartContractFuzzTest {
    VmFuzz private constant vm =
        VmFuzz(address(uint160(uint256(keccak256("hevm cheat code")))));

    function testFuzzDepositAccumulationAndUnlockMonotonicity(
        uint64 firstLockSeconds,
        uint64 secondLockSeconds,
        uint96 firstAmount,
        uint96 secondAmount
    ) external {
        if (firstAmount == 0) firstAmount = 1;
        if (secondAmount == 0) secondAmount = 1;

        uint256 totalAmount = uint256(firstAmount) + uint256(secondAmount);
        vm.deal(address(this), totalAmount);

        CryptoLocking locker = new CryptoLocking();
        uint256 startTime = block.timestamp;
        uint256 firstDuration = uint256(firstLockSeconds) + 1;
        uint256 secondDuration = uint256(secondLockSeconds) + 1;

        locker.deposit{value: firstAmount}(firstDuration);
        uint256 firstUnlock = startTime + firstDuration;

        vm.warp(startTime + 1);
        locker.deposit{value: secondAmount}(secondDuration);

        (uint256 storedAmount, uint256 storedUnlock) = locker.deposits(address(this));
        uint256 secondRequestedUnlock = startTime + 1 + secondDuration;
        uint256 expectedUnlock = firstUnlock > secondRequestedUnlock
            ? firstUnlock
            : secondRequestedUnlock;

        require(storedAmount == totalAmount, "fuzz: deposit total mismatch");
        require(storedUnlock == expectedUnlock, "fuzz: lock time was shortened or misapplied");
    }

    function testFuzzMultiSendAlwaysSplitsTwoRecipientsEqually(
        uint96 shareAmount
    ) external {
        if (shareAmount == 0) shareAmount = 1;

        uint256 totalAmount = uint256(shareAmount) * 2;
        vm.deal(address(this), totalAmount);

        MultiSend sender = new MultiSend();
        FuzzEtherReceiver first = new FuzzEtherReceiver();
        FuzzEtherReceiver second = new FuzzEtherReceiver();

        address payable[] memory recipients = new address payable[](2);
        recipients[0] = payable(address(first));
        recipients[1] = payable(address(second));

        sender.multiSend{value: totalAmount}(recipients);

        require(address(first).balance == shareAmount, "fuzz: first share mismatch");
        require(address(second).balance == shareAmount, "fuzz: second share mismatch");
        require(address(sender).balance == 0, "fuzz: Ether remained in sender");
    }

    function testFuzzPollingRecordsOneValidVote(uint8 optionSeed) external {
        PollingSystem polling = new PollingSystem();
        string[] memory options = new string[](2);
        options[0] = "Option A";
        options[1] = "Option B";

        polling.createPoll("Fuzz poll", options, 1);
        uint256 selectedOption = uint256(optionSeed) % options.length;
        polling.vote(1, selectedOption);

        require(polling.hasVoted(1, address(this)), "fuzz: voter flag not recorded");
        require(polling.voteCounts(1, selectedOption) == 1, "fuzz: vote count mismatch");
        require(
            polling.voteCounts(1, 1 - selectedOption) == 0,
            "fuzz: unselected option received a vote"
        );
    }

    function testFuzzSimpleStorageIncrementAndDecrement(
        uint8 incrementSeed,
        uint8 decrementSeed
    ) external {
        uint256 increments = uint256(incrementSeed) % 65;
        uint256 decrements = uint256(decrementSeed) % 65;

        SimpleStorage store = new SimpleStorage();
        for (uint256 i = 0; i < increments; i++) {
            store.increment();
        }
        for (uint256 i = 0; i < decrements && i < increments; i++) {
            store.decrement();
        }

        uint256 expected = increments - (decrements < increments ? decrements : increments);
        require(store.value() == expected, "fuzz: storage value mismatch");
    }
}

contract SimpleStorageInvariantHandler {
    SimpleStorage public immutable store;
    uint256 public expectedValue;

    constructor() {
        store = new SimpleStorage();
    }

    function increment() external {
        store.increment();
        expectedValue += 1;
    }

    function decrement() external {
        if (expectedValue == 0) return;
        store.decrement();
        expectedValue -= 1;
    }
}

contract SimpleStorageInvariantTest {
    VmInvariant private constant vm =
        VmInvariant(address(uint160(uint256(keccak256("hevm cheat code")))));

    SimpleStorageInvariantHandler private handler;

    function setUp() external {
        handler = new SimpleStorageInvariantHandler();
        vm.targetContract(address(handler));
    }

    function invariantStoredValueMatchesSuccessfulOperations() external view {
        require(
            handler.store().value() == handler.expectedValue(),
            "invariant: stored value diverged from successful operations"
        );
    }
}
