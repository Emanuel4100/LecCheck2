// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hebrew (`he`).
class AppLocalizationsHe extends AppLocalizations {
  AppLocalizationsHe([String locale = 'he']) : super(locale);

  @override
  String get appTitle => 'LecCheck';

  @override
  String get ok => 'אישור';

  @override
  String get cancel => 'ביטול';

  @override
  String get save => 'שמירה';

  @override
  String get delete => 'מחיקה';

  @override
  String get undo => 'ביטול פעולה';

  @override
  String get edit => 'עריכה';

  @override
  String get add => 'הוספה';

  @override
  String get done => 'סיום';

  @override
  String get close => 'סגירה';

  @override
  String get next => 'הבא';

  @override
  String stepOf(int step, int total) {
    return 'שלב $step מתוך $total';
  }

  @override
  String get back => 'חזרה';

  @override
  String get skip => 'דילוג';

  @override
  String get remove => 'הסרה';

  @override
  String get search => 'חיפוש';

  @override
  String get optional => 'אופציונלי';

  @override
  String get today => 'היום';

  @override
  String get tomorrow => 'מחר';

  @override
  String get yesterday => 'אתמול';

  @override
  String get settings => 'הגדרות';

  @override
  String get navToday => 'בית';

  @override
  String get navWeek => 'שבוע';

  @override
  String get navCourses => 'קורסים';

  @override
  String get navStats => 'סטטיסטיקה';

  @override
  String get typeLecture => 'הרצאה';

  @override
  String get typePractice => 'תרגול';

  @override
  String get typeLab => 'מעבדה';

  @override
  String get typeOther => 'אחר';

  @override
  String get statusPending => 'ממתין לסימון';

  @override
  String get statusAttended => 'נוכח';

  @override
  String get statusWatched => 'נצפתה הקלטה';

  @override
  String get statusSummary => 'נקרא סיכום';

  @override
  String get statusMissed => 'נעדר';

  @override
  String get statusSkipped => 'דולג';

  @override
  String get statusCanceled => 'בוטל';

  @override
  String get statusCanceledHoliday => 'אין שיעור';

  @override
  String get markAttended => 'נכחתי';

  @override
  String get markMissed => 'פספסתי';

  @override
  String get markWatched => 'צפיתי בהקלטה';

  @override
  String get markSummary => 'קראתי סיכום';

  @override
  String get markSkipped => 'דילגתי';

  @override
  String get markCanceled => 'בוטל';

  @override
  String get clearStatus => 'נקה סימון';

  @override
  String get clearText => 'ניקוי';

  @override
  String markedAs(String status) {
    return 'סומן כ-$status';
  }

