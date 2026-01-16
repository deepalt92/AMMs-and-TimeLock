import { ethers, upgrades } from "hardhat";
import { TokenA } from "../typechain-types/contracts/TokenA.ts";
import { TokenB } from "../typechain-types/contracts/TokenB.ts";
import { saveAddresses, loadAddresses } from "./helpers/helpers.ts";

async function main() {
  
  const [signer1, signer2, signer3] = await ethers.getSigners()
  const addresses = loadAddresses();

  var tokenAContract= (await ethers.getContractAt("TokenA", addresses.tokenA)).connect(signer1)
  
  await tokenAContract.mint(signer2.address, 10000);
  console.log(`successfully minted tokenA to ${signer2.address}`);


  var tokenBContract= (await ethers.getContractAt("TokenB", addresses.tokenB)).connect(signer1)
  
  await tokenBContract.mint(signer2.address, 10000);
  console.log(`successfully minted tokenB to ${signer2.address}`);

  //////////////////////////////////////////////////////////////////////

  await tokenAContract.mint(signer3.address, 10000);
  console.log(`successfully minted tokenA to ${signer3.address}`);

  await tokenBContract.mint(signer3.address, 10000);
  console.log(`successfully minted tokenB to ${signer3.address}`);


  /////////////////////////approve//////////////////////////////

  await tokenAContract.connect(signer2).approve(addresses.AMM, 1000000);
  await tokenBContract.connect(signer2).approve(addresses.AMM, 1000000);

  await tokenAContract.connect(signer3).approve(addresses.AMM, 1000000);
  await tokenBContract.connect(signer3).approve(addresses.AMM, 1000000);
 

  console.log("approve completed!");
  //provide minter and burner role to AMM contract
  const lpTokenContract = (await ethers.getContractAt("LiquidityToken", addresses.lpToken)).connect(signer1);
  

  const MINTER_ROLE = ethers.keccak256(ethers.toUtf8Bytes("MINTER_ROLE"));
  const BURNER_ROLE = ethers.keccak256(ethers.toUtf8Bytes("BURNER_ROLE"));
  await lpTokenContract.grantRole(MINTER_ROLE, addresses.AMM);
  await lpTokenContract.grantRole(BURNER_ROLE, addresses.AMM);
  console.log("grant roles completed!");
}

// We recommend this pattern to be able to use async/await everywhere
// and properly handle errors.
main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
