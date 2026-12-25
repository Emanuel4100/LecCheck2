---
name: hebrew-strings
description: Write or fix LecCheck's Hebrew the way its owner does. Use whenever a Hebrew text is added, translated, reviewed or changed - app_he.arb, the Windows setup's `he.` messages in leccheck.iss, notifications, the Android widget - including when a feature only adds an English string, since its Hebrew has to come with it.
---

# LecCheck's Hebrew

The reader is an Israeli student glancing at a phone between classes. The Hebrew must
read as if the app was written in Hebrew. The usual failure is a correct translation that
keeps English's sentence shape.

`references/owner-edits.md` has the owner's own corrections, before and after. Read it
first: where it and this page disagree, it wins, and the newest round wins over older ones.

## Steps

1. **See where the text shows.** Find the key in `app/lib`: a button, title, hint, body or
   error? What is above it, and what does the button under it say? What can a placeholder
   hold (`{date}` may start with "יום")? English "Clear" or "Open" can't be translated
   without this.
2. **Say it in Hebrew, from the situation.** Put the English away and write what you would
   tell a friend looking at that screen. Then compare with the English: the same facts,
   promises, warnings and conditions, nothing added. "Whatever you choose here" stays
   בכל אפשרות שתבחר, and "this device" stays במכשיר הזה: short never means losing a clause,
   a noun or a qualifier, not even to save a line on screen. What may go is repetition: a
   second אותו, or שלידו where the buttons are in plain sight.
3. **Match the neighbours.** Look for the same word in `app_he.arb`; one thing has one name.
4. **Read it alone, as a student would.** Rewrite it if it only makes sense next to the
   English, needs a second reading, or can lose words without losing meaning.
5. **Run the checker:** `python3 .claude/skills/hebrew-strings/scripts/check_hebrew.py KEY…`
   (no keys: all strings), after every edit of an ARB file. Fix each ERROR and look at each
   note, then run `flutter gen-l10n` in `app/`.
6. **Report by key:** old → new for every string changed, and separately the ones to look
   at on a screen: a masculine form addressing the student, a verb or adjective that depends
   on a placeholder's gender, or a text in a tight place (button, chip, tab, widget,
   notification) that got longer. Those need a screenshot, not only a reading.
7. **The owner reviews before a push,** on the Hebrew review page. Only new or changed
   strings go there. Afterwards add their edits to `references/owner-edits.md`, and change
   a rule here if they contradict it.

## Voice

| Where | Form | Example |
|---|---|---|
| Button, chip or menu item that does something | Short imperative, masculine singular; never a noun phrase (שחזור הגיבוי, בחירת גיבוי) | תקן, נסה שוב, בחר גיבוי, שחזר גיבוי, שמור עותק של הקובץ |
| Title that asks | Infinitive | להחליף את הקישור שלך? |
| The buttons answering it | Infinitive, or the action itself | להחליף / להשאיר את שלי |
| Name of a setting, section or screen | Noun | כיוון הלוח השבועי |
| What the student did | First person | נכחתי, פספסתי |
| State of a class | Short passive or adjective | בוטל, לא סומן, ממתין לסימון |
| Field error | Imperative | הזן שם לסמסטר |
| Explanation | Plain statement, or אפשר | אפשר לנסות שוב מחר. |
| Error or recovery text | What happened, then what to do, directly | סגור את LecCheck, פתח אותו ונסה שוב. |

- Speak to one student, always: שלך, נכחת, פספסת, תבחר. Never שלכם or סמנו in a new or
  changed text. Older strings still use the plural; change those when you touch them.
- No hedging or filler: כדאי only when the English really suggests ("you may want to",
  "it's worth"). "Check your connection" is an instruction: בדוק את החיבור.
- Idiomatic, not word for word: name the thing and give it a verb. "What you synced to your
  account comes back too" is גם הנתונים שסונכרנו לחשבון שלך יחזרו, not גם מה שכבר סונכרן.
- LecCheck is masculine: יכול, מוצא, ייפתח, אותו. האפליקציה is feminine.
- Everyday words: לא נמצאה rather than לא שם, פג תוקף rather than פגה. No bureaucratic
  Hebrew (הנך, אנא, באפשרותך, על מנת).
- Hebrew likes verbs and short sentences. Split a long English sentence instead of
  chaining ש־ clauses.

## Words

| English | Hebrew |
|---|---|
| class, session (in a sentence) | שיעור |
| session, meeting (an item that is counted or edited) | מפגש |
| Home / Week / Courses / Stats | בית / שבוע / קורסים / סטטיסטיקה |
| the week view, in a sentence | הלוח השבועי |
| mark (verb / noun) | לסמן / סימון |
| attended / missed / skipped | נכחתי / פספסתי / דילגתי |
| recording / summary | הקלטה / סיכום |
| backup / restore | גיבוי / לשחזר |
| sync / account / sign in / sign out | סנכרון / חשבון / להתחבר / להתנתק |
| device | מכשיר |
| release page, download page | דף הגרסה, דף ההורדות |

Panopto, Google, Flatpak and other product names stay in Latin letters.

## Mechanics

- **Critical: ICU syntax is code.** Never drop, reorder or alter braces, placeholders
  ({when}, {count}), `plural`/`select` or their branches. Only the words inside a branch
  are translated.
- Every branch in the English, in the current Hebrew or in the reviewed text stays: `=0`,
  `=1`, `=2`, `other`. Hebrew may have `=2` where English doesn't (שני שיעורים, שבועיים):
  keep it. Only the owner's own edit of that string removes a branch.
- The number one follows its noun: שיעור אחד.
- LecCheck is written exactly so, in Latin letters: never transliterated, translated or
  respelled (LeeCheek).
- Hyphen between a prefix and Latin letters, digits or a placeholder: ב-Panopto, ב-{time}.
  The owner writes it before a Hebrew-starting placeholder too (מ-{when});
  earlyAttendedBody's ב{date} was agreed separately and stays.
- A placeholder can be masculine or feminine, one or many: build the sentence so its verb
  agrees with a word you wrote (הקורס {course} נוצר).
- Quotes "…", ellipsis …, no double spaces. A full stop after sentences, none on buttons
  and titles.
- A plural or select in a right-to-left box or a PDF *looks* reversed (`}}` first, `count{`)
  while the text is fine. Judge it in the ARB file with the checker, and never copy it back
  from a PDF or a picture. The review page shows these texts left to right.
- Mixed directions: keep Latin words and numbers apart, and don't start a sentence with
  several Latin words in a row.
