# Chatbot import: what was found

Looked into on 2026-12-26, on branch `2.6.0` (`131dbd0`).

## Answers tried on the app's reader

| The answer has | Today |
|---|---|
| A course named חדו"א, or a lecturer ד"ר לוי, with a plain quote mark | refused |
| The same with the Hebrew sign ״ | read |
| A course number or a room as a number, without quotes | refused |
| A comma or a comment left at the end | refused |
| Curly quotes | refused |
| The week starting on Saturday | refused |
| No format line, or the version in quotes | refused |
| One course without meetings, among good ones | all refused |
| "Sunday" with a capital, a Hebrew day name | asks for the day |
| Times as 10:00:00 | asks for the times |

Tried with a throwaway test on made-up answers, not on answers from real chatbots.

## Compared with what LecCheck can keep

- Never asked for: contacts and emails, the course website, meeting links, a class's own
  first and last date, days off, required attendance, never recorded.
- An every-other-week class always counts from the semester's first week, so one that
  starts in the second week lands on the wrong weeks.
- A semester made by hand adds the holidays (on by default in Israel); an imported one
  doesn't.
- The instructions are about 2,800 characters, in English.

## Opening a chatbot with the instructions typed in

Not dependable, so LecCheck keeps copying them:

- ChatGPT: `?q=` and `?prompt=` are reported to fill the box, but they aren't documented.
  Reports differ on whether the message is also sent, which would send it without the
  picture. ([forum](https://community.openai.com/t/query-parameters-in-chatgpt/1027747),
  [Tenable](https://www.tenable.com/security/research/tra-2025-22))
- Claude: documented for the desktop app
  ([help](https://support.claude.com/en/articles/14729294-open-claude-desktop-with-a-link));
  reports about the website are mixed.
- Gemini: nothing found.

Not tried on a phone.
