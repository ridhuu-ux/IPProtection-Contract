// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

contract IPProtection {

    address public verifier;
    uint public ipCount = 0;

    constructor() {
        verifier = msg.sender; // deployer becomes patent office
    }

    enum IPStatus { Pending, Verified }

    struct IPRecord {
        uint id;
        string ipType;
        string description;
        string documentHash;   // IPFS hash
        address owner;
        IPStatus status;
        uint timestamp;
    }

    struct OwnershipRecord {
        string ownerName;
        address ownerAddress;
        uint transferTime;
    }

    mapping(uint => IPRecord) public ipRecords;
    mapping(uint => OwnershipRecord[]) private ownershipHistory;

    event IPRegistered(uint id, address owner);
    event IPVerified(uint id);
    event OwnershipTransferred(uint id, address from, address to);

    modifier onlyVerifier() {
        require(msg.sender == verifier, "Only verifier allowed");
        _;
    }

    modifier onlyOwner(uint _id) {
        require(ipRecords[_id].owner == msg.sender, "Not IP owner");
        _;
    }

    // Register IP (with IPFS hash)
    function registerIP(
        string memory _ipType,
        string memory _description,
        string memory _documentHash,
        string memory _ownerName
    ) public {

        require(bytes(_documentHash).length > 0, "Document hash required");

        ipCount++;

        ipRecords[ipCount] = IPRecord(
            ipCount,
            _ipType,
            _description,
            _documentHash,
            msg.sender,
            IPStatus.Pending,
            block.timestamp
        );

        ownershipHistory[ipCount].push(
            OwnershipRecord(_ownerName, msg.sender, block.timestamp)
        );

        emit IPRegistered(ipCount, msg.sender);
    }

    // Verify IP (authority)
    function verifyIP(uint _id) public onlyVerifier {
        ipRecords[_id].status = IPStatus.Verified;
        emit IPVerified(_id);
    }

    // Transfer ownership
    function transferOwnership(
        uint _id,
        address _newOwner,
        string memory _newOwnerName
    ) public onlyOwner(_id) {

        require(ipRecords[_id].status == IPStatus.Verified, "IP not verified");

        address oldOwner = ipRecords[_id].owner;

        ipRecords[_id].owner = _newOwner;

        ownershipHistory[_id].push(
            OwnershipRecord(_newOwnerName, _newOwner, block.timestamp)
        );

        emit OwnershipTransferred(_id, oldOwner, _newOwner);
    }

    // ownership history with the role,ownername and the address
    function viewOwnershipHistory(uint _id)
        public
        view
        returns (string[] memory)
    {
        uint length = ownershipHistory[_id].length;
        string[] memory history = new string[](length);

        for (uint i = 0; i < length; i++) {
            string memory role = i == 0 ? "Old Owner - " : "New Owner - ";

            history[i] = string(
                abi.encodePacked(
                    role,
                    ownershipHistory[_id][i].ownerName,
                    ", ",
                    addressToString(ownershipHistory[_id][i].ownerAddress)
                )
            );
        }

        return history;
    }

    // Address formatter
    function addressToString(address _addr) internal pure returns (string memory) {
        bytes20 value = bytes20(_addr);
        bytes16 hexSymbols = "0123456789abcdef";

        bytes memory str = new bytes(42);
        str[0] = "0";
        str[1] = "x";

        for (uint i = 0; i < 20; i++) {
            str[2 + i * 2] = hexSymbols[uint8(value[i] >> 4)];
            str[3 + i * 2] = hexSymbols[uint8(value[i] & 0x0f)];
        }

        return string(str);
    }
}
