import { ethers, upgrades } from "hardhat";

import {saveAddresses, loadAddresses} from "./helpers/helpers.ts";

async function main() {
  //const currentTimestampInSeconds = Math.round(Date.now() / 1000);
  //const unlockTime = currentTimestampInSeconds + 60;

  //const lockedAmount = ethers.parseEther("0.001");

  const lpToken = await ethers.deployContract("LiquidityToken", ["Liquidity Token",
        "LP"]);

  await lpToken.waitForDeployment();
  const lpTokenAddress = await lpToken.getAddress(); 
  
  console.log(
    `LP token contract deployed at: ${lpTokenAddress}`
  );

  const tokenA = await ethers.deployContract("TokenA");

  await tokenA.waitForDeployment();
  const tokenAaddress = await tokenA.getAddress(); 

  console.log(
    `tokenA address deployed at: ${tokenAaddress}`
  );

  const tokenB = await ethers.deployContract("TokenB");

  await tokenB.waitForDeployment();
  const tokenBaddress = await tokenB.getAddress(); 

  console.log(
    `tokenB address deployed at: ${tokenBaddress}`
  );
  
  const marketMakerFactory = await ethers.getContractFactory("MarketMaker");
  const marketMakerArgs = [
    tokenAaddress, 
    tokenBaddress,
    lpTokenAddress
  ]
  const AMMProxy = await upgrades.deployProxy(marketMakerFactory, marketMakerArgs);
  await AMMProxy.waitForDeployment();
  const AMMaddress = await AMMProxy.getAddress(); 

  console.log(
    `AMM address deployed at: ${AMMaddress}`
  );

  
  const outputData = {
    "lpToken": lpTokenAddress,
    "tokenA": tokenAaddress,
    "tokenB": tokenBaddress,
    "AMM": AMMaddress
  }
  saveAddresses(outputData)
}

// We recommend this pattern to be able to use async/await everywhere
// and properly handle errors.
main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
