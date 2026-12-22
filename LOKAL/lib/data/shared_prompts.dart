import 'prompts_classics.dart';
import 'prompts_party.dart';

class TabuuCardData {
  final String word;
  final List<String> forbidden;
  const TabuuCardData(this.word, this.forbidden);
}

class ScaleSpectrumData {
  final String left;
  final String right;
  const ScaleSpectrumData(this.left, this.right);
}

class SuitcaseRuleData {
  final String rule;
  final String example;
  const SuitcaseRuleData(this.rule, this.example);
}

class MajorityQuestionData {
  final String question;
  final List<String> options;
  const MajorityQuestionData(this.question, this.options);
}

class TwitQuestionData {
  final String question;
  final int answer;
  final String unit;
  const TwitQuestionData(this.question, this.answer, this.unit);
}

/// Shared prompt pools reused across LOKAL games with overlapping mechanics.
class SharedPrompts {
  static const List<String> reverseSingingPhrases = [
    'Happy birthday to you',
    'Never gonna give you up',
    'Twinkle twinkle little star',
    'We will rock you',
    'Let it go, let it go',
    'I want it that way',
    'Supercalifragilistic',
    'Banana pancake Tuesday',
    'Dancing in the moonlight',
    'Hello from the other side',
    'Shake it off, shake it off',
    'Party rock is in the house',
    'Take me home, country roads',
    'Every breath you take',
    'Wake me up before you go-go',
    'Sweet Caroline, oh oh oh',
    'Eye of the tiger',
    'Bohemian Rhapsody',
    'I believe I can fly',
    'Single ladies, put your hands up',
    'Stayin alive, stayin alive',
    'You are my sunshine',
    'Row row row your boat',
    'Hakuna Matata, what a wonderful phrase',
    'Baby shark doo doo doo',
    'Somebody once told me',
    'Call me maybe',
    'Uptown funk gonna give it to you',
    'Rolling in the deep',
    'Fly me to the moon',
  ];

  static const List<TabuuCardData> tabuuCards = [
    TabuuCardData('Pizza', ['Cheese', 'Slice', 'Pepperoni', 'Oven']),
    TabuuCardData('Smartphone', ['Phone', 'Call', 'Screen', 'App']),
    TabuuCardData('Beach', ['Sand', 'Ocean', 'Sun', 'Swim']),
    TabuuCardData('Coffee', ['Drink', 'Caffeine', 'Morning', 'Mug']),
    TabuuCardData('Airplane', ['Fly', 'Wings', 'Sky', 'Airport']),
    TabuuCardData('Guitar', ['Strings', 'Music', 'Play', 'Rock']),
    TabuuCardData('Snowman', ['Winter', 'Cold', 'Carrot', 'Ice']),
    TabuuCardData('Birthday', ['Cake', 'Candles', 'Party', 'Year']),
    TabuuCardData('Dentist', ['Teeth', 'Brush', 'Doctor', 'Cavity']),
    TabuuCardData('Netflix', ['Movie', 'Watch', 'Stream', 'Show']),
    TabuuCardData('Bicycle', ['Wheels', 'Pedal', 'Ride', 'Handlebar']),
    TabuuCardData('Chocolate', ['Sweet', 'Cocoa', 'Candy', 'Brown']),
    TabuuCardData('Football', ['Goal', 'Ball', 'Kick', 'Field']),
    TabuuCardData('Astronaut', ['Space', 'Moon', 'Rocket', 'Helmet']),
    TabuuCardData('Volcano', ['Lava', 'Erupt', 'Mountain', 'Hot']),
    TabuuCardData('Passport', ['Travel', 'Airport', 'Country', 'Stamp']),
    TabuuCardData('Sushi', ['Fish', 'Rice', 'Japan', 'Roll']),
    TabuuCardData('Vampire', ['Blood', 'Bite', 'Dracula', 'Garlic']),
    TabuuCardData('Headphones', ['Music', 'Ears', 'Sound', 'Listen']),
    TabuuCardData('Submarine', ['Water', 'Underwater', 'Ocean', 'Navy']),
    TabuuCardData('Sunglasses', ['Eyes', 'Sun', 'Shades', 'Summer']),
    TabuuCardData('Backpack', ['School', 'Bag', 'Shoulders', 'Books']),
    TabuuCardData('Fireworks', ['Sky', 'Explode', 'New Year', 'Spark']),
    TabuuCardData('Cactus', ['Desert', 'Prickly', 'Plant', 'Spikes']),
    TabuuCardData('Elevator', ['Up', 'Down', 'Building', 'Floor']),
    TabuuCardData('Detective', ['Clue', 'Mystery', 'Solve', 'Crime']),
    TabuuCardData('Hammock', ['Tree', 'Sleep', 'Swing', 'Relax']),
    TabuuCardData('Microwave', ['Heat', 'Food', 'Kitchen', 'Fast']),
    TabuuCardData('Tornado', ['Wind', 'Storm', 'Spin', 'Twister']),
    TabuuCardData('Origami', ['Paper', 'Fold', 'Japan', 'Crane']),
  ];

