import { ethers, upgrades } from "hardhat";

async function main() {

    const [signer1, signer2, signer3] = await ethers.getSigners();

    const nftProxy = await ethers.getContractAt("CustomNFT", "0xFC7F7A9D0073C96Bfe8662586a52964b5C543265")

    const output = await nftProxy.connect(signer2).mint(signer3.address, 2);
    console.log(output);
    const balance = await nftProxy.connect(signer3).balanceOf(signer3.address);
    console.log(`nft balance of ${signer3.address} is ${balance}`);

}

// We recommend this pattern to be able to use async/await everywhere
// and properly handle errors.
main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});