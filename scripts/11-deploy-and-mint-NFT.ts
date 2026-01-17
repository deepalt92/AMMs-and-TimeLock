import { ethers, upgrades } from "hardhat";

async function main() {

    const [signer1, signer2, signer3] = await ethers.getSigners();

    const nftFactory = await ethers.getContractFactory("CustomNFT");

    //(address _admin, address _minter, address _burner, string memory _name, string memory _symbol, string memory _tokenURI)
    const constructorArgs = [
        signer1.address,
        signer2.address,
        signer3.address,
        "Deepal",
        "DT",
        "ipfs://QmQ5vEg9aUVCiiHirSGCqwCpDxVxqSued7uzsfhvznPYhh"
    ]

    const nftProxy = await upgrades.deployProxy(nftFactory, constructorArgs);

    await nftProxy.waitForDeployment();

    const nftAddress = await nftProxy.getAddress()

    console.log(`The NFT address is: ${nftAddress}`);

    await nftProxy.connect(signer2).mint(signer3.address, 1);

    const balance = await nftProxy.balanceOf(signer3.address);
    console.log(`nft balance of ${signer3.address} is ${balance}`);

}

// We recommend this pattern to be able to use async/await everywhere
// and properly handle errors.
main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});