// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'LecCheck';

  @override
  String get ok => 'OK';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get undo => 'Undo';

  @override
  String get edit => 'Edit';

  @override
  String get add => 'Add';

  @override
  String get done => 'Done';

  @override
  String get close => 'Close';

  @override
  String get next => 'Next';

  @override
  String stepOf(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get back => 'Back';

  @override
  String get skip => 'Skip';

  @override
  String get remove => 'Remove';

  @override
  String get search => 'Search';

  @override
  String get optional => 'Optional';

  @override
  String get today => 'Today';

  @override
  String get tomorrow => 'Tomorrow';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get settings => 'Settings';

  @override
  String get navToday => 'Home';

  @override
  String get navWeek => 'Week';

  @override
  String get navCourses => 'Courses';

  @override
  String get navStats => 'Stats';

  @override
  String get typeLecture => 'Lecture';

  @override
  String get typePractice => 'Practice';

  @override
  String get typeLab => 'Lab';

  @override
  String get typeOther => 'Other';

  @override
  String get statusPending => 'Pending';

  @override
  String get statusAttended => 'Attended';

  @override
  String get statusWatched => 'Watched recording';

  @override
  String get statusSummary => 'Read the summary';

  @override
  String get statusMissed => 'Missed';

  @override
  String get statusSkipped => 'Skipped';

  @override
  String get statusCanceled => 'Canceled';

  @override
  String get statusCanceledHoliday => 'No class';

  @override
  String get markAttended => 'Attended';

  @override
  String get markMissed => 'Missed';

  @override
  String get markWatched => 'Watched';

  @override
  String get markSummary => 'Read summary';

  @override
  String get markSkipped => 'Skipped';

  @override
  String get markCanceled => 'Canceled';

  @override
  String get clearStatus => 'Clear status';

  @override
  String get clearText => 'Clear';

  @override
  String markedAs(String status) {
    return 'Marked as $status';
  }

  @override
  String markedManyAs(int count, String status) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions marked $status',
      one: '1 session marked $status',
    );
    return '$_temp0';
  }

  @override
  String get welcomeTitle => 'Welcome to LecCheck';

  @override
  String get welcomeSubtitle =>
      'Mark every lecture, practice and lab you attend, and see your semester at a glance.';

  @override
  String get continueAsGuest => 'Continue without an account';

  @override
  String get guestNote =>
      'Everything stays on this device. You can sign in later to sync.';

  @override
  String get signInWithGoogle => 'Sign in with Google';

  @override
  String get signInSoon => 'Sync arrives in an upcoming update.';

  @override
  String get semesterSetupTitle => 'Set up your semester';

  @override
  String get semesterSetupSubtitle =>
      'You can change all of this later in Settings.';

  @override
  String get setupChoiceTitle => 'How do you want to add your courses?';

  @override
  String get setupChoiceSubtitle =>
      'You can add more and change anything later.';

  @override
  String get setupChoiceImport => 'Import from a screenshot';

  @override
  String get setupChoiceImportBody =>
      'A chatbot you already use reads your timetable, and you check the result here. About 3 minutes.';

  @override
  String get setupChoiceRecommended => 'Recommended';

  @override
  String get setupChoiceManual => 'Add them myself';

  @override
  String get setupChoiceManualBody =>
      'Set up the semester, then add each course and when it meets.';

  @override
  String get builderTitle => 'Add your courses';

  @override
  String builderStep(int course, int step, int total) {
    return 'Course $course · step $step of $total';
  }

  @override
  String get builderNameTitle => 'What\'s the course called?';

  @override
  String get builderNameHint => 'For example, Calculus 1';

  @override
  String builderCodeTitle(String name) {
    return 'What\'s the course number of $name?';
  }

  @override
  String get builderCodeBody =>
      'LecCheck finds the course\'s Panopto recordings by it. Don\'t know it? Skip: you can add it later.';

  @override
  String get builderLecturesTitle => 'When are its lectures?';

  @override
  String get builderPracticesTitle => 'Does it have practices?';

  @override
  String get builderLabsTitle => 'And labs?';

  @override
  String get builderMeetingsBody =>
      'Choose the days and the hours. Several days at the same hours? Choose them all. None? Skip.';

  @override
  String get builderDaysMissing => 'Choose at least one day';

  @override
  String get builderTimeMissing => 'Choose a time';

  @override
  String get builderAddTime => 'Add a time';

  @override
  String get builderAnotherTime => 'Another time';

  @override
  String get builderYourWeek => 'Your week so far';

  @override
  String builderDoneTitle(String name) {
    return '$name is in your timetable';
  }

  @override
  String get builderDoneBody =>
      'Add your next course, or finish here: you can always add more from Courses.';

  @override
  String get builderAnother => 'Add another course';

  @override
  String get builderFinish => 'That\'s all';

  @override
  String get builderEditDetails => 'Edit details';

  @override
  String get semesterName => 'Semester name';

  @override
  String get semesterNameRequired => 'Enter a semester name';

  @override
  String get semesterDefaultName => 'Semester A';

  @override
  String get startDate => 'Start date';

  @override
  String get endDate => 'End date';

  @override
  String get weekStartsOn => 'Week starts on';

  @override
  String get semesterDatesTitle => 'Change the semester\'s dates?';

  @override
  String semesterDatesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count marked sessions are outside the new dates and will be hidden.',
      one: '1 marked session is outside the new dates and will be hidden.',
    );
    return '$_temp0 Changing the dates back shows them again.';
  }

  @override
  String get visibleDays => 'Days shown in the week view';

  @override
  String semesterLength(int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: '$weeks weeks',
      one: '1 week',
    );
    return '$_temp0';
  }

  @override
  String get dateRangeError => 'The end date must be after the start date.';

  @override
  String get createSemester => 'Create semester';

  @override
  String get addFirstCoursesTitle => 'Add your courses';

  @override
  String get addFirstCoursesSubtitle =>
      'Add each course with its weekly lectures, practices and labs.';

  @override
  String get finishSetup => 'Finish';

  @override
  String weekOfTotal(int week, int total) {
    return 'Week $week of $total';
  }

  @override
  String weekNumber(int week) {
    return 'Week $week';
  }

  @override
  String beforeSemester(String date) {
    return 'Semester starts $date';
  }

  @override
  String get afterSemester => 'Semester ended';

  @override
  String get nowLabel => 'Now';

  @override
  String get nextLabel => 'Next';

  @override
  String startsIn(String duration) {
    return 'Starts in $duration';
  }

  @override
  String endsIn(String duration) {
    return 'Ends in $duration';
  }

  @override
  String durationDays(int days) {
    return '${days}d';
  }

  @override
  String durationDaysHours(int days, int hours) {
    return '${days}d ${hours}h';
  }

  @override
  String durationHours(int hours) {
    return '${hours}h';
  }

  @override
  String durationMinutes(int minutes) {
    return '${minutes}m';
  }

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '${hours}h ${minutes}m';
  }

  @override
  String get noClassesToday => 'No classes today';

  @override
  String get widgetStale => 'Open LecCheck to see today\'s classes';

  @override
  String get noUpcoming => 'Nothing scheduled ahead';

  @override
  String get needsMarking => 'Needs marking';

  @override
  String needsMarkingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions',
      one: '1 session',
    );
    return '$_temp0';
  }

  @override
  String get allCaughtUp => 'You\'re all caught up';

  @override
  String get allCaughtUpSubtitle => 'Every past session has a status.';

  @override
  String get markAllAttended => 'Mark all attended';

  @override
  String get allCourses => 'All courses';

  @override
  String markAllConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mark $count classes as attended?',
      one: 'Mark 1 class as attended?',
    );
    return '$_temp0';
  }

  @override
  String get markAllConfirmBody =>
      'Every class waiting under Needs marking, in all your courses, will be marked Attended. You can undo right after.';

  @override
  String get earlyAttendedTitle => 'This class hasn\'t started yet';

  @override
  String earlyAttendedBody(String when, String date, String time) {
    String _temp0 = intl.Intl.selectLogic(when, {
      'today': 'It starts today at $time.',
      'tomorrow': 'It starts tomorrow at $time.',
      'other': 'It starts on $date at $time.',
    });
    return '$_temp0 Mark it as attended anyway?';
  }

  @override
  String get earlyAttendedConfirm => 'Mark attended';

  @override
  String markAllConfirmCourseBody(String course) {
    return 'Every $course class waiting under Needs marking will be marked Attended. You can undo right after.';
  }

  @override
  String pastClassesTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count classes already happened',
      one: '1 class already happened',
    );
    return '$_temp0';
  }

  @override
  String get pastClassesBody =>
      'They happened before you added your courses to LecCheck. What should happen with them?';

  @override
  String pastClassesBodyCourse(String course) {
    return 'They happened before you added $course to LecCheck. What should happen with them?';
  }

  @override
  String get pastClassesGoThrough => 'Go through them';

  @override
  String get pastClassesLater => 'Leave them for now';

  @override
  String get pastReviewTitle => 'Classes that happened';

  @override
  String pastReviewProgress(int n, int total) {
    return '$n of $total';
  }

  @override
  String get pastReviewDone => 'That\'s all of them';

  @override
  String get pastReviewDoneBody =>
      'Any you skipped are still under Needs marking on Home.';

  @override
  String get getStartedTitle => 'Get started';

  @override
  String getStartedProgress(int done, int total) {
    return '$done of $total done';
  }

  @override
  String get getStartedCourses => 'Add your courses';

  @override
  String get getStartedPanopto => 'Find class recordings';

  @override
  String get getStartedPanoptoSub =>
      'Each class\'s Panopto link, added by itself';

  @override
  String get getStartedReminders => 'Turn on reminders';

  @override
  String get getStartedRemindersSub => 'Before class, and to mark it after';

  @override
  String get getStartedSync => 'Sync your devices';

  @override
  String get getStartedSyncSub =>
      'Sign in with Google to back up and use LecCheck on all your devices';

  @override
  String get panoptoIntroBody =>
      'Does your university record classes in Panopto? LecCheck can add each class\'s recording link by itself, soon after the class.';

  @override
  String get panoptoIntroHow =>
      'To set it up, you make a key in Panopto that lets LecCheck see your courses\' recordings. It takes about 3 minutes, once, and is easiest on a computer.';

  @override
  String get panoptoIntroExperimental =>
      'It\'s experimental: check the links it finds.';

  @override
  String get panoptoIntroNo => 'My university doesn\'t use it';

  @override
  String get tipGotIt => 'Got it';

  @override
  String get tipToday =>
      'How was class? Swipe it right if you went, left if you missed it, or use its buttons.';

  @override
  String get tipTodayDesktop =>
      'How was class? Click its check button if you went, or right-click it for the other answers.';

  @override
  String get tipWeek =>
      'Tap an empty spot to add a class there. Swipe for other weeks, pinch to zoom.';

  @override
  String get tipWeekDesktop =>
      'Click an empty spot, or drag out a time, to add a class there. Drag a class to move it.';

  @override
  String get tipCourses =>
      'Tap a course for its classes and how you\'re doing. Edit it to add an attendance requirement, the lecturer or links.';

  @override
  String get tipStats =>
      'How you\'re doing in each course. Give a course an attendance requirement (edit it, then Attendance requirement) to see how close you are.';

  @override
  String get showTips => 'Show the tips again';

  @override
  String get showTipsSubtitle =>
      'A short tip on each screen, the next time you open it';

  @override
  String get todaySchedule => 'Today\'s schedule';

  @override
  String get comingUp => 'Coming up';

  @override
  String get allSessions => 'All sessions';

  @override
  String get allClasses => 'All classes';

  @override
  String get nextClass => 'Next class';

  @override
  String get noClassesFound => 'No classes found';

  @override
  String get courseNothingMarked => 'No classes marked yet';

  @override
  String showAllCount(int count) {
    return 'Show all $count';
  }

  @override
  String get swipeHint => 'Swipe right for attended, left for missed';

  @override
  String get openLink => 'Open link';

  @override
  String get noSemesterTitle => 'No semester yet';

  @override
  String get noSemesterBody => 'Create a semester to start tracking.';

  @override
  String get addCourseFirst => 'Add your courses to see your schedule here.';

  @override
  String get goToToday => 'Go to today';

  @override
  String get jumpToDate => 'Jump to date';

  @override
  String get dayOptions => 'Day options';

  @override
  String get markNoClassDay => 'No class this day';

  @override
  String get markNoClassDaySubtitle =>
      'Cancels every session on this day. You can undo it any time.';

  @override
  String get restoreDay => 'Restore classes';

  @override
  String get cancelAllClasses => 'Cancel all classes';

  @override
  String get cancelAllClassesSubtitle =>
      'Or mark only this day\'s classes canceled, without making it a day off. Classes added to it later aren\'t canceled.';

  @override
  String get allClassesCanceled => 'All classes canceled';

  @override
  String get noClassReason => 'Reason (optional)';

  @override
  String get noClassReasonHint => 'Holiday, strike, exam day…';

  @override
  String get coursesTitle => 'Courses';

  @override
  String get addCourse => 'Add course';

  @override
  String get addOneTimeSession => 'Add one-time session';

  @override
  String get noCoursesYet => 'No courses yet';

  @override
  String get noCoursesSubtitle =>
      'Add your first course with its weekly meetings.';

  @override
  String nextSession(String when) {
    return 'Next: $when';
  }

  @override
  String get noUpcomingSessions => 'No upcoming sessions';

  @override
  String attendancePercent(int percent) {
    return '$percent% attended';
  }

  @override
  String canMissMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Can miss $count more',
      one: 'Can miss 1 more',
      zero: 'Can\'t miss any more',
    );
    return '$_temp0';
  }

  @override
  String get requirementAtRisk => 'Must attend all remaining';

  @override
  String get requirementFailed => 'Requirement can\'t be met';

  @override
  String get requirementMet => 'Requirement met';

  @override
  String get sessionsHistory => 'Sessions';

  @override
  String get courseNotes => 'Notes';

  @override
  String get courseLinks => 'Links';

  @override
  String get courseWebsite => 'Course website';

  @override
  String get lecturer => 'Lecturer';

  @override
  String get contactsSection => 'Contacts';

  @override
  String get contactsHint =>
      'Lecturers and teaching assistants, with their email.';

  @override
  String get contactName => 'Name';

  @override
  String get contactEmail => 'Email';

  @override
  String get contactEmailInvalid => 'Check this address';

  @override
  String get addContact => 'Add contact';

  @override
  String get roleAssistant => 'Teaching assistant';

  @override
  String get sendEmail => 'Send email';

  @override
  String get copyEmail => 'Copy email';

  @override
  String get emailCopied => 'Email copied';

  @override
  String get courseCode => 'Course code';

  @override
  String get newCourse => 'New course';

  @override
  String get editCourse => 'Edit course';

  @override
  String get courseName => 'Course name';

  @override
  String get shortName => 'Short name';

  @override
  String get shortNameHelper =>
      'Shown in the week view when the full name doesn\'t fit';

  @override
  String useShortName(String name) {
    return 'Use “$name”';
  }

  @override
  String get courseNameRequired => 'Enter a course name';

  @override
  String get courseNotesHint => 'Reading list, exam rules, grading…';

  @override
  String get courseColor => 'Color';

  @override
  String get extraLinks => 'Links';

  @override
  String get addLink => 'Add link';

  @override
  String get linkTitle => 'Title';

  @override
  String get linkUrl => 'URL';

  @override
  String get meetingsSection => 'Weekly schedule';

  @override
  String get addMeeting => 'Add meeting';

  @override
  String get noMeetingsYet =>
      'Add the lectures, practices and labs of this course.';

  @override
  String get noMeetingsTitle => 'Save without meetings?';

  @override
  String noMeetingsBody(String name) {
    return '$name won\'t show on Home or in Week until it has a lecture, practice or lab.';
  }

  @override
  String get saveAnyway => 'Save anyway';

  @override
  String get weekly => 'Weekly';

  @override
  String get oneTime => 'One-time';

  @override
  String get everyOtherWeek => 'Every other week';

  @override
  String get firstWeek => 'First week';

  @override
  String get secondWeek => 'Second week';

  @override
  String get weekday => 'Day';

  @override
  String get date => 'Date';

  @override
  String get meetingNotRecorded => 'Never recorded';

  @override
  String get meetingNotRecordedSubtitle =>
      'LecCheck won\'t look for its recordings in Panopto.';

  @override
  String get startTime => 'Start';

  @override
  String get endTime => 'End';

  @override
  String get location => 'Room / location';

  @override
  String get endAfterStartError => 'End time must be after the start time';

  @override
  String get removeMeeting => 'Remove meeting';

  @override
  String get removeMeetingTitle => 'Remove this meeting?';

  @override
  String removeMeetingBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count of its sessions are marked.',
      one: '1 of its sessions is marked.',
    );
    return '$_temp0 Ending it this week keeps them in your stats.';
  }

  @override
  String get endThisWeek => 'End it this week';

  @override
  String get deleteWithHistory => 'Delete with its history';

  @override
  String meetingFrom(String date) {
    return 'From $date';
  }

  @override
  String meetingUntil(String date) {
    return 'Until $date';
  }

  @override
  String meetingBetween(String from, String until) {
    return 'From $from until $until';
  }

  @override
  String get meetingLinks => 'Meeting links';

  @override
  String everyOtherWeekFrom(int week) {
    return 'Every other week, from week $week';
  }

  @override
  String get newMeeting => 'New meeting';

  @override
  String get editMeeting => 'Edit meeting';

  @override
  String get repeats => 'Repeats';

  @override
  String get meetingDaysHint => 'Pick one or more days';

  @override
  String get notesAndLinks => 'Notes & links';

  @override
  String linksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count links',
      one: '1 link',
    );
    return '$_temp0';
  }

  @override
  String get chooseCourse => 'Choose a course';

  @override
  String get moreOptions => 'More options';

  @override
  String addedToCourse(String course) {
    return 'Added to $course';
  }

  @override
  String courseCreated(String course) {
    return '$course created';
  }

  @override
  String get everyWeek => 'Every week';

  @override
  String get movedThisWeek => 'Moved for this week';

  @override
  String get movedEveryWeek => 'Moved for every week';

  @override
  String get create => 'Create';

  @override
  String get previousMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String get requirementsSection => 'Attendance requirement';

  @override
  String get requirementsHint =>
      'Set a minimum attendance and LecCheck tells you how many sessions you can still miss.';

  @override
  String get addRequirement => 'Add requirement';

  @override
  String get minAttendance => 'Minimum attendance';

  @override
  String get appliesTo => 'Applies to';

  @override
  String get allTypes => 'All sessions';

  @override
  String get recordingsCount =>
      'Watched recordings and read summaries count as attended';

  @override
  String get discardChangesTitle => 'Discard changes?';

  @override
  String get discardChangesBody =>
      'Your edits to this course haven\'t been saved.';

  @override
  String get discard => 'Discard';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String get deleteCourseTitle => 'Delete this course?';

  @override
  String get deleteCourseBody =>
      'Its meetings and all marked sessions will be removed. You can undo right after.';

  @override
  String get courseDeleted => 'Course deleted';

  @override
  String get applyChangeTitle => 'Apply this change to';

  @override
  String get applyAllWeeks => 'All weeks';

  @override
  String get applyFromThisWeek => 'From this week on';

  @override
  String get sessionDetails => 'Session';

  @override
  String get status => 'Status';

  @override
  String get sessionSubject => 'Subject';

  @override
  String get sessionSubjectHint => 'What was it about? e.g. Chapter 3';

  @override
  String get sessionNotes => 'Notes for this session';

  @override
  String get sessionNotesHint => 'Topics, homework, reminders…';

  @override
  String get recordingLink => 'Recording link';

  @override
  String get addRecordingLink => 'Add recording link';

  @override
  String get thisWeekOnly => 'This week only';

  @override
  String get moveSession => 'Change date, time or room';

  @override
  String get resetChanges => 'Undo changes for this week';

  @override
  String get movedLabel => 'Changed this week';

  @override
  String get countsTowardAttendance => 'Counts toward attendance';

  @override
  String get countsTowardAttendanceOff =>
      'Left out of your percentage, streak and requirements';

  @override
  String get notCountedLabel => 'Doesn\'t count toward attendance';

  @override
  String get hasRecordingLink => 'Has a recording link';

  @override
  String get hasNote => 'Has a note';

  @override
  String get filterHasRecording => 'Has recording';

  @override
  String get filterHasNote => 'Has note';

  @override
  String get sortNewest => 'Newest first';

  @override
  String get sortOldest => 'Oldest first';

  @override
  String get sortCourse => 'By course';

  @override
  String get sortRecordingsFirst => 'Recordings first';

  @override
  String get canceledByHolidayHint => 'Canceled because of a no-class day';

  @override
  String canceledForHoliday(String name) {
    return 'No class: $name';
  }

  @override
  String get removeOneTime => 'Remove this one-time session';

  @override
  String get statsTitle => 'Stats';

  @override
  String get attendance => 'Attendance';

  @override
  String get attendanceHow => 'How it\'s counted';

  @override
  String get attendanceExplained =>
      'Attended counts only the sessions you were in. With recordings also counts the ones you watched as a recording or read the summary of. Both are out of the sessions you attended, caught up on or missed: skipped and canceled sessions, and ones you haven\'t marked yet, don\'t count. Each course\'s attendance requirement decides for itself whether recordings count.';

  @override
  String get statsThisSemester => 'This semester';

  @override
  String attendedOfTotal(int count, int total) {
    return 'Attended $count of $total';
  }

  @override
  String withRecordingsOfTotal(int count, int total, int percent) {
    return 'With recordings $count of $total · $percent%';
  }

  @override
  String get statsNotMarked => 'Not marked';

  @override
  String get statsToCome => 'Still to come';

  @override
  String get recordingsDontCount =>
      'Recordings don\'t count toward this requirement';

  @override
  String courseAttendedLine(int percent, int attended, int decided) {
    return '$percent% attended · $attended of $decided';
  }

  @override
  String caughtUpCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count caught up',
      one: '1 caught up',
    );
    return '$_temp0';
  }

  @override
  String get toMark => 'To mark';

  @override
  String get byCourse => 'By course';

  @override
  String get statusMix => 'Past sessions';

  @override
  String get catchUp => 'Catch up on recordings';

  @override
  String get noDataYet => 'Mark a few sessions to see stats here.';

  @override
  String get account => 'Account';

  @override
  String get guestMode => 'Not signed in';

  @override
  String get guestModeSubtitle => 'Your data is stored only on this device.';

  @override
  String get appearance => 'Appearance';

  @override
  String get themeMode => 'Mode';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get pureBlack => 'Pure black';

  @override
  String get pureBlackSubtitle => 'Darker dark mode for OLED screens';

  @override
  String get colorTheme => 'Color theme';

  @override
  String get presetWallpaper => 'Wallpaper';

  @override
  String get presetPaper => 'Paper';

  @override
  String get presetLagoon => 'Lagoon';

  @override
  String get presetBlossom => 'Blossom';

  @override
  String get presetForest => 'Forest';

  @override
  String get presetGrape => 'Grape';

  @override
  String get presetCustom => 'Custom';

  @override
  String get customColorTitle => 'Your color';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System default';

  @override
  String get time24h => '24-hour time';

  @override
  String get weekDirection => 'Week direction';

  @override
  String get weekDirectionAuto => 'Automatic (follows the language)';

  @override
  String get weekDirectionLtr => 'Left to right';

  @override
  String get weekDirectionRtl => 'Right to left';

  @override
  String get framePacing => 'Smooth on fast screens';

  @override
  String get framePacingSubtitle =>
      'Moves at your monitor\'s refresh rate (100 Hz, 144 Hz…) instead of 60 frames a second.';

  @override
  String get framePacingRestart =>
      'Takes effect the next time LecCheck starts.';

  @override
  String get framePacingNoWayland => 'Works only on a Wayland desktop.';

  @override
  String get time24hSubtitle => 'Show 14:30 instead of 2:30 PM';

  @override
  String get meetingNumbers => 'Number sessions';

  @override
  String get meetingNumbersSubtitle => 'Show #1, #2… for each course and type';

  @override
  String get semesterSection => 'Semester';

  @override
  String get semesters => 'Semesters';

  @override
  String get addSemester => 'Add semester';

  @override
  String get editSemester => 'Edit semester';

  @override
  String deleteSemesterTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String deleteSemesterBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'All $count of its courses and their marked sessions will be removed. You can undo right after.',
      one: 'Its course and marked sessions will be removed. You can undo right after.',
      zero: 'It has no courses yet. You can undo right after.',
    );
    return '$_temp0';
  }

  @override
  String get semesterDeleted => 'Semester deleted';

  @override
  String get activeSemester => 'Active';

  @override
  String get noClassDays => 'Holidays and no-class days';

  @override
  String get noClassDaysSubtitle => 'Sessions on these dates show as canceled.';

  @override
  String get addNoClassRange => 'Add dates';

  @override
  String get holidaysTitle => 'Jewish and Israeli holidays';

  @override
  String get holidaysAdd => 'Add the usual days off for this semester';

  @override
  String holidaysApplied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days without classes',
      one: '1 day without classes',
    );
    return '$_temp0';
  }

  @override
  String get holidaysIntro =>
      'Classes are canceled on the ticked holidays. Suggested: the usual days off at Israeli universities.';

  @override
  String get holidaysInIsrael => 'Dates as in Israel';

  @override
  String get holidaysInIsraelSubtitle =>
      'When off: two-day festivals, as abroad';

  @override
  String get holidaysNone => 'No holidays fall in this semester\'s dates.';

  @override
  String get semesterHolidays => 'Add Jewish and Israeli holidays';

  @override
  String get semesterHolidaysSubtitle =>
      'Cancels classes on the usual days off. You can change this in Settings.';

  @override
  String holidayName(String name) {
    String _temp0 = intl.Intl.selectLogic(name, {
      'erevRoshHashana': 'Erev Rosh Hashana',
      'roshHashana': 'Rosh Hashana',
      'fastOfGedaliah': 'Fast of Gedaliah',
      'erevYomKippur': 'Erev Yom Kippur',
      'yomKippur': 'Yom Kippur',
      'erevSukkot': 'Erev Sukkot',
      'sukkot': 'Sukkot',
      'cholHamoedSukkot': 'Sukkot (Chol HaMoed)',
      'hoshanaRabba': 'Hoshana Rabba',
      'sheminiAtzeret': 'Shemini Atzeret',
      'simchatTorah': 'Simchat Torah',
      'sheminiAtzeretSimchatTorah': 'Simchat Torah',
      'chanukah': 'Hanukkah',
      'tenthOfTevet': 'Fast of 10 Tevet',
      'fastOfEsther': 'Fast of Esther',
      'purim': 'Purim',
      'shushanPurim': 'Shushan Purim',
      'erevPesach': 'Erev Pesach',
      'pesach': 'Pesach',
      'cholHamoedPesach': 'Pesach (Chol HaMoed)',
      'yomHaShoah': 'Holocaust Remembrance Day',
      'yomHaZikaron': 'Memorial Day',
      'yomHaAtzmaut': 'Independence Day',
      'lagBaOmer': 'Lag BaOmer',
      'yomYerushalayim': 'Jerusalem Day',
      'erevShavuot': 'Erev Shavuot',
      'shavuot': 'Shavuot',
      'seventeenTammuz': 'Fast of 17 Tammuz',
      'tishaBav': 'Tisha B’Av',
      'fasts': 'Minor fasts',
      'other': 'Holiday',
    });
    return '$_temp0';
  }

  @override
  String get data => 'Data';

  @override
  String get exportData => 'Export backup';

  @override
  String get exportDataSubtitle => 'Save a JSON file with all semesters';

  @override
  String get importData => 'Import backup';

  @override
  String get importDataSubtitle =>
      'Restore a LecCheck backup (including files from the old app)';

  @override
  String get importDone => 'Imported';

  @override
  String get importFailed => 'That file isn\'t a LecCheck backup.';

  @override
  String get exportDone => 'Backup saved';

  @override
  String get about => 'About';

  @override
  String get version => 'Version';

  @override
  String get sourceCode => 'Source code';

  @override
  String get license => 'License';

  @override
  String get licenseSummary =>
      'Free software under the GNU GPL v3 or later, with no warranty.';

  @override
  String get developer => 'Developer';

  @override
  String get developerTools => 'Developer tools';

  @override
  String get developerToolsSubtitle =>
      'Test notifications, sync, backups and the widget on this device';

  @override
  String devModeSteps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more taps to turn on developer mode',
      one: '1 more tap to turn on developer mode',
    );
    return '$_temp0';
  }

  @override
  String get devModeOn => 'Developer mode is on';

  @override
  String get devModeAlreadyOn => 'Developer mode is already on';

  @override
  String get signInFailed =>
      'Couldn\'t sign in. Check your connection and try again.';

  @override
  String get signInNotInvited =>
      'Cloud sync is in a closed beta, and this account isn\'t on the list yet. LecCheck keeps working on this device without it.';

  @override
  String get syncSignedOutTitle => 'You\'re signed out';

  @override
  String get signInUnreadableTitle => 'Couldn\'t read your sign-in';

  @override
  String get signInUnreadableBody =>
      'The system\'s secure storage didn\'t answer. Your sign-in is still saved, and nothing was removed.';

  @override
  String get signInAgain => 'Sign in again';

  @override
  String syncSignedOutBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes on this device will sync when you sign in.',
      one: '1 change on this device will sync when you sign in.',
    );
    return '$_temp0';
  }

  @override
  String get devSignIn => 'Developer sign-in';

  @override
  String get restoringData => 'Restoring your data…';

  @override
  String syncSynced(String time) {
    return 'Synced $time';
  }

  @override
  String get justNow => 'just now';

  @override
  String get syncSyncing => 'Syncing…';

  @override
  String get syncConnecting => 'Connecting…';

  @override
  String get syncOffline => 'Offline — changes will sync later';

  @override
  String syncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes waiting to sync',
      one: '1 change waiting to sync',
    );
    return '$_temp0';
  }

  @override
  String get syncNotConfigured => 'Sync isn\'t set up in this build.';

  @override
  String get syncNow => 'Sync now';

  @override
  String get syncUpToDate => 'Up to date';

  @override
  String get syncNowFailed =>
      'Couldn\'t sync right now. Your changes are kept.';

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutTitle => 'Sign out?';

  @override
  String get signOutBody =>
      'Your data stays in your Google account; sign in again to get it back. Keep a copy on this device too?';

  @override
  String get keepData => 'Keep on this device';

  @override
  String get removeData => 'Remove from this device';

  @override
  String get signOutEverywhere => 'Sign out on all devices';

  @override
  String get signOutEverywhereTitle => 'Sign out on all devices?';

  @override
  String get signOutEverywhereBody =>
      'Every device signed in to this account, this one included, will have to sign in again. Your data stays in the account and on each device.';

  @override
  String get accountActionFailed =>
      'Couldn\'t reach the server, so nothing changed. Try again when you\'re online.';

  @override
  String get deleteCloudData => 'Delete cloud data';

  @override
  String get deleteCloudWord => 'DELETE';

  @override
  String typeToConfirm(String word) {
    return 'Type $word to confirm';
  }

  @override
  String get deleteCloudTitle => 'Delete your cloud data?';

  @override
  String get deleteCloudBody =>
      'Your synced data will be removed from the server, and your devices will be signed out. This device keeps its copy. If another device signs in to this account again, its copy is synced back.';

  @override
  String get linkNotOpened => 'Can\'t open this link';

  @override
  String get replaceDataTitle => 'Switch accounts?';

  @override
  String get replaceDataBody =>
      'This device has data from another account. Signing in will replace it with this account\'s data.';

  @override
  String get replace => 'Replace';

  @override
  String get syncHint =>
      'Sign in to sync with your other devices. Free, and your data stays private to your account.';

  @override
  String get notifications => 'Notifications';

  @override
  String get beforeClass => 'Before class';

  @override
  String get beforeClassSubtitle => 'A reminder with the room and link';

  @override
  String get afterClass => 'After class: how was it?';

  @override
  String get afterClassSubtitle =>
      'Mark attendance right from the notification';

  @override
  String get courseReminders => 'Reminders for this course';

  @override
  String get courseRemindersSubtitle =>
      'Before and after its classes, as set in Settings';

  @override
  String get mutedCourses => 'Courses without reminders';

  @override
  String minutesShort(int minutes) {
    return '$minutes min';
  }

  @override
  String get testNotification => 'Send a test notification';

  @override
  String notificationFailed(String error) {
    return 'Couldn\'t show the notification: $error';
  }

  @override
  String get notificationsBlocked =>
      'Notifications are blocked. Allow them in system settings.';

  @override
  String notifyBeforeTitle(String course, String type, int minutes) {
    return '$course · $type in $minutes min';
  }

  @override
  String notifyAfterTitle(String course) {
    return 'How was $course?';
  }

  @override
  String get notifyWatchLater => 'Watch later';

  @override
  String get notifyTestTitle => 'LecCheck reminders are on';

  @override
  String get notifyTestBody =>
      'You\'ll get reminders like this before and after class.';

  @override
  String get channelBefore => 'Before class';

  @override
  String get channelAfter => 'After class';

  @override
  String get previousWeek => 'Previous week';

  @override
  String get nextWeek => 'Next week';

  @override
  String get rightClickHint => 'Right-click a session for more options';

  @override
  String get details => 'Details';

  @override
  String get goToCourse => 'Go to course';

  @override
  String get showInWeek => 'Show in Week';

  @override
  String get selectSessionHint => 'Select a session to see its details here';

  @override
  String get keyboardShortcuts => 'Keyboard shortcuts';

  @override
  String get keyboardShortcutsSubtitle => 'Press F1 to see them anytime';

  @override
  String get shortcutTabs => 'Switch tabs';

  @override
  String get shortcutSearch => 'Search sessions';

  @override
  String get shortcutWeeks => 'Previous / next week';

  @override
  String get shortcutZoom => 'Zoom the week in / out / reset';

  @override
  String get shortcutMark =>
      'Mark the open session: attended, missed, watched, read summary, skipped, canceled';

  @override
  String get shortcutBack => 'Close / go back';

  @override
  String get undone => 'Undone';

  @override
  String get shortcutUndo => 'Undo the last change';

  @override
  String get startTab => 'Open on';

  @override
  String get startTabSubtitle => 'The tab LecCheck starts on, on this device';

  @override
  String get shortcutHelp => 'Show this list';

  @override
  String get thisDevice => 'This device';

  @override
  String get addWidget => 'Add widget to home screen';

  @override
  String get addWidgetSubtitle => 'Today\'s sessions with one-tap marking';

  @override
  String get altStoreRefresh => 'Refresh in AltStore or SideStore every week';

  @override
  String get altStoreRefreshSubtitle =>
      'Apps installed with a free Apple ID stop opening after 7 days without a refresh.';

  @override
  String get notificationsOff => 'Notifications are off for LecCheck';

  @override
  String get notificationsOffSubtitle =>
      'Reminders can\'t appear until you allow them.';

  @override
  String get allow => 'Allow';

  @override
  String get remindersWhileOpen =>
      'On this computer, reminders appear while LecCheck is open.';

  @override
  String get remindersNotHere =>
      'Reminders aren\'t available on Windows yet. They\'ll come in a later version.';

  @override
  String get openSettings => 'Open settings';

  @override
  String get notificationsOffOpenSettings =>
      'Turn on notifications for LecCheck in the system settings, then come back.';

  @override
  String reminderChannelOff(String channel) {
    return '“$channel” notifications are turned off in the system settings.';
  }

  @override
  String get exactAlarmsOff => 'Reminders may come late';

  @override
  String get exactAlarmsOffSubtitle =>
      'Allow “Alarms & reminders” so they appear on the minute.';

  @override
  String get backgroundRestricted => 'Background use is restricted';

  @override
  String get backgroundRestrictedSubtitle =>
      'Reminders can\'t appear while LecCheck is restricted. Set its battery use to “Unrestricted”.';

  @override
  String get batteryOptimized => 'Battery optimization is on';

  @override
  String get batteryOptimizedSubtitle =>
      'Android may delay reminders. Turn optimization off for LecCheck.';

  @override
  String get batteryOptimizedSamsung =>
      'Samsung phones may delay or skip reminders. Turn optimization off, and keep LecCheck out of “Sleeping apps” (Settings → Battery → Background usage limits).';

  @override
  String get turnOff => 'Turn off';

  @override
  String autostartHint(String maker) {
    return 'On $maker phones, also allow LecCheck to start automatically (Autostart), or reminders can stop.';
  }

  @override
  String get howTo => 'How?';

  @override
  String updateAvailable(String version) {
    return 'LecCheck $version is available';
  }

  @override
  String get updateLinuxHint =>
      'LecCheck for Linux comes as a Flatpak now: the release page says how to install it.';

  @override
  String get updateDownload => 'Download';

  @override
  String get updateWhatsNew => 'What\'s new';

  @override
  String get updateLater => 'Later';

  @override
  String get updateSkip => 'Skip this version';

  @override
  String get updateInstall => 'Update';

  @override
  String get updateDownloading => 'Downloading…';

  @override
  String get updateInstalling => 'Installing…';

  @override
  String get updateInstallNow => 'Install';

  @override
  String get updateInstallHint =>
      'Confirm the update in Android\'s installer. The first time, allow LecCheck to install apps.';

  @override
  String get updateRestart => 'Restart';

  @override
  String get updateRestartHint =>
      'Installed. Restart LecCheck to use the new version.';

  @override
  String get updateFailed =>
      'Couldn\'t update. Try again, or download it in the browser.';

  @override
  String get updateInBrowser => 'Open in browser';

  @override
  String updateYouHave(String version) {
    return 'You have $version';
  }

  @override
  String get updateStepDownload => 'Download';

  @override
  String get updateStepVerify => 'Check the file';

  @override
  String get updateStepInstall => 'Install';

  @override
  String get updateVerified => 'SHA-256 matches the signed release';

  @override
  String get updateNotVerified =>
      'The downloaded file doesn\'t match the signed release, so it wasn\'t installed. Try again; if it keeps happening, download it in the browser.';

  @override
  String updateBytes(String done, String total) {
    return '$done of $total';
  }

  @override
  String get updateInstalled => 'Installed';

  @override
  String get updateOpensInstaller => 'Android\'s installer opens to finish';

  @override
  String updateSize(String size) {
    return '$size download';
  }

  @override
  String updateWhatsNewIn(String version) {
    return 'What\'s new in $version';
  }

  @override
  String get updateWhatsNewSince => 'What\'s new since your version';

  @override
  String get updateFlatpakHint =>
      'Updates come through Flatpak. The first time, it may ask whether LecCheck can update itself.';

  @override
  String get updateChecking => 'Checking the file…';

  @override
  String get updateVerifiedFlatpak =>
      'Verified by Flatpak: the repository is signed';

  @override
  String get updateFlatpakInstalling => 'Flatpak downloads and installs it';

  @override
  String get updateFailedNetwork =>
      'Couldn\'t download the update. Check your internet connection and try again.';

  @override
  String get updateFailedNotFound =>
      'The update\'s file isn\'t on GitHub yet. Try again in a few minutes.';

  @override
  String get updateFailedSpace =>
      'There isn\'t enough space for the update. Free some up and try again.';

  @override
  String get updateFailedInstaller =>
      'Android\'s installer didn\'t open. Allow LecCheck to install apps (Settings → Apps → LecCheck → Install unknown apps), then try again.';

  @override
  String get updateFailedFlatpakDenied =>
      'Updating from inside LecCheck isn\'t allowed, since Deny was chosen when Flatpak asked. Update it in your software center, or allow it with this command and try again:';

  @override
  String get updateFailedFlatpakPermissions =>
      'This version needs new permissions, so Flatpak installs it only with your consent: update LecCheck in your software center, or with this command:';

  @override
  String get updateFailedFlatpakNotYet =>
      'Flatpak doesn\'t see the new version yet: its repository can take a few minutes to catch up. Try again soon.';

  @override
  String get updateFailedFlatpak => 'Flatpak couldn\'t install the update.';

  @override
  String get updateRestartFailed =>
      'Couldn\'t restart LecCheck. Close it and open it again to use the new version.';

  @override
  String get updateSetupReady =>
      'Ready. Restart: LecCheck closes and opens again with the new version in a few seconds.';

  @override
  String get updateFailedSetup =>
      'The setup didn\'t start. Try again, or download it from the release page.';

  @override
  String get updateWindowsHint =>
      'This copy of LecCheck wasn\'t installed by its setup, so it can\'t update itself: download the setup from the release page.';

  @override
  String get updateClosingTitle => 'Updating LecCheck…';

  @override
  String get updateClosingBody => 'It opens again in a few seconds.';

  @override
  String updatedTo(String version) {
    return 'Updated to $version';
  }

  @override
  String updateNotInstalled(String version) {
    return 'The update to $version didn\'t install. You can try again.';
  }

  @override
  String get updateCopyCommand => 'Copy command';

  @override
  String get updateCommandCopied => 'Command copied';

  @override
  String get updateMove => 'Move to the Flatpak';

  @override
  String get updateMoveHint =>
      'LecCheck for Linux comes as a Flatpak now: move to it to get this version.';

  @override
  String get moveTitle => 'LecCheck is moving to Flatpak';

  @override
  String get moveIntro =>
      'On Linux, new versions come as a Flatpak, so this version gets no more updates. Moving takes a few minutes; after that LecCheck updates through Flatpak (and your software center).';

  @override
  String get moveSignedInNote =>
      'You\'re signed in, so your data comes along through your account: sign in again in the new LecCheck.';

  @override
  String get moveGuestNote =>
      'Your data comes along in a backup: save it, then in the new LecCheck choose Continue without an account, then Import backup.';

  @override
  String get moveStepSync => 'Sync your data';

  @override
  String get moveStepBackup => 'Save a backup';

  @override
  String get moveStepInstall => 'Install the Flatpak';

  @override
  String get moveStepRemove => 'Remove this version';

  @override
  String get moveSyncing => 'Syncing your last changes…';

  @override
  String get moveSynced => 'Everything is in your account';

  @override
  String get moveNotSynced =>
      'Some changes haven\'t synced, so save a backup to bring them along.';

  @override
  String get moveNothingToBring => 'Nothing to bring along';

  @override
  String moveBackupSaved(String file) {
    return 'Saved as $file';
  }

  @override
  String get moveSaveBackup => 'Save a backup…';

  @override
  String get moveInstalling =>
      'Downloading LecCheck and the runtime it shares with other Flatpak apps…';

  @override
  String get moveInstalled => 'Installed';

  @override
  String get moveRemoving => 'Removing…';

  @override
  String moveRemoveNote(String path) {
    return 'Your data here stays in $path as one more backup.';
  }

  @override
  String get moveReadySignedIn =>
      'Done. Open LecCheck and sign in with the same account: your data comes back.';

  @override
  String get moveReadyGuest =>
      'Done. Open LecCheck, choose Continue without an account, then Import backup.';

  @override
  String get moveReadyEmpty => 'Done. Open LecCheck to set it up.';

  @override
  String get moveStart => 'Move';

  @override
  String get moveOpen => 'Open LecCheck';

  @override
  String get moveNoFlatpak =>
      'Flatpak isn\'t installed on this computer. Install it, then try again.';

  @override
  String get moveHowToInstallFlatpak => 'How to install Flatpak';

  @override
  String get moveInstallFailed => 'Installing the Flatpak failed.';

  @override
  String get moveRemoveFailed => 'This version couldn\'t be removed.';

  @override
  String get moveBackupFailed => 'The backup couldn\'t be saved.';

  @override
  String get moveCardSubtitle => 'Move now to keep getting updates.';

  @override
  String get checkForUpdates => 'Check for updates';

  @override
  String get checkForUpdatesSubtitle => 'At every start, from GitHub';

  @override
  String get checkNow => 'Check now';

  @override
  String get upToDate => 'LecCheck is up to date';

  @override
  String get upgradeRequired => 'Update LecCheck to keep syncing';

  @override
  String get reportProblem => 'Report a problem';

  @override
  String get reportProblemSubtitle => 'Tell the developer what went wrong';

  @override
  String get reportDescription => 'What happened?';

  @override
  String get reportDescriptionHint =>
      'What did you do, what did you expect, and what happened instead?';

  @override
  String get reportContact => 'Email for a reply (optional)';

  @override
  String get reportIncludeDiagnostics => 'Include diagnostics';

  @override
  String get reportIncludeDiagnosticsSubtitle =>
      'App version, device, reminder and sync state, and the recent log, which can mention course names';

  @override
  String get reportPreview => 'See what\'s sent';

  @override
  String get reportSend => 'Send';

  @override
  String get reportSent => 'Thanks! Your report was sent.';

  @override
  String get reportSaved => 'Saved: it will be sent when you\'re online.';

  @override
  String get reportRefused => 'The report wasn\'t accepted.';

  @override
  String get reportOff =>
      'Reports are switched off right now, so this can\'t be sent.';

  @override
  String get reportTooMany =>
      'That\'s the most reports for today. Please try again tomorrow.';

  @override
  String get reportUnavailable => 'Reports aren\'t available in this build.';

  @override
  String get lastErrorTitle => 'Something went wrong last time';

  @override
  String get lastErrorSubtitle => 'Send a report, so it can be fixed?';

  @override
  String get notNow => 'Not now';

  @override
  String get presetAccent => 'System accent';

  @override
  String get importTitle => 'Import this backup?';

  @override
  String get importConfirm => 'Import';

  @override
  String get importMergeBody =>
      'Only adds what you don\'t have. Nothing of yours changes.';

  @override
  String get importReplaceBody =>
      'Overwrites your versions with the backup\'s, on all your devices. An automatic backup is saved first.';

  @override
  String get restoreNothing =>
      'Your data is already the same as in this backup.';

  @override
  String get snapshotUnreadable =>
      'This backup can\'t be read. Choose another one.';

  @override
  String get changesRemoved => 'Will be removed';

  @override
  String get changesChanged => 'Will change';

  @override
  String get changesAdded => 'Will be added';

  @override
  String changesMarks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count marks',
      one: '1 mark',
    );
    return '$_temp0';
  }

  @override
  String changesClassDetails(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Details of $count classes',
      one: 'Details of 1 class',
    );
    return '$_temp0';
  }

  @override
  String get changesCourseDetails => 'Course details';

  @override
  String get importMerge => 'Add missing';

  @override
  String get importNothing => 'Everything in this backup is already here.';

  @override
  String importSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items can\'t be read and will be left out.',
      one: '1 item can\'t be read and will be left out.',
    );
    return '$_temp0';
  }

  @override
  String get snapshots => 'Automatic backups';

  @override
  String get snapshotsSubtitle =>
      'Saved daily and before imports or sign-out. Go back to an earlier state.';

  @override
  String get snapshotsEmpty => 'No automatic backups yet.';

  @override
  String get snapshotDaily => 'Daily';

  @override
  String get snapshotImport => 'Before import';

  @override
  String get snapshotRestore => 'Before restore';

  @override
  String get snapshotSignOut => 'Before sign-out';

  @override
  String get snapshotSwitch => 'Before switching accounts';

  @override
  String get snapshotSignIn => 'Before signing in';

  @override
  String get joinTitle => 'Your account already has data';

  @override
  String joinAccountSemesters(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Your account has $count semesters.',
      one: 'Your account has 1 semester.',
    );
    return '$_temp0';
  }

  @override
  String joinLocalSemesters(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'This device has $count semesters made while signed out.',
      one: 'This device has 1 semester made while signed out.',
    );
    return '$_temp0';
  }

  @override
  String get joinQuestion =>
      'Use only your account\'s data? This device\'s data is saved in an automatic backup first. Or keep both.';

  @override
  String get joinUseAccount => 'Use my account\'s';

  @override
  String get joinKeepBoth => 'Keep both';

  @override
  String get restoreDeletedTitle => 'Bring back your deleted data?';

  @override
  String restoreDeletedBody(String date) {
    return 'This account\'s cloud data was deleted on $date. It\'s kept for 30 days, so it can still come back.';
  }

  @override
  String get bringBack => 'Bring back';

  @override
  String get startFresh => 'Start fresh';

  @override
  String get restoreFailed =>
      'Couldn\'t load your data. Check your connection and try again.';

  @override
  String get setUpAnyway => 'Set up a semester anyway';

  @override
  String get chooseSemesterTitle => 'Which semester?';

  @override
  String get chooseSemesterSubtitle =>
      'Your account has these semesters. Open one, or start a new one.';

  @override
  String get semesterNow => 'Now';

  @override
  String get startNewSemester => 'Start a new semester';

  @override
  String get restoreDeletedRow => 'Bring back deleted cloud data';

  @override
  String restoreDeletedRowSubtitle(String deleted, String until) {
    return 'Deleted on $deleted; kept until $until';
  }

  @override
  String restoredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items brought back',
      one: '1 item brought back',
    );
    return '$_temp0';
  }

  @override
  String get restoreSnapshotTitle => 'Restore this backup?';

  @override
  String get restoreSnapshotBody =>
      'Your data goes back to how it was then, on all your synced devices. Your current data is saved as a backup first, so you can undo this.';

  @override
  String get restore => 'Restore';

  @override
  String get restoreDone => 'Restored';

  @override
  String get recentlyDeleted => 'Recently deleted';

  @override
  String get recentlyDeletedSubtitle =>
      'Semesters and courses deleted in the last 30 days';

  @override
  String get recentlyDeletedEmpty => 'Nothing was deleted recently.';

  @override
  String deletedSemester(String date) {
    return 'Semester · deleted $date';
  }

  @override
  String deletedCourse(String date) {
    return 'Course · deleted $date';
  }

  @override
  String syncFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes couldn\'t sync',
      one: '1 change couldn\'t sync',
    );
    return '$_temp0';
  }

  @override
  String get syncFailedSubtitle => 'They\'re kept on this device.';

  @override
  String get retry => 'Retry';

  @override
  String syncPaused(String time) {
    return 'Sync paused until $time';
  }

  @override
  String get syncPausedSubtitle =>
      'The sync server is busy. Your changes are saved on this device and sync then.';

  @override
  String get accountSummary => 'Sign-in and sync';

  @override
  String get appearanceSummary => 'Theme, language, time and week';

  @override
  String get notificationsSummary => 'Reminders before and after class';

  @override
  String get semesterSummary => 'Dates and no-class days';

  @override
  String get coursesSummary => 'Meeting numbers and reception hours';

  @override
  String get dataSummary => 'Backups and import';

  @override
  String get deviceSummary => 'The tab to open on and more';

  @override
  String get aboutSummary => 'Version and updates';

  @override
  String get developerSummary => 'Tools for testing';

  @override
  String get typeReception => 'Reception hours';

  @override
  String get receptionHours => 'Reception hours';

  @override
  String get receptionHoursSubtitle =>
      'Add them to a course and see them on Week. They never count toward attendance.';

  @override
  String get timetableImport => 'Import timetable with a chatbot';

  @override
  String get timetableImportSubtitle =>
      'Turn a screenshot or file of your schedule into a semester';

  @override
  String get timetableWizPictureTitle => 'Get a picture of your timetable';

  @override
  String get timetableWizPictureBody =>
      'A screenshot of your weekly timetable, or a PDF of it: from your university\'s website or app, Google Calendar, or anywhere else.';

  @override
  String get timetableWizPictureWeek =>
      'One picture of the whole week works best.';

  @override
  String get timetableWizPictureCodes =>
      'Course numbers in the picture help: LecCheck finds Panopto recordings by them.';

  @override
  String get timetableWizChatTitle => 'Send it to a chatbot';

  @override
  String get timetableWizChatBody =>
      'Choose your chatbot: LecCheck copies its instructions and opens it. In the chat, paste them, attach your picture and send.';

  @override
  String get timetableMovePaste => 'Paste';

  @override
  String get timetableMoveAttach => 'Attach your picture';

  @override
  String get timetableMoveSend => 'Send';

  @override
  String get timetableWizChatOther =>
      'Another chatbot? Copy the instructions and paste them there.';

  @override
  String get timetableWizCopy => 'Copy instructions';

  @override
  String get timetableWizCopied =>
      'Instructions copied: paste them in the chat';

  @override
  String get timetableWizChatQuestions =>
      'It may ask a question or two first, like the semester\'s dates or which practice group is yours. Answer, and it writes your timetable.';

  @override
  String get timetableWizAnswerTitle => 'Bring back its answer';

  @override
  String get timetableWizAnswerBody =>
      'When it\'s done, copy its whole answer (with the Copy button under it), then come back here.';

  @override
  String get timetableWizPaste => 'Paste the answer';

  @override
  String get timetableWizNothing =>
      'Nothing to paste yet: copy the chatbot\'s answer first.';

  @override
  String get timetableWizCheckTitle => 'Check it';

  @override
  String get timetableWizCheckBody =>
      'Compare it with your timetable, since chatbots make mistakes. Open a course to see all of it. You can change anything later.';

  @override
  String get timetableSavePrompt => 'Save as .md';

  @override
  String get timetablePaste => 'Chatbot\'s reply';

  @override
  String get timetableChooseFile => 'Choose file';

  @override
  String timetableMeetings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count meetings',
      one: '1 meeting',
    );
    return '$_temp0';
  }

  @override
  String get timetableAddsSemester =>
      'This adds a new semester. Your existing data doesn\'t change.';

  @override
  String get timetableMissingTitle => 'A few things are missing';

  @override
  String get timetableMissingBody =>
      'The chatbot didn\'t write these. Fill them in to add the semester.';

  @override
  String get timetableChoose => 'Choose';

  @override
  String get timetableEndsBeforeStart => 'Ends before it starts';

  @override
  String get timetableOutsideSemester => 'Not within the semester\'s dates';

  @override
  String get timetableCodesTitle => 'Course numbers (optional)';

  @override
  String get timetableCodesBody =>
      'LecCheck finds each course\'s Panopto recordings by its number. You can also add them later.';

  @override
  String get timetableFillIn => 'Fill in what\'s missing to add the semester.';

  @override
  String get timetablePastedInstructions =>
      'These are LecCheck\'s instructions, not the chatbot\'s answer. Paste them into the chatbot, then paste its answer here.';

  @override
  String get timetableUnreadable =>
      'LecCheck can\'t read this answer. Copy a message that tells the chatbot what to fix, and paste it in the chat.';

  @override
  String get timetableNoFile =>
      'There\'s no file in this answer. If the chatbot asked you something, answer it in the chat, then bring its next answer here.';

  @override
  String get timetableFix => 'Copy a message to the chatbot';

  @override
  String get timetableFixCopied => 'Message copied: paste it in the chat';

  @override
  String timetableFixMessage(String reason) {
    return 'LecCheck couldn\'t read your file. The problem: $reason\nWrite the whole file again, as one JSON code block in the format from my instructions.';
  }

  @override
  String get timetableAskFile =>
      'Write the file now, as one JSON code block in the format from my instructions. Leave out anything you don\'t know.';

  @override
  String get timetableSeeBelow => 'Something is missing: fill it in below';

  @override
  String get timetableFirstClass => 'First class';

  @override
  String get timetableLastClass => 'Last class';

  @override
  String get timetableWeeksTitle => 'Classes every other week';

  @override
  String get timetableWeeksBody =>
      'The chatbot didn\'t write when they start. Week 1 is the week the semester starts in.';

  @override
  String get timetableDaysOffTitle => 'Days without classes';

  @override
  String get timetableDaysOffBody =>
      'Your schedule shows these. Uncheck the ones that do have classes.';

  @override
  String get timetableAdd => 'Add semester';

  @override
  String timetableAddsToSemester(String name) {
    return 'This adds the courses to $name. Nothing else changes.';
  }

  @override
  String get timetableAddCourses => 'Add courses';

  @override
  String timetableAdded(String name) {
    return 'Added $name';
  }

  @override
  String get timetableSaveFailed =>
      'Couldn\'t add it. Your data didn\'t change.';

  @override
  String get panopto => 'Panopto recordings';

  @override
  String get panoptoSummary => 'Recording links found by themselves';

  @override
  String get panoptoExperimental => 'Experimental';

  @override
  String get panoptoIntro =>
      'LecCheck can find each class\'s recording in your university\'s Panopto and fill in its link, so missed classes show under Catch up on recordings by themselves.';

  @override
  String get panoptoWarning =>
      'Check the links it finds. It only reads Panopto, never changes links you pasted or removed, and can remove every link it found in one tap.';

  @override
  String get panoptoSetUp => 'Set up';

  @override
  String get panoptoSetUpSubtitle => 'About 3 minutes, once, on one device';

  @override
  String get panoptoNoServer =>
      'This build has no sync server, which Panopto\'s sign-in needs.';

  @override
  String get panoptoSetupTitle => 'Connect Panopto';

  @override
  String get panoptoStepOpen => 'Sign in to Panopto';

  @override
  String get panoptoStepOpenBody =>
      'Open your university\'s Panopto in the browser and sign in as usual. This is easiest on a computer.';

  @override
  String get panoptoSite => 'Panopto address';

  @override
  String get panoptoOpen => 'Open Panopto';

  @override
  String get panoptoStepCreate => 'Create an API client';

  @override
  String get panoptoStepCreateBody =>
      'In Panopto, click your name or picture at the top right, then User Settings. Open API Clients and click Create a new API Client.';

  @override
  String get panoptoStepFill => 'Fill in the form';

  @override
  String get panoptoStepFillBody =>
      'Client Name: LecCheck. Client Type: Mobile or Desktop Application. Redirect URL: copy the address below and paste it exactly as it is. Leave the other fields empty and click Create API Client.';

  @override
  String get panoptoRedirect => 'Redirect URL';

  @override
  String get panoptoCopy => 'Copy';

  @override
  String get panoptoCopied => 'Copied';

  @override
  String get panoptoStepPaste =>
      'Before you close Panopto\'s window, copy the Client ID and secret here';

  @override
  String get panoptoStepPasteBody =>
      'Panopto shows them right after you create the client. LecCheck keeps them encrypted, and your other devices can use them after you confirm a code.';

  @override
  String get panoptoKeepOpen =>
      'Panopto shows the secret only once, right after Create API Client. Keep that window open until you\'ve copied both here.';

  @override
  String get panoptoClosedAlready =>
      'Closed it already? In Panopto\'s API Clients, open LecCheck and click Generate: it makes a new secret.';

  @override
  String get panoptoPaste => 'Paste';

  @override
  String get panoptoClientId => 'Client ID';

  @override
  String get panoptoClientSecret => 'Client secret';

  @override
  String get panoptoStepConnect => 'Connect';

  @override
  String get panoptoStepConnectBody =>
      'Panopto asks you to sign in once more in the browser. Then LecCheck starts looking for your recordings.';

  @override
  String get panoptoConnect => 'Connect';

  @override
  String get panoptoOneDevice =>
      'Set it up on one device. Your other devices signed in to LecCheck can use it after you confirm a code, and the links reach every device through sync.';

  @override
  String get panoptoWarnTitle => 'Try an experimental feature?';

  @override
  String get panoptoWarnBody =>
      'LecCheck will read your courses\' Panopto folders with the API client you created, and fill in recording links where a session has none.\n\n• Links it finds are marked “Found in Panopto”. It never changes links you pasted or removed.\n• Check them: a wrong link can be removed or replaced like any other.\n• Signed in to LecCheck, your Panopto setup and sign-in are encrypted on your devices: the LecCheck server keeps them for your other devices but can\'t read them. Disconnecting removes them, and can remove every link it found.';

  @override
  String get panoptoWarnContinue => 'Continue';

  @override
  String get panoptoErrorClient =>
      'Panopto refused the Client ID or secret. Copy them again from Panopto.';

  @override
  String get panoptoErrorDenied => 'The Panopto sign-in didn\'t finish.';

  @override
  String get panoptoErrorReconnect =>
      'Panopto\'s sign-in expired. Connect again.';

  @override
  String get panoptoErrorNetwork => 'Couldn\'t reach Panopto.';

  @override
  String panoptoErrorOther(String code) {
    return 'Panopto answered with an error ($code).';
  }

  @override
  String panoptoConnectedTo(String site) {
    return 'Connected to $site';
  }

  @override
  String panoptoFoundCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count links found',
      one: '1 link found',
      zero: 'No links found yet',
    );
    return '$_temp0';
  }

  @override
  String get panoptoLooking => 'Looking for recordings…';

  @override
  String get panoptoLookNow => 'Look for recordings now';

  @override
  String panoptoProgressCourses(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$done of $total courses',
      one: '$done of 1 course',
    );
    return '$_temp0';
  }

  @override
  String panoptoProgressFolders(String course) {
    return '$course · finding its folders';
  }

  @override
  String panoptoProgressReading(String course, String folder) {
    return '$course · reading \"$folder\"';
  }

  @override
  String panoptoProgressMatching(String course) {
    return '$course · matching recordings to classes';
  }

  @override
  String panoptoFoundNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Found $count new links',
      one: 'Found 1 new link',
    );
    return '$_temp0';
  }

  @override
  String get panoptoNothingNew => 'Nothing new';

  @override
  String get panoptoFoundRecently => 'Found recently';

  @override
  String get panoptoFoundRecentlyIntro =>
      'Links found in Panopto in the last 7 days. Tap one to open its class.';

  @override
  String get panoptoFoundRecentlyEmpty => 'No links found in the last 7 days.';

  @override
  String get panoptoAfterClass => 'Look after each class';

  @override
  String get panoptoAfterClassSubtitle =>
      '15 minutes after a class ends, and again if its recording isn\'t there yet';

  @override
  String panoptoAlsoReads(String folders) {
    return 'Also reads: $folders';
  }

  @override
  String get panoptoReconnect => 'Connect again';

  @override
  String get panoptoDisconnect => 'Disconnect';

  @override
  String get panoptoDisconnectTitle => 'Disconnect Panopto?';

  @override
  String get panoptoDisconnectBody =>
      'This device stops looking for recordings, and Panopto is asked to cancel its sign-in.';

  @override
  String panoptoRemoveFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Also remove the $count links it found',
      one: 'Also remove the link it found',
    );
    return '$_temp0';
  }

  @override
  String get panoptoShared => 'Shared with your devices signed in to LecCheck';

  @override
  String panoptoSetUpElsewhere(String device) {
    return 'Set up on $device';
  }

  @override
  String get panoptoUseHere => 'Use it here';

  @override
  String panoptoUseHereSubtitle(String device) {
    return 'Confirm with a code on $device. Nothing to set up on this device.';
  }

  @override
  String panoptoSharedElsewhere(String device) {
    return 'Your account also has the Panopto setup from $device. Use it here to share one sign-in with your other devices.';
  }

  @override
  String get panoptoDisconnectHere => 'Only this device';

  @override
  String get panoptoDisconnectHereBody =>
      'This device stops looking. Your other devices keep using Panopto.';

  @override
  String get panoptoDisconnectEverywhere => 'All my devices';

  @override
  String get panoptoDisconnectEverywhereBody =>
      'Panopto is asked to cancel the sign-in, and every device stops looking.';

  @override
  String get panoptoPairTitle => 'Use Panopto here';

  @override
  String panoptoPairWaiting(String device) {
    return 'Open LecCheck on $device. It shows a code to confirm this device.';
  }

  @override
  String panoptoPairCheck(String device) {
    return 'Check that $device shows this code, then tap Allow there.';
  }

  @override
  String panoptoPairDenied(String device) {
    return '$device didn\'t allow it.';
  }

  @override
  String get panoptoPairExpired => 'The request ended. Try again.';

  @override
  String get panoptoPairDone => 'Panopto is ready on this device.';

  @override
  String panoptoAllowTitle(String device) {
    return 'Use Panopto on $device?';
  }

  @override
  String panoptoAllowBody(String device) {
    return 'Allow only if $device shows this code. It gets your Panopto setup and sign-in.';
  }

  @override
  String get panoptoAllow => 'Allow';

  @override
  String get panoptoDeny => 'Deny';

  @override
  String panoptoAllowed(String device) {
    return 'Panopto is ready on $device.';
  }

  @override
  String panoptoRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Removed $count links',
      one: 'Removed 1 link',
    );
    return '$_temp0';
  }

  @override
  String get panoptoAskGroup => 'Which group\'s recordings are yours?';

  @override
  String get panoptoAskFolder => 'Choose its Panopto folder';

  @override
  String get panoptoFolder => 'Panopto folder';

  @override
  String get panoptoFolderAuto => 'Found by the course number at the next look';

  @override
  String get panoptoFolderNone => 'None: this course isn\'t looked for';

  @override
  String get panoptoFolderChange => 'Change';

  @override
  String get panoptoFolderSearch => 'Course number or name';

  @override
  String get panoptoFolderLink => 'Or paste the folder\'s link from Panopto';

  @override
  String get panoptoFolderLinkInvalid => 'That isn\'t a Panopto folder link.';

  @override
  String get panoptoFolderNotFound => 'No folder found.';

  @override
  String get panoptoFolderAutoOption => 'Find it by the course number';

  @override
  String get panoptoFolderNoneOption => 'No folder';

  @override
  String panoptoGroupQuestion(String meeting) {
    return '$meeting: several groups are recorded at this time. Whose recordings are yours?';
  }

  @override
  String panoptoGroupOption(String group) {
    return 'Group $group';
  }

  @override
  String get panoptoHintLinks => 'Suggested by the links you pasted';

  @override
  String get panoptoHintRoom => 'Suggested by the room';

  @override
  String panoptoGroupChosen(String meeting, String group) {
    return '$meeting: group $group';
  }

  @override
  String get panoptoLookCourse => 'Look now';

  @override
  String get panoptoFoundMark => 'Found in Panopto';

  @override
  String get panoptoAskFindTitle => 'Let Panopto find it?';

  @override
  String get panoptoAskFindBody =>
      'You removed the link. LecCheck can fill in this class\'s recording from Panopto, or leave it empty.';

  @override
  String get panoptoFindHere => 'Find in Panopto';

  @override
  String get panoptoNotSetUpTitle => 'Panopto isn\'t set up yet';

  @override
  String get panoptoNotSetUpBody =>
      'LecCheck can find each class\'s recording in your university\'s Panopto and fill in its link. Setting it up takes about 3 minutes, once, on one device.';

  @override
  String panoptoNotHereTitle(String device) {
    return 'Panopto is set up on $device';
  }

  @override
  String get panoptoExpiredTitle => 'Panopto\'s sign-in expired';

  @override
  String get panoptoFoundHere => 'Found this class\'s recording in Panopto';

  @override
  String get panoptoLinkMatches =>
      'Your link is this class\'s recording in Panopto';

  @override
  String get panoptoReplaceTitle => 'Replace your link?';

  @override
  String panoptoReplaceBody(String name) {
    return 'Panopto has another recording for this class: $name.';
  }

  @override
  String get panoptoKeepMine => 'Keep mine';

  @override
  String get panoptoReplace => 'Replace';

  @override
  String get panoptoWhichGroupTitle => 'Which group are you in?';

  @override
  String get panoptoNothingTitle => 'No recording for this class';

  @override
  String get panoptoWhyNotOver => 'The class isn\'t over yet.';

  @override
  String get panoptoWhyProcessing =>
      'Its recording is still being recorded or processed. Try again later.';

  @override
  String get panoptoWhyNoRecording =>
      'Nothing of this course was recorded at its time.';

  @override
  String get panoptoWhyOtherGroup =>
      'Only another group\'s recording is at its time. You can change the group on the course page.';

  @override
  String get panoptoWhyOtherType =>
      'Only a recording of another kind (like a practice instead of a lecture) is at its time.';

  @override
  String get panoptoWhyUsedElsewhere =>
      'The recording at its time fits another class better.';

  @override
  String get panoptoWhyCanceled => 'The class is canceled.';

  @override
  String get panoptoWhyNotRecorded =>
      'This meeting is set as never recorded. You can change that when you edit the course.';

  @override
  String get panoptoWhyNoFolder =>
      'The course has no Panopto folder. Choose one on the course page.';

  @override
  String get panoptoPickRecording => 'Pick a recording';

  @override
  String panoptoPickTitle(String date) {
    return 'Recordings on $date';
  }

  @override
  String get panoptoGroupChange => 'Change';

  @override
  String get panoptoGroupChoose => 'Choose group';

  @override
  String panoptoGroupTitle(String meeting) {
    return '$meeting: whose recordings are yours?';
  }

  @override
  String get panoptoGroupOnlyOne => 'Only one group is recorded at its times.';

  @override
  String get panoptoGroupNoneFound => 'No group names in its recordings.';

  @override
  String get panoptoGroupNone => 'No group';

  @override
  String get panoptoLeaveEmpty => 'Leave empty';

  @override
  String get panoptoFindIt => 'Let Panopto find it';

  @override
  String get panoptoAskFoundTitle => 'Was it the wrong recording?';

  @override
  String get panoptoAskFoundBody =>
      'You removed the link Panopto found. If it was wrong, LecCheck won\'t fill this class again; you can still paste a link.';

  @override
  String get panoptoRemoveIt => 'Yes, remove it';

  @override
  String get panoptoPutBack => 'Put it back';

  @override
  String get panoptoIntroTitle => 'Recordings from Panopto';

  @override
  String get panoptoIntroSetUp => 'Set it up';

  @override
  String get panoptoIntroLater => 'Later';

  @override
  String get newerDataTitle => 'Update LecCheck to open your data';

  @override
  String newerDataBody(String version) {
    return 'Your data was last opened by a newer LecCheck than this one ($version). It\'s safe, and nothing in it was changed: update LecCheck and it opens as you left it.';
  }

  @override
  String get newerDataAltStore => 'Update LecCheck in AltStore or SideStore.';

  @override
  String get newerDataNotFound =>
      'No newer LecCheck was found. Install the newest one from the download page.';

  @override
  String get newerDataDownloadPage => 'Download page';

  @override
  String get recoveryTitle => 'LecCheck can\'t open your data';

  @override
  String get recoveryDamaged =>
      'The file with your data on this device is damaged. Whatever you choose here, the damaged file is kept.';

  @override
  String get recoveryFailed =>
      'Something stopped LecCheck from opening your data. If this device is low on space, free some and try again. Your data is still here.';

  @override
  String get recoveryCanRepair =>
      'Everything in it can still be read, so LecCheck can repair it without losing anything.';

  @override
  String recoveryHasBackup(String when) {
    return 'You can go back to the automatic backup from $when. Changes made after it may be missing.';
  }

  @override
  String get recoveryAccount =>
      'What you synced to your account comes back too.';

  @override
  String get recoveryBeforeUpdate =>
      'LecCheck can go back to your data as it was before the update.';

  @override
  String get recoveryRestoreBeforeUpdate =>
      'Restore the data from before the update';

  @override
  String get recoveryRepair => 'Repair';

  @override
  String get recoveryRestore => 'Restore the backup';

  @override
  String get recoveryTryAgain => 'Try again';

  @override
  String get recoveryOtherBackups => 'Choose a backup';

  @override
  String get recoveryStartEmpty => 'Start without a backup';

  @override
  String get recoveryStartEmptyTitle => 'Start without a backup?';

  @override
  String get recoveryStartEmptyBody =>
      'LecCheck starts empty on this device. The old file and the automatic backups are kept.';

  @override
  String get recoverySaveCopy => 'Save a copy of the file';

  @override
  String get recoveryDidNotWork =>
      'That didn\'t work. Close LecCheck, open it and try again.';

  @override
  String get welcomeBackups => 'This device has automatic backups';

  @override
  String get welcomeRestoreBackup => 'Restore a backup';
}
