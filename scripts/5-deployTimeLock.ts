import { ethers, upgrades } from "hardhat";

async function main() {

  const [signer1, signer2, signer3] = await ethers.getSigners();

  const minDelay = 30;
  const proposers = [signer1.address, signer2.address];
  const executor = [signer3.address];
  const admin = signer1.address;
  const timeLockContract = await ethers.deployContract("MyTimeLock", [minDelay, proposers, executor, admin], signer1);
  await timeLockContract.waitForDeployment();
  const timeLockContractAddress = await timeLockContract.getAddress(); 
  
  console.log(
    `Timelock contract deployed at: ${timeLockContractAddress}`
  );

  const constructorArgs = [
    timeLockContractAddress,
    signer1.address
  ]
  const timeLockCalledFactory = await ethers.getContractFactory("TimedLockedCalled");
  const timeLockCalled = (await upgrades.deployProxy(timeLockCalledFactory, constructorArgs)).connect(signer1);
  await timeLockCalled.waitForDeployment();
  const timeLockCalledAddress = await timeLockCalled.getAddress(); 
  console.log(
    `Timelock called deployed at: ${timeLockCalledAddress}`
  );

}

// We recommend this pattern to be able to use async/await everywhere
// and properly handle errors.
main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
