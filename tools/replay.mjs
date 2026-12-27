// A second implementation for verification only. Unfold a rectangular
// table into a plane and intersect the straight ray with mirrored targets.
import assert from "node:assert/strict";
import {example, fire, solve} from "../_build/js/release/build/bridge/bridge.js";

const base=JSON.parse(example());
const report=JSON.parse(solve(example()));
assert.equal(report.plan.length,1);
assert.deepEqual(JSON.parse(fire(example(),report.plan[0].angle)),report.replays[0]);
assert.match(JSON.parse(solve("{")).error,/./);
const disc=(x,y,radius)=>({center:{x,y},radius});
const level={...base,rails:["Rect",110,85],radius:5,
  targets:[disc(42,30,4),disc(-37,50,6),disc(-11,-6,2),disc(28,-34,3)],
  launch:{...base.launch,origin:{x:4,y:12},distance:720,bounce_cost:0}};
const source=JSON.stringify(level);
function expected(a,t) {
  const v=Math.cos(a),w=Math.sin(a),r=t.radius+level.radius;
  let first=Infinity;
  // Nine tiles in each direction exceed the range of a 720-unit shot.
  for(let i=-9;i<=9;i++) for(let j=-9;j<=9;j++){
    const x=i*210+(-1)**i*t.center.x-4;
    const y=j*160+(-1)**j*t.center.y-12;
    const p=x*v+y*w,q=x*w-y*v;
    if(p<0 || Math.abs(q)>r)continue;
    const entry=p-Math.sqrt(r*r-q*q);
    if(entry<=level.launch.distance) first=Math.min(first,entry);
  }
  return first;
}
let checked=0;
for(let k=0;k<720;k++){
  const a=(k+0.375)*Math.PI/360;
  const shot=JSON.parse(fire(source,a));
  assert.equal(shot.complete,true);
  const actual=new Map(shot.entries.map(({hit:h})=>[h.target,h.distance]));
  for(const [id,target] of level.targets.entries()){
    const entry=expected(a,target);
    assert.equal(actual.has(id),Number.isFinite(entry));
    if(actual.has(id))assert.ok(Math.abs(actual.get(id)-entry)<1e-7);
    checked++;
  }
}
console.log("Verified",checked,"target/angle pairs against the unfolded table.");
