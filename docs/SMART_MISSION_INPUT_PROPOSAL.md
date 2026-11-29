# Smart mission input: technical proposal

_Status: proposal only, nothing built. 2026-11-29._

The goal: type or speak several missions in one go ("Tomorrow I need to go to the gym at 7 AM, complete
my office presentation, clean my aquarium in the evening, and call Navya at 10 PM"), see what Knightly
understood, correct it, then **Confirm & add**. Everything is built on the existing mission system. There is
no new page, and manual entry stays exactly as it is.

## 1. How missions are created today

| Piece | File | What it does |
|---|---|---|
| Entry point | `tasks/presentation/task_editor_sheet.dart` → `showTaskEditor(context, {task, initialDue, initialProjectId})` | The **one** "New mission" sheet: Mission (title), Notes, Checklist, date chips (No date / Today / Tomorrow / Pick date), Add time, Priority, Project, Repeat, then **Add mission** |
| Callers | `tasks_screen.dart` ("New mission" button via `composeMission`), Home `+` panel (`quick_add_sheet.dart`), Home quick actions and upcoming card, Calendar day agenda, search | All of them open the same sheet |
| Model | `tasks/domain/task.dart` → `TaskDraft(title, notes, priority, projectId, dueDate: CalendarDate?, dueTime: ClockTime?, recurrence)` with `validate()`; title ≤ 200 | Plain Dart |
| Save | `taskActionsProvider.create(draft, checks:)` → `TaskRepository.create` (one transaction per mission) | Drift `tasks` table; sync triggers and reminders (`missionLead`) pick new rows up automatically |
| Lists | `taskBoardProvider`: Today / Upcoming / Anytime by `dueDate` | New rows appear by themselves |

So a parsed mission only has to become a `TaskDraft` and go through `create`. Lists, sync, reminders, search,
the Recycle Bin, Insights and widgets all keep working with **no schema change**.

## 2. Where it plugs in (no separate page)

Inside the existing **New mission** sheet (only when creating, not when editing):

1. **Mic button in the Mission field.** It needs a small `trailing` slot added to `KTextField` (a component
   change, added to the gallery and component test). Tapping it starts speech; the words appear in the field
   as they are recognised, and you can edit them like any typed text.
2. **"Looks like several missions" strip.** As you type (debounced), the parser runs on the field's text. When
   it finds more than one mission, or a date/time phrase, a quiet strip appears under the field:
   - **One mission found:** "Understood: Tomorrow · 7:00 AM · Apply". Apply fills the existing date/time/priority
     chips and trims those words from the title. Nothing is saved; you still tap Add mission.
   - **Several found:** "4 missions found · Review". Review turns the same sheet into the preview below.
3. If you ignore the strip, **Add mission** behaves exactly as today: one mission titled with what you typed.

This keeps manual entry byte-for-byte the same unless you choose to use the strip.

## 3. Preview and confirmation (same sheet)

```
What you said                                         [Edit]
"Tomorrow I need to go to the gym at 7 AM, complete my office
 presentation, clean my aquarium in the evening, and call Navya at 10 PM."

4 missions                                   date from "Tomorrow"
┌ Go to the gym            Mon 30 Nov · 7:00 AM          ✎  ✕ ┐
┌ Complete office presentation   Mon 30 Nov · no time    ✎  ✕ ┐
┌ Clean my aquarium        Mon 30 Nov · "evening" ⚠ no exact time ✎ ✕ ┐
┌ Call Navya               Mon 30 Nov · 10:00 PM         ✎  ✕ ┐

[Cancel]                                     [Confirm & add 4]
```

- **The original text** stays at the top, untouched. Edit puts it back in the field to change and re-read.
- **Each card** shows the title, date, time, priority and project as chips, and lets you remove it (✕).
  ✎ opens the existing mission editor pre-filled, in a "return the draft, don't save" mode (a small new
  parameter on `showTaskEditor`), so editing uses the screen people already know.
- **Highlighted, never guessed:**
  - no date ("No date: stays in Anytime", with a one-tap Today/Tomorrow)
  - part-of-day words with no clock time ("evening"; no time is set)
  - ambiguous words ("kal" can mean yesterday or tomorrow; "next Friday")
  - dates in the past
  - the same mission twice in the list
  - a mission that already exists on that day: shown, and unticked by default
- **Confirm & add N** saves only the remaining cards, in one transaction (`TaskRepository.createMany`), then
  shows one snackbar, "4 missions added · Undo", which moves them all to the Recycle Bin.
- **Cancel** closes without saving anything.

## 4. Understanding the text: options

| Option | Offline | Cost | Privacy | Quality | Fits the hard rules |
|---|---|---|---|---|---|
| **A. On-device parser (plain Dart rules)** | Yes | Free | Nothing leaves the phone | Very good for the common patterns below; deterministic and testable | Yes |
| B. Cloud LLM (Gemini via Firebase AI Logic) | No | Free tier with limits, paid beyond | Your sentence goes to Google | Best on free-form language | **No as written:** rule 2 allows only the optional sync as a cloud service and no paid APIs, so it would need your decision, a new package (`firebase_ai`) and an ARCHITECTURE decision |
| C. On-device LLM (Gemini Nano, ML Kit GenAI) | Yes | Free | On device | Good | Only on a few recent phones (Pixel 9 class and some Samsung); new package; can't be the main path |

**Recommendation: build A now.** It covers the example completely and works in airplane mode, at zero cost and
zero risk. The design keeps a `MissionInterpreter` interface, so B or C can later be added **behind a switch
that is off by default**, with A as the fallback. Any failure (no network, error, timeout) silently falls back
to A, and manual entry is never affected.

### What the on-device parser understands (A)

Pure function: `List<ParsedMission> parseMissions(String text, {required CalendarDate today, required ClockTime now, List<Project> projects})`.
It lives in `tasks/domain/mission_parser.dart`, has no Flutter imports and is unit-tested heavily.

- **Splitting** into missions on commas, ";", new lines, "and", "then" and "also", but only when the next
  part reads like its own mission (it starts with an action word or carries its own date/time). So "buy
  bread and butter" stays one mission and the example splits into four. A card can be split or merged by hand.
- **Filler** removed from titles: "I need to", "I have to", "remind me to", "don't forget to", "please".
  Titles are capitalised, and the rest of the words are kept as typed.
- **Dates:**
  - today, tonight, tomorrow, day after tomorrow
  - weekdays ("on Friday" means the coming Friday; "next Friday" is flagged as ambiguous)
  - "this weekend" (Saturday, flagged)
  - "in 3 days", "in a week"
  - "29 Nov", "5th December", "5/12" (day first, Indian style)
  - Hinglish: aaj, parso; "kal" is flagged
- **Shared date:** a date at the start ("Tomorrow I need to …") applies to every part without its own date,
  and the card says so ("date from 'Tomorrow'"). A part with its own date keeps it.
- **Times:** "at 7", "7 AM", "7:30 pm", "10 PM", "19:00", "noon", "midnight", "7 baje". A bare "at 7" with no
  AM/PM is taken as the next 7 o'clock that hasn't passed on that day, and flagged.
  - Part-of-day words (morning, afternoon, evening, night) **never become a time**. They stay as a highlighted
    note on the card.
  - Recurring phrases ("every day", "every Monday") become the existing repeat rules, and are shown.
- **Priority:** urgent / asap / important / high priority → High; "low priority" → Low.
- **Project:** a word matching an existing project name ("for work", "#Office") is assigned. New projects are
  never created on their own.
- **"Category or module":** v1 creates **missions only**, as the requirement says ("existing mission system").
  It does not create habits, events or water logs. Mapping "drink water" to the Water module could come later
  as a suggestion chip.
- **Duplicates:** same normalised title and date inside one input → flagged once. Against open missions on
  the same day → unticked and labelled.
- **Never invents:** no date unless one was said (or shared from the start), no time unless a clock time was
  said. The sheet's usual "Today" default is **not** applied to parsed missions.

## 5. Voice input

- Android's own `SpeechRecognizer`, through a small `knightly/speech` method channel in `MainActivity.kt`
  (the same pattern as the sleep and support channels). **No new Flutter package is needed.**
  - On Android 13 and later it prefers `SpeechRecognizer.createOnDeviceSpeechRecognizer` when the language
    pack is installed, and otherwise uses the phone's recognizer with `EXTRA_PREFER_OFFLINE`.
  - Language is the phone's (en-IN works well; hi-IN gives Devanagari, which the parser would not understand
    in v1).
  - Partial results stream into the field. Nothing is changed after recognition: the transcript is exactly
    what the recogniser returned, and it's editable.
