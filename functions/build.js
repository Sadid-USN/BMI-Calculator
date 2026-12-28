const {render} = require('./policy')
const fs = require('node:fs')
for (const page of ['privacy', 'support']) {
  const out = __dirname + '/../privacy-public/' + page
  fs.mkdirSync(out, {recursive: true})
  for (const lang of ['en', 'ru']) {
    fs.writeFileSync(out + '/' + lang + '.html', render(lang, page))
  }
  fs.writeFileSync(out + '/index.html', render('en', page))
}
