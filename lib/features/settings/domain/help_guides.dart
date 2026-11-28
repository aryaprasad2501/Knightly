/// Help Center content: short offline guides and a FAQ, written in the app
/// (no website). Plain Dart so it can be tested and searched.
library;

/// One part of a guide: a heading and a paragraph.
typedef HelpPart = ({String heading, String body});

/// What a guide is about; the screen picks the icon from it.
enum HelpTopic {
  basics,
  missions,
  repeats,
  habits,
  trackers,
  sleep,
  wishlist,
  places,
  widgets,
  sync,
  backup,
  looks,
}

class HelpGuide {
  const HelpGuide({required this.topic, required this.title, required this.summary, required this.parts});

  final HelpTopic topic;
  final String title;
  final String summary;
  final List<HelpPart> parts;

  /// Whether every word of [query] appears somewhere in the guide.
  bool matches(String query) => helpMatches(query, [
    title,
    summary,
    for (final p in parts) ...[p.heading, p.body],
  ]);
}

typedef HelpQuestion = ({String question, String answer});

/// Every word of [query] (case-insensitive) appears in one of [texts].
/// An empty query matches everything.
bool helpMatches(String query, Iterable<String> texts) {
  final words = query.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  if (words.isEmpty) return true;
  final all = texts.join(' ').toLowerCase();
  return words.every(all.contains);
}

