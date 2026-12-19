// Make the creature YOUR OWN: change name, faces and sentences, and register it with your TA.
const PET={name:"Gamoosa",mood:{
 happy:{face:"(^_^)",say:"I feel great! nothing is burning."},
 tired:{face:"(-_-)z",say:"Whew... somebody is making me run."},
 hungry:{face:"(o_o)~",say:"My disk is almost full. Feed me some space!"},
 feverish:{face:"(>_<)",say:"I'm burning up!"},
 scared:{face:"(O_O)!",say:"Something suspicious just happened!"},
 worried:{face:"(._.)?",say:"I have a bad feeling about the next 30 minutes."},
 sleeping:{face:"(u_u)",say:"Zzz... wake me if you need me."}}};
const $=id=>document.getElementById(id);
const get=async u=>{const r=await fetch(u+"?t="+Date.now());if(!r.ok)throw new Error(u);return r.text()};
const csv=t=>t.trim().split("\n").slice(1).map(l=>{const f=l.split(",").map(Number);return{ts:f[0],cpu:f[1],mem:f[2],disk:f[3],load:f[4],temp:f[5],z:f[6]}});
const alertsOf=t=>t.trim().split("\n").filter(Boolean).map(l=>{const [ts,src,...m]=l.split("|");return{ts:+ts,src,msg:m.join("|")}});
function decide(r,rows,th,pred,alerts){
 const now=Date.now()/1000;
 if(alerts.some(a=>a.src==="GUARD"&&now-a.ts<120))return"scared";
 if((r.temp>0&&r.temp>=th.temp)||r.z>=th.z)return"feverish";   // no sensor (VM)? zombies is our extra metric
 if(r.disk<=th.disk)return"hungry";
 if(r.cpu>=th.cpu||r.load>=th.load)return"tired";
 if(pred&&pred.worried)return"worried";
 const w=rows.slice(-th.sleep_n);
 if(w.length>=th.sleep_n&&w.reduce((s,x)=>s+x.cpu,0)/w.length<th.sleep_cpu)return"sleeping";
 return"happy";}
$("name").textContent=PET.name+" · SysPet";
$("chips").innerHTML=Object.keys(PET.mood).map(m=>`<span class="chip" id="chip-${m}">${m}</span>`).join("");
async function tick(){
 try{
  const th=JSON.parse(await get("data/thresholds.json"));
  const rows=csv(await get("data/recent.csv")),r=rows[rows.length-1];
  let pred=null;try{pred=JSON.parse(await get("data/prediction.json"))}catch(e){}
  const alerts=alertsOf(await get("data/alerts.log"));
  const m=decide(r,rows,th,pred,alerts),p=PET.mood[m];
  $("face").textContent=p.face;$("say").textContent=p.say;document.title=p.face+" "+PET.name;
  document.querySelectorAll(".chip").forEach(c=>c.classList.toggle("on",c.id==="chip-"+m));
  $("cpu").textContent=r.cpu+"%";$("mem").textContent=r.mem+"%";$("disk").textContent=r.disk+"%";
  $("load").textContent=r.load;$("temp").textContent=r.temp>0?r.temp+"°C":"n/a";$("z").textContent=r.z;
  $("pred").textContent=pred?pred.reason:"not ready yet";
  $("alerts").innerHTML=alerts.slice(-5).reverse().map(a=>`<li class="${a.src}">${new Date(a.ts*1000).toLocaleTimeString()} [${a.src}] ${a.msg}</li>`).join("")||"<li>none, all quiet</li>";
 }catch(e){$("say").textContent="I can't feel my senses yet (waiting for data)..."}}
setInterval(tick,3000);tick();
