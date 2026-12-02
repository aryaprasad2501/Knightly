# Review log

Bookmark: git tag `review-start-2026-11-28` (commit 62d20ac). Everything after it was built
without waiting for answers and is listed here for one review at the end.

See all changes since the bookmark:

```
git log review-start-2026-11-28..HEAD --oneline
git diff review-start-2026-11-28..HEAD --stat
```

| # | Stage | Commit | What to check in the app |
|---|---|---|---|
| 1 | Workouts details page | 36cbf0a | Track > tap the Workouts picture: 7/30/90 days, stats, most trained, sessions |
| 2 | Reminders: missions, water, wind-down, habits | 53c7d06 | Settings > Notifications > What to remind; Coming up list shows them |
| 3 | Swipe tabs, exit confirm, Home + panel, 4 gauges | 924f73b | Swipe on any tab; Back on Home; tap + on Home; briefing gauges |
| 4 | CRUD gaps: past-day habits, water by day | c23346c | Track > habit week dots (past days); Water details > tap a day |

| 5 | Dock styles + Home in the middle + rotation | 13798b6 | Settings > Dock style (try each + both random modes); dock order |
| 6 | Theme fonts + app version | f5fcb4a | Titles/numbers in both themes; Settings > About shows the version |
| 7 | Sounds, home widget, arrival reminders, **release reminder fix** | 792730c | Settings > Sounds; add the Knightly widget; Home care > Reminders > Set home here (check arrival on a real phone); reminders now fire in release |
| 8 | Mission checklists + search | d35161b | Open a mission > Add a step; card shows 1/2; search icon on Missions |
| 9 | Floating Home +, About card | 40f8f42 | Home: + floats over the page; Settings > About |
| 10 | Draggable Home + (remembers place) | 06110e0 | Drag the + on Home, restart: it stays |
| 11 | Briefing gauges clipped + scroll hint | 2c9f1a0 | Home briefing: dots + chevron, swipe the gauges |
| 12 | Yearly events / birthdays | 1d3e0b6 | Calendar > New event > Birthday · yearly |
| 13 | Module widgets | 03755c0 | Long-press home screen > Widgets > Knightly: 5 widgets; tap one opens its module |
| 14 | Places (home + office etc.) | 3f6aa0d | Settings > Places > Add a place here (check arrival on a real phone) |
| 15 | Insights weekly review + sleep/habits link | 8b112d3 | Insights: Weekly review panel under the score |
| 16 | Flutter 3.50 + Gradle 9 upgrade; dock closer to the reference image | 68a14dd | Settings > Dock style: Arc reactor and Crest in both themes |
| 17 | Riverpod 3.5 | 495b1c6 | No visible change; use the app normally |
| 18 | Dock back to the previous look | 62d8f17 | Dock looks as before stage 16 |
| 19 | Dock: redesigned look restored (stage 16 version) | 27dad5b | Dock shows the frame + tall hub again |
| 20 | Workout templates | f064789 | Open a finished workout > Save as template; then Track > Start workout > pick it |
| 21 | More Insights links | b648929 | Insights > Weekly review: lines about workouts/sleep and water/habits (need some weeks of data) |
| 22 | Choose the Today widget's lines | 8e205fc | Settings > Home-screen widget; the widget updates |
| 23 | Sync 1a: change tracking (no visible change) | bcf017e | Nothing to try yet; tests cover it |
| 24 | Sync 1b: sync engine (no visible change) | 2820c36 | Nothing to try yet; test/core/sync covers two phones + one cloud |
| 25 | Sync 2: Continue with Google + Account screen | 4eb5776 | Settings > Continue with Google > sign in with a test-user Gmail; Sign out |
| 26 | Sync 3-4: cloud sync, status, first-sign-in choice, sign-out/delete | f8e6fca | On your phone: sign in, add data, check Firestore console, reinstall, sign in: data returns; Delete account |
| 27 | Release build fix + audit checklist (docs/AUDIT_2026-11-28.md) | 5a9a00f | Work through the audit on your phone |
| 28 | Reorder habits | 0c49ade | Track > Habits > Reorder, drag, Save order |
| 29 | Mission history beyond 200 | c95198a | Missions > Done > Show older missions (only with 200+ done) |
| 30 | Habit check-in notes | 9fe1dc8 | Track > a habit > Add note; long-press a past day dot |
| 31 | Report a bug | 7df92b4 | Build with --dart-define=KNIGHTLY_BUG_EMAIL=your Gmail; Settings > Report a bug |
| 32 | In-app bug report; Track tidy; dock box | 6a400e5 | Publish new firestore.rules; signed in: Settings > Report a bug > Send report; Track; dock on Home |
| 33 | Search everything | 8928056 | Magnifier beside the gear on any tab; try a checklist word or a routine step |
| 34 | Evening review | 3fb38e4 | Home after 7 pm: Move to tomorrow, rate the day, Save; Insights weekly review |
| 35 | Drag missions into order | 6dda827 | Missions > Today: long-press a mission and drag |
| 36 | Edit scope for repeating missions | 5c2c160 | Edit a repeating mission, Save: choose This one only / future / all |
| 37 | Wishlist data (no screens yet) | d17dfb2 | Nothing to try yet; tests cover it |
| 38 | Search as see-through overlay | 13b3bda | Tap the magnifier: bar + results over the dimmed page |
| 39 | Wishlist screens | 92c84e5 | Track > Wishlist: Add item, tap status, Open list, Set a monthly budget, filters, categories |
| 40 | Wishlist everywhere | 32b18dc | Home + > Wishlist item; search an item; delete and restore from Recycle Bin; Insights weekly review |
| 41 | Wishlist picture header | d13810a | Track > Wishlist and its page, in both themes |
| 42 | Habit heatmap | 7920348 | Tap a habit > Year view; Insights > Habit year |
| 43 | Automatic sleep detection | 6d4ec72 | Track > Sleep > Detect sleep automatically; allow Physical activity; next morning the night appears |
| 44 | Welcome tour (onboarding) | 016f964 | Settings > Welcome tour: Next / Back / Skip, Allow reminders on step 5 |
| 45 | Help Center | 9cce43f | Settings > Help: search "repeat", open a guide, open a question, Welcome tour, Report a bug |
| 46 | Demo mode | 4a7dfa1 | Settings > Help > Try with sample data; look around; Leave at the top; your data is back |
| 47 | Units | 5e83b32 | Settings > Units: fl oz, lb, ft / in; then Track > Water, Body stats, a workout set |
| 48 | Classic theme | be03e00 | Settings > choose CLASSIC; walk every tab, a details page, Insights; switch back and forth |
| 49 | Classic polish from the emulator | d409375 | Classic: Home dial, Track title, Insights ticker; Insights > Habit year month letters |
| 50 | Classic frame timing recorded | efada45 | Nothing to try: docs/PERFORMANCE.md › Classic theme |
| 51 | Indian foods | bda188a | Track > Nutrition > add: search maggi, roti, dal, samosa; Indian chips first |
| 52 | Scroll delay fix; workout calories | (this commit) | Scroll Track and Insights fast; set weight, finish a workout, see kcal |
### CRUD audit (2026-11-28)

