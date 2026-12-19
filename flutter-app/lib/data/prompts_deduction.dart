class WordPair {
  final String category;
  final String word;
  final String susWord;
  final String hint;
  const WordPair(this.category, this.word, this.susWord, this.hint);
}

class SpyLocation {
  final String name;
  final List<String> roles;
  const SpyLocation(this.name, this.roles);
}

class FakeItPrompt {
  final String realQuestion;
  final String fakeQuestion;
  const FakeItPrompt(this.realQuestion, this.fakeQuestion);
}

class FactPair {
  final String category;
  final String realFact;
  final String fakeFact;
  const FactPair(this.category, this.realFact, this.fakeFact);
}

class DeductionData {
  static const List<WordPair> impostorPairs = [
    // Food & Drink
    WordPair('Food', 'Pizza', 'Calzone', 'Oven-baked Italian favorite'),
    WordPair('Food', 'Sushi', 'Sashimi', 'Japanese raw fish dish'),
    WordPair('Food', 'Pancake', 'Waffle', 'Sweet breakfast staple'),
    WordPair('Food', 'Burger', 'Sandwich', 'Handheld diner meal'),
    WordPair('Food', 'Ice Cream', 'Gelato', 'Frozen scoopable dessert'),
    WordPair('Food', 'Taco', 'Burrito', 'Mexican wrapped food'),
    WordPair('Food', 'Coffee', 'Espresso', 'Morning caffeine boost'),
    WordPair('Food', 'Popcorn', 'Nachos', 'Movie theater snack'),
    WordPair('Food', 'Ramen', 'Pho', 'Warm noodle soup bowl'),
    WordPair('Food', 'Croissant', 'Bagel', 'Bakery morning pastry'),
    WordPair('Food', 'Donut', 'Muffin', 'Round sweet bakery treat'),
    WordPair('Food', 'Chocolate', 'Caramel', 'Rich sweet confection'),
    // Places
    WordPair('Places', 'Airport', 'Train Station', 'Busy transit hub'),
    WordPair('Places', 'Beach', 'Pool', 'Summer water hangout'),
    WordPair('Places', 'Hospital', 'Clinic', 'Place for medical care'),
    WordPair('Places', 'Cinema', 'Theater', 'Darkened venue with seats'),
    WordPair('Places', 'Library', 'Bookstore', 'Quiet room full of books'),
    WordPair('Places', 'Gym', 'Yoga Studio', 'Workout space'),
    WordPair('Places', 'Zoo', 'Aquarium', 'Ticketed animal attraction'),
    WordPair('Places', 'Museum', 'Art Gallery', 'Exhibits and walking around'),
    WordPair('Places', 'Bakery', 'Cafe', 'Smells warm and delicious'),
    WordPair('Places', 'Campground', 'Cabin', 'Outdoors overnight stay'),
    // Objects & Tech
    WordPair('Objects', 'Headphones', 'Earbuds', 'Personal audio gear'),
    WordPair('Objects', 'Guitar', 'Ukulele', 'Strummed string instrument'),
    WordPair('Objects', 'Bicycle', 'Scooter', 'Two-wheeled personal ride'),
    WordPair('Objects', 'Umbrella', 'Raincoat', 'Wet weather protection'),
    WordPair('Objects', 'Sunglasses', 'Goggles', 'Worn over your eyes'),
    WordPair('Objects', 'Candle', 'Flashlight', 'Gives off light'),
    WordPair('Objects', 'Pillow', 'Blanket', 'Found on every bed'),
    WordPair('Objects', 'Camera', 'Camcorder', 'Captures moments'),
    WordPair('Objects', 'Compass', 'GPS', 'Helps you navigate'),
    WordPair('Objects', 'Watch', 'Stopwatch', 'Tracks passing time'),
    // Animals
    WordPair('Animals', 'Dolphin', 'Shark', 'Fast ocean swimmer'),
    WordPair('Animals', 'Penguin', 'Puffin', 'Black-and-white seabird'),
    WordPair('Animals', 'Lion', 'Tiger', 'Apex big cat'),
    WordPair('Animals', 'Eagle', 'Hawk', 'Sharp-eyed bird of prey'),
    WordPair('Animals', 'Frog', 'Toad', 'Hopping amphibian'),
    WordPair('Animals', 'Wolf', 'Coyote', 'Howling pack canine'),
    WordPair('Animals', 'Turtle', 'Tortoise', 'Hard-shelled reptile'),
    WordPair('Animals', 'Butterfly', 'Moth', 'Winged metamorphosing insect'),
    // Pop Culture & Life
    WordPair('Activities', 'Surfing', 'Skateboarding', 'Balancing on a board'),
    WordPair('Activities', 'Bowling', 'Pool', 'Indoor bar or alley game'),
    WordPair('Activities', 'Karaoke', 'Open Mic', 'Holding a mic in front of people'),
    WordPair('Activities', 'Hiking', 'Trail Running', 'Climbing through nature'),
    WordPair('Activities', 'Chess', 'Checkers', 'Grid strategy board game'),
    WordPair('Activities', 'Baking', 'Cooking', 'Working in the kitchen'),
    WordPair('Movies', 'Star Wars', 'Star Trek', 'Iconic space saga'),
    WordPair('Movies', 'Batman', 'Spider-Man', 'Masked city superhero'),
    WordPair('Nature', 'Volcano', 'Geyser', 'Hot geological eruption'),
    WordPair('Nature', 'Hurricane', 'Tornado', 'Destructive spinning storm'),
    WordPair('Nature', 'Desert', 'Tundra', 'Harsh dry landscape'),
    WordPair('Nature', 'Waterfall', 'Rapids', 'Rushing river water'),
  ];

