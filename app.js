const $=s=>document.querySelector(s),C=window.SANAD_CONFIG||{};
const CONF=!!(C.SUPABASE_URL&&C.SUPABASE_ANON_KEY);const LIB=!!window.supabase;
const LIVE=CONF&&LIB;
const sb=LIVE?supabase.createClient(C.SUPABASE_URL,C.SUPABASE_ANON_KEY):null;
const EM=["❤️","😂","😮","😢","👍","🔥"];
const esc=s=>String(s??"").replace(/[&<>"]/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;"}[c]));
const toast=t=>{const e=$("#toast");e.textContent=t;e.className="on";setTimeout(()=>e.className="",2000)};
const ago=d=>{const m=(Date.now()-new Date(d))/6e4;return m<1?"الآن":m<60?Math.floor(m)+" د":m<1440?Math.floor(m/60)+" س":Math.floor(m/1440)+" ي"};
const hm=d=>new Date(d).toLocaleTimeString("ar-EG",{hour:"2-digit",minute:"2-digit"});
const ini=n=>esc((n||"?").trim().slice(0,1).toUpperCase());
const av=(u,cls="")=>`<div class="av ${cls}">${ini(u?.name)}</div>`;
// compress image in browser before upload: max 1280px, JPEG 0.7
async function compress(file){const im=await createImageBitmap(file);const k=Math.min(1,1280/Math.max(im.width,im.height));
const c=document.createElement("canvas");c.width=im.width*k;c.height=im.height*k;c.getContext("2d").drawImage(im,0,0,c.width,c.height);
return new Promise(r=>c.toBlob(r,"image/jpeg",.7))}
async function upload(file){if(!file)return null;const b=await compress(file);const p=crypto.randomUUID()+".jpg";
if(!LIVE)return URL.createObjectURL(b);const{error}=await sb.storage.from("media").upload(p,b,{contentType:"image/jpeg"});if(error)throw error;
return sb.storage.from("media").getPublicUrl(p).data.publicUrl}

