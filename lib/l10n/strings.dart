import '../services/update_service.dart';

class S {
  final String lang;
  const S(this.lang);

  bool get isRu => lang == 'ru';

  String get appTitle => 'Inha App';
  String get appSubtitle =>
      isRu ? 'eClass • INS • Расписание' : 'eClass • INS • Timetable';
  String get portalHeader => 'IUT PORTAL';
  String get campusFooter => isRu
      ? 'Inha University in Tashkent • Данные только на устройстве'
      : 'Inha University in Tashkent • Data stays on your device';
  String get appVersion => 'v${UpdateService.currentVersion}';

  // Navigation
  String get navCourses => isRu ? 'Курсы' : 'Courses';
  String get navAssignments => isRu ? 'Задания' : 'Assignments';
  String get navTimetable => isRu ? 'Расписание' : 'Timetable';
  String get navIns => 'INS';
  String get navSettings => isRu ? 'Настройки' : 'Settings';

  // Login
  String get loginTitle => isRu ? 'Вход в Inha' : 'Sign in to Inha';
  String get loginSubtitle => isRu
      ? 'Все данные хранятся только на вашем телефоне'
      : 'All data is stored exclusively on your device';
  String get loginTagline => isRu
      ? 'Ваши курсы, оценки и расписание в одном месте'
      : 'Your classes, grades, and schedule in one place';
  String get studentId =>
      isRu ? 'Student ID (например U2210001)' : 'Student ID (e.g. U2210001)';
  String get studentIdLabel => 'Student ID';
  String get portalIdTag => 'Portal ID';
  String get requiredTag => isRu ? 'Обязательно' : 'Required';
  String get autoSyncTag => 'Auto-Sync';
  String get insSyncHelper => isRu
      ? 'Для автоматической синхронизации оценок и транскрипта'
      : 'For automatic grade and transcript sync';
  String get enterStudentIdHint => 'U2210001';
  String get enterEclassPasswordHint =>
      isRu ? 'Введите пароль eClass' : 'Enter eClass password';
  String get enterInsPasswordHint =>
      isRu ? 'Введите пароль INS' : 'Enter INS password';
  String get eclassPassword => isRu ? 'Пароль eClass' : 'eClass Password';
  String get insPasswordOptional =>
      isRu ? 'Пароль INS (необязательно)' : 'INS Password (optional)';
  String get signIn => isRu ? 'Войти' : 'Sign in';
  String get signingIn => isRu ? 'Выполняется вход...' : 'Signing in...';
  String get loginFailed => isRu
      ? 'Неверный логин или пароль eClass, либо нет сети'
      : 'Invalid eClass credentials or network error';
  String get fieldRequired => isRu ? 'Обязательное поле' : 'Required field';

