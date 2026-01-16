//SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

library Helper {
    function min(uint256 a, uint256 b) internal pure returns(uint256) {
        if (a <= b) {
            return a;
        }else {
            return b;
        }
    }
}