/* ---------- data layer ---------- */
const api=LIVE?{
 async init(){const{data}=await sb.auth.getSession();if(data.session)await this.load(data.session.user)},
 async load(u){let{data}=await sb.from("profiles").select("*").eq("id",u.id).maybeSingle();
  if(!data){const n=u.user_metadata?.name||u.email.split("@")[0];data=(await sb.from("profiles").insert({id:u.id,name:n}).select().single()).data}S.me=data},
 async signUp(e,p,n){const{data,error}=await sb.auth.signUp({email:e,password:p,options:{data:{name:n}}});if(error)throw error;if(!data.session)throw Error("اتبعتلك إيميل تأكيد، أكده وبعدين سجل دخول");await this.load(data.user)},
 async signIn(e,p){const{data,error}=await sb.auth.signInWithPassword({email:e,password:p});if(error)throw error;await this.load(data.user)},
 async signOut(){await sb.auth.signOut();S.me=null},
 async users(){return(await sb.from("profiles").select("*").neq("id",S.me.id).order("name")).data||[]},
 async posts(){const{data}=await sb.from("posts").select("*,profiles(name),likes(user_id),comments(id,body,created_at,profiles(name))").order("created_at",{ascending:false}).limit(40);
  return(data||[]).map(p=>({...p,user:p.profiles,likes:p.likes.map(l=>l.user_id),comments:p.comments.map(c=>({...c,user:c.profiles}))}))},
 async addPost(b,i){await sb.from("posts").insert({body:b,image_url:i})},
 async like(id,on){on?await sb.from("likes").delete().match({post_id:id,user_id:S.me.id}):await sb.from("likes").insert({post_id:id})},
 async comment(id,b){await sb.from("comments").insert({post_id:id,body:b})},
 async stories(){const{data}=await sb.from("stories").select("*,profiles(name)").gt("expires_at",new Date().toISOString()).order("created_at");return(data||[]).map(s=>({...s,user:s.profiles}))},
 async addStory(b,i){await sb.from("stories").insert({body:b,image_url:i})},
 async msgs(peer){const{data}=await sb.from("messages").select("*,reactions(user_id,emoji)").or(`and(sender_id.eq.${S.me.id},recipient_id.eq.${peer}),and(sender_id.eq.${peer},recipient_id.eq.${S.me.id})`).order("created_at").limit(200);return data||[]},
 async lastMsgs(){const{data}=await sb.from("messages").select("*").order("created_at",{ascending:false}).limit(100);return data||[]},
 async send(peer,b,r){await sb.from("messages").insert({recipient_id:peer,body:b,reply_to:r||null})},
 async markRead(peer){await sb.from("messages").update({read_at:new Date().toISOString()}).eq("sender_id",peer).eq("recipient_id",S.me.id).is("read_at",null)},
 async react(id,e,cur){if(cur===e)await sb.from("reactions").delete().match({message_id:id,user_id:S.me.id});else await sb.from("reactions").upsert({message_id:id,user_id:S.me.id,emoji:e})},
 listen(fn){sb.channel("rt").on("postgres_changes",{event:"*",schema:"public",table:"messages"},fn).on("postgres_changes",{event:"*",schema:"public",table:"reactions"},fn).subscribe()}
}:(()=>{ // demo mode, in memory
 const U=[{id:"a",name:"منى"},{id:"b",name:"كريم"},{id:"c",name:"ليلى"},{id:"d",name:"يوسف"}],now=Date.now(),m=n=>new Date(now-n*6e4).toISOString();
 const D={posts:[{id:1,user:U[0],body:"صباح الخير يا جماعة ☀️ أول يوم في سند!",image_url:null,likes:["b","c"],comments:[{id:1,user:U[1],body:"مبروك! شكله جامد"}],created_at:m(25)},{id:2,user:U[1],body:"التصميم حلو جدا وسريع",image_url:null,likes:["a"],comments:[],created_at:m(180)}],
 stories:U.map((u,i)=>({id:i,user:u,body:["قهوة ☕","في الجيم 💪","يوم هادي","مبروك!"][i],created_at:m(60+i)})),
 msgs:[{id:1,sender_id:"a",recipient_id:"me",body:"إزيك؟ شفت التطبيق الجديد؟",created_at:m(30),read_at:m(29),reactions:[]},{id:2,sender_id:"me",recipient_id:"a",body:"أيوه شكله جامد جدا",created_at:m(28),read_at:m(27),reactions:[{user_id:"a",emoji:"❤️"}]},{id:3,sender_id:"a",recipient_id:"me",body:"هنجربه بكرة مع الشباب 🔥",created_at:m(26),read_at:m(25),reply_to:2,reactions:[]},{id:4,sender_id:"me",recipient_id:"a",body:"تمام، هبعتلك اللينك",created_at:m(5),read_at:m(4),reactions:[]},{id:5,sender_id:"me",recipient_id:"a",body:"ولو في أي ملاحظة قولي",created_at:m(1),read_at:null,reactions:[]},{id:6,sender_id:"b",recipient_id:"me",body:"سند شكله هيبقى حلو",created_at:m(90),read_at:m(80),reactions:[]}],n:10};
 return{async init(){},async signUp(e,p,n){S.me={id:"me",name:n||"أنا"}},async signIn(e,p){S.me={id:"me",name:e.split("@")[0]||"أنا"}},async signOut(){S.me=null},
 async users(){return U},async posts(){return D.posts},async addPost(b,i){D.posts.unshift({id:++D.n,user:S.me,body:b,image_url:i,likes:[],comments:[],created_at:new Date().toISOString()})},
 async like(id,on){const p=D.posts.find(x=>x.id==id);p.likes=on?p.likes.filter(x=>x!=="me"):[...p.likes,"me"]},async comment(id,b){D.posts.find(x=>x.id==id).comments.push({id:++D.n,user:S.me,body:b})},
 async stories(){return D.stories},async addStory(b,i){D.stories.push({id:++D.n,user:S.me,body:b,image_url:i,created_at:new Date().toISOString()})},
 async msgs(p){return D.msgs.filter(x=>x.sender_id==p||x.recipient_id==p)},async lastMsgs(){return[...D.msgs].reverse()},
 async send(p,b,r){D.msgs.push({id:++D.n,sender_id:"me",recipient_id:p,body:b,reply_to:r,created_at:new Date().toISOString(),read_at:null,reactions:[]})},
 async markRead(p){D.msgs.forEach(x=>{if(x.sender_id==p&&!x.read_at)x.read_at=new Date().toISOString()})},
 async react(id,e,cur){const x=D.msgs.find(y=>y.id==id);x.reactions=x.reactions.filter(r=>r.user_id!=="me");if(cur!==e)x.reactions.push({user_id:"me",emoji:e})},listen(){}}})();