  static const List<ScaleSpectrumData> onAScaleSpectrums = [
    ScaleSpectrumData('Cold', 'Hot'),
    ScaleSpectrumData('Harmless', 'Dangerous'),
    ScaleSpectrumData('Cheap', 'Luxury'),
    ScaleSpectrumData('Underrated', 'Overrated'),
    ScaleSpectrumData('Green Flag', 'Red Flag'),
    ScaleSpectrumData('Quiet', 'Loud'),
    ScaleSpectrumData('Normal Pet', 'Weird Pet'),
    ScaleSpectrumData('Snack', 'Full Meal'),
    ScaleSpectrumData('Boring Job', 'Dream Job'),
    ScaleSpectrumData('Easy to Lose', 'Impossible to Lose'),
    ScaleSpectrumData('Healthy', 'Unhealthy'),
    ScaleSpectrumData('Innocent', 'Guilty'),
    ScaleSpectrumData('Tame', 'Chaotic'),
    ScaleSpectrumData('Old School', 'Futuristic'),
    ScaleSpectrumData('Forgivable', 'Unforgivable'),
    ScaleSpectrumData('Bad Gift', 'Best Gift'),
    ScaleSpectrumData('Awkward', 'Smooth'),
    ScaleSpectrumData('Sad Movie', 'Comedy Movie'),
    ScaleSpectrumData('Morning Person', 'Night Owl'),
    ScaleSpectrumData('Tiny', 'Massive'),
    ScaleSpectrumData('Cheap Hobby', 'Expensive Hobby'),
    ScaleSpectrumData('Common Name', 'Rare Name'),
    ScaleSpectrumData('Relaxing', 'Stressful'),
    ScaleSpectrumData('Useless', 'Life-Saving'),
    ScaleSpectrumData('Soft', 'Crunchy'),
  ];

  static const List<SuitcaseRuleData> secretSuitcaseRules = [
    SuitcaseRuleData('Words with double letters (Apple, Book, Coffee)', 'Coffee'),
    SuitcaseRuleData('Things that are naturally red', 'Strawberry'),
    SuitcaseRuleData('Words that start with the letter S', 'Sunglasses'),
    SuitcaseRuleData('Things that are round or circular', 'Basketball'),
    SuitcaseRuleData('Things you can wear', 'Jacket'),
    SuitcaseRuleData('Animals', 'Penguin'),
    SuitcaseRuleData('Things found in a kitchen', 'Toaster'),
    SuitcaseRuleData('Things that have wheels', 'Bicycle'),
    SuitcaseRuleData('Things smaller than a smartphone', 'Keychain'),
    SuitcaseRuleData('Things that are cold or frozen', 'Iceberg'),
    SuitcaseRuleData('Things made of wood or paper', 'Notebook'),
    SuitcaseRuleData('Things that need electricity or batteries', 'Laptop'),
    SuitcaseRuleData('Foods you eat with a spoon', 'Yogurt'),
    SuitcaseRuleData('Words ending in a vowel (A, E, I, O, U)', 'Banana'),
    SuitcaseRuleData('Things that are green', 'Avocado'),
    SuitcaseRuleData('Things you bring to the beach', 'Sunscreen'),
    SuitcaseRuleData('Things that can fly or float in the air', 'Balloon'),
    SuitcaseRuleData('Musical instruments', 'Guitar'),
    SuitcaseRuleData('Things made of glass', 'Mirror'),
    SuitcaseRuleData('Words with exactly 4 letters', 'Lamp'),
    SuitcaseRuleData('Things that make noise', 'Alarm'),
    SuitcaseRuleData('Sweet desserts', 'Brownie'),
    SuitcaseRuleData('Things you find in a bathroom', 'Toothbrush'),
    SuitcaseRuleData('Things heavier than a car', 'Elephant'),
  ];

