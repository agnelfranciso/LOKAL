class WyrPrompt {
  final String a;
  final String b;
  const WyrPrompt(this.a, this.b);
}

class PartyData {
  static const List<String> hotBombCategories = [
    'Pizza toppings',
    'Things in a fridge',
    'Cartoon characters',
    'Countries in Europe',
    'Ice cream flavors',
    'Things at a beach',
    'Sports played with a ball',
    'Animals with tails',
    'Superheroes',
    'Things you find in a school',
    'Breakfast foods',
    'Brands of shoes',
    'Things that are red',
    'Musical instruments',
    'Movies with sequels',
    'Kitchen appliances',
    'Words that rhyme with "cat"',
    'Types of weather',
    'Board games',
    'Excuses for being late',
    'Things in a backpack',
    'Items at a gas station',
    'Desserts',
    'Things that fly',
    'Cities you want to visit',
    'Vegetables',
    'Apps on your phone',
    'Holiday traditions',
    'Camping essentials',
    'Video game titles',
    'Things you plug in',
    'Modes of transport',
  ];

  static const List<String> letterburgLetters = [
    'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L',
    'M', 'N', 'O', 'P', 'R', 'S', 'T', 'V', 'W',
  ];

  static const List<String> truthsFamily = [
    'What is the funniest thing you believed as a kid?',
    'What is your most embarrassing nickname?',
    'If you could only eat one meal forever, what would it be?',
    'What is a talent you wish you had?',
    'Have you ever accidentally called a teacher "Mom" or "Dad"?',
    'What is the weirdest dream you remember having?',
    'What movie always makes you laugh no matter how many times you watch it?',
    'What is the last thing you searched on your phone?',
    'If you had to swap lives with someone in this room, who would it be?',
    'What chore do you secretly hate the most?',
    'What is the worst gift you’ve ever received?',
    'What song do you sing loudly when nobody is listening?',
  ];

  static const List<String> truthsSpicy = [
    'What is the boldest text you’ve ever sent and instantly regretted?',
    'Who in this room do you think has the best style?',
    'What is the biggest lie you told to get out of plans?',
    'Have you ever stalked someone’s profile and accidentally liked an old post?',
    'What is your biggest ick in a dating profile?',
    'What’s a secret opinion about this group you’ve never said aloud?',
    'What’s the most chaotic night out you’ve ever survived?',
    'Who in this room would you trust least with your unlocked phone?',
  ];

  static const List<String> daresFamily = [
    'Do your best impression of someone in this room for 15 seconds.',
    'Talk in a dramatic movie trailer voice until your next turn.',
    'Balance a pillow or shoe on your head for 20 seconds.',
    'Make up a 10-second rap about the person to your left.',
    'Hold a plank for 20 seconds while smiling at everyone.',
    'Act like a robot trying to drink a glass of water.',
    'Speak without using the letter "E" until your next turn.',
    'Do 10 jumping jacks and end with a dramatic superhero landing.',
    'Let the group pick a weird word you must sneak into your next sentence.',
    'Stare at the person across from you for 20 seconds without blinking or laughing.',
  ];

  static const List<String> daresSpicy = [
    'Let the group send one harmless emoji to the 3rd person in your recent chats.',
    'Read the last 3 notes saved in your phone out loud.',
    'Reveal your screen time report from today with no excuses.',
    'Show the most recent photo in your camera roll (no skipping!).',
    'Give everyone in the room a brutally honest one-word vibe check.',
    'Let someone in the group type a funny 4-word status on your phone draft.',
    'Confess your most controversial food or movie take and defend it for 30 seconds.',
  ];

  static const List<String> neverHaveIEverFamily = [
    'Never have I ever laughed so hard I couldn’t breathe.',
    'Never have I ever dropped my phone directly on my face in bed.',
    'Never have I ever walked into the wrong room by mistake.',
    'Never have I ever pretended to understand a joke I completely missed.',
    'Never have I ever eaten food that fell on the floor (5-second rule!).',
    'Never have I ever waved back at someone who wasn’t waving at me.',
    'Never have I ever stayed up past 3 AM binge-watching a show.',
    'Never have I ever lost my keys while holding them in my hand.',
    'Never have I ever accidentally sent a message to the wrong person.',
    'Never have I ever forgotten someone’s name immediately after meeting them.',
    'Never have I ever sung in the shower like I was at a stadium concert.',
    'Never have I ever cried during a movie everyone else found boring.',
    'Never have I ever worn clothes inside out in public without noticing.',
    'Never have I ever cheated at a board game just to see if anyone caught me.',
    'Never have I ever locked myself out of the house.',
  ];

