"use strict";
const key = "chip-quest-english.v1";
const $ = id => document.getElementById(id);
const byId = Object.fromEntries(cards.map(c=>[c.id,c]));
function shuffle(items) {
  const a = items.slice();
  for(let i=a.length-1;i>0;i--){ const j=Math.floor(Math.random()*(i+1)); [a[i],a[j]]=[a[j],a[i]]; }
  return a;
}
function makeRun(deck, ids) {
  return {deck,ids:shuffle(ids),index:0,phase:0,order:[],wrong:[],solved:false,assisted:false,translation:false};
}
const course = n => cards.filter(c=>c.topic===n).map(c=>c.id);
let state={records:{},sessions:{},active:"0"};
let notice="";
try {
  const old=JSON.parse(localStorage.getItem(key));
  if(old && typeof old.records==="object" && old.records && old.sessions && typeof old.sessions==="object")
    state=old;
} catch { notice="Bộ nhớ trình duyệt chưa khả dụng."; }
function validRun(r,deck) {
  if(!r || r.deck!==deck || !Array.isArray(r.ids) || !r.ids.length || r.ids.length>cards.length
      || new Set(r.ids).size!==r.ids.length || !r.ids.every(id=>Object.hasOwn(byId,id) && (deck==="review" || byId[id].topic===Number(deck)))) return false;
  if(!Number.isInteger(r.index) || r.index<0 || r.index>r.ids.length || ![0,1].includes(r.phase)
      || !Array.isArray(r.order) || !Array.isArray(r.wrong)
      || ![r.solved,r.assisted,r.translation].every(flag=>typeof flag==="boolean")) return false;
  const c=byId[r.ids[r.index]];
  if(!c || r.order.length===0) return r.order.length===0 && !r.solved && !r.wrong.length;
  const pool=r.phase===0?cards.filter(item=>item.topic===c.topic).map(item=>item.term):c.answers;
  const expected=r.phase===0?c.term:c.answers[0];
  return r.order.length===3 && new Set(r.order).size===3 && r.order.includes(expected)
    && r.order.every(v=>pool.includes(v)) && r.wrong.every(v=>r.order.includes(v) && v!==expected);
}
for(const [deck,run] of Object.entries(state.sessions)){
  if(!["0","1","2","review"].includes(deck) || !validRun(run,deck)) delete state.sessions[deck];
}
function save(){
  try {localStorage.setItem(key,JSON.stringify(state));notice="Tiến trình được lưu trên trình duyệt này.";}
  catch{notice="Trình duyệt đang chặn lưu. Bạn vẫn chơi được trong phiên này.";}
}
const weak=()=>cards.filter(c=>state.records[c.id]?.review).map(c=>c.id);
function ensureRun(deck){
  let run=state.sessions[deck];
  if(!run || !Array.isArray(run.ids) || !run.ids.length || !run.ids.every(id=>byId[id])){
    if(deck==="review" && !weak().length) return null;
    run=makeRun(deck,deck==="review"?weak():course(Number(deck)));
    state.sessions[deck]=run;
  }
  return run;
}
if(!["0","1","2","review"].includes(state.active)) state.active="0";
if(!ensureRun(state.active)) state.active="0";
function choices(run,c){
  if(run.phase===1) return c.answers;
  const others=cards.filter(x=>x.topic===c.topic && x.id!==c.id);
  return [c.term,...shuffle(others).slice(0,2).map(x=>x.term)];
}
function prepare(run,c){
  if(!run.order.length) run.order=shuffle(choices(run,c));
}
function resetQuestion(run){run.order=[];run.wrong=[];run.solved=false;run.translation=false;}
function choose(deck){
  if(!ensureRun(deck)) return;
  state.active=deck;render();
}
function answer(value){
  const r=state.sessions[state.active], c=byId[r.ids[r.index]];
  if(!c || r.solved || !r.order.includes(value) || r.wrong.includes(value)) return;
  const record=state.records[c.id] ||= {mastered:false,review:false};
  if(value!==(r.phase===0?c.term:c.answers[0])){
    r.wrong.push(value);r.assisted=true;record.review=true;
  } else {
    r.solved=true;
    if(r.phase===1){
      if(!r.assisted){record.mastered=true;record.review=false;}
      else record.review=true;
    }
  }
  render();
}
function next(){
  const r=state.sessions[state.active];
  if(!r.solved) return;
  if(r.phase===0) r.phase=1;
  else{r.phase=0;r.index++;r.assisted=false;}
  resetQuestion(r);render();
}
function repeat(){
  const deck=state.active;
  if(deck==="review"&&!weak().length){choose("0");return;}
  state.sessions[deck]=makeRun(deck,deck==="review"?weak():course(Number(deck)));
  render();
}
function hint(){
  const r=state.sessions[state.active],c=byId[r.ids[r.index]];
  if(r.solved || r.translation) return;
  r.translation=true;r.assisted=true;
  (state.records[c.id] ||= {mastered:false,review:false}).review=true;
  render();
}
function connect(id,fn){const el=$(id);if(el)el.onclick=fn;}
function render(){
  const r=state.sessions[state.active],c=byId[r.ids[r.index]];
  if(c)prepare(r,c);
  save();
  $("storage").textContent=notice;
  $("count").textContent=cards.filter(x=>state.records[x.id]?.mastered&&!state.records[x.id]?.review).length+"/18";
  const reviewRun=state.sessions.review;
  const pendingReview=reviewRun && reviewRun.index<reviewRun.ids.length;
  $("decks").innerHTML=[...topics,"Ôn từ khó"].map((label,i)=>{
    const deck=i===3?"review":String(i);
    return `<button data-deck="${deck}" aria-pressed="${deck===state.active}" ${i===3&&!weak().length&&!pendingReview&&deck!==state.active?"disabled":""}>${label}${i===3?" · "+weak().length:""}</button>`;
  }).join("");
  $("decks").querySelectorAll("button").forEach(b=>b.onclick=()=>{
    if(b.dataset.deck==="review" && reviewRun && reviewRun.index===reviewRun.ids.length && weak().length && state.active!=="review") delete state.sessions.review;
    choose(b.dataset.deck);
  });
  if(!c){
    $("play").innerHTML=`<div class="game done"><p class="kicker">HOÀN THÀNH</p><h2>Xong bộ ${r.ids.length} thẻ!</h2><p>Những thuật ngữ bạn vừa luyện</p><ul>${r.ids.map(id=>`<li><b>${byId[id].term}</b> · ${byId[id].vi}</li>`).join("")}</ul><button id="again" class="action">${state.active==="review"&&!weak().length?"Về bộ linh kiện":"Chơi lại"}</button>${weak().length&&state.active!=="review"?'<button class="quiet secondary" id="retry">Ôn từ khó</button>':""}</div>`;
    connect("again",repeat);connect("retry",()=>{if(!pendingReview)delete state.sessions.review;choose("review");});return;
  }
  const expected=r.phase===0?c.term:c.answers[0];
  const feedback=r.solved?(r.phase===0?`${c.term} · ${c.vi}`:c.sentence.replace("___",expected)+" — "+c.translation):
    (r.translation?(r.phase===0?c.vi:c.translation):(r.wrong.length?"Chưa đúng. Xem lại hình và thử đáp án khác.":""));
  $("play").innerHTML=`<article class="game"><div class="bar"><span>Thẻ ${r.index+1} / ${r.ids.length}</span><div class="progress" aria-hidden="true">${r.ids.map((_,i)=>`<b class="${i<=r.index?"on":""}"></b>`).join("")}</div></div><div class="body"><div class="specimen">${illustration(c.id)}</div><div class="question"><p class="kicker">${r.phase===0?"01 / NHẬN DIỆN":"02 / DÙNG TỪ"} · ${r.phase===0?"Chọn thuật ngữ":"Điền vào câu"}</p><h2 lang="en">${r.phase===0?c.clue:c.sentence}</h2><div class="answers">${r.order.map((v,i)=>`<button lang="en" class="option ${r.wrong.includes(v)?"wrong":r.solved&&v===expected?"correct":""}" ${r.solved||r.wrong.includes(v)?"disabled":""}><span>${"ABC"[i]}</span>${v}</button>`).join("")}</div><p class="feedback" role="status">${feedback}</p><div class="foot">${r.solved?`<button class="action" id="next">${r.phase===0?"Luyện dùng từ":"Thẻ tiếp theo"} →</button>`:'<button class="quiet help" id="hint">Gợi ý tiếng Việt</button>'}</div></div></div></article>`;
  $("play").querySelectorAll(".option").forEach((b,i)=>b.onclick=()=>answer(r.order[i]));
  connect("next",next);connect("hint",hint);
}
$("book").onclick=()=>{
  $("entries").innerHTML=topics.map((name,i)=>`<h3>${name}</h3>`+cards.filter(c=>c.topic===i).map(c=>{
    const status=state.records[c.id];
    return `<div class="entry">${illustration(c.id)}<div><b lang="en">${c.term}</b><small>${c.vi}</small></div><small>${status?.review?"Cần ôn":status?.mastered?"Đã nhớ":"Chưa đạt"}</small></div>`;
  }).join("")).join("");$("library").showModal();
};
$("close").onclick=()=>$("library").close();
render();
