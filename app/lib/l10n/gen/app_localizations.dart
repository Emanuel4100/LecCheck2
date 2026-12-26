import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_he.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('he'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'LecCheck'**
  String get appTitle;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @stepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String stepOf(int step, int total);

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @optional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get optional;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tomorrow;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @navToday.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navToday;

  /// No description provided for @navWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get navWeek;

  /// No description provided for @navCourses.
  ///
  /// In en, this message translates to:
  /// **'Courses'**
  String get navCourses;

  /// No description provided for @navStats.
  ///
  /// In en, this message translates to:
  /// **'Stats'**
  String get navStats;

  /// No description provided for @typeLecture.
  ///
  /// In en, this message translates to:
  /// **'Lecture'**
  String get typeLecture;

  /// No description provided for @typePractice.
  ///
  /// In en, this message translates to:
  /// **'Practice'**
  String get typePractice;

  /// No description provided for @typeLab.
  ///
  /// In en, this message translates to:
  /// **'Lab'**
  String get typeLab;

  /// No description provided for @typeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get typeOther;

  /// No description provided for @statusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get statusPending;

  /// No description provided for @statusAttended.
  ///
  /// In en, this message translates to:
  /// **'Attended'**
  String get statusAttended;

  /// No description provided for @statusWatched.
  ///
  /// In en, this message translates to:
  /// **'Watched recording'**
  String get statusWatched;

  /// No description provided for @statusSummary.
  ///
  /// In en, this message translates to:
  /// **'Read the summary'**
  String get statusSummary;

  /// No description provided for @statusMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get statusMissed;

  /// No description provided for @statusSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get statusSkipped;

  /// No description provided for @statusCanceled.
  ///
  /// In en, this message translates to:
  /// **'Canceled'**
  String get statusCanceled;

  /// No description provided for @statusCanceledHoliday.
  ///
  /// In en, this message translates to:
  /// **'No class'**
  String get statusCanceledHoliday;

  /// No description provided for @markAttended.
  ///
  /// In en, this message translates to:
  /// **'Attended'**
  String get markAttended;

  /// No description provided for @markMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get markMissed;

  /// No description provided for @markWatched.
  ///
  /// In en, this message translates to:
  /// **'Watched'**
  String get markWatched;

  /// No description provided for @markSummary.
  ///
  /// In en, this message translates to:
  /// **'Read summary'**
  String get markSummary;

  /// No description provided for @markSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get markSkipped;

  /// No description provided for @markCanceled.
  ///
  /// In en, this message translates to:
  /// **'Canceled'**
  String get markCanceled;

  /// No description provided for @clearStatus.
  ///
  /// In en, this message translates to:
  /// **'Clear status'**
  String get clearStatus;

  /// No description provided for @clearText.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearText;

  /// No description provided for @markedAs.
  ///
  /// In en, this message translates to:
  /// **'Marked as {status}'**
  String markedAs(String status);

  /// No description provided for @markedManyAs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 session marked {status}} other{{count} sessions marked {status}}}'**
  String markedManyAs(int count, String status);

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to LecCheck'**
  String get welcomeTitle;

  /// No description provided for @welcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Mark every lecture, practice and lab you attend, and see your semester at a glance.'**
  String get welcomeSubtitle;

  /// No description provided for @continueAsGuest.
  ///
  /// In en, this message translates to:
  /// **'Continue without an account'**
  String get continueAsGuest;

  /// No description provided for @guestNote.
  ///
  /// In en, this message translates to:
  /// **'Everything stays on this device. You can sign in later to sync.'**
  String get guestNote;

  /// No description provided for @signInWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Google'**
  String get signInWithGoogle;

  /// No description provided for @signInSoon.
  ///
  /// In en, this message translates to:
  /// **'Sync arrives in an upcoming update.'**
  String get signInSoon;

  /// No description provided for @semesterSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up your semester'**
  String get semesterSetupTitle;

  /// No description provided for @semesterSetupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You can change all of this later in Settings.'**
  String get semesterSetupSubtitle;

  /// No description provided for @setupChoiceTitle.
  ///
  /// In en, this message translates to:
  /// **'How do you want to add your courses?'**
  String get setupChoiceTitle;

  /// No description provided for @setupChoiceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You can add more and change anything later.'**
  String get setupChoiceSubtitle;

  /// No description provided for @setupChoiceImport.
  ///
  /// In en, this message translates to:
  /// **'Import from a screenshot'**
  String get setupChoiceImport;

  /// No description provided for @setupChoiceImportBody.
  ///
  /// In en, this message translates to:
  /// **'A chatbot you already use reads your timetable, and you check the result here. About 3 minutes.'**
  String get setupChoiceImportBody;

  /// No description provided for @setupChoiceRecommended.
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get setupChoiceRecommended;

  /// No description provided for @setupChoiceManual.
  ///
  /// In en, this message translates to:
  /// **'Add them myself'**
  String get setupChoiceManual;

  /// No description provided for @setupChoiceManualBody.
  ///
  /// In en, this message translates to:
  /// **'Set up the semester, then add each course and when it meets.'**
  String get setupChoiceManualBody;

  /// No description provided for @builderTitle.
  ///
  /// In en, this message translates to:
  /// **'Add your courses'**
  String get builderTitle;

  /// No description provided for @builderStep.
  ///
  /// In en, this message translates to:
  /// **'Course {course} · step {step} of {total}'**
  String builderStep(int course, int step, int total);

  /// No description provided for @builderNameTitle.
  ///
  /// In en, this message translates to:
  /// **'What\'s the course called?'**
  String get builderNameTitle;

  /// No description provided for @builderNameHint.
  ///
  /// In en, this message translates to:
  /// **'For example, Calculus 1'**
  String get builderNameHint;

  /// No description provided for @builderCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'What\'s the course number of {name}?'**
  String builderCodeTitle(String name);

  /// No description provided for @builderCodeBody.
  ///
  /// In en, this message translates to:
  /// **'LecCheck finds the course\'s Panopto recordings by it. Don\'t know it? Skip: you can add it later.'**
  String get builderCodeBody;

  /// No description provided for @builderLecturesTitle.
  ///
  /// In en, this message translates to:
  /// **'When are its lectures?'**
  String get builderLecturesTitle;

  /// No description provided for @builderPracticesTitle.
  ///
  /// In en, this message translates to:
  /// **'Does it have practices?'**
  String get builderPracticesTitle;

  /// No description provided for @builderLabsTitle.
  ///
  /// In en, this message translates to:
  /// **'And labs?'**
  String get builderLabsTitle;

  /// No description provided for @builderMeetingsBody.
  ///
  /// In en, this message translates to:
  /// **'Choose the days and the hours. Several days at the same hours? Choose them all. None? Skip.'**
  String get builderMeetingsBody;

  /// No description provided for @builderDaysMissing.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one day'**
  String get builderDaysMissing;

  /// No description provided for @builderTimeMissing.
  ///
  /// In en, this message translates to:
  /// **'Choose a time'**
  String get builderTimeMissing;

  /// No description provided for @builderAddTime.
  ///
  /// In en, this message translates to:
  /// **'Add a time'**
  String get builderAddTime;

  /// No description provided for @builderAnotherTime.
  ///
  /// In en, this message translates to:
  /// **'Another time'**
  String get builderAnotherTime;

  /// No description provided for @builderYourWeek.
  ///
  /// In en, this message translates to:
  /// **'Your week so far'**
  String get builderYourWeek;

  /// No description provided for @builderDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} is in your timetable'**
  String builderDoneTitle(String name);

  /// No description provided for @builderDoneBody.
  ///
  /// In en, this message translates to:
  /// **'Add your next course, or finish here: you can always add more from Courses.'**
  String get builderDoneBody;

  /// No description provided for @builderAnother.
  ///
  /// In en, this message translates to:
  /// **'Add another course'**
  String get builderAnother;

  /// No description provided for @builderFinish.
  ///
  /// In en, this message translates to:
  /// **'That\'s all'**
  String get builderFinish;

  /// No description provided for @builderEditDetails.
  ///
  /// In en, this message translates to:
  /// **'Edit details'**
  String get builderEditDetails;

  /// No description provided for @semesterName.
  ///
  /// In en, this message translates to:
  /// **'Semester name'**
  String get semesterName;

  /// No description provided for @semesterNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a semester name'**
  String get semesterNameRequired;

  /// No description provided for @semesterDefaultName.
  ///
  /// In en, this message translates to:
  /// **'Semester A'**
  String get semesterDefaultName;

  /// No description provided for @startDate.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get startDate;

  /// No description provided for @endDate.
  ///
  /// In en, this message translates to:
  /// **'End date'**
  String get endDate;

  /// No description provided for @weekStartsOn.
  ///
  /// In en, this message translates to:
  /// **'Week starts on'**
  String get weekStartsOn;

  /// No description provided for @semesterDatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Change the semester\'s dates?'**
  String get semesterDatesTitle;

  /// No description provided for @semesterDatesBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 marked session is outside the new dates and will be hidden.} other{{count} marked sessions are outside the new dates and will be hidden.}} Changing the dates back shows them again.'**
  String semesterDatesBody(int count);

  /// No description provided for @visibleDays.
  ///
  /// In en, this message translates to:
  /// **'Days shown in the week view'**
  String get visibleDays;

  /// No description provided for @semesterLength.
  ///
  /// In en, this message translates to:
  /// **'{weeks, plural, =1{1 week} other{{weeks} weeks}}'**
  String semesterLength(int weeks);

  /// No description provided for @dateRangeError.
  ///
  /// In en, this message translates to:
  /// **'The end date must be after the start date.'**
  String get dateRangeError;

  /// No description provided for @createSemester.
  ///
  /// In en, this message translates to:
  /// **'Create semester'**
  String get createSemester;

  /// No description provided for @addFirstCoursesTitle.
  ///
  /// In en, this message translates to:
  /// **'Add your courses'**
  String get addFirstCoursesTitle;

  /// No description provided for @addFirstCoursesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add each course with its weekly lectures, practices and labs.'**
  String get addFirstCoursesSubtitle;

  /// No description provided for @finishSetup.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get finishSetup;

  /// No description provided for @weekOfTotal.
  ///
  /// In en, this message translates to:
  /// **'Week {week} of {total}'**
  String weekOfTotal(int week, int total);

  /// No description provided for @weekNumber.
  ///
  /// In en, this message translates to:
  /// **'Week {week}'**
  String weekNumber(int week);

  /// No description provided for @beforeSemester.
  ///
  /// In en, this message translates to:
  /// **'Semester starts {date}'**
  String beforeSemester(String date);

  /// No description provided for @afterSemester.
  ///
  /// In en, this message translates to:
  /// **'Semester ended'**
  String get afterSemester;

  /// No description provided for @nowLabel.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get nowLabel;

  /// No description provided for @nextLabel.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get nextLabel;

  /// No description provided for @startsIn.
  ///
  /// In en, this message translates to:
  /// **'Starts in {duration}'**
  String startsIn(String duration);

  /// No description provided for @endsIn.
  ///
  /// In en, this message translates to:
  /// **'Ends in {duration}'**
  String endsIn(String duration);

  /// No description provided for @durationDays.
  ///
  /// In en, this message translates to:
  /// **'{days}d'**
  String durationDays(int days);

  /// No description provided for @durationDaysHours.
  ///
  /// In en, this message translates to:
  /// **'{days}d {hours}h'**
  String durationDaysHours(int days, int hours);

  /// No description provided for @durationHours.
  ///
  /// In en, this message translates to:
  /// **'{hours}h'**
  String durationHours(int hours);

  /// No description provided for @durationMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m'**
  String durationMinutes(int minutes);

  /// No description provided for @durationHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m'**
  String durationHoursMinutes(int hours, int minutes);

  /// No description provided for @noClassesToday.
  ///
  /// In en, this message translates to:
  /// **'No classes today'**
  String get noClassesToday;

  /// No description provided for @widgetStale.
  ///
  /// In en, this message translates to:
  /// **'Open LecCheck to see today\'s classes'**
  String get widgetStale;

  /// No description provided for @noUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Nothing scheduled ahead'**
  String get noUpcoming;

  /// No description provided for @needsMarking.
  ///
  /// In en, this message translates to:
  /// **'Needs marking'**
  String get needsMarking;

  /// No description provided for @needsMarkingCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 session} other{{count} sessions}}'**
  String needsMarkingCount(int count);

  /// No description provided for @allCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'You\'re all caught up'**
  String get allCaughtUp;

  /// No description provided for @allCaughtUpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Every past session has a status.'**
  String get allCaughtUpSubtitle;

  /// No description provided for @markAllAttended.
  ///
  /// In en, this message translates to:
  /// **'Mark all attended'**
  String get markAllAttended;

  /// No description provided for @allCourses.
  ///
  /// In en, this message translates to:
  /// **'All courses'**
  String get allCourses;

  /// No description provided for @markAllConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Mark 1 class as attended?} other{Mark {count} classes as attended?}}'**
  String markAllConfirmTitle(int count);

  /// No description provided for @markAllConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Every class waiting under Needs marking, in all your courses, will be marked Attended. You can undo right after.'**
  String get markAllConfirmBody;

  /// No description provided for @earlyAttendedTitle.
  ///
  /// In en, this message translates to:
  /// **'This class hasn\'t started yet'**
  String get earlyAttendedTitle;

  /// Asked before marking Attended a class that hasn't started. when: today, tomorrow or other (then date is the weekday and date).
  ///
  /// In en, this message translates to:
  /// **'{when, select, today{It starts today at {time}.} tomorrow{It starts tomorrow at {time}.} other{It starts on {date} at {time}.}} Mark it as attended anyway?'**
  String earlyAttendedBody(String when, String date, String time);

  /// No description provided for @earlyAttendedConfirm.
  ///
  /// In en, this message translates to:
  /// **'Mark attended'**
  String get earlyAttendedConfirm;

  /// No description provided for @markAllConfirmCourseBody.
  ///
  /// In en, this message translates to:
  /// **'Every {course} class waiting under Needs marking will be marked Attended. You can undo right after.'**
  String markAllConfirmCourseBody(String course);

  /// No description provided for @pastClassesTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 class already happened} other{{count} classes already happened}}'**
  String pastClassesTitle(int count);

  /// No description provided for @pastClassesBody.
  ///
  /// In en, this message translates to:
  /// **'They happened before you added your courses to LecCheck. What should happen with them?'**
  String get pastClassesBody;

  /// No description provided for @pastClassesBodyCourse.
  ///
  /// In en, this message translates to:
  /// **'They happened before you added {course} to LecCheck. What should happen with them?'**
  String pastClassesBodyCourse(String course);

  /// No description provided for @pastClassesGoThrough.
  ///
  /// In en, this message translates to:
  /// **'Go through them'**
  String get pastClassesGoThrough;

  /// No description provided for @pastClassesLater.
  ///
  /// In en, this message translates to:
  /// **'Leave them for now'**
  String get pastClassesLater;

  /// No description provided for @pastReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Classes that happened'**
  String get pastReviewTitle;

  /// No description provided for @pastReviewProgress.
  ///
  /// In en, this message translates to:
  /// **'{n} of {total}'**
  String pastReviewProgress(int n, int total);

  /// No description provided for @pastReviewDone.
  ///
  /// In en, this message translates to:
  /// **'That\'s all of them'**
  String get pastReviewDone;

  /// No description provided for @pastReviewDoneBody.
  ///
  /// In en, this message translates to:
  /// **'Any you skipped are still under Needs marking on Home.'**
  String get pastReviewDoneBody;

  /// No description provided for @getStartedTitle.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get getStartedTitle;

  /// No description provided for @getStartedProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done'**
  String getStartedProgress(int done, int total);

  /// No description provided for @getStartedCourses.
  ///
  /// In en, this message translates to:
  /// **'Add your courses'**
  String get getStartedCourses;

  /// No description provided for @getStartedPanopto.
  ///
  /// In en, this message translates to:
  /// **'Find class recordings'**
  String get getStartedPanopto;

  /// No description provided for @getStartedPanoptoSub.
  ///
  /// In en, this message translates to:
  /// **'Each class\'s Panopto link, added by itself'**
  String get getStartedPanoptoSub;

  /// No description provided for @getStartedReminders.
  ///
  /// In en, this message translates to:
  /// **'Turn on reminders'**
  String get getStartedReminders;

  /// No description provided for @getStartedRemindersSub.
  ///
  /// In en, this message translates to:
  /// **'Before class, and to mark it after'**
  String get getStartedRemindersSub;

  /// No description provided for @getStartedSync.
  ///
  /// In en, this message translates to:
  /// **'Sync your devices'**
  String get getStartedSync;

  /// No description provided for @getStartedSyncSub.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Google to back up and use LecCheck on all your devices'**
  String get getStartedSyncSub;

  /// No description provided for @panoptoIntroBody.
  ///
  /// In en, this message translates to:
  /// **'Does your university record classes in Panopto? LecCheck can add each class\'s recording link by itself, soon after the class.'**
  String get panoptoIntroBody;

  /// No description provided for @panoptoIntroHow.
  ///
  /// In en, this message translates to:
  /// **'To set it up, you make a key in Panopto that lets LecCheck see your courses\' recordings. It takes about 3 minutes, once, and is easiest on a computer.'**
  String get panoptoIntroHow;

  /// No description provided for @panoptoIntroExperimental.
  ///
  /// In en, this message translates to:
  /// **'It\'s experimental: check the links it finds.'**
  String get panoptoIntroExperimental;

  /// No description provided for @panoptoIntroNo.
  ///
  /// In en, this message translates to:
  /// **'My university doesn\'t use it'**
  String get panoptoIntroNo;

  /// No description provided for @tipGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get tipGotIt;

  /// No description provided for @tipToday.
  ///
  /// In en, this message translates to:
  /// **'How was class? Swipe it right if you went, left if you missed it, or use its buttons.'**
  String get tipToday;

  /// No description provided for @tipTodayDesktop.
  ///
  /// In en, this message translates to:
  /// **'How was class? Click its check button if you went, or right-click it for the other answers.'**
  String get tipTodayDesktop;

  /// No description provided for @tipWeek.
  ///
  /// In en, this message translates to:
  /// **'Tap an empty spot to add a class there. Swipe for other weeks, pinch to zoom.'**
  String get tipWeek;

  /// No description provided for @tipWeekDesktop.
  ///
  /// In en, this message translates to:
  /// **'Click an empty spot, or drag out a time, to add a class there. Drag a class to move it.'**
  String get tipWeekDesktop;

  /// No description provided for @tipCourses.
  ///
  /// In en, this message translates to:
  /// **'Tap a course for its classes and how you\'re doing. Edit it to add an attendance requirement, the lecturer or links.'**
  String get tipCourses;

  /// No description provided for @tipStats.
  ///
  /// In en, this message translates to:
  /// **'How you\'re doing in each course. Give a course an attendance requirement (edit it, then Attendance requirement) to see how close you are.'**
  String get tipStats;

  /// No description provided for @showTips.
  ///
  /// In en, this message translates to:
  /// **'Show the tips again'**
  String get showTips;

  /// No description provided for @showTipsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A short tip on each screen, the next time you open it'**
  String get showTipsSubtitle;

  /// No description provided for @todaySchedule.
  ///
  /// In en, this message translates to:
  /// **'Today\'s schedule'**
  String get todaySchedule;

  /// No description provided for @comingUp.
  ///
  /// In en, this message translates to:
  /// **'Coming up'**
  String get comingUp;

  /// No description provided for @allSessions.
  ///
  /// In en, this message translates to:
  /// **'All sessions'**
  String get allSessions;

  /// No description provided for @allClasses.
  ///
  /// In en, this message translates to:
  /// **'All classes'**
  String get allClasses;

  /// No description provided for @nextClass.
  ///
  /// In en, this message translates to:
  /// **'Next class'**
  String get nextClass;

  /// No description provided for @noClassesFound.
  ///
  /// In en, this message translates to:
  /// **'No classes found'**
  String get noClassesFound;

  /// No description provided for @courseNothingMarked.
  ///
  /// In en, this message translates to:
  /// **'No classes marked yet'**
  String get courseNothingMarked;

  /// No description provided for @showAllCount.
  ///
  /// In en, this message translates to:
  /// **'Show all {count}'**
  String showAllCount(int count);

  /// No description provided for @swipeHint.
  ///
  /// In en, this message translates to:
  /// **'Swipe right for attended, left for missed'**
  String get swipeHint;

  /// No description provided for @openLink.
  ///
  /// In en, this message translates to:
  /// **'Open link'**
  String get openLink;

  /// No description provided for @noSemesterTitle.
  ///
  /// In en, this message translates to:
  /// **'No semester yet'**
  String get noSemesterTitle;

  /// No description provided for @noSemesterBody.
  ///
  /// In en, this message translates to:
  /// **'Create a semester to start tracking.'**
  String get noSemesterBody;

  /// No description provided for @addCourseFirst.
  ///
  /// In en, this message translates to:
  /// **'Add your courses to see your schedule here.'**
  String get addCourseFirst;

  /// No description provided for @goToToday.
  ///
  /// In en, this message translates to:
  /// **'Go to today'**
  String get goToToday;

  /// No description provided for @jumpToDate.
  ///
  /// In en, this message translates to:
  /// **'Jump to date'**
  String get jumpToDate;

  /// No description provided for @dayOptions.
  ///
  /// In en, this message translates to:
  /// **'Day options'**
  String get dayOptions;

  /// No description provided for @markNoClassDay.
  ///
  /// In en, this message translates to:
  /// **'No class this day'**
  String get markNoClassDay;

  /// No description provided for @markNoClassDaySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Cancels every session on this day. You can undo it any time.'**
  String get markNoClassDaySubtitle;

  /// No description provided for @restoreDay.
  ///
  /// In en, this message translates to:
  /// **'Restore classes'**
  String get restoreDay;

  /// No description provided for @cancelAllClasses.
  ///
  /// In en, this message translates to:
  /// **'Cancel all classes'**
  String get cancelAllClasses;

  /// No description provided for @cancelAllClassesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Or mark only this day\'s classes canceled, without making it a day off. Classes added to it later aren\'t canceled.'**
  String get cancelAllClassesSubtitle;

  /// No description provided for @allClassesCanceled.
  ///
  /// In en, this message translates to:
  /// **'All classes canceled'**
  String get allClassesCanceled;

  /// No description provided for @noClassReason.
  ///
  /// In en, this message translates to:
  /// **'Reason (optional)'**
  String get noClassReason;

  /// No description provided for @noClassReasonHint.
  ///
  /// In en, this message translates to:
  /// **'Holiday, strike, exam day…'**
  String get noClassReasonHint;

  /// No description provided for @coursesTitle.
  ///
  /// In en, this message translates to:
  /// **'Courses'**
  String get coursesTitle;

  /// No description provided for @addCourse.
  ///
  /// In en, this message translates to:
  /// **'Add course'**
  String get addCourse;

  /// No description provided for @addOneTimeSession.
  ///
  /// In en, this message translates to:
  /// **'Add one-time session'**
  String get addOneTimeSession;

  /// No description provided for @noCoursesYet.
  ///
  /// In en, this message translates to:
  /// **'No courses yet'**
  String get noCoursesYet;

  /// No description provided for @noCoursesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add your first course with its weekly meetings.'**
  String get noCoursesSubtitle;

  /// No description provided for @nextSession.
  ///
  /// In en, this message translates to:
  /// **'Next: {when}'**
  String nextSession(String when);

  /// No description provided for @noUpcomingSessions.
  ///
  /// In en, this message translates to:
  /// **'No upcoming sessions'**
  String get noUpcomingSessions;

  /// No description provided for @attendancePercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}% attended'**
  String attendancePercent(int percent);

  /// No description provided for @canMissMore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Can\'t miss any more} =1{Can miss 1 more} other{Can miss {count} more}}'**
  String canMissMore(int count);

  /// No description provided for @requirementAtRisk.
  ///
  /// In en, this message translates to:
  /// **'Must attend all remaining'**
  String get requirementAtRisk;

  /// No description provided for @requirementFailed.
  ///
  /// In en, this message translates to:
  /// **'Requirement can\'t be met'**
  String get requirementFailed;

  /// No description provided for @requirementMet.
  ///
  /// In en, this message translates to:
  /// **'Requirement met'**
  String get requirementMet;

  /// No description provided for @sessionsHistory.
  ///
  /// In en, this message translates to:
  /// **'Sessions'**
  String get sessionsHistory;

  /// No description provided for @courseNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get courseNotes;

  /// No description provided for @courseLinks.
  ///
  /// In en, this message translates to:
  /// **'Links'**
  String get courseLinks;

  /// No description provided for @courseWebsite.
  ///
  /// In en, this message translates to:
  /// **'Course website'**
  String get courseWebsite;

  /// No description provided for @lecturer.
  ///
  /// In en, this message translates to:
  /// **'Lecturer'**
  String get lecturer;

  /// No description provided for @contactsSection.
  ///
  /// In en, this message translates to:
  /// **'Contacts'**
  String get contactsSection;

  /// No description provided for @contactsHint.
  ///
  /// In en, this message translates to:
  /// **'Lecturers and teaching assistants, with their email.'**
  String get contactsHint;

  /// No description provided for @contactName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get contactName;

  /// No description provided for @contactEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get contactEmail;

  /// No description provided for @contactEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Check this address'**
  String get contactEmailInvalid;

  /// No description provided for @addContact.
  ///
  /// In en, this message translates to:
  /// **'Add contact'**
  String get addContact;

  /// No description provided for @roleAssistant.
  ///
  /// In en, this message translates to:
  /// **'Teaching assistant'**
  String get roleAssistant;

  /// No description provided for @sendEmail.
  ///
  /// In en, this message translates to:
  /// **'Send email'**
  String get sendEmail;

  /// No description provided for @copyEmail.
  ///
  /// In en, this message translates to:
  /// **'Copy email'**
  String get copyEmail;

  /// No description provided for @emailCopied.
  ///
  /// In en, this message translates to:
  /// **'Email copied'**
  String get emailCopied;

  /// No description provided for @courseCode.
  ///
  /// In en, this message translates to:
  /// **'Course code'**
  String get courseCode;

  /// No description provided for @newCourse.
  ///
  /// In en, this message translates to:
  /// **'New course'**
  String get newCourse;

  /// No description provided for @editCourse.
  ///
  /// In en, this message translates to:
  /// **'Edit course'**
  String get editCourse;

  /// No description provided for @courseName.
  ///
  /// In en, this message translates to:
  /// **'Course name'**
  String get courseName;

  /// No description provided for @shortName.
  ///
  /// In en, this message translates to:
  /// **'Short name'**
  String get shortName;

  /// No description provided for @shortNameHelper.
  ///
  /// In en, this message translates to:
  /// **'Shown in the week view when the full name doesn\'t fit'**
  String get shortNameHelper;

  /// No description provided for @useShortName.
  ///
  /// In en, this message translates to:
  /// **'Use “{name}”'**
  String useShortName(String name);

  /// No description provided for @courseNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a course name'**
  String get courseNameRequired;

  /// No description provided for @courseNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Reading list, exam rules, grading…'**
  String get courseNotesHint;

  /// No description provided for @courseColor.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get courseColor;

  /// No description provided for @extraLinks.
  ///
  /// In en, this message translates to:
  /// **'Links'**
  String get extraLinks;

  /// No description provided for @addLink.
  ///
  /// In en, this message translates to:
  /// **'Add link'**
  String get addLink;

  /// No description provided for @linkTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get linkTitle;

  /// No description provided for @linkUrl.
  ///
  /// In en, this message translates to:
  /// **'URL'**
  String get linkUrl;

  /// No description provided for @meetingsSection.
  ///
  /// In en, this message translates to:
  /// **'Weekly schedule'**
  String get meetingsSection;

  /// No description provided for @addMeeting.
  ///
  /// In en, this message translates to:
  /// **'Add meeting'**
  String get addMeeting;

  /// No description provided for @noMeetingsYet.
  ///
  /// In en, this message translates to:
  /// **'Add the lectures, practices and labs of this course.'**
  String get noMeetingsYet;

  /// No description provided for @noMeetingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Save without meetings?'**
  String get noMeetingsTitle;

  /// No description provided for @noMeetingsBody.
  ///
  /// In en, this message translates to:
  /// **'{name} won\'t show on Home or in Week until it has a lecture, practice or lab.'**
  String noMeetingsBody(String name);

  /// No description provided for @saveAnyway.
  ///
  /// In en, this message translates to:
  /// **'Save anyway'**
  String get saveAnyway;

  /// No description provided for @weekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get weekly;

  /// No description provided for @oneTime.
  ///
  /// In en, this message translates to:
  /// **'One-time'**
  String get oneTime;

  /// No description provided for @everyOtherWeek.
  ///
  /// In en, this message translates to:
  /// **'Every other week'**
  String get everyOtherWeek;

  /// No description provided for @firstWeek.
  ///
  /// In en, this message translates to:
  /// **'First week'**
  String get firstWeek;

  /// No description provided for @secondWeek.
  ///
  /// In en, this message translates to:
  /// **'Second week'**
  String get secondWeek;

  /// No description provided for @weekday.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get weekday;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @meetingNotRecorded.
  ///
  /// In en, this message translates to:
  /// **'Never recorded'**
  String get meetingNotRecorded;

  /// No description provided for @meetingNotRecordedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'LecCheck won\'t look for its recordings in Panopto.'**
  String get meetingNotRecordedSubtitle;

  /// No description provided for @startTime.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get startTime;

  /// No description provided for @endTime.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get endTime;

  /// No description provided for @location.
  ///
  /// In en, this message translates to:
  /// **'Room / location'**
  String get location;

  /// No description provided for @endAfterStartError.
  ///
  /// In en, this message translates to:
  /// **'End time must be after the start time'**
  String get endAfterStartError;

  /// No description provided for @removeMeeting.
  ///
  /// In en, this message translates to:
  /// **'Remove meeting'**
  String get removeMeeting;

  /// No description provided for @removeMeetingTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this meeting?'**
  String get removeMeetingTitle;

  /// No description provided for @removeMeetingBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 of its sessions is marked.} other{{count} of its sessions are marked.}} Ending it this week keeps them in your stats.'**
  String removeMeetingBody(int count);

  /// No description provided for @endThisWeek.
  ///
  /// In en, this message translates to:
  /// **'End it this week'**
  String get endThisWeek;

  /// No description provided for @deleteWithHistory.
  ///
  /// In en, this message translates to:
  /// **'Delete with its history'**
  String get deleteWithHistory;

  /// No description provided for @meetingFrom.
  ///
  /// In en, this message translates to:
  /// **'From {date}'**
  String meetingFrom(String date);

  /// No description provided for @meetingUntil.
  ///
  /// In en, this message translates to:
  /// **'Until {date}'**
  String meetingUntil(String date);

  /// No description provided for @meetingBetween.
  ///
  /// In en, this message translates to:
  /// **'From {from} until {until}'**
  String meetingBetween(String from, String until);

  /// No description provided for @meetingLinks.
  ///
  /// In en, this message translates to:
  /// **'Meeting links'**
  String get meetingLinks;

  /// No description provided for @everyOtherWeekFrom.
  ///
  /// In en, this message translates to:
  /// **'Every other week, from week {week}'**
  String everyOtherWeekFrom(int week);

  /// No description provided for @newMeeting.
  ///
  /// In en, this message translates to:
  /// **'New meeting'**
  String get newMeeting;

  /// No description provided for @editMeeting.
  ///
  /// In en, this message translates to:
  /// **'Edit meeting'**
  String get editMeeting;

  /// No description provided for @repeats.
  ///
  /// In en, this message translates to:
  /// **'Repeats'**
  String get repeats;

  /// No description provided for @meetingDaysHint.
  ///
  /// In en, this message translates to:
  /// **'Pick one or more days'**
  String get meetingDaysHint;

  /// No description provided for @notesAndLinks.
  ///
  /// In en, this message translates to:
  /// **'Notes & links'**
  String get notesAndLinks;

  /// No description provided for @linksCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 link} other{{count} links}}'**
  String linksCount(int count);

  /// No description provided for @chooseCourse.
  ///
  /// In en, this message translates to:
  /// **'Choose a course'**
  String get chooseCourse;

  /// No description provided for @moreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get moreOptions;

  /// No description provided for @addedToCourse.
  ///
  /// In en, this message translates to:
  /// **'Added to {course}'**
  String addedToCourse(String course);

  /// No description provided for @courseCreated.
  ///
  /// In en, this message translates to:
  /// **'{course} created'**
  String courseCreated(String course);

  /// No description provided for @everyWeek.
  ///
  /// In en, this message translates to:
  /// **'Every week'**
  String get everyWeek;

  /// No description provided for @movedThisWeek.
  ///
  /// In en, this message translates to:
  /// **'Moved for this week'**
  String get movedThisWeek;

  /// No description provided for @movedEveryWeek.
  ///
  /// In en, this message translates to:
  /// **'Moved for every week'**
  String get movedEveryWeek;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @previousMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get previousMonth;

  /// No description provided for @nextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get nextMonth;

  /// No description provided for @requirementsSection.
  ///
  /// In en, this message translates to:
  /// **'Attendance requirement'**
  String get requirementsSection;

  /// No description provided for @requirementsHint.
  ///
  /// In en, this message translates to:
  /// **'Set a minimum attendance and LecCheck tells you how many sessions you can still miss.'**
  String get requirementsHint;

  /// No description provided for @addRequirement.
  ///
  /// In en, this message translates to:
  /// **'Add requirement'**
  String get addRequirement;

  /// No description provided for @minAttendance.
  ///
  /// In en, this message translates to:
  /// **'Minimum attendance'**
  String get minAttendance;

  /// No description provided for @appliesTo.
  ///
  /// In en, this message translates to:
  /// **'Applies to'**
  String get appliesTo;

  /// No description provided for @allTypes.
  ///
  /// In en, this message translates to:
  /// **'All sessions'**
  String get allTypes;

  /// No description provided for @recordingsCount.
  ///
  /// In en, this message translates to:
  /// **'Watched recordings and read summaries count as attended'**
  String get recordingsCount;

  /// No description provided for @discardChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get discardChangesTitle;

  /// No description provided for @discardChangesBody.
  ///
  /// In en, this message translates to:
  /// **'Your edits to this course haven\'t been saved.'**
  String get discardChangesBody;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @keepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get keepEditing;

  /// No description provided for @deleteCourseTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this course?'**
  String get deleteCourseTitle;

  /// No description provided for @deleteCourseBody.
  ///
  /// In en, this message translates to:
  /// **'Its meetings and all marked sessions will be removed. You can undo right after.'**
  String get deleteCourseBody;

  /// No description provided for @courseDeleted.
  ///
  /// In en, this message translates to:
  /// **'Course deleted'**
  String get courseDeleted;

  /// No description provided for @applyChangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Apply this change to'**
  String get applyChangeTitle;

  /// No description provided for @applyAllWeeks.
  ///
  /// In en, this message translates to:
  /// **'All weeks'**
  String get applyAllWeeks;

  /// No description provided for @applyFromThisWeek.
  ///
  /// In en, this message translates to:
  /// **'From this week on'**
  String get applyFromThisWeek;

  /// No description provided for @sessionDetails.
  ///
  /// In en, this message translates to:
  /// **'Session'**
  String get sessionDetails;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @sessionSubject.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get sessionSubject;

  /// No description provided for @sessionSubjectHint.
  ///
  /// In en, this message translates to:
  /// **'What was it about? e.g. Chapter 3'**
  String get sessionSubjectHint;

  /// No description provided for @sessionNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes for this session'**
  String get sessionNotes;

  /// No description provided for @sessionNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Topics, homework, reminders…'**
  String get sessionNotesHint;

  /// No description provided for @recordingLink.
  ///
  /// In en, this message translates to:
  /// **'Recording link'**
  String get recordingLink;

  /// No description provided for @addRecordingLink.
  ///
  /// In en, this message translates to:
  /// **'Add recording link'**
  String get addRecordingLink;

  /// No description provided for @thisWeekOnly.
  ///
  /// In en, this message translates to:
  /// **'This week only'**
  String get thisWeekOnly;

  /// No description provided for @moveSession.
  ///
  /// In en, this message translates to:
  /// **'Change date, time or room'**
  String get moveSession;

  /// No description provided for @resetChanges.
  ///
  /// In en, this message translates to:
  /// **'Undo changes for this week'**
  String get resetChanges;

  /// No description provided for @movedLabel.
  ///
  /// In en, this message translates to:
  /// **'Changed this week'**
  String get movedLabel;

  /// No description provided for @countsTowardAttendance.
  ///
  /// In en, this message translates to:
  /// **'Counts toward attendance'**
  String get countsTowardAttendance;

  /// No description provided for @countsTowardAttendanceOff.
  ///
  /// In en, this message translates to:
  /// **'Left out of your percentage, streak and requirements'**
  String get countsTowardAttendanceOff;

  /// No description provided for @notCountedLabel.
  ///
  /// In en, this message translates to:
  /// **'Doesn\'t count toward attendance'**
  String get notCountedLabel;

  /// No description provided for @hasRecordingLink.
  ///
  /// In en, this message translates to:
  /// **'Has a recording link'**
  String get hasRecordingLink;

  /// No description provided for @hasNote.
  ///
  /// In en, this message translates to:
  /// **'Has a note'**
  String get hasNote;

  /// No description provided for @filterHasRecording.
  ///
  /// In en, this message translates to:
  /// **'Has recording'**
  String get filterHasRecording;

  /// No description provided for @filterHasNote.
  ///
  /// In en, this message translates to:
  /// **'Has note'**
  String get filterHasNote;

  /// No description provided for @sortNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get sortNewest;

  /// No description provided for @sortOldest.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get sortOldest;

  /// No description provided for @sortCourse.
  ///
  /// In en, this message translates to:
  /// **'By course'**
  String get sortCourse;

  /// No description provided for @sortRecordingsFirst.
  ///
  /// In en, this message translates to:
  /// **'Recordings first'**
  String get sortRecordingsFirst;

  /// No description provided for @canceledByHolidayHint.
  ///
  /// In en, this message translates to:
  /// **'Canceled because of a no-class day'**
  String get canceledByHolidayHint;

  /// No description provided for @canceledForHoliday.
  ///
  /// In en, this message translates to:
  /// **'No class: {name}'**
  String canceledForHoliday(String name);

  /// No description provided for @removeOneTime.
  ///
  /// In en, this message translates to:
  /// **'Remove this one-time session'**
  String get removeOneTime;

  /// No description provided for @statsTitle.
  ///
  /// In en, this message translates to:
  /// **'Stats'**
  String get statsTitle;

  /// No description provided for @attendance.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get attendance;

  /// No description provided for @attendanceHow.
  ///
  /// In en, this message translates to:
  /// **'How it\'s counted'**
  String get attendanceHow;

  /// No description provided for @attendanceExplained.
  ///
  /// In en, this message translates to:
  /// **'Attended counts only the sessions you were in. With recordings also counts the ones you watched as a recording or read the summary of. Both are out of the sessions you attended, caught up on or missed: skipped and canceled sessions, and ones you haven\'t marked yet, don\'t count. Each course\'s attendance requirement decides for itself whether recordings count.'**
  String get attendanceExplained;

  /// No description provided for @statsThisSemester.
  ///
  /// In en, this message translates to:
  /// **'This semester'**
  String get statsThisSemester;

  /// No description provided for @attendedOfTotal.
  ///
  /// In en, this message translates to:
  /// **'Attended {count} of {total}'**
  String attendedOfTotal(int count, int total);

  /// No description provided for @withRecordingsOfTotal.
  ///
  /// In en, this message translates to:
  /// **'With recordings {count} of {total} · {percent}%'**
  String withRecordingsOfTotal(int count, int total, int percent);

  /// No description provided for @statsNotMarked.
  ///
  /// In en, this message translates to:
  /// **'Not marked'**
  String get statsNotMarked;

  /// No description provided for @statsToCome.
  ///
  /// In en, this message translates to:
  /// **'Still to come'**
  String get statsToCome;

  /// No description provided for @recordingsDontCount.
  ///
  /// In en, this message translates to:
  /// **'Recordings don\'t count toward this requirement'**
  String get recordingsDontCount;

  /// No description provided for @courseAttendedLine.
  ///
  /// In en, this message translates to:
  /// **'{percent}% attended · {attended} of {decided}'**
  String courseAttendedLine(int percent, int attended, int decided);

  /// No description provided for @caughtUpCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 caught up} other{{count} caught up}}'**
  String caughtUpCount(int count);

  /// No description provided for @toMark.
  ///
  /// In en, this message translates to:
  /// **'To mark'**
  String get toMark;

  /// No description provided for @byCourse.
  ///
  /// In en, this message translates to:
  /// **'By course'**
  String get byCourse;

  /// No description provided for @statusMix.
  ///
  /// In en, this message translates to:
  /// **'Past sessions'**
  String get statusMix;

  /// No description provided for @catchUp.
  ///
  /// In en, this message translates to:
  /// **'Catch up on recordings'**
  String get catchUp;

  /// No description provided for @noDataYet.
  ///
  /// In en, this message translates to:
  /// **'Mark a few sessions to see stats here.'**
  String get noDataYet;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @guestMode.
  ///
  /// In en, this message translates to:
  /// **'Not signed in'**
  String get guestMode;

  /// No description provided for @guestModeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your data is stored only on this device.'**
  String get guestModeSubtitle;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @themeMode.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get themeMode;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @pureBlack.
  ///
  /// In en, this message translates to:
  /// **'Pure black'**
  String get pureBlack;

  /// No description provided for @pureBlackSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Darker dark mode for OLED screens'**
  String get pureBlackSubtitle;

  /// No description provided for @colorTheme.
  ///
  /// In en, this message translates to:
  /// **'Color theme'**
  String get colorTheme;

  /// No description provided for @presetWallpaper.
  ///
  /// In en, this message translates to:
  /// **'Wallpaper'**
  String get presetWallpaper;

  /// No description provided for @presetPaper.
  ///
  /// In en, this message translates to:
  /// **'Paper'**
  String get presetPaper;

  /// No description provided for @presetLagoon.
  ///
  /// In en, this message translates to:
  /// **'Lagoon'**
  String get presetLagoon;

  /// No description provided for @presetBlossom.
  ///
  /// In en, this message translates to:
  /// **'Blossom'**
  String get presetBlossom;

  /// No description provided for @presetForest.
  ///
  /// In en, this message translates to:
  /// **'Forest'**
  String get presetForest;

  /// No description provided for @presetGrape.
  ///
  /// In en, this message translates to:
  /// **'Grape'**
  String get presetGrape;

  /// No description provided for @presetCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get presetCustom;

  /// No description provided for @customColorTitle.
  ///
  /// In en, this message translates to:
  /// **'Your color'**
  String get customColorTitle;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get languageSystem;

  /// No description provided for @time24h.
  ///
  /// In en, this message translates to:
  /// **'24-hour time'**
  String get time24h;

  /// No description provided for @weekDirection.
  ///
  /// In en, this message translates to:
  /// **'Week direction'**
  String get weekDirection;

  /// No description provided for @weekDirectionAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic (follows the language)'**
  String get weekDirectionAuto;

  /// No description provided for @weekDirectionLtr.
  ///
  /// In en, this message translates to:
  /// **'Left to right'**
  String get weekDirectionLtr;

  /// No description provided for @weekDirectionRtl.
  ///
  /// In en, this message translates to:
  /// **'Right to left'**
  String get weekDirectionRtl;

  /// No description provided for @framePacing.
  ///
  /// In en, this message translates to:
  /// **'Smooth on fast screens'**
  String get framePacing;

  /// No description provided for @framePacingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Moves at your monitor\'s refresh rate (100 Hz, 144 Hz…) instead of 60 frames a second.'**
  String get framePacingSubtitle;

  /// No description provided for @framePacingRestart.
  ///
  /// In en, this message translates to:
  /// **'Takes effect the next time LecCheck starts.'**
  String get framePacingRestart;

  /// No description provided for @framePacingNoWayland.
  ///
  /// In en, this message translates to:
  /// **'Works only on a Wayland desktop.'**
  String get framePacingNoWayland;

  /// No description provided for @time24hSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Show 14:30 instead of 2:30 PM'**
  String get time24hSubtitle;

  /// No description provided for @meetingNumbers.
  ///
  /// In en, this message translates to:
  /// **'Number sessions'**
  String get meetingNumbers;

  /// No description provided for @meetingNumbersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Show #1, #2… for each course and type'**
  String get meetingNumbersSubtitle;

  /// No description provided for @semesterSection.
  ///
  /// In en, this message translates to:
  /// **'Semester'**
  String get semesterSection;

  /// No description provided for @semesters.
  ///
  /// In en, this message translates to:
  /// **'Semesters'**
  String get semesters;

  /// No description provided for @addSemester.
  ///
  /// In en, this message translates to:
  /// **'Add semester'**
  String get addSemester;

  /// No description provided for @editSemester.
  ///
  /// In en, this message translates to:
  /// **'Edit semester'**
  String get editSemester;

  /// No description provided for @deleteSemesterTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String deleteSemesterTitle(String name);

  /// No description provided for @deleteSemesterBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{It has no courses yet. You can undo right after.} =1{Its course and marked sessions will be removed. You can undo right after.} other{All {count} of its courses and their marked sessions will be removed. You can undo right after.}}'**
  String deleteSemesterBody(int count);

  /// No description provided for @semesterDeleted.
  ///
  /// In en, this message translates to:
  /// **'Semester deleted'**
  String get semesterDeleted;

  /// No description provided for @activeSemester.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get activeSemester;

  /// No description provided for @noClassDays.
  ///
  /// In en, this message translates to:
  /// **'Holidays and no-class days'**
  String get noClassDays;

  /// No description provided for @noClassDaysSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sessions on these dates show as canceled.'**
  String get noClassDaysSubtitle;

  /// No description provided for @addNoClassRange.
  ///
  /// In en, this message translates to:
  /// **'Add dates'**
  String get addNoClassRange;

  /// No description provided for @holidaysTitle.
  ///
  /// In en, this message translates to:
  /// **'Jewish and Israeli holidays'**
  String get holidaysTitle;

  /// No description provided for @holidaysAdd.
  ///
  /// In en, this message translates to:
  /// **'Add the usual days off for this semester'**
  String get holidaysAdd;

  /// No description provided for @holidaysApplied.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day without classes} other{{count} days without classes}}'**
  String holidaysApplied(int count);

  /// No description provided for @holidaysIntro.
  ///
  /// In en, this message translates to:
  /// **'Classes are canceled on the ticked holidays. Suggested: the usual days off at Israeli universities.'**
  String get holidaysIntro;

  /// No description provided for @holidaysInIsrael.
  ///
  /// In en, this message translates to:
  /// **'Dates as in Israel'**
  String get holidaysInIsrael;

  /// No description provided for @holidaysInIsraelSubtitle.
  ///
  /// In en, this message translates to:
  /// **'When off: two-day festivals, as abroad'**
  String get holidaysInIsraelSubtitle;

  /// No description provided for @holidaysNone.
  ///
  /// In en, this message translates to:
  /// **'No holidays fall in this semester\'s dates.'**
  String get holidaysNone;

  /// No description provided for @semesterHolidays.
  ///
  /// In en, this message translates to:
  /// **'Add Jewish and Israeli holidays'**
  String get semesterHolidays;

  /// No description provided for @semesterHolidaysSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Cancels classes on the usual days off. You can change this in Settings.'**
  String get semesterHolidaysSubtitle;

  /// No description provided for @holidayName.
  ///
  /// In en, this message translates to:
  /// **'{name, select, erevRoshHashana{Erev Rosh Hashana} roshHashana{Rosh Hashana} fastOfGedaliah{Fast of Gedaliah} erevYomKippur{Erev Yom Kippur} yomKippur{Yom Kippur} erevSukkot{Erev Sukkot} sukkot{Sukkot} cholHamoedSukkot{Sukkot (Chol HaMoed)} hoshanaRabba{Hoshana Rabba} sheminiAtzeret{Shemini Atzeret} simchatTorah{Simchat Torah} sheminiAtzeretSimchatTorah{Simchat Torah} chanukah{Hanukkah} tenthOfTevet{Fast of 10 Tevet} fastOfEsther{Fast of Esther} purim{Purim} shushanPurim{Shushan Purim} erevPesach{Erev Pesach} pesach{Pesach} cholHamoedPesach{Pesach (Chol HaMoed)} yomHaShoah{Holocaust Remembrance Day} yomHaZikaron{Memorial Day} yomHaAtzmaut{Independence Day} lagBaOmer{Lag BaOmer} yomYerushalayim{Jerusalem Day} erevShavuot{Erev Shavuot} shavuot{Shavuot} seventeenTammuz{Fast of 17 Tammuz} tishaBav{Tisha B’Av} fasts{Minor fasts} other{Holiday}}'**
  String holidayName(String name);

  /// No description provided for @data.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get data;

  /// No description provided for @exportData.
  ///
  /// In en, this message translates to:
  /// **'Export backup'**
  String get exportData;

  /// No description provided for @exportDataSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Save a JSON file with all semesters'**
  String get exportDataSubtitle;

  /// No description provided for @importData.
  ///
  /// In en, this message translates to:
  /// **'Import backup'**
  String get importData;

  /// No description provided for @importDataSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Restore a LecCheck backup (including files from the old app)'**
  String get importDataSubtitle;

  /// No description provided for @importDone.
  ///
  /// In en, this message translates to:
  /// **'Imported'**
  String get importDone;

  /// No description provided for @importFailed.
  ///
  /// In en, this message translates to:
  /// **'That file isn\'t a LecCheck backup.'**
  String get importFailed;

  /// No description provided for @exportDone.
  ///
  /// In en, this message translates to:
  /// **'Backup saved'**
  String get exportDone;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get version;

  /// No description provided for @sourceCode.
  ///
  /// In en, this message translates to:
  /// **'Source code'**
  String get sourceCode;

  /// No description provided for @license.
  ///
  /// In en, this message translates to:
  /// **'License'**
  String get license;

  /// No description provided for @licenseSummary.
  ///
  /// In en, this message translates to:
  /// **'Free software under the GNU GPL v3 or later, with no warranty.'**
  String get licenseSummary;

  /// No description provided for @developer.
  ///
  /// In en, this message translates to:
  /// **'Developer'**
  String get developer;

  /// No description provided for @developerTools.
  ///
  /// In en, this message translates to:
  /// **'Developer tools'**
  String get developerTools;

  /// No description provided for @developerToolsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Test notifications, sync, backups and the widget on this device'**
  String get developerToolsSubtitle;

  /// No description provided for @devModeSteps.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more tap to turn on developer mode} other{{count} more taps to turn on developer mode}}'**
  String devModeSteps(int count);

  /// No description provided for @devModeOn.
  ///
  /// In en, this message translates to:
  /// **'Developer mode is on'**
  String get devModeOn;

  /// No description provided for @devModeAlreadyOn.
  ///
  /// In en, this message translates to:
  /// **'Developer mode is already on'**
  String get devModeAlreadyOn;

  /// No description provided for @signInFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t sign in. Check your connection and try again.'**
  String get signInFailed;

  /// No description provided for @signInNotInvited.
  ///
  /// In en, this message translates to:
  /// **'Cloud sync is in a closed beta, and this account isn\'t on the list yet. LecCheck keeps working on this device without it.'**
  String get signInNotInvited;

  /// No description provided for @syncSignedOutTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re signed out'**
  String get syncSignedOutTitle;

  /// No description provided for @signInUnreadableTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read your sign-in'**
  String get signInUnreadableTitle;

  /// No description provided for @signInUnreadableBody.
  ///
  /// In en, this message translates to:
  /// **'The system\'s secure storage didn\'t answer. Your sign-in is still saved, and nothing was removed.'**
  String get signInUnreadableBody;

  /// No description provided for @signInAgain.
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get signInAgain;

  /// No description provided for @syncSignedOutBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change on this device will sync when you sign in.} other{{count} changes on this device will sync when you sign in.}}'**
  String syncSignedOutBody(int count);

  /// No description provided for @devSignIn.
  ///
  /// In en, this message translates to:
  /// **'Developer sign-in'**
  String get devSignIn;

  /// No description provided for @restoringData.
  ///
  /// In en, this message translates to:
  /// **'Restoring your data…'**
  String get restoringData;

  /// No description provided for @syncSynced.
  ///
  /// In en, this message translates to:
  /// **'Synced {time}'**
  String syncSynced(String time);

  /// No description provided for @justNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get justNow;

  /// No description provided for @syncSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get syncSyncing;

  /// No description provided for @syncConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get syncConnecting;

  /// No description provided for @syncOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline — changes will sync later'**
  String get syncOffline;

  /// No description provided for @syncPending.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change waiting to sync} other{{count} changes waiting to sync}}'**
  String syncPending(int count);

  /// No description provided for @syncNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Sync isn\'t set up in this build.'**
  String get syncNotConfigured;

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// No description provided for @syncUpToDate.
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get syncUpToDate;

  /// No description provided for @syncNowFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t sync right now. Your changes are kept.'**
  String get syncNowFailed;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @signOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get signOutTitle;

  /// No description provided for @signOutBody.
  ///
  /// In en, this message translates to:
  /// **'Your data stays in your Google account; sign in again to get it back. Keep a copy on this device too?'**
  String get signOutBody;

  /// No description provided for @keepData.
  ///
  /// In en, this message translates to:
  /// **'Keep on this device'**
  String get keepData;

  /// No description provided for @removeData.
  ///
  /// In en, this message translates to:
  /// **'Remove from this device'**
  String get removeData;

  /// No description provided for @signOutEverywhere.
  ///
  /// In en, this message translates to:
  /// **'Sign out on all devices'**
  String get signOutEverywhere;

  /// No description provided for @signOutEverywhereTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out on all devices?'**
  String get signOutEverywhereTitle;

  /// No description provided for @signOutEverywhereBody.
  ///
  /// In en, this message translates to:
  /// **'Every device signed in to this account, this one included, will have to sign in again. Your data stays in the account and on each device.'**
  String get signOutEverywhereBody;

  /// No description provided for @accountActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach the server, so nothing changed. Try again when you\'re online.'**
  String get accountActionFailed;

  /// No description provided for @deleteCloudData.
  ///
  /// In en, this message translates to:
  /// **'Delete cloud data'**
  String get deleteCloudData;

  /// No description provided for @deleteCloudWord.
  ///
  /// In en, this message translates to:
  /// **'DELETE'**
  String get deleteCloudWord;

  /// No description provided for @typeToConfirm.
  ///
  /// In en, this message translates to:
  /// **'Type {word} to confirm'**
  String typeToConfirm(String word);

  /// No description provided for @deleteCloudTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your cloud data?'**
  String get deleteCloudTitle;

  /// No description provided for @deleteCloudBody.
  ///
  /// In en, this message translates to:
  /// **'Your synced data will be removed from the server, and your devices will be signed out. This device keeps its copy. If another device signs in to this account again, its copy is synced back.'**
  String get deleteCloudBody;

  /// No description provided for @linkNotOpened.
  ///
  /// In en, this message translates to:
  /// **'Can\'t open this link'**
  String get linkNotOpened;

  /// No description provided for @replaceDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch accounts?'**
  String get replaceDataTitle;

  /// No description provided for @replaceDataBody.
  ///
  /// In en, this message translates to:
  /// **'This device has data from another account. Signing in will replace it with this account\'s data.'**
  String get replaceDataBody;

  /// No description provided for @replace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get replace;

  /// No description provided for @syncHint.
  ///
  /// In en, this message translates to:
  /// **'Sign in to sync with your other devices. Free, and your data stays private to your account.'**
  String get syncHint;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @beforeClass.
  ///
  /// In en, this message translates to:
  /// **'Before class'**
  String get beforeClass;

  /// No description provided for @beforeClassSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A reminder with the room and link'**
  String get beforeClassSubtitle;

  /// No description provided for @afterClass.
  ///
  /// In en, this message translates to:
  /// **'After class: how was it?'**
  String get afterClass;

  /// No description provided for @afterClassSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Mark attendance right from the notification'**
  String get afterClassSubtitle;

  /// No description provided for @courseReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders for this course'**
  String get courseReminders;

  /// No description provided for @courseRemindersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Before and after its classes, as set in Settings'**
  String get courseRemindersSubtitle;

  /// No description provided for @mutedCourses.
  ///
  /// In en, this message translates to:
  /// **'Courses without reminders'**
  String get mutedCourses;

  /// No description provided for @minutesShort.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String minutesShort(int minutes);

  /// No description provided for @testNotification.
  ///
  /// In en, this message translates to:
  /// **'Send a test notification'**
  String get testNotification;

  /// No description provided for @notificationFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t show the notification: {error}'**
  String notificationFailed(String error);

  /// No description provided for @notificationsBlocked.
  ///
  /// In en, this message translates to:
  /// **'Notifications are blocked. Allow them in system settings.'**
  String get notificationsBlocked;

  /// No description provided for @notifyBeforeTitle.
  ///
  /// In en, this message translates to:
  /// **'{course} · {type} in {minutes} min'**
  String notifyBeforeTitle(String course, String type, int minutes);

  /// No description provided for @notifyAfterTitle.
  ///
  /// In en, this message translates to:
  /// **'How was {course}?'**
  String notifyAfterTitle(String course);

  /// No description provided for @notifyWatchLater.
  ///
  /// In en, this message translates to:
  /// **'Watch later'**
  String get notifyWatchLater;

  /// No description provided for @notifyTestTitle.
  ///
  /// In en, this message translates to:
  /// **'LecCheck reminders are on'**
  String get notifyTestTitle;

  /// No description provided for @notifyTestBody.
  ///
  /// In en, this message translates to:
  /// **'You\'ll get reminders like this before and after class.'**
  String get notifyTestBody;

  /// No description provided for @channelBefore.
  ///
  /// In en, this message translates to:
  /// **'Before class'**
  String get channelBefore;

  /// No description provided for @channelAfter.
  ///
  /// In en, this message translates to:
  /// **'After class'**
  String get channelAfter;

  /// No description provided for @previousWeek.
  ///
  /// In en, this message translates to:
  /// **'Previous week'**
  String get previousWeek;

  /// No description provided for @nextWeek.
  ///
  /// In en, this message translates to:
  /// **'Next week'**
  String get nextWeek;

  /// No description provided for @rightClickHint.
  ///
  /// In en, this message translates to:
  /// **'Right-click a session for more options'**
  String get rightClickHint;

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @goToCourse.
  ///
  /// In en, this message translates to:
  /// **'Go to course'**
  String get goToCourse;

  /// No description provided for @showInWeek.
  ///
  /// In en, this message translates to:
  /// **'Show in Week'**
  String get showInWeek;

  /// No description provided for @selectSessionHint.
  ///
  /// In en, this message translates to:
  /// **'Select a session to see its details here'**
  String get selectSessionHint;

  /// No description provided for @keyboardShortcuts.
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts'**
  String get keyboardShortcuts;

  /// No description provided for @keyboardShortcutsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Press F1 to see them anytime'**
  String get keyboardShortcutsSubtitle;

  /// No description provided for @shortcutTabs.
  ///
  /// In en, this message translates to:
  /// **'Switch tabs'**
  String get shortcutTabs;

  /// No description provided for @shortcutSearch.
  ///
  /// In en, this message translates to:
  /// **'Search sessions'**
  String get shortcutSearch;

  /// No description provided for @shortcutWeeks.
  ///
  /// In en, this message translates to:
  /// **'Previous / next week'**
  String get shortcutWeeks;

  /// No description provided for @shortcutZoom.
  ///
  /// In en, this message translates to:
  /// **'Zoom the week in / out / reset'**
  String get shortcutZoom;

  /// No description provided for @shortcutMark.
  ///
  /// In en, this message translates to:
  /// **'Mark the open session: attended, missed, watched, read summary, skipped, canceled'**
  String get shortcutMark;

  /// No description provided for @shortcutBack.
  ///
  /// In en, this message translates to:
  /// **'Close / go back'**
  String get shortcutBack;

  /// No description provided for @undone.
  ///
  /// In en, this message translates to:
  /// **'Undone'**
  String get undone;

  /// No description provided for @shortcutUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo the last change'**
  String get shortcutUndo;

  /// No description provided for @startTab.
  ///
  /// In en, this message translates to:
  /// **'Open on'**
  String get startTab;

  /// No description provided for @startTabSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The tab LecCheck starts on, on this device'**
  String get startTabSubtitle;

  /// No description provided for @shortcutHelp.
  ///
  /// In en, this message translates to:
  /// **'Show this list'**
  String get shortcutHelp;

  /// No description provided for @thisDevice.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get thisDevice;

  /// No description provided for @addWidget.
  ///
  /// In en, this message translates to:
  /// **'Add widget to home screen'**
  String get addWidget;

  /// No description provided for @addWidgetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s sessions with one-tap marking'**
  String get addWidgetSubtitle;

  /// No description provided for @altStoreRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh in AltStore or SideStore every week'**
  String get altStoreRefresh;

  /// No description provided for @altStoreRefreshSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Apps installed with a free Apple ID stop opening after 7 days without a refresh.'**
  String get altStoreRefreshSubtitle;

  /// No description provided for @notificationsOff.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for LecCheck'**
  String get notificationsOff;

  /// No description provided for @notificationsOffSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders can\'t appear until you allow them.'**
  String get notificationsOffSubtitle;

  /// No description provided for @allow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get allow;

  /// No description provided for @remindersWhileOpen.
  ///
  /// In en, this message translates to:
  /// **'On this computer, reminders appear while LecCheck is open.'**
  String get remindersWhileOpen;

  /// Settings → Reminders on Windows, which has no reminders yet.
  ///
  /// In en, this message translates to:
  /// **'Reminders aren\'t available on Windows yet. They\'ll come in a later version.'**
  String get remindersNotHere;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get openSettings;

  /// No description provided for @notificationsOffOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Turn on notifications for LecCheck in the system settings, then come back.'**
  String get notificationsOffOpenSettings;

  /// No description provided for @reminderChannelOff.
  ///
  /// In en, this message translates to:
  /// **'“{channel}” notifications are turned off in the system settings.'**
  String reminderChannelOff(String channel);

  /// No description provided for @exactAlarmsOff.
  ///
  /// In en, this message translates to:
  /// **'Reminders may come late'**
  String get exactAlarmsOff;

  /// No description provided for @exactAlarmsOffSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Allow “Alarms & reminders” so they appear on the minute.'**
  String get exactAlarmsOffSubtitle;

  /// No description provided for @backgroundRestricted.
  ///
  /// In en, this message translates to:
  /// **'Background use is restricted'**
  String get backgroundRestricted;

  /// No description provided for @backgroundRestrictedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders can\'t appear while LecCheck is restricted. Set its battery use to “Unrestricted”.'**
  String get backgroundRestrictedSubtitle;

  /// No description provided for @batteryOptimized.
  ///
  /// In en, this message translates to:
  /// **'Battery optimization is on'**
  String get batteryOptimized;

  /// No description provided for @batteryOptimizedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Android may delay reminders. Turn optimization off for LecCheck.'**
  String get batteryOptimizedSubtitle;

  /// No description provided for @batteryOptimizedSamsung.
  ///
  /// In en, this message translates to:
  /// **'Samsung phones may delay or skip reminders. Turn optimization off, and keep LecCheck out of “Sleeping apps” (Settings → Battery → Background usage limits).'**
  String get batteryOptimizedSamsung;

  /// No description provided for @turnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get turnOff;

  /// No description provided for @autostartHint.
  ///
  /// In en, this message translates to:
  /// **'On {maker} phones, also allow LecCheck to start automatically (Autostart), or reminders can stop.'**
  String autostartHint(String maker);

  /// No description provided for @howTo.
  ///
  /// In en, this message translates to:
  /// **'How?'**
  String get howTo;

  /// No description provided for @updateAvailable.
  ///
  /// In en, this message translates to:
  /// **'LecCheck {version} is available'**
  String updateAvailable(String version);

  /// No description provided for @updateLinuxHint.
  ///
  /// In en, this message translates to:
  /// **'LecCheck for Linux comes as a Flatpak now: the release page says how to install it.'**
  String get updateLinuxHint;

  /// No description provided for @updateDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get updateDownload;

  /// No description provided for @updateWhatsNew.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get updateWhatsNew;

  /// No description provided for @updateLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updateLater;

  /// No description provided for @updateSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip this version'**
  String get updateSkip;

  /// No description provided for @updateInstall.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateInstall;

  /// No description provided for @updateDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading…'**
  String get updateDownloading;

  /// No description provided for @updateInstalling.
  ///
  /// In en, this message translates to:
  /// **'Installing…'**
  String get updateInstalling;

  /// No description provided for @updateInstallNow.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get updateInstallNow;

  /// No description provided for @updateInstallHint.
  ///
  /// In en, this message translates to:
  /// **'Confirm the update in Android\'s installer. The first time, allow LecCheck to install apps.'**
  String get updateInstallHint;

  /// No description provided for @updateRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get updateRestart;

  /// No description provided for @updateRestartHint.
  ///
  /// In en, this message translates to:
  /// **'Installed. Restart LecCheck to use the new version.'**
  String get updateRestartHint;

  /// No description provided for @updateFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update. Try again, or download it in the browser.'**
  String get updateFailed;

  /// No description provided for @updateInBrowser.
  ///
  /// In en, this message translates to:
  /// **'Open in browser'**
  String get updateInBrowser;

  /// No description provided for @updateYouHave.
  ///
  /// In en, this message translates to:
  /// **'You have {version}'**
  String updateYouHave(String version);

  /// No description provided for @updateStepDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get updateStepDownload;

  /// No description provided for @updateStepVerify.
  ///
  /// In en, this message translates to:
  /// **'Check the file'**
  String get updateStepVerify;

  /// No description provided for @updateStepInstall.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get updateStepInstall;

  /// No description provided for @updateVerified.
  ///
  /// In en, this message translates to:
  /// **'SHA-256 matches the signed release'**
  String get updateVerified;

  /// No description provided for @updateNotVerified.
  ///
  /// In en, this message translates to:
  /// **'The downloaded file doesn\'t match the signed release, so it wasn\'t installed. Try again; if it keeps happening, download it in the browser.'**
  String get updateNotVerified;

  /// No description provided for @updateBytes.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String updateBytes(String done, String total);

  /// No description provided for @updateInstalled.
  ///
  /// In en, this message translates to:
  /// **'Installed'**
  String get updateInstalled;

  /// No description provided for @updateOpensInstaller.
  ///
  /// In en, this message translates to:
  /// **'Android\'s installer opens to finish'**
  String get updateOpensInstaller;

  /// No description provided for @updateSize.
  ///
  /// In en, this message translates to:
  /// **'{size} download'**
  String updateSize(String size);

  /// No description provided for @updateWhatsNewIn.
  ///
  /// In en, this message translates to:
  /// **'What\'s new in {version}'**
  String updateWhatsNewIn(String version);

  /// No description provided for @updateWhatsNewSince.
  ///
  /// In en, this message translates to:
  /// **'What\'s new since your version'**
  String get updateWhatsNewSince;

  /// No description provided for @updateFlatpakHint.
  ///
  /// In en, this message translates to:
  /// **'Updates come through Flatpak. The first time, it may ask whether LecCheck can update itself.'**
  String get updateFlatpakHint;

  /// No description provided for @updateChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking the file…'**
  String get updateChecking;

  /// No description provided for @updateVerifiedFlatpak.
  ///
  /// In en, this message translates to:
  /// **'Verified by Flatpak: the repository is signed'**
  String get updateVerifiedFlatpak;

  /// No description provided for @updateFlatpakInstalling.
  ///
  /// In en, this message translates to:
  /// **'Flatpak downloads and installs it'**
  String get updateFlatpakInstalling;

  /// No description provided for @updateFailedNetwork.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t download the update. Check your internet connection and try again.'**
  String get updateFailedNetwork;

  /// No description provided for @updateFailedNotFound.
  ///
  /// In en, this message translates to:
  /// **'The update\'s file isn\'t on GitHub yet. Try again in a few minutes.'**
  String get updateFailedNotFound;

  /// No description provided for @updateFailedSpace.
  ///
  /// In en, this message translates to:
  /// **'There isn\'t enough space for the update. Free some up and try again.'**
  String get updateFailedSpace;

  /// No description provided for @updateFailedInstaller.
  ///
  /// In en, this message translates to:
  /// **'Android\'s installer didn\'t open. Allow LecCheck to install apps (Settings → Apps → LecCheck → Install unknown apps), then try again.'**
  String get updateFailedInstaller;

  /// No description provided for @updateFailedFlatpakDenied.
  ///
  /// In en, this message translates to:
  /// **'Updating from inside LecCheck isn\'t allowed, since Deny was chosen when Flatpak asked. Update it in your software center, or allow it with this command and try again:'**
  String get updateFailedFlatpakDenied;

  /// No description provided for @updateFailedFlatpakPermissions.
  ///
  /// In en, this message translates to:
  /// **'This version needs new permissions, so Flatpak installs it only with your consent: update LecCheck in your software center, or with this command:'**
  String get updateFailedFlatpakPermissions;

  /// No description provided for @updateFailedFlatpakNotYet.
  ///
  /// In en, this message translates to:
  /// **'Flatpak doesn\'t see the new version yet: its repository can take a few minutes to catch up. Try again soon.'**
  String get updateFailedFlatpakNotYet;

  /// No description provided for @updateFailedFlatpak.
  ///
  /// In en, this message translates to:
  /// **'Flatpak couldn\'t install the update.'**
  String get updateFailedFlatpak;

  /// No description provided for @updateRestartFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t restart LecCheck. Close it and open it again to use the new version.'**
  String get updateRestartFailed;

  /// Windows: the update's setup is downloaded and checked; Restart runs it.
  ///
  /// In en, this message translates to:
  /// **'Ready. Restart: LecCheck closes and opens again with the new version in a few seconds.'**
  String get updateSetupReady;

  /// Windows: the downloaded setup couldn't be started.
  ///
  /// In en, this message translates to:
  /// **'The setup didn\'t start. Try again, or download it from the release page.'**
  String get updateFailedSetup;

  /// Windows, when LecCheck runs from a folder its setup didn't install (Download opens the release page).
  ///
  /// In en, this message translates to:
  /// **'This copy of LecCheck wasn\'t installed by its setup, so it can\'t update itself: download the setup from the release page.'**
  String get updateWindowsHint;

  /// Covers the window for a moment after Restart, before LecCheck closes to install the update.
  ///
  /// In en, this message translates to:
  /// **'Updating LecCheck…'**
  String get updateClosingTitle;

  /// No description provided for @updateClosingBody.
  ///
  /// In en, this message translates to:
  /// **'It opens again in a few seconds.'**
  String get updateClosingBody;

  /// Shown once when LecCheck opens after installing an update, with a What's new button.
  ///
  /// In en, this message translates to:
  /// **'Updated to {version}'**
  String updatedTo(String version);

  /// Shown once when LecCheck opens after Restart but is still the old version.
  ///
  /// In en, this message translates to:
  /// **'The update to {version} didn\'t install. You can try again.'**
  String updateNotInstalled(String version);

  /// No description provided for @updateCopyCommand.
  ///
  /// In en, this message translates to:
  /// **'Copy command'**
  String get updateCopyCommand;

  /// No description provided for @updateCommandCopied.
  ///
  /// In en, this message translates to:
  /// **'Command copied'**
  String get updateCommandCopied;

  /// No description provided for @updateMove.
  ///
  /// In en, this message translates to:
  /// **'Move to the Flatpak'**
  String get updateMove;

  /// No description provided for @updateMoveHint.
  ///
  /// In en, this message translates to:
  /// **'LecCheck for Linux comes as a Flatpak now: move to it to get this version.'**
  String get updateMoveHint;

  /// No description provided for @moveTitle.
  ///
  /// In en, this message translates to:
  /// **'LecCheck is moving to Flatpak'**
  String get moveTitle;

  /// No description provided for @moveIntro.
  ///
  /// In en, this message translates to:
  /// **'On Linux, new versions come as a Flatpak, so this version gets no more updates. Moving takes a few minutes; after that LecCheck updates through Flatpak (and your software center).'**
  String get moveIntro;

  /// No description provided for @moveSignedInNote.
  ///
  /// In en, this message translates to:
  /// **'You\'re signed in, so your data comes along through your account: sign in again in the new LecCheck.'**
  String get moveSignedInNote;

  /// No description provided for @moveGuestNote.
  ///
  /// In en, this message translates to:
  /// **'Your data comes along in a backup: save it, then in the new LecCheck choose Continue without an account, then Import backup.'**
  String get moveGuestNote;

  /// No description provided for @moveStepSync.
  ///
  /// In en, this message translates to:
  /// **'Sync your data'**
  String get moveStepSync;

  /// No description provided for @moveStepBackup.
  ///
  /// In en, this message translates to:
  /// **'Save a backup'**
  String get moveStepBackup;

  /// No description provided for @moveStepInstall.
  ///
  /// In en, this message translates to:
  /// **'Install the Flatpak'**
  String get moveStepInstall;

  /// No description provided for @moveStepRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove this version'**
  String get moveStepRemove;

  /// No description provided for @moveSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing your last changes…'**
  String get moveSyncing;

  /// No description provided for @moveSynced.
  ///
  /// In en, this message translates to:
  /// **'Everything is in your account'**
  String get moveSynced;

  /// No description provided for @moveNotSynced.
  ///
  /// In en, this message translates to:
  /// **'Some changes haven\'t synced, so save a backup to bring them along.'**
  String get moveNotSynced;

  /// No description provided for @moveNothingToBring.
  ///
  /// In en, this message translates to:
  /// **'Nothing to bring along'**
  String get moveNothingToBring;

  /// No description provided for @moveBackupSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved as {file}'**
  String moveBackupSaved(String file);

  /// No description provided for @moveSaveBackup.
  ///
  /// In en, this message translates to:
  /// **'Save a backup…'**
  String get moveSaveBackup;

  /// No description provided for @moveInstalling.
  ///
  /// In en, this message translates to:
  /// **'Downloading LecCheck and the runtime it shares with other Flatpak apps…'**
  String get moveInstalling;

  /// No description provided for @moveInstalled.
  ///
  /// In en, this message translates to:
  /// **'Installed'**
  String get moveInstalled;

  /// No description provided for @moveRemoving.
  ///
  /// In en, this message translates to:
  /// **'Removing…'**
  String get moveRemoving;

  /// No description provided for @moveRemoveNote.
  ///
  /// In en, this message translates to:
  /// **'Your data here stays in {path} as one more backup.'**
  String moveRemoveNote(String path);

  /// No description provided for @moveReadySignedIn.
  ///
  /// In en, this message translates to:
  /// **'Done. Open LecCheck and sign in with the same account: your data comes back.'**
  String get moveReadySignedIn;

  /// No description provided for @moveReadyGuest.
  ///
  /// In en, this message translates to:
  /// **'Done. Open LecCheck, choose Continue without an account, then Import backup.'**
  String get moveReadyGuest;

  /// No description provided for @moveReadyEmpty.
  ///
  /// In en, this message translates to:
  /// **'Done. Open LecCheck to set it up.'**
  String get moveReadyEmpty;

  /// No description provided for @moveStart.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get moveStart;

  /// No description provided for @moveOpen.
  ///
  /// In en, this message translates to:
  /// **'Open LecCheck'**
  String get moveOpen;

  /// No description provided for @moveNoFlatpak.
  ///
  /// In en, this message translates to:
  /// **'Flatpak isn\'t installed on this computer. Install it, then try again.'**
  String get moveNoFlatpak;

  /// No description provided for @moveHowToInstallFlatpak.
  ///
  /// In en, this message translates to:
  /// **'How to install Flatpak'**
  String get moveHowToInstallFlatpak;

  /// No description provided for @moveInstallFailed.
  ///
  /// In en, this message translates to:
  /// **'Installing the Flatpak failed.'**
  String get moveInstallFailed;

  /// No description provided for @moveRemoveFailed.
  ///
  /// In en, this message translates to:
  /// **'This version couldn\'t be removed.'**
  String get moveRemoveFailed;

  /// No description provided for @moveBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'The backup couldn\'t be saved.'**
  String get moveBackupFailed;

  /// No description provided for @moveCardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Move now to keep getting updates.'**
  String get moveCardSubtitle;

  /// No description provided for @checkForUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get checkForUpdates;

  /// No description provided for @checkForUpdatesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'At every start, from GitHub'**
  String get checkForUpdatesSubtitle;

  /// No description provided for @checkNow.
  ///
  /// In en, this message translates to:
  /// **'Check now'**
  String get checkNow;

  /// No description provided for @upToDate.
  ///
  /// In en, this message translates to:
  /// **'LecCheck is up to date'**
  String get upToDate;

  /// No description provided for @upgradeRequired.
  ///
  /// In en, this message translates to:
  /// **'Update LecCheck to keep syncing'**
  String get upgradeRequired;

  /// No description provided for @reportProblem.
  ///
  /// In en, this message translates to:
  /// **'Report a problem'**
  String get reportProblem;

  /// No description provided for @reportProblemSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tell the developer what went wrong'**
  String get reportProblemSubtitle;

  /// No description provided for @reportDescription.
  ///
  /// In en, this message translates to:
  /// **'What happened?'**
  String get reportDescription;

  /// No description provided for @reportDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'What did you do, what did you expect, and what happened instead?'**
  String get reportDescriptionHint;

  /// No description provided for @reportContact.
  ///
  /// In en, this message translates to:
  /// **'Email for a reply (optional)'**
  String get reportContact;

  /// No description provided for @reportIncludeDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Include diagnostics'**
  String get reportIncludeDiagnostics;

  /// No description provided for @reportIncludeDiagnosticsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'App version, device, reminder and sync state, and the recent log, which can mention course names'**
  String get reportIncludeDiagnosticsSubtitle;

  /// No description provided for @reportPreview.
  ///
  /// In en, this message translates to:
  /// **'See what\'s sent'**
  String get reportPreview;

  /// No description provided for @reportSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get reportSend;

  /// No description provided for @reportSent.
  ///
  /// In en, this message translates to:
  /// **'Thanks! Your report was sent.'**
  String get reportSent;

  /// No description provided for @reportSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved: it will be sent when you\'re online.'**
  String get reportSaved;

  /// No description provided for @reportRefused.
  ///
  /// In en, this message translates to:
  /// **'The report wasn\'t accepted.'**
  String get reportRefused;

  /// No description provided for @reportOff.
  ///
  /// In en, this message translates to:
  /// **'Reports are switched off right now, so this can\'t be sent.'**
  String get reportOff;

  /// No description provided for @reportTooMany.
  ///
  /// In en, this message translates to:
  /// **'That\'s the most reports for today. Please try again tomorrow.'**
  String get reportTooMany;

  /// No description provided for @reportUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Reports aren\'t available in this build.'**
  String get reportUnavailable;

  /// No description provided for @lastErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong last time'**
  String get lastErrorTitle;

  /// No description provided for @lastErrorSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Send a report, so it can be fixed?'**
  String get lastErrorSubtitle;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @presetAccent.
  ///
  /// In en, this message translates to:
  /// **'System accent'**
  String get presetAccent;

  /// No description provided for @importTitle.
  ///
  /// In en, this message translates to:
  /// **'Import this backup?'**
  String get importTitle;

  /// No description provided for @importConfirm.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get importConfirm;

  /// No description provided for @importMergeBody.
  ///
  /// In en, this message translates to:
  /// **'Only adds what you don\'t have. Nothing of yours changes.'**
  String get importMergeBody;

  /// No description provided for @importReplaceBody.
  ///
  /// In en, this message translates to:
  /// **'Overwrites your versions with the backup\'s, on all your devices. An automatic backup is saved first.'**
  String get importReplaceBody;

  /// No description provided for @restoreNothing.
  ///
  /// In en, this message translates to:
  /// **'Your data is already the same as in this backup.'**
  String get restoreNothing;

  /// No description provided for @snapshotUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This backup can\'t be read. Choose another one.'**
  String get snapshotUnreadable;

  /// No description provided for @changesRemoved.
  ///
  /// In en, this message translates to:
  /// **'Will be removed'**
  String get changesRemoved;

  /// No description provided for @changesChanged.
  ///
  /// In en, this message translates to:
  /// **'Will change'**
  String get changesChanged;

  /// No description provided for @changesAdded.
  ///
  /// In en, this message translates to:
  /// **'Will be added'**
  String get changesAdded;

  /// No description provided for @changesMarks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 mark} other{{count} marks}}'**
  String changesMarks(int count);

  /// No description provided for @changesClassDetails.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Details of 1 class} other{Details of {count} classes}}'**
  String changesClassDetails(int count);

  /// No description provided for @changesCourseDetails.
  ///
  /// In en, this message translates to:
  /// **'Course details'**
  String get changesCourseDetails;

  /// No description provided for @importMerge.
  ///
  /// In en, this message translates to:
  /// **'Add missing'**
  String get importMerge;

  /// No description provided for @importNothing.
  ///
  /// In en, this message translates to:
  /// **'Everything in this backup is already here.'**
  String get importNothing;

  /// No description provided for @importSkipped.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item can\'t be read and will be left out.} other{{count} items can\'t be read and will be left out.}}'**
  String importSkipped(int count);

  /// No description provided for @snapshots.
  ///
  /// In en, this message translates to:
  /// **'Automatic backups'**
  String get snapshots;

  /// No description provided for @snapshotsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Saved daily and before imports or sign-out. Go back to an earlier state.'**
  String get snapshotsSubtitle;

  /// No description provided for @snapshotsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No automatic backups yet.'**
  String get snapshotsEmpty;

  /// No description provided for @snapshotDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get snapshotDaily;

  /// No description provided for @snapshotImport.
  ///
  /// In en, this message translates to:
  /// **'Before import'**
  String get snapshotImport;

  /// No description provided for @snapshotRestore.
  ///
  /// In en, this message translates to:
  /// **'Before restore'**
  String get snapshotRestore;

  /// No description provided for @snapshotSignOut.
  ///
  /// In en, this message translates to:
  /// **'Before sign-out'**
  String get snapshotSignOut;

  /// No description provided for @snapshotSwitch.
  ///
  /// In en, this message translates to:
  /// **'Before switching accounts'**
  String get snapshotSwitch;

  /// No description provided for @snapshotSignIn.
  ///
  /// In en, this message translates to:
  /// **'Before signing in'**
  String get snapshotSignIn;

  /// No description provided for @joinTitle.
  ///
  /// In en, this message translates to:
  /// **'Your account already has data'**
  String get joinTitle;

  /// No description provided for @joinAccountSemesters.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Your account has 1 semester.} other{Your account has {count} semesters.}}'**
  String joinAccountSemesters(int count);

  /// No description provided for @joinLocalSemesters.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{This device has 1 semester made while signed out.} other{This device has {count} semesters made while signed out.}}'**
  String joinLocalSemesters(int count);

  /// No description provided for @joinQuestion.
  ///
  /// In en, this message translates to:
  /// **'Use only your account\'s data? This device\'s data is saved in an automatic backup first. Or keep both.'**
  String get joinQuestion;

  /// No description provided for @joinUseAccount.
  ///
  /// In en, this message translates to:
  /// **'Use my account\'s'**
  String get joinUseAccount;

  /// No description provided for @joinKeepBoth.
  ///
  /// In en, this message translates to:
  /// **'Keep both'**
  String get joinKeepBoth;

  /// No description provided for @restoreDeletedTitle.
  ///
  /// In en, this message translates to:
  /// **'Bring back your deleted data?'**
  String get restoreDeletedTitle;

  /// No description provided for @restoreDeletedBody.
  ///
  /// In en, this message translates to:
  /// **'This account\'s cloud data was deleted on {date}. It\'s kept for 30 days, so it can still come back.'**
  String restoreDeletedBody(String date);

  /// No description provided for @bringBack.
  ///
  /// In en, this message translates to:
  /// **'Bring back'**
  String get bringBack;

  /// No description provided for @startFresh.
  ///
  /// In en, this message translates to:
  /// **'Start fresh'**
  String get startFresh;

  /// No description provided for @restoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your data. Check your connection and try again.'**
  String get restoreFailed;

  /// No description provided for @setUpAnyway.
  ///
  /// In en, this message translates to:
  /// **'Set up a semester anyway'**
  String get setUpAnyway;

  /// No description provided for @chooseSemesterTitle.
  ///
  /// In en, this message translates to:
  /// **'Which semester?'**
  String get chooseSemesterTitle;

  /// No description provided for @chooseSemesterSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your account has these semesters. Open one, or start a new one.'**
  String get chooseSemesterSubtitle;

  /// No description provided for @semesterNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get semesterNow;

  /// No description provided for @startNewSemester.
  ///
  /// In en, this message translates to:
  /// **'Start a new semester'**
  String get startNewSemester;

  /// No description provided for @restoreDeletedRow.
  ///
  /// In en, this message translates to:
  /// **'Bring back deleted cloud data'**
  String get restoreDeletedRow;

  /// No description provided for @restoreDeletedRowSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Deleted on {deleted}; kept until {until}'**
  String restoreDeletedRowSubtitle(String deleted, String until);

  /// No description provided for @restoredCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item brought back} other{{count} items brought back}}'**
  String restoredCount(int count);

  /// No description provided for @restoreSnapshotTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore this backup?'**
  String get restoreSnapshotTitle;

  /// No description provided for @restoreSnapshotBody.
  ///
  /// In en, this message translates to:
  /// **'Your data goes back to how it was then, on all your synced devices. Your current data is saved as a backup first, so you can undo this.'**
  String get restoreSnapshotBody;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @restoreDone.
  ///
  /// In en, this message translates to:
  /// **'Restored'**
  String get restoreDone;

  /// No description provided for @recentlyDeleted.
  ///
  /// In en, this message translates to:
  /// **'Recently deleted'**
  String get recentlyDeleted;

  /// No description provided for @recentlyDeletedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Semesters and courses deleted in the last 30 days'**
  String get recentlyDeletedSubtitle;

  /// No description provided for @recentlyDeletedEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing was deleted recently.'**
  String get recentlyDeletedEmpty;

  /// No description provided for @deletedSemester.
  ///
  /// In en, this message translates to:
  /// **'Semester · deleted {date}'**
  String deletedSemester(String date);

  /// No description provided for @deletedCourse.
  ///
  /// In en, this message translates to:
  /// **'Course · deleted {date}'**
  String deletedCourse(String date);

  /// No description provided for @syncFailed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change couldn\'t sync} other{{count} changes couldn\'t sync}}'**
  String syncFailed(int count);

  /// No description provided for @syncFailedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'They\'re kept on this device.'**
  String get syncFailedSubtitle;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @syncPaused.
  ///
  /// In en, this message translates to:
  /// **'Sync paused until {time}'**
  String syncPaused(String time);

  /// No description provided for @syncPausedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The sync server is busy. Your changes are saved on this device and sync then.'**
  String get syncPausedSubtitle;

  /// No description provided for @accountSummary.
  ///
  /// In en, this message translates to:
  /// **'Sign-in and sync'**
  String get accountSummary;

  /// No description provided for @appearanceSummary.
  ///
  /// In en, this message translates to:
  /// **'Theme, language, time and week'**
  String get appearanceSummary;

  /// No description provided for @notificationsSummary.
  ///
  /// In en, this message translates to:
  /// **'Reminders before and after class'**
  String get notificationsSummary;

  /// No description provided for @semesterSummary.
  ///
  /// In en, this message translates to:
  /// **'Dates and no-class days'**
  String get semesterSummary;

  /// No description provided for @coursesSummary.
  ///
  /// In en, this message translates to:
  /// **'Meeting numbers and reception hours'**
  String get coursesSummary;

  /// No description provided for @dataSummary.
  ///
  /// In en, this message translates to:
  /// **'Backups and import'**
  String get dataSummary;

  /// No description provided for @deviceSummary.
  ///
  /// In en, this message translates to:
  /// **'The tab to open on and more'**
  String get deviceSummary;

  /// No description provided for @aboutSummary.
  ///
  /// In en, this message translates to:
  /// **'Version and updates'**
  String get aboutSummary;

  /// No description provided for @developerSummary.
  ///
  /// In en, this message translates to:
  /// **'Tools for testing'**
  String get developerSummary;

  /// No description provided for @typeReception.
  ///
  /// In en, this message translates to:
  /// **'Reception hours'**
  String get typeReception;

  /// No description provided for @receptionHours.
  ///
  /// In en, this message translates to:
  /// **'Reception hours'**
  String get receptionHours;

  /// No description provided for @receptionHoursSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add them to a course and see them on Week. They never count toward attendance.'**
  String get receptionHoursSubtitle;

  /// No description provided for @timetableImport.
  ///
  /// In en, this message translates to:
  /// **'Import timetable with a chatbot'**
  String get timetableImport;

  /// No description provided for @timetableImportSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Turn a screenshot or file of your schedule into a semester'**
  String get timetableImportSubtitle;

  /// No description provided for @timetableWizPictureTitle.
  ///
  /// In en, this message translates to:
  /// **'Get a picture of your timetable'**
  String get timetableWizPictureTitle;

  /// No description provided for @timetableWizPictureBody.
  ///
  /// In en, this message translates to:
  /// **'A screenshot of your weekly timetable, or a PDF of it: from your university\'s website or app, Google Calendar, or anywhere else.'**
  String get timetableWizPictureBody;

  /// No description provided for @timetableWizPictureWeek.
  ///
  /// In en, this message translates to:
  /// **'One picture of the whole week works best.'**
  String get timetableWizPictureWeek;

  /// No description provided for @timetableWizPictureCodes.
  ///
  /// In en, this message translates to:
  /// **'Course numbers in the picture help: LecCheck finds Panopto recordings by them.'**
  String get timetableWizPictureCodes;

  /// No description provided for @timetableWizChatTitle.
  ///
  /// In en, this message translates to:
  /// **'Send it to a chatbot'**
  String get timetableWizChatTitle;

  /// No description provided for @timetableWizChatBody.
  ///
  /// In en, this message translates to:
  /// **'Choose your chatbot: LecCheck copies its instructions and opens it. In the chat, paste them, attach your picture and send.'**
  String get timetableWizChatBody;

  /// No description provided for @timetableMovePaste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get timetableMovePaste;

  /// No description provided for @timetableMoveAttach.
  ///
  /// In en, this message translates to:
  /// **'Attach your picture'**
  String get timetableMoveAttach;

  /// No description provided for @timetableMoveSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get timetableMoveSend;

  /// No description provided for @timetableWizChatOther.
  ///
  /// In en, this message translates to:
  /// **'Another chatbot? Copy the instructions and paste them there.'**
  String get timetableWizChatOther;

  /// No description provided for @timetableWizCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy instructions'**
  String get timetableWizCopy;

  /// No description provided for @timetableWizCopied.
  ///
  /// In en, this message translates to:
  /// **'Instructions copied: paste them in the chat'**
  String get timetableWizCopied;

  /// No description provided for @timetableWizChatQuestions.
  ///
  /// In en, this message translates to:
  /// **'It may ask a question or two first, like the semester\'s dates or which practice group is yours. Answer, and it writes your timetable.'**
  String get timetableWizChatQuestions;

  /// No description provided for @timetableWizAnswerTitle.
  ///
  /// In en, this message translates to:
  /// **'Bring back its answer'**
  String get timetableWizAnswerTitle;

  /// No description provided for @timetableWizAnswerBody.
  ///
  /// In en, this message translates to:
  /// **'When it\'s done, copy its whole answer (with the Copy button under it), then come back here.'**
  String get timetableWizAnswerBody;

  /// No description provided for @timetableWizPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste the answer'**
  String get timetableWizPaste;

  /// No description provided for @timetableWizNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing to paste yet: copy the chatbot\'s answer first.'**
  String get timetableWizNothing;

  /// No description provided for @timetableWizCheckTitle.
  ///
  /// In en, this message translates to:
  /// **'Check it'**
  String get timetableWizCheckTitle;

  /// No description provided for @timetableWizCheckBody.
  ///
  /// In en, this message translates to:
  /// **'Compare it with your timetable, since chatbots make mistakes. Open a course to see all of it. You can change anything later.'**
  String get timetableWizCheckBody;

  /// No description provided for @timetableSavePrompt.
  ///
  /// In en, this message translates to:
  /// **'Save as .md'**
  String get timetableSavePrompt;

  /// No description provided for @timetablePaste.
  ///
  /// In en, this message translates to:
  /// **'Chatbot\'s reply'**
  String get timetablePaste;

  /// No description provided for @timetableChooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose file'**
  String get timetableChooseFile;

  /// No description provided for @timetableMeetings.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 meeting} other{{count} meetings}}'**
  String timetableMeetings(int count);

  /// No description provided for @timetableAddsSemester.
  ///
  /// In en, this message translates to:
  /// **'This adds a new semester. Your existing data doesn\'t change.'**
  String get timetableAddsSemester;

  /// No description provided for @timetableMissingTitle.
  ///
  /// In en, this message translates to:
  /// **'A few things are missing'**
  String get timetableMissingTitle;

  /// No description provided for @timetableMissingBody.
  ///
  /// In en, this message translates to:
  /// **'The chatbot didn\'t write these. Fill them in to add the semester.'**
  String get timetableMissingBody;

  /// No description provided for @timetableChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose'**
  String get timetableChoose;

  /// No description provided for @timetableEndsBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'Ends before it starts'**
  String get timetableEndsBeforeStart;

  /// No description provided for @timetableOutsideSemester.
  ///
  /// In en, this message translates to:
  /// **'Not within the semester\'s dates'**
  String get timetableOutsideSemester;

  /// No description provided for @timetableCodesTitle.
  ///
  /// In en, this message translates to:
  /// **'Course numbers (optional)'**
  String get timetableCodesTitle;

  /// No description provided for @timetableCodesBody.
  ///
  /// In en, this message translates to:
  /// **'LecCheck finds each course\'s Panopto recordings by its number. You can also add them later.'**
  String get timetableCodesBody;

  /// No description provided for @timetableFillIn.
  ///
  /// In en, this message translates to:
  /// **'Fill in what\'s missing to add the semester.'**
  String get timetableFillIn;

  /// No description provided for @timetablePastedInstructions.
  ///
  /// In en, this message translates to:
  /// **'These are LecCheck\'s instructions, not the chatbot\'s answer. Paste them into the chatbot, then paste its answer here.'**
  String get timetablePastedInstructions;

  /// No description provided for @timetableUnreadable.
  ///
  /// In en, this message translates to:
  /// **'LecCheck can\'t read this answer. Copy a message that tells the chatbot what to fix, and paste it in the chat.'**
  String get timetableUnreadable;

  /// No description provided for @timetableNoFile.
  ///
  /// In en, this message translates to:
  /// **'There\'s no file in this answer. If the chatbot asked you something, answer it in the chat, then bring its next answer here.'**
  String get timetableNoFile;

  /// No description provided for @timetableFix.
  ///
  /// In en, this message translates to:
  /// **'Copy a message to the chatbot'**
  String get timetableFix;

  /// No description provided for @timetableFixCopied.
  ///
  /// In en, this message translates to:
  /// **'Message copied: paste it in the chat'**
  String get timetableFixCopied;

  /// No description provided for @timetableFixMessage.
  ///
  /// In en, this message translates to:
  /// **'LecCheck couldn\'t read your file. The problem: {reason}\nWrite the whole file again, as one JSON code block in the format from my instructions.'**
  String timetableFixMessage(String reason);

  /// No description provided for @timetableAskFile.
  ///
  /// In en, this message translates to:
  /// **'Write the file now, as one JSON code block in the format from my instructions. Leave out anything you don\'t know.'**
  String get timetableAskFile;

  /// No description provided for @timetableSeeBelow.
  ///
  /// In en, this message translates to:
  /// **'Something is missing: fill it in below'**
  String get timetableSeeBelow;

  /// No description provided for @timetableFirstClass.
  ///
  /// In en, this message translates to:
  /// **'First class'**
  String get timetableFirstClass;

  /// No description provided for @timetableLastClass.
  ///
  /// In en, this message translates to:
  /// **'Last class'**
  String get timetableLastClass;

  /// No description provided for @timetableWeeksTitle.
  ///
  /// In en, this message translates to:
  /// **'Classes every other week'**
  String get timetableWeeksTitle;

  /// No description provided for @timetableWeeksBody.
  ///
  /// In en, this message translates to:
  /// **'The chatbot didn\'t write when they start. Week 1 is the week the semester starts in.'**
  String get timetableWeeksBody;

  /// No description provided for @timetableDaysOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Days without classes'**
  String get timetableDaysOffTitle;

  /// No description provided for @timetableDaysOffBody.
  ///
  /// In en, this message translates to:
  /// **'Your schedule shows these. Uncheck the ones that do have classes.'**
  String get timetableDaysOffBody;

  /// No description provided for @timetableAdd.
  ///
  /// In en, this message translates to:
  /// **'Add semester'**
  String get timetableAdd;

  /// No description provided for @timetableAddsToSemester.
  ///
  /// In en, this message translates to:
  /// **'This adds the courses to {name}. Nothing else changes.'**
  String timetableAddsToSemester(String name);

  /// No description provided for @timetableAddCourses.
  ///
  /// In en, this message translates to:
  /// **'Add courses'**
  String get timetableAddCourses;

  /// No description provided for @timetableAdded.
  ///
  /// In en, this message translates to:
  /// **'Added {name}'**
  String timetableAdded(String name);

  /// No description provided for @timetableSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t add it. Your data didn\'t change.'**
  String get timetableSaveFailed;

  /// No description provided for @panopto.
  ///
  /// In en, this message translates to:
  /// **'Panopto recordings'**
  String get panopto;

  /// No description provided for @panoptoSummary.
  ///
  /// In en, this message translates to:
  /// **'Recording links found by themselves'**
  String get panoptoSummary;

  /// No description provided for @panoptoExperimental.
  ///
  /// In en, this message translates to:
  /// **'Experimental'**
  String get panoptoExperimental;

  /// No description provided for @panoptoIntro.
  ///
  /// In en, this message translates to:
  /// **'LecCheck can find each class\'s recording in your university\'s Panopto and fill in its link, so missed classes show under Catch up on recordings by themselves.'**
  String get panoptoIntro;

  /// No description provided for @panoptoWarning.
  ///
  /// In en, this message translates to:
  /// **'Check the links it finds. It only reads Panopto, never changes links you pasted or removed, and can remove every link it found in one tap.'**
  String get panoptoWarning;

  /// No description provided for @panoptoSetUp.
  ///
  /// In en, this message translates to:
  /// **'Set up'**
  String get panoptoSetUp;

  /// No description provided for @panoptoSetUpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'About 3 minutes, once, on one device'**
  String get panoptoSetUpSubtitle;

  /// No description provided for @panoptoNoServer.
  ///
  /// In en, this message translates to:
  /// **'This build has no sync server, which Panopto\'s sign-in needs.'**
  String get panoptoNoServer;

  /// No description provided for @panoptoSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect Panopto'**
  String get panoptoSetupTitle;

  /// No description provided for @panoptoStepOpen.
  ///
  /// In en, this message translates to:
  /// **'Sign in to Panopto'**
  String get panoptoStepOpen;

  /// No description provided for @panoptoStepOpenBody.
  ///
  /// In en, this message translates to:
  /// **'Open your university\'s Panopto in the browser and sign in as usual. This is easiest on a computer.'**
  String get panoptoStepOpenBody;

  /// No description provided for @panoptoSite.
  ///
  /// In en, this message translates to:
  /// **'Panopto address'**
  String get panoptoSite;

  /// No description provided for @panoptoOpen.
  ///
  /// In en, this message translates to:
  /// **'Open Panopto'**
  String get panoptoOpen;

  /// No description provided for @panoptoStepCreate.
  ///
  /// In en, this message translates to:
  /// **'Create an API client'**
  String get panoptoStepCreate;

  /// No description provided for @panoptoStepCreateBody.
  ///
  /// In en, this message translates to:
  /// **'In Panopto, click your name or picture at the top right, then User Settings. Open API Clients and click Create a new API Client.'**
  String get panoptoStepCreateBody;

  /// No description provided for @panoptoStepFill.
  ///
  /// In en, this message translates to:
  /// **'Fill in the form'**
  String get panoptoStepFill;

  /// No description provided for @panoptoStepFillBody.
  ///
  /// In en, this message translates to:
  /// **'Client Name: LecCheck. Client Type: Mobile or Desktop Application. Redirect URL: copy the address below and paste it exactly as it is. Leave the other fields empty and click Create API Client.'**
  String get panoptoStepFillBody;

  /// No description provided for @panoptoRedirect.
  ///
  /// In en, this message translates to:
  /// **'Redirect URL'**
  String get panoptoRedirect;

  /// No description provided for @panoptoCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get panoptoCopy;

  /// No description provided for @panoptoCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get panoptoCopied;

  /// No description provided for @panoptoStepPaste.
  ///
  /// In en, this message translates to:
  /// **'Before you close Panopto\'s window, copy the Client ID and secret here'**
  String get panoptoStepPaste;

  /// No description provided for @panoptoStepPasteBody.
  ///
  /// In en, this message translates to:
  /// **'Panopto shows them right after you create the client. LecCheck keeps them encrypted, and your other devices can use them after you confirm a code.'**
  String get panoptoStepPasteBody;

  /// No description provided for @panoptoKeepOpen.
  ///
  /// In en, this message translates to:
  /// **'Panopto shows the secret only once, right after Create API Client. Keep that window open until you\'ve copied both here.'**
  String get panoptoKeepOpen;

  /// No description provided for @panoptoClosedAlready.
  ///
  /// In en, this message translates to:
  /// **'Closed it already? In Panopto\'s API Clients, open LecCheck and click Generate: it makes a new secret.'**
  String get panoptoClosedAlready;

  /// No description provided for @panoptoPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get panoptoPaste;

  /// No description provided for @panoptoClientId.
  ///
  /// In en, this message translates to:
  /// **'Client ID'**
  String get panoptoClientId;

  /// No description provided for @panoptoClientSecret.
  ///
  /// In en, this message translates to:
  /// **'Client secret'**
  String get panoptoClientSecret;

  /// No description provided for @panoptoStepConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get panoptoStepConnect;

  /// No description provided for @panoptoStepConnectBody.
  ///
  /// In en, this message translates to:
  /// **'Panopto asks you to sign in once more in the browser. Then LecCheck starts looking for your recordings.'**
  String get panoptoStepConnectBody;

  /// No description provided for @panoptoConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get panoptoConnect;

  /// No description provided for @panoptoOneDevice.
  ///
  /// In en, this message translates to:
  /// **'Set it up on one device. Your other devices signed in to LecCheck can use it after you confirm a code, and the links reach every device through sync.'**
  String get panoptoOneDevice;

  /// No description provided for @panoptoWarnTitle.
  ///
  /// In en, this message translates to:
  /// **'Try an experimental feature?'**
  String get panoptoWarnTitle;

  /// No description provided for @panoptoWarnBody.
  ///
  /// In en, this message translates to:
  /// **'LecCheck will read your courses\' Panopto folders with the API client you created, and fill in recording links where a session has none.\n\n• Links it finds are marked “Found in Panopto”. It never changes links you pasted or removed.\n• Check them: a wrong link can be removed or replaced like any other.\n• Signed in to LecCheck, your Panopto setup and sign-in are encrypted on your devices: the LecCheck server keeps them for your other devices but can\'t read them. Disconnecting removes them, and can remove every link it found.'**
  String get panoptoWarnBody;

  /// No description provided for @panoptoWarnContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get panoptoWarnContinue;

  /// No description provided for @panoptoErrorClient.
  ///
  /// In en, this message translates to:
  /// **'Panopto refused the Client ID or secret. Copy them again from Panopto.'**
  String get panoptoErrorClient;

  /// No description provided for @panoptoErrorDenied.
  ///
  /// In en, this message translates to:
  /// **'The Panopto sign-in didn\'t finish.'**
  String get panoptoErrorDenied;

  /// No description provided for @panoptoErrorReconnect.
  ///
  /// In en, this message translates to:
  /// **'Panopto\'s sign-in expired. Connect again.'**
  String get panoptoErrorReconnect;

  /// No description provided for @panoptoErrorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach Panopto.'**
  String get panoptoErrorNetwork;

  /// No description provided for @panoptoErrorOther.
  ///
  /// In en, this message translates to:
  /// **'Panopto answered with an error ({code}).'**
  String panoptoErrorOther(String code);

  /// No description provided for @panoptoConnectedTo.
  ///
  /// In en, this message translates to:
  /// **'Connected to {site}'**
  String panoptoConnectedTo(String site);

  /// No description provided for @panoptoFoundCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No links found yet} =1{1 link found} other{{count} links found}}'**
  String panoptoFoundCount(int count);

  /// No description provided for @panoptoLooking.
  ///
  /// In en, this message translates to:
  /// **'Looking for recordings…'**
  String get panoptoLooking;

  /// No description provided for @panoptoLookNow.
  ///
  /// In en, this message translates to:
  /// **'Look for recordings now'**
  String get panoptoLookNow;

  /// No description provided for @panoptoProgressCourses.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{{done} of 1 course} other{{done} of {total} courses}}'**
  String panoptoProgressCourses(int done, int total);

  /// No description provided for @panoptoProgressFolders.
  ///
  /// In en, this message translates to:
  /// **'{course} · finding its folders'**
  String panoptoProgressFolders(String course);

  /// No description provided for @panoptoProgressReading.
  ///
  /// In en, this message translates to:
  /// **'{course} · reading \"{folder}\"'**
  String panoptoProgressReading(String course, String folder);

  /// No description provided for @panoptoProgressMatching.
  ///
  /// In en, this message translates to:
  /// **'{course} · matching recordings to classes'**
  String panoptoProgressMatching(String course);

  /// No description provided for @panoptoFoundNew.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Found 1 new link} other{Found {count} new links}}'**
  String panoptoFoundNew(int count);

  /// No description provided for @panoptoNothingNew.
  ///
  /// In en, this message translates to:
  /// **'Nothing new'**
  String get panoptoNothingNew;

  /// No description provided for @panoptoFoundRecently.
  ///
  /// In en, this message translates to:
  /// **'Found recently'**
  String get panoptoFoundRecently;

  /// No description provided for @panoptoFoundRecentlyIntro.
  ///
  /// In en, this message translates to:
  /// **'Links found in Panopto in the last 7 days. Tap one to open its class.'**
  String get panoptoFoundRecentlyIntro;

  /// No description provided for @panoptoFoundRecentlyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No links found in the last 7 days.'**
  String get panoptoFoundRecentlyEmpty;

  /// No description provided for @panoptoAfterClass.
  ///
  /// In en, this message translates to:
  /// **'Look after each class'**
  String get panoptoAfterClass;

  /// No description provided for @panoptoAfterClassSubtitle.
  ///
  /// In en, this message translates to:
  /// **'15 minutes after a class ends, and again if its recording isn\'t there yet'**
  String get panoptoAfterClassSubtitle;

  /// No description provided for @panoptoAlsoReads.
  ///
  /// In en, this message translates to:
  /// **'Also reads: {folders}'**
  String panoptoAlsoReads(String folders);

  /// No description provided for @panoptoReconnect.
  ///
  /// In en, this message translates to:
  /// **'Connect again'**
  String get panoptoReconnect;

  /// No description provided for @panoptoDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get panoptoDisconnect;

  /// No description provided for @panoptoDisconnectTitle.
  ///
  /// In en, this message translates to:
  /// **'Disconnect Panopto?'**
  String get panoptoDisconnectTitle;

  /// No description provided for @panoptoDisconnectBody.
  ///
  /// In en, this message translates to:
  /// **'This device stops looking for recordings, and Panopto is asked to cancel its sign-in.'**
  String get panoptoDisconnectBody;

  /// No description provided for @panoptoRemoveFound.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Also remove the link it found} other{Also remove the {count} links it found}}'**
  String panoptoRemoveFound(int count);

  /// No description provided for @panoptoShared.
  ///
  /// In en, this message translates to:
  /// **'Shared with your devices signed in to LecCheck'**
  String get panoptoShared;

  /// No description provided for @panoptoSetUpElsewhere.
  ///
  /// In en, this message translates to:
  /// **'Set up on {device}'**
  String panoptoSetUpElsewhere(String device);

  /// No description provided for @panoptoUseHere.
  ///
  /// In en, this message translates to:
  /// **'Use it here'**
  String get panoptoUseHere;

  /// No description provided for @panoptoUseHereSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm with a code on {device}. Nothing to set up on this device.'**
  String panoptoUseHereSubtitle(String device);

  /// No description provided for @panoptoSharedElsewhere.
  ///
  /// In en, this message translates to:
  /// **'Your account also has the Panopto setup from {device}. Use it here to share one sign-in with your other devices.'**
  String panoptoSharedElsewhere(String device);

  /// No description provided for @panoptoDisconnectHere.
  ///
  /// In en, this message translates to:
  /// **'Only this device'**
  String get panoptoDisconnectHere;

  /// No description provided for @panoptoDisconnectHereBody.
  ///
  /// In en, this message translates to:
  /// **'This device stops looking. Your other devices keep using Panopto.'**
  String get panoptoDisconnectHereBody;

  /// No description provided for @panoptoDisconnectEverywhere.
  ///
  /// In en, this message translates to:
  /// **'All my devices'**
  String get panoptoDisconnectEverywhere;

  /// No description provided for @panoptoDisconnectEverywhereBody.
  ///
  /// In en, this message translates to:
  /// **'Panopto is asked to cancel the sign-in, and every device stops looking.'**
  String get panoptoDisconnectEverywhereBody;

  /// No description provided for @panoptoPairTitle.
  ///
  /// In en, this message translates to:
  /// **'Use Panopto here'**
  String get panoptoPairTitle;

  /// No description provided for @panoptoPairWaiting.
  ///
  /// In en, this message translates to:
  /// **'Open LecCheck on {device}. It shows a code to confirm this device.'**
  String panoptoPairWaiting(String device);

  /// No description provided for @panoptoPairCheck.
  ///
  /// In en, this message translates to:
  /// **'Check that {device} shows this code, then tap Allow there.'**
  String panoptoPairCheck(String device);

  /// No description provided for @panoptoPairDenied.
  ///
  /// In en, this message translates to:
  /// **'{device} didn\'t allow it.'**
  String panoptoPairDenied(String device);

  /// No description provided for @panoptoPairExpired.
  ///
  /// In en, this message translates to:
  /// **'The request ended. Try again.'**
  String get panoptoPairExpired;

  /// No description provided for @panoptoPairDone.
  ///
  /// In en, this message translates to:
  /// **'Panopto is ready on this device.'**
  String get panoptoPairDone;

  /// No description provided for @panoptoAllowTitle.
  ///
  /// In en, this message translates to:
  /// **'Use Panopto on {device}?'**
  String panoptoAllowTitle(String device);

  /// No description provided for @panoptoAllowBody.
  ///
  /// In en, this message translates to:
  /// **'Allow only if {device} shows this code. It gets your Panopto setup and sign-in.'**
  String panoptoAllowBody(String device);

  /// No description provided for @panoptoAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get panoptoAllow;

  /// No description provided for @panoptoDeny.
  ///
  /// In en, this message translates to:
  /// **'Deny'**
  String get panoptoDeny;

  /// No description provided for @panoptoAllowed.
  ///
  /// In en, this message translates to:
  /// **'Panopto is ready on {device}.'**
  String panoptoAllowed(String device);

  /// No description provided for @panoptoRemoved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Removed 1 link} other{Removed {count} links}}'**
  String panoptoRemoved(int count);

  /// No description provided for @panoptoAskGroup.
  ///
  /// In en, this message translates to:
  /// **'Which group\'s recordings are yours?'**
  String get panoptoAskGroup;

  /// No description provided for @panoptoAskFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose its Panopto folder'**
  String get panoptoAskFolder;

  /// No description provided for @panoptoFolder.
  ///
  /// In en, this message translates to:
  /// **'Panopto folder'**
  String get panoptoFolder;

  /// No description provided for @panoptoFolderAuto.
  ///
  /// In en, this message translates to:
  /// **'Found by the course number at the next look'**
  String get panoptoFolderAuto;

  /// No description provided for @panoptoFolderNone.
  ///
  /// In en, this message translates to:
  /// **'None: this course isn\'t looked for'**
  String get panoptoFolderNone;

  /// No description provided for @panoptoFolderChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get panoptoFolderChange;

  /// No description provided for @panoptoFolderSearch.
  ///
  /// In en, this message translates to:
  /// **'Course number or name'**
  String get panoptoFolderSearch;

  /// No description provided for @panoptoFolderLink.
  ///
  /// In en, this message translates to:
  /// **'Or paste the folder\'s link from Panopto'**
  String get panoptoFolderLink;

  /// No description provided for @panoptoFolderLinkInvalid.
  ///
  /// In en, this message translates to:
  /// **'That isn\'t a Panopto folder link.'**
  String get panoptoFolderLinkInvalid;

  /// No description provided for @panoptoFolderNotFound.
  ///
  /// In en, this message translates to:
  /// **'No folder found.'**
  String get panoptoFolderNotFound;

  /// No description provided for @panoptoFolderAutoOption.
  ///
  /// In en, this message translates to:
  /// **'Find it by the course number'**
  String get panoptoFolderAutoOption;

  /// No description provided for @panoptoFolderNoneOption.
  ///
  /// In en, this message translates to:
  /// **'No folder'**
  String get panoptoFolderNoneOption;

  /// No description provided for @panoptoGroupQuestion.
  ///
  /// In en, this message translates to:
  /// **'{meeting}: several groups are recorded at this time. Whose recordings are yours?'**
  String panoptoGroupQuestion(String meeting);

  /// No description provided for @panoptoGroupOption.
  ///
  /// In en, this message translates to:
  /// **'Group {group}'**
  String panoptoGroupOption(String group);

  /// No description provided for @panoptoHintLinks.
  ///
  /// In en, this message translates to:
  /// **'Suggested by the links you pasted'**
  String get panoptoHintLinks;

  /// No description provided for @panoptoHintRoom.
  ///
  /// In en, this message translates to:
  /// **'Suggested by the room'**
  String get panoptoHintRoom;

  /// No description provided for @panoptoGroupChosen.
  ///
  /// In en, this message translates to:
  /// **'{meeting}: group {group}'**
  String panoptoGroupChosen(String meeting, String group);

  /// No description provided for @panoptoLookCourse.
  ///
  /// In en, this message translates to:
  /// **'Look now'**
  String get panoptoLookCourse;

  /// No description provided for @panoptoFoundMark.
  ///
  /// In en, this message translates to:
  /// **'Found in Panopto'**
  String get panoptoFoundMark;

  /// No description provided for @panoptoAskFindTitle.
  ///
  /// In en, this message translates to:
  /// **'Let Panopto find it?'**
  String get panoptoAskFindTitle;

  /// No description provided for @panoptoAskFindBody.
  ///
  /// In en, this message translates to:
  /// **'You removed the link. LecCheck can fill in this class\'s recording from Panopto, or leave it empty.'**
  String get panoptoAskFindBody;

  /// No description provided for @panoptoFindHere.
  ///
  /// In en, this message translates to:
  /// **'Find in Panopto'**
  String get panoptoFindHere;

  /// No description provided for @panoptoNotSetUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Panopto isn\'t set up yet'**
  String get panoptoNotSetUpTitle;

  /// No description provided for @panoptoNotSetUpBody.
  ///
  /// In en, this message translates to:
  /// **'LecCheck can find each class\'s recording in your university\'s Panopto and fill in its link. Setting it up takes about 3 minutes, once, on one device.'**
  String get panoptoNotSetUpBody;

  /// No description provided for @panoptoNotHereTitle.
  ///
  /// In en, this message translates to:
  /// **'Panopto is set up on {device}'**
  String panoptoNotHereTitle(String device);

  /// No description provided for @panoptoExpiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Panopto\'s sign-in expired'**
  String get panoptoExpiredTitle;

  /// No description provided for @panoptoFoundHere.
  ///
  /// In en, this message translates to:
  /// **'Found this class\'s recording in Panopto'**
  String get panoptoFoundHere;

  /// No description provided for @panoptoLinkMatches.
  ///
  /// In en, this message translates to:
  /// **'Your link is this class\'s recording in Panopto'**
  String get panoptoLinkMatches;

  /// No description provided for @panoptoReplaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace your link?'**
  String get panoptoReplaceTitle;

  /// No description provided for @panoptoReplaceBody.
  ///
  /// In en, this message translates to:
  /// **'Panopto has another recording for this class: {name}.'**
  String panoptoReplaceBody(String name);

  /// No description provided for @panoptoKeepMine.
  ///
  /// In en, this message translates to:
  /// **'Keep mine'**
  String get panoptoKeepMine;

  /// No description provided for @panoptoReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get panoptoReplace;

  /// No description provided for @panoptoWhichGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Which group are you in?'**
  String get panoptoWhichGroupTitle;

  /// No description provided for @panoptoNothingTitle.
  ///
  /// In en, this message translates to:
  /// **'No recording for this class'**
  String get panoptoNothingTitle;

  /// No description provided for @panoptoWhyNotOver.
  ///
  /// In en, this message translates to:
  /// **'The class isn\'t over yet.'**
  String get panoptoWhyNotOver;

  /// No description provided for @panoptoWhyProcessing.
  ///
  /// In en, this message translates to:
  /// **'Its recording is still being recorded or processed. Try again later.'**
  String get panoptoWhyProcessing;

  /// No description provided for @panoptoWhyNoRecording.
  ///
  /// In en, this message translates to:
  /// **'Nothing of this course was recorded at its time.'**
  String get panoptoWhyNoRecording;

  /// No description provided for @panoptoWhyOtherGroup.
  ///
  /// In en, this message translates to:
  /// **'Only another group\'s recording is at its time. You can change the group on the course page.'**
  String get panoptoWhyOtherGroup;

  /// No description provided for @panoptoWhyOtherType.
  ///
  /// In en, this message translates to:
  /// **'Only a recording of another kind (like a practice instead of a lecture) is at its time.'**
  String get panoptoWhyOtherType;

  /// No description provided for @panoptoWhyUsedElsewhere.
  ///
  /// In en, this message translates to:
  /// **'The recording at its time fits another class better.'**
  String get panoptoWhyUsedElsewhere;

  /// No description provided for @panoptoWhyCanceled.
  ///
  /// In en, this message translates to:
  /// **'The class is canceled.'**
  String get panoptoWhyCanceled;

  /// No description provided for @panoptoWhyNotRecorded.
  ///
  /// In en, this message translates to:
  /// **'This meeting is set as never recorded. You can change that when you edit the course.'**
  String get panoptoWhyNotRecorded;

  /// No description provided for @panoptoWhyNoFolder.
  ///
  /// In en, this message translates to:
  /// **'The course has no Panopto folder. Choose one on the course page.'**
  String get panoptoWhyNoFolder;

  /// No description provided for @panoptoPickRecording.
  ///
  /// In en, this message translates to:
  /// **'Pick a recording'**
  String get panoptoPickRecording;

  /// No description provided for @panoptoPickTitle.
  ///
  /// In en, this message translates to:
  /// **'Recordings on {date}'**
  String panoptoPickTitle(String date);

  /// No description provided for @panoptoGroupChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get panoptoGroupChange;

  /// No description provided for @panoptoGroupChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose group'**
  String get panoptoGroupChoose;

  /// No description provided for @panoptoGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'{meeting}: whose recordings are yours?'**
  String panoptoGroupTitle(String meeting);

  /// No description provided for @panoptoGroupOnlyOne.
  ///
  /// In en, this message translates to:
  /// **'Only one group is recorded at its times.'**
  String get panoptoGroupOnlyOne;

  /// No description provided for @panoptoGroupNoneFound.
  ///
  /// In en, this message translates to:
  /// **'No group names in its recordings.'**
  String get panoptoGroupNoneFound;

  /// No description provided for @panoptoGroupNone.
  ///
  /// In en, this message translates to:
  /// **'No group'**
  String get panoptoGroupNone;

  /// No description provided for @panoptoLeaveEmpty.
  ///
  /// In en, this message translates to:
  /// **'Leave empty'**
  String get panoptoLeaveEmpty;

  /// No description provided for @panoptoFindIt.
  ///
  /// In en, this message translates to:
  /// **'Let Panopto find it'**
  String get panoptoFindIt;

  /// No description provided for @panoptoAskFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Was it the wrong recording?'**
  String get panoptoAskFoundTitle;

  /// No description provided for @panoptoAskFoundBody.
  ///
  /// In en, this message translates to:
  /// **'You removed the link Panopto found. If it was wrong, LecCheck won\'t fill this class again; you can still paste a link.'**
  String get panoptoAskFoundBody;

  /// No description provided for @panoptoRemoveIt.
  ///
  /// In en, this message translates to:
  /// **'Yes, remove it'**
  String get panoptoRemoveIt;

  /// No description provided for @panoptoPutBack.
  ///
  /// In en, this message translates to:
  /// **'Put it back'**
  String get panoptoPutBack;

  /// No description provided for @panoptoIntroTitle.
  ///
  /// In en, this message translates to:
  /// **'Recordings from Panopto'**
  String get panoptoIntroTitle;

  /// No description provided for @panoptoIntroSetUp.
  ///
  /// In en, this message translates to:
  /// **'Set it up'**
  String get panoptoIntroSetUp;

  /// No description provided for @panoptoIntroLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get panoptoIntroLater;

  /// No description provided for @newerDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Update LecCheck to open your data'**
  String get newerDataTitle;

  /// No description provided for @newerDataBody.
  ///
  /// In en, this message translates to:
  /// **'Your data was last opened by a newer LecCheck than this one ({version}). It\'s safe, and nothing in it was changed: update LecCheck and it opens as you left it.'**
  String newerDataBody(String version);

  /// No description provided for @newerDataAltStore.
  ///
  /// In en, this message translates to:
  /// **'Update LecCheck in AltStore or SideStore.'**
  String get newerDataAltStore;

  /// No description provided for @newerDataNotFound.
  ///
  /// In en, this message translates to:
  /// **'No newer LecCheck was found. Install the newest one from the download page.'**
  String get newerDataNotFound;

  /// No description provided for @newerDataDownloadPage.
  ///
  /// In en, this message translates to:
  /// **'Download page'**
  String get newerDataDownloadPage;

  /// No description provided for @recoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'LecCheck can\'t open your data'**
  String get recoveryTitle;

  /// No description provided for @recoveryDamaged.
  ///
  /// In en, this message translates to:
  /// **'The file with your data on this device is damaged. Whatever you choose here, the damaged file is kept.'**
  String get recoveryDamaged;

  /// No description provided for @recoveryFailed.
  ///
  /// In en, this message translates to:
  /// **'Something stopped LecCheck from opening your data. If this device is low on space, free some and try again. Your data is still here.'**
  String get recoveryFailed;

  /// No description provided for @recoveryCanRepair.
  ///
  /// In en, this message translates to:
  /// **'Everything in it can still be read, so LecCheck can repair it without losing anything.'**
  String get recoveryCanRepair;

  /// No description provided for @recoveryHasBackup.
  ///
  /// In en, this message translates to:
  /// **'You can go back to the automatic backup from {when}. Changes made after it may be missing.'**
  String recoveryHasBackup(String when);

  /// No description provided for @recoveryAccount.
  ///
  /// In en, this message translates to:
  /// **'What you synced to your account comes back too.'**
  String get recoveryAccount;

  /// No description provided for @recoveryBeforeUpdate.
  ///
  /// In en, this message translates to:
  /// **'LecCheck can go back to your data as it was before the update.'**
  String get recoveryBeforeUpdate;

  /// No description provided for @recoveryRestoreBeforeUpdate.
  ///
  /// In en, this message translates to:
  /// **'Restore the data from before the update'**
  String get recoveryRestoreBeforeUpdate;

  /// No description provided for @recoveryRepair.
  ///
  /// In en, this message translates to:
  /// **'Repair'**
  String get recoveryRepair;

  /// No description provided for @recoveryRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore the backup'**
  String get recoveryRestore;

  /// No description provided for @recoveryTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get recoveryTryAgain;

  /// No description provided for @recoveryOtherBackups.
  ///
  /// In en, this message translates to:
  /// **'Choose a backup'**
  String get recoveryOtherBackups;

  /// No description provided for @recoveryStartEmpty.
  ///
  /// In en, this message translates to:
  /// **'Start without a backup'**
  String get recoveryStartEmpty;

  /// No description provided for @recoveryStartEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Start without a backup?'**
  String get recoveryStartEmptyTitle;

  /// No description provided for @recoveryStartEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'LecCheck starts empty on this device. The old file and the automatic backups are kept.'**
  String get recoveryStartEmptyBody;

  /// No description provided for @recoverySaveCopy.
  ///
  /// In en, this message translates to:
  /// **'Save a copy of the file'**
  String get recoverySaveCopy;

  /// No description provided for @recoveryDidNotWork.
  ///
  /// In en, this message translates to:
  /// **'That didn\'t work. Close LecCheck, open it and try again.'**
  String get recoveryDidNotWork;

  /// No description provided for @welcomeBackups.
  ///
  /// In en, this message translates to:
  /// **'This device has automatic backups'**
  String get welcomeBackups;

  /// No description provided for @welcomeRestoreBackup.
  ///
  /// In en, this message translates to:
  /// **'Restore a backup'**
  String get welcomeRestoreBackup;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'he'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'he':
      return AppLocalizationsHe();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