- **Needs:** `RECORD_AUDIO` permission (asked the first time the mic is tapped), plus a `<queries>` entry for
  `android.speech.RecognitionService` (Android 11+ package visibility). If no recognizer exists, the mic
  button is hidden.
- **Privacy note in the UI:** "Speech is turned into text by your phone's speech service." On many phones
  that is Google's service, which may use the network unless the offline pack is installed. Knightly itself
  sends nothing.
- **Demo mode** gets a stand-in (no microphone), like the other device services.

## 6. Changes, file by file

**New (no schema change, no new packages for option A):**
- `lib/features/tasks/domain/mission_parser.dart`: the parser, `ParsedMission` (draft + source span + flags).
- `lib/features/tasks/application/mission_interpreter.dart`: `MissionInterpreter` interface and provider (A now).
- `lib/features/tasks/presentation/widgets/mission_preview.dart`: the preview cards, flags, Confirm & add.
- `lib/core/platform/speech_input.dart`: `SpeechInput` interface plus the Android channel implementation; a
  fake for tests.
- `android/.../MainActivity.kt`: `knightly/speech` channel (start/stop, partial and final results, errors).
- Tests:
  - `test/features/tasks/mission_parser_test.dart` (dozens of phrasings, including the example)
  - a widget test for the sheet flow (type, review, remove one, confirm, Undo)
  - speech channel fake

