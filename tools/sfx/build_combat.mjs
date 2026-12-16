/** Run after build_sfx.mjs. Source recordings stay unchanged. */
import {readFileSync, writeFileSync, mkdirSync} from "node:fs";
const dir = new URL("../../godot/assets/sfx/", import.meta.url);
const rate = 44100, frames = s => Math.round(s * rate);
let seed = 17371;
function random() {
  seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0;
  return seed / 4294967296;
}
function sample(name) {
  const b = readFileSync(new URL(name+".wav",dir));
  const stride = b.readUInt16LE(22)*2, start = b.indexOf("data")+8;
  if (b.readUInt32LE(24)!==rate || b.readUInt16LE(34)!==16) throw Error(name);
  return Float32Array.from({length:(b.length-start)/stride},(_,i)=>b.readInt16LE(start+i*stride)/32768);
}
const air = sample("sword"), fist = sample("punch"), bronze = sample("wave_start"), tap = sample("drop");
function wav(channels) {
  const size = channels[0].length*4, b = Buffer.alloc(44+size);
  b.write("RIFF"); b.writeUInt32LE(size+36,4); b.write("WAVEfmt ",8);
  b.writeUInt32LE(16,16); b.writeUInt16LE(1,20); b.writeUInt16LE(2,22);
  b.writeUInt32LE(rate,24); b.writeUInt32LE(rate*4,28); b.writeUInt16LE(4,32);
  b.writeUInt16LE(16,34); b.write("data",36); b.writeUInt32LE(size,40);
  channels.forEach((ch,k)=>ch.forEach((v,i)=>{
    if (!Number.isFinite(v) || Math.abs(v)>=1) throw Error("Invalid mix");
    b.writeInt16LE(Math.round(v*32767),44+4*i+2*k);
  }));
  return b;
}
function render(kind, big, duration) {
  const mix = [new Float64Array(frames(duration)), new Float64Array(frames(duration))];
  function layer(start,len,amp,pan,fn,attack=.001) {
    const offset=frames(start);
    for(let i=0;i<frames(len) && offset+i<mix[0].length;i++){
      const t=i/rate, value=amp*fn(t)*Math.min(1,t/attack,(len-t)/.014);
      mix[0][offset+i]+=value*Math.sqrt(1-pan);
      mix[1][offset+i]+=value*Math.sqrt(1+pan);
    }
  }
  function play(src,start,speed,amp,pan=0,skip=0,len=1) {
    layer(start,Math.min(len,(src.length/rate-skip)/speed),amp,pan,t=>{
      const x=(skip+t*speed)*rate, j=Math.floor(x);
      return src[j]+((src[j+1]??0)-src[j])*(x-j);
    });
  }
  // Filtered transients, moving air and distant low-frequency rumble.
  function burst(start,len,hz,amp,pan=0,attack=.001) {
    let low=0, base=0;
    const a=1-Math.exp(-6.283*hz/rate), b=1-Math.exp(-6.283*hz*.24/rate);
    layer(start,len,amp,pan,t=>{
      low+=a*(2*random()-1-low); base+=b*(low-base);
      return (low-base)*Math.exp(-3*t/len);
    },attack);
  }
  function ring(start,hz,len,amp,pan=0) {
    layer(start,len,amp,pan,t=>Math.sin(Math.PI*2*hz*t)*Math.exp(-5*t/len),.002);
  }
  function impact(start,speed,gain) {
    play(fist,start,speed,gain,0,.079,.32);
    burst(start,.096,1700,.32*gain);
    layer(start,.29,.22*gain,0,t=>Math.sin(6.283*(55*t+1.45*(1-Math.exp(-48*t))))*Math.exp(-16*t));
  }
  if(kind==="the"){
    impact(.003,big?.76:1.03,1);
    play(air,0,.71,.25);
    if(big){
      burst(.035,.93,155,1.65,0,.034);
      for(let i=0;i<17;i++) play(tap,.07+random()*.36,.78+random()*1.6,.04+random()*.13,random()-.5);
    }
  } else if(kind==="kiem" || kind==="blade"){
    const sweep=kind==="blade";
    for(let j=0;j<(big?4:1);j++){
      const t=j*.082, pan=big?(j-1.5)*.32:0;
      play(air,t,(sweep?1.12:1.35)+.14*j,.85,pan);
      const strike=t+(sweep?.085:.026);
      burst(strike,.115,6700,.3,pan);
      play(bronze,strike,1.71+.13*j,.25,pan,0,.31);
      for(const [hz,gain] of [[837,.095],[1889,.076],[3108,.043],[4780,.019]])
        ring(strike,hz*(1+.036*j),big?.64:.3,gain,pan);
      if(!sweep) play(tap,strike,1.17,.53,pan);
    }
    if(big) impact(.245,.83,.76);
  } else if(kind==="loi" || kind==="arc"){
    const arc=kind==="arc";
    burst(0,.075,8300,.56);
    for(let i=0;i<(big?31:9);i++)
      burst(random()*(big?.32:.12),.009+random()*.037,1500+random()*6200,.25+random()*.52,random()-.5,.0003);
    if(!arc) impact(.012,big?.66:1.25,.86);
    burst(.013,big?1.33:.25,250,big?2.7:1.2,0,.013);
    if(big) for(let i=0;i<7;i++) burst(.08+i*.106,.72,92+random()*90,1.8-i*.15,random()-.5,.06);
  } else {
    // Liquid droplets with rising resonances and a soft bronze tail.
    play(air,0,.68,.29);
    play(bronze,.008,1.38,.19,0,.035,big?1.15:.36);
    for(let j=0;j<(big?12:3);j++){
      const t=j*(big?.063:.043), hz=490+random()*610, pan=random()-.5;
      layer(t,.112,.18/(1+j*.15),pan,x=>Math.sin(6.283*hz*(x+4*x*x))*Math.exp(-57*x));
      burst(t,.057,3900,.088,pan);
    }
    for(const [i,hz] of (big?[587,880,1174,1760]:[880,1319]).entries())
      ring(i*.094,hz,big?1.15:.39,.074);
    if(big) burst(.03,1.22,920,.22,0,.21);
  }
  // Stereo early reflections, gentle saturation, reserve space for other voices.
  let peak=0;
  mix.forEach((ch,k)=>{
    const lag=frames(k?.047:.034);
    for(let i=0;i<ch.length;i++){
      if(i>=lag) ch[i]+=ch[i-lag]*(big?.29:.15);
      ch[i]=Math.tanh(ch[i]*1.6)*Math.min(1,(ch.length-1-i)/frames(.06));
      peak=Math.max(peak,Math.abs(ch[i]));
    }
  });
  if(peak<.01) throw Error(kind);
  return mix.map(ch=>ch.map(x=>x*(big?.64:.45)/peak));
}
const demo=[[],[]];
for(const kind of ["the","kiem","loi","dan","blade","arc","dew"]){
  const extra=["blade","arc","dew"].includes(kind);
  for(const big of extra?[false]:[false,true]){
    const name=extra?kind:(big?"ult_":"hit_")+kind;
    const channels=render(kind,big,big?1.6:.54);
    writeFileSync(new URL(name+".wav",dir),wav(channels));
    if(!extra) channels.forEach((ch,k)=>{
      for(const x of ch) demo[k].push(x);
      demo[k].push(...new Array(frames(big?.48:.18)).fill(0));
    });
  }
}
const output=new URL("../../output/",import.meta.url);
mkdirSync(output,{recursive:true});
writeFileSync(new URL("combat-preview.wav",output),wav(demo));
