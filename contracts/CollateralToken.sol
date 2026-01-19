//SPDX-License-Identifier: MIT

pragma solidity ^0.8.0;

import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";

contract CollateralToken is ERC721URIStorage, AccessControl {
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");
    bytes32 public constant BURNER_ROLE = keccak256("BURNER_ROLE");

    string mytokenURI;

    constructor(string memory _tokenURI) ERC721("Collateral", "CT"){
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(MINTER_ROLE, msg.sender);
        _grantRole(BURNER_ROLE, msg.sender);
        mytokenURI = _tokenURI;
    }

    function mint(address account, uint256 tokenId) public onlyRole(MINTER_ROLE){
        _safeMint(account, tokenId);
        _setTokenURI(tokenId, mytokenURI);
    }

    function burn(uint256 tokenId) public onlyRole(BURNER_ROLE){
        _burn(tokenId);
    }

     function supportsInterface(bytes4 interfaceId) public view virtual override(ERC721URIStorage, AccessControl) returns (bool) {
        return super.supportsInterface(interfaceId);
     }
}