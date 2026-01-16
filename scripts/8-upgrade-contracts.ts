import { ethers, upgrades } from "hardhat";

import {saveAddresses, loadAddresses} from "./helpers/helpers.ts";

async function main() {
  
    const [signer1, signer2, signer3] = await ethers.getSigners();

    //const timeLockedImplementation = await ethers.deployContract("TimedLockedCalled", signer1);
    const timeLockedCalledFactory = await ethers.getContractFactory("TimedLockedCalled");
    const proxyContractAddress = "0xCf7Ed3AccA5a467e9e704C703E8D87F634fB0Fc9";
    upgrades.upgradeProxy(proxyContractAddress, timeLockedCalledFactory)
}

// We recommend this pattern to be able to use async/await everywhere
// and properly handle errors.
main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
