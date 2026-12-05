// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract PollingSystem {
    // Limits keep option validation and winner calculation bounded.
    uint256 public constant MAX_OPTIONS = 20;

    struct Poll {
        string title;
        string[] options;
        uint256 endTime;
        bool exists;
    }

    uint256 public pollCount;
    mapping(uint256 => Poll) public polls;
    mapping(uint256 => mapping(uint256 => uint256)) public voteCounts;
    mapping(uint256 => mapping(address => bool)) public hasVoted;

    function createPoll(
        string memory _title,
        string[] memory _options,
        uint256 _duration
    ) external {
        require(_hasNonWhitespace(_title), "Title required");
        require(_options.length >= 2, "At least 2 options required");
        require(_options.length <= MAX_OPTIONS, "Too many options");
        require(_duration > 0, "Duration must be greater than 0");

        // Reject blank or repeated labels so each vote maps to one clear choice.
        for (uint256 i = 0; i < _options.length; i++) {
            require(_hasNonWhitespace(_options[i]), "Option text required");
            for (uint256 j = 0; j < i; j++) {
                require(
                    keccak256(bytes(_options[i])) != keccak256(bytes(_options[j])),
                    "Duplicate option"
                );
            }
        }

        pollCount++;
        Poll storage newPoll = polls[pollCount];
        newPoll.title = _title;
        newPoll.endTime = block.timestamp + _duration;
        newPoll.exists = true;

        for (uint256 i = 0; i < _options.length; i++) {
            newPoll.options.push(_options[i]);
        }
    }

    function vote(uint256 _pollId, uint256 _optionIndex) external {
        require(polls[_pollId].exists, "Poll does not exist");
        require(block.timestamp < polls[_pollId].endTime, "Poll has ended");
        require(!hasVoted[_pollId][msg.sender], "Already voted");
        require(
            _optionIndex < polls[_pollId].options.length,
            "Invalid option"
        );

        hasVoted[_pollId][msg.sender] = true;
        voteCounts[_pollId][_optionIndex]++;
    }

    function getWinner(uint256 _pollId)
        external
        view
        returns (string memory winner, uint256 votes)
    {
        require(polls[_pollId].exists, "Poll does not exist");
        require(block.timestamp >= polls[_pollId].endTime, "Poll is still active");

        uint256 winningOption = 0;
        uint256 highestVotes = 0;
        for (uint256 i = 0; i < polls[_pollId].options.length; i++) {
            if (voteCounts[_pollId][i] > highestVotes) {
                highestVotes = voteCounts[_pollId][i];
                winningOption = i;
            }
        }

        return (polls[_pollId].options[winningOption], highestVotes);
    }

    function _hasNonWhitespace(string memory value) private pure returns (bool) {
        bytes memory data = bytes(value);
        for (uint256 i = 0; i < data.length; i++) {
            bytes1 character = data[i];
            if (
                character != 0x20 &&
                character != 0x09 &&
                character != 0x0a &&
                character != 0x0d
            ) {
                return true;
            }
        }
        return false;
    }
}
