//SPDX-License-Identifier: MIT

pragma solidity ^0.8.0;

import "@openzeppelin/contracts-upgradeable/token/ERC721/extensions/ERC721URIStorageUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/token/ERC721/extensions/ERC721BurnableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/utils/PausableUpgradeable.sol";
contract CustomNFT is ERC721URIStorageUpgradeable, UUPSUpgradeable, AccessControlUpgradeable, ERC721BurnableUpgradeable, PausableUpgradeable {

    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");
    bytes32 public constant BURNER_ROLE = keccak256("BURNER_ROLE");
    bytes32 public constant PAUSER_ROLE = keccak256("PAUSER_ROLE");

    string public baseURI;
    string public mytokenURI;

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
      _disableInitializers();
    }

    function initialize(address _admin, address _minter, address _burner, string memory _name, string memory _symbol, string memory _tokenURI) external initializer(){
        __ERC721_init(_name, _symbol);
        __AccessControl_init();
        __Pausable_init();
        _grantRole(DEFAULT_ADMIN_ROLE, _admin);
        _grantRole(MINTER_ROLE, _minter);
        _grantRole(BURNER_ROLE, _burner);
        _grantRole(PAUSER_ROLE, _admin);
        mytokenURI = _tokenURI;
    }

    function mint(address to, uint256 tokenId) public onlyRole(MINTER_ROLE) whenNotPaused(){
        _safeMint(to, tokenId);
        _setTokenURI(tokenId, mytokenURI);
    }

    function transferForm(address from, address to, uint256 tokenId) public whenNotPaused(){
        _safeTransfer(from, to, tokenId);
    }

    function setBaseURI(string memory mybaseURI) public onlyRole(DEFAULT_ADMIN_ROLE) whenNotPaused(){
        baseURI = mybaseURI;
    }

    function _baseURI() internal view virtual override returns (string memory) {
        return baseURI;
    }

    function pause() public onlyRole(PAUSER_ROLE) {
        _pause();
    }

    function unpause() public onlyRole(PAUSER_ROLE) {
        _unpause();
    }

    function _authorizeUpgrade(address newImplementation) internal virtual override onlyRole(DEFAULT_ADMIN_ROLE){}

    function tokenURI(uint256 tokenId)public view virtual override(ERC721Upgradeable, ERC721URIStorageUpgradeable) returns (string memory){
        return super.tokenURI(tokenId);
    }
    
    function supportsInterface(bytes4 interfaceId) public view virtual override(AccessControlUpgradeable, ERC721Upgradeable, ERC721URIStorageUpgradeable) returns (bool) {
       return super.supportsInterface(interfaceId);
    }

}