const helpGuides = <HelpGuide>[
  HelpGuide(
    topic: HelpTopic.basics,
    title: 'Getting around',
    summary: 'The dock, the + button, search and Settings.',
    parts: [
      (
        heading: 'The dock',
        body:
            'Home sits in the middle of the dock at the bottom; Tasks, Calendar, Track and Insights sit '
            'around it. Each tab remembers where you were.',
      ),
      (
        heading: 'Adding things',
        body:
            'On Home, the floating + opens a panel of everything you can add. Drag the + wherever suits '
            'your thumb; it stays there. Other tabs have their own add button.',
      ),
      (
        heading: 'Search and Settings',
        body:
            'The magnifier at the top right searches missions, habits, events, routines, foods, Home care, '
            'workouts and your wishlist. The gear next to it opens Settings.',
      ),
      (
        heading: 'Switching modules off',
        body:
            'Settings › Modules turns off the parts you do not use. Their data is kept; switch them on '
            'again any time.',
      ),
    ],
  ),
  HelpGuide(
    topic: HelpTopic.missions,
    title: 'Missions and checklists',
    summary: 'Due days, priorities, projects, order and deleting.',
    parts: [
      (
        heading: 'A mission',
        body:
            'Give it a name and, if you like, a due day, a time, a priority, a project and notes. A '
            'checklist inside a mission keeps its steps together.',
      ),
      (
        heading: 'Order',
        body:
            'Missions are sorted automatically. Long-press one and drag it to put a day in your own order; '
            'that order stays until you change it.',
      ),
      (
        heading: 'Deleting',
        body:
            'Swipe a mission away to delete it. Undo brings it straight back; later, Settings › Recycle Bin '
            'can restore it.',
      ),
    ],
  ),
  HelpGuide(
    topic: HelpTopic.repeats,
    title: 'How repeats work',
    summary: 'Repeating missions and events, and editing one or all.',
    parts: [
      (
        heading: 'Kinds of repeat',
        body:
            'Every N days, on chosen weekdays (Monday to Friday is one tap), on a day of the month, or '
            'once a year. A month too short for the chosen day uses its last day.',
      ),
      (
        heading: 'Finishing late',
        body:
            'When you complete a repeating mission, the next one is placed on the next repeat day after '
            'today, so finishing late never leaves the next one in the past.',
      ),
      (
        heading: 'Editing a repeating mission',
        body:
            'Saving asks how far the change goes. "This one only" makes it a one-off and leaves the series '
            'as it was. "This and future ones" changes what comes next. "All, including past ones" also '
            'renames the finished ones; their dates never move.',
      ),
    ],
  ),
  HelpGuide(
    topic: HelpTopic.habits,
    title: 'Habits',
    summary: 'Schedules, checking in, notes, streaks and the year view.',
    parts: [
      (
        heading: 'Build or quit',
        body:
            'A habit is something to build or something to quit, every day, on chosen days, or a number of '
            'times a week. On a times-a-week habit, days off count as rest, not as missed.',
      ),
      (
        heading: 'Checking in',
        body:
            'Tap a habit to check in for today. Use the week strip to check in for an earlier day this '
            'week; long-press a day there to add a note.',
      ),
      (
        heading: 'Year view',
        body:
            'Open a habit and tap Year view: every day of the last year as a square, with your current and '
            'best streak and your best month. Insights › Habit year shows all habits together.',
      ),
      (
        heading: 'Order',
        body:
            'Reorder in the Habits section puts habits in your order; Arrange at the top of Track orders '
            'Track\'s sections.',
      ),
    ],
  ),
  HelpGuide(
    topic: HelpTopic.trackers,
    title: 'Water, workouts, food and Home care',
    summary: 'The trackers on Track and their details pages.',
    parts: [
      (
        heading: 'Logging',
        body:
            'Each tracker on Track logs in a tap or two: a drink, a workout with its sets, a meal from your '
            'foods, a Home care job done. Earlier days can be filled in too.',
      ),
      (
        heading: 'Details pages',
        body:
            'Tap a tracker\'s header for its details page: history, charts, streaks and averages over the '
            'range you choose.',
      ),
      (
        heading: 'Workout templates',
        body: 'Save a finished workout as a template, then start the next one from it.',
      ),
      (
        heading: 'Evening review',
        body:
            'From 7 pm, Home shows the evening review: what you did against what you planned, open missions '
            'to move to tomorrow, and how the day was. Reviews feed Insights\' weekly review.',
      ),
    ],
  ),
  HelpGuide(
    topic: HelpTopic.sleep,
    title: 'Sleep',
    summary: 'Logging nights yourself, or letting the phone notice.',
    parts: [
      (
        heading: 'By hand',
        body:
            'Log a night with its bedtime and wake time. A night belongs to the morning it ended. You can '
            'edit or delete any night.',
      ),
      (
        heading: 'Automatically',
        body:
            'On the Sleep page, turn on "Detect sleep automatically" and allow "Physical activity". The '
            'phone (Google Play services) notices when you sleep, and the night appears the next time you '
            'open Knightly.',
      ),
      (
        heading: 'What it never does',
        body:
            'A detected night never replaces one you entered. Afternoon naps are left out. The switch is '
            'per phone.',
      ),
    ],
  ),
  HelpGuide(
    topic: HelpTopic.wishlist,
    title: 'Wishlist and budget',
    summary: 'Items, statuses, categories and the monthly budget.',
    parts: [
      (
        heading: 'Items',
        body:
            'Each item has a price, a quantity, an optional category, a link and notes. Tap its status to '
            'move it along: Want, Planned, Bought.',
      ),
      (
        heading: 'Budget',
        body:
            'Set a monthly budget to see what is bought and what is planned against it. Insights\' weekly '
            'review shows what you bought that week.',
      ),
    ],
  ),
  HelpGuide(
    topic: HelpTopic.places,
    title: 'Places and arrival reminders',
    summary: 'Home, office and more, with a reminder when you arrive.',
    parts: [
      (
        heading: 'Marking a place',
        body:
            'Stand there and tap Set in Settings › Places. Knightly never asks for an address, and the '
            'location never leaves the phone.',
      ),
      (
        heading: 'Arriving',
        body:
            'Arriving brings that place\'s reminder; at home, the Home care jobs that are due. Android needs '
            'the location permission "Allow all the time" for this.',
      ),
    ],
  ),
  HelpGuide(
    topic: HelpTopic.widgets,
    title: 'Home-screen widgets',
    summary: 'Today, Missions, Habits, Water and Next event.',
    parts: [
      (
        heading: 'Adding one',
        body:
            'Long-press an empty spot on your phone\'s home screen, choose Widgets, find Knightly and drag '
            'one out.',
      ),
      (
        heading: 'Which ones',
        body:
            '"Knightly · Today" shows your progress and two lines you choose in Settings › Home-screen '
            'widget. The small ones show missions done, habits done, water today, or your next event.',
      ),
    ],
  ),
  HelpGuide(
    topic: HelpTopic.sync,
    title: 'Google sign-in and sync',
    summary: 'Optional: a copy in your own Google account.',
    parts: [
      (
        heading: 'Optional',
        body:
            'Knightly works fully without an account. Signing in (top of Settings) keeps a copy of your '
            'data in your own Google account, so a reinstall or a new phone gets it back.',
      ),
      (
        heading: 'How it syncs',
        body:
            'Changes go up and come down by themselves while you are online; offline changes wait and go '
            'later. If the same thing changed in two places, the newer change wins.',
      ),
      (
        heading: 'Stopping',
        body:
            'Signing out keeps everything on this phone. Delete account on the account page removes the '
            'copy in your Google account; you choose whether this phone keeps its data.',
      ),
    ],
  ),
  HelpGuide(
    topic: HelpTopic.backup,
    title: 'Backup, restore and the Recycle Bin',
    summary: 'A file you keep, and getting deleted things back.',
    parts: [
      (
        heading: 'Backup',
        body:
            'Settings › Backup & restore saves everything to one file, wherever you choose: this phone, an '
            'SD card or a USB drive. Nothing is uploaded.',
      ),
      (
        heading: 'Restore',
        body:
            'Pick a backup file. It is checked completely first, and you see what it holds before anything '
            'changes. Restoring replaces the data on this phone.',
      ),
      (
        heading: 'Recycle Bin',
        body:
            'Deleted missions, projects, habits, events, routines, workouts, foods, Home care jobs and '
            'wishlist items wait in Settings › Recycle Bin, to restore or delete for good.',
      ),
    ],
  ),
  HelpGuide(
    topic: HelpTopic.looks,
    title: 'Themes and smooth running',
    summary: 'Dark Knight, Shadow Cat, Low mode and Reduce motion.',
    parts: [
      (
        heading: 'Themes',
        body: 'Two themes, each its own world: Dark Knight and Shadow Cat. Switch at the top of Settings.',
      ),
      (
        heading: 'On an older phone',
        body:
            'Low mode lightens the effects; Live backdrop can be switched off; Reduce motion keeps movement '
            'to a minimum. Everything still works.',
      ),
    ],
  ),
];

const helpFaq = <HelpQuestion>[
  (
    question: 'Does Knightly need the internet?',
    answer: 'No. Everything works offline. Only the optional Google sync uses the internet.',
  ),
  (
    question: 'Where is my data kept?',
    answer:
        'On this phone, in Knightly\'s own storage. A copy goes to your Google account only if you sign '
        'in, and to a file only when you make a backup.',
  ),
  (
    question: 'I deleted something by mistake.',
    answer: 'Tap Undo right away, or restore it from Settings › Recycle Bin.',
  ),
  (
    question: 'Reminders do not come.',
    answer:
        'Check Settings › Notifications: reminders on, the permission allowed, and "Alarms & reminders" '
        'allowed for exact times. Some phones also stop apps in the background; allow Knightly there.',
  ),
  (
    question: 'I moved to a new phone.',
    answer:
        'Sign in with the same Google account, or restore a backup file from Settings › Backup & restore.',
  ),
  (
    question: 'Can I use pounds, ounces or feet?',
    answer:
        'Yes: Settings › Units sets water (ml or fl oz), weight (kg or lb) and height (cm or ft / in) '
        'separately. Only what is shown changes; what you logged stays the same.',
  ),
  (question: 'Can I hide parts I do not use?', answer: 'Yes: Settings › Modules. Their data is kept.'),
  (question: 'Screens feel slow.', answer: 'Turn on Low mode in Settings, and turn off Live backdrop.'),
  (
    question: 'Can I try it with sample data first?',
    answer:
        'Yes: Try with sample data, below. The demo runs on a separate temporary copy with made-up data; '
        'your own data is closed and untouched, nothing syncs or reminds, and leaving wipes the samples.',
  ),
  (
    question: 'Something is broken.',
    answer: 'Use Report a bug at the bottom of this page. Say what you did and what you expected.',
  ),
];
