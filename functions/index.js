const {onRequest} = require('firebase-functions/v2/https')
const {render, headers} = require('./policy')

exports.privacy = onRequest({
  region: 'us-central1', invoker: 'public', maxInstances: 2, timeoutSeconds: 10
}, (req, res) => {
  if (!['GET','HEAD'].includes(req.method)) return res.set('Allow','GET, HEAD').status(405).end()
  const language = req.path.split('/').filter(Boolean).pop()
  const lang = ['en','ru'].includes(language) ? language : req.acceptsLanguages('en','ru') || 'en'
  res.set(headers).set('Content-Language',lang).vary('Accept-Language').send(render(lang))
})
