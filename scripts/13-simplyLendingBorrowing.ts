import { ethers, upgrades } from "hardhat";

import { LendingBorrowing } from "../typechain-types";

async function main() {

    const [signer1, signer2, signer3] = await ethers.getSigners();

    const tokenA = (await ethers.deployContract("TokenA", signer1));
    const tokenAaddress = await tokenA.getAddress();


    const lpToken = (await ethers.deployContract("LiquidityToken", ["Liquidity Token", "LT"], signer1));
    const lpTokenAddress = await lpToken.getAddress();


    const collateralToken = (await ethers.deployContract("CollateralToken", ["ipfs://QmQ5vEg9aUVCiiHirSGCqwCpDxVxqSued7uzsfhvznPYhh"], signer1));

    const collateralTokenAddress = await collateralToken.getAddress();

    const lendingBorrowingFactory = await ethers.getContractFactory("LendingBorrowing");

    // address _token, address _lpToken, address _admin
    const lendingBorrowing = await upgrades.deployProxy(lendingBorrowingFactory, [tokenAaddress, lpTokenAddress, collateralTokenAddress, signer1.address]);
   
    const lendingBorrowingAddress = await lendingBorrowing.getAddress();

    console.log(`token A, lp token, and lending borrowing contract: ${tokenAaddress}, ${lpTokenAddress}, ${lendingBorrowingAddress}`);

    //provide minter role to lending borrowing contract
    const minterRole: string = await lpToken.MINTER_ROLE();
    console.log("the minter role string:", minterRole);
    
    await lpToken.connect(signer1).grantRole(minterRole, lendingBorrowingAddress);

    await lendingBorrowing.mintLpToken(10000);

    console.log("minting complete");

    //mint lender tokenAs
    await tokenA.connect(signer1).mint(signer2.address, 10000);
    await tokenA.connect(signer1).mint(signer1.address, 1000);

    console.log("minting succeeded");

    console.log(`token A balance of lender now: ${await tokenA.balanceOf(signer2.address)}`)

    //approve the lendingBorrowing contract to spend tokenA

    await tokenA.connect(signer1).approve(lendingBorrowingAddress, 1000);

    console.log("approval provided");

    await lendingBorrowing.connect(signer1).lend(1000);

    console.log("lending completed for signer1");


    await tokenA.connect(signer2).approve(lendingBorrowingAddress, 1000);

    console.log("approval provided");

    await lendingBorrowing.connect(signer2).lend(1000);

    console.log("lending completed for signer2");

    //borrower borrows:

    //mint collateral to borrower
    await collateralToken.connect(signer1).mint(signer3.address, 1);
    console.log("minting complete for the borrower", await collateralToken.balanceOf(signer3.address));

    //approve the lender contract

    await collateralToken.connect(signer3).approve(lendingBorrowingAddress as string, 1);
    await lendingBorrowing.connect(signer3).borrow(100, 1);

    console.log("borrowing requested!");

    await sleep(60000);

    //approve to pull funds back
    await tokenA.connect(signer3).approve(lendingBorrowingAddress, 100);
    //pay debt

    await lendingBorrowing.connect(signer3).payDebt(100);

    console.log("debt payment complete");

    const availableLpTokens = await lpToken.balanceOf(signer2.address);
    console.log("available lp tokens for lender", availableLpTokens);
    //------------lender withdraws
    //approve to pull lp tokens.
    await lpToken.connect(signer2).approve(lendingBorrowingAddress, Number(availableLpTokens));

    await lendingBorrowing.connect(signer2).withdraw();

    console.log("lender withdraw complete");

    console.log(`token A balance of lender now: ${await tokenA.balanceOf(signer2.address)}`)
}

function sleep(ms: number): Promise<void> {
  return new Promise(resolve => setTimeout(resolve, ms));
}


main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
