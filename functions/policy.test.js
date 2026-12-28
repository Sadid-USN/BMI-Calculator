const test = require('node:test')
const assert = require('node:assert/strict')
const http = require('node:http')
const {privacy}=require('./index')
const {render}=require('./policy')
test('Public policy responds in both languages and rejects writes',async t=>{
  const server=http.createServer(require('express')().use(privacy)).listen(0,'127.0.0.1')
  t.after(()=>server.close())
  await new Promise(resolve=>server.once('listening',resolve))
  const url='http://127.0.0.1:'+server.address().port+'/privacy'
  for(const lang of ['ru','en']){
    const response=await fetch(url+'/'+lang)
    assert.equal(response.status,200)
    assert.equal(response.headers.get('content-language'),lang)
    assert.equal(await response.text(),render(lang))
    assert.match(render(lang),/mailto:ulamuyaman@gmail.com/)
  }
  assert.equal((await fetch(url,{method:'POST'})).status,405)
})

test('Support pages link to the developer and localized policy', () => {
  for (const lang of ['ru', 'en']) {
    const html = render(lang, 'support')
    assert.ok(html.includes('href="/privacy/' + lang + '"'))
    assert.ok(html.includes('href="mailto:ulamuyaman@gmail.com"'))
    assert.ok(html.includes('href="/support/en"') && html.includes('href="/support/ru"'))
    assert.ok(!html.includes('undefined'))
  }
})
