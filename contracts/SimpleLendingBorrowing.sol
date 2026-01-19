//SPDX-License-Identifier: MIT

pragma solidity ^0.8.0;

import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/utils/PausableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/utils/ReentrancyGuardUpgradeable.sol";
import "@openzeppelin/contracts/token/ERC721/IERC721Receiver.sol";

import "./LiquidityToken.sol";

contract LendingBorrowing is IERC721Receiver, UUPSUpgradeable, ReentrancyGuardUpgradeable, AccessControlUpgradeable, PausableUpgradeable {

    address public token;
    address public lpToken;
    address public collateralToken;
    uint256 public totalTokens;
    uint256 public totalLpTokens;
    bool private withdrawLock;

    mapping(address => uint256) public lent;
    mapping(address => uint256) public lentTime;
    mapping(address => uint256) public depositTime;
    mapping(address => uint256) public collateral;


    event Lent(address indexed lender, uint256 indexed amount);
    event Borrowed(address indexed borrower, uint256 indexed amount);
    event DebtPaid(address indexed payer, uint256 indexed amount);
    event Withdrawn(address indexed lender, uint256 indexed lpToken, uint256 indexed amount);

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
         _disableInitializers();
     }

    function initialize(address _token, address _lpToken, address _collateralToken, address _admin) external initializer() {
        __UUPSUpgradeable_init();
        __AccessControl_init();
        __Pausable_init();
        __ReentrancyGuard_init();
        _grantRole(DEFAULT_ADMIN_ROLE, _admin);

        token = _token;
        lpToken = _lpToken;
        collateralToken = _collateralToken;

        totalTokens = 0;
    }

    function mintLpToken(uint256 amount) public onlyRole(DEFAULT_ADMIN_ROLE){
        LiquidityToken(lpToken).mint(address(this), amount * LiquidityToken(lpToken).decimals());
        totalLpTokens += amount;
    }

    function lend(uint256 _amount) public whenNotPaused() nonReentrant() {
        require(IERC20(token).balanceOf(msg.sender) >= _amount, "lender's token balance not sufficient");

        depositTime[msg.sender] = block.timestamp;

        bool success = IERC20(token).transferFrom(msg.sender, address(this), _amount);
        require(success, "transfer of borrowing tokens failed");
        totalTokens += _amount;
        success = IERC20(lpToken).transfer(msg.sender, _amount);
        require(success, "transfer of liquidity tokens to lp provider failed");
        totalLpTokens -= _amount;
        emit Lent(msg.sender, _amount);
    }

    function borrow(uint256 _amount) public whenNotPaused() nonReentrant(){
        require(IERC721(collateralToken).balanceOf(msg.sender) > 0, "no collateral token");
        require(IERC20(token).balanceOf(address(this)) >= _amount, "not sufficient liquidity");

        IERC721(collateralToken).safeTransferFrom(msg.sender, address(this), 1);
       
        collateral[msg.sender] += _amount * 3;
        lent[msg.sender] += _amount;
        lentTime[msg.sender] = block.timestamp;
        bool success = IERC20(token).transfer(msg.sender, _amount);
        require(success, "transfer of tokens failed");
        emit Borrowed(msg.sender, _amount);
    }

    function accrueInterest(uint256 startTime) internal view returns(uint256) {
        return (lent[msg.sender]*(block.timestamp - startTime)* 3)/100;
    }

    function payDebt(uint256 _amount) public whenNotPaused() nonReentrant(){
        require(IERC20(token).balanceOf(msg.sender)>= _amount, "balance not sufficient to pay debt");
        uint256 startTime = lentTime[msg.sender];
        uint256 interest = accrueInterest(startTime);
        lent[msg.sender] += interest;

        bool success = IERC20(token).transferFrom(msg.sender, address(this), _amount);
        require(success, "the debt payment failed");
        totalTokens += _amount;

        IERC721(collateralToken).safeTransferFrom(address(this), msg.sender, 1);
        //require(success, "collateral refund failed");

        if (_amount <= lent[msg.sender]){
            lent[msg.sender] -= _amount;
        } else {
            uint256 difference = _amount - lent[msg.sender];
            lent[msg.sender] = 0;
            IERC20(token).transfer(msg.sender, difference);
            totalTokens -= difference;
        }
        emit DebtPaid(msg.sender, _amount);
    }

    function withdraw() public whenNotPaused() nonReentrant(){
        require(IERC20(lpToken).balanceOf(msg.sender) > 0, "lpTokens not sufficient to withdraw");
        require(!withdrawLock, "the withdraw is locked by admin");
        
        uint256 balance = IERC20(lpToken).balanceOf(msg.sender);

        bool success = IERC20(lpToken).transferFrom(msg.sender, address(this), balance);
        require(success, "borrower lp token transfer failed");

        totalLpTokens += balance;

        uint256 amount = balance + (balance * (block.timestamp - depositTime[msg.sender]) * 3) / 100;

        success = IERC20(token).transfer(msg.sender, amount);
        require(success, "liquidity insufficient to refund balance");

        totalTokens -= amount;
        emit Withdrawn(msg.sender, balance, amount);
    }

    function lockWithdraw() public onlyRole(DEFAULT_ADMIN_ROLE){
        withdrawLock = true;
    }

    function pause() public onlyRole(DEFAULT_ADMIN_ROLE){
        _pause();
    }

    function unpause() public onlyRole(DEFAULT_ADMIN_ROLE){
        _unpause();
    }

    function _authorizeUpgrade(address) internal onlyRole(DEFAULT_ADMIN_ROLE) virtual override {}

    function onERC721Received(
        address operator,
        address from,
        uint256 tokenId,
        bytes calldata data
    ) external pure override returns (bytes4) {
        return IERC721Receiver.onERC721Received.selector;
    }

    uint256[50] private __gap;
}