  static const List<MajorityQuestionData> majorityRulesQuestions = [
    MajorityQuestionData('What’s the most overrated food?',
        ['Sushi', 'Avocado Toast', 'Truffle Fries', 'Caviar']),
    MajorityQuestionData('Best superpower for everyday life?',
        ['Teleportation', 'Invisibility', 'Mind Reading', 'Time Freeze']),
    MajorityQuestionData('Worst time for your phone to die?',
        ['Lost in a city', 'First date', 'Paying at checkout', 'Airport gate']),
    MajorityQuestionData('Most chaotic group chat topic?',
        ['Planning a trip', 'Splitting the bill', 'Politics', 'Gossip']),
    MajorityQuestionData('Best comfort meal at midnight?',
        ['Pizza', 'Instant Noodles', 'Tacos', 'Ice Cream']),
    MajorityQuestionData('Which chore is the absolute worst?',
        ['Washing dishes', 'Folding laundry', 'Cleaning bathroom', 'Vacuuming']),
    MajorityQuestionData('Ideal Sunday morning?',
        ['Sleep till noon', 'Brunch with friends', 'Gym & coffee', 'Road trip']),
    MajorityQuestionData('Biggest green flag in a friend?',
        ['Always on time', 'Brings snacks', 'Hypes you up', 'Good listener']),
    MajorityQuestionData('Most likely reason someone cancels plans?',
        ['Fell asleep', 'Social battery 0%', 'Forgot', 'Better offer']),
    MajorityQuestionData('Pick the best season of the year:',
        ['Spring', 'Summer', 'Autumn', 'Winter']),
    MajorityQuestionData('Which app wastes the most of your time?',
        ['TikTok / Reels', 'YouTube', 'X / Twitter', 'Games']),
    MajorityQuestionData('Best excuse when you’re 20 minutes late?',
        ['Traffic was crazy', 'Left keys inside', 'Cat threw up', 'On my way!']),
    MajorityQuestionData('What’s the best pizza topping?',
        ['Pepperoni', 'Extra Cheese', 'Mushrooms', 'Pineapple']),
    MajorityQuestionData('Which would you give up last?',
        ['Music', 'Coffee / Tea', 'Hot Showers', 'Fast Wi-Fi']),
    MajorityQuestionData('Most stressful part of traveling?',
        ['Packing', 'Airport security', 'Flight delays', 'Finding hotel']),
    MajorityQuestionData('Best movie snack?',
        ['Buttered Popcorn', 'Nachos', 'Candy', 'Pretzels']),
    MajorityQuestionData('Worst gift to receive?',
        ['Socks', 'Fruitcake', 'Expired gift card', 'Self-help book']),
    MajorityQuestionData('If you won \$1M tomorrow, first purchase?',
        ['Pay off debt', 'Travel the world', 'Buy a house', 'New car']),
    MajorityQuestionData('Best board/party game classic?',
        ['UNO', 'Charades', 'Monopoly', 'Mafia']),
    MajorityQuestionData('Most common lie people tell?',
        ['I’m almost there', 'I read the terms', 'I’m fine', 'Just 5 more mins']),
  ];

