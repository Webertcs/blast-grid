// Offline PCM generator. No sample packs or dependencies.
const fs = require('fs')
const dir = '.godot/qa/biogenesis41/pcm/'
fs.mkdirSync(dir,{recursive:true})
const rate=32000, tau=2*Math.PI, {sin,exp,tanh,pow,floor}=Math
let seed=41376
const noise=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/2147483648-1)
const hz=m=>440*pow(2,(m-69)/12)
function render(name,seconds,fn,drive=1.3) {
  const n=Math.round(seconds*rate), buf=Buffer.alloc(n*2)
  let dc=0, rms=0
  for(let i=0;i<n;i++){
    const x=fn(i/rate,i)
    dc+=.0027*(x-dc)
    const v=.94*tanh((x-dc)*drive)*Math.min(1,i/32,(n-i)/100)
    rms+=v*v
    buf.writeInt16LE(Math.round(v*32767),2*i)
  }
  fs.writeFileSync(dir+name+'.raw',buf)
  console.log(name,seconds,10*Math.log10(rms/n))
}
// Inharmonic modes of a struck plate, with short high frequency decay.
function steel(t,f){
  const p=tau*t*f
  return (sin(p)+.7*sin(p*1.592)*exp(-11*t)+.44*sin(p*2.74)+.29*sin(p*4.183)*exp(-33*t))*.38
}
const drums=t=>sin(tau*(47*t+2.38*(1-exp(-55*t))))*exp(-10*t)
function song(level){
  const tick=15/[128,144,168][level], len=tick*256
  const riff=[[0,0,12,0,7,0,0,3,0,0,10,12,0,7,3,0],[0,12,0,3,0,7,12,0,0,0,15,12,0,10,7,3],[0,0,12,0,3,7,0,12,0,19,15,12,0,7,3,10]][level]
  const roots=[[26,26,22,25,26,29,22,24,26,26,31,29,22,24,25,25],[24,24,25,20,24,27,23,23,24,20,25,27,24,31,25,23],[26,27,26,24,22,22,25,25,26,33,22,27,26,24,22,25]][level]
  const sends=new Float32Array(Math.round(tick*3*rate))
  let lp=0,last=0,echo=0,body=0,sub=0
  render(['breach','predator','nightmare'][level],len,(t,i)=>{
    const index=floor(t/tick), k=index%16, bar=index>>4, root=roots[bar]
    const u=t-index*tick, b=k*tick+u, q=t%(4*tick)
    const n=noise(), hi=n-last
    last=n
    lp+=.17*(n-lp)
    const fill=bar%4===3&&k>=12
    const beat=k%4===0 || (level&&[3,10].includes(k)) || (fill&&k%2===0)
    const punch=beat?drums(u)*.58+hi*exp(-390*u)*.11:0
    const snare=k===4||k===12||fill&&k%2
    let kit=punch+(snare?(.46*lp+.116*hi+.23*steel(u,183))*exp(-17*u):0)
    if(k%2===0||level===2||fill) kit+=hi*.053*exp(-(k%4===2?25:83)*u)
    if(k===6||k===15||k===9&&level) kit+=steel(u,428+53*level)*exp(-19*u)*.19
    if(bar%4===0) kit+=.112*hi*exp(-5*b)
    const gate=Math.min(1,u*390,(tick-u)*240)
    const f=hz(root+riff[(k+(bar%4===3?3:0))%16])
    sub+=tau*hz(root)/rate
    const phase=tau*f*u
    const accent=[0,3,6,8,11,14].includes(k)
    const bass=tanh(2.7*sin(phase+.37*sin(phase*2)+.14*sin(phase*4)))
    const seq=gate*(accent?.215:level?.13:.065)*bass*exp(-5*u)
    const padGate=Math.min(1,b*7,(tick*16-b)*6)
    const chord=[12,19,bar%4===3?25:27].reduce((a,m)=>{
      const p=tau*hz(root+m)*b
      return a+sin(p+.47*sin(p*2))+sin(p*1.007)
    },0)*.032*padGate
    const note=hz(root+24+riff[(k+level*3)%16])
    const leadPhase=tau*note*u
    const lead=(bar%4||level?1:.32)*gate*exp(-13*u)*(.098+.04*level)*sin(leadPhase+1.3*sin(leadPhase*2)*exp(-21*u))
    const j=i%sends.length
    echo+=.3*(sends[j]-echo)
    sends[j]=lead+seq*.22+echo*.38
    body+=.36*(seq+chord+lead+echo*.59+.115*sin(sub)-body)
    const rise=bar%4===3?lp*.16*pow(b/(tick*16),3):0
    return kit+body*(1-.44*exp(-14*q))+rise
  },1.95)
}
for(let i=0;i<3;i++)song(i)
// Duration, resonant frequency, body, metal, pressure, sweep, crack count.
const events={
  blast:[1.36,72,1,.26,.96,-20,24],place:[.26,462,.44,.8,.22,-83,3],
  kick:[.45,239,.79,.87,.34,-73,4],step:[.34,114,.57,.38,.28,-16,2],
  seal:[.82,137,.86,.5,.68,-65,6],gate:[1.37,306,.16,.48,.21,-54,3],
  rupture:[1.07,1173,.32,.74,.52,-310,32],toxin:[1.24,219,.2,.38,.66,112,3],
  servo:[.62,164,.18,.34,.54,283,2],vent:[.93,101,.16,.12,.88,-44,5],
  claws:[.51,382,.38,.69,.72,-248,7],leap:[.97,156,.52,.36,.52,384,4],
  legion:[1.25,237,.31,.42,.38,120,5],dash:[.94,120,.41,.3,.51,337,4],
  cloak:[1.1,413,.18,.36,.59,-314,6],rage:[1.7,92,.93,.48,.66,54,8],
  hit:[.42,133,.68,.68,.35,-59,4],robot:[.84,176,.68,.75,.59,-42,10],
  fuse:[.135,518,.08,.46,.12,-24,1],pickup:[.28,356,.25,.45,.14,121,2],
  shot:[.32,328,.44,.35,.67,-188,2],entry:[2.08,78,1,.42,.41,-23,5]
}
for(const [name,[len,f,weight,metal,steam,sweep,hits]] of Object.entries(events)){
  let lp=0,lo=0,hp=0
  const shards=Array.from({length:hits},(_,i)=>[len*.77*Math.pow(i/hits,1.64),f*(1.1+noise()*.65),.23+noise()*.15])
  render(name,len,t=>{
    const noiseSample=noise(),v=t/len
    lp+=.23*(noiseSample-lp)
    lo+=.019*(noiseSample-lo)
    hp+=.65*(noiseSample-hp)
    const p=tau*t*(f+.5*sweep*v)
    const air=(hp-lp)*.41+lp*.7+lo*1.62
    const ring=steel(t,f)*exp(-7*v)+.32*sin(p+.86*sin(p*1.53))*sin(Math.PI*v)
    const drive=drums(t)*.68+lo*2.37+.25*sin(p*.52+lo*3)
    let value=weight*drive*exp(-3*v)+steam*air*(.4+.38*sin(Math.PI*v))+metal*ring*.57
    for(const [start,freq,gain] of shards) {
      const u=t-start
      if(u>=0&&u<.28)value+=gain*(steel(u,freq)+lp)*exp(-23*u)
    }
    if(name==='gate'||name==='toxin')value+=.22*sin(p+.26*sin(p*3))*Math.pow(sin(3*Math.PI*v),4)
    if(name==='blast')value+=.8*lo*exp(-3*v)+noiseSample*.4*exp(-33*t)
    return value*Math.min(1,(1-v)*4)
  },1.62)
}
