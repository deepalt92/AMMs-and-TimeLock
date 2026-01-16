import { ethers, upgrades } from "hardhat";

import {saveAddresses, loadAddresses} from "./helpers/helpers.ts";

async function main() {
  
  const [signer1, signer2, signer3] = await ethers.getSigners()
  const addresses = loadAddresses();


  const AMMContract = await ethers.getContractAt("MarketMaker", addresses.AMM);
  await (await AMMContract).connect(signer2).addLiquidity(100, 100);
  console.log(`successfully added liquidity from ${signer2.address}`)

  await (await AMMContract).connect(signer3).addLiquidity(50, 50);
  console.log(`successfully added liquidity from ${signer3.address}`)
}

// We recommend this pattern to be able to use async/await everywhere
// and properly handle errors.
main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