  @override
  String markedManyAs(int count, String status) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count מפגשים סומנו כ-$status',
      one: 'מפגש אחד סומן כ-$status',
    );
    return '$_temp0';
  }

  @override
  String get welcomeTitle => 'ברוכים הבאים ל-LecCheck';

  @override
  String get welcomeSubtitle =>
      'סמנו כל הרצאה, תרגול ומעבדה שהייתם בהם, וראו את כל הסמסטר במבט אחד.';

  @override
  String get continueAsGuest => 'המשך ללא חשבון';

  @override
  String get guestNote => 'הכול נשמר במכשיר הזה. אפשר להתחבר בהמשך כדי לסנכרן.';

  @override
  String get signInWithGoogle => 'התחברות עם Google';

  @override
  String get signInSoon => 'סנכרון יגיע בעדכון הקרוב.';

  @override
  String get semesterSetupTitle => 'הגדרת הסמסטר';

  @override
  String get semesterSetupSubtitle => 'אפשר לשנות הכול אחר כך בהגדרות.';

  @override
  String get setupChoiceTitle => 'איך תרצו להוסיף את הקורסים?';

  @override
  String get setupChoiceSubtitle => 'אפשר להוסיף עוד ולשנות הכול גם אחר כך.';

  @override
  String get setupChoiceImport => 'ייבוא מצילום מסך';

  @override
  String get setupChoiceImportBody =>
      'צ׳אטבוט שאתם כבר משתמשים בו קורא את מערכת השעות, ואתם בודקים את התוצאה כאן. כ־3 דקות.';

  @override
  String get setupChoiceRecommended => 'מומלץ';

  @override
  String get setupChoiceManual => 'אוסיף אותם בעצמי';

  @override
  String get setupChoiceManualBody =>
      'מגדירים את הסמסטר, ואז מוסיפים כל קורס ומתי הוא מתקיים.';

  @override
  String get builderTitle => 'הוספת הקורסים';

  @override
  String builderStep(int course, int step, int total) {
    return 'קורס $course · שלב $step מתוך $total';
  }

  @override
  String get builderNameTitle => 'איך קוראים לקורס?';

  @override
  String get builderNameHint => 'לדוגמה, חדו״א 1';

  @override
  String builderCodeTitle(String name) {
    return 'מה מספר הקורס של $name?';
  }

  @override
  String get builderCodeBody =>
      'לפיו LecCheck מוצא את ההקלטות של הקורס ב־Panopto. לא יודע? דלג: אפשר להוסיף אותו אחר כך.';

  @override
  String get builderLecturesTitle => 'מתי ההרצאות?';

  @override
  String get builderPracticesTitle => 'יש לו תרגולים?';

  @override
  String get builderLabsTitle => 'ומעבדות?';

  @override
  String get builderMeetingsBody =>
      'בחר ימים ושעות. כמה ימים באותן שעות? בחר את כולם. אין? דלג.';

  @override
  String get builderDaysMissing => 'בחר לפחות יום אחד';

  @override
  String get builderTimeMissing => 'בחר שעה';

  @override
  String get builderAddTime => 'הוסף מועד';

  @override
  String get builderAnotherTime => 'מועד נוסף';

  @override
  String get builderYourWeek => 'השבוע שלך עד עכשיו';

  @override
  String builderDoneTitle(String name) {
    return '$name נוסף למערכת השעות';
  }

  @override
  String get builderDoneBody =>
      'הוסף את הקורס הבא, או סיים כאן: תמיד אפשר להוסיף עוד מ„קורסים”.';

  @override
  String get builderAnother => 'הוסף קורס נוסף';

  @override
  String get builderFinish => 'זהו, סיימתי';

  @override
  String get builderEditDetails => 'ערוך פרטים';

  @override
  String get semesterName => 'שם הסמסטר';

  @override
  String get semesterNameRequired => 'הזן שם לסמסטר';

  @override
  String get semesterDefaultName => 'סמסטר א׳';

  @override
  String get startDate => 'תאריך התחלה';

  @override
  String get endDate => 'תאריך סיום';

  @override
  String get weekStartsOn => 'תחילת שבוע';

  @override
  String get semesterDatesTitle => 'לשנות את תאריכי הסמסטר?';

  @override
  String semesterDatesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count מפגשים מסומנים נמצאים מחוץ לתאריכים החדשים ויוסתרו.',
      one: 'מפגש מסומן אחד נמצא מחוץ לתאריכים החדשים ויוסתר.',
    );
    return '$_temp0 החזרת התאריכים תציג אותם שוב.';
  }

  @override
  String get visibleDays => 'ימים בתצוגה השבועית';

  @override
  String semesterLength(int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: '$weeks שבועות',
      two: 'שבועיים',
      one: 'שבוע אחד',
    );
    return '$_temp0';
  }

  @override
  String get dateRangeError => 'תאריך הסיום חייב להיות אחרי תאריך ההתחלה.';

  @override
  String get createSemester => 'יצירת סמסטר';

  @override
  String get addFirstCoursesTitle => 'הוספת הקורסים';

  @override
  String get addFirstCoursesSubtitle =>
      'הוסיפו כל קורס עם ההרצאות, התרגולים והמעבדות השבועיים שלו.';

  @override
  String get finishSetup => 'סיום';

  @override
  String weekOfTotal(int week, int total) {
    return 'שבוע $week מתוך $total';
  }

  @override
  String weekNumber(int week) {
    return 'שבוע $week';
  }

  @override
  String beforeSemester(String date) {
    return 'הסמסטר מתחיל ב-$date';
  }

  @override
  String get afterSemester => 'הסמסטר הסתיים';

  @override
  String get nowLabel => 'עכשיו';

  @override
  String get nextLabel => 'הבא';

  @override
  String startsIn(String duration) {
    return 'מתחיל בעוד $duration';
  }

  @override
  String endsIn(String duration) {
    return 'מסתיים בעוד $duration';
  }

  @override
  String durationDays(int days) {
    return '$days י׳';
  }

  @override
  String durationDaysHours(int days, int hours) {
    return '$days י׳ $hours ש׳';
  }

  @override
  String durationHours(int hours) {
    return '$hours ש׳';
  }

  @override
  String durationMinutes(int minutes) {
    return '$minutes דק׳';
  }

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '$hours ש׳ $minutes דק׳';
  }

  @override
  String get noClassesToday => 'אין שיעורים היום';

  @override
  String get widgetStale => 'פתח את LecCheck כדי לראות את השיעורים של היום';

  @override
  String get noUpcoming => 'אין מפגשים מתוכננים';

  @override
  String get needsMarking => 'ממתינים לסימון';

  @override
  String needsMarkingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count מפגשים',
      two: 'שני מפגשים',
      one: 'מפגש אחד',
    );
    return '$_temp0';
  }

  @override
  String get allCaughtUp => 'הכול מעודכן';

  @override
  String get allCaughtUpSubtitle => 'לכל מפגש שעבר יש סטטוס.';

  @override
  String get markAllAttended => 'סמן הכול כנכחתי';

  @override
  String get allCourses => 'כל הקורסים';

  @override
  String markAllConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'לסמן $count מפגשים כנכחתי?',
      one: 'לסמן מפגש אחד כנכחתי?',
    );
    return '$_temp0';
  }

  @override
  String get markAllConfirmBody =>
      'כל השיעורים שממתינים לסימון בכל הקורסים יסומנו כנכחתי. אפשר לבטל מיד אחר כך.';

  @override
  String get earlyAttendedTitle => 'המפגש עוד לא התחיל';

  @override
  String earlyAttendedBody(String when, String date, String time) {
    String _temp0 = intl.Intl.selectLogic(when, {
      'today': 'השיעור מתחיל היום ב-$time.',
      'tomorrow': 'השיעור מתחיל מחר ב-$time.',
      'other': 'השיעור מתחיל ב$date, ב-$time.',
    });
    return '$_temp0 לסמן כנכחתי בכל זאת?';
  }

  @override
  String get earlyAttendedConfirm => 'סמן כנכחתי';

  @override
  String markAllConfirmCourseBody(String course) {
    return 'כל השיעורים של $course שממתינים לסימון יסומנו כנכחתי. אפשר לבטל מיד אחר כך.';
  }

  @override
  String pastClassesTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count שיעורים כבר התקיימו',
      two: 'שני שיעורים כבר התקיימו',
      one: 'שיעור אחד כבר התקיים',
    );
    return '$_temp0';
  }

  @override
  String get pastClassesBody =>
      'הם התקיימו לפני שהוספתם את הקורסים ל־LecCheck. מה לעשות איתם?';

  @override
  String pastClassesBodyCourse(String course) {
    return 'הם התקיימו לפני שהוספתם את $course ל־LecCheck. מה לעשות איתם?';
  }

  @override
  String get pastClassesGoThrough => 'לעבור עליהם אחד־אחד';

  @override
  String get pastClassesLater => 'להשאיר בינתיים';

  @override
  String get pastReviewTitle => 'שיעורים שכבר התקיימו';

  @override
  String pastReviewProgress(int n, int total) {
    return '$n מתוך $total';
  }

  @override
  String get pastReviewDone => 'עברתם על כולם';

  @override
  String get pastReviewDoneBody =>
      'אלה שדילגתם עליהם עדיין מחכים ב„ממתינים לסימון” במסך הבית.';

  @override
  String get getStartedTitle => 'צעדים ראשונים';

  @override
  String getStartedProgress(int done, int total) {
    return '$done מתוך $total הושלמו';
  }

  @override
  String get getStartedCourses => 'הוספת הקורסים';

  @override
  String get getStartedPanopto => 'מציאת הקלטות השיעורים';

  @override
  String get getStartedPanoptoSub =>
      'הקישור של כל שיעור ב־Panopto, מתווסף מעצמו';

  @override
  String get getStartedReminders => 'הפעלת תזכורות';

  @override
  String get getStartedRemindersSub => 'לפני השיעור, ולסמן אותו אחריו';

  @override
  String get getStartedSync => 'סנכרון בין המכשירים';

  @override
  String get getStartedSyncSub =>
      'התחברו עם Google כדי לגבות ולהשתמש ב־LecCheck בכל המכשירים';

  @override
  String get panoptoIntroBody =>
      'האוניברסיטה שלכם מקליטה שיעורים ב־Panopto? LecCheck יכול להוסיף לכל שיעור את קישור ההקלטה בעצמו, זמן קצר אחרי השיעור.';

  @override
  String get panoptoIntroHow =>
      'כדי להגדיר, יוצרים ב־Panopto מפתח שמאפשר ל־LecCheck לראות את ההקלטות של הקורסים. זה לוקח כ־3 דקות, פעם אחת, והכי נוח במחשב.';

  @override
  String get panoptoIntroExperimental =>
      'זו תכונה ניסיונית: כדאי לבדוק את הקישורים שהיא מוצאת.';

  @override
  String get panoptoIntroNo => 'האוניברסיטה שלי לא משתמשת בזה';

  @override
  String get tipGotIt => 'הבנתי';

  @override
  String get tipToday =>
      'איך היה השיעור? החלק ימינה אם נכחת, שמאלה אם פספסת, או השתמש בכפתורים.';

  @override
  String get tipTodayDesktop =>
      'איך היה השיעור? לחצו על כפתור הסימון שלו אם הייתם, או קליק ימני עליו לשאר האפשרויות.';

  @override
  String get tipWeek =>
      'הקישו על מקום ריק כדי להוסיף שם שיעור. החליקו לשבועות אחרים, וצבטו כדי להגדיל.';

  @override
  String get tipWeekDesktop =>
      'לחצו על מקום ריק, או גררו על פני זמן, כדי להוסיף שם שיעור. גררו שיעור כדי להזיז אותו.';

  @override
  String get tipCourses =>
      'הקישו על קורס כדי לראות את השיעורים שלו ואיך אתם עומדים בו. בעריכה אפשר להוסיף דרישת נוכחות, מרצה וקישורים.';

  @override
  String get tipStats =>
      'כאן רואים איך אתם עומדים בכל קורס. הוסיפו לקורס דרישת נוכחות (בעריכת הקורס, „דרישת נוכחות”) כדי לראות כמה אתם קרובים אליה.';

  @override
  String get showTips => 'הצגת הטיפים שוב';

  @override
  String get showTipsSubtitle => 'טיפ קצר בכל מסך, בפעם הבאה שפותחים אותו';

  @override
  String get todaySchedule => 'המפגשים של היום';

  @override
  String get comingUp => 'בקרוב';

  @override
  String get allSessions => 'כל המפגשים';

  @override
  String get allClasses => 'כל המפגשים';

  @override
  String get nextClass => 'המפגש הבא';

  @override
  String get noClassesFound => 'לא נמצאו מפגשים';

  @override
  String get courseNothingMarked => 'עדיין לא סימנת מפגשים';

  @override
  String showAllCount(int count) {
    return 'הצג הכול ($count)';
  }

  @override
  String get swipeHint => 'החלק ימינה — נכחתי, שמאלה — פספסתי';

  @override
  String get openLink => 'פתיחת קישור';

  @override
  String get noSemesterTitle => 'אין עדיין סמסטר';

  @override
  String get noSemesterBody => 'צרו סמסטר כדי להתחיל לעקוב.';

  @override
  String get addCourseFirst => 'הוסיפו את הקורסים כדי לראות כאן את הלו״ז.';

  @override
  String get goToToday => 'מעבר להיום';

  @override
  String get jumpToDate => 'מעבר לתאריך';

  @override
  String get dayOptions => 'אפשרויות יום';

  @override
  String get markNoClassDay => 'אין שיעורים ביום הזה';

  @override
  String get markNoClassDaySubtitle =>
      'מבטל את כל המפגשים ביום הזה. אפשר לבטל את זה בכל רגע.';

  @override
  String get restoreDay => 'החזרת השיעורים';

  @override
  String get cancelAllClasses => 'ביטול כל השיעורים';

  @override
  String get cancelAllClassesSubtitle =>
      'או לסמן רק את השיעורים של היום הזה כמבוטלים, בלי להגדיר אותו כיום ללא שיעורים. שיעורים שיתווספו אליו אחר כך לא יבוטלו.';

  @override
  String get allClassesCanceled => 'כל השיעורים בוטלו';

  @override
  String get noClassReason => 'סיבה (אופציונלי)';

  @override
  String get noClassReasonHint => 'חג, שביתה, יום מבחן…';

  @override
  String get coursesTitle => 'קורסים';

  @override
  String get addCourse => 'הוספת קורס';

  @override
  String get addOneTimeSession => 'הוספת מפגש חד-פעמי';

  @override
  String get noCoursesYet => 'אין עדיין קורסים';

  @override
  String get noCoursesSubtitle =>
      'הוסיפו את הקורס הראשון עם המפגשים השבועיים שלו.';

  @override
  String nextSession(String when) {
    return 'הבא: $when';
  }

  @override
  String get noUpcomingSessions => 'אין מפגשים קרובים';

  @override
  String attendancePercent(int percent) {
    return '$percent% נוכחות';
  }

  @override
  String canMissMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'אפשר לפספס עוד $count שיעורים',
      two: 'אפשר לפספס עוד שני שיעורים',
      one: 'אפשר לפספס עוד שיעור אחד',
      zero: 'אי אפשר לפספס יותר',
    );
    return '$_temp0';
  }

  @override
  String get requirementAtRisk => 'חובה להגיע לכל המפגשים שנותרו';

  @override
  String get requirementFailed => 'כבר אי אפשר לעמוד בדרישה';

  @override
  String get requirementMet => 'הדרישה הושגה';

  @override
  String get sessionsHistory => 'מפגשים';

  @override
  String get courseNotes => 'הערות';

  @override
  String get courseLinks => 'קישורים';

  @override
  String get courseWebsite => 'אתר הקורס';

  @override
  String get lecturer => 'מרצה';

  @override
  String get contactsSection => 'אנשי קשר';

  @override
  String get contactsHint => 'מרצים ומתרגלים, עם כתובת המייל שלהם.';

  @override
  String get contactName => 'שם';

  @override
  String get contactEmail => 'אימייל';

  @override
  String get contactEmailInvalid => 'כדאי לבדוק את הכתובת';

  @override
  String get addContact => 'הוספת איש קשר';

  @override
  String get roleAssistant => 'מתרגל/ת';

  @override
  String get sendEmail => 'שליחת מייל';

  @override
  String get copyEmail => 'העתקת המייל';

  @override
  String get emailCopied => 'המייל הועתק';

  @override
  String get courseCode => 'קוד קורס';

  @override
  String get newCourse => 'קורס חדש';

  @override
  String get editCourse => 'עריכת קורס';

  @override
  String get courseName => 'שם הקורס';

  @override
  String get shortName => 'שם מקוצר';

  @override
  String get shortNameHelper => 'מוצג בתצוגה השבועית כשהשם המלא לא נכנס';

  @override
  String useShortName(String name) {
    return 'להשתמש ב„$name”';
  }

  @override
  String get courseNameRequired => 'יש להזין שם קורס';

  @override
  String get courseNotesHint => 'רשימת קריאה, כללי מבחן, הרכב ציון…';

  @override
  String get courseColor => 'צבע';

  @override
  String get extraLinks => 'קישורים';

  @override
  String get addLink => 'הוספת קישור';

  @override
  String get linkTitle => 'כותרת';

  @override
  String get linkUrl => 'כתובת';

  @override
  String get meetingsSection => 'מערכת שבועית';

  @override
  String get addMeeting => 'הוספת מפגש';

  @override
  String get noMeetingsYet => 'הוסיפו את ההרצאות, התרגולים והמעבדות של הקורס.';

  @override
  String get noMeetingsTitle => 'לשמור בלי מפגשים?';

  @override
  String noMeetingsBody(String name) {
    return '$name לא יופיע בבית ובשבוע עד שתוסיף לו הרצאה, תרגול או מעבדה.';
  }

  @override
  String get saveAnyway => 'לשמור בכל זאת';

  @override
  String get weekly => 'שבועי';

  @override
  String get oneTime => 'חד-פעמי';

  @override
  String get everyOtherWeek => 'פעם בשבועיים';

  @override
  String get firstWeek => 'שבוע ראשון';

  @override
  String get secondWeek => 'שבוע שני';

  @override
  String get weekday => 'יום';

  @override
  String get date => 'תאריך';

  @override
  String get meetingNotRecorded => 'לא מוקלט';

  @override
  String get meetingNotRecordedSubtitle =>
      'LecCheck לא יחפש ב-Panopto הקלטות של המפגש הזה.';

  @override
  String get startTime => 'התחלה';

  @override
  String get endTime => 'סיום';

  @override
  String get location => 'חדר / מיקום';

  @override
  String get endAfterStartError => 'שעת הסיום חייבת להיות אחרי שעת ההתחלה';

  @override
  String get removeMeeting => 'הסרת המפגש';

  @override
  String get removeMeetingTitle => 'להסיר את המפגש?';

  @override
  String removeMeetingBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count מפגשים שלו מסומנים.',
      one: 'מפגש אחד שלו מסומן.',
    );
    return '$_temp0 סיום מהשבוע הזה ישאיר אותם בסטטיסטיקה.';
  }

  @override
  String get endThisWeek => 'לסיים מהשבוע';

  @override
  String get deleteWithHistory => 'למחוק עם ההיסטוריה';

  @override
  String meetingFrom(String date) {
    return 'החל מ־$date';
  }

  @override
  String meetingUntil(String date) {
    return 'עד $date';
  }

  @override
  String meetingBetween(String from, String until) {
    return 'מ־$from עד $until';
  }

  @override
  String get meetingLinks => 'קישורים למפגש';

  @override
  String everyOtherWeekFrom(int week) {
    return 'פעם בשבועיים, החל משבוע $week';
  }

  @override
  String get newMeeting => 'מפגש חדש';

  @override
  String get editMeeting => 'עריכת מפגש';

  @override
  String get repeats => 'חזרה';

  @override
  String get meetingDaysHint => 'אפשר לבחור יום אחד או כמה';

  @override
  String get notesAndLinks => 'הערות וקישורים';

  @override
  String linksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count קישורים',
      one: 'קישור אחד',
    );
    return '$_temp0';
  }

  @override
  String get chooseCourse => 'בחירת קורס';

  @override
  String get moreOptions => 'אפשרויות נוספות';

  @override
  String addedToCourse(String course) {
    return 'נוסף לקורס $course';
  }

  @override
  String courseCreated(String course) {
    return 'הקורס $course נוצר';
  }

  @override
  String get everyWeek => 'כל שבוע';

  @override
  String get movedThisWeek => 'הועבר לשבוע הזה';

  @override
  String get movedEveryWeek => 'הועבר בכל השבועות';

  @override
  String get create => 'יצירה';

  @override
  String get previousMonth => 'החודש הקודם';

  @override
  String get nextMonth => 'החודש הבא';

  @override
  String get requirementsSection => 'דרישת נוכחות';

  @override
  String get requirementsHint =>
      'הגדירו נוכחות מינימלית ו-LecCheck יגיד לכם כמה מפגשים עוד אפשר להחסיר.';

  @override
  String get addRequirement => 'הוספת דרישה';

  @override
  String get minAttendance => 'נוכחות מינימלית';

  @override
  String get appliesTo => 'חל על';

  @override
  String get allTypes => 'כל המפגשים';

  @override
  String get recordingsCount => 'צפייה בהקלטה או קריאת סיכום נחשבות כנוכחות';

  @override
  String get discardChangesTitle => 'לבטל את השינויים?';

  @override
  String get discardChangesBody => 'השינויים בקורס לא נשמרו.';

  @override
  String get discard => 'ביטול שינויים';

  @override
  String get keepEditing => 'להמשיך לערוך';

  @override
  String get deleteCourseTitle => 'למחוק את הקורס?';

  @override
  String get deleteCourseBody =>
      'המפגשים וכל הסימונים שלו יימחקו. אפשר לבטל מיד אחרי.';

  @override
  String get courseDeleted => 'הקורס נמחק';

  @override
  String get applyChangeTitle => 'להחיל את השינוי על';

  @override
  String get applyAllWeeks => 'כל השבועות';

  @override
  String get applyFromThisWeek => 'מהשבוע הזה והלאה';

  @override
  String get sessionDetails => 'מפגש';

  @override
  String get status => 'סטטוס';

  @override
  String get sessionSubject => 'נושא';

  @override
  String get sessionSubjectHint => 'על מה היה השיעור?';

  @override
  String get sessionNotes => 'הערות למפגש זה';

  @override
  String get sessionNotesHint => 'נושאים, שיעורי בית, תזכורות…';

  @override
  String get recordingLink => 'קישור להקלטה';

  @override
  String get addRecordingLink => 'הוספת קישור להקלטה';

  @override
  String get thisWeekOnly => 'רק השבוע';

  @override
  String get moveSession => 'שינוי תאריך, שעה או חדר';

  @override
  String get resetChanges => 'ביטול השינויים לשבוע הזה';

  @override
  String get movedLabel => 'שונה השבוע';

  @override
  String get countsTowardAttendance => 'נספר בנוכחות';

  @override
  String get countsTowardAttendanceOff =>
      'לא נכלל באחוז הנוכחות, ברצף ובדרישות';

  @override
  String get notCountedLabel => 'לא נספר בנוכחות';

  @override
  String get hasRecordingLink => 'יש קישור להקלטה';

  @override
  String get hasNote => 'יש הערה';

  @override
  String get filterHasRecording => 'עם הקלטה';

  @override
  String get filterHasNote => 'עם הערה';

  @override
  String get sortNewest => 'מהחדש לישן';

  @override
  String get sortOldest => 'מהישן לחדש';

  @override
  String get sortCourse => 'לפי קורס';

  @override
  String get sortRecordingsFirst => 'הקלטות קודם';

  @override
  String get canceledByHolidayHint => 'בוטל בגלל יום ללא שיעורים';

  @override
  String canceledForHoliday(String name) {
    return 'אין שיעור: $name';
  }

  @override
  String get removeOneTime => 'הסרת המפגש החד-פעמי';

  @override
  String get statsTitle => 'סטטיסטיקה';

  @override
  String get attendance => 'נוכחות';

  @override
  String get attendanceHow => 'איך זה מחושב';

  @override
  String get attendanceExplained =>
      '„נכחתם” סופר רק מפגשים שהייתם בהם. „כולל הקלטות” סופר גם מפגשים שצפיתם בהקלטה שלהם או קראתם את הסיכום שלהם. שניהם מתוך המפגשים שנכחתם בהם, השלמתם או החסרתם: מפגשים שדילגתם עליהם, שבוטלו או שעוד לא סימנתם לא נספרים. דרישת הנוכחות של כל קורס קובעת בעצמה אם הקלטות נספרות.';

  @override
  String get statsThisSemester => 'הסמסטר הזה';

  @override
  String attendedOfTotal(int count, int total) {
    return 'נכחתם ב-$count מתוך $total';
  }

  @override
  String withRecordingsOfTotal(int count, int total, int percent) {
    return 'כולל הקלטות $count מתוך $total · $percent%';
  }

  @override
  String get statsNotMarked => 'לא סומן';

  @override
  String get statsToCome => 'עוד לא התקיימו';

  @override
  String get recordingsDontCount => 'הקלטות לא נספרות בדרישה הזו';

  @override
  String courseAttendedLine(int percent, int attended, int decided) {
    return '$percent% נוכחות · $attended מתוך $decided';
  }

  @override
  String caughtUpCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count השלמות',
      one: 'השלמה אחת',
    );
    return '$_temp0';
  }

  @override
  String get toMark => 'לסימון';

  @override
  String get byCourse => 'לפי קורס';

  @override
  String get statusMix => 'מפגשים שעברו';

  @override
  String get catchUp => 'השלמת הקלטות';

  @override
  String get noDataYet => 'סמנו כמה מפגשים כדי לראות כאן נתונים.';

  @override
  String get account => 'חשבון';

  @override
  String get guestMode => 'לא מחובר';

  @override
  String get guestModeSubtitle => 'הנתונים נשמרים רק במכשיר הזה.';

  @override
  String get appearance => 'מראה';

  @override
  String get themeMode => 'מצב';

  @override
  String get themeSystem => 'מערכת';

  @override
  String get themeLight => 'בהיר';

  @override
  String get themeDark => 'כהה';

  @override
  String get pureBlack => 'שחור מלא';

  @override
  String get pureBlackSubtitle => 'מצב כהה עמוק יותר למסכי OLED';

  @override
  String get colorTheme => 'ערכת צבעים';

  @override
  String get presetWallpaper => 'טפט';

  @override
  String get presetPaper => 'נייר';

  @override
  String get presetLagoon => 'לגונה';

  @override
  String get presetBlossom => 'פריחה';

  @override
  String get presetForest => 'יער';

  @override
  String get presetGrape => 'ענב';

  @override
  String get presetCustom => 'מותאם אישית';

  @override
  String get customColorTitle => 'הצבע שלך';

  @override
  String get language => 'שפה';

  @override
  String get languageSystem => 'ברירת המחדל של המערכת';

  @override
  String get time24h => 'תצוגת 24 שעות';

  @override
  String get weekDirection => 'כיוון הלוח השבועי';

  @override
  String get weekDirectionAuto => 'אוטומטי (לפי השפה)';

  @override
  String get weekDirectionLtr => 'משמאל לימין';

  @override
  String get weekDirectionRtl => 'מימין לשמאל';

  @override
  String get framePacing => 'תנועה חלקה במסכים מהירים';

  @override
  String get framePacingSubtitle =>
      'התמונה מתעדכנת בקצב הרענון של המסך שלך (100 Hz, 144 Hz…) במקום 60 פעמים בשנייה.';

  @override
  String get framePacingRestart => 'ייכנס לתוקף בפעם הבאה ש־LecCheck ייפתח.';

  @override
  String get framePacingNoWayland => 'עובד רק בשולחן עבודה עם Wayland.';

  @override
  String get time24hSubtitle => 'הצגת 14:30 במקום 2:30 PM';

  @override
  String get meetingNumbers => 'מספור מפגשים';

  @override
  String get meetingNumbersSubtitle => 'הצגת #1, #2… לכל קורס וסוג';

  @override
  String get semesterSection => 'סמסטר';

  @override
  String get semesters => 'סמסטרים';

  @override
  String get addSemester => 'הוספת סמסטר';

  @override
  String get editSemester => 'עריכת סמסטר';

  @override
  String deleteSemesterTitle(String name) {
    return 'למחוק את „$name”?';
  }

  @override
  String deleteSemesterBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'כל $count הקורסים שלו והסימונים שלהם יימחקו. אפשר לבטל מיד אחרי.',
      one: 'הקורס שלו והסימונים יימחקו. אפשר לבטל מיד אחרי.',
      zero: 'אין בו קורסים עדיין. אפשר לבטל מיד אחרי.',
    );
    return '$_temp0';
  }

  @override
  String get semesterDeleted => 'הסמסטר נמחק';

  @override
  String get activeSemester => 'פעיל';

  @override
  String get noClassDays => 'חגים וימים ללא שיעורים';

  @override
  String get noClassDaysSubtitle => 'מפגשים בתאריכים האלה יוצגו כמבוטלים.';

  @override
  String get addNoClassRange => 'הוספת תאריכים';

  @override
  String get holidaysTitle => 'חגים יהודיים וישראליים';

  @override
  String get holidaysAdd => 'הוספת ימי החופש המקובלים בסמסטר הזה';

  @override
  String holidaysApplied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ימים בלי שיעורים',
      one: 'יום אחד בלי שיעורים',
    );
    return '$_temp0';
  }

  @override
  String get holidaysIntro =>
      'בחגים המסומנים השיעורים מבוטלים. ההצעה: ימי החופש המקובלים באוניברסיטאות בישראל.';

  @override
  String get holidaysInIsrael => 'תאריכים כמו בישראל';

  @override
  String get holidaysInIsraelSubtitle => 'כשכבוי: חגים של יומיים, כמו בחו״ל';

  @override
  String get holidaysNone => 'אין חגים בתאריכי הסמסטר.';

  @override
  String get semesterHolidays => 'הוספת חגים יהודיים וישראליים';

  @override
  String get semesterHolidaysSubtitle =>
      'השיעורים יבוטלו בימי החופש המקובלים. אפשר לשנות בהגדרות.';

  @override
  String holidayName(String name) {
    String _temp0 = intl.Intl.selectLogic(name, {
      'erevRoshHashana': 'ערב ראש השנה',
      'roshHashana': 'ראש השנה',
      'fastOfGedaliah': 'צום גדליה',
      'erevYomKippur': 'ערב יום כיפור',
      'yomKippur': 'יום כיפור',
      'erevSukkot': 'ערב סוכות',
      'sukkot': 'סוכות',
      'cholHamoedSukkot': 'חול המועד סוכות',
      'hoshanaRabba': 'הושענא רבה',
      'sheminiAtzeret': 'שמיני עצרת',
      'simchatTorah': 'שמחת תורה',
      'sheminiAtzeretSimchatTorah': 'שמחת תורה',
      'chanukah': 'חנוכה',
      'tenthOfTevet': 'צום עשרה בטבת',
      'fastOfEsther': 'תענית אסתר',
      'purim': 'פורים',
      'shushanPurim': 'שושן פורים',
      'erevPesach': 'ערב פסח',
      'pesach': 'פסח',
      'cholHamoedPesach': 'חול המועד פסח',
      'yomHaShoah': 'יום השואה',
      'yomHaZikaron': 'יום הזיכרון',
      'yomHaAtzmaut': 'יום העצמאות',
      'lagBaOmer': 'ל״ג בעומר',
      'yomYerushalayim': 'יום ירושלים',
      'erevShavuot': 'ערב שבועות',
      'shavuot': 'שבועות',
      'seventeenTammuz': 'צום י״ז בתמוז',
      'tishaBav': 'תשעה באב',
      'fasts': 'צומות',
      'other': 'חג',
    });
    return '$_temp0';
  }

  @override
  String get data => 'נתונים';

  @override
  String get exportData => 'ייצוא גיבוי';

  @override
  String get exportDataSubtitle => 'שמירת קובץ JSON עם כל הסמסטרים';

  @override
  String get importData => 'ייבוא גיבוי';

  @override
  String get importDataSubtitle =>
      'שחזור גיבוי של LecCheck (כולל קבצים מהאפליקציה הישנה)';

  @override
  String get importDone => 'יובא';

  @override
  String get importFailed => 'הקובץ הזה אינו גיבוי של LecCheck.';

  @override
  String get exportDone => 'הגיבוי נשמר';

  @override
  String get about => 'אודות';

  @override
  String get version => 'גרסה';

  @override
  String get sourceCode => 'קוד מקור';

  @override
  String get license => 'רישיון';

  @override
  String get licenseSummary =>
      'תוכנה חופשית לפי GNU GPL גרסה 3 ואילך, ללא אחריות.';

  @override
  String get developer => 'מפתחים';

  @override
  String get developerTools => 'כלי מפתחים';

  @override
  String get developerToolsSubtitle =>
      'בדיקת התראות, סנכרון, גיבויים והווידג׳ט במכשיר הזה';

  @override
  String devModeSteps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'עוד $count הקשות להפעלת מצב מפתחים',
      one: 'עוד הקשה אחת להפעלת מצב מפתחים',
    );
    return '$_temp0';
  }

  @override
  String get devModeOn => 'מצב מפתחים פעיל';

  @override
  String get devModeAlreadyOn => 'מצב מפתחים כבר פעיל';

  @override
  String get signInFailed => 'ההתחברות נכשלה. בדקו את החיבור ונסו שוב.';

  @override
  String get signInNotInvited =>
      'הסנכרון בענן נמצא בבטא סגורה, והחשבון הזה עדיין לא ברשימה. LecCheck ממשיך לעבוד במכשיר הזה גם בלעדיו.';

  @override
  String get syncSignedOutTitle => 'התנתקת מהחשבון';

  @override
  String get signInUnreadableTitle => 'לא ניתן לקרוא את פרטי ההתחברות';

  @override
  String get signInUnreadableBody =>
      'האחסון המאובטח של המערכת לא הגיב. ההתחברות שלך עדיין שמורה, ושום דבר לא נמחק.';

  @override
  String get signInAgain => 'התחברות מחדש';

  @override
  String syncSignedOutBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count שינויים במכשיר הזה יסונכרנו אחרי ההתחברות.',
      one: 'שינוי אחד במכשיר הזה יסונכרן אחרי ההתחברות.',
    );
    return '$_temp0';
  }

  @override
  String get devSignIn => 'התחברות מפתחים';

  @override
  String get restoringData => 'משחזרים את הנתונים שלך…';

  @override
  String syncSynced(String time) {
    return 'סונכרן $time';
  }

  @override
  String get justNow => 'הרגע';

  @override
  String get syncSyncing => 'מסנכרן…';

  @override
  String get syncConnecting => 'מתחבר…';

  @override
  String get syncOffline => 'אין חיבור — השינויים יסונכרנו אחר כך';

  @override
  String syncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count שינויים ממתינים לסנכרון',
      two: 'שני שינויים ממתינים לסנכרון',
      one: 'שינוי אחד ממתין לסנכרון',
    );
    return '$_temp0';
  }

  @override
  String get syncNotConfigured => 'הסנכרון לא מוגדר בגרסה הזו.';

  @override
  String get syncNow => 'סנכרון עכשיו';

  @override
  String get syncUpToDate => 'הכול מעודכן';

  @override
  String get syncNowFailed => 'לא ניתן לסנכרן כרגע. השינויים שלך נשמרים.';

  @override
  String get signOut => 'התנתקות';

  @override
  String get signOutTitle => 'להתנתק?';

  @override
  String get signOutBody =>
      'הנתונים נשמרים בחשבון Google שלך, ואפשר לקבל אותם בחזרה בהתחברות מחדש. לשמור עותק גם במכשיר הזה?';

  @override
  String get keepData => 'לשמור במכשיר';

  @override
  String get removeData => 'להסיר מהמכשיר';

  @override
  String get signOutEverywhere => 'התנתקות מכל המכשירים';

  @override
  String get signOutEverywhereTitle => 'להתנתק בכל המכשירים?';

  @override
  String get signOutEverywhereBody =>
      'כל המכשירים שמחוברים לחשבון, כולל המכשיר הזה, יצטרכו להתחבר מחדש. הנתונים יישארו בחשבון ובכל מכשיר.';

  @override
  String get accountActionFailed =>
      'אין חיבור לשרת, ולכן שום דבר לא השתנה. אפשר לנסות שוב כשיהיה חיבור.';

  @override
  String get deleteCloudData => 'מחיקת הנתונים בענן';

  @override
  String get deleteCloudWord => 'מחיקה';

  @override
  String typeToConfirm(String word) {
    return 'כדי לאשר, יש להקליד $word';
  }

  @override
  String get deleteCloudTitle => 'למחוק את הנתונים בענן?';

  @override
  String get deleteCloudBody =>
      'הנתונים המסונכרנים יימחקו מהשרת, וכל המכשירים יתנתקו. במכשיר הזה יישאר עותק. אם מכשיר אחר יתחבר שוב לחשבון, העותק שלו יסונכרן חזרה.';

  @override
  String get linkNotOpened => 'אי אפשר לפתוח את הקישור הזה';

  @override
  String get replaceDataTitle => 'להחליף חשבון?';

  @override
  String get replaceDataBody =>
      'במכשיר הזה יש נתונים של חשבון אחר. ההתחברות תחליף אותם בנתונים של החשבון הזה.';

  @override
  String get replace => 'החלף';

  @override
  String get syncHint =>
      'התחברו כדי לסנכרן עם המכשירים האחרים שלכם. בחינם, והנתונים נשארים פרטיים לחשבון שלכם.';

  @override
  String get notifications => 'התראות';

  @override
  String get beforeClass => 'לפני השיעור';

  @override
  String get beforeClassSubtitle => 'תזכורת עם החדר והקישור';

  @override
  String get afterClass => 'אחרי השיעור: איך היה?';

  @override
  String get afterClassSubtitle => 'סימון נוכחות ישר מההתראה';

  @override
  String get courseReminders => 'תזכורות לקורס הזה';

  @override
  String get courseRemindersSubtitle =>
      'לפני השיעורים שלו ואחריהם, לפי ההגדרות';

  @override
  String get mutedCourses => 'קורסים בלי תזכורות';

  @override
  String minutesShort(int minutes) {
    return '$minutes דק׳';
  }

  @override
  String get testNotification => 'שליחת התראת בדיקה';

  @override
  String notificationFailed(String error) {
    return 'לא ניתן להציג את ההתראה: $error';
  }

  @override
  String get notificationsBlocked =>
      'ההתראות חסומות. אפשרו אותן בהגדרות המערכת.';

  @override
  String notifyBeforeTitle(String course, String type, int minutes) {
    return '$course · $type בעוד $minutes דק׳';
  }

  @override
  String notifyAfterTitle(String course) {
    return 'איך היה ב$course?';
  }

  @override
  String get notifyWatchLater => 'אצפה אחר כך';

  @override
  String get notifyTestTitle => 'התזכורות של LecCheck פעילות';

  @override
  String get notifyTestBody => 'כך ייראו התזכורות לפני ואחרי השיעור.';

  @override
  String get channelBefore => 'לפני השיעור';

  @override
  String get channelAfter => 'אחרי השיעור';

  @override
  String get previousWeek => 'השבוע הקודם';

  @override
  String get nextWeek => 'השבוע הבא';

  @override
  String get rightClickHint => 'לחיצה ימנית על מפגש פותחת אפשרויות נוספות';

  @override
  String get details => 'פרטים';

  @override
  String get goToCourse => 'מעבר לקורס';

  @override
  String get showInWeek => 'הצג בלוח השבועי';

  @override
  String get selectSessionHint => 'בחרו מפגש כדי לראות כאן את הפרטים שלו';

  @override
  String get keyboardShortcuts => 'קיצורי מקלדת';

  @override
  String get keyboardShortcutsSubtitle => 'אפשר להציג אותם בכל רגע עם F1';

  @override
  String get shortcutTabs => 'מעבר בין הלשוניות';

  @override
  String get shortcutSearch => 'חיפוש מפגשים';

  @override
  String get shortcutWeeks => 'שבוע קודם / הבא';

  @override
  String get shortcutZoom => 'הגדלה / הקטנה / איפוס של תצוגת השבוע';

  @override
  String get shortcutMark =>
      'סמן מפגש פתוח: נכחתי, פספסתי, צפיתי, קראתי סיכום, דילגתי, בוטל';

  @override
  String get shortcutBack => 'סגירה / חזרה';

  @override
  String get undone => 'הפעולה בוטלה';

  @override
  String get shortcutUndo => 'ביטול השינוי האחרון';

  @override
  String get startTab => 'פתיחה במסך';

  @override
  String get startTabSubtitle => 'המסך שבו LecCheck נפתח במכשיר הזה';

  @override
  String get shortcutHelp => 'הצגת הרשימה הזו';

  @override
  String get thisDevice => 'המכשיר הזה';

  @override
  String get addWidget => 'הוספת וידג׳ט למסך הבית';

  @override
  String get addWidgetSubtitle => 'המפגשים של היום עם סימון בלחיצה אחת';

  @override
  String get altStoreRefresh => 'יש לרענן ב-AltStore או ב-SideStore כל שבוע';

  @override
  String get altStoreRefreshSubtitle =>
      'אפליקציות שהותקנו עם Apple ID חינמי מפסיקות להיפתח אחרי 7 ימים בלי רענון.';

  @override
  String get notificationsOff => 'ההתראות של LecCheck כבויות';

  @override
  String get notificationsOffSubtitle => 'התזכורות לא יופיעו עד שתאפשרו אותן.';

  @override
  String get allow => 'לאפשר';

  @override
  String get remindersWhileOpen =>
      'במחשב הזה התזכורות מופיעות כש-LecCheck פתוח.';

  @override
  String get remindersNotHere =>
      'תזכורות עדיין לא זמינות ב-Windows. הן יגיעו בגרסה מאוחרת יותר.';

  @override
  String get openSettings => 'לפתוח את ההגדרות';

  @override
  String get notificationsOffOpenSettings =>
      'יש להפעיל את ההתראות של LecCheck בהגדרות המערכת ולחזור לכאן.';

  @override
  String reminderChannelOff(String channel) {
    return 'ההתראות „$channel” כבויות בהגדרות המערכת.';
  }

  @override
  String get exactAlarmsOff => 'תזכורות עלולות להגיע באיחור';

  @override
  String get exactAlarmsOffSubtitle =>
      'יש לאפשר „שעונים מעוררים ותזכורות” כדי שיגיעו בדיוק בזמן.';

  @override
  String get backgroundRestricted => 'השימוש ברקע מוגבל';

  @override
  String get backgroundRestrictedSubtitle =>
      'התזכורות לא יופיעו כל עוד LecCheck מוגבל. יש להגדיר את השימוש בסוללה כ„ללא הגבלה”.';

  @override
  String get batteryOptimized => 'אופטימיזציית הסוללה פועלת';

  @override
  String get batteryOptimizedSubtitle =>
      'אנדרואיד עלולה לעכב תזכורות. כדאי לכבות את האופטימיזציה עבור LecCheck.';

  @override
  String get batteryOptimizedSamsung =>
      'בטלפונים של סמסונג תזכורות עלולות להתעכב או להתפספס. כדאי לכבות את האופטימיזציה ולהוציא את LecCheck מ„אפליקציות במצב שינה” (הגדרות ← סוללה ← הגבלות שימוש ברקע).';

  @override
  String get turnOff => 'לכבות';

  @override
  String autostartHint(String maker) {
    return 'בטלפונים של $maker יש לאפשר גם הפעלה אוטומטית (Autostart) של LecCheck, אחרת התזכורות עלולות להיפסק.';
  }

  @override
  String get howTo => 'איך?';

  @override
  String updateAvailable(String version) {
    return 'גרסה $version של LecCheck זמינה';
  }

  @override
  String get updateLinuxHint =>
      'LecCheck ל-Linux מגיע עכשיו כ-Flatpak: בדף הגרסה מוסבר איך להתקין אותו.';

  @override
  String get updateDownload => 'הורדה';

  @override
  String get updateWhatsNew => 'מה חדש';

  @override
  String get updateLater => 'אחר כך';

  @override
  String get updateSkip => 'לדלג על הגרסה הזו';

  @override
  String get updateInstall => 'עדכון';

  @override
  String get updateDownloading => 'מתבצעת הורדה…';

  @override
  String get updateInstalling => 'מתבצעת התקנה…';

  @override
  String get updateInstallNow => 'התקנה';

  @override
  String get updateInstallHint =>
      'יש לאשר את העדכון במתקין של אנדרואיד. בפעם הראשונה יש לאפשר ל-LecCheck להתקין אפליקציות.';

  @override
  String get updateRestart => 'הפעלה מחדש';

  @override
  String get updateRestartHint =>
      'העדכון הותקן. יש להפעיל את LecCheck מחדש כדי להשתמש בגרסה החדשה.';

  @override
  String get updateFailed =>
      'העדכון נכשל. אפשר לנסות שוב או להוריד דרך הדפדפן.';

  @override
  String get updateInBrowser => 'פתיחה בדפדפן';

  @override
  String updateYouHave(String version) {
    return 'הגרסה שלך: $version';
  }

  @override
  String get updateStepDownload => 'הורדה';

  @override
  String get updateStepVerify => 'בדיקת הקובץ';

  @override
  String get updateStepInstall => 'התקנה';

  @override
  String get updateVerified => 'ה-SHA-256 תואם לגרסה החתומה';

  @override
  String get updateNotVerified =>
      'הקובץ שהורד לא תואם לגרסה החתומה, ולכן הוא לא הותקן. אפשר לנסות שוב, ואם זה חוזר על עצמו, להוריד דרך הדפדפן.';

  @override
  String updateBytes(String done, String total) {
    return '$done מתוך $total';
  }

  @override
  String get updateInstalled => 'הותקן';

  @override
  String get updateOpensInstaller => 'המתקין של Android ייפתח כדי לסיים';

  @override
  String updateSize(String size) {
    return 'הורדה של $size';
  }

  @override
  String updateWhatsNewIn(String version) {
    return 'מה חדש בגרסה $version';
  }

  @override
  String get updateWhatsNewSince => 'מה חדש מאז הגרסה שלך';

  @override
  String get updateFlatpakHint =>
      'העדכונים מגיעים דרך Flatpak. בפעם הראשונה ייתכן שתופיע שאלה אם לאפשר ל-LecCheck לעדכן את עצמו.';

  @override
  String get updateChecking => 'מתבצעת בדיקת הקובץ…';

  @override
  String get updateVerifiedFlatpak => 'אומת על ידי Flatpak: המאגר חתום';

  @override
  String get updateFlatpakInstalling => 'Flatpak מוריד ומתקין את העדכון';

  @override
  String get updateFailedNetwork =>
      'לא ניתן היה להוריד את העדכון. כדאי לבדוק את החיבור לאינטרנט ולנסות שוב.';

  @override
  String get updateFailedNotFound =>
      'קובץ העדכון עדיין לא נמצא ב-GitHub. אפשר לנסות שוב בעוד כמה דקות.';

  @override
  String get updateFailedSpace =>
      'אין מספיק מקום לעדכון. יש לפנות מקום ולנסות שוב.';

  @override
  String get updateFailedInstaller =>
      'המתקין של Android לא נפתח. יש לאפשר ל-LecCheck להתקין אפליקציות (הגדרות ← אפליקציות ← LecCheck ← התקנת אפליקציות לא מוכרות) ולנסות שוב.';

  @override
  String get updateFailedFlatpakDenied =>
      'עדכון מתוך LecCheck לא מורשה, כי נבחר „דחייה” כש-Flatpak שאל. אפשר לעדכן במרכז התוכנה, או לאפשר זאת בפקודה הבאה ולנסות שוב:';

  @override
  String get updateFailedFlatpakPermissions =>
      'הגרסה הזו צריכה הרשאות חדשות, ולכן Flatpak מתקין אותה רק באישור שלך: אפשר לעדכן את LecCheck במרכז התוכנה, או בפקודה הבאה:';

  @override
  String get updateFailedFlatpakNotYet =>
      'Flatpak עדיין לא רואה את הגרסה החדשה: עדכון המאגר שלו יכול לקחת כמה דקות. כדאי לנסות שוב בקרוב.';

  @override
  String get updateFailedFlatpak => 'Flatpak לא הצליח להתקין את העדכון.';

  @override
  String get updateRestartFailed =>
      'לא ניתן היה להפעיל מחדש את LecCheck. יש לסגור ולפתוח אותו שוב כדי להשתמש בגרסה החדשה.';

  @override
  String get updateSetupReady =>
      'מוכן. בהפעלה מחדש LecCheck נסגר ונפתח שוב עם הגרסה החדשה תוך כמה שניות.';

  @override
  String get updateFailedSetup =>
      'ההתקנה לא התחילה. אפשר לנסות שוב, או להוריד אותה מדף הגרסה.';

  @override
  String get updateWindowsHint =>
      'העותק הזה של LecCheck לא הותקן בתוכנית ההתקנה שלו, ולכן הוא לא יכול להתעדכן בעצמו: אפשר להוריד את ההתקנה מהאתר.';

  @override
  String get updateClosingTitle => 'מעדכנים את LecCheck…';

  @override
  String get updateClosingBody => 'הוא ייפתח שוב תוך כמה שניות.';

  @override
  String updatedTo(String version) {
    return 'העדכון לגרסה $version הושלם';
  }

  @override
  String updateNotInstalled(String version) {
    return 'העדכון לגרסה $version לא הותקן. אפשר לנסות שוב.';
  }

  @override
  String get updateCopyCommand => 'העתקת הפקודה';

  @override
  String get updateCommandCopied => 'הפקודה הועתקה';

  @override
  String get updateMove => 'מעבר ל-Flatpak';

  @override
  String get updateMoveHint =>
      'LecCheck ל-Linux מגיע עכשיו כ-Flatpak: כדי לקבל את הגרסה הזו צריך לעבור אליה.';

  @override
  String get moveTitle => 'LecCheck עובר ל-Flatpak';

  @override
  String get moveIntro =>
      'ב-Linux הגרסאות החדשות מגיעות כ-Flatpak, ולכן הגרסה הזו לא תתעדכן יותר. המעבר לוקח כמה דקות, ואחריו LecCheck מתעדכן דרך Flatpak (וגם דרך מרכז התוכנה).';

  @override
  String get moveSignedInNote =>
      'החשבון שלך מחובר, ולכן הנתונים עוברים דרכו: יש להתחבר שוב ב-LecCheck החדש.';

  @override
  String get moveGuestNote =>
      'הנתונים עוברים בגיבוי: יש לשמור אותו, ואז ב־LecCheck החדש לבחור „המשך ללא חשבון” ואחר כך „ייבוא גיבוי”.';

  @override
  String get moveStepSync => 'סנכרון הנתונים';

  @override
  String get moveStepBackup => 'שמירת גיבוי';

  @override
  String get moveStepInstall => 'התקנת ה-Flatpak';

  @override
  String get moveStepRemove => 'הסרת הגרסה הזו';

  @override
  String get moveSyncing => 'מתבצע סנכרון של השינויים האחרונים…';

  @override
  String get moveSynced => 'הכול נמצא בחשבון שלך';

  @override
  String get moveNotSynced =>
      'חלק מהשינויים לא סונכרנו, ולכן כדאי לשמור גיבוי כדי להעביר אותם.';

  @override
  String get moveNothingToBring => 'אין נתונים להעביר';

  @override
  String moveBackupSaved(String file) {
    return 'נשמר בשם $file';
  }

  @override
  String get moveSaveBackup => 'שמירת גיבוי…';

  @override
  String get moveInstalling =>
      'מתבצעת הורדה של LecCheck ושל סביבת ההרצה שהוא חולק עם אפליקציות Flatpak אחרות…';

  @override
  String get moveInstalled => 'הותקן';

  @override
  String get moveRemoving => 'מתבצעת הסרה…';

  @override
  String moveRemoveNote(String path) {
    return 'הנתונים שכאן נשארים ב-$path כגיבוי נוסף.';
  }

  @override
  String get moveReadySignedIn =>
      'המעבר הסתיים. יש לפתוח את LecCheck ולהתחבר עם אותו חשבון: הנתונים יחזרו.';

  @override
  String get moveReadyGuest =>
      'המעבר הסתיים. יש לפתוח את LecCheck, לבחור „המשך ללא חשבון” ואחר כך „ייבוא גיבוי”.';

  @override
  String get moveReadyEmpty =>
      'המעבר הסתיים. יש לפתוח את LecCheck כדי להגדיר אותו.';

  @override
  String get moveStart => 'מעבר';

  @override
  String get moveOpen => 'פתיחת LecCheck';

  @override
  String get moveNoFlatpak =>
      'Flatpak לא מותקן במחשב הזה. יש להתקין אותו ולנסות שוב.';

  @override
  String get moveHowToInstallFlatpak => 'איך מתקינים Flatpak';

  @override
  String get moveInstallFailed => 'התקנת ה-Flatpak נכשלה.';

  @override
  String get moveRemoveFailed => 'לא ניתן היה להסיר את הגרסה הזו.';

  @override
  String get moveBackupFailed => 'לא ניתן היה לשמור את הגיבוי.';

  @override
  String get moveCardSubtitle => 'כדאי לעבור עכשיו כדי להמשיך לקבל עדכונים.';

  @override
  String get checkForUpdates => 'בדיקת עדכונים';

  @override
  String get checkForUpdatesSubtitle => 'בכל הפעלה, מ-GitHub';

  @override
  String get checkNow => 'לבדוק עכשיו';

  @override
  String get upToDate => 'LecCheck מעודכן';

  @override
  String get upgradeRequired => 'יש לעדכן את LecCheck כדי להמשיך לסנכרן';

  @override
  String get reportProblem => 'דיווח על בעיה';

  @override
  String get reportProblemSubtitle => 'לספר למפתח מה השתבש';

  @override
  String get reportDescription => 'מה קרה?';

  @override
  String get reportDescriptionHint => 'מה עשית, למה ציפית ומה קרה בפועל?';

  @override
  String get reportContact => 'אימייל לתשובה (לא חובה)';

  @override
  String get reportIncludeDiagnostics => 'לצרף נתוני אבחון';

  @override
  String get reportIncludeDiagnosticsSubtitle =>
      'גרסת האפליקציה, המכשיר, מצב התזכורות והסנכרון והיומן האחרון, שעשוי לכלול שמות קורסים';

  @override
  String get reportPreview => 'מה יישלח';

  @override
  String get reportSend => 'שליחה';

  @override
  String get reportSent => 'תודה! הדיווח נשלח.';

  @override
  String get reportSaved => 'נשמר: יישלח כשיהיה חיבור לאינטרנט.';

  @override
  String get reportRefused => 'הדיווח לא התקבל.';

  @override
  String get reportOff =>
      'שליחת דיווחים כבויה כרגע, ולכן אי אפשר לשלוח את הדיווח.';

  @override
  String get reportTooMany =>
      'הגעת למספר הדיווחים המרבי להיום. אפשר לנסות שוב מחר.';

  @override
  String get reportUnavailable => 'דיווחים לא זמינים בגרסה הזו.';

  @override
  String get lastErrorTitle => 'משהו השתבש בפעם הקודמת';

  @override
  String get lastErrorSubtitle => 'לשלוח דיווח כדי שאפשר יהיה לתקן?';

  @override
  String get notNow => 'לא עכשיו';

  @override
  String get presetAccent => 'צבע המערכת';

  @override
  String get importTitle => 'לייבא את הגיבוי?';

  @override
  String get importConfirm => 'ייבא';

  @override
  String get importMergeBody => 'יתווסף רק מה שאין לך. שום דבר שלך לא ישתנה.';

  @override
  String get importReplaceBody =>
      'הגרסאות שלך יוחלפו באלה שבגיבוי, בכל המכשירים שלך. לפני כן יישמר גיבוי אוטומטי.';

  @override
  String get restoreNothing => 'הנתונים שלך כבר זהים לנתונים שבגיבוי הזה.';

  @override
  String get snapshotUnreadable =>
      'לא ניתן לקרוא את הגיבוי הזה. בחר גיבוי אחר.';

  @override
  String get changesRemoved => 'יוסרו';

  @override
  String get changesChanged => 'ישתנו';

  @override
  String get changesAdded => 'יתווספו';

  @override
  String changesMarks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count סימונים',
      two: 'שני סימונים',
      one: 'סימון אחד',
    );
    return '$_temp0';
  }

  @override
  String changesClassDetails(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'פרטים של $count שיעורים',
      two: 'פרטים של שני שיעורים',
      one: 'פרטים של שיעור אחד',
    );
    return '$_temp0';
  }

  @override
  String get changesCourseDetails => 'פרטי הקורס';

  @override
  String get importMerge => 'הוסף את החסר';

  @override
  String get importNothing => 'כל מה שבגיבוי כבר נמצא כאן.';

  @override
  String importSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count פריטים לא קריאים ולא ייובאו.',
      one: 'פריט אחד לא קריא ולא ייובא.',
    );
    return '$_temp0';
  }

  @override
  String get snapshots => 'גיבויים אוטומטיים';

  @override
  String get snapshotsSubtitle =>
      'נשמרים מדי יום ולפני ייבוא או התנתקות. אפשר לחזור למצב קודם.';

  @override
  String get snapshotsEmpty => 'עדיין אין גיבויים אוטומטיים.';

  @override
  String get snapshotDaily => 'יומי';

  @override
  String get snapshotImport => 'לפני ייבוא';

  @override
  String get snapshotRestore => 'לפני שחזור';

  @override
  String get snapshotSignOut => 'לפני התנתקות';

  @override
  String get snapshotSwitch => 'לפני החלפת חשבון';

  @override
  String get snapshotSignIn => 'לפני התחברות';

  @override
  String get joinTitle => 'בחשבון כבר יש נתונים';

  @override
  String joinAccountSemesters(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'בחשבון יש $count סמסטרים.',
      two: 'בחשבון יש שני סמסטרים.',
      one: 'בחשבון יש סמסטר אחד.',
    );
    return '$_temp0';
  }

  @override
  String joinLocalSemesters(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'במכשיר הזה יש $count סמסטרים שנוצרו בלי התחברות.',
      two: 'במכשיר הזה יש שני סמסטרים שנוצרו בלי התחברות.',
      one: 'במכשיר הזה יש סמסטר אחד שנוצר בלי התחברות.',
    );
    return '$_temp0';
  }

  @override
  String get joinQuestion =>
      'להשתמש רק בנתוני החשבון? הנתונים במכשיר הזה יישמרו קודם בגיבוי אוטומטי. אפשר גם לשמור את שניהם.';

  @override
  String get joinUseAccount => 'נתוני החשבון';

  @override
  String get joinKeepBoth => 'לשמור את שניהם';

  @override
  String get restoreDeletedTitle => 'להחזיר את הנתונים שנמחקו?';

  @override
  String restoreDeletedBody(String date) {
    return 'נתוני הענן של החשבון הזה נמחקו ב-$date. הם נשמרים 30 יום, כך שעדיין אפשר להחזיר אותם.';
  }

  @override
  String get bringBack => 'להחזיר';

  @override
  String get startFresh => 'להתחיל מחדש';

  @override
  String get restoreFailed =>
      'טעינת הנתונים נכשלה. בדוק את החיבור לאינטרנט ונסה שוב.';

  @override
  String get setUpAnyway => 'להגדיר סמסטר בכל זאת';

  @override
  String get chooseSemesterTitle => 'איזה סמסטר?';

  @override
  String get chooseSemesterSubtitle =>
      'אלה הסמסטרים בחשבון שלך. אפשר לפתוח אחד מהם או להתחיל סמסטר חדש.';

  @override
  String get semesterNow => 'עכשיו';

  @override
  String get startNewSemester => 'להתחיל סמסטר חדש';

  @override
  String get restoreDeletedRow => 'החזרת נתוני ענן שנמחקו';

  @override
  String restoreDeletedRowSubtitle(String deleted, String until) {
    return 'נמחקו ב-$deleted, נשמרים עד $until';
  }

  @override
  String restoredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count פריטים הוחזרו',
      two: 'שני פריטים הוחזרו',
      one: 'פריט אחד הוחזר',
    );
    return '$_temp0';
  }

  @override
  String get restoreSnapshotTitle => 'לשחזר את הגיבוי הזה?';

  @override
  String get restoreSnapshotBody =>
      'הנתונים יחזרו למצב שבו היו בזמן הגיבוי, בכל המכשירים המסונכרנים. לפני כן יישמר גיבוי של המצב הנוכחי, כך שאפשר לבטל.';

  @override
  String get restore => 'שחזור';

  @override
  String get restoreDone => 'שוחזר';

  @override
  String get recentlyDeleted => 'נמחקו לאחרונה';

  @override
  String get recentlyDeletedSubtitle =>
      'סמסטרים וקורסים שנמחקו ב־30 הימים האחרונים';

  @override
  String get recentlyDeletedEmpty => 'לא נמחק דבר לאחרונה.';

  @override
  String deletedSemester(String date) {
    return 'סמסטר · נמחק $date';
  }

  @override
  String deletedCourse(String date) {
    return 'קורס · נמחק $date';
  }

  @override
  String syncFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count שינויים לא סונכרנו',
      two: 'שני שינויים לא סונכרנו',
      one: 'שינוי אחד לא סונכרן',
    );
    return '$_temp0';
  }

  @override
  String get syncFailedSubtitle => 'הם נשמרים במכשיר הזה.';

  @override
  String get retry => 'ניסיון חוזר';

  @override
  String syncPaused(String time) {
    return 'הסנכרון מושהה עד $time';
  }

  @override
  String get syncPausedSubtitle =>
      'שרת הסנכרון עמוס. השינויים שלך שמורים במכשיר הזה ויסונכרנו אז.';

  @override
  String get accountSummary => 'התחברות וסנכרון';

  @override
  String get appearanceSummary => 'ערכת נושא, שפה, שעה ושבוע';

  @override
  String get notificationsSummary => 'תזכורות לפני השיעור ואחריו';

  @override
  String get semesterSummary => 'תאריכים וימים ללא לימודים';

  @override
  String get coursesSummary => 'מספור מפגשים ושעות קבלה';

  @override
  String get dataSummary => 'גיבויים וייבוא';

  @override
  String get deviceSummary => 'המסך לפתיחה ועוד';

  @override
  String get aboutSummary => 'גרסה ועדכונים';

  @override
  String get developerSummary => 'כלים לבדיקות';

  @override
  String get typeReception => 'שעות קבלה';

  @override
  String get receptionHours => 'שעות קבלה';

  @override
  String get receptionHoursSubtitle =>
      'אפשר להוסיף אותן לקורס ולראות אותן בתצוגה השבועית. הן אף פעם לא נספרות בנוכחות.';

  @override
  String get timetableImport => 'ייבוא מערכת שעות בעזרת צ׳אטבוט';

  @override
  String get timetableImportSubtitle =>
      'הפוך צילום מסך או קובץ של המערכת לסמסטר';

  @override
  String get timetableWizPictureTitle => 'צלם את מערכת השעות';

  @override
  String get timetableWizPictureBody =>
      'צילום מסך של מערכת השעות השבועית, או קובץ PDF שלה: מאתר האוניברסיטה או מהאפליקציה שלה, מיומן Google או מכל מקום אחר.';

  @override
  String get timetableWizPictureWeek => 'תמונה אחת של כל השבוע עובדת הכי טוב.';

  @override
  String get timetableWizPictureCodes =>
      'מספרי קורסים בתמונה עוזרים: לפיהם LecCheck מוצא את ההקלטות ב־Panopto.';

  @override
  String get timetableWizChatTitle => 'שלח אותה לצ׳אטבוט';

  @override
  String get timetableWizChatBody =>
      'בחר צ׳אטבוט: LecCheck מעתיק בשבילו את ההוראות ופותח אותו. בצ׳אט הדבק אותן, צרף את התמונה ושלח.';

  @override
  String get timetableMovePaste => 'הדבק';

  @override
  String get timetableMoveAttach => 'צרף את התמונה';

  @override
  String get timetableMoveSend => 'שלח';

  @override
  String get timetableWizChatOther =>
      'צ׳אטבוט אחר? העתק את ההוראות והדבק אותן שם.';

  @override
  String get timetableWizCopy => 'העתק את ההוראות';

  @override
  String get timetableWizCopied => 'ההוראות הועתקו: הדבק אותן בצ׳אט';

  @override
  String get timetableWizChatQuestions =>
      'ייתכן שהוא ישאל קודם שאלה או שתיים, כמו תאריכי הסמסטר או איזו קבוצת תרגול שלך. ענה, והוא יכתוב את מערכת השעות.';

  @override
  String get timetableWizAnswerTitle => 'הבא לכאן את התשובה שלו';

  @override
  String get timetableWizAnswerBody =>
      'כשהוא מסיים, העתק את כל התשובה (בכפתור ההעתקה שמתחתיה) וחזור לכאן.';

  @override
  String get timetableWizPaste => 'הדבק את התשובה';

  @override
  String get timetableWizNothing =>
      'אין עדיין מה להדביק: העתק קודם את התשובה של הצ׳אטבוט.';

  @override
  String get timetableWizCheckTitle => 'בדוק את התוצאה';

  @override
  String get timetableWizCheckBody =>
      'השווה אותה למערכת השעות שלך, כי צ׳אטבוטים טועים. פתח קורס כדי לראות את כל הפרטים שלו. אפשר לשנות הכול גם אחר כך.';

  @override
  String get timetableSavePrompt => 'שמור כ-md.';

  @override
  String get timetablePaste => 'התשובה של הצ׳אטבוט';

  @override
  String get timetableChooseFile => 'בחר קובץ';

  @override
  String timetableMeetings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count מפגשים',
      two: 'שני מפגשים',
      one: 'מפגש אחד',
    );
    return '$_temp0';
  }

  @override
  String get timetableAddsSemester =>
      'פעולה זו מוסיפה סמסטר חדש. הנתונים הקיימים לא משתנים.';

  @override
  String get timetableMissingTitle => 'חסרים כמה פרטים';

  @override
  String get timetableMissingBody =>
      'הצ׳אטבוט לא כתב אותם. השלם אותם כדי להוסיף את הסמסטר.';

  @override
  String get timetableChoose => 'בחר';

  @override
  String get timetableEndsBeforeStart => 'מסתיים לפני שמתחיל';

  @override
  String get timetableOutsideSemester => 'לא בתוך תאריכי הסמסטר';

  @override
  String get timetableCodesTitle => 'מספרי קורסים (לא חובה)';

  @override
  String get timetableCodesBody =>
      'LecCheck מוצא את ההקלטות של כל קורס ב־Panopto לפי המספר שלו. אפשר להוסיף אותם גם אחר כך.';

  @override
  String get timetableFillIn => 'השלם את מה שחסר כדי להוסיף את הסמסטר.';

  @override
  String get timetablePastedInstructions =>
      'אלה ההוראות של LecCheck, לא התשובה של הצ׳אטבוט. הדבק אותן בצ׳אטבוט, ואז הדבק כאן את התשובה שלו.';

  @override
  String get timetableUnreadable =>
      'LecCheck לא מצליח לקרוא את התשובה הזו. העתק הודעה שמסבירה לצ׳אטבוט מה לתקן, והדבק אותה בצ׳אט.';

  @override
  String get timetableNoFile =>
      'אין קובץ בתשובה הזו. אם הצ׳אטבוט שאל אותך משהו, ענה לו בצ׳אט, ואז הבא לכאן את התשובה הבאה שלו.';

  @override
  String get timetableFix => 'העתק הודעה לצ׳אטבוט';

  @override
  String get timetableFixCopied => 'ההודעה הועתקה: הדבק אותה בצ׳אט';

  @override
  String timetableFixMessage(String reason) {
    return 'LecCheck לא הצליח לקרוא את הקובץ שלך. הבעיה: $reason\nכתוב שוב את כל הקובץ, כבלוק קוד JSON אחד בפורמט שבהוראות שלי.';
  }

  @override
  String get timetableAskFile =>
      'כתוב עכשיו את הקובץ, כבלוק קוד JSON אחד בפורמט שבהוראות שלי. אל תכתוב בו מה שלא ידוע לך.';

  @override
  String get timetableSeeBelow => 'חסר כאן משהו: השלם אותו למטה';

  @override
  String get timetableFirstClass => 'השיעור הראשון';

  @override
  String get timetableLastClass => 'השיעור האחרון';

  @override
  String get timetableWeeksTitle => 'שיעורים שמתקיימים פעם בשבועיים';

  @override
  String get timetableWeeksBody =>
      'הצ׳אטבוט לא כתב מתי הם מתחילים. שבוע 1 הוא השבוע שבו הסמסטר מתחיל.';

  @override
  String get timetableDaysOffTitle => 'ימים בלי שיעורים';

  @override
  String get timetableDaysOffBody =>
      'הם מופיעים במערכת השעות שלך. בטל את הסימון של ימים שיש בהם שיעורים.';

  @override
  String get timetableAdd => 'הוסף את הסמסטר';

  @override
  String timetableAddsToSemester(String name) {
    return 'הקורסים יתווספו לסמסטר $name. שום דבר אחר לא משתנה.';
  }

  @override
  String get timetableAddCourses => 'הוסף את הקורסים';

  @override
  String timetableAdded(String name) {
    return '$name נוסף';
  }

  @override
  String get timetableSaveFailed => 'לא ניתן היה להוסיף. הנתונים שלך לא השתנו.';

  @override
  String get panopto => 'הקלטות Panopto';

  @override
  String get panoptoSummary => 'קישורים להקלטות שנמצאים לבד';

  @override
  String get panoptoExperimental => 'ניסיוני';

  @override
  String get panoptoIntro =>
      'LecCheck יכול למצוא את ההקלטה של כל שיעור ב־Panopto של האוניברסיטה ולמלא את הקישור אליה, כך ששיעורים שפספסתם יופיעו בהשלמת הקלטות מעצמם.';

  @override
  String get panoptoWarning =>
      'בדוק את הקישורים שנמצאו. LecCheck רק קורא מ־Panopto, לא נוגע בקישורים שהדבקתם או מחקתם, ואפשר להסיר בלחיצה אחת את כל הקישורים שהוא מצא.';

  @override
  String get panoptoSetUp => 'הגדרה';

  @override
  String get panoptoSetUpSubtitle => 'כ־3 דקות, פעם אחת, במכשיר אחד';

  @override
  String get panoptoNoServer =>
      'בגרסה הזו אין שרת סנכרון, וההתחברות ל־Panopto צריכה אותו.';

  @override
  String get panoptoSetupTitle => 'קישור ל-Panopto';

  @override
  String get panoptoStepOpen => 'התחבר ל־Panopto';

  @override
  String get panoptoStepOpenBody =>
      'פתחו את Panopto של האוניברסיטה בדפדפן והתחברו כרגיל. הכי נוח לעשות את זה במחשב.';

  @override
  String get panoptoSite => 'הכתובת של Panopto';

  @override
  String get panoptoOpen => 'פתיחת Panopto';

  @override
  String get panoptoStepCreate => 'צור API client';

  @override
  String get panoptoStepCreateBody =>
      'ב־Panopto, לחצו על השם או התמונה שלכם בפינה העליונה ובחרו User Settings. עברו ל־API Clients ולחצו על Create a new API Client.';

  @override
  String get panoptoStepFill => 'ממלאים את הטופס';

  @override
  String get panoptoStepFillBody =>
      'בשדה Client Name כתבו LecCheck.\nב־Client Type בחרו Mobile or Desktop Application.\nב־Redirect URL הדביקו את הכתובת שמופיעה למטה, בדיוק כמו שהיא. את שאר השדות השאירו ריקים, ולחצו על Create API Client.';

  @override
  String get panoptoRedirect => 'Redirect URL';

  @override
  String get panoptoCopy => 'העתקה';

  @override
  String get panoptoCopied => 'הועתק';

  @override
  String get panoptoStepPaste =>
      'לפני שסוגרים את החלון של Panopto, מעתיקים לכאן את ה־Client ID וה־secret';

  @override
  String get panoptoStepPasteBody =>
      'Panopto מציגה אותם מיד לאחר יצירת ה-API client. המערכת של LecCheck שומרת אותם במצב מוצפן, והמכשירים האחרים שלך יוכלו להשתמש בהם לאחר אישור קוד.';

  @override
  String get panoptoKeepOpen =>
      'Panopto מציגה את ה־secret פעם אחת בלבד, מיד אחרי Create API Client. השאירו את החלון פתוח עד שהעתקתם לכאן את שניהם.';

  @override
  String get panoptoClosedAlready =>
      'כבר נסגר? ב־API Clients של Panopto פתחו את LecCheck ולחצו על Generate: הוא יוצר secret חדש.';

  @override
  String get panoptoPaste => 'הדבקה';

  @override
  String get panoptoClientId => 'Client ID';

  @override
  String get panoptoClientSecret => 'Client secret';

  @override
  String get panoptoStepConnect => 'התחברו';

  @override
  String get panoptoStepConnectBody =>
      'Panopto תבקש מכם להתחבר עוד פעם בדפדפן. אחר כך LecCheck יתחיל לחפש את ההקלטות שלכם.';

  @override
  String get panoptoConnect => 'התחברות';

  @override
  String get panoptoOneDevice =>
      'הגדר זאת במכשיר אחד. מכשירים אחרים שלך המחוברים ל-LecCheck יוכלו להשתמש בכך לאחר שתאשר קוד, והקישורים יגיעו לכל מכשיר באמצעות סנכרון.';

  @override
  String get panoptoWarnTitle => 'לנסות תכונה ניסיונית?';

  @override
  String get panoptoWarnBody =>
      'LecCheck יקרא את התיקיות של הקורסים שלכם ב־Panopto בעזרת ה־API client שיצרתם, וימלא קישורים להקלטות בשיעורים שאין להם קישור.\n\n• קישורים שהוא מוצא מסומנים „נמצא ב־Panopto”. הוא לא משנה קישורים שהדבקתם או מחקתם.\n• בדקו אותם: קישור שגוי אפשר למחוק או להחליף כמו כל קישור.\n• כשאתם מחוברים ל־LecCheck, הגדרת Panopto וההתחברות מוצפנות במכשירים שלכם: השרת של LecCheck שומר אותן בשביל המכשירים האחרים אבל לא יכול לקרוא אותן. ניתוק מוחק אותן, ויכול גם להסיר את כל הקישורים שנמצאו.';

  @override
  String get panoptoWarnContinue => 'המשך';

  @override
  String get panoptoErrorClient =>
      'Panopto דחתה את ה־Client ID או ה־secret. העתיקו אותם שוב מ־Panopto.';

  @override
  String get panoptoErrorDenied => 'ההתחברות ל־Panopto לא הושלמה.';

  @override
  String get panoptoErrorReconnect => 'ההתחברות ל־Panopto פגה. התחברו שוב.';

  @override
  String get panoptoErrorNetwork => 'אין חיבור ל־Panopto.';

  @override
  String panoptoErrorOther(String code) {
    return 'Panopto החזירה שגיאה ($code).';
  }

  @override
  String panoptoConnectedTo(String site) {
    return 'מחובר ל־$site';
  }

  @override
  String panoptoFoundCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'נמצאו $count קישורים',
      one: 'נמצא קישור אחד',
      zero: 'עדיין לא נמצאו קישורים',
    );
    return '$_temp0';
  }

  @override
  String get panoptoLooking => 'מחפשת הקלטות…';

  @override
  String get panoptoLookNow => 'חיפוש הקלטות עכשיו';

  @override
  String panoptoProgressCourses(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'קורס $done מתוך $total',
      one: 'קורס $done מתוך 1',
    );
    return '$_temp0';
  }

  @override
  String panoptoProgressFolders(String course) {
    return '$course · מחפשת את התיקיות';
  }

  @override
  String panoptoProgressReading(String course, String folder) {
    return '$course · קוראת את \"$folder\"';
  }

  @override
  String panoptoProgressMatching(String course) {
    return '$course · מתאם הקלטות לשיעורים';
  }

  @override
  String panoptoFoundNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'נמצאו $count קישורים חדשים',
      one: 'נמצא קישור חדש אחד',
    );
    return '$_temp0';
  }

  @override
  String get panoptoNothingNew => 'אין חדש';

  @override
  String get panoptoFoundRecently => 'נמצאו לאחרונה';

  @override
  String get panoptoFoundRecentlyIntro =>
      'קישורים שנמצאו ב־Panopto ב־7 הימים האחרונים. אפשר להקיש על אחד כדי לפתוח את השיעור.';

  @override
  String get panoptoFoundRecentlyEmpty =>
      'לא נמצאו קישורים ב־7 הימים האחרונים.';

  @override
  String get panoptoAfterClass => 'בצע חיפוש לאחר כל שיעור';

  @override
  String get panoptoAfterClassSubtitle =>
      '15 דקות אחרי שהשיעור נגמר, ושוב אם ההקלטה עוד לא נמצאה';

  @override
  String panoptoAlsoReads(String folders) {
    return 'קורא גם את: $folders';
  }

  @override
  String get panoptoReconnect => 'התחברות מחדש';

  @override
  String get panoptoDisconnect => 'ניתוק';

  @override
  String get panoptoDisconnectTitle => 'לנתק את Panopto?';

  @override
  String get panoptoDisconnectBody =>
      'המכשיר יפסיק לחפש הקלטות, ו־Panopto תתבקש לבטל את ההתחברות שלו.';

  @override
  String panoptoRemoveFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'להסיר גם את $count הקישורים שנמצאו',
      one: 'להסיר גם את הקישור שנמצא',
    );
    return '$_temp0';
  }

  @override
  String get panoptoShared => 'משותף עם המכשירים שלך המחוברים ל-LecCheck';

  @override
  String panoptoSetUpElsewhere(String device) {
    return 'מוגדר ב־$device';
  }

  @override
  String get panoptoUseHere => 'להשתמש כאן';

  @override
  String panoptoUseHereSubtitle(String device) {
    return 'מאשרים עם קוד ב־$device. אין מה להגדיר במכשיר הזה.';
  }

  @override
  String panoptoSharedElsewhere(String device) {
    return 'בחשבון שלכם יש גם את Panopto מוגדר מ־$device. השתמשו בו כאן כדי לשתף התחברות אחת עם המכשירים האחרים.';
  }

  @override
  String get panoptoDisconnectHere => 'רק המכשיר הזה';

  @override
  String get panoptoDisconnectHereBody =>
      'המכשיר הזה יפסיק לחפש. המכשירים האחרים ימשיכו להשתמש ב־Panopto.';

  @override
  String get panoptoDisconnectEverywhere => 'כל המכשירים שלי';

  @override
  String get panoptoDisconnectEverywhereBody =>
      'Panopto תתבקש לבטל את ההתחברות, וכל המכשירים יפסיקו לחפש.';

  @override
  String get panoptoPairTitle => 'השתמש ב-Panopto כאן';

  @override
  String panoptoPairWaiting(String device) {
    return 'פתחו את LecCheck ב־$device. יופיע שם קוד לאישור המכשיר הזה.';
  }

  @override
  String panoptoPairCheck(String device) {
    return 'בדקו ש־$device מציג את הקוד הזה, ואז הקישו שם על \"אפשר\".';
  }

  @override
  String panoptoPairDenied(String device) {
    return '$device לא אישר.';
  }

  @override
  String get panoptoPairExpired => 'הבקשה הסתיימה. נסו שוב.';

  @override
  String get panoptoPairDone => 'Panopto מוכן במכשיר הזה.';

  @override
  String panoptoAllowTitle(String device) {
    return 'להשתמש ב־Panopto ב־$device?';
  }

  @override
  String panoptoAllowBody(String device) {
    return 'אשרו רק אם $device מציג את הקוד הזה. הוא יקבל את הגדרת Panopto וההתחברות שלכם.';
  }

  @override
  String get panoptoAllow => 'אפשר';

  @override
  String get panoptoDeny => 'דחייה';

  @override
  String panoptoAllowed(String device) {
    return 'Panopto מוכן ב־$device.';
  }

  @override
  String panoptoRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'הוסרו $count קישורים',
      one: 'הוסר קישור אחד',
    );
    return '$_temp0';
  }

  @override
  String get panoptoAskGroup => 'ההקלטות של איזו קבוצה הן שלכם?';

  @override
  String get panoptoAskFolder => 'בחרו את התיקייה שלו ב־Panopto';

  @override
  String get panoptoFolder => 'תיקייה ב־Panopto';

  @override
  String get panoptoFolderAuto => 'תימצא לפי מספר הקורס בחיפוש הבא';

  @override
  String get panoptoFolderNone => 'אין: לא מחפשים הקלטות לקורס הזה';

  @override
  String get panoptoFolderChange => 'שינוי';

  @override
  String get panoptoFolderSearch => 'מספר הקורס או שמו';

  @override
  String get panoptoFolderLink => 'או הדביקו את הקישור לתיקייה מ־Panopto';

  @override
  String get panoptoFolderLinkInvalid => 'זה לא קישור לתיקייה ב־Panopto.';

  @override
  String get panoptoFolderNotFound => 'לא נמצאה תיקייה.';

  @override
  String get panoptoFolderAutoOption => 'חיפוש לפי מספר הקורס';

  @override
  String get panoptoFolderNoneOption => 'בלי תיקייה';

  @override
  String panoptoGroupQuestion(String meeting) {
    return '$meeting: כמה קבוצות מוקלטות בזמן הזה. ההקלטות של איזו קבוצה הן שלכם?';
  }

  @override
  String panoptoGroupOption(String group) {
    return 'קבוצה $group';
  }

  @override
  String get panoptoHintLinks => 'הצעה לפי הקישורים שהדבקתם';

  @override
  String get panoptoHintRoom => 'הצעה לפי החדר';

  @override
  String panoptoGroupChosen(String meeting, String group) {
    return '$meeting: קבוצה $group';
  }

  @override
  String get panoptoLookCourse => 'חיפוש עכשיו';

  @override
  String get panoptoFoundMark => 'נמצא ב־Panopto';

  @override
  String get panoptoAskFindTitle => 'לתת ל־Panopto למצוא אותה?';

  @override
  String get panoptoAskFindBody =>
      'מחקתם את הקישור. LecCheck יכול למלא את ההקלטה של השיעור הזה מ־Panopto, או להשאיר אותו ריק.';

  @override
  String get panoptoFindHere => 'חפש ב־Panopto';

  @override
  String get panoptoNotSetUpTitle => 'Panopto עוד לא מוגדר';

  @override
  String get panoptoNotSetUpBody =>
      'LecCheck יכול למצוא את ההקלטה של כל שיעור ב־Panopto של האוניברסיטה ולמלא את הקישור אליה. להגדיר את זה לוקח כ־3 דקות, פעם אחת, במכשיר אחד.';

  @override
  String panoptoNotHereTitle(String device) {
    return 'Panopto מוגדר ב־$device';
  }

  @override
  String get panoptoExpiredTitle => 'תוקף ההתחברות ל-Panopto פג';

  @override
  String get panoptoFoundHere => 'ההקלטה של השיעור נמצאה ב־Panopto';

  @override
  String get panoptoLinkMatches => 'הקישור שלך הוא ההקלטה של השיעור ב־Panopto';

  @override
  String get panoptoReplaceTitle => 'להחליף את הקישור שלך?';

  @override
  String panoptoReplaceBody(String name) {
    return 'ב־Panopto יש הקלטה אחרת לשיעור הזה: $name.';
  }

  @override
  String get panoptoKeepMine => 'להשאיר את שלי';

  @override
  String get panoptoReplace => 'להחליף';

  @override
  String get panoptoWhichGroupTitle => 'באיזו קבוצה אתם נמצאים?';

  @override
  String get panoptoNothingTitle => 'אין הקלטה לשיעור הזה';

  @override
  String get panoptoWhyNotOver => 'השיעור עוד לא הסתיים.';

  @override
  String get panoptoWhyProcessing =>
      'ההקלטה שלו עדיין מוקלטת או בעיבוד. נסו שוב מאוחר יותר.';

  @override
  String get panoptoWhyNoRecording => 'שום דבר מהקורס הזה לא הוקלט בזמן הזה.';

  @override
  String get panoptoWhyOtherGroup =>
      'בזמן הזה יש רק הקלטה של קבוצה אחרת. אפשר לשנות את הקבוצה בעמוד הקורס.';

  @override
  String get panoptoWhyOtherType =>
      'בזמן הזה יש רק הקלטה מסוג אחר (למשל תרגול במקום הרצאה).';

  @override
  String get panoptoWhyUsedElsewhere =>
      'ההקלטה מהזמן הזה מתאימה יותר לשיעור אחר.';

  @override
  String get panoptoWhyCanceled => 'השיעור בוטל.';

  @override
  String get panoptoWhyNotRecorded =>
      'המפגש הזה מוגדר כמפגש שלא מוקלט. אפשר לשנות את זה בעריכת הקורס.';

  @override
  String get panoptoWhyNoFolder =>
      'לקורס אין תיקייה ב־Panopto. בחרו אחת בעמוד הקורס.';

  @override
  String get panoptoPickRecording => 'בחירת הקלטה';

  @override
  String panoptoPickTitle(String date) {
    return 'הקלטות ב־$date';
  }

  @override
  String get panoptoGroupChange => 'שינוי';

  @override
  String get panoptoGroupChoose => 'בחירת קבוצה';

  @override
  String panoptoGroupTitle(String meeting) {
    return '$meeting: ההקלטות של איזו קבוצה הן שלכם?';
  }

  @override
  String get panoptoGroupOnlyOne => 'בזמנים שלו מוקלטת רק קבוצה אחת.';

  @override
  String get panoptoGroupNoneFound => 'אין שמות קבוצות בהקלטות שלו.';

  @override
  String get panoptoGroupNone => 'ללא קבוצה';

  @override
  String get panoptoLeaveEmpty => 'להשאיר ריק';

  @override
  String get panoptoFindIt => 'למצוא ב־Panopto';

  @override
  String get panoptoAskFoundTitle => 'זו הייתה ההקלטה הלא נכונה?';

  @override
  String get panoptoAskFoundBody =>
      'מחקתם קישור ש־Panopto מצאה. אם הוא היה שגוי, LecCheck לא ימלא את השיעור הזה שוב; עדיין אפשר להדביק קישור.';

  @override
  String get panoptoRemoveIt => 'כן, למחוק';

  @override
  String get panoptoPutBack => 'להחזיר אותו';

  @override
  String get panoptoIntroTitle => 'הקלטות מ־Panopto';

  @override
  String get panoptoIntroSetUp => 'להגדרה';

  @override
  String get panoptoIntroLater => 'אחר כך';

  @override
  String get newerDataTitle => 'יש לעדכן את LecCheck כדי לפתוח את הנתונים';

  @override
  String newerDataBody(String version) {
    return 'הנתונים נפתחו לאחרונה בגרסה חדשה יותר של LecCheck מזו ($version). הם בטוחים ולא שונה בהם דבר: אחרי עדכון של LecCheck הם ייפתחו כפי שהיו.';
  }

  @override
  String get newerDataAltStore =>
      'אפשר לעדכן את LecCheck ב-AltStore או ב-SideStore.';

  @override
  String get newerDataNotFound =>
      'לא נמצאה גרסה חדשה יותר של LecCheck. אפשר להתקין את החדשה ביותר מדף ההורדות.';

  @override
  String get newerDataDownloadPage => 'דף ההורדות';

  @override
  String get recoveryTitle => 'LecCheck לא מצליח לפתוח את הנתונים שלך';

  @override
  String get recoveryDamaged =>
      'קובץ הנתונים במכשיר הזה פגום. בכל אפשרות שתבחר כאן, הקובץ הפגום יישמר.';

  @override
  String get recoveryFailed =>
      'משהו מנע מ-LecCheck לפתוח את הנתונים שלך. אם המכשיר כמעט מלא, פנה מקום ונסה שוב. הנתונים עדיין כאן.';

  @override
  String get recoveryCanRepair =>
      'עדיין אפשר לקרוא את כל מה שבקובץ, ולכן LecCheck יכול לתקן אותו בלי לאבד כלום.';

  @override
  String recoveryHasBackup(String when) {
    return 'אפשר לחזור לגיבוי האוטומטי מ-$when. ייתכן ששינויים שנעשו אחריו יחסרו.';
  }

  @override
  String get recoveryAccount => 'גם הנתונים שסונכרנו לחשבון שלך יחזרו.';

  @override
  String get recoveryBeforeUpdate =>
      'אפשר לחזור לנתונים שלך כפי שהיו לפני העדכון.';

  @override
  String get recoveryRestoreBeforeUpdate => 'שחזר את הנתונים מלפני העדכון';

  @override
  String get recoveryRepair => 'תקן';

  @override
  String get recoveryRestore => 'שחזר גיבוי';

  @override
  String get recoveryTryAgain => 'נסה שוב';

  @override
  String get recoveryOtherBackups => 'בחר גיבוי';

  @override
  String get recoveryStartEmpty => 'התחל בלי גיבוי';

  @override
  String get recoveryStartEmptyTitle => 'להתחיל בלי גיבוי?';

  @override
  String get recoveryStartEmptyBody =>
      'LecCheck ייפתח ריק במכשיר הזה. הקובץ הישן והגיבויים האוטומטיים יישמרו.';

  @override
  String get recoverySaveCopy => 'שמור עותק של הקובץ';

  @override
  String get recoveryDidNotWork =>
      'זה לא עבד. סגור את LecCheck, פתח אותו ונסה שוב.';

  @override
  String get welcomeBackups => 'נמצאו גיבויים אוטומטיים במכשיר הזה';

  @override
  String get welcomeRestoreBackup => 'שחזר גיבוי';
}