/* ---------- offline layer: cache reads, queue sends ---------- */
const ls={get:(k,d)=>{try{return JSON.parse(localStorage.getItem("sn_"+k))??d}catch{return d}},set:(k,v)=>{try{localStorage.setItem("sn_"+k,JSON.stringify(v))}catch{}}};
const online=()=>navigator.onLine!==false;
["posts","stories","users","lastMsgs"].forEach(n=>{const f=api[n].bind(api);api[n]=async()=>{try{if(!online())throw 0;const r=await f();ls.set("c_"+n,r);return r}catch(e){const c=ls.get("c_"+n,null);if(c)return c;throw e}}});
{const f=api.msgs.bind(api);api.msgs=async p=>{let r;try{if(!online())throw 0;r=await f(p);ls.set("c_m_"+p,r)}catch(e){r=ls.get("c_m_"+p,null);if(!r)throw e}
 const ob=ls.get("outbox",[]).filter(o=>o.peer==p).map(o=>({id:"o"+o.t,sender_id:S.me.id,recipient_id:p,body:o.b,reply_to:o.r,created_at:new Date(o.t).toISOString(),read_at:null,reactions:[],pending:true}));return[...r,...ob]}}
const rawS=api.send.bind(api);{const f=rawS;api.send=async(p,b,r)=>{if(online()){try{return await f(p,b,r)}catch(e){}}const ob=ls.get("outbox",[]);ob.push({peer:p,b,r,t:Date.now()});ls.set("outbox",ob);toast("مفيش نت، الرسالة هتتبعت أول ما الاتصال يرجع")}}
async function flush(){const ob=ls.get("outbox",[]);if(!ob.length||!online()||!S.me)return;ls.set("outbox",[]);const left=[];for(const o of ob){try{await rawS(o.peer,o.b,o.r)}catch{left.push(o)}}if(left.length)ls.set("outbox",left)}