  static const List<SpyLocation> spyLocations = [
    SpyLocation('Airplane', ['Pilot', 'Flight Attendant', 'First-Class Passenger', 'Air Marshal', 'Tired Tourist', 'Co-Pilot', 'Crying Baby Parent', 'Snack Cart Crew']),
    SpyLocation('Bank', ['Bank Manager', 'Teller', 'Security Guard', 'Vault Technician', 'Loan Officer', 'Nervous Customer', 'Armored Driver', 'Auditor']),
    SpyLocation('Beach', ['Lifeguard', 'Surfer', 'Ice Cream Vendor', 'Sunbather', 'Sandcastle Architect', 'Photographer', 'Beach Volleyball Player', 'Marine Biologist']),
    SpyLocation('Cinema', ['Ticket Collector', 'Projectionist', 'Popcorn Vendor', 'Movie Critic', 'Late Arriver', 'Cleaning Crew', 'Date Night Goer', 'Spoiler Whisperer']),
    SpyLocation('Hospital', ['Surgeon', 'ER Nurse', 'Paramedic', 'Pharmacist', 'Anesthesiologist', 'Receptionist', 'Visiting Relative', 'X-Ray Tech']),
    SpyLocation('Pirate Ship', ['Captain', 'First Mate', 'Navigator', 'Cook', 'Cannon Operator', 'Lookout', 'Cabin Boy', 'Captured Merchant']),
    SpyLocation('Space Station', ['Commander', 'Botanist', 'Flight Engineer', 'Space Tourist', 'Radio Operator', 'Doctor', 'Pilot', 'Mission Specialist']),
    SpyLocation('Restaurant', ['Head Chef', 'Sous Chef', 'Waiter', 'Food Critic', 'Hostess', 'Dishwasher', 'Regular Diner', 'Sommelier']),
    SpyLocation('School', ['Principal', 'Math Teacher', 'Librarian', 'Janitor', 'Guidance Counselor', 'Hall Monitor', 'Student Council Pres', 'Coach']),
    SpyLocation('Theme Park', ['Ride Operator', 'Mascot Performer', 'Cotton Candy Seller', 'Security', 'Thrill Seeker', 'Lost Parent', 'Mechanic', 'Photographer']),
    SpyLocation('Submarine', ['Captain', 'Sonar Officer', 'Chef', 'Engineer', 'Radio Tech', 'Navigator', 'Medic', 'Periscope Watcher']),
    SpyLocation('Wedding', ['Bride', 'Groom', 'Best Man', 'DJ', 'Photographer', 'Florist', 'Caterer', 'Uninvited Plus-One']),
    SpyLocation('Casino', ['Dealer', 'Pit Boss', 'High Roller', 'Bartender', 'Security', 'Card Counter', 'Singer', 'Valet']),
    SpyLocation('Ski Resort', ['Ski Instructor', 'Lift Operator', 'Patrol Medic', 'Snowboarder', 'Lodge Barista', 'Gear Renter', 'First-Timer', 'Photographer']),
    SpyLocation('Train', ['Conductor', 'Ticket Inspector', 'Dining Car Server', 'Sleeper Passenger', 'Luggage Porter', 'Engineer', 'Commuter', 'Musician']),
    SpyLocation('Zoo', ['Zookeeper', 'Veterinarian', 'Tour Guide', 'Gift Shop Clerk', 'Field Trip Kid', 'Photographer', 'Security', 'Botanist']),
    SpyLocation('Hotel', ['Concierge', 'Bellhop', 'Housekeeper', 'Manager', 'Front Desk', 'Room Service', 'VIP Guest', 'Conference Speaker']),
    SpyLocation('Music Festival', ['Headliner', 'Sound Engineer', 'Security', 'Food Truck Cook', 'VIP Wristband', 'Photographer', 'Superfan', 'Merch Seller']),
  ];

