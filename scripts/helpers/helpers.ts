import fs from 'fs';

export function saveAddresses(jsonData: any){
    try{
        const dir = "addresses.json"
        fs.writeFileSync(dir, JSON.stringify(jsonData, null, 2));
    }catch(err){
        console.log("Error saving address", err);
    }
}

export function loadAddresses(){
    try{
        const data = fs.readFileSync("addresses.json", "utf8");
        return JSON.parse(data);
    }catch(err){
        console.log("Error reading address file", err);
        return {}
    }
}


