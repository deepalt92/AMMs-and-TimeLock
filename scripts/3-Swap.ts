import { ethers, upgrades } from "hardhat";

import {saveAddresses, loadAddresses} from "./helpers/helpers.ts";

async function main() {
  
  const [signer1, signer2, signer3] = await ethers.getSigners()
  const addresses = loadAddresses();
  const AMMContract = await ethers.getContractAt("MarketMaker", addresses.AMM);

  const tokenAContract = await ethers.getContractAt("TokenA", addresses.tokenA);
  const tokenBContract = await ethers.getContractAt("TokenB", addresses.tokenB);


  console.log(`before swap balance of ${signer2.address} for token A, B: ${await (await tokenAContract).connect(signer1).balanceOf(signer2.address)} ${await (await tokenBContract).connect(signer1).balanceOf(signer2.address)}`)
  await (await AMMContract).connect(signer2).swapAForB(5, 1);
  console.log(`after swap balance of ${signer2.address} for token A, B: ${await (await tokenAContract).connect(signer1).balanceOf(signer2.address)} ${await (await tokenBContract).connect(signer1).balanceOf(signer2.address)}`)


  console.log(`before swap balance of ${signer3.address} for token A, B: ${await (await tokenAContract).connect(signer1).balanceOf(signer3.address)} ${await (await tokenBContract).connect(signer1).balanceOf(signer3.address)}`)

  await (await AMMContract).connect(signer3).swapBForA(5, 1);
  console.log(`after swap balance of ${signer3.address} for token A, B: ${await (await tokenAContract).connect(signer1).balanceOf(signer3.address)} ${await (await tokenBContract).connect(signer1).balanceOf(signer3.address)}`)
}

// We recommend this pattern to be able to use async/await everywhere
// and properly handle errors.
main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
