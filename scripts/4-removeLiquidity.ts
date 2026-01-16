import { ethers, upgrades } from "hardhat";

import {saveAddresses, loadAddresses} from "./helpers/helpers.ts";

async function main() {
  
  const [signer1, signer2, signer3] = await ethers.getSigners()
  const addresses = loadAddresses();

  const AMMContract = await ethers.getContractAt("MarketMaker", addresses.AMM)


  const lpTokenContract = await ethers.getContractAt("LiquidityToken", addresses.lpToken);


  const tokenAContract = await ethers.getContractAt("TokenA", addresses.tokenA);
  const tokenBContract = await ethers.getContractAt("TokenB", addresses.tokenB);


  //signer2's lp, tokenA and tokenB balance before removing liquidity
  console.log("lp token balance before removing liquidity", await lpTokenContract.connect(signer1).balanceOf(signer2.address))  
  console.log("token A and B balance before removing liquidity", await tokenAContract.connect(signer1).balanceOf(signer2.address), await tokenBContract.balanceOf(signer2.address));

  //both will remove 1/4 of their liquidity
  var toRemove = await lpTokenContract.balanceOf(signer2.address);

  await AMMContract.connect(signer2).removeLiquidity(toRemove/4n);
  console.log(`successfully added liquidity from ${signer2.address}`)

  toRemove = await lpTokenContract.balanceOf(signer3.address);
  await AMMContract.connect(signer3).removeLiquidity(toRemove/4n);
  console.log(`successfully added liquidity from ${signer3.address}`)

  //signer 2's balance after removing liquidity
  console.log("lp token balance after removing liquidity", await lpTokenContract.balanceOf(signer2.address))  
  console.log("token A and B balance after removing liquidity", await tokenAContract.balanceOf(signer2.address), await tokenBContract.balanceOf(signer2.address));
}

// We recommend this pattern to be able to use async/await everywhere
// and properly handle errors.
main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
