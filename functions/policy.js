const email = 'ulamuyaman@gmail.com'
const text = {
  en: {
    title: 'Privacy policy', updated: 'Updated December 27, 2026',
    intro: 'Your diary stays on your device. You decide when to save a copy or share a report.',
    note: 'No account required', contact: 'Contact the developer',
    help: 'For privacy questions or requests, email the BMI Calculator developer. Please leave health records out of your message.',
    sections: [
      ['What you enter', 'You choose what to record. This can include height, weight, age, sex for energy estimates, body measurements, goals, meals, nutrients, water, steps and workouts. The app uses these values to calculate BMI and energy estimates, show trends and track progress. Calculations run on your device.'],
      ['Where your data lives', 'BMI Calculator saves your diary and preferences in local app storage. It does not upload health records to Firebase or sync them across devices. Your operating system may include app data in device backups, depending on your settings. We do not sell your data or use it for advertising.'],
      ['Permissions and reminders', 'Notifications are optional. If you enable reminders, the device schedules them locally. Their text may appear on your lock screen. You can switch them off in the app or in system settings. Steps and workouts are entered manually. The app does not read Apple Health or Health Connect.'],
      ['Backups and PDF reports', 'A JSON backup contains your records and settings. A PDF shows a summary for the period you select. Neither file is encrypted by the app. You choose the destination in the system share menu. A service you select handles the file under its own privacy policy. Only restore trusted backups. Confirming a restore replaces your current diary and settings.'],
      ['Technical services', 'The app initializes Google Firebase Core for project configuration. No Firebase Analytics or Crashlytics SDK is enabled. Opening this page sends technical information such as your IP address, browser and requested URL to Google Firebase Hosting to deliver and secure the page. This page uses no tracking cookies or advertising scripts.', 'Google privacy policy'],
      ['Retention and deletion', 'Local records remain until you delete them, replace them with a backup or clear app storage. To erase the diary, profile, preferences and reminders, open Profile → Data & privacy → Delete all data and confirm. Delete exported files, shared copies and system backups separately in the services where you saved them.'],
      ['Questions and updates', 'If you email us, we use your address and message to respond, keeping them only as long as needed to handle the request or meet legal obligations. Changes to this policy will appear here with a revised date.']
    ]
  },
  ru: {
    title: 'Политика конфиденциальности', updated: 'Обновлено 27 декабря 2026 года',
    intro: 'Дневник хранится на вашем устройстве. Вы решаете, когда сохранить копию или поделиться отчётом.',
    note: 'Без регистрации', contact: 'Связаться с разработчиком',
    help: 'По вопросам обработки данных напишите разработчику BMI Calculator. Пожалуйста, не прикладывайте сведения о здоровье к письму.',
    sections: [
      ['Какие данные вы вводите', 'Вы сами выбираете, что записывать. Это могут быть рост, вес, возраст, пол для расчёта расхода энергии, замеры тела, цели, питание, нутриенты, вода, шаги и тренировки. Приложение использует эти сведения для расчёта ИМТ и расхода энергии, построения графиков и отслеживания прогресса. Расчёты выполняются на устройстве.'],
      ['Где хранятся данные', 'BMI Calculator сохраняет дневник и настройки в локальной памяти приложения. Записи о здоровье не передаются в Firebase и не синхронизируются между устройствами через приложение. В зависимости от ваших настроек операционная система может включать данные приложения в резервные копии устройства. Мы не продаём данные и не используем их для рекламы.'],
      ['Разрешения и напоминания', 'Уведомления можно включить по желанию. Устройство планирует их локально. Текст напоминаний может появляться на заблокированном экране. Отключить их можно в приложении или настройках системы. Шаги и тренировки вводятся вручную. Приложение не читает данные Apple Health и Health Connect.'],
      ['Резервные копии и PDF', 'Копия в формате JSON содержит записи и настройки. В PDF входит сводка за выбранный период. Приложение не шифрует эти файлы. Вы сами выбираете получателя или место хранения в системном меню. Выбранный сервис обрабатывает файл по своим правилам. Восстанавливайте данные только из доверенных копий. После подтверждения копия заменит текущий дневник и настройки.'],
      ['Технические сервисы', 'Приложение запускает Google Firebase Core для настройки подключения к проекту. Модули Firebase Analytics и Crashlytics не подключены. При открытии этой страницы Google Firebase Hosting получает технические сведения, включая IP-адрес, информацию о браузере и адрес страницы, чтобы отобразить и защитить её. Здесь нет отслеживающих файлов cookie и рекламных скриптов.', 'Политика конфиденциальности Google'],
      ['Срок хранения и удаление', 'Записи хранятся на устройстве, пока вы не удалите их, не восстановите другую копию или не очистите хранилище приложения. Чтобы удалить дневник, профиль, настройки и напоминания, откройте «Профиль → Данные и приватность → Удалить все данные» и подтвердите действие. Экспортированные файлы, отправленные копии и системные резервные копии удаляются отдельно там, где вы их сохранили.'],
      ['Обращения и изменения', 'Если вы пишете нам, мы используем адрес и текст письма для ответа. Храним их, пока это нужно для решения вопроса или выполнения требований закона. При изменении политики мы опубликуем новую редакцию на этой странице и обновим дату.']
    ]
  }
}

const headers = {
  'Content-Security-Policy': "default-src 'none'; style-src 'unsafe-inline'; frame-ancestors 'none'; base-uri 'none'; form-action 'none'",
  'Referrer-Policy': 'no-referrer',
  'X-Content-Type-Options': 'nosniff',
  'Cache-Control': 'public, max-age=300'
}

const css = require('node:fs').readFileSync(__dirname + '/style.css', 'utf8')
function render(lang, page = 'privacy') {
  const support = page === 'support'
  const t = support ? require('./support')[lang] : text[lang]
  const call = '<a href="mailto:' + email + '">' + email + ' ↗</a>'
  return `<!doctype html>
<html lang="${lang}"><head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>${t.title} · BMI Calculator</title>
<style>${css}</style></head><body>
<header><strong><svg viewBox="0 0 48 48" width="38" height="38" aria-hidden="true" fill="none" stroke-linecap="round" stroke-width="4"><path d="M5 30a20 20 0 0 1 38 0" stroke="#a6c9ff"/><path d="M12 33a13 13 0 0 1 24 0" stroke="#bcaaff"/><circle cx="24" cy="33" r="3.5" fill="#eef6ff"/></svg>BMI Calculator</strong>
<nav>${['en','ru'].map(code => `<a href="/${page}/${code}" lang="${code}" aria-label="${code==='ru'?'Русский':'English'}" ${lang===code?'aria-current="page"':''}>${code.toUpperCase()}</a>`).join('')}</nav></header>
<main><div class="hero"><span>${t.note}</span><h1>${t.title}</h1><p>${t.intro}</p>${support ? call : `<time datetime="2026-12-27">${t.updated}</time>`}</div>
<article>${t.sections.map(([title,body,link],i)=>`<section><small>0${i+1}</small><div><h2>${title}</h2><p>${body}</p>${link?`<a href="https://policies.google.com/privacy?hl=${lang}">${link} ↗</a>`:''}</div></section>`).join('')}</article>
<footer><h2>${t.contact}</h2><p>${t.help}</p>${call}${support ? `<p><a href="/privacy/${lang}">${text[lang].title}</a></p>` : ''}</footer></main>
</body></html>`
}
module.exports = {render,headers}
