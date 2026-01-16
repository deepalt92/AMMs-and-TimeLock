// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import "@openzeppelin/contracts-upgradeable/utils/ReentrancyGuardUpgradeable.sol";

interface IAMM {

    function addLiquidity(uint256 amountA, uint256 amountB) external;
    function removeLiquidity(uint256 _liquidity) external;
    function swapAForB(uint256 amountAIn, uint256 minBOut) external;
    function swapBForA(uint256 amountBIn, uint256 minAOut) external;

}