| Item | Create | View | Edit | Delete |
|---|---|---|---|---|
| Missions | ✓ | ✓ | ✓ | ✓ swipe → Recycle Bin, Undo |
| Projects | ✓ (also from the mission editor) | ✓ | ✓ rename | ✓ Recycle Bin |
| Events | ✓ | ✓ | ✓ (one or all occurrences) | ✓ Recycle Bin |
| Habits | ✓ | ✓ | ✓ | ✓ archive / Recycle Bin |
| Habit check-ins | ✓ today, **past days this week (new)** | ✓ | ✓ | ✓ |
| Routines / steps | ✓ | ✓ | ✓ | ✓ Recycle Bin |
| Routine runs | ✓ | ✓ history | — | ✓ |
| Water drinks | ✓ today, **any past day (new)** | ✓ per day (new) | remove + re-add | ✓ Undo |
| Sleep nights | ✓ any day | ✓ | ✓ | ✓ Undo |
| Workouts / sets | ✓ | ✓ | ✓ | ✓ Recycle Bin |
| Foods | ✓ | ✓ | ✓ | ✓ Recycle Bin |
| Meal entries | ✓ | ✓ | ✓ | ✓ Undo |
| Home care jobs | ✓ | ✓ | ✓ | ✓ Recycle Bin |
| Home care turns | ✓ (also earlier days) | ✓ history | remove + re-add | ✓ Undo |
| Body stats, targets, goals | ✓ | ✓ | ✓ | (settings) |
