import fs from 'fs';
const pinataSDK = require('@pinata/sdk');

async function start(){
    const pinata = new pinataSDK({ pinataJWTKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1c2VySW5mb3JtYXRpb24iOnsiaWQiOiI5YzQ3NGE1Zi1iNTUwLTQwMWUtYmE0Ny01YjY4ZjI4YTU3MTciLCJlbWFpbCI6ImRlZXBhbC50ZW5uYWtvb25AZ21haWwuY29tIiwiZW1haWxfdmVyaWZpZWQiOnRydWUsInBpbl9wb2xpY3kiOnsicmVnaW9ucyI6W3siZGVzaXJlZFJlcGxpY2F0aW9uQ291bnQiOjEsImlkIjoiRlJBMSJ9LHsiZGVzaXJlZFJlcGxpY2F0aW9uQ291bnQiOjEsImlkIjoiTllDMSJ9XSwidmVyc2lvbiI6MX0sIm1mYV9lbmFibGVkIjpmYWxzZSwic3RhdHVzIjoiQUNUSVZFIn0sImF1dGhlbnRpY2F0aW9uVHlwZSI6InNjb3BlZEtleSIsInNjb3BlZEtleUtleSI6IjFmZmFmOTJiNGExMGIzYWYyNmFjIiwic2NvcGVkS2V5U2VjcmV0IjoiNmQ4ZDJlNjg3ZTAyOTQ2ZWZhY2NhYmY3ODkzN2UxNTJjY2FlOWQxZmNjODc2NDkwZDViZWQwMTEwMDAwMzIwYSIsImV4cCI6MTgwMDE0OTg3NH0.Yj8GZ1g0dVACJnxJr4qvNE11sQUwFx6KF5Nggj3XdXA'});

    const metadata = {
        name: "TestImage",
        description: "My first NFT",
        image: "ipfs://QmP2isw4CCP3Zn2EZSovW5CXbSAqLvYUUrQzuEFhSfDHYe"
    };


    const options = {
        pinataMetadata: {
            name: "TestImageMetaData",
        },
        pinataOptions: {
            cidVersion: 0
        }
    };
    const res = await pinata.pinJSONToIPFS(metadata, options);
    console.log(res);
}


// We recommend this pattern to be able to use async/await everywhere
// and properly handle errors.
start().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});