  // Courses & Course Detail
  String get coursesEmpty => isRu
      ? 'Курсы не найдены. Потяните вниз для обновления.'
      : 'No courses found. Pull down to refresh.';
  String get currentSemester => isRu ? 'Текущий' : 'Current';
  String get allCourses => isRu ? 'Все курсы' : 'All courses';
  String get welcomeBack => isRu ? 'С возвращением' : 'Welcome back';
  String helloUser(String name) => isRu ? 'Привет, $name' : 'Hello, $name';
  String yearLabel(String yr) => isRu ? '$yr курс' : 'Year $yr';
  String tasksDueCount(int n) {
    if (!isRu) return n == 1 ? '1 task due' : '$n tasks due';
    final mod100 = n % 100;
    final mod10 = n % 10;
    if (mod10 == 1 && mod100 != 11) return '$n задание';
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
      return '$n задания';
    }
    return '$n заданий';
  }

  String get allCaughtUp => isRu ? 'Всё сдано ✓' : 'All caught up ✓';
  String get tapCourseHint => isRu
      ? 'Выберите курс, чтобы открыть материалы и задания'
      : 'Select a course to view lecture slides & assignments';
  String get archiveTag => isRu ? 'Архив' : 'Archive';
  String get currentCourseTag => isRu ? 'Активный курс' : 'Active Course';

  String get tabAssignments => isRu ? 'Задания' : 'Assignments';
  String get tabGrades => isRu ? 'Оценки' : 'Grades';
  String get tabAttendance => isRu ? 'Посещаемость' : 'Attendance';
  String get tabFiles => isRu ? 'Файлы' : 'Files';
  String get syllabus => isRu ? 'Силлабус' : 'Syllabus';
  String get openSyllabus => isRu ? 'Открыть силлабус' : 'Open syllabus';
  String get refresh => isRu ? 'Обновить' : 'Refresh';
  String get offlineCache => isRu ? 'Память устройства' : 'On-device storage';

  String get courseDetailTitle => isRu ? 'О курсе' : 'Course Detail';
  String get attendanceRecord => isRu ? 'Посещаемость' : 'Attendance Record';
  String get attendanceThreshold => isRu
      ? 'Минимум 80% для допуска к экзамену'
      : 'Threshold minimum: 80% to sit final';
  String get statusSafe => isRu ? 'Статус: В норме' : 'Status: Safe';
  String get statusAtRisk => isRu ? 'Статус: Ниже 80%' : 'Status: Below 80%';
  String get savedOffline => isRu ? 'Сохранено офлайн' : 'Saved offline';
  String filesCount(int n) => isRu ? '$n файлов' : '$n Files';
  String get courseMaterials => isRu ? 'Материалы курса' : 'Course Materials';
  String get submitWork => isRu ? 'Сдать файл' : 'Submit work';

  // Assignments
  String get filterAll => isRu ? 'Все' : 'All';
  String get filterPending => isRu ? 'Несданные' : 'Pending';
  String get filterSubmitted => isRu ? 'Сданные' : 'Submitted';
  String get filterGraded => isRu ? 'С оценкой' : 'Graded';
  String get noAssignments => isRu ? 'Заданий нет' : 'No assignments';
  String assignmentsAttention(int n) {
    if (n == 0) {
      return isRu
          ? 'Все текущие задания сданы'
          : 'All current assignments submitted';
    }
    return isRu
        ? '${tasksDueCount(n)} требуют внимания'
        : '$n ${n == 1 ? "task needs" : "tasks need"} your attention';
  }

  String get completionPace => isRu ? 'Прогресс сдачи' : 'Completion Pace';
  String percentFinished(int pct) =>
      isRu ? '$pct% выполнено' : '$pct% Finished';
  String completedOf(int done, int total) =>
      isRu ? '$done из $total сдано' : '$done of $total completed';
  String dueIn7Days(int n) =>
      isRu ? '$n в ближайшие 7 дн.' : '$n due in 7 days';
  String get allCaughtUpTitle => isRu ? 'Всё выполнено!' : 'All caught up!';
  String get allCaughtUpBody => isRu
      ? 'В этой категории нет заданий. Отличная работа!'
      : 'No assignments found in this category.';
  String get noSubmissionYet =>
      isRu ? 'Файл ещё не отправлен' : 'No submission yet';
  String get openInEclass => isRu ? 'Открыть в eClass' : 'Open in eClass';
  String get overdueLabel => isRu ? 'Просрочено' : 'Overdue';
  String get dueSoonLabel => isRu ? 'Скоро дедлайн' : 'Urgent';
  String get submitSolution => isRu ? 'Сдать файл' : 'Submit Solution';

  String get dueLabel => isRu ? 'Срок' : 'Due';
  String get submitted => isRu ? 'Сдано' : 'Submitted';
  String get notSubmitted => isRu ? 'Не сдано' : 'Pending';
  String get uploadFile => isRu ? 'Сдать файл' : 'Submit file';
  String get uploading => isRu ? 'Загрузка файла...' : 'Uploading file...';
  String get uploadSuccess =>
      isRu ? 'Файл успешно отправлен!' : 'File uploaded successfully!';
  String get download => isRu ? 'Скачать' : 'Download';
  String get downloaded => isRu ? 'Скачано' : 'Downloaded';
  String get noFiles => isRu ? 'Файлов нет' : 'No files';
  String get noGrades => isRu ? 'Оценок пока нет' : 'No grades yet';

  // Attendance
  String get attendanceUnavailable =>
      isRu ? 'Данные о посещаемости недоступны' : 'Attendance data unavailable';
  String get present => isRu ? 'Присутствие' : 'Present';
  String get absent => isRu ? 'Пропуск' : 'Absent';
  String get lateLabel => isRu ? 'Опоздание' : 'Late';
  String get others => isRu ? 'Другое' : 'Others';
  String get recentSessions => isRu ? 'История занятий' : 'Recent Sessions';

  // Timetable
  String get selectGroup => isRu ? 'Выбрать группу' : 'Select group';
  String get searchGroup => isRu ? 'Поиск группы...' : 'Search group...';
  String get noGroupSelected => isRu
      ? 'Выберите свою группу, чтобы увидеть расписание'
      : 'Select your group to view the timetable';
  String autoGroupBannerTitle(String group) => isRu
      ? 'Группа $group выбрана автоматически'
      : 'Group $group selected automatically';
  String get autoGroupBannerQuestion =>
      isRu ? 'Это ваша группа?' : 'Is this your group?';
  String get autoGroupYesBtn => isRu ? 'Да, верно' : 'Yes';
  String get autoGroupNoBtn => isRu ? 'Нет, выбрать другую' : 'No, pick another';
  String get nextLesson => isRu ? 'Следующая пара' : 'Next Class';
  String get noLessonsToday => isRu ? 'Пар нет' : 'No classes';
  String get examWeekBadge => isRu ? 'ЭКЗАМЕНЫ' : 'EXAMS';
  String get examWeekTitle =>
      isRu ? 'Экзаменационная неделя' : 'Exam Week';
  String get examWeekSubtitle =>
      isRu ? 'На этой неделе пар нет' : 'No classes this week';
  String get examWeekWish => isRu
      ? 'На этой неделе пар нет. Желаем уверенности и отличной сдачи всех экзаменов!'
      : 'There are no classes this week. Wishing you the best of luck on your exams!';
  String get winterBreakBadge => isRu ? 'КАНИКУЛЫ' : 'WINTER BREAK';
  String get winterBreakTitle =>
      isRu ? 'Каникулы до 11.01' : 'Winter Break until Jan 11';
  String get winterBreakSubtitle =>
      isRu ? 'Занятий нет до 11 января' : 'No classes until Jan 11';
  String get winterBreakWish => isRu
      ? 'Занятий нет — каникулы до 11.01. Желаем отлично отдохнуть и хорошо провести каникулы!'
      : 'Classes are paused for winter break until Jan 11. Have a wonderful and restful break!';
  List<String> get dayLabels => isRu
      ? ['Пн', 'Вт', 'Ср', 'Чт', 'Пт']
      : ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
  List<String> get dayFullNames => isRu
      ? ['Понедельник', 'Вторник', 'Среда', 'Четверг', 'Пятница']
      : ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'];
  String widgetDayName(int weekdayIdx) {
    if (weekdayIdx >= 0 && weekdayIdx < dayFullNames.length) {
      return dayFullNames[weekdayIdx];
    }
    if (weekdayIdx == 5) return isRu ? 'Суббота' : 'Saturday';
    if (weekdayIdx == 6) return isRu ? 'Воскресенье' : 'Sunday';
    return dayFullNames.first;
  }
  String dayScheduleTitle(int idx) => isRu
      ? 'Расписание • ${dayFullNames[idx]}'
      : '${dayFullNames[idx]} Schedule';
  String classesCount(int n) {
    if (!isRu) return n == 1 ? '1 Class' : '$n Classes';
    final mod100 = n % 100;
    final mod10 = n % 10;
    if (mod10 == 1 && mod100 != 11) return '$n пара';
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
      return '$n пары';
    }
    return '$n пар';
  }

  List<String> get monthShortNames => isRu
      ? const [
          'янв',
          'фев',
          'мар',
          'апр',
          'май',
          'июн',
          'июл',
          'авг',
          'сен',
          'окт',
          'ноя',
          'дек',
        ]
      : const [
          'Jan',
          'Feb',
          'Mar',
          'Apr',
          'May',
          'Jun',
          'Jul',
          'Aug',
          'Sep',
          'Oct',
          'Nov',
          'Dec',
        ];

  String formatCountdown(int mins) {
    final h = mins ~/ 60;
    final m = mins % 60;
    if (isRu) {
      return h > 0 ? 'через $h ч $m мин' : 'через $m мин';
    }
    return h > 0 ? 'in ${h}h ${m}m' : 'in $m min';
  }

  // INS
  String get insNotConfigured => isRu
      ? 'Введите пароль от INS (ins.inha.uz), чтобы смотреть оценки и транскрипт'
      : 'Enter your INS (ins.inha.uz) password to view grades and transcript';
  String get saveInsPassword => isRu ? 'Сохранить и загрузить' : 'Save & Load';
  String get gpaLabel => 'GPA';
  String get creditsLabel => isRu ? 'Кредиты' : 'Credits';
  String get rankLabel => isRu ? 'Ранг' : 'Rank';
  String get allSemesters => isRu ? 'Все семестры' : 'All Semesters';
  String get insLoadError => isRu
      ? 'Не удалось загрузить данные INS. Проверьте пароль и интернет.'
      : 'Failed to load INS data. Check password and network.';
  String get insPortalTitle => isRu ? 'Портал INS' : 'INS Portal';
  String get insSyncSub => isRu
      ? 'Прямое подключение к ins.inha.uz'
      : 'Direct ins.inha.uz connection';
  String syncUpdatedAgo(String rel) => isRu ? 'Обновлено: $rel' : 'Sync: $rel';
  String get justNow => isRu ? 'только что' : 'just now';
  String minutesAgo(int m) => isRu ? '$m мин назад' : '${m}m ago';
  String hoursAgo(int h) => isRu ? '$h ч назад' : '${h}h ago';
  String daysAgo(int d) => isRu ? '$d д назад' : '${d}d ago';
  String get cumulativeLabel => isRu ? 'Общий' : 'Cumulative';
  String get academicSemesters =>
      isRu ? 'Учебные семестры' : 'Academic Semesters';
  String termsCount(int n) => isRu ? '$n сем.' : '$n Terms';
  String enrolledCourses(int n) => isRu ? 'Предметы ($n)' : 'Courses ($n)';
  String get letterGrading => isRu ? 'Буквенные оценки' : 'Letter Grading';
  String ptsLabel(String pts) => isRu ? '$pts б.' : '$pts pts';

  // Settings
  String get accountSection => isRu ? 'Аккаунт' : 'Account';
  String get appearanceSection =>
      isRu ? 'Оформление (Material 3)' : 'Appearance (Material 3)';
  String get themeLabel => isRu ? 'Тема' : 'Theme';
  String get themeSystem => isRu ? 'Системная' : 'System';
  String get themeLight => isRu ? 'Светлая' : 'Light';
  String get themeDark => isRu ? 'Тёмная' : 'Dark';
  String get dynamicColorLabel => 'Dynamic Color (Material You)';
  String get dynamicColorSub => isRu
      ? 'Адаптировать цвета под обои телефона'
      : 'Adapt colors from device wallpaper';
  String get languageLabel => isRu ? 'Язык' : 'Language';
  String get notificationsSection =>
      isRu ? 'Уведомления и фоновый синк' : 'Notifications & Background Sync';
  String get notifyAssignments =>
      isRu ? 'Дедлайны заданий (за 24ч и 2ч)' : 'Deadline alerts (24h & 2h)';
  String get notifyGrades => isRu ? 'Новые оценки' : 'New grades';
  String get notifyTimetable =>
      isRu ? 'Напоминания о парах (офлайн)' : 'Class reminders (offline)';
  String get reminderOffset => isRu ? 'За сколько до пары' : 'Before class';
  String get bgSyncLabel =>
      isRu ? 'Фоновая проверка eClass' : 'Background eClass sync';
  String get bgSyncSub => isRu
      ? 'Автоматически проверяет новые задания в фоне'
      : 'Automatically checks for new assignments in the background';
  String get bgSyncInterval => isRu ? 'Интервал проверки' : 'Sync interval';
  String get syncNow => isRu ? 'Обновить всё сейчас' : 'Sync everything now';
  String get storageSection => isRu ? 'Память устройства' : 'On-Device Storage';
  String get clearCache => isRu ? 'Очистить кэш данных' : 'Clear cached data';
  String get cacheCleared => isRu ? 'Кэш очищен' : 'Cache cleared';
  String get changeInsPassword =>
      isRu ? 'Изменить пароль INS' : 'Change INS password';
  String get logout => isRu ? 'Выйти из аккаунта' : 'Log out';
  String get logoutConfirm => isRu
      ? 'Удалить учётные данные и локальный кэш с этого устройства?'
      : 'Remove credentials and local cache from this device?';
  String get cancel => isRu ? 'Отмена' : 'Cancel';
  String get confirm => isRu ? 'Подтвердить' : 'Confirm';
  String get save => isRu ? 'Сохранить' : 'Save';

  String get preferencesOverline => isRu ? 'ПАРАМЕТРЫ' : 'PREFERENCES';
  String get settingsSubtitle => isRu
      ? 'Оформление, уведомления и синхронизация'
      : 'Preferences, notifications & sync';
  String get connectedBadge => isRu ? 'Подключён' : 'Connected';
  String get notSetBadge => isRu ? 'Не задан' : 'Not set';
  String get updateInsSub =>
      isRu ? 'Синхронизация оценок и транскрипта' : 'Portal credentials sync';
  String get themeModeTitle => isRu ? 'Режим темы' : 'Theme Mode';
  String get matchWallpaperTitle =>
      isRu ? 'Цвета обоев (Material You)' : 'Match wallpaper colors';
  String get matchWallpaperSub => isRu
      ? 'Адаптирует акценты под системные обои Android'
      : 'Derives expressive dynamic accents from system wallpaper';
  String get displayLanguageTitle =>
      isRu ? 'Язык интерфейса' : 'Display Language';
  String get displayLanguageSub =>
      isRu ? 'Локализация приложения' : 'Portal localized interface';
  String get deadlineRemindersTitle =>
      isRu ? 'Напоминания о дедлайнах' : 'Deadline reminders';
  String get deadlineRemindersSub => isRu
      ? 'За 24ч и 2ч до срока сдачи задания'
      : '24h & 2h before assignment due date';
  String get classRemindersTitle =>
      isRu ? 'Напоминания о парах' : 'Class reminders';
  String classRemindersBefore(int m) => isRu
      ? 'За $m мин до начала пары (офлайн)'
      : '$m min before lecture starts (offline)';
  String get autoCheckTasksTitle =>
      isRu ? 'Фоновая проверка заданий' : 'Auto-check new tasks';
  String get autoCheckTasksSub =>
      isRu ? 'Автоматическая проверка в фоне' : 'Automatic background checks';
  String get refreshAllNow =>
      isRu ? 'Обновить все данные сейчас' : 'Refresh all data now';
  String get dataPrivacySection =>
      isRu ? 'Данные и хранилище' : 'Data & Storage';
  String get clearOfflineCacheTitle =>
      isRu ? 'Очистить офлайн-кэш' : 'Clear offline cache';
  String offlineCacheSub(String sizeText) => isRu
      ? '$sizeText скачанных файлов и сохранённых данных'
      : '$sizeText of downloaded files & saved data';
  String get logoutPortal =>
      isRu ? 'Выйти из аккаунта' : 'Log out of Inha Portal';
  String get appVersionFooter =>
      'Inha App v${UpdateService.currentVersion} • Tashkent Campus';
  String get localStorageFooter => isRu
      ? 'Хранение только на устройстве • Прямое подключение к eClass & INS'
      : 'Stored on Your Device • Direct Connection to eClass & INS';

  // Unified password & INS UX
  String get loginSamePasswordNote => isRu
      ? 'Этот пароль автоматически используется для eClass и портала INS.'
      : 'Your eClass password is also used for the INS portal.';
  String get insNoData => isRu
      ? 'На портале INS пока нет записей об оценках.'
      : 'INS returned no grade records yet.';
  String get insOverridePasswordBtn =>
      isRu ? 'Указать другой пароль INS' : 'Use custom INS password';
  String get insAutoPasswordBadge => isRu ? 'Авто (eClass)' : 'Auto (eClass)';
  String get insOverrideBadge => isRu ? 'Свой пароль' : 'Custom';
  String get insPasswordHintOverride => isRu
      ? 'Оставьте пустым, чтобы использовать пароль eClass'
      : 'Leave empty to use your eClass password';
  String get retryLabel => isRu ? 'Повторить' : 'Retry';

  // Course Detail — Stitch Assignments / Grades / Files
  String get assignmentsProgressTitle =>
      isRu ? 'Прогресс по заданиям' : 'Assignment Completion';
  String completedOfTotal(int done, int total) =>
      isRu ? '$done из $total выполнено' : '$done of $total completed';
  String get hideCompletedLabel => isRu ? 'Скрыть сданные' : 'Hide completed';

  String get currentStandingLabel => isRu ? 'ТЕКУЩИЙ ИТОГ' : 'CURRENT STANDING';
  String get courseTotalLabel => isRu ? 'Итог по курсу' : 'Course Total';
  String get syllabusWeightsTitle =>
      isRu ? 'Разбивка по весам' : 'Syllabus Weight Breakdown';
  String get weightCol => isRu ? 'Вес' : 'Weight';
  String get scoreCol => isRu ? 'Оценка' : 'Score';
  String get rangeCol => isRu ? 'Диапазон' : 'Range';
  String get percentCol => isRu ? 'Процент' : 'Percent';
  String categoryItemsCount(int n) => isRu ? '$n поз.' : '$n items';
  String get itemsPending =>
      isRu ? 'Оценок по этой категории пока нет' : 'No items recorded yet';

  String get offlineStorageTitle =>
      isRu ? 'Офлайн-материалы' : 'Offline Materials';
  String offlineFilesCount(int cached, int total) => isRu
      ? 'Скачано $cached из $total файлов'
      : '$cached of $total files saved offline';
  String get searchMaterialsHint =>
      isRu ? 'Поиск файлов курса...' : 'Search course files...';
  String get filterLectures => isRu ? 'Слайды' : 'Slides';
  String get filterLabs => isRu ? 'Практика' : 'Labs & Code';
  String get filterDocuments => isRu ? 'Документы' : 'Documents';
  String get filterOffline => isRu ? 'Офлайн' : 'Offline';
  String downloadAllCount(int n) =>
      isRu ? 'Скачать все ($n)' : 'Download all ($n)';
  String downloadingAllProgress(int done, int total) =>
      isRu ? 'Скачивание $done/$total...' : 'Downloading $done/$total...';
  String get downloadedLocallyBadge => isRu ? 'На устройстве' : 'Saved offline';

  // Assignment Detail (Stitch #12)
  String get assignmentDetailTitle => isRu ? 'О задании' : 'Assignment Detail';
  String get problemStatement => isRu ? 'Условие задания' : 'Problem Statement';
  String get noDescriptionProvided => isRu
      ? 'Текстовое описание не указано в eClass.'
      : 'No description provided in eClass.';
  String get attachedFiles => isRu ? 'Прикреплённые файлы' : 'Attached Files';
  String get submissionPortal =>
      isRu ? 'Отправка решения' : 'Submission Portal';
  String get submittedFilesLabel =>
      isRu ? 'Отправленные файлы' : 'Submitted Files';
  String get professorFeedback =>
      isRu ? 'Комментарий преподавателя' : 'Instructor Feedback';
  String get pickFileToUpload =>
      isRu ? 'Выбрать файл с устройства' : 'Choose solution file';
  String get changeFile => isRu ? 'Заменить файл' : 'Replace file';
  String maxPointsLabel(String pts) => isRu ? 'Макс. $pts б.' : '$pts Pts Max';
  String get timeLeftLabel => isRu ? 'ОСТАЛОСЬ' : 'TIME LEFT';
  String get statusBentoLabel => isRu ? 'СТАТУС' : 'STATUS';
  String get maxScoreLabel => isRu ? 'МАКС. БАЛЛ' : 'MAX SCORE';
  String get gradeBentoLabel => isRu ? 'ОЦЕНКА' : 'GRADE';
  String get gradedAssignmentSub =>
      isRu ? 'Оцениваемое задание' : 'Graded assignment';
  String dueShortPrefix(String due) => isRu ? 'До $due' : 'Due $due';
  String dueInShort(int d, int h, int m) {
    if (d > 0) return isRu ? '$dд $hч' : '${d}d ${h}h';
    if (h > 0) return isRu ? '$hч $mм' : '${h}h ${m}m';
    return isRu ? '$m мин' : '${m}m';
  }
  String dueInCountdown(int d, int h, int m) {
    if (d > 0) return isRu ? 'Осталось $dд $hч' : '${d}d ${h}h remaining';
    if (h > 0) return isRu ? 'Осталось $hч $mм' : '${h}h ${m}m remaining';
    return isRu ? 'Осталось $m мин' : '$m min remaining';
  }

  String get noDeadlineSet =>
      isRu ? 'Без жёсткого дедлайна' : 'No deadline set';
  String get uploadOnlyInWebHint => isRu
      ? 'Отправка файлов для этого задания доступна только на сайте eClass.'
      : 'File upload for this task is available on the eClass website.';

  // Hide / Dismiss Deadlines & Assignment Details
  String get hideDeadline => isRu ? 'Скрыть задание' : 'Hide assignment';
  String get hideAssignment => isRu ? 'Скрыть задание' : 'Hide assignment';
  String get restoreDeadline => isRu ? 'Вернуть' : 'Restore';
  String get hiddenFilter => isRu ? 'Скрытые' : 'Hidden';
  String get deadlineHiddenToast => isRu
      ? 'Задание скрыто из активных'
      : 'Assignment hidden from active list';
  String get deadlineRestoredToast =>
      isRu ? 'Задание возвращено' : 'Assignment restored';
  String get undoLabel => isRu ? 'Отменить' : 'Undo';
  String get hiddenBadge => isRu ? 'Скрыто' : 'Hidden';
  String get noInstructorComment =>
      isRu ? 'Комментария от преподавателя нет' : 'No comment from instructor';
  String get viewDetailsLabel => isRu ? 'Подробнее' : 'View Details';
  String get gradedLabel => isRu ? 'Оценено' : 'Graded';
  String get deadlineSectionLabel => isRu ? 'Срок сдачи' : 'Deadline';
  String get openInEclassShort => 'eClass';

  // Completion Breakdown Sheet
  String get progressBreakdownTitle =>
      isRu ? 'Детализация прогресса' : 'Completion Breakdown';
  String get byStatusLabel => isRu ? 'ПО СТАТУСУ' : 'BY STATUS';
  String get byCourseLabel => isRu ? 'ПО КУРСАМ' : 'BY COURSE';
  String get tapToFilterHint => isRu
      ? 'Нажмите на статус или курс для перехода'
      : 'Tap a status or course to jump in';
  String get noPendingInCourse =>
      isRu ? 'Все задания сданы' : 'All tasks submitted';

  // Syllabus Weights
  String get fromSyllabusBadge => isRu ? 'Из силлабуса' : 'From Syllabus';

  // Cross-Navigation & Info Sheets
  String get classDetailsTitle => isRu ? 'Занятие' : 'Class Session';
  String get transcriptDetailsTitle =>
      isRu ? 'Запись транскрипта' : 'Transcript Record';
  String copiedToast(String label) =>
      isRu ? 'Скопировано: $label' : 'Copied: $label';
  String get creditsFullLabel => isRu ? 'Кредиты' : 'Credits';
  String get courseTypeLabel => isRu ? 'Тип курса' : 'Category';
  String get semesterLabel => isRu ? 'Семестр' : 'Semester';
  String get professorLabel => isRu ? 'Преподаватель' : 'Instructor';
  String get classroomLabel => isRu ? 'Аудитория' : 'Classroom';
  String get groupsLabel => isRu ? 'Группы' : 'Groups';
  String get openCourseBtn => isRu ? 'Открыть курс' : 'Open Course';

  // Haptics
  String get hapticsTitle => isRu ? 'Тактильный отклик' : 'Haptic feedback';
  String get hapticsSub => isRu
      ? 'Лёгкая вибрация при переключениях и действиях'
      : 'Subtle tactile vibration on taps and switches';

  // Notifications & Diagnostics
  String get gradeAlertsTitle => isRu ? 'Новые оценки' : 'New grade alerts';
  String get gradeAlertsSub => isRu
      ? 'Уведомлять при появлении или изменении оценок в eClass и INS'
      : 'Alert when course or INS grades update';
  String get customNotificationsTitle =>
      isRu ? 'Настройка уведомлений' : 'Notification Preferences';
  String get notificationsMasterTitle =>
      isRu ? 'Уведомления приложения' : 'App notifications';
  String notificationsMasterOnSub(int active, int total) => isRu
      ? 'Активно категорий: $active из $total'
      : '$active of $total categories active';
  String get notificationsMasterOffSub => isRu
      ? 'Все уведомления и фоновые оповещения выключены'
      : 'All alerts and background notifications are paused';
  String notifSummaryActive(int active, int total, String? intervalLabel) {
    if (intervalLabel == null || intervalLabel.isEmpty) {
      return isRu
          ? 'Включено $active из $total категорий'
          : '$active of $total categories active';
    }
    return isRu
        ? 'Включено $active из $total • проверка каждые $intervalLabel'
        : '$active of $total active • check every $intervalLabel';
  }

  String get notifSummaryPaused =>
      isRu ? 'Все уведомления отключены' : 'All notifications muted';
  String get notifOffBadge => isRu ? 'Выкл' : 'Off';

  String get notifAssignmentsGroup => isRu ? 'Задания' : 'Assignments';
  String get notifAcademicsGroup =>
      isRu ? 'Оценки и посещаемость' : 'Grades & Attendance';
  String get notifScheduleGroup => isRu ? 'Расписание' : 'Schedule';
  String get notifBgSyncGroup => isRu ? 'Фоновая проверка' : 'Background Sync';
  String get notifDiagnosticsGroup => isRu ? 'Проверка работы' : 'Diagnostics';

  String get notifyNewAssignmentsTitle =>
      isRu ? 'Новые задания' : 'New assignments';
  String get notifyNewAssignmentsSub => isRu
      ? 'Уведомлять при публикации нового задания на eClass'
      : 'Alert when a new assignment is posted on eClass';
  String get notifyAssignmentUpdatesTitle =>
      isRu ? 'Изменения в заданиях' : 'Assignment updates';
  String get notifyAssignmentUpdatesSub => isRu
      ? 'Перенос дедлайна или новый отзыв преподавателя'
      : 'Due date changes or new instructor feedback';
  String get notifyAttendanceTitle =>
      isRu ? 'Обновления посещаемости' : 'Attendance updates';
  String get notifyAttendanceSub => isRu
      ? 'Новые отметки, пропуски, опоздания и порог < 80%'
      : 'New marks, absences, lates & below-80% warnings';
  String get notifyAttendanceShort => isRu ? 'Посещаемость' : 'Attendance';
  String get notifyNewAssignmentsShort =>
      isRu ? 'Новые задания' : 'New tasks';
  String get notifyAssignmentUpdatesShort =>
      isRu ? 'Изменения заданий' : 'Task updates';
  String get notifyGradesShort => isRu ? 'Оценки' : 'Grades';

  String get sharedSyncIntervalLabel =>
      isRu ? 'Общий интервал проверки' : 'Shared check interval';
  String get sharedSyncIntervalSub => isRu
      ? 'Единый интервал фоновой проверки всех выбранных категорий'
      : 'Single background check interval for all tracked categories';
  String sharedSyncTrackedHint(List<String> labels) => isRu
      ? 'Отслеживается каждые ${labels.join(', ')}'
      : 'Tracked: ${labels.join(', ')}';
  String get sharedSyncTrackedPrefix => isRu ? 'Проверяется в фоне' : 'Tracked in background';
  String get bgSyncSelectSourcesTitle =>
      isRu ? 'Что проверять в фоне' : 'What to check in background';
  String get bgSyncSelectSourcesSub => isRu
      ? 'Отключённые пункты проверяются только при открытии приложения'
      : 'Unchecked items only sync when you open the app';
  String get sharedSyncNoneTrackedHint => isRu
      ? 'Ни одна категория не выбрана для фона — фоновая проверка на паузе'
      : 'No background sources selected — background sync is paused';

  String syncIntervalShort(int minutes) {
    if (minutes < 60) return isRu ? '$minutesм' : '${minutes}m';
    final hours = minutes ~/ 60;
    return isRu ? '$hoursч' : '${hours}h';
  }

  String syncIntervalSemantic(int minutes) {
    if (minutes < 60) return isRu ? '$minutes минут' : '$minutes minutes';
    final hours = minutes ~/ 60;
    if (!isRu) return hours == 1 ? '1 hour' : '$hours hours';
    if (hours == 1) return '1 час';
    if (hours >= 2 && hours <= 4) return '$hours часа';
    return '$hours часов';
  }

  String notifDeadlineMoved(String newDue) => isRu
      ? 'Дедлайн перенесён: $newDue'
      : 'Deadline updated: $newDue';
  String get notifFeedbackUpdated =>
      isRu ? 'Добавлен отзыв преподавателя' : 'Instructor feedback posted';
  String notifAttendanceSummary({
    required int presentDelta,
    required int absentDelta,
    required int lateDelta,
    required int othersDelta,
    required double percentage,
    required bool belowThreshold,
  }) {
    final parts = <String>[];
    if (presentDelta > 0) {
      parts.add(isRu ? '+$presentDelta присут.' : '+$presentDelta present');
    }
    if (absentDelta > 0) {
      parts.add(isRu ? '+$absentDelta пропуск' : '+$absentDelta absent');
    }
    if (lateDelta > 0) {
      parts.add(isRu ? '+$lateDelta опозд.' : '+$lateDelta late');
    }
    if (othersDelta > 0) {
      parts.add(isRu ? '+$othersDelta проч.' : '+$othersDelta other');
    }
    final pct = percentage.round();
    final base = parts.isEmpty
        ? (isRu ? 'Обновлена отметка посещаемости' : 'Attendance record updated')
        : parts.join(', ');
    final suffix = belowThreshold
        ? (isRu ? ' • $pct% (ниже 80%!)' : ' • $pct% (below 80%!)')
        : ' • $pct%';
    return '$base$suffix';
  }

  String get testNotificationsTitle =>
      isRu ? 'Проверить уведомления' : 'Test Notifications';
  String get testNotificationsSub => isRu
      ? 'Мгновенный и отложенный тест, статус и расписание'
      : 'Instant & 10s test, permission & scheduled queue';
  String get notifDiagnosticsTitle =>
      isRu ? 'Диагностика уведомлений' : 'Notification Diagnostics';
  String get permissionStatusLabel =>
      isRu ? 'Разрешение системы' : 'System Permission';
  String get permissionGranted => isRu ? 'Разрешено' : 'Granted';
  String get permissionDenied => isRu ? 'Отключено' : 'Denied';
  String get grantPermissionBtn => isRu ? 'Разрешить' : 'Allow';
  String scheduledAlertsCount(int total) =>
      isRu ? '$total в очереди' : '$total scheduled';
  String classAlertsCount(int n) => isRu ? 'Пары: $n' : 'Classes: $n';
  String deadlineAlertsCount(int n) => isRu ? 'Дедлайны: $n' : 'Deadlines: $n';
  String get classesMetricLabel => isRu ? 'Пары' : 'Classes';
  String get deadlinesMetricLabel => isRu ? 'Дедлайны' : 'Deadlines';
  String get scheduledMetricLabel => isRu ? 'В очереди' : 'Scheduled';
  String get sendInstantTestBtn =>
      isRu ? 'Мгновенный тест' : 'Send Instant Test';
  String get schedule10sTestBtn => isRu ? 'Тест через 10с' : 'Test in 10s';
  String get instantTestSentToast =>
      isRu ? 'Тестовое уведомление отправлено!' : 'Test notification sent!';
  String get delayedTestScheduledToast => isRu
      ? 'Уведомление придёт через 10с — можно свернуть приложение'
      : 'Notification scheduled in 10s — try minimizing the app';
  String get delayedTestInexactToast => isRu
      ? 'Разрешите «Будильники и напоминания» в настройках, иначе система задержит тест'
      : 'Allow exact alarms in Android settings so 10s test fires on time';
  String get notifPermissionWarningTitle =>
      isRu ? 'Уведомления заблокированы системой' : 'Notifications Blocked by System';
  String get notifPermissionWarningSub => isRu
      ? 'Разрешите уведомления для приложения, чтобы получать пуши о парах, дедлайнах и оценках.'
      : 'Allow system notifications to receive alerts for classes, deadlines, and grades.';
  String get exactAlarmsTitle =>
      isRu ? 'Точные будильники' : 'Exact Alarms';
  String get exactAlarmsGranted => isRu ? 'Точно' : 'Exact';
  String get exactAlarmsDenied => isRu ? 'С задержкой' : 'Inexact';
  String get exactAlarmsWarningTitle => isRu
      ? 'Напоминания о парах и дедлайнах могут приходить с задержкой'
      : 'Class & Deadline Alerts May Be Delayed';
  String get exactAlarmsWarningSub => isRu
      ? 'На Android 14+ нужно разрешение «Будильники и напоминания», чтобы пуши приходили точно в минуту.'
      : 'Allow "Alarms & reminders" in Android settings so reminders fire on time.';
  String get bgSyncStatusLabel =>
      isRu ? 'Фоновая синхронизация' : 'Background Sync';
  String get bgSyncNeverRun => isRu ? 'Ещё не запускалась' : 'Not run yet';
  String get bgSyncStatusOk => isRu ? 'Успешно' : 'Healthy';
  String get bgSyncStatusRetry => isRu ? 'Повтор после сбоя' : 'Retrying';
  String get bgSyncStatusError => isRu ? 'Ошибка сети' : 'Network error';
  String bgSyncLastRunLabel(String ago) =>
      isRu ? 'Последний запуск: $ago' : 'Last run: $ago';

  // GPA Calculator & Simulator (Stitch)
  String get gpaCalculatorTitle => isRu ? 'Калькулятор GPA' : 'GPA Calculator';
  String get gpaCalculatorCaps => isRu ? 'КАЛЬКУЛЯТОР GPA' : 'GPA CALCULATOR';
  String get gpaCalculatorSub => isRu
      ? 'Прогноз семестрового и общего GPA по шкале 4.5'
      : 'Simulate semester & cumulative GPA (4.5 scale)';
  String get gpaSimulatorTitle =>
      isRu ? 'Симулятор влияния на GPA' : 'GPA Impact Simulator';
  String get gpaSimulatorDesc => isRu
      ? 'Смоделируйте оценку за экзамен и посмотрите, как изменится итоговый GPA по предмету и семестру.'
      : 'Simulate final exam outcomes and preview how they shift your course grade and semester GPA.';
  String get calculateScenariosBtn =>
      isRu ? 'Рассчитать сценарии' : 'Calculate Scenarios';
  String get projectedGpaLabel =>
      isRu ? 'ПРОГНОЗ ОБЩЕГО GPA' : 'PROJECTED CUMULATIVE GPA';
  String get semesterGpaLabel => isRu ? 'GPA за семестр' : 'Semester GPA';
  String get totalCreditsLabel => isRu ? 'Всего кредитов' : 'Total Credits';
  String get currentStandingTitle =>
      isRu ? 'Текущие данные (INS)' : 'Current Standing (INS)';
  String get currentStandingSub => isRu
      ? 'База по завершённым семестрам'
      : 'Baseline from previous semesters';
  String get priorCumGpaLabel => isRu ? 'Текущий GPA' : 'Prior Cumulative GPA';
  String get completedCreditsLabel =>
      isRu ? 'Закрыто кредитов' : 'Completed Credits';
  String get semesterCoursesTitle =>
      isRu ? 'Предметы семестра' : 'Current Semester Courses';
  String coursesCountBadge(int n) {
    if (!isRu) return n == 1 ? '1 course' : '$n courses';
    final mod100 = n % 100;
    final mod10 = n % 10;
    if (mod10 == 1 && mod100 != 11) return '$n предмет';
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
      return '$n предмета';
    }
    return '$n предметов';
  }

  String get addCourseBtn => isRu ? 'Добавить предмет' : 'Add Course';
  String get resetBtn => isRu ? 'Сбросить' : 'Reset';
  String get courseScoreSimTitle =>
      isRu ? 'Симулятор балла по курсу' : 'Course Score Simulator';
  String get expectedRemainingScore =>
      isRu ? 'Оценка за оставшийся итог' : 'Remaining Exam / Work Score';
  String get customCourseHint => isRu ? 'Новый предмет' : 'New Course';
  String crShort(int cr) => isRu ? '$cr кр.' : '$cr cr';
  String get draftStatus =>
      isRu ? 'Черновик (не отправлен)' : 'Draft (not submitted)';
  String get courseGradeSliderLabel =>
      isRu ? 'Предполагаемая оценка' : 'Course Grade';
  String get autoModeBadge => isRu ? 'Авто' : 'Auto';
  String get manualModeBadge => isRu ? 'Вручную' : 'Manual';
  String get resetToAutoHint => isRu ? 'Сбросить в авто' : 'Reset to auto';
  String get fromEclassBadge => 'eClass';
  String get overallCoursePctLabel => isRu ? 'Итог по курсу' : 'Course Overall';
  String get upcomingScheduledLabel =>
      isRu ? 'БЛИЖАЙШИЕ ЗАПЛАНИРОВАННЫЕ' : 'NEXT SCHEDULED ALERTS';
  String get noScheduledAlerts => isRu
      ? 'Запланированных уведомлений пока нет. Выберите группу в Расписании или включите напоминания о дедлайнах.'
      : 'No scheduled alerts yet. Pick a timetable group or enable deadline reminders.';
  String get whatWeNotifyTitle =>
      isRu ? 'О чём сообщают уведомления' : 'What Notifications Cover';
  List<String> get whatWeNotifyItems => isRu
      ? const [
          'Начало пар (офлайн): за выбранное число минут до каждой пары недели.',
          'Дедлайны (офлайн): за 24 часа и за 2 часа до сдачи (кроме скрытых).',
          'Новые задания и изменения: новые публикации, перенос дедлайнов и отзывы.',
          'Новые оценки: при обновлении оценок в eClass или портале INS.',
          'Посещаемость: при появлении или изменении отметок и снижении ниже 80%.',
        ]
      : const [
          'Class Reminders (offline): weekly alerts before each group lecture.',
          'Assignment Deadlines (offline): 24h & 2h before due date (excludes hidden).',
          'New Tasks & Updates: newly posted tasks, moved deadlines, and feedback.',
          'Grade Updates: when new grades appear on eClass or INS sync.',
          'Attendance Updates: new or changed attendance marks and < 80% alerts.',
        ];

  // Auto-Updater
  String get appUpdatesTitle => isRu ? 'Обновления' : 'App Updates';
  String get checkUpdatesTitle =>
      isRu ? 'Проверить обновления' : 'Check for updates';
  String checkUpdatesSub(String ver, {int? patchNumber}) {
    final patchSuffix = patchNumber != null
        ? (isRu ? ' (патч #$patchNumber)' : ' (patch #$patchNumber)')
        : '';
    return isRu
        ? 'Текущая версия v$ver$patchSuffix • GitHub Releases'
        : 'Current version v$ver$patchSuffix • GitHub Releases';
  }
  String get updateAvailableTitle =>
      isRu ? 'Доступно обновление' : 'Update Available';
  String updateAvailableBadge(String ver) => isRu ? 'Новая v$ver' : 'New v$ver';
  String get whatsNewLabel => isRu ? 'Что нового' : "What's New";
  String get downloadAndInstallBtn =>
      isRu ? 'Скачать и установить' : 'Download & Install';
  String downloadingUpdatePct(int pct) =>
      isRu ? 'Скачивание... $pct%' : 'Downloading... $pct%';
  String get installingUpdateLabel =>
      isRu ? 'Открытие установщика...' : 'Opening installer...';
  String get installFailedFallback => isRu
      ? 'Не удалось запустить установщик. Попробуйте скачать через браузер.'
      : 'Could not launch installer. Try downloading in browser.';
  String get fallbackBrowserBtn =>
      isRu ? 'Скачать через браузер' : 'Download in browser';
  String get otaPatchReadyTitle =>
      isRu ? 'Быстрое обновление готово' : 'Quick Update Ready';
  String get otaPatchReadyBody => isRu
      ? 'Исправления загружены. Перезапустите приложение, чтобы применить.'
      : 'Fixes are downloaded. Restart the app to apply.';
  String get restartNowBtn => isRu ? 'Перезапустить' : 'Restart';
  String get patchDownloadedToast => isRu
      ? 'Быстрое обновление загружено — перезапустите приложение'
      : 'Quick update downloaded — restart to apply';
  String get openOnGithubBtn => isRu ? 'Открыть на GitHub' : 'Open on GitHub';
  String get githubRepoTitle =>
      isRu ? 'Исходный код на GitHub' : 'Source Code on GitHub';
  String get githubRepoSub => isRu
      ? 'github.com/crewles/inha-app • Публичный код'
      : 'github.com/crewles/inha-app • Public Source';
  String get upToDateToast =>
      isRu ? 'Установлена последняя версия' : 'You are on the latest version';
  String get updateRepoPrivateToast => isRu
      ? 'Репозиторий пока приватный или релизов ещё нет'
      : 'Repository has no public releases yet';
  String get updateCheckFailedToast =>
      isRu ? 'Не удалось проверить обновления' : 'Failed to check for updates';
  String get installPermissionPrompt => isRu
      ? 'Разрешите установку из этого источника и вернитесь в приложение'
      : 'Allow app installs from this source and return to the app';
  String get cancelDownloadBtn => isRu ? 'Отмена' : 'Cancel';
  String get apkAutoCleanupHint => isRu
      ? 'APK удалится автоматически после установки'
      : 'APK is deleted automatically after install';
  String get apkInvalidFileError => isRu
      ? 'Скачанный файл повреждён или не является APK'
      : 'Downloaded file is corrupted or not an APK';
  String get retryInstallBtn => isRu ? 'Установить' : 'Install now';

  // Android Home Screen Widgets (Stitch #11)
  String get homeWidgetsTitle =>
      isRu ? 'Виджеты рабочего стола' : 'Home Screen Widgets';
  String get homeWidgetsSub => isRu
      ? '4 виджета с актуальными данными без открытия приложения'
      : '4 Material You widgets with live data at a glance';
  String get widgetGalleryTitle => isRu ? 'Галерея виджетов' : 'Widget Gallery';
  String get widgetGallerySubtitle => isRu
      ? 'Предпросмотр с вашими текущими данными и быстрое добавление на экран Android'
      : 'Live preview with your real portal data and one-tap home screen pinning';
  String get addToHomeBtn => isRu ? 'На экран' : 'Add to Home';
  String get widgetPinSentToast => isRu
      ? 'Запрос на добавление виджета отправлен лаунчеру'
      : 'Widget pin request sent to launcher';
  String get widgetPinFallbackToast => isRu
      ? 'Удерживайте пустое место на рабочем столе -> Виджеты -> Inha App'
      : 'Long-press your home screen -> Widgets -> Inha App';
  String get widgetNextLectureTitle =>
      isRu ? 'Следующая пара' : 'Next Lecture Glance';
  String get widgetNextLectureDesc => isRu
      ? 'Ближайшее занятие, время и аудитория'
      : 'Upcoming lecture countdown, time slot & room';
  String get widgetTodayScheduleTitle =>
      isRu ? 'Расписание на сегодня' : "Today's Schedule";
  String get widgetTodayScheduleDesc => isRu
      ? 'Список пар выбранной группы на текущий день'
      : 'Up to 4 classes for your group today';
  String get widgetInsAcademicTitle =>
      isRu ? 'INS GPA и кредиты' : 'INS Academic';
  String get widgetInsAcademicDesc => isRu
      ? 'Компактная карточка GPA и активных курсов'
      : 'Compact GPA dial & earned credits snapshot';
  String get widgetDeadlinesTitle =>
      isRu ? 'Дедлайны eClass' : 'Deadlines & Tasks';
  String get widgetDeadlinesDesc => isRu
      ? 'Срочные несданные задания (без скрытых)'
      : 'Upcoming pending tasks (excludes hidden)';
  String get widgetPreviewLight => isRu ? 'Светлая' : 'Light Theme';
  String get widgetPreviewDark => isRu ? 'Тёмная' : 'Dark Theme';
  String get widgetPreviewToggleLabel =>
      isRu ? 'Предпросмотр темы' : 'Theme preview';
  String get widgetSystemThemeNotice => isRu
      ? 'Виджеты на рабочем столе следуют системной теме Android'
      : 'Home screen widgets follow your Android system theme';
  String get widgetNextLectureOverline =>
      isRu ? 'СЛЕДУЮЩАЯ ПАРА' : 'NEXT LECTURE';
  String get widgetTimetableOverline =>
      isRu ? 'РАСПИСАНИЕ' : 'TIMETABLE';
  String get widgetDeadlinesShortTitle =>
      isRu ? 'Дедлайны' : 'Deadlines';
  String get widgetDonePill => isRu ? 'Готово' : 'Done';
  String get widgetTapToOpen =>
      isRu ? 'Нажмите, чтобы открыть' : 'Tap to open schedule';
  String get widgetNoUpcoming =>
      isRu ? 'Ближайших пар нет' : 'No upcoming classes';
  String get widgetSelectGroupApp =>
      isRu ? 'Выберите группу в приложении' : 'Select your group in app';
  String get widgetSyncInsPrompt =>
      isRu ? 'Откройте INS' : 'Sync INS portal';
  String get widgetToday => isRu ? 'Сегодня' : 'Today';
  String get widgetTomorrow => isRu ? 'Завтра' : 'Tomorrow';
  String widgetClassesPlural(int count) {
    if (!isRu) return count == 1 ? '1 class' : '$count classes';
    final m100 = count % 100;
    final m10 = count % 10;
    if (m100 >= 11 && m100 <= 14) return '$count пар';
    if (m10 == 1) return '$count пара';
    if (m10 >= 2 && m10 <= 4) return '$count пары';
    return '$count пар';
  }
  String widgetCoursesPlural(int count) {
    if (!isRu) return count == 1 ? '1 course' : '$count courses';
    final m100 = count % 100;
    final m10 = count % 10;
    if (m100 >= 11 && m100 <= 14) return '$count курсов';
    if (m10 == 1) return '$count курс';
    if (m10 >= 2 && m10 <= 4) return '$count курса';
    return '$count курсов';
  }
  String widgetDuePlural(int count) {
    if (count == 0) return widgetDonePill;
    return isRu ? '$count активн.' : '$count due';
  }

  // #7 Privacy & Security
  String get privacyPolicyTitle =>
      isRu ? 'Политика конфиденциальности' : 'Privacy Policy';
  String get privacyPolicySub => isRu
      ? 'Почему разработчики не видят ваши пароли'
      : 'How your credentials stay private on your phone';
  String get privacyHeroBadge =>
      isRu ? 'ТОЛЬКО НА ВАШЕМ УСТРОЙСТВЕ' : 'ON-DEVICE ONLY';
  String get privacyHeroTitle => isRu
      ? 'Нулевой доступ разработчиков к вашим данным'
      : 'Zero Developer Access to Your Data';
  String get privacyHeroDesc => isRu
      ? 'Разработчики никогда не видят ваш Student ID, пароли, оценки или файлы. Приложение не использует свои серверы и работает напрямую с порталами университета.'
      : 'Developers never see your Student ID, passwords, grades, or files. There are no middleman developer servers — everything stays between your phone and Inha portals.';
  String get privacyHeroStatus => isRu
      ? 'Учебные данные и пароли идут только на серверы Инха'
      : 'Credentials & academic data go strictly to Inha portals';
  String get privacySectionTitle =>
      isRu ? 'Главные гарантии приватности' : 'Core Privacy Guarantees';
  String get privacySectionSub => isRu
      ? 'Как Inha App защищает ваш аккаунт и учебные данные'
      : 'How Inha App keeps your student account strictly yours';
  String get privacyCard1Overline =>
      isRu ? 'УЧЁТНЫЕ ДАННЫЕ' : 'LOCAL CREDENTIALS';
  String get privacyCard1Title =>
      isRu ? 'Пароли не покидают ваш телефон' : '100% On-Device Credentials';
  String get privacyCard1Desc => isRu
      ? 'Ваш Student ID, пароли от eClass и INS, а также активная сессия входа сохраняются только в личном хранилище приложения на телефоне. Они никогда не отправляются разработчикам.'
      : 'Your Student ID, eClass & INS passwords, and sign-in session are stored exclusively inside your phone. They are never transmitted to or logged by any developer server.';
  String get privacyChipOnDevice =>
      isRu ? 'Только на телефоне' : 'Stored On Phone';
  String get privacyChipNoTracking =>
      isRu ? 'Без аналитики и слежки' : 'Zero Tracking';
  String get privacyChipNoServers =>
      isRu ? 'Без серверов автора' : 'No Developer Servers';
  String get privacyCard2Overline =>
      isRu ? 'СЕТЕВЫЕ ПОДКЛЮЧЕНИЯ' : 'DIRECT CONNECTIONS';
  String get privacyCard2Title =>
      isRu ? 'Прямой доступ без посредников' : 'Direct Portal Connections';
  String get privacyCard2Desc => isRu
      ? 'Каждый запрос за оценками, заданиями и расписанием идёт напрямую с вашего телефона на официальные ресурсы университета — без прокси и сторонних ретрансляторов.'
      : 'Every request for grades, assignments, and schedules goes straight from your phone to official university servers with no middleman proxy.';
  String get privacyEndpointEclassSub => isRu
      ? 'Курсы, задания, оценки и файлы'
      : 'Courses, assignments, grades & files';
  String get privacyEndpointInsSub => isRu
      ? 'Транскрипт, GPA и семестры'
      : 'Transcript, GPA & semester records';
  String get privacyEndpointEdupageSub =>
      isRu ? 'Официальное расписание пар' : 'Official lecture timetable';
  String get privacyBadgeDirect => isRu ? 'Напрямую' : 'Direct';
  String get privacyBadgeOfficial => isRu ? 'Официально' : 'Official';
  String get privacyEndpointUpdatesSub => isRu
      ? 'Только проверка и доставка обновлений (версия, платформа и анонимный ID установки; без личных данных)'
      : 'App updates & patches only (version, platform & anonymous install ID; zero personal data)';
  String get privacyBadgeUpdates => isRu ? 'Обновления' : 'Updates';
  String get privacyEndpointAiHost =>
      isRu ? 'Выбранный вами AI-провайдер' : 'Your chosen AI provider';
  String get privacyEndpointAiSub => isRu
      ? 'Только когда вы запускаете AI-проверку со своим API-ключом (Gemini, OpenAI, OpenRouter, Groq или свой URL)'
      : 'Only when you run AI Check with your own API key (Gemini, OpenAI, OpenRouter, Groq, or custom URL)';
  String get privacyBadgeOptional => isRu ? 'По выбору' : 'Optional';
  String get privacyEndpointScannerHost => isRu
      ? 'Сканер документов (Google ML Kit)'
      : 'Document Scanner (Google ML Kit)';
  String get privacyEndpointScannerSub => isRu
      ? 'Распознавание страниц работает на устройстве через Google Play Services; сканы не отправляются разработчику'
      : 'Page detection & cropping run on-device via Google Play Services; scans are never sent to the developer';
  String get privacyBadgeOnDevice => isRu ? 'На устройстве' : 'On-device';
  String get privacyCard3Overline =>
      isRu ? 'ХРАНЕНИЕ И ОЧИСТКА' : 'STORAGE & REMOVAL';
  String get privacyCard3Title =>
      isRu ? 'Мгновенное удаление при выходе' : 'Offline Access & Instant Wipe';
  String get privacyCard3Desc => isRu
      ? 'Расписание, оценки и скачанные файлы хранятся на телефоне, чтобы приложение мгновенно открывалось даже без интернета.'
      : 'Your schedule, grades, and downloaded documents are saved on your phone so the app opens instantly even without internet.';
  String get privacyLogoutWipeNote => isRu
      ? 'Полное удаление при выходе: при нажатии «Выйти из аккаунта» все пароли, диагностические логи, загруженные материалы и черновики стираются с телефона.'
      : 'Instant wipe on sign out: tapping Log out permanently removes all saved passwords, diagnostic logs, downloaded files, and drafts from your phone.';
  String privacyClearFilesBtn(String size) =>
      isRu ? 'Очистить сохранённые файлы ($size)' : 'Clear Saved Files ($size)';
  String get privacyCard4Overline => isRu ? 'ПУБЛИЧНЫЙ КОД' : 'PUBLIC SOURCE';
  String get privacyCard4Title =>
      isRu ? 'Полная прозрачность кода' : 'Public Source & Transparent';
  String get privacyCard4Desc => isRu
      ? 'Весь исходный код приложения открыт для проверки любым студентом или преподавателем. В приложении нет рекламы, скрытой телеметрии и сбора статистики.'
      : 'Every line of code in the app is public and open for inspection by any student or faculty member. Zero ads, zero hidden analytics, zero tracking.';
  String get privacyInspectGithubBtn =>
      isRu ? 'Проверить код на GitHub' : 'Inspect Source on GitHub';
  String get privacyFooterNote => isRu
      ? 'Inha App • Независимый клиент от студентов для студентов IUT'
      : 'Inha App • Independent student-built client for IUT';

  // #8 Submission Drafts
  String get draftsTitle => isRu ? 'Файлы и черновики' : 'Submission Drafts';
  String get draftsSub => isRu
      ? 'Неотправленные черновики и подготовленные файлы'
      : 'Unsubmitted eClass drafts & prepared files';
  String get draftsWorkspaceOverline =>
      isRu ? 'ЧЕРНОВИКИ РАБОТ' : 'ASSIGNMENT WORKSPACE';
  String get draftsOverviewTitle =>
      isRu ? 'Подготовленные файлы' : 'Draft Staging Overview';
  String get draftsOverviewDesc => isRu
      ? 'Неотправленные попытки и личные файлы в eClass, а также файлы, подготовленные на телефоне.'
      : 'Unsubmitted attempts, personal files saved on eClass, and files prepared on your phone.';
  String get draftsOnEclassLabel => isRu ? 'На eClass' : 'On eClass';
  String get draftsOnPhoneLabel => isRu ? 'На телефоне' : 'On Phone';
  String get draftsSavedCountLabel => isRu ? 'на портале' : 'saved items';
  String get draftsLocalCountLabel => isRu ? 'подготовлено' : 'staged locally';
  String draftsFilterAll(int n) => isRu ? 'Все ($n)' : 'All Drafts ($n)';
  String draftsFilterEclass(int n) => isRu ? 'eClass ($n)' : 'eClass ($n)';
  String draftsFilterLocal(int n) =>
      isRu ? 'На телефоне ($n)' : 'On Phone ($n)';
  String draftsEclassSectionTitle(int n) =>
      isRu ? 'ЧЕРНОВИКИ ЗАДАНИЙ В ECLASS ($n)' : 'ECLASS UNSUBMITTED DRAFTS ($n)';
  String draftsPrivateFilesSectionTitle(int n) =>
      isRu ? 'ЛИЧНЫЕ ФАЙЛЫ ECLASS ($n)' : 'ECLASS SAVED FILES ($n)';
  String get draftsPrivateFilesSectionSub => isRu
      ? 'Файлы из вашего личного хранилища eClass — их можно открыть или сразу прикрепить к заданию.'
      : 'Files stored in your personal eClass area — open or attach directly to any assignment.';
  String get draftsRootFolderLabel =>
      isRu ? 'Мои файлы eClass' : 'eClass My Files';
  String get draftsOpenFileBtn => isRu ? 'Открыть' : 'Open';
  String get draftsAttachToAssignmentBtn =>
      isRu ? 'Прикрепить к заданию' : 'Attach to Assignment';
  String get draftsChooseActionTitle =>
      isRu ? 'Выберите способ отправки' : 'Choose Submission Mode';
  String get draftsReplaceFileBtn => isRu ? 'Заменить файл' : 'Replace File';
  String get draftsSubmitForGradingBtn =>
      isRu ? 'Отправить на проверку' : 'Submit for Grading';
  String draftsLocalSectionTitle(int n) =>
      isRu ? 'ФАЙЛЫ НА ТЕЛЕФОНЕ ($n)' : 'STAGED ON THIS PHONE ($n)';
  String get draftsLocalSectionSub => isRu
      ? 'Сохранены только на вашем телефоне и ещё не загружены в eClass.'
      : 'Stored only on your phone and not yet uploaded to eClass.';
  String get draftsOnDeviceBadge => isRu ? 'На телефоне' : 'On Device';
  String get draftsUploadAsDraftBtn => isRu ? 'В черновик' : 'Upload Draft';
  String get draftsSubmitNowBtn => isRu ? 'Сдать сейчас' : 'Submit Now';
  String get draftsStageNewBtn =>
      isRu ? 'Добавить локальный черновик' : 'Add Local Draft';
  String get draftsPickAssignmentTitle =>
      isRu ? 'Выберите задание для черновика' : 'Pick Assignment for Draft';
  String get draftsEmptyTitle => isRu ? 'Черновиков пока нет' : 'No Drafts Yet';
  String get draftsEmptySub => isRu
      ? 'Когда сохраните работу как черновик на eClass или подготовите файл заранее, он появится здесь.'
      : 'When you save a work-in-progress on eClass or prepare a file on your phone, it will appear here.';
  String get draftStagedToast =>
      isRu ? 'Файл сохранён в черновиках' : 'File staged in drafts';
  String get draftRemovedToast =>
      isRu ? 'Локальный черновик удалён' : 'Local draft removed';
  String get draftSubmittedToast =>
      isRu ? 'Работа отправлена!' : 'Draft submitted!';

  // #9 Local Diagnostics & Logs
  String get logsTitle => isRu ? 'Диагностика и логи' : 'Diagnostics & Logs';
  String get logsSub => isRu
      ? 'Локальный журнал ошибок без личных данных'
      : 'On-device error log with zero personal data';
  String get logsOptInTitle =>
      isRu ? 'Записывать диагностические логи' : 'Record diagnostic logs';
  String get logsOptInSub => isRu
      ? 'Включено по умолчанию для диагностики ошибок — можно отключить в любой момент'
      : 'Enabled by default for troubleshooting — can be turned off anytime';
  String get logsPrivacyNotice => isRu
      ? 'Личные данные не записываются: ваши пароли, Student ID, коды доступа и оценки автоматически скрываются (***). Логи хранятся только на телефоне и никуда не отправляются сами.'
      : 'No personal data is ever recorded: your passwords, Student ID, access tokens, and grades are automatically masked (***). Logs stay on your phone and are never sent automatically.';
  String get logsFilterAll => isRu ? 'Все' : 'All';
  String get logsFilterErrors => isRu ? 'Ошибки' : 'Errors';
  String get logsFilterCrashes => isRu ? 'Сбои' : 'Crashes';
  String get logsCopyBtn => isRu ? 'Скопировать логи' : 'Copy Logs';
  String get logsCopiedToast =>
      isRu ? 'Логи скопированы в буфер обмена' : 'Logs copied to clipboard';
  String get logsClearBtn => isRu ? 'Очистить' : 'Clear';
  String get logsClearedToast => isRu ? 'Логи очищены' : 'Logs cleared';
  String get logsEmptyTitle => isRu ? 'Записей пока нет' : 'No Log Entries Yet';
  String get logsEmptySub => isRu
      ? 'Событий пока нет, либо запись диагностических логов отключена.'
      : 'No events recorded yet, or diagnostic logging is turned off.';
  String get logsStatusOn => isRu ? 'Вкл' : 'ON';
  String get logsStatusOff => isRu ? 'Выкл' : 'OFF';

  String get crashBannerTitle =>
      isRu ? 'Обнаружен сбой в приложении' : 'Unexpected App Error Detected';
  String get crashBannerDesc => isRu
      ? 'Откройте или отправьте отчёт об ошибке, чтобы мы могли быстро её исправить. Пароли и личные данные в отчёт не попадают.'
      : 'Open or share the crash report so we can fix it quickly. Passwords and personal data are never included.';
  String get crashBannerEnableBtn =>
      isRu ? 'Включить логи и открыть отчёт' : 'Enable Logs & Open Report';
  String get crashBannerOpenReportBtn =>
      isRu ? 'Открыть отчёт об ошибке' : 'Open Crash Report';
  String get crashBannerViewOnlyBtn =>
      isRu ? 'Открыть без включения' : 'View Report Only';
  String get crashBannerDismissBtn => isRu ? 'Не сейчас' : 'Not Now';
  String get crashBannerReportBtn =>
      isRu ? 'Отправить на GitHub' : 'Report on GitHub';
  String get logsReportGithubBtn =>
      isRu ? 'Создать Issue на GitHub' : 'Open GitHub Issue';
  String get logsReportOpenFailedToast => isRu
      ? 'Не удалось открыть GitHub — отчёт скопирован в буфер'
      : 'Could not open GitHub — report copied to clipboard';

  String get privacyCardLogsOverline =>
      isRu ? 'ЛОКАЛЬНАЯ ДИАГНОСТИКА' : 'LOCAL DIAGNOSTICS';
  String get privacyCardLogsTitle =>
      isRu ? 'Логи без личных данных' : 'On-Device Logs with Zero Personal Data';
  String get privacyCardLogsDesc => isRu
      ? 'Локальная запись диагностических логов включена по умолчанию, чтобы быстрее находить и исправлять ошибки. Логи хранятся только на вашем телефоне, никогда не отправляются автоматически (передаются только если вы сами скопируете их или откроете отчёт) и удаляются при выходе из аккаунта. Пароли, Student ID, токены, API-ключи и личные данные автоматически вырезаются (***). Запись можно отключить или очистить в любой момент.'
      : 'On-device diagnostic logging is enabled by default to help find and fix errors faster. Logs stay strictly on your phone, are never sent automatically (shared only if you manually copy them or open a report), and are wiped when you log out. Passwords, Student ID, access tokens, API keys, and personal data are automatically stripped (***). You can disable or clear logs at any time.';
  String get privacyOpenLogsBtn =>
      isRu ? 'Настроить диагностические логи' : 'Configure Diagnostic Logs';

  String get avatarSheetTitle => isRu ? 'Фото профиля' : 'Profile Photo';
  String get avatarSheetSub => isRu
      ? 'Хранится только на вашем устройстве'
      : 'Stored locally on your device only';
  String get avatarChooseGallery =>
      isRu ? 'Выбрать из галереи' : 'Choose from Gallery';
  String get avatarResetBtn =>
      isRu ? 'Сбросить к фото из eClass' : 'Reset to eClass Photo';
  String get avatarUpdatedToast =>
      isRu ? 'Аватарка обновлена' : 'Profile photo updated';
  String get avatarResetToast =>
      isRu ? 'Аватарка сброшена' : 'Profile photo reset';
  String get avatarErrorToast => isRu
      ? 'Не удалось обновить аватарку'
      : 'Failed to update profile photo';
  String get avatarUploadEclassTitle =>
      isRu ? 'Также загрузить в eClass' : 'Also upload to eClass';
  String get avatarUploadEclassSub => isRu
      ? 'Фото увидят преподаватели и одногруппники'
      : 'Visible to professors and classmates';
  String get avatarUploadedEclassToast => isRu
      ? 'Аватарка обновлена и загружена в eClass'
      : 'Profile photo updated & uploaded to eClass';
  String get avatarUploadEclassFailedToast => isRu
      ? 'Сохранено локально, но не удалось загрузить в eClass'
      : 'Saved locally, but upload to eClass failed';

  // AI Homework Checker (BYOK)
  String get aiAssistantSection =>
      isRu ? 'ИИ-ПОМОЩНИК (СВОЙ КЛЮЧ)' : 'AI ASSISTANT (BYOK)';
  String get aiAssistantTitle =>
      isRu ? 'ИИ-проверка ДЗ' : 'AI Homework Checker';
  String get aiAssistantSub => isRu
      ? 'Проверка работ относительно задания со своим API-ключом'
      : 'Check assignments against requirements using your own API key';
  String get aiConfiguredBadge => isRu ? 'Настроен' : 'Configured';
  String get aiNotConfiguredBadge => isRu ? 'Не настроен' : 'Not configured';
  String get aiConfigTitle =>
      isRu ? 'Настройка ИИ (свой ключ)' : 'AI Setup (Your Own Key)';
  String get aiConfigPrivacyNote => isRu
      ? 'Каждый пользователь вводит свой API-ключ: он хранится только на телефоне, а запросы уходят напрямую выбранному провайдеру.'
      : 'Each user enters their own API key: it is stored only on your device and requests go directly to your chosen provider.';
  String get aiProviderLabel => isRu ? 'Провайдер' : 'Provider';
  String get aiBaseUrlLabel => 'Base URL (OpenAI-compatible)';
  String get aiBaseUrlHint => 'https://api.example.com/v1';
  String get aiApiKeyLabel => isRu ? 'API-ключ' : 'API Key';
  String get aiApiKeyHint =>
      isRu ? 'Вставьте ваш API-ключ' : 'Paste your API key';
  String get aiModelLabel => isRu ? 'Модель' : 'Model';
  String get aiModelHint =>
      isRu ? 'Например: gemini-2.5-flash' : 'e.g. gemini-2.5-flash';
  String get aiFreeKeyHint => isRu
      ? 'Бесплатный ключ можно получить в Google AI Studio (Gemini) или OpenRouter (:free). Gemini, OpenAI и OpenRouter поддерживают фото и PDF.'
      : 'You can get a free API key from Google AI Studio (Gemini) or OpenRouter (:free). Gemini, OpenAI, and OpenRouter support images and PDF.';
  String get aiCapabilitiesLabel =>
      isRu ? 'Возможности модели' : 'Model Capabilities';
  String get aiCapText => isRu ? 'Текст' : 'Text';
  String get aiCapImages => isRu ? 'Фото' : 'Images';
  String get aiCapPdf => 'PDF';
  String get aiCustomSupportsImagesLabel => isRu
      ? 'Поддерживает изображения (фото и скриншоты)'
      : 'Supports images (photos & screenshots)';
  String get aiCustomSupportsPdfLabel =>
      isRu ? 'Поддерживает PDF-документы' : 'Supports PDF documents';
  String get aiCustomCapsHint => isRu
      ? 'Включите, если ваша кастомная модель умеет анализировать фото или PDF через OpenAI-совместимый API.'
      : 'Enable if your custom model can analyze images or PDFs via an OpenAI-compatible API.';
  String get aiTestConnectionBtn => isRu ? 'Проверить ключ' : 'Test Key';
  String get aiTestingConnection => isRu ? 'Проверка...' : 'Testing...';
  String aiConnectionSuccess(String reply) =>
      isRu ? 'Подключение работает: $reply' : 'Connection works: $reply';
  String get aiClearKeyBtn => isRu ? 'Очистить ключ' : 'Clear Key';
  String get aiSavedToast =>
      isRu ? 'Настройки ИИ сохранены' : 'AI settings saved';
  String get aiKeyClearedToast => isRu ? 'API-ключ удалён' : 'API key cleared';

  String get aiCheckCardTitle =>
      isRu ? 'Проверка ДЗ с ИИ' : 'AI Homework Check';
  String aiCheckCardSubConfigured(String model) => isRu
      ? 'Модель: $model • Сравнит работу с условием до сдачи'
      : 'Model: $model • Checks your work against requirements before submitting';
  String get aiCheckCardSubUnconfigured => isRu
      ? 'Подключите свой API-ключ в настройках, чтобы проверять работы до сдачи'
      : 'Add your own API key in Settings to check your work before submitting';
  String get aiCheckCardBtn => isRu ? 'Проверить с ИИ' : 'Check with AI';
  String get aiCheckSetupBtn => isRu ? 'Подключить ключ' : 'Configure Key';
  String get aiReviewTitle => isRu ? 'ИИ-проверка ДЗ' : 'AI Homework Check';
  String get aiNotConfiguredTitle =>
      isRu ? 'API-ключ не настроен' : 'API Key Not Configured';
  String get aiNotConfiguredDesc => isRu
      ? 'Добавьте свой API-ключ (например, бесплатный от Google Gemini или OpenRouter), чтобы проверить решение относительно задания.'
      : 'Add your own API key (e.g. free Google Gemini or OpenRouter) to review your solution against the assignment prompt.';
  String get aiOpenSettingsBtn => isRu ? 'Настроить ключ' : 'Configure Key';
  String get aiModeLabel => isRu ? 'Режим проверки' : 'Check Mode';
  String get aiModeRequirements => isRu ? 'По пунктам' : 'Requirements';
  String get aiModeBugs =>
      isRu ? 'Ошибки и крайние случаи' : 'Bugs & Edge Cases';
  String get aiModeStrict => isRu ? 'Строгий грейдер' : 'Strict Grader';
  String get aiSourcesLabel =>
      isRu ? 'Материалы для проверки' : 'Materials to Check';
  String get aiPickFileBtn =>
      isRu ? 'Выбрать файл с телефона' : 'Pick File from Device';
  String aiUseDraftLabel(String name) =>
      isRu ? 'Черновик: $name' : 'Draft: $name';
  String aiUsePickedLabel(String name) =>
      isRu ? 'Выбранный файл: $name' : 'Selected file: $name';
  String get aiUseSubmittedLabel =>
      isRu ? 'Прикрепить сданную работу' : 'Include submitted work';
  String get aiIncludeSpecFilesLabel =>
      isRu ? 'Прикрепить файлы из условия' : 'Attach assignment spec files';
  String get aiPasteSolutionLabel =>
      isRu ? 'Или вставьте код / текст решения' : 'Or paste code / solution text';
  String get aiPasteSolutionHint => isRu
      ? 'Вставьте код, текст ответа или заметки...'
      : 'Paste your code, answer, or notes...';
  String get aiRunCheckBtn => isRu ? 'Запустить проверку' : 'Run AI Check';
  String get aiRerunCheckBtn => isRu ? 'Проверить снова' : 'Check Again';
  String get aiRunningCheck =>
      isRu ? 'ИИ анализирует работу...' : 'AI is reviewing your work...';
  String get aiNeedContentError => isRu
      ? 'Добавьте файл или вставьте решение (либо убедитесь, что в задании есть текст условия)'
      : 'Attach a file, paste your solution, or include assignment instructions';
  String get aiSkippedFilesTitle =>
      isRu ? 'Пропущенные файлы' : 'Skipped Files';
  String aiSkipReasonText(String code) {
    return switch (code) {
      'pdf_unsupported' || 'pdf_requires_gemini' => isRu
          ? 'Текущая модель не поддерживает PDF (выберите Gemini, OpenAI, OpenRouter или включите PDF для Custom)'
          : 'Current model does not support PDF (choose Gemini, OpenAI, OpenRouter, or enable PDF for Custom)',
      'image_unsupported' => isRu
          ? 'Текущая модель не поддерживает изображения (выберите мультимодальную модель или включите фото для Custom)'
          : 'Current model does not support images (choose a vision model or enable images for Custom)',
      'too_large' => isRu
          ? 'Файл слишком большой для прямой отправки'
          : 'File is too large for inline upload',
      'file_missing' =>
        isRu ? 'Файл не найден на устройстве' : 'File not found on device',
      _ => isRu
          ? 'Неподдерживаемый бинарный формат (вставьте текст вручную)'
          : 'Unsupported binary format (paste text manually)',
    };
  }

  String get aiUnsupportedMediaDialogTitle => isRu
      ? 'Модель не поддерживает часть файлов'
      : 'Model Cannot Process Some Files';

  String aiUnsupportedMediaDialogBody({
    required String providerLabel,
    required String modelName,
    required bool hasImages,
    required bool hasPdf,
    required bool isCustom,
  }) {
    final mediaKind = switch ((hasImages, hasPdf)) {
      (true, true) => isRu ? 'изображения и PDF-файлы' : 'images and PDF files',
      (true, false) => isRu ? 'изображения (фото/скриншоты)' : 'images (photos/screenshots)',
      (false, true) => isRu ? 'PDF-файлы' : 'PDF files',
      _ => isRu ? 'эти файлы' : 'these files',
    };
    final modelDisplay =
        modelName.isNotEmpty ? '$providerLabel ($modelName)' : providerLabel;
    final base = isRu
        ? 'Текущая модель $modelDisplay не поддерживает обработку $mediaKind (фото, сканы, формулы). Чтобы проверить эти файлы, выберите модель, которая это умеет (например, Google Gemini, OpenAI или OpenRouter).'
        : 'The current model $modelDisplay does not support $mediaKind (photos, scans, formulas). To review these files properly, switch to a model that supports them (such as Google Gemini, OpenAI, or OpenRouter).';
    if (!isCustom) return base;
    final customHint = isRu
        ? '\n\nЕсли ваша кастомная модель всё-таки умеет анализировать фото или PDF, включите соответствующий переключатель в настройках ИИ.'
        : '\n\nIf your custom model actually supports images or PDFs, enable the corresponding toggle in AI Settings.';
    return '$base$customHint';
  }

  String get aiUnsupportedMediaConfigureBtn =>
      isRu ? 'Настроить модель' : 'Configure Model';
  String get aiUnsupportedMediaContinueBtn =>
      isRu ? 'Продолжить без них' : 'Continue Without Them';

  String get aiDisclaimer => isRu
      ? 'Предварительная ИИ-проверка по вашему ключу. Это не официальная оценка и не замена проверке преподавателя.'
      : 'Pre-submission AI review using your own key. Not an official grade or guarantee.';
  String get aiSummaryTitle => isRu ? 'Итог проверки' : 'Summary';
  String get aiEstimatedScoreLabel => isRu ? 'Ориентир' : 'Estimate';
  String get aiChecklistTitle =>
      isRu ? 'Чек-лист требований' : 'Requirements Checklist';
  String get aiStatusMet => isRu ? 'Выполнено' : 'Met';
  String get aiStatusPartial => isRu ? 'Частично' : 'Partial';
  String get aiStatusMissing => isRu ? 'Не найдено' : 'Missing';
  String get aiIssuesTitle => isRu ? 'Замечания и ошибки' : 'Issues & Gaps';
  String get aiSuggestionsTitle => isRu ? 'Что доработать' : 'Next Steps';
  String get aiCopyReportBtn => isRu ? 'Копировать' : 'Copy';
  String get aiReportCopiedToast =>
      isRu ? 'Отчёт скопирован' : 'Report copied';
  String get aiClearReportBtn => isRu ? 'Сбросить' : 'Clear';
  String get aiCachedNotice => isRu
      ? 'Сохранённый результат прошлой проверки'
      : 'Saved result from your previous check';
  String get aiTruncatedNotice => isRu
      ? 'Ответ модели был обрезан по лимиту токенов — часть пунктов может отсутствовать. Нажмите «Проверить снова» или выберите другую модель.'
      : 'Model response was truncated by its token limit — some items may be incomplete. Tap Check Again or try another model.';

  // Document Scanner (Google ML Kit)
  String get docScannerTitle =>
      isRu ? 'Сканер документов' : 'Document Scanner';
  String get docScannerSub => isRu
      ? 'Сканирование конспектов и работ в PDF (ML Kit)'
      : 'Scan homework and notes to PDF (ML Kit)';
  String get docScannerScanBtn =>
      isRu ? 'Сканировать в PDF' : 'Scan to PDF';
  String get docScannerScanShort => isRu ? 'Скан PDF' : 'Scan PDF';
  String get docScannerScanning =>
      isRu ? 'Открытие сканера...' : 'Opening scanner...';
  String get docScannerEmptyTitle =>
      isRu ? 'Пока нет сохранённых сканов' : 'No scanned PDFs yet';
  String get docScannerEmptySub => isRu
      ? 'Сфотографируйте листы работы или конспекта — Google ML Kit автоматически выровняет края, применит фильтры и соберёт PDF офлайн.'
      : 'Capture homework pages or notes — Google ML Kit will auto-crop, enhance, and build a PDF offline.';
  String get docScannerSavedToast =>
      isRu ? 'PDF сохранён' : 'PDF saved';
  String docScannerSavedPagesToast(int pages) => isRu
      ? 'PDF сохранён ($pages стр.)'
      : 'PDF saved ($pages ${pages == 1 ? 'page' : 'pages'})';
  String get docScannerAttachedToast =>
      isRu ? 'Скан прикреплён к заданию' : 'Scan attached to assignment';
  String get docScannerRenameTitle =>
      isRu ? 'Переименовать скан' : 'Rename scan';
  String get docScannerRenameHint =>
      isRu ? 'Название файла (без .pdf)' : 'File name (without .pdf)';
  String get docScannerRenameBtn => isRu ? 'Сохранить' : 'Save';
  String get docScannerRenamedToast =>
      isRu ? 'Файл переименован' : 'File renamed';
  String get docScannerDeleteTitle =>
      isRu ? 'Удалить скан?' : 'Delete scan?';
  String get docScannerDeleteSub => isRu
      ? 'PDF-файл будет удалён с устройства.'
      : 'The PDF file will be removed from this device.';
  String get docScannerDeleteBtn => isRu ? 'Удалить' : 'Delete';
  String get docScannerDeletedToast =>
      isRu ? 'Скан удалён' : 'Scan deleted';
  String get docScannerOpenBtn => isRu ? 'Открыть' : 'Open';
  String get docScannerUseBtn => isRu ? 'Выбрать' : 'Use';
  String get docScannerCancelBtn => isRu ? 'Отмена' : 'Cancel';
  String get docScannerRecentHeader =>
      isRu ? 'СОХРАНЁННЫЕ СКАНЫ' : 'SAVED SCANS';
  String get docScannerAndroidOnly => isRu
      ? 'Сканер документов ML Kit доступен только на Android.'
      : 'ML Kit Document Scanner is only available on Android.';
  String get docScannerPostScanTitle =>
      isRu ? 'Скан готов — что сделать?' : 'Scan ready — what next?';
  String get docScannerAttachToAssignment =>
      isRu ? 'Прикрепить к заданию' : 'Attach to assignment';
  String get docScannerAttachToAssignmentSub => isRu
      ? 'Открыть задание с уже прикреплённым PDF'
      : 'Open an assignment with this PDF attached';
  String get docScannerSaveAsDraft =>
      isRu ? 'Сохранить как черновик' : 'Save as draft';
  String get docScannerSaveAsDraftSub => isRu
      ? 'Добавить PDF в «Файлы и черновики» для сдачи позже'
      : 'Stage this PDF in Drafts to submit later';
  String get docScannerKeepInScans =>
      isRu ? 'Оставить в сканах' : 'Keep in scans';
  String get docScannerPickAssignmentTitle =>
      isRu ? 'Выберите задание' : 'Choose an assignment';
  String get docScannerNoUploadableAssignments => isRu
      ? 'Нет доступных заданий для загрузки файла'
      : 'No assignments available for file upload';
  String get docScannerDraftSavedToast =>
      isRu ? 'Скан сохранён в черновики' : 'Scan saved to drafts';

  // Assignment file picker (Scans & Drafts)
  String get attachFromScansOrDraftsBtn =>
      isRu ? 'Из сканов и черновиков' : 'From scans & drafts';
  String get attachPickerTitle =>
      isRu ? 'Выбрать из сканов и черновиков' : 'Attach from scans & drafts';
  String get attachPickerTabAll => isRu ? 'Все' : 'All';
  String get attachPickerTabScans => isRu ? 'Сканы' : 'Scans';
  String get attachPickerTabDrafts => isRu ? 'Черновики' : 'Drafts';
  String get attachPickerDraftsSection => isRu ? 'ЧЕРНОВИКИ' : 'DRAFTS';
  String get attachPickerThisAssignmentBadge =>
      isRu ? 'Для этого задания' : 'This assignment';
  String get attachPickerEmptyTitle => isRu
      ? 'Нет сохранённых сканов и черновиков'
      : 'No saved scans or drafts yet';
  String get attachPickerEmptySub => isRu
      ? 'Отсканируйте документ или сохраните черновик — они появятся здесь для быстрого прикрепления.'
      : 'Scan a document or save a draft — they will appear here for quick attachment.';
  String get attachPickerEmptyScans =>
      isRu ? 'Сохранённых сканов пока нет' : 'No saved scans yet';
  String get attachPickerEmptyDrafts =>
      isRu ? 'Сохранённых черновиков пока нет' : 'No saved drafts yet';
  String get attachFileAttachedToast =>
      isRu ? 'Файл прикреплён' : 'File attached';
  String get attachSourceSheetTitle =>
      isRu ? 'Прикрепить файл' : 'Attach file';
  String get attachSourceDeviceTitle =>
      isRu ? 'Выбрать с устройства' : 'Choose from device';
  String get attachSourceDeviceSub => isRu
      ? 'Документы, фото или архивы из памяти телефона'
      : 'Documents, photos, or archives from storage';
  String get attachSourceScansDraftsSub => isRu
      ? 'Ранее отсканированные PDF и подготовленные черновики'
      : 'Previously scanned PDFs and prepared drafts';
  String get attachSourceScanNowSub => isRu
      ? 'Сфотографировать и сохранить в PDF для этого задания'
      : 'Capture pages as PDF named for this assignment';

  // Accessibility labels & hints
  String get showPassword => isRu ? 'Показать пароль' : 'Show password';
  String get hidePassword => isRu ? 'Скрыть пароль' : 'Hide password';
  String get showApiKey => isRu ? 'Показать API-ключ' : 'Show API key';
  String get hideApiKey => isRu ? 'Скрыть API-ключ' : 'Hide API key';
  String get copyStudentId => isRu ? 'Копировать Student ID' : 'Copy Student ID';
  String get copyProfessorName =>
      isRu ? 'Копировать имя преподавателя' : 'Copy professor name';
  String get tapToCopyHint =>
      isRu ? 'Активируйте, чтобы скопировать' : 'Activate to copy';
  String get tapToRequestPermission => isRu
      ? 'Активируйте, чтобы запросить разрешение'
      : 'Activate to request permission';
  String get insPortalTooltip => isRu ? 'Портал INS' : 'INS Portal';
  String get loadingLabel => isRu ? 'Загрузка' : 'Loading';
  String get noMatchingGroups =>
      isRu ? 'Группы не найдены' : 'No matching groups';
  String get dueWithinWeekLabel => isRu ? 'Скоро срок' : 'Due this week';
  String draftsCountLabel(int n) {
    if (!isRu) return n == 1 ? '1 draft' : '$n drafts';
    final mod100 = n % 100;
    final mod10 = n % 10;
    if (mod10 == 1 && mod100 != 11) return '$n черновик';
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
      return '$n черновика';
    }
    return '$n черновиков';
  }

  String get openCourseHint => isRu ? 'Открыть курс' : 'Open course';
  String get openTimetableHint =>
      isRu ? 'Открыть расписание' : 'Open Timetable tab';
  String get offlineBannerTitle => isRu ? 'Офлайн-режим' : 'Offline mode';
  String get offlineBannerSubtitle =>
      isRu ? 'Показаны сохранённые данные' : 'Showing cached data';
  String get syllabusCourseInfo => isRu ? 'О курсе' : 'Course Overview';
  String get syllabusWeeklyPlan => isRu ? 'План по неделям' : 'Weekly Plan';
  String get syllabusAttachments =>
      isRu ? 'Файлы силлабуса' : 'Syllabus Files';
  String get syllabusOpenInBrowser =>
      isRu ? 'Открыть в браузере' : 'Open in browser';
  String get syllabusEmptyTitle =>
      isRu ? 'Силлабус недоступен' : 'Syllabus unavailable';
  String get syllabusEmptyDesc => isRu
      ? 'Преподаватель ещё не заполнил силлабус на eClass или нет подключения к сети.'
      : 'The instructor has not published a syllabus on eClass yet, or you are offline.';
  String syllabusWeekBadge(String w) => isRu ? 'Нед. $w' : 'W$w';

  // Timetable Customization
  String get editTimetable =>
      isRu ? 'Редактировать расписание' : 'Edit timetable';
  String get doneEditing => isRu ? 'Готово' : 'Done';
  String get addClassBtn => isRu ? 'Добавить пару' : 'Add class';
  String hiddenClassesBtn(int n) =>
      isRu ? 'Скрытые ($n)' : 'Hidden ($n)';
  String get resetTimetableBtn => isRu ? 'Сбросить' : 'Reset';
  String get noGroupPill => isRu ? 'Без группы' : 'No group';
  String get buildCustomTimetableBtn =>
      isRu ? 'Собрать своё расписание' : 'Build custom timetable';

  String get addClassSheetTitle =>
      isRu ? 'Добавить занятие' : 'Add a class';
  String get addFromEduPageTitle =>
      isRu ? 'Выбрать из EduPage' : 'Add from EduPage';
  String get addFromEduPageSub => isRu
      ? 'Пары других групп или потоков с автообновлением'
      : 'Pick classes from other groups with live updates';
  String get addCustomClassTitle =>
      isRu ? 'Создать вручную' : 'Create custom class';
  String get addCustomClassSub => isRu
      ? 'Своё занятие, консультация или перенесённая пара'
      : 'Personal class, office hours, or rescheduled slot';

  String get badgeCustomClass => isRu ? 'Своя' : 'Custom';
  String get badgeEditedClass => isRu ? 'Изменено' : 'Edited';
  String get badgeImportedClass => isRu ? 'Другая группа' : 'Other group';
  String get timeOverlapWarning => isRu
      ? 'Пересечение по времени'
      : 'Time overlap';
  String timeOverlapDetails(String subjects) => isRu
      ? 'Пересекается с: $subjects'
      : 'Overlaps with: $subjects';
  String get noteLabel => isRu ? 'Заметка' : 'Note';
  String get noteHint => isRu
      ? 'Например: принести ноутбук или сдать лабу'
      : 'e.g. Bring laptop or lab report';

  String get editClassTitle => isRu ? 'Редактировать пару' : 'Edit class';
  String get newClassTitle => isRu ? 'Новое занятие' : 'New class';
  String get subjectLabel => isRu ? 'Предмет' : 'Subject';
  String get subjectHint => isRu
      ? 'Например: Algorithms & Data Structures'
      : 'e.g. Algorithms & Data Structures';
  String get daysLabel => isRu ? 'Дни недели' : 'Days';
  String get selectAtLeastOneDay => isRu
      ? 'Выберите хотя бы один день (Пн–Пт)'
      : 'Select at least one day (Mon–Fri)';
  String get timePresetsLabel =>
      isRu ? 'Слоты IUT' : 'IUT slots';
  String get startTimeLabel => isRu ? 'Начало' : 'Start';
  String get endTimeLabel => isRu ? 'Конец' : 'End';
  String get endTimeAfterStartError => isRu
      ? 'Время окончания должно быть позже начала'
      : 'End time must be after start time';
  String get classroomHint => isRu
      ? 'Через запятую, например: B302, A101'
      : 'Comma-separated, e.g. B302, A101';
  String get teacherHint => isRu
      ? 'Через запятую, например: Prof. Kim'
      : 'Comma-separated, e.g. Prof. Kim';
  String get revertToOfficialBtn =>
      isRu ? 'Вернуть оригинал' : 'Revert to official';
  String get classSavedToast => isRu ? 'Занятие сохранено' : 'Class saved';
  String get classAddedToast => isRu ? 'Занятие добавлено' : 'Class added';
  String get classHiddenToast => isRu ? 'Пара скрыта' : 'Class hidden';
  String get classDeletedToast => isRu ? 'Занятие удалено' : 'Class removed';
  String get classRevertedToast =>
      isRu ? 'Восстановлен оригинал EduPage' : 'Reverted to EduPage original';
  String get classRevertUnavailableToast => isRu
      ? 'Оригинал EduPage недоступен'
      : 'EduPage original is unavailable';
  String get classRestoredToast => isRu ? 'Пара возвращена' : 'Class restored';

  String get pickFromEduPageTitle =>
      isRu ? 'Выбор пар из EduPage' : 'Pick classes from EduPage';
  String get searchClassesHint => isRu
      ? 'Поиск предмета, преподавателя, аудитории...'
      : 'Search subject, teacher, room...';
  String get allGroupsFilter => isRu ? 'Все группы' : 'All groups';
  String get allDaysFilter => isRu ? 'Все дни' : 'All days';
  String get alreadyInScheduleBadge =>
      isRu ? 'Уже в расписании' : 'In schedule';
  String addSelectedClassesBtn(int n) =>
      isRu ? 'Добавить ($n)' : 'Add selected ($n)';
  String classesAddedToast(int n) {
    if (!isRu) return n == 1 ? 'Added 1 class' : 'Added $n classes';
    final mod100 = n % 100;
    final mod10 = n % 10;
    if (mod10 == 1 && mod100 != 11) return 'Добавлена $n пара';
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
      return 'Добавлены $n пары';
    }
    return 'Добавлено $n пар';
  }
  String get noMatchingClasses =>
      isRu ? 'Подходящие пары не найдены' : 'No matching classes found';

  String get hiddenClassesTitle =>
      isRu ? 'Скрытые пары' : 'Hidden classes';
  String get restoreAllBtn => isRu ? 'Вернуть все' : 'Restore all';
  String get restoreClassBtn => isRu ? 'Вернуть' : 'Restore';
  String get noHiddenClasses =>
      isRu ? 'Скрытых пар нет' : 'No hidden classes';

  String get hideClassAction => isRu ? 'Скрыть пару' : 'Hide class';
  String get deleteClassAction => isRu ? 'Удалить занятие' : 'Remove class';
  String get editClassAction => isRu ? 'Редактировать' : 'Edit';
  String get revertClassAction =>
      isRu ? 'Вернуть к оригиналу' : 'Revert to official';

  String get groupChangeEditsTitle =>
      isRu ? 'Сохранить правки расписания?' : 'Keep timetable edits?';
  String groupChangeEditsBody(String group) => isRu
      ? 'Вы переключаетесь на группу $group. Оставить добавленные и изменённые пары или сбросить правки?'
      : 'You are switching to $group. Keep your custom and edited classes, or reset them?';
  String get keepEditsBtn => isRu ? 'Оставить' : 'Keep edits';
  String get resetEditsBtn => isRu ? 'Сбросить' : 'Reset edits';

  String get resetTimetableTitle =>
      isRu ? 'Сбросить расписание?' : 'Reset timetable edits?';
  String get resetTimetableBody => isRu
      ? 'Скрытия, изменения полей и добавленные пары будут удалены.'
      : 'Hidden classes, field overrides, and added entries will be cleared.';
  String get resetEduPageOnlyBtn =>
      isRu ? 'Только правки EduPage' : 'EduPage edits only';
  String get resetAllEditsBtn => isRu ? 'Сбросить всё' : 'Reset all';
  String get timetableResetToast =>
      isRu ? 'Правки расписания сброшены' : 'Timetable edits reset';

  String get timetableUpdatedBannerTitle =>
      isRu ? 'Расписание EduPage обновилось' : 'EduPage timetable updated';
  String get timetableUpdatedBannerBody => isRu
      ? 'Проверьте ваши правки и добавленные пары или сбросьте их.'
      : 'Review your custom edits against the new schedule or reset them.';
  String get keepEditsBannerBtn => isRu ? 'Проверил, ок' : 'Keep edits';
  String get resetEditsBannerBtn => isRu ? 'Сбросить' : 'Reset';

  // ── App Lock PIN ────────────────────────────────────────────

  String get securitySection => isRu ? 'Безопасность' : 'Security';
  String get pinLockTitle => isRu ? 'PIN-код входа' : 'App Lock PIN';
  String get pinLockSubOff => isRu
      ? 'Защитить вход 4-значным кодом'
      : 'Protect access with a 4-digit PIN';
  String pinLockSubOn(String autoLockLabel) =>
      isRu ? 'Автоблокировка: $autoLockLabel' : 'Auto-lock: $autoLockLabel';
  String get pinChangeTitle => isRu ? 'Сменить PIN-код' : 'Change PIN';
  String get pinChangeSub =>
      isRu ? 'Задать новый 4-значный код' : 'Set a new 4-digit code';
  String get pinAutoLockTitle => isRu ? 'Автоблокировка' : 'Auto-lock';
  String get pinAutoLockSub => isRu
      ? 'Когда запрашивать PIN после сворачивания'
      : 'When to ask for PIN after leaving the app';

  String pinAutoLockLabel(String mode) {
    switch (mode) {
      case 'immediate':
        return isRu ? 'Сразу' : 'Immediately';
      case '1m':
        return isRu ? '1 мин' : '1 min';
      case '5m':
        return isRu ? '5 мин' : '5 min';
      case 'cold_start':
        return isRu ? 'При запуске' : 'On launch';
      default:
        return isRu ? '1 мин' : '1 min';
    }
  }

  String pinAutoLockDesc(String mode) {
    switch (mode) {
      case 'immediate':
        return isRu
            ? 'Запрашивать сразу после сворачивания'
            : 'Lock immediately after leaving the app';
      case '5m':
        return isRu
            ? 'Если приложение было свёрнуто дольше 5 минут'
            : 'Lock after 5 minutes in background';
      case 'cold_start':
        return isRu
            ? 'Только при повторном запуске приложения'
            : 'Only when launching the app fresh';
      case '1m':
      default:
        return isRu
            ? 'Если приложение было свёрнуто дольше 1 минуты'
            : 'Lock after 1 minute in background';
    }
  }

  String get pinEnabledToast =>
      isRu ? 'PIN-код включён' : 'App Lock PIN enabled';
  String get pinDisabledToast =>
      isRu ? 'PIN-код отключён' : 'App Lock PIN disabled';
  String get pinChangedToast =>
      isRu ? 'PIN-код изменён' : 'PIN updated';

  String get pinUnlockTitle => isRu ? 'Введите PIN-код' : 'Enter PIN';
  String get pinUnlockSubtitle => isRu
      ? 'Доступ к Inha App защищён кодом'
      : 'Inha App access is PIN-protected';
  String get pinSetupTitle => isRu ? 'Создайте PIN-код' : 'Create PIN';
  String get pinSetupSubtitle => isRu
      ? 'Введите 4 цифры для защиты входа'
      : 'Enter 4 digits to lock the app';
  String get pinConfirmTitle => isRu ? 'Повторите PIN-код' : 'Confirm PIN';
  String get pinConfirmSubtitle => isRu
      ? 'Введите код ещё раз для проверки'
      : 'Re-enter your 4-digit PIN';
  String get pinVerifyCurrentTitle =>
      isRu ? 'Текущий PIN-код' : 'Current PIN';
  String get pinVerifyCurrentSubtitle => isRu
      ? 'Подтвердите текущий код, чтобы продолжить'
      : 'Confirm your current PIN to continue';
  String get pinDisableTitle =>
      isRu ? 'Отключение PIN-кода' : 'Disable PIN';
  String get pinDisableSubtitle => isRu
      ? 'Введите текущий PIN-код для отключения'
      : 'Enter your current PIN to turn off lock';
  String get pinNewTitle => isRu ? 'Новый PIN-код' : 'New PIN';
  String get pinNewSubtitle => isRu
      ? 'Придумайте новый 4-значный код'
      : 'Choose a new 4-digit PIN';
  String get pinMismatchError =>
      isRu ? 'PIN-коды не совпадают' : 'PINs do not match';

  String pinWrongAttemptsLeft(int remaining) {
    if (!isRu) {
      return remaining == 1
          ? 'Incorrect PIN • 1 attempt left'
          : 'Incorrect PIN • $remaining attempts left';
    }
    final mod100 = remaining % 100;
    final mod10 = remaining % 10;
    if (mod10 == 1 && mod100 != 11) {
      return 'Неверный PIN • Осталась $remaining попытка';
    }
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
      return 'Неверный PIN • Осталось $remaining попытки';
    }
    return 'Неверный PIN • Осталось $remaining попыток';
  }

  String pinLockedOutFor(int seconds) {
    final sVal = seconds < 1 ? 1 : seconds;
    if (!isRu) {
      return 'Too many attempts. Try again in ${sVal}s';
    }
    final mod100 = sVal % 100;
    final mod10 = sVal % 10;
    final unit = (mod10 == 1 && mod100 != 11)
        ? 'секунду'
        : (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14))
            ? 'секунды'
            : 'секунд';
    return 'Слишком много попыток. Подождите $sVal $unit';
  }

  String get pinForgotBtn => isRu ? 'Забыли PIN?' : 'Forgot PIN?';
  String get pinForgotTitle =>
      isRu ? 'Сбросить PIN и выйти?' : 'Reset PIN and log out?';
  String get pinForgotBody => isRu
      ? 'Локальные данные, кэш и сохранённый вход будут удалены. После повторного входа в eClass можно будет задать новый PIN.'
      : 'Local data, cache, and saved login will be cleared. Sign in to eClass again to set a new PIN.';
  String get pinForgotConfirmBtn =>
      isRu ? 'Выйти и сбросить' : 'Log out & reset';
  String get pinDeleteDigit => isRu ? 'Удалить цифру' : 'Delete digit';
  String get pinStartOverBtn => isRu ? 'Ввести заново' : 'Start over';
  String pinDotsSemantics(int entered, int total) => isRu
      ? 'Введено $entered из $total цифр'
      : '$entered of $total digits entered';

  String get batteryOptTitle =>
      isRu ? 'Оптимизация батареи' : 'Battery Optimization';
  String get batteryOptUnrestricted =>
      isRu ? 'Без ограничений' : 'Unrestricted';
  String get batteryOptConfigure => isRu ? 'Настроить' : 'Configure';
  String get batteryOptPromptTitle =>
      isRu ? 'Чтобы уведомления приходили вовремя' : 'Keep notifications on time';
  String get batteryOptPromptBody => isRu
      ? 'Android может откладывать напоминания о парах, дедлайнах и новых оценках ради экономии заряда. Выберите «Без ограничений» для Inha App — это почти не тратит батарею, приложение проверяет eClass лишь раз в пару часов.'
      : 'Android can delay class reminders, deadlines, and grade alerts to save power. Setting Inha App to "Unrestricted" keeps alerts and widgets on time — it barely uses battery since sync only runs every couple of hours.';
  String get batteryOptPromptLaterBtn => isRu ? 'Позже' : 'Later';
}