  static const List<FakeItPrompt> fakeItPrompts = [
    FakeItPrompt('What is the best time to eat pizza?', 'What is the worst time to take a nap?'),
    FakeItPrompt('Name a number between 1 and 10 for how spicy you like food.', 'Name a number between 1 and 10 for how brave you are.'),
    FakeItPrompt('What is a movie you could watch 10 times?', 'What is a movie you fell asleep watching?'),
    FakeItPrompt('What animal would make the worst roommate?', 'What animal do you secretly wish you owned?'),
    FakeItPrompt('Write a realistic excuse for being 20 minutes late.', 'Write a fake reason to leave a boring party early.'),
    FakeItPrompt('Name one thing you always bring on a road trip.', 'Name one thing you always forget to pack.'),
    FakeItPrompt('Who in history would you invite to dinner?', 'Who in history would make the worst Uber driver?'),
    FakeItPrompt('What is the most overrated holiday?', 'What is your favorite season?'),
    FakeItPrompt('Name a superpower that sounds cool but is useless.', 'Name the first superpower you would pick.'),
    FakeItPrompt('What food smells amazing but tastes terrible?', 'What is your midnight comfort snack?'),
    FakeItPrompt('Name a song everyone knows the chorus to.', 'Name a song that makes you immediately change the station.'),
    FakeItPrompt('What is the weirdest job you can imagine?', 'What job did you want when you were 8?'),
    FakeItPrompt('How many hours of sleep do you ACTUALLY need?', 'How many alarms do you set in the morning?'),
    FakeItPrompt('Name a place where you must stay completely silent.', 'Name a great place for a loud group hangout.'),
    FakeItPrompt('What is one app you could never delete?', 'What is the last app that annoyed you?'),
    FakeItPrompt(r'Name something you’d buy first if you won $1 million.', 'Name something you’d refuse to buy even if rich.'),
  ];

  static const List<FactPair> factPairs = [
    FactPair(
      'Nature',
      'Honey never spoils — archaeologists have found edible honey in 3,000-year-old Egyptian tombs.',
      'Honey spoils after 50 years unless stored in copper jars, which is why ancient tombs stayed sealed.',
    ),
    FactPair(
      'Animals',
      'Octopuses have three hearts and blue blood containing copper instead of iron.',
      'Octopuses have four hearts and green blood containing magnesium instead of iron.',
    ),
    FactPair(
      'Space',
      'A single day on Venus is longer than an entire year on Venus.',
      'A single day on Mars is longer than an entire year on Mars.',
    ),
    FactPair(
      'Geography',
      'Russia spans 11 time zones — more than any other country on Earth.',
      'Canada spans 11 time zones — more than any other country on Earth.',
    ),
    FactPair(
      'Science',
      'Bananas are technically berries, while strawberries are not.',
      'Strawberries are technically berries, while grapes are classified as drupes.',
    ),
    FactPair(
      'History',
      'Oxford University is older than the Aztec Empire.',
      'Harvard University is older than the Roman Empire.',
    ),
    FactPair(
      'Ocean',
      'More than 80% of Earth’s ocean remains unmapped and unexplored.',
      'More than 80% of Earth’s ocean floor has already been mapped by submarine sonar.',
    ),
    FactPair(
      'Human Body',
      'Your nose can remember and distinguish tens of thousands of different scents.',
      'Humans can only distinguish about 120 basic scents before the brain combines them.',
    ),
    FactPair(
      'Food',
      'Peanuts are not nuts — they are legumes that grow underground.',
      'Almonds are not nuts — they are fungi that grow inside hollow tree trunks.',
    ),
    FactPair(
      'Animals',
      'Sharks existed on Earth before trees did.',
      'Trees existed on Earth roughly 100 million years before the first sharks.',
    ),
    FactPair(
      'Tech',
      'The first computer mouse was invented in 1964 and made out of wood.',
      'The first computer mouse was invented in 1982 and sculpted out of recycled glass.',
    ),
    FactPair(
      'Weather',
      'Lightning strikes the Earth roughly 100 times every single second.',
      'Lightning strikes the Earth roughly 100 times every single hour worldwide.',
    ),
  ];
}