  static const List<(String, List<String>)> knowYourFriendPacks = [
    ('Snacks', ['Chips', 'Chocolate', 'Popcorn', 'Ice Cream', 'Fruit']),
    ('Weekend Plans', ['Sleep In', 'Road Trip', 'Movie Night', 'Brunch Out', 'House Party']),
    ('Superpowers', ['Flying', 'Invisibility', 'Time Travel', 'Teleportation', 'Mind Reading']),
    ('Pizza Toppings', ['Pepperoni', 'Mushrooms', 'Extra Cheese', 'Pineapple', 'Olives']),
    ('Vacations', ['Beach Resort', 'Mountain Cabin', 'Tokyo City', 'Safari', 'Cruise']),
    ('Morning Drinks', ['Iced Coffee', 'Hot Chai', 'Orange Juice', 'Matcha', 'Water']),
    ('Music Moods', ['Hip-Hop', 'Pop', 'Lo-Fi', 'Rock', 'Throwbacks']),
    ('Movies', ['Comedy', 'Thriller', 'Sci-Fi', 'Action', 'Romance']),
    ('Fast Food', ['Burgers', 'Tacos', 'Fried Chicken', 'Pizza', 'Noodles']),
    ('Pets', ['Dog', 'Cat', 'Parrot', 'Hamster', 'Fish']),
    ('Seasons', ['Spring', 'Summer', 'Monsoon', 'Autumn', 'Winter']),
    ('Social Apps', ['Instagram', 'YouTube', 'WhatsApp', 'TikTok', 'Reddit']),
    ('Desserts', ['Brownie', 'Cheesecake', 'Gelato', 'Donuts', 'Cookies']),
    ('Sports', ['Football', 'Basketball', 'Cricket', 'Tennis', 'Badminton']),
    ('Ice Cream Flavors', ['Vanilla', 'Chocolate', 'Mango', 'Strawberry', 'Mint Chip']),
    ('Work Vibes', ['Cafe', 'Home Couch', 'Library', 'Office Desk', 'Park Bench']),
    ('Hobbies', ['Gaming', 'Cooking', 'Photography', 'Reading', 'Gym']),
    ('Weather', ['Sunny Breeze', 'Light Rain', 'Snowfall', 'Cool Night', 'Golden Hour']),
  ];

  /// Shared hilarious comedy prompts used by Who Wrote That & Comedy God.
  static const List<String> funnyPrompts = [
    'The worst gift for a teacher',
    'A weird thing to whisper in an elevator',
    'The title of your autobiography',
    'An excuse for missing your own wedding',
    'A rejected ice cream flavor',
    'Something you should never say to a cop',
    'The most useless superpower',
    'A terrible name for a pet goldfish',
    'What aliens would say after visiting Earth',
    'Your last words before eating something expired',
    'A suspicious item to bring on a first date',
    'The worst possible Wi-Fi network name',
    'What your dog really thinks about you',
    'A banned Olympic sport',
    'Something you shouldn’t yell at a library',
    'The worst slogan for an airline',
    'An honest review of Mondays',
    'What’s actually inside a mystery meat pie',
    'A terrible ringtone to go off during a wedding',
    'The weirdest thing to put on a resume',
    'A reason to get kicked out of an all-you-can-eat buffet',
    'What ghosts do when nobody is home',
    'A terrible theme for a birthday party',
    'Something you definitely shouldn’t Google at work',
    'The worst advice to give a nervous driver',
  ];

  static const List<String> uniqueAnswerCategories = [
    'Animals',
    'Foods & Drinks',
    'Countries or Cities',
    'Movies or TV Shows',
    'Things in a Kitchen',
    'Sports or Hobbies',
    'Jobs & Professions',
    'Clothing & Accessories',
    'Musical Artists or Bands',
    'Things You Pack for Vacation',
    'Fruits or Vegetables',
    'School Subjects',
    'Things with Wheels',
    'Desserts & Sweets',
    'Famous Brands',
    'Things in a Backpack',
    'Ocean Creatures',
    'Things That Are Red',
    'Board or Video Games',
    'Things Made of Wood',
    'Cartoon Characters',
    'Breakfast Foods',
    'Musical Instruments',
    'Reasons to Be Late',
  ];

