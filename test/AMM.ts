import {
  time,
  loadFixture,
} from "@nomicfoundation/hardhat-toolbox/network-helpers";
import { anyValue } from "@nomicfoundation/hardhat-chai-matchers/withArgs";
import { expect } from "chai";
import { ethers, upgrades } from "hardhat";
import {MarketMaker, LiquidityToken, TokenA, TokenB} from "../typechain-types";

describe("MarketMaker", function () {
  var lpToken: LiquidityToken;
  var tokenA: TokenA;
  var tokenB: TokenB;
  var AMMProxy: MarketMaker;
  var signer1: any;
  var signer2: any;
  var signer3: any;
  before(async function () {
       [signer1, signer2, signer3] = await ethers.getSigners();
       lpToken = await ethers.deployContract("LiquidityToken", ["Liquidity Token",
            "LP"], signer1);
    
      await lpToken.waitForDeployment();
      const lpTokenAddress = await lpToken.getAddress(); 
      
      console.log(
        `LP token contract deployed at: ${lpTokenAddress}`
      );
    
      tokenA = await ethers.deployContract("TokenA", signer1);
    
      await tokenA.waitForDeployment();
      const tokenAaddress = await tokenA.getAddress(); 
    
      console.log(
        `tokenA address deployed at: ${tokenAaddress}`
      );
    
      tokenB = await ethers.deployContract("TokenB", signer1);
    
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
      AMMProxy = (await upgrades.deployProxy(marketMakerFactory, marketMakerArgs)).connect(signer1);
      await AMMProxy.waitForDeployment();
      const AMMaddress = await AMMProxy.getAddress(); 
      console.log(`The deployed addresses are: LP - ${lpTokenAddress}, tokenA - ${tokenAaddress}, tokenB - ${tokenBaddress}, AMMProxy - ${AMMaddress}`);

       var tokenAContract= (await ethers.getContractAt("TokenA", tokenAaddress)).connect(signer1)
  
      await tokenAContract.mint(signer2.address, 10000);
      console.log(`successfully minted tokenA to ${signer2.address}`);


      var tokenBContract= (await ethers.getContractAt("TokenB", tokenBaddress)).connect(signer1)
      
      await tokenBContract.mint(signer2.address, 10000);
      console.log(`successfully minted tokenB to ${signer2.address}`);

      await tokenAContract.mint(signer3.address, 10000);
      console.log(`successfully minted tokenA to ${signer3.address}`);

      await tokenBContract.mint(signer3.address, 10000);
      console.log(`successfully minted tokenB to ${signer3.address}`);


      /////////////////////////approve//////////////////////////////

      await tokenAContract.connect(signer2).approve(AMMaddress, 1000000);
      await tokenBContract.connect(signer2).approve(AMMaddress, 1000000);

      await tokenAContract.connect(signer3).approve(AMMaddress, 1000000);
      await tokenBContract.connect(signer3).approve(AMMaddress, 1000000);
    

      console.log("approve completed!");
      //provide minter and burner role to AMM contract
      const lpTokenContract = (await ethers.getContractAt("LiquidityToken", lpTokenAddress)).connect(signer1);
      

      const MINTER_ROLE = ethers.keccak256(ethers.toUtf8Bytes("MINTER_ROLE"));
      const BURNER_ROLE = ethers.keccak256(ethers.toUtf8Bytes("BURNER_ROLE"));
      await lpTokenContract.grantRole(MINTER_ROLE, AMMaddress);
      await lpTokenContract.grantRole(BURNER_ROLE, AMMaddress);
      console.log("grant roles completed!");
   })

  describe("adding liquidity functionality", function () {
    it("added liquidiity should not be zero", async function () {
      await expect(AMMProxy.connect(signer2).addLiquidity(0, 0)).to.be.revertedWith('amount is zero');
    });
     it("first lp tokens should be sqrt(amountA*amountB)", async function () {
      const amountA = 10
      const amountB = 10
      const beforeBalance = await lpToken.balanceOf(signer2)
      await AMMProxy.connect(signer2).addLiquidity(amountA, amountB);
      const afterBalance = await lpToken.balanceOf(signer2);
      const difference = (afterBalance - beforeBalance);
      await expect(difference*difference).to.be.eq(amountA*amountB);
    });
    it("subsequent lp tokens must be proportional to the reserve proportion", async function () {
      const amountA = 10;
      const amountB = 10;
      var reserveA = 0;
      var reserveB = 0;
      const beforeBalance = await lpToken.balanceOf(signer2)
      await AMMProxy.connect(signer2).addLiquidity(amountA, amountB);
      const afterBalance = await lpToken.balanceOf(signer2.address);
      reserveA = reserveA + amountA;
      reserveB = reserveB + amountB;
      const totalLiquidity = Number(afterBalance - beforeBalance);
      
      await AMMProxy.connect(signer3).addLiquidity(amountA, amountB);
      var liquidityAmount = 0;
      if (amountA * totalLiquidity / reserveA <=  amountB * totalLiquidity / reserveB){
        liquidityAmount = amountA * totalLiquidity / reserveA;
      }else{
        liquidityAmount = amountB * totalLiquidity / reserveB;
      }
      const LPbalance= await lpToken.balanceOf(signer3.address);

      await expect(liquidityAmount).to.be.eq(Number(LPbalance));
    });
  })
});
