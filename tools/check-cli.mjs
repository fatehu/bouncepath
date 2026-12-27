import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";

function invoke(args,status) {
  const result=spawnSync(process.execPath,["_build/js/release/build/cmd/check/check.js",...args],
    {encoding:"utf8",maxBuffer:1024*1024});
  assert.equal(result.status,status,result.stdout+result.stderr);
  return result.stdout.trim();
}
const source=invoke(["--example"],0);
const demo=JSON.parse(source);
assert.deepEqual(JSON.parse(invoke([],0)),JSON.parse(invoke([source],0)));
const noReach={...demo,launch:{...demo.launch,distance:0.1}};
assert.deepEqual(JSON.parse(invoke([JSON.stringify(noReach)],1)).missing,[0,1,2]);
assert.match(invoke(["{bad"],2),/Invalid/);
assert.match(invoke(["x","y"],2),/Usage/);
assert.match(invoke([JSON.stringify({...demo,bins:0})],2),/BadResolution/);
console.log("Verified demo interchange and CLI exit statuses 0, 1 and 2.");
