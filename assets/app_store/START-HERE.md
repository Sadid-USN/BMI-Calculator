# BMI Calculator · App Store Connect

Подготовлено 28 декабря 2026 года для Sadid Idibekov.

## Карточка

| Поле | Значение |
|---|---|
| Platform | iOS, iPhone и iPad |
| Bundle ID | com.darulasar.bmicalc |
| Version / Build | 1.0.6 / 8 |
| Minimum OS | iOS 15.0 |
| Primary language | English (U.S.) |
| Primary category | Health & Fitness |
| SKU для новой карточки | BMI-CALC-IOS-001 |
| Copyright | 2026 Sadid Idibekov |
| Контакт поддержки | ulamuyaman@gmail.com |
| Лицензия | Стандартное [соглашение Apple](https://www.apple.com/legal/internet-services/itunes/dev/stdeula/) при отсутствии собственной лицензии |

SKU и основной язык предложены для новой карточки. Если карточка уже существует, выберите её по Bundle ID и проверьте последнюю версию и номер сборки в TestFlight. Доступность названия определяет App Store Connect. Цена и страны распространения требуют решения владельца. Для первого запуска рекомендуется ручной выпуск после проверки.

## Материалы

- [Английская карточка](en-US/metadata.txt) содержит готовые значения полей. Если это первая версия в App Store, поле What’s New не нужно. Для обновления используйте [описание изменений](whats-new.txt) после сверки с предыдущей iOS-версией.
- В en-US лежит по восемь вертикальных PNG для каждого раздела. При загрузке выберите [размер дисплея Apple](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/) и добавляйте файлы по номерам.
  - [iPhone 6,1″ или 6,3″](en-US/iphone/) — 1206 × 2622.
  - [iPhone Duo, внутренний экран](en-US/iphone-duo/) — 2007 × 2853.
  - [iPad 13″](en-US/ipad/) — 2048 × 2732.
- Иконка уже встроена в IPA. Версия в папке материалов предназначена для сверки.
- Поддержка [EN](https://bmi-calculator-c44ad.web.app/support/en). Политика [EN](https://bmi-calculator-c44ad.web.app/privacy/en).
- Для App Review вставьте [Review-notes.txt](Review-notes.txt). Вход не требуется. Укажите актуальный номер телефона для связи с ревьюером и подтвердите адрес электронной почты.

## Анкеты для проверенной сборки

Ответы ниже — рекомендации по коду. Владелец подтверждает фактическую практику обработки данных, права на контент и статус продавца.

**App Privacy.** Предварительный ответ на вопрос о сборе данных в приложении — No, we do not collect data from this app. Трекинг отсутствует. Дневник хранится в SQLite, отметки о шагах и тренировках вводятся вручную, уведомления локальные. Облачной синхронизации, HealthKit, рекламы, Analytics и Crashlytics нет. Пользователь сам выбирает файл и получателя при экспорте. Страницы поддержки и политики открываются во внешнем браузере. Не путайте хранение на устройстве с отправкой сведений разработчику. Пересмотрите ответы при изменении SDK, сервера или практики поддержки. [Определения Apple](https://developer.apple.com/app-store/app-privacy-details/) и [раскрытие Firebase Core](https://firebase.google.com/docs/ios/app-store-data-collection).

**Age Ratings.** Health or Wellness Topics — Yes, приложение позволяет учитывать калории и тренировки. Medical or Treatment Information — рекомендуется None для дневника без диагностики и лечения. Подтвердите эту оценку по фактической версии. Нет бесконтрольного встроенного веб-браузера, рекламы, чатов, публичного пользовательского контента, азартных игр или насилия. Не отмечайте Made for Kids. Возрастной рейтинг рассчитает Apple по анкете. [Определения категорий](https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions/).

**Export Compliance.** В Info.plist указано ITSAppUsesNonExemptEncryption = false. В собственной логике SHA-256 используется только для контроля целостности локальной копии. При добавлении шифрования, защищённого обмена или новых SDK снова проверьте [анкету Apple](https://developer.apple.com/help/app-store-connect/reference/app-information/export-compliance-documentation-for-encryption/).

**Content Rights.** Проверьте права на используемые иллюстрации, звуки, материалы и лицензии перед подтверждением. Не заявляйте медицинскую сертификацию. Статус продавца в ЕС заполните в разделе Business по фактическому статусу владельца.

## Отправка

1. В [App Store Connect](https://appstoreconnect.apple.com/apps) выберите приложение или создайте карточку для зарегистрированного Bundle ID.
2. Загрузите подписанный IPA через [Transporter](https://apps.apple.com/app/transporter/id1450874784) или отправьте архив из Xcode Organizer. Используйте один способ.
3. Дождитесь обработки и проверьте предупреждения Apple. Проверьте через TestFlight запуск, поворот на iPad, напоминания, экспорт и восстановление на тестовых данных.
4. Выберите сборку, добавьте английскую карточку, заполните анкеты и контакты. Проверьте цену и доступность. Перед отправкой сверяйтесь с [правилами App Review](https://developer.apple.com/app-store/review/guidelines/).
5. Add for Review → Submit for Review отправляет приложение на проверку. Автоматическая отправка или публикация не выполнялась.
