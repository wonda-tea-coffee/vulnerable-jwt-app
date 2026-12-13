const $=x=>document.querySelector(x)
const esc=x=>x.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;')
const sources={
 Android:'https://developer.android.com/privacy-and-security/keystore',
 MASVS:'https://mas.owasp.org/MASVS/controls/MASVS-CRYPTO-2/',
 OWASP:'https://cheatsheetseries.owasp.org/cheatsheets/Session_Management_Cheat_Sheet.html'
}
const folders=['crypto','lab','crypto','lab','crypto','lab','crypto','mobile']
const num=n=>String(n).padStart(2,'0')
function syntax(s){
 return esc(s).replace(/#[^\n]*|'[^'\n]*'|"[^"\n]*"|\b(?:require|def|return|class|end|if|else|unless|module|case|when|do|true|false|extend|nil)\b/g,
 t=>'<span class="'+(t.startsWith('#')?'comment':/^\w/.test(t)?'keyword':'string')+'">'+t+'</span>')
}
function diagram(path){
 const labels=path.split('>')
 return `<div class="flow">${labels.map(x=>'<b>'+x+'</b>').join(' → ')}</div>`
}
function draw(){
 const [a,b]=location.hash.slice(1).split('/')
 const n=/^[1-8]$/.test(a)?Number(a):1
 const [title,q,goal,bg,path,modes,task,pass,h1,h2,answer,pair,choice,quiz,refs]=chapters[n-1]
 const key='field-'+n
 const done=i=>localStorage.getItem('field-'+i)==='1'
 const count=chapters.filter((_,i)=>done(i+1)).length
 $('progress').value=count
 $('#progress').textContent='学習進捗　'+count+' / 8'
 $('nav').innerHTML=chapters.map(([name],i)=>`<a class="${n===i+1?'active':''}" href="#${i+1}"><em>${done(i+1)?'✓':i===7?'EX':num(i+1)}</em>${name}</a>`).join('')
 const mobile=n===8
 const lab=mobile?'<pre>docker compose run --rm --no-deps book ruby mobile.rb</pre>':`
 <div class="controls">${n===2?'<label>n <input id="times" type="number" value="3" min="1" max="8"></label>':''}
 ${modes.split('|').map((x,i)=>`<button data-mode="${i}">${'AB'[i]}　${x}</button>`).join('')}</div>
 <pre id="cmd">curl http://127.0.0.1:8787/lab/${n}/0</pre>
 <div id="logs" aria-live="polite"></div>`
 $('main').innerHTML=`<header><span>実践 JWT セキュリティ　 /　 ${mobile?'発展章':'第 '+num(n)+' 章'}</span><a href="#${n}/lab">実習へ進む ↓</a></header>
 <article><div class="hero"><div><small>${mobile?'EXTRA':'CHAPTER　'+num(n)}</small><h1>${title}</h1><strong>${q}</strong></div>
 <svg viewBox="0 0 160 145" aria-hidden="true">${['#344866','#16847d','#df6339'].map((c,i)=>`<g transform="translate(0 ${64-i*29})" stroke="#193248" stroke-width="1.6"><path fill="${c}" d="M10 38L80 5 150 38V48L80 81 10 48Z"/><path fill="${c}" d="M10 38L80 5 150 38 80 71Z"/><path stroke="white" stroke-width="3" d="M49 38l25 -12m-10 19 36 -17m-21 24 21 -10"/></g>`).join('')}</svg></div>
 <section><h2>01　学習目標</h2>${goal}
 <h2>02　背景</h2>${bg}
 <h2>03　システム構成</h2>${diagram(path)}
 ${n===2?'<pre>観測器        注文API        認証局\n  │── GET ───→│              │\n  │           │── 照会 ─────→│  ID方式のみ\n  │           │←─ 200 / 503 ─│\n  │←─ 応答 ───│              │</pre>':''}</section>
 <section id="lab"><h2>04　実習課題</h2>${task}
 <div class="panel"><div class="row"><small>${mobile?'MOBILE LAB':'LOCAL LAB　/　'+num(n)}</small><button id="reset">リセット</button></div>
 <textarea id="note" placeholder="実行前の予想と、観察した差を記録しよう"></textarea>${lab}
 <details id="src"><summary>Ruby ソースを読む</summary><select>${[...new Set([folders[n-1],'lab','crypto','server','test','mobile'])].map(x=>'<option>'+x+'.rb</option>').join('')}</select><pre id="ruby"></pre></details></div>
 <h2>05　達成条件</h2><div class="pass">${pass}</div>
 <h2>06　段階ヒント</h2><details><summary>ヒント 1</summary>${h1}</details><details><summary>ヒント 2</summary>${h2}</details>
 <details id="solution"><summary>07　解答と技術解説</summary>${answer}
 <h2>08　実装の比較（擬似コード）</h2>${pair.split('|').map((x,i)=>'<p><b>'+['危険な設計','改善案'][i]+'</b>　'+x+'</p><pre>'+syntax(examples[n-1][i])+'</pre>').join('')}
 <h2>09　実務での判断</h2>${choice}</details>
 <h2>10　理解度チェック</h2>${quiz}
 <textarea id="explain" placeholder="自分の言葉で説明する"></textarea>
 <div class="row"><button id="finish">${done(n)?'✓ 完了を取り消す':'学習済みにする'}</button>${n<8?'<a href="#'+(n+1)+'">次の章へ →</a>':''}</div>
 <h2>参考資料</h2>${refs.split(' ').map(r=>`<a target="_blank" rel="noreferrer" href="${sources[r]||'https://www.rfc-editor.org/rfc/rfc'+r.replace(/^(\d+)/,'$1.html')}">${sources[r]?r:'RFC '+r.replace('#section-',' §').replace('#appendix-',' App. ')} ↗</a>　`).join('')}
 </section></article>`
 for(const id of ['note','explain']){
   const el=$('#'+id)
   el.value=localStorage.getItem(key+id)||''
   el.oninput=()=>localStorage.setItem(key+id,el.value)
 }
 $('#finish').onclick=()=>{localStorage.setItem(key,done(n)?'0':'1');draw();$('#finish').scrollIntoView({block:'center'})}
 $('#reset').onclick=()=>{for(const suffix of ['','note','explain'])localStorage.removeItem(key+suffix);draw();$('#lab').scrollIntoView()}
 const ruby=$('#ruby'), select=$('select')
 select.onchange=async()=>{const file=select.value;const body=await (await fetch('/'+file)).text();if(file===select.value)ruby.innerHTML=syntax(body)}
 $('#src').ontoggle=e=>{if(e.target.open)select.onchange()}
 const logs=$('#logs')
 document.querySelectorAll('[data-mode]').forEach(btn=>btn.onclick=async()=>{
   const url='/lab/'+n+'/'+btn.dataset.mode+(n===2?'?n='+Math.max(1,Math.min(8,parseInt($('#times').value)||3)):'')
   $('#cmd').textContent='curl '+location.origin+url
   const log=document.createElement('pre')
   logs.prepend(log)
   log.textContent='GET '+url
   try{const r=await fetch(url);log.textContent+=' → HTTP '+r.status+'\n'+await r.text()}catch{log.textContent+=' 接続できません。起動状態を確認してください。'}
 })
 if(b==='lab')$('#lab').scrollIntoView()
 else scrollTo(0,0)
}
window.onhashchange=draw
draw()