  static const List<String> neverHaveIEverSpicy = [
    'Never have I ever ghosted someone and blamed it on "being busy".',
    'Never have I ever pretended to be asleep to avoid a conversation.',
    'Never have I ever read someone else’s text over their shoulder on purpose.',
    'Never have I ever faked a sick day just to stay in bed.',
    'Never have I ever regretted a midnight text the very next morning.',
    'Never have I ever slid into someone’s DMs and immediately unsent it.',
  ];

  static const List<String> mostLikely = [
    'Who is most likely to forget where they parked their car?',
    'Who is most likely to survive a zombie apocalypse?',
    'Who is most likely to become accidentally famous online?',
    'Who is most likely to adopt five stray animals?',
    'Who is most likely to get lost even while using GPS?',
    'Who is most likely to win a reality TV show?',
    'Who is most likely to spend their entire paycheck on snacks?',
    'Who is most likely to laugh at the worst possible moment?',
    'Who is most likely to sleep through 7 alarms?',
    'Who is most likely to become a billionaire by accident?',
    'Who is most likely to start a heated debate over something trivial?',
    'Who is most likely to text back three weeks late with "hey just saw this"?',
    'Who is most likely to cry over a wholesome dog commercial?',
    'Who is most likely to pack 4 days early for a trip — or 10 minutes before?',
    'Who is most likely to win a karaoke battle?',
    'Who is most likely to trip over absolutely nothing?',
  ];

  static const List<WyrPrompt> wouldYouRather = [
    WyrPrompt('Be able to fly at walking speed', 'Run at highway speed'),
    WyrPrompt('Never have to sleep again', 'Never have to charge your devices'),
    WyrPrompt('Live 100 years in the past', 'Live 100 years in the future'),
    WyrPrompt('Only speak in whispers forever', 'Only shout everything forever'),
    WyrPrompt('Lose all your photos', 'Lose all your contacts'),
    WyrPrompt('Always be 15 minutes early', 'Always be 15 minutes late'),
    WyrPrompt('Give up coffee/tea forever', 'Give up music forever'),
    WyrPrompt('Have free flights for life', 'Have free restaurants for life'),
    WyrPrompt('Read minds when people are annoyed', 'See 10 seconds into the future'),
    WyrPrompt('Eat only spicy food', 'Eat only sweet food'),
    WyrPrompt('Always know when someone is lying', 'Always get away with small lies'),
    WyrPrompt('Have a rewind button for 10 seconds', 'Have a pause button for real life'),
    WyrPrompt('Explore the deep ocean', 'Explore outer space'),
    WyrPrompt('Have Wi-Fi everywhere you go', 'Have perfect weather every day'),
  ];

  static const List<String> shareOrShotFamily = [
    'Share your most awkward photo story from school.',
    'Share the weirdest combo of food you genuinely enjoy.',
    'Share your worst impulse purchase and whether you regret it.',
    'Share the last time you lied about "being on the way".',
    'Share the most embarrassing song on your current playlist.',
    'Share one irrational fear you still have.',
    'Share your biggest cringe memory that pops up at 2 AM.',
    'Share the funniest rumor you ever heard about yourself.',
    'Share which app steals the most hours of your week.',
    'Share the pettiest reason you ever got annoyed at someone.',
  ];

  static const List<String> shareOrShotSpicy = [
    'Share your worst first-date story in under 30 seconds.',
    'Share who your last sneaky crush was (first name or initials).',
    'Share the most dramatic reason you unfollowed someone.',
    'Share a text draft you typed and never had the guts to send.',
    'Share the wildest secret you kept from your parents.',
    'Share which red flag you definitely ignored for way too long.',
  ];

  static const List<String> touchdownCategories = [
    'Fast Food Chains',
    'Fruits & Berries',
    'Countries',
    'Movie Genres',
    'Items in a Bedroom',
    'Famous Athletes',
    'School Subjects',
    'Ocean Creatures',
    'Car Brands',
    'Things You Wear',
    'Candy & Chocolate',
    'Things That Make Noise',
    'Outdoor Games',
    'Jobs & Careers',
    'Colors & Shades',
    'Tools in a Garage',
  ];
}
