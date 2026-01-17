//SPDX-License-Identifier: MIT

pragma solidity ^0.8.0;

import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";

contract TimedLockedCalled is UUPSUpgradeable, OwnableUpgradeable, AccessControlUpgradeable {

    address public timelockAddress;
    uint256 private number;

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor(){
       _disableInitializers();
    }

    function initialize(address _timeLockContractAddress, address _admin) external initializer(){
        _grantRole(DEFAULT_ADMIN_ROLE, _admin);
        timelockAddress = _timeLockContractAddress;
        __UUPSUpgradeable_init();
        __Ownable_init(timelockAddress);
        number = 0;
    }

    function incrementNumber() public onlyOwner() returns(uint256){
        number = number + 1;
        return number;
    }

    function getNumber() public view returns(uint256){
        return number;
    }

    function _authorizeUpgrade(address) internal virtual override onlyRole(DEFAULT_ADMIN_ROLE){}

}