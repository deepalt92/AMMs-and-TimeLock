// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import "@openzeppelin/contracts/utils/math/Math.sol";
import "@openzeppelin/contracts-upgradeable/token/ERC20/ERC20Upgradeable.sol";
import "@openzeppelin/contracts-upgradeable/utils/ReentrancyGuardUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/utils/PausableUpgradeable.sol";

import "./LiquidityToken.sol";
import "./helpers/Helper.sol";
import "./interfaces/IAMM.sol";

using Math for uint256;
using Helper for uint256;

/// @title A simple market maker contract
/// @author Deepal Tennakoon
/// @notice This contract contains only basic level functionality
/// @dev All function calls are currently implemented without side effects

contract MarketMaker is IAMM, AccessControlUpgradeable, UUPSUpgradeable, ReentrancyGuardUpgradeable, PausableUpgradeable {

    bytes32 public constant PAUSER_ROLE = keccak256("PAUSER_ROLE");

    address public tokenA;
    address public tokenB;
    address public liquidityToken;

    uint256 public reserveA;
    uint256 public reserveB;
    uint256 public totalLiquidity;

    event LPProvided(uint256 indexed amountA, uint256 indexed amountB, uint256 indexed liquidityTokens);
    event LPRemoved(uint256 indexed liquidityRemoved, uint256 indexed reserveAOut, uint256 indexed reserveBOut);
    event Swapped(uint256 indexed source, uint256 indexed destination);

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor(){
       _disableInitializers();
    }

    /// @notice function called by the proxy when initialising the implementation
    /// @dev the intialised values are parsed to the initialize function
    /// @param _tokenA the address of token A
    /// @param _tokenB the address of token B
    /// @param _liquidityToken the address of the LP token 
   
    function initialize(address _tokenA, address _tokenB, address _liquidityToken) external initializer() {
        
        tokenA = _tokenA;
        tokenB = _tokenB;
        liquidityToken = _liquidityToken;
        totalLiquidity = 0;
        reserveA = 0;
        reserveB = 0;
        __ReentrancyGuard_init();
        __AccessControl_init();
        __Pausable_init();

        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(PAUSER_ROLE, msg.sender);


    }

    /// @notice Allows LP providers to add liquidity
    /// @dev debits tokenA and tokenB and mint LP tokens proportionally
    /// @param amountA amount of token A to add to the pool
    /// @param amountB amount of token B to add to the pool

    function addLiquidity(uint256 amountA, uint256 amountB) public nonReentrant whenNotPaused() {
        require(amountA > 0 && amountB > 0, "amount is zero");

        uint256 liquidityAmount;

        if(totalLiquidity == 0){
            uint256 temp = amountA*amountB;
            liquidityAmount = Math.sqrt(temp);
        }else {
            liquidityAmount = Helper.min(amountA * totalLiquidity / reserveA, 
            amountB * totalLiquidity / reserveB);
        }
        require(liquidityAmount > 0, "liquidity amount insufficient");

        bool success = IERC20(tokenA).transferFrom(msg.sender, address(this), amountA);
        require(success == true, "transfer of token A failed");

        success = IERC20(tokenB).transferFrom(msg.sender, address(this), amountB);
        require(success == true, "transfer of token B failed");

        reserveA = reserveA + amountA;
        reserveB = reserveB + amountB;

        //mints LP token to LP provider
        LiquidityToken(liquidityToken).mint(msg.sender, liquidityAmount);

        totalLiquidity = totalLiquidity + liquidityAmount;

        //refund of tokens is not implemented for simplicity
        emit LPProvided(amountA, amountB, liquidityAmount);

    }

    /// @notice Allows LP providers to remove liquidity
    /// @dev burns LP tokens and refunds the LP providers proportionally token A and B
    /// @param _liquidity the liquidity the LP provider is refunding

    function removeLiquidity(uint256 _liquidity) public nonReentrant whenNotPaused() {
        require(LiquidityToken(liquidityToken).balanceOf(msg.sender) >= _liquidity, "Not sufficient LP tokens");

        uint256 reserveAOut = reserveA * _liquidity / totalLiquidity;

        uint256 reserveBOut = reserveB * _liquidity / totalLiquidity;

        //burn liquidity tokens
        LiquidityToken(liquidityToken).burn(msg.sender, _liquidity);

        totalLiquidity = totalLiquidity - _liquidity; 

        bool success = IERC20(tokenA).transfer(msg.sender, reserveAOut);
        require(success == true, "token A transfer to LP provider failed");
        success = IERC20(tokenB).transfer(msg.sender, reserveBOut);
        require(success == true, "token B transfer to LP provider failed");

        reserveA = reserveA - reserveAOut;
        reserveB = reserveB - reserveBOut;

        emit LPRemoved(_liquidity, reserveAOut, reserveBOut);
    }

    /// @notice Calculates the amount a user will get from a swap
    /// @dev based on the amount of tokens put into the pool, calculates the target token they will receive
    /// @param amountIn the amount of tokens being added to the pool
    /// @param reserveIn the reserve amount of source tokens existing in the pool
    /// @param reserveOut the reserve amount of target tokens in the pool

    function getAmountOut(uint amountIn, uint reserveIn, uint reserveOut) internal pure returns(uint256) {
        // 3% fee
        uint256 amountInWithFee = (amountIn * 97) / 100;
        uint256 amountOut = (reserveOut * amountInWithFee) / (reserveIn + amountInWithFee);
        return amountOut; 
    }

    /// @notice swap tokens A for tokens B
    /// @dev Debits tokenA from the user, and funds proportional token B
    /// @param amountAIn the amount of tokenA added in the swap
    /// @param minBOut the minimum expected ouput of tokenB to avoid slippage

    function swapAForB(uint256 amountAIn, uint256 minBOut) public nonReentrant whenNotPaused() {

        uint256 amountBOut = getAmountOut(amountAIn, reserveA, reserveB);

        require(amountBOut >= minBOut, "There is slippage");

        
        bool success = IERC20(tokenA).transferFrom(msg.sender,address(this), amountAIn);
        require(success, "token A transfer to this contract failed");
        reserveA = reserveA + amountAIn;

        
        success = IERC20(tokenB).transfer(msg.sender, amountBOut);
        require(success, "token B transfer to user failed");
        reserveB = reserveB - amountBOut;

        emit Swapped(amountAIn, amountBOut);
    }

     /// @notice swap tokens B for tokens A
    /// @dev Debits tokenB from the user, and funds proportional token A
    /// @param amountBIn the amount of tokenB added in the swap
    /// @param minAOut the minimum expected ouput of tokenA to avoid slippage

    function swapBForA(uint256 amountBIn, uint256 minAOut) public nonReentrant whenNotPaused() {

        uint256 amountAOut = getAmountOut(amountBIn, reserveB, reserveA);
        require(amountAOut >= minAOut, "There is slippage");

        
        bool success = IERC20(tokenB).transferFrom(msg.sender,address(this), amountBIn);
        require(success, "token B transfer to this contract failed");
        reserveB = reserveB + amountBIn;

        
        success = IERC20(tokenA).transfer(msg.sender, amountAOut);
        require(success, "token A transfer to this contract failed");
        reserveA = reserveA - amountAOut;

        emit Swapped(amountBIn, amountAOut);
    }

    function pause() public onlyRole(PAUSER_ROLE){
        _pause();
    }

    function unpause() public onlyRole(PAUSER_ROLE){
        _unpause();
    }

    //let's merge the time lock here - so only the timelock can upgrade the AMM
    function _authorizeUpgrade(address) internal virtual override onlyRole(DEFAULT_ADMIN_ROLE){}

    function _msgSender() internal view virtual override(ContextUpgradeable) returns (address) {
        return msg.sender;
    }

    function _msgData() internal view virtual override(ContextUpgradeable) returns (bytes calldata) {
        return msg.data;
    }

    function _contextSuffixLength() internal view virtual override(ContextUpgradeable) returns (uint256) {
        return 0;
    }
}