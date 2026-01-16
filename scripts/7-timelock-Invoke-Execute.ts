import { ethers, upgrades } from "hardhat";
import { ethers as ethersv6 } from "ethers";

async function main() {

  const [signer1, signer2, signer3] = await ethers.getSigners();
  const timeLockContractAddress = "0x5FbDB2315678afecb367f032d93F642f64180aa3";  
  const myTimeLock = await ethers.getContractAt("MyTimeLock", timeLockContractAddress);

  const timeLockCalledContractAddress = "0x9fE46736679d2D9a65F0992F2272dE9f3c7fa6e0";
  const amountInWei = ethers.parseEther("0"); 
  
  const functionSignature = "function incrementNumber()";
  const ABI = [functionSignature];

  const iface = new ethers.Interface(ABI);

  const encodedData = iface.encodeFunctionData("incrementNumber()");

  /*
     address target,
     uint256 value,
     bytes calldata payload,
     bytes32 predecessor,
     bytes32 salt

  */
  const timeLockedCalled = await ethers.getContractAt("TimedLockedCalled", timeLockCalledContractAddress)
  const setTimeLockedAddress = await timeLockedCalled.timelockAddress();
  console.log("the set time locked address is:", setTimeLockedAddress);
  await myTimeLock.connect(signer3).execute(
        timeLockCalledContractAddress,
        amountInWei,
        encodedData,
        ethers.ZeroHash, //bytes32
        ethers.keccak256(ethers.toUtf8Bytes("my-unique-operation-1")), //bytes32
    )

  //check if the number value was incremented
  const newNum = await timeLockedCalled.connect(signer2).getNumber();

  console.log(`execute call completed, the number value is: ${newNum}`);
}

// We recommend this pattern to be able to use async/await everywhere
// and properly handle errors.
main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