/* ---------- ui ---------- */
const S={me:null,tab:"home",peer:null,users:[],reply:null,open:{}};
const ic={home:'<path d="M3 11l9-8 9 8v10H3z"/>',chat:'<path d="M21 12a8 8 0 01-11.6 7.1L3 21l1.9-6.4A8 8 0 1121 12z"/>',add:'<circle cx="12" cy="12" r="9"/><path d="M12 8v8M8 12h8"/>',user:'<circle cx="12" cy="8" r="4"/><path d="M4 21c1-5 15-5 16 0"/>'};
const svg=n=>`<svg viewBox="0 0 24 24">${ic[n]}</svg>`;
const heart='<svg viewBox="0 0 24 24"><path d="M12 21s-8-5.5-8-11a4.5 4.5 0 018-2.8A4.5 4.5 0 0120 10c0 5.500-8 11-8 11z"/></svg>';
const cmt='<svg viewBox="0 0 24 24"><path d="M21 12a8 8 0 01-11.6 7.1L3 21l1.9-6.4A8 8 0 1121 12z"/></svg>';
function render(h){$("#app").innerHTML=h;banner()}
function banner(){let b=$("#offb");if(!online()){if(!b){b=document.createElement("div");b.id="offb";b.textContent="مفيش اتصال بالنت، بتشوف آخر نسخة محفوظة";document.body.prepend(b)}}else if(b)b.remove()}
function errorPage(msg){$("#app").innerHTML=`<div class="auth" style="align-items:center;text-align:center"><svg width="96" height="96" viewBox="0 0 24 24" fill="none" stroke="#ec4899" stroke-width="1.6" stroke-linecap="round"><path d="M2 8.8a15 15 0 0120 0M5 12.5a10 10 0 0114 0M8.5 16a5 5 0 017 0"/><path d="M3 3l18 18"/><circle cx="12" cy="19.5" r=".8" fill="#ec4899"/></svg><h1 style="font-size:30px">مفيش اتصال</h1><p>${msg||"اتأكد من النت وجرب تاني. اللي اتحفظ قبل كده لسه موجود."}</p><button class="btn" id="retry">إعادة المحاولة</button></div>`;$("#retry").onclick=()=>location.reload()}
window.addEventListener("online",()=>{banner();flush().then(()=>go())});window.addEventListener("offline",banner);
function shell(title,body,sub=""){return`<div class="top"><div><h1>${title}</h1>${sub?`<div class="sub">${sub}</div>`:""}</div>${LIVE?"":'<span class="sub">نسخة تجريبية</span>'}</div><div class="main" id="main">${body}</div>
<div class="nav">${[["home","الرئيسية"],["chat","الشات"],["add","منشور"],["user","حسابي"]].map(([k,l])=>`<button data-tab="${k}" class="${S.tab==k?"on":""}">${svg(k)}${l}</button>`).join("")}</div>`}
function bindNav(){document.querySelectorAll("[data-tab]").forEach(b=>b.onclick=()=>{S.tab=b.dataset.tab;S.peer=null;go()})}
function authView(){render(`<div class="auth"><h1>سند · Sanad</h1><p>سجل دخولك أو اعمل حساب جديد</p>
<input id="nm" placeholder="الاسم (للحساب الجديد)"><input id="em" type="email" placeholder="الإيميل" autocomplete="email"><input id="pw" type="password" placeholder="كلمة السر" autocomplete="current-password">
<button class="btn" id="in">دخول</button><button class="btn ghost" id="up">حساب جديد</button></div>`);
 const run=f=>async()=>{try{await f($("#em").value.trim(),$("#pw").value,$("#nm").value.trim());go()}catch(e){toast(e.message||"حصل خطأ")}};
 $("#in").onclick=run((e,p)=>api.signIn(e,p));$("#up").onclick=run((e,p,n)=>api.signUp(e,p,n))}
async function home(){const[st,ps]=await Promise.all([api.stories(),api.posts()]);
 const seen=new Map();st.forEach(s=>seen.set(s.user?.name+s.user_id,s));
 const sr=`<div class="stories"><div class="st" data-addst><div class="ring none"><div class="av">+</div></div>حالتك</div>${st.map(s=>`<div class="st" data-st="${s.id}"><div class="ring">${av(s.user)}</div>${esc(s.user?.name)}</div>`).join("")}</div>`;
 const pl=ps.map(p=>{const me=p.likes.includes(S.me.id);return`<div class="post"><div class="ph">${av(p.user)}<div><b>${esc(p.user?.name)}</b><small>${ago(p.created_at)}</small></div></div>${p.body?`<p>${esc(p.body)}</p>`:""}${p.image_url?`<img loading="lazy" src="${esc(p.image_url)}" alt="">`:""}
 <div class="acts"><button data-like="${p.id}" data-on="${me}" class="${me?"on":""}">${heart}${p.likes.length}</button><button data-cm="${p.id}">${cmt}${p.comments.length}</button></div>
 ${S.open[p.id]?`<div class="cm">${p.comments.map(c=>`<div><b>${esc(c.user?.name)}</b>${esc(c.body)}</div>`).join("")}<div class="row"><input id="ci${p.id}" placeholder="اكتب تعليق"><button class="btn" data-send="${p.id}">إرسال</button></div></div>`:""}</div>`}).join("")||'<div class="empty">مفيش منشورات لسه</div>';
 render(shell("سند",sr+pl,"Sanad"));bindNav();
 document.querySelectorAll("[data-like]").forEach(b=>b.onclick=async()=>{await api.like(b.dataset.like,b.dataset.on=="true");home()});
 document.querySelectorAll("[data-cm]").forEach(b=>b.onclick=()=>{S.open[b.dataset.cm]=!S.open[b.dataset.cm];home()});
 document.querySelectorAll("[data-send]").forEach(b=>b.onclick=async()=>{const v=$("#ci"+b.dataset.send).value.trim();if(v){await api.comment(b.dataset.send,v);home()}});
 document.querySelectorAll("[data-st]").forEach(b=>b.onclick=()=>viewStory(st.filter(s=>s.id==b.dataset.st)[0]));
 $("[data-addst]").onclick=()=>{S.tab="add";S.story=true;go()}}