**Changed (small, additive):**
- `core/design/components/k_text_field.dart`: optional `trailing` widget (gallery and component test).
- `tasks/presentation/task_editor_sheet.dart`: mic button, the "understood" strip, the preview mode, and a
  "return draft" mode for editing a card. Editing an existing mission is untouched.
- `tasks/data/task_repository.dart` and `application/tasks_providers.dart`: `createMany(List<TaskDraft>)` in one
  transaction; `trashMany` for the batch Undo.
- `AndroidManifest.xml`: `RECORD_AUDIO` and `<queries>` for the recognition service.
- `app/knightly_root.dart`: demo stand-in for speech.
- `settings/domain/help_guides.dart`: a short "Several missions at once" guide.
- Docs: ARCHITECTURE decision, CHANGELOG, TASKS, HANDOFF, REVIEW_LOG.

**Not changed:** database schema, sync tables, reminders, lists, other modules and screens, and the themes.

## 7. Offline, privacy, cost, performance

- **Offline:** typing works fully offline. Voice works offline when the phone's offline speech pack is
  installed; otherwise the mic reports why and typing still works.
- **Privacy:** the parser runs on the phone. Nothing is uploaded, there are no keys, and there's no analytics.
  The original sentence is shown during the preview but **not stored** unless you choose "Keep what I said in
  notes" (an optional toggle, off by default).
- **Cost:** none for option A (no API, no package).
- **Performance:** parsing a sentence is well under a millisecond. It runs debounced (300 ms) and off the
  build path, with no new animations or blur. APK size grows by a few KB.

## 8. Limitations to expect (option A)

- Free-form or unusual phrasings can be split or read wrongly. That is why the preview always shows the
  result, and Merge, Split and Edit are there.
- English and simple Hinglish (romanised) only. Devanagari input would just become titles.
- Part-of-day words give no time (by design), so you set it on the card, or leave it.
- "next Friday", a bare "at 7" and "kal" are flagged rather than guessed.
- No habits, events or other modules in v1: missions only.

## 9. Suggested stages

1. Parser + unit tests (no UI).
2. Typed input: the "understood" strip, preview, Confirm & add, batch Undo, duplicate checks.
3. Voice: the speech channel, permission, mic button, demo stand-in.
4. (Only if you decide) optional cloud or on-device AI behind a switch, with the parser as fallback.

Each stage is analysed, tested, built and pushed like the others.

## 10. Decisions needed from you

1. **Option A only** (offline, free; recommended), or also plan option B (cloud AI; changes the "no paid
   APIs / one cloud service" rule and needs the `firebase_ai` package)?
2. **Microphone permission:** OK to add `RECORD_AUDIO`?
3. Undated missions: leave them in Anytime (proposed), or one tap to put them all on Today?