  static const List<TwitQuestionData> twitQuestions = [
    TwitQuestionData('How many hearts does an octopus have?', 3, 'hearts'),
    TwitQuestionData('What year was the very first iPhone released?', 2007, 'year'),
    TwitQuestionData('How many bones are in an adult human body?', 206, 'bones'),
    TwitQuestionData('How many minutes are in a full day?', 1440, 'minutes'),
    TwitQuestionData('How many keys are on a standard full-size piano?', 88, 'keys'),
    TwitQuestionData('In what year did humans first land on the Moon?', 1969, 'year'),
    TwitQuestionData('How many muscles are in a human tongue?', 8, 'muscles'),
    TwitQuestionData('How many time zones does France have (including territories)?', 12, 'time zones'),
    TwitQuestionData('How many teeth does an adult human normally have?', 32, 'teeth'),
    TwitQuestionData('How many kilometers is a full marathon (rounded)?', 42, 'km'),
    TwitQuestionData('How many dots are on a standard pair of dice?', 42, 'dots'),
    TwitQuestionData('How many stripes are on the US flag?', 13, 'stripes'),
    TwitQuestionData('How many countries are in Africa?', 54, 'countries'),
    TwitQuestionData('What is the boiling point of water in Fahrenheit?', 212, '°F'),
    TwitQuestionData('How many squares are on a standard chessboard?', 64, 'squares'),
    TwitQuestionData('How many chromosomes does a human have?', 46, 'chromosomes'),
    TwitQuestionData('How many strings does a standard violin have?', 4, 'strings'),
    TwitQuestionData('In what year was YouTube founded?', 2005, 'year'),
    TwitQuestionData('How many players are on the field for one soccer team?', 11, 'players'),
    TwitQuestionData('How many elements are on the periodic table?', 118, 'elements'),
    TwitQuestionData('How many days does it take Mercury to orbit the Sun?', 88, 'days'),
    TwitQuestionData('How many cards are in a standard deck (no jokers)?', 52, 'cards'),
    TwitQuestionData('How many sides does a dodecagon have?', 12, 'sides'),
    TwitQuestionData('In what year did the Titanic sink?', 1912, 'year'),
    TwitQuestionData('How many teeth does a great white shark go through in a lifetime (approx)?', 30000, 'teeth'),
  ];

  static const List<String> goBigPrompts = [
    'Biggest animal you think you could carry for 10 steps?',
    'Most expensive single item within 20 feet of you right now?',
    'Largest object that could realistically fit inside a backpack?',
    'Highest number of pushups you could do without stopping?',
    'Heaviest thing you have ever lifted by yourself?',
    'Longest distance you have ever walked in a single day?',
    'Biggest crowd or venue you have ever been in?',
    'Tallest landmark or building you have ever seen in person?',
    'Largest meal or food challenge you could finish in 15 minutes?',
    'Fastest speed you have ever traveled in anything?',
    'Longest time you have ever gone without sleep?',
    'Biggest fish or wild animal you have seen in person?',
    'Most tabs you currently have open on your phone or laptop?',
    'Most consecutive hours you have spent playing one video game?',
    'Loudest concert, event, or place you have ever been to?',
    'Longest road trip you have ever taken by car?',
    'Most slices of pizza you could eat in one sitting?',
    'Biggest impulse purchase you have ever made?',
    'Most unread emails or messages on your phone right now?',
    'Highest floor of a building you have ever stood on?',
  ];

  /// Shared pool for Don't Say The Same (combines quick categories + Hot Bomb categories).
  static List<String> get dontSaySamePrompts => [
        'Name a pizza topping',
        'Name a planet in our solar system',
        'Name a primary or rainbow color',
        'Name a classic breakfast food',
        'Name an ocean animal',
        'Name a superhero',
        'Name a fast food chain',
        'Name a musical instrument',
        'Name a month of the year',
        'Name a sport played with a ball',
        'Name a fruit that grows on a tree',
        'Name a capital city',
        ...PartyData.hotBombCategories.take(20),
      ];

  /// Shared pool for The Chosen One (prophecies + Most Likely prompts).
  static List<String> get chosenOneProphecies => [
        'Who would survive longest in a zombie apocalypse? Crown them!',
        'Who is most likely to accidentally text the wrong group chat?',
        'Who would talk their way out of a speeding ticket?',
        'Who has the best poker face in the room right now?',
        'Who would be the first to adopt 7 stray cats?',
        'Who would win a reality TV show without trying?',
        'Who is most likely to forget why they walked into a room?',
        'Who would be the coolest superhero sidekick?',
        'Who would survive a week without their phone best?',
        'Who always orders the weirdest thing on the menu?',
        ...PartyData.mostLikely.take(20),
      ];

  /// Shared acting / clue word pool for Charades & Activity.
  static List<String> get actingWords => [
        ...ClassicsData.tiltDecks['Act It Out'] ?? const [],
        ...ClassicsData.tiltDecks['Animals'] ?? const [],
        ...ClassicsData.tiltDecks['Movies & TV'] ?? const [],
        ...ClassicsData.tiltDecks['Food'] ?? const [],
        ...ClassicsData.tiltDecks['Random Mix'] ?? const [],
      ];
}