function viewStory(s){const d=document.createElement("div");d.className="view";d.innerHTML=`<div class="bar"><i></i></div><button class="x">×</button><div class="bd">${s.image_url?`<img src="${esc(s.image_url)}">`:esc(s.body)}</div>`;document.body.appendChild(d);
 requestAnimationFrame(()=>d.querySelector("i").style.width="100%");const t=setTimeout(()=>d.remove(),5000);d.querySelector(".x").onclick=()=>{clearTimeout(t);d.remove()}}
function addView(){const st=S.story;render(shell(st?"حالة جديدة":"منشور جديد",`<div class="compose"><textarea id="tx" placeholder="${st?"اكتب حالتك (تختفي بعد 24 ساعة)":"بتفكر في إيه؟"}"></textarea><div class="row"><input type="file" id="im" accept="image/*"><button class="btn" id="pub">نشر</button></div></div><button class="btn ghost" id="sw">${st?"منشور عادي بدل حالة":"نزّلها كحالة 24 ساعة"}</button>`));bindNav();
 $("#sw").onclick=()=>{S.story=!st;addView()};
 $("#pub").onclick=async()=>{if(!online())return toast("النشر محتاج نت، جرب لما الاتصال يرجع");const t=$("#tx").value.trim(),f=$("#im").files[0];if(!t&&!f)return toast("اكتب حاجة أو اختار صورة");$("#pub").disabled=true;
  try{const u=await upload(f);st?await api.addStory(t,u):await api.addPost(t,u);S.story=false;S.tab="home";go()}catch(e){toast(e.message);$("#pub").disabled=false}}}
async function chats(){S.users=await api.users();const last=await api.lastMsgs();
 const items=S.users.map(u=>{const l=last.find(m=>m.sender_id==u.id||m.recipient_id==u.id);const un=last.filter(m=>m.sender_id==u.id&&!m.read_at).length;
  return`<button class="chat-item" data-peer="${u.id}">${av(u)}<div class="m"><b>${esc(u.name)}</b><small>${l?esc(l.body):"ابدأ محادثة"}</small></div>${un?`<span class="btn" style="padding:2px 9px">${un}</span>`:""}</button>`}).join("")||'<div class="empty">لسه مفيش مستخدمين تانيين</div>';
 render(shell("الشات",items));bindNav();document.querySelectorAll("[data-peer]").forEach(b=>b.onclick=()=>{S.peer=b.dataset.peer;S.reply=null;go()})}
