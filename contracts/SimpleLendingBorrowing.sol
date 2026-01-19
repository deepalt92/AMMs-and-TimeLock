// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/utils/PausableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/utils/ReentrancyGuardUpgradeable.sol";
import "@openzeppelin/contracts/token/ERC721/IERC721Receiver.sol";

import "./LiquidityToken.sol";

/// @title A simple lending and borrowing contract
/// @author Deepal Tennakoon
/// @notice Includes only basic lending, borrowing and interest accumulation logic
/// @dev Audited OpenZeppelin contracts are used whenever possible
contract LendingBorrowing is
    IERC721Receiver,
    UUPSUpgradeable,
    ReentrancyGuardUpgradeable,
    AccessControlUpgradeable,
    PausableUpgradeable
{
    /*//////////////////////////////////////////////////////////////
                            CONSTANTS
    //////////////////////////////////////////////////////////////*/

    uint256 private constant SECONDS_PER_YEAR = 365 days;
    uint256 private constant BPS_DENOMINATOR = 10_000;

    /*//////////////////////////////////////////////////////////////
                        CONFIGURATION ADDRESSES
    //////////////////////////////////////////////////////////////*/

    address public token;
    address public lpToken;
    address public collateralToken;

    /*//////////////////////////////////////////////////////////////
                        GLOBAL ACCOUNTING
    //////////////////////////////////////////////////////////////*/

    uint256 public totalTokens;
    uint256 public totalLpTokens;

    /// @notice Borrow APR expressed in basis points (e.g. 300 = 3% APR)
    uint256 public borrowIndex;

    /// @notice Global borrow index (scaled by 1e18)
    uint256 public globalBorrowIndex;

    /// @notice Last timestamp when global index was updated
    uint256 public lastAccrualTime;

    bool private withdrawLock;

    /*//////////////////////////////////////////////////////////////
                        USER ACCOUNTING
    //////////////////////////////////////////////////////////////*/

    mapping(address => uint256) public lent;

    /// @notice Tracks the global borrow index at the time of last borrower interaction
    mapping(address => uint256) public userBorrowIndex;

    mapping(address => uint256) public depositTime;
    mapping(address => uint256) public borrowerCollateral;

    /*//////////////////////////////////////////////////////////////
                                EVENTS
    //////////////////////////////////////////////////////////////*/

    event Lent(address indexed lender, uint256 indexed amount);
    event Borrowed(address indexed borrower, uint256 indexed amount);
    event DebtPaid(address indexed payer, uint256 indexed amount);
    event Withdrawn(address indexed lender, uint256 indexed lpToken, uint256 indexed amount);
    event BorrowerIndexSet(uint256 indexed prev, uint256 indexed curr);

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }

    function initialize(
        address _token,
        address _lpToken,
        address _collateralToken,
        address _admin
    ) external initializer {
        __UUPSUpgradeable_init();
        __AccessControl_init();
        __Pausable_init();
        __ReentrancyGuard_init();

        _grantRole(DEFAULT_ADMIN_ROLE, _admin);

        token = _token;
        lpToken = _lpToken;
        collateralToken = _collateralToken;

        borrowIndex = 300; // 3% APR
        globalBorrowIndex = 1e18;
        lastAccrualTime = block.timestamp;
    }

    function setBorrowerIndex(uint256 _value)
        public
        onlyRole(DEFAULT_ADMIN_ROLE)
    {
        uint256 prev = borrowIndex;
        borrowIndex = _value;
        emit BorrowerIndexSet(prev, borrowIndex);
    }

    function mintLpToken(uint256 amount)
        public
        onlyRole(DEFAULT_ADMIN_ROLE)
    {
        LiquidityToken(lpToken).mint(
            address(this),
            amount * LiquidityToken(lpToken).decimals()
        );
        totalLpTokens += amount;
    }

    function lend(uint256 _amount)
        public
        whenNotPaused
        nonReentrant
    {
        require(
            IERC20(token).balanceOf(msg.sender) >= _amount,
            "lender's token balance not sufficient"
        );

        depositTime[msg.sender] = block.timestamp;

        bool success =
            IERC20(token).transferFrom(msg.sender, address(this), _amount);
        require(success, "transfer of borrowing tokens failed");

        totalTokens += _amount;

        success = IERC20(lpToken).transfer(msg.sender, _amount);
        require(success, "transfer of liquidity tokens failed");

        totalLpTokens -= _amount;

        emit Lent(msg.sender, _amount);
    }

    function borrow(uint256 _amount, uint256 _tokenId)
        public
        whenNotPaused
        nonReentrant
    {
        require(
            IERC721(collateralToken).balanceOf(msg.sender) > 0,
            "no collateral token"
        );
        require(
            IERC20(token).balanceOf(address(this)) >= _amount,
            "not sufficient liquidity"
        );

        _accrueGlobalInterest();

        IERC721(collateralToken).safeTransferFrom(
            msg.sender,
            address(this),
            _tokenId
        );

        borrowerCollateral[msg.sender] = _tokenId;

        // Update user's debt with current global index
        lent[msg.sender] = _getBorrowBalance(msg.sender) + _amount;
        userBorrowIndex[msg.sender] = globalBorrowIndex;

        bool success = IERC20(token).transfer(msg.sender, _amount);
        require(success, "transfer of tokens failed");

        emit Borrowed(msg.sender, _amount);
    }

    function _accrueGlobalInterest() internal {
        uint256 timeElapsed = block.timestamp - lastAccrualTime;
        if (timeElapsed > 0) {
            globalBorrowIndex =
                (globalBorrowIndex *
                    (1e18 + (borrowIndex * timeElapsed * 1e18) / (SECONDS_PER_YEAR * BPS_DENOMINATOR))) / 1e18;
            lastAccrualTime = block.timestamp;
        }
    }

    function _getBorrowBalance(address borrower) internal view returns (uint256) {
        if (lent[borrower] == 0) return 0;
        return (lent[borrower] * globalBorrowIndex) / userBorrowIndex[borrower];
    }

    function payDebt(uint256 _amount)
        public
        whenNotPaused
        nonReentrant
    {
        require(
            IERC20(token).balanceOf(msg.sender) >= _amount,
            "balance not sufficient to pay debt"
        );

        _accrueGlobalInterest();

        uint256 currentDebt = _getBorrowBalance(msg.sender);
        lent[msg.sender] = currentDebt;

        bool success =
            IERC20(token).transferFrom(msg.sender, address(this), _amount);
        require(success, "the debt payment failed");

        totalTokens += _amount;

        IERC721(collateralToken).safeTransferFrom(
            address(this),
            msg.sender,
            borrowerCollateral[msg.sender]
        );

        if (_amount <= lent[msg.sender]) {
            lent[msg.sender] -= _amount;
        } else {
            uint256 difference = _amount - lent[msg.sender];
            lent[msg.sender] = 0;

            IERC20(token).transfer(msg.sender, difference);
            totalTokens -= difference;
        }

        userBorrowIndex[msg.sender] = globalBorrowIndex;

        emit DebtPaid(msg.sender, _amount);
    }

    function withdraw()
        public
        whenNotPaused
        nonReentrant
    {
        require(
            IERC20(lpToken).balanceOf(msg.sender) > 0,
            "lpTokens not sufficient to withdraw"
        );
        require(!withdrawLock, "the withdraw is locked by admin");

        uint256 balance = IERC20(lpToken).balanceOf(msg.sender);

        bool success =
            IERC20(lpToken).transferFrom(msg.sender, address(this), balance);
        require(success, "lp token transfer failed");

        totalLpTokens += balance;

        uint256 timeElapsed =
            block.timestamp - depositTime[msg.sender];

        uint256 interest =
            (balance * borrowIndex * timeElapsed) /
            (SECONDS_PER_YEAR * BPS_DENOMINATOR);

        uint256 amount = balance + interest;

        success = IERC20(token).transfer(msg.sender, amount);
        require(success, "liquidity insufficient to refund balance");

        totalTokens -= amount;

        emit Withdrawn(msg.sender, balance, amount);
    }

    function lockWithdraw()
        public
        onlyRole(DEFAULT_ADMIN_ROLE)
    {
        withdrawLock = true;
    }

    function pause()
        public
        onlyRole(DEFAULT_ADMIN_ROLE)
    {
        _pause();
    }

    function unpause()
        public
        onlyRole(DEFAULT_ADMIN_ROLE)
    {
        _unpause();
    }

    function _authorizeUpgrade(address)
        internal
        override
        onlyRole(DEFAULT_ADMIN_ROLE)
    {}

    function onERC721Received(
        address,
        address,
        uint256,
        bytes calldata
    ) external pure override returns (bytes4) {
        return IERC721Receiver.onERC721Received.selector;
    }

    uint256[50] private __gap;
}
