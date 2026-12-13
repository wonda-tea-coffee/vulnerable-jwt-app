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
 const scene=scenes[n-1]
 const mobile=n===8
 const lab=mobile?'<pre>docker compose run --rm --no-deps book ruby mobile.rb</pre>':`
 <div class="controls">${n===2?'<label>n <input id="times" type="number" value="3" min="1" max="8"></label>':''}
 ${modes.split('|').map((x,i)=>`<button data-mode="${i}">${'AB'[i]}　${x}</button>`).join('')}</div>
 <pre id="cmd">curl http://127.0.0.1:8787/lab/${n}/0</pre>
 <div id="logs" aria-live="polite"></div>`
 $('main').innerHTML=`<header><span>実践 JWT セキュリティ　 /　 ${mobile?'発展章':'第 '+num(n)+' 章'}</span><a href="#${n}/lab">実習へ進む ↓</a></header>
 <article><div class="hero"><div><small>${mobile?'EXTRA':'CHAPTER　'+num(n)}</small><h1>${title}</h1><strong>${q}</strong></div>
 <svg viewBox="0 0 160 145" aria-hidden="true">${['#344866','#16847d','#df6339'].map((c,i)=>`<g transform="translate(0 ${64-i*29})" stroke="#193248" stroke-width="1.6"><path fill="${c}" d="M10 38L80 5 150 38V48L80 81 10 48Z"/><path fill="${c}" d="M10 38L80 5 150 38 80 71Z"/><path stroke="white" stroke-width="3" d="M49 38l25 -12m-10 19 36 -17m-21 24 21 -10"/></g>`).join('')}</svg></div>
 <section class="reading"><h2>${scene.title}</h2><blockquote>${scene.line}</blockquote>
 ${scene.paragraphs.map(p=>'<p>'+p+'</p>').join('')}</section>
 ${incident(n)}
 <section><h2>01　学習目標</h2>${goal}
 <h2>02　背景</h2>${bg}
 <h2>03　システム構成</h2>${diagram(path)}
 ${n===2?'<pre>観測器        注文API        認証局\n  │── GET ───→│              │\n  │           │── 照会 ─────→│  ID方式のみ\n  │           │←─ 200 / 503 ─│\n  │←─ 応答 ───│              │</pre>':''}</section>
 <section id="lab"><h2>04　実習課題</h2>${task}
 <div class="panel"><div class="row"><small>${mobile?'MOBILE LAB':'LOCAL LAB　/　'+num(n)}</small><button id="reset">リセット</button></div>
 <textarea id="note" placeholder="実行前の予想と、観察した差を記録しよう"></textarea>${lab}
 <details id="src"><summary>Ruby ソースを読む</summary><select>${[...new Set([folders[n-1],'checkout','measure','practice','check_practice','lab','crypto','server','test','mobile'])].map(x=>'<option>'+x+'.rb</option>').join('')}</select><pre id="ruby"></pre></details></div>
 ${n===2?`<section id="practice"><small>RUBY EXERCISE</small><h2>課題　自分の計測器を書く</h2>
 <p>画面の lookups が本当に正しいか確かめます。ホストの measure.rb を開き、nil の行を置き換えてください。会員照会を直接呼ばず、注文 API を経由します。リセットするときは追加した行を nil に戻します。</p>
 <p>lab.rb の call を読み、ポート 9101 の /session/lookup または /session/offline に Cookie で demo-id を渡します。state がパスの末尾です。返ってきた内側の trace を外側の配列に連結し、ブロックの最後で status を返します。</p>
 <pre>docker compose exec -T book ruby measure.rb</pre><p>初めは4件とも NG。修正後はすべて OK になり、n=5 では注文と照会の記録が交互に計10行になることを確認してください。実習ボタンとは独立したファイルです。</p></section>`:''}
 ${n===6?`<section id="practice"><small>RUBY EXERCISE</small><h2>課題　履歴と注文を分ける</h2>
 <p>青葉書店では、履歴の閲覧は有効期限内に限り退会反映の遅れを許容し、注文確定だけは直ちに停止することにしました。この仮定で practice.rb の authorize を編集してください。実データの機密性によっては履歴にも即時停止が必要です。</p>
 <pre>${syntax("def authorize(operation, local)\n  yield\nend")}</pre>
 <p>署名・権限・期限の検証は完了済みです。:history は照会せず local を返し、:checkout はちょうど1回だけ照会して結果をそのまま返すこと。最初に次のコマンドで失敗を確認し、編集後に再実行します。再起動は不要です。</p>
 <pre>docker compose exec -T book ruby check_practice.rb</pre>
 <p>全10行が OK なら達成。これは独立した練習用ファイルです。画面のリセットでは編集したファイルは変わりません。元に戻すときは上の初期コードを使ってください。</p></section>`:''}
 <h2>05　達成条件</h2><div class="pass">${pass}</div>
 <h2>06　段階ヒント</h2><details><summary>ヒント 1</summary>${h1}</details><details><summary>ヒント 2</summary>${h2}</details>
 <details id="solution"><summary>07　解答と技術解説</summary>${answer}
 <h3>この一行を読む　／　${scene.file}</h3><pre>${syntax(scene.code)}</pre><p>${scene.reading}</p>
 ${n===2?`<h3>Ruby 課題の解答例</h3><pre>${syntax('reply = Lab.call(9101, "/session/#{state}", trace, "demo-id", true)\ntrace.concat(reply.fetch("trace"))\nreply.fetch("status")')}</pre><p>Lab.call は HTTP 応答を受け取ってから記録します。ここで並べたのは呼び出しの親子関係で、応答が到着した時系列ではありません。concat は配列を平らに連結します。</p>`:''}
 ${n===6?`<h3>Ruby 課題の解答例</h3><pre>${syntax("def authorize(operation, local)\n  return local if operation == :history\n  yield\nend")}</pre><p>先に戻ることで履歴ではブロックを実行しません。照会を先に行ってから結果を捨てる実装は、返り値が正しくても呼び出し回数で失敗します。入力は課題の2操作に限定しています。</p>`:''}
 <h2>08　実装の比較（擬似コード）</h2>${pair.split('|').map((x,i)=>'<p><b>'+['危険な設計','改善案'][i]+'</b>　'+x+'</p><pre>'+syntax(examples[n-1][i])+'</pre>').join('')}
 <h2>09　実務での判断</h2>${choice}</details>
 <h2>10　理解度チェック</h2>${quiz}
 <textarea id="explain" placeholder="自分の言葉で説明する"></textarea>
 <div class="row"><button id="finish">${done(n)?'✓ 完了を取り消す':'学習済みにする'}</button>${n<8?'<a href="#'+(n+1)+'">次の章へ →</a>':''}</div>
 <blockquote>${scene.next}</blockquote><h2>参考資料</h2>${refs.split(' ').map(r=>`<a target="_blank" rel="noreferrer" href="${sources[r]||'https://www.rfc-editor.org/rfc/rfc'+r.replace(/^(\d+)/,'$1.html')}">${sources[r]?r:'RFC '+r.replace('#section-',' §').replace('#appendix-',' App. ')} ↗</a>　`).join('')}
 </section></article>`
 for(const id of ['note','explain']){
   const el=$('#'+id)
   el.value=localStorage.getItem(key+id)||''
   el.oninput=()=>localStorage.setItem(key+id,el.value)
 }
 $('#finish').onclick=()=>{localStorage.setItem(key,done(n)?'0':'1');draw();$('#finish').scrollIntoView({block:'center'})}
 $('#reset').onclick=()=>{for(const suffix of ['','note','explain','guess'])localStorage.removeItem(key+suffix);draw();$('#lab').scrollIntoView()}
 const ruby=$('#ruby'), select=$('#src select')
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
 playCase(n,key)
 if(b==='practice'&&[2,6].includes(n))$('#practice').scrollIntoView()
 else if(b==='lab')$('#lab').scrollIntoView()
 else scrollTo(0,0)
}
window.onhashchange=()=>{
 const [chapter,section]=location.hash.slice(1).split("/")
 if($("nav .active")?.hash==="#"+chapter){
   if(section==="lab"||section==="practice"){
     document.getElementById(section)?.scrollIntoView()
   }else scrollTo(0,0)
 }else draw()
}
draw()