async function room(){const u=S.users.find(x=>x.id==S.peer)||(await api.users()).find(x=>x.id==S.peer);await api.markRead(S.peer);const ms=await api.msgs(S.peer);const byId=Object.fromEntries(ms.map(m=>[m.id,m]));
 const tick=m=>m.sender_id!=S.me.id?"":m.pending?" 🕓":m.read_at?'<span style="color:#7dd3fc"> ✓✓</span>':" ✓";
 const body=ms.map(m=>{const mine=m.sender_id==S.me.id,rx=m.reactions||[];return`<div class="msg ${mine?"me":""}" data-m="${m.id}" style="${rx.length?"margin-bottom:10px":""}">${m.reply_to&&byId[m.reply_to]?`<div class="rp">${esc(byId[m.reply_to].body.slice(0,60))}</div>`:""}${esc(m.body)}<time>${hm(m.created_at)}${tick(m)}</time>${rx.length?`<span class="rx">${[...new Set(rx.map(r=>r.emoji))].join("")}${rx.length>1?" "+rx.length:""}</span>`:""}</div>`}).join("")||'<div class="empty">قول مرحبا 👋</div>';
 const rp=S.reply?byId[S.reply]:null;
 render(`<div class="top"><div style="display:flex;align-items:center"><button class="back" id="bk">›</button><h1 style="font-size:18px">${esc(u?.name)}</h1></div></div><div class="main" id="main" style="padding-bottom:${rp?130:90}px"><div class="msgs">${body}</div></div>
 <div class="chatbar">${rp?`<div class="rpb"><span>رد على: ${esc(rp.body.slice(0,40))}</span><button id="xr">×</button></div>`:""}<div class="row" style="margin:0"><input id="mi" placeholder="اكتب رسالة"><button class="btn" id="sd">إرسال</button></div></div>`);
 const m=$("#main");m.scrollTop=m.scrollHeight;$("#bk").onclick=()=>{S.peer=null;go()};if($("#xr"))$("#xr").onclick=()=>{S.reply=null;room()};
 const send=async()=>{const v=$("#mi").value.trim();if(!v)return;const r=S.reply;S.reply=null;await api.send(S.peer,v,r);room()};$("#sd").onclick=send;$("#mi").onkeydown=e=>{if(e.key==="Enter")send()};
 document.querySelectorAll("[data-m]").forEach(el=>{let t;const open=()=>pick(byId[el.dataset.m]);el.onclick=open;})}
function pick(m){const cur=(m.reactions||[]).find(r=>r.user_id==S.me.id)?.emoji;const d=document.createElement("div");d.className="pick";
 d.innerHTML=EM.map(e=>`<button data-e="${e}">${e}</button>`).join("")+'<button class="btn" id="rp">رد</button>';document.body.appendChild(d);
 d.onclick=async e=>{const b=e.target.closest("button");if(!b){return}if(b.id=="rp")S.reply=m.id;else await api.react(m.id,b.dataset.e,cur);d.remove();room()};
 setTimeout(()=>document.addEventListener("click",function f(e){if(!d.contains(e.target)){d.remove();document.removeEventListener("click",f)}}),0)}
function profile(){render(shell("حسابي",`<div class="pf">${av(S.me)}<h2>${esc(S.me.name)}</h2><p style="color:var(--mu)">${LIVE?"":"نسخة تجريبية، البيانات مش بتتحفظ"}</p><button class="btn ghost" id="lo">تسجيل خروج</button></div>`));bindNav();$("#lo").onclick=async()=>{await api.signOut();go()}}
async function go(){if(!S.me)return authView();try{if(S.peer)return await room();await({home,chat:chats,add:addView,user:profile})[S.tab]()}catch(e){errorPage()}}
if(CONF&&!LIB)errorPage();else api.init().catch(()=>{}).then(()=>{if(!LIVE&&location.hash.startsWith("#demo=")){const[t,p]=location.hash.slice(6).split(",");if(t=="err"){errorPage();return}S.me={id:"me",name:"عبدالله"};S.tab=t;if(p)S.peer=p;if(p)S.users=[{id:"a",name:"منى"}]}go();api.listen(()=>{if(S.peer)room();else if(S.tab=="chat")chats()})});
if("serviceWorker"in navigator&&location.protocol.startsWith("http"))navigator.serviceWorker.register("sw.js").then(r=>r.update());
