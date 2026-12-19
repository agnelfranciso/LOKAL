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
    WordPair('Activities', 'Karaoke', 'Open Mic',
        'Holding a mic in front of people'),
    WordPair(
        'Activities', 'Hiking', 'Trail Running', 'Climbing through nature'),
    WordPair('Activities', 'Chess', 'Checkers', 'Grid strategy board game'),
    WordPair('Activities', 'Baking', 'Cooking', 'Working in the kitchen'),
    WordPair('Movies', 'Star Wars', 'Star Trek', 'Iconic space saga'),
    WordPair('Movies', 'Batman', 'Spider-Man', 'Masked city superhero'),
    WordPair('Nature', 'Volcano', 'Geyser', 'Hot geological eruption'),
    WordPair('Nature', 'Hurricane', 'Tornado', 'Destructive spinning storm'),
    WordPair('Nature', 'Desert', 'Tundra', 'Harsh dry landscape'),
    WordPair('Nature', 'Waterfall', 'Rapids', 'Rushing river water'),
    // More everyday objects, places, foods, and activities
    WordPair('Food', 'Dumpling', 'Pierogi', 'Filled comfort food'),
    WordPair('Food', 'Cupcake', 'Muffin', 'Small baked treat'),
    WordPair('Food', 'Lemonade', 'Iced Tea', 'Cold summer drink'),
    WordPair('Food', 'Curry', 'Stew', 'Saucy bowl of food'),
    WordPair('Food', 'Pretzel', 'Breadstick', 'Twisted baked snack'),
    WordPair('Food', 'Pudding', 'Custard', 'Soft spoon dessert'),
    WordPair('Places', 'Lighthouse', 'Watchtower', 'Tall landmark with a view'),
    WordPair('Places', 'Aquarium', 'Zoo', 'Place to see animals'),
    WordPair('Places', 'Bookshop', 'Library', 'Shelves filled with books'),
    WordPair('Places', 'Stadium', 'Arena', 'Large event venue'),
    WordPair('Places', 'Farm', 'Ranch', 'Working land outside town'),
    WordPair('Places', 'Laundromat', 'Dry Cleaner', 'Place to clean clothes'),
    WordPair('Objects', 'Thermos', 'Travel Mug', 'Keeps a drink warm'),
    WordPair('Objects', 'Suitcase', 'Duffel Bag', 'Luggage for a trip'),
    WordPair('Objects', 'Sewing Needle', 'Knitting Needle', 'Small craft tool'),
    WordPair(
        'Objects', 'Flash Drive', 'Memory Card', 'Portable digital storage'),
    WordPair('Objects', 'Toaster', 'Air Fryer', 'Countertop cooking device'),
    WordPair('Objects', 'Sketchbook', 'Notebook', 'Pages for ideas'),
    WordPair('Animals', 'Otter', 'Beaver', 'Water-loving mammal'),
    WordPair('Animals', 'Llama', 'Alpaca', 'Woolly South American animal'),
    WordPair('Animals', 'Swan', 'Goose', 'Large water bird'),
    WordPair('Animals', 'Seal', 'Sea Lion', 'Marine mammal on the shore'),
    WordPair('Animals', 'Crocodile', 'Alligator', 'Large armored reptile'),
    WordPair('Animals', 'Bee', 'Wasp', 'Striped flying insect'),
    WordPair('Activities', 'Rowing', 'Canoeing', 'Moving a boat with paddles'),
    WordPair('Activities', 'Gardening', 'Landscaping',
        'Working with plants outdoors'),
    WordPair('Activities', 'Knitting', 'Crocheting', 'Making fabric with yarn'),
    WordPair('Activities', 'Ballet', 'Figure Skating',
        'Performance with graceful movement'),
    WordPair('Activities', 'Bouldering', 'Rock Climbing',
        'Climbing a challenging surface'),
    WordPair('Activities', 'Photography', 'Videography', 'Capturing a moment'),
    WordPair('Travel', 'Ferry', 'Cruise Ship', 'Boat that carries passengers'),
    WordPair(
        'Travel', 'Tram', 'Trolleybus', 'Public transport on city streets'),
    WordPair('Travel', 'Passport', 'Boarding Pass', 'Document used for a trip'),
    WordPair('Nature', 'Glacier', 'Iceberg', 'Huge mass of ice'),
    WordPair('Nature', 'Canyon', 'Gorge', 'Deep rocky valley'),
    WordPair('Nature', 'Prairie', 'Savanna', 'Open grassy landscape'),
    WordPair('Music', 'Violin', 'Viola', 'Bowed string instrument'),
    WordPair('Music', 'Trumpet', 'Trombone', 'Brass band instrument'),
    WordPair('Music', 'Drum Kit', 'Percussion Set',
        'Collection of rhythm instruments'),
    WordPair('Sports', 'Badminton', 'Tennis', 'Racket sport across a net'),
    WordPair('Sports', 'Curling', 'Bowling', 'Aim carefully at a target'),
    WordPair('Sports', 'Hockey', 'Lacrosse', 'Fast team sport with a stick'),
    WordPair('Technology', 'Smartwatch', 'Fitness Tracker',
        'Wearable digital device'),
    WordPair('Technology', 'Podcast', 'Radio Show', 'Spoken audio program'),
    WordPair('Technology', 'Tablet', 'E-Reader', 'Portable screen for reading'),
    WordPair(
        'Clothing', 'Rain Boots', 'Snow Boots', 'Protective weather footwear'),
    WordPair('Clothing', 'Apron', 'Smock', 'Protective clothing for a task'),
    WordPair('Clothing', 'Cardigan', 'Sweater', 'Warm knitted top'),
    WordPair(
        'Jobs', 'Librarian', 'Archivist', 'Person who organizes information'),
    WordPair('Jobs', 'Baker', 'Pastry Chef', 'Person who makes baked treats'),
  ];

  static const List<SpyLocation> spyLocations = [
    SpyLocation('Airplane', [
      'Pilot',
      'Flight Attendant',
      'First-Class Passenger',
      'Air Marshal',
      'Tired Tourist',
      'Co-Pilot',
      'Crying Baby Parent',
      'Snack Cart Crew'
    ]),
    SpyLocation('Bank', [
      'Bank Manager',
      'Teller',
      'Security Guard',
      'Vault Technician',
      'Loan Officer',
      'Nervous Customer',
      'Armored Driver',
      'Auditor'
    ]),
    SpyLocation('Beach', [
      'Lifeguard',
      'Surfer',
      'Ice Cream Vendor',
      'Sunbather',
      'Sandcastle Architect',
      'Photographer',
      'Beach Volleyball Player',
      'Marine Biologist'
    ]),
    SpyLocation('Cinema', [
      'Ticket Collector',
      'Projectionist',
      'Popcorn Vendor',
      'Movie Critic',
      'Late Arriver',
      'Cleaning Crew',
      'Date Night Goer',
      'Spoiler Whisperer'
    ]),
    SpyLocation('Hospital', [
      'Surgeon',
      'ER Nurse',
      'Paramedic',
      'Pharmacist',
      'Anesthesiologist',
      'Receptionist',
      'Visiting Relative',
      'X-Ray Tech'
    ]),
    SpyLocation('Pirate Ship', [
      'Captain',
      'First Mate',
      'Navigator',
      'Cook',
      'Cannon Operator',
      'Lookout',
      'Cabin Boy',
      'Captured Merchant'
    ]),
    SpyLocation('Space Station', [
      'Commander',
      'Botanist',
      'Flight Engineer',
      'Space Tourist',
      'Radio Operator',
      'Doctor',
      'Pilot',
      'Mission Specialist'
    ]),
    SpyLocation('Restaurant', [
      'Head Chef',
      'Sous Chef',
      'Waiter',
      'Food Critic',
      'Hostess',
      'Dishwasher',
      'Regular Diner',
      'Sommelier'
    ]),
    SpyLocation('School', [
      'Principal',
      'Math Teacher',
      'Librarian',
      'Janitor',
      'Guidance Counselor',
      'Hall Monitor',
      'Student Council Pres',
      'Coach'
    ]),
    SpyLocation('Theme Park', [
      'Ride Operator',
      'Mascot Performer',
      'Cotton Candy Seller',
      'Security',
      'Thrill Seeker',
      'Lost Parent',
      'Mechanic',
      'Photographer'
    ]),
    SpyLocation('Submarine', [
      'Captain',
      'Sonar Officer',
      'Chef',
      'Engineer',
      'Radio Tech',
      'Navigator',
      'Medic',
      'Periscope Watcher'
    ]),
    SpyLocation('Wedding', [
      'Bride',
      'Groom',
      'Best Man',
      'DJ',
      'Photographer',
      'Florist',
      'Caterer',
      'Uninvited Plus-One'
    ]),
    SpyLocation('Casino', [
      'Dealer',
      'Pit Boss',
      'High Roller',
      'Bartender',
      'Security',
      'Card Counter',
      'Singer',
      'Valet'
    ]),
    SpyLocation('Ski Resort', [
      'Ski Instructor',
      'Lift Operator',
      'Patrol Medic',
      'Snowboarder',
      'Lodge Barista',
      'Gear Renter',
      'First-Timer',
      'Photographer'
    ]),
    SpyLocation('Train', [
      'Conductor',
      'Ticket Inspector',
      'Dining Car Server',
      'Sleeper Passenger',
      'Luggage Porter',
      'Engineer',
      'Commuter',
      'Musician'
    ]),
    SpyLocation('Zoo', [
      'Zookeeper',
      'Veterinarian',
      'Tour Guide',
      'Gift Shop Clerk',
      'Field Trip Kid',
      'Photographer',
      'Security',
      'Botanist'
    ]),
    SpyLocation('Hotel', [
      'Concierge',
      'Bellhop',
      'Housekeeper',
      'Manager',
      'Front Desk',
      'Room Service',
      'VIP Guest',
      'Conference Speaker'
    ]),
    SpyLocation('Music Festival', [
      'Headliner',
      'Sound Engineer',
      'Security',
      'Food Truck Cook',
      'VIP Wristband',
      'Photographer',
      'Superfan',
      'Merch Seller'
    ]),
    SpyLocation('Fire Station', [
      'Fire Chief',
      'Paramedic',
      'Dispatcher',
      'Trainee',
      'Mechanic',
      'Rescue Dog Handler',
      'Inspector',
      'Night-Shift Cook'
    ]),
    SpyLocation('Museum', [
      'Curator',
      'Art Restorer',
      'Tour Guide',
      'School Chaperone',
      'Security Guard',
      'Gift Shop Clerk',
      'Archaeologist',
      'Late Visitor'
    ]),
    SpyLocation('Bakery', [
      'Head Baker',
      'Cake Decorator',
      'Early Customer',
      'Delivery Driver',
      'Pastry Chef',
      'Cashier',
      'Food Blogger',
      'Dishwasher'
    ]),
    SpyLocation('Spaceport', [
      'Mission Director',
      'Rocket Engineer',
      'Astronaut',
      'Reporter',
      'Launch Controller',
      'Tourist',
      'Safety Inspector',
      'Ground Crew'
    ]),
    SpyLocation('Cruise Ship', [
      'Captain',
      'Cabin Steward',
      'Entertainer',
      'Chef',
      'Lifeguard',
      'Passenger',
      'Tour Guide',
      'Ship Doctor'
    ]),
    SpyLocation('Mountain Lodge', [
      'Ski Guide',
      'Lodge Owner',
      'Hiker',
      'Rescue Ranger',
      'Chef',
      'Guest',
      'Photographer',
      'Trail Medic'
    ]),
    SpyLocation('TV Studio', [
      'Host',
      'Camera Operator',
      'Producer',
      'Audience Member',
      'Makeup Artist',
      'Stage Manager',
      'Contestant',
      'Sound Technician'
    ]),
    SpyLocation('Construction Site', [
      'Site Manager',
      'Architect',
      'Electrician',
      'Crane Operator',
      'Safety Inspector',
      'Plumber',
      'Surveyor',
      'Apprentice'
    ]),
    SpyLocation('Farmers Market', [
      'Grower',
      'Baker',
      'Cheese Seller',
      'Musician',
      'Early Shopper',
      'Market Manager',
      'Flower Seller',
      'Food Critic'
    ]),
    SpyLocation('Library', [
      'Librarian',
      'Author',
      'Student',
      'Archivist',
      'Storytime Reader',
      'Quiet Visitor',
      'Researcher',
      'Book Restorer'
    ]),
    SpyLocation('Aquarium', [
      'Aquarist',
      'Marine Biologist',
      'Diver',
      'Ticket Seller',
      'Tour Guide',
      'School Group Leader',
      'Veterinarian',
      'Photographer'
    ]),
    SpyLocation('Theater', [
      'Director',
      'Lead Actor',
      'Stagehand',
      'Usher',
      'Costume Designer',
      'Understudy',
      'Lighting Operator',
      'Playwright'
    ]),
    SpyLocation('Airport Control Tower', [
      'Air Traffic Controller',
      'Trainee',
      'Weather Specialist',
      'Shift Supervisor',
      'Pilot on Radio',
      'Systems Technician',
      'Safety Auditor',
      'Night Operator'
    ]),
    SpyLocation('Botanical Garden', [
      'Head Gardener',
      'Plant Scientist',
      'Visitor',
      'Wedding Photographer',
      'Tour Guide',
      'Greenhouse Worker',
      'Volunteer',
      'Birdwatcher'
    ]),
    SpyLocation('City Hall', [
      'Mayor',
      'Councillor',
      'Reporter',
      'Clerk',
      'Tourist',
      'Policy Advisor',
      'Security Officer',
      'Intern'
    ]),
    SpyLocation('Old Castle', [
      'Caretaker',
      'Historian',
      'Tour Guide',
      'Knight Performer',
      'Archaeologist',
      'Ghost Hunter',
      'Wedding Guest',
      'Restoration Expert'
    ]),
    SpyLocation('Train Dining Car', [
      'Chef',
      'Server',
      'Commuter',
      'Tourist',
      'Conductor',
      'Food Critic',
      'Sleeping Passenger',
      'Musician'
    ]),
    SpyLocation('Research Lab', [
      'Lead Scientist',
      'Lab Technician',
      'Safety Officer',
      'Intern',
      'Visiting Professor',
      'Cleaner',
      'Grant Reviewer',
      'Night Researcher'
    ]),
    SpyLocation('Recording Studio', [
      'Singer',
      'Producer',
      'Sound Engineer',
      'Songwriter',
      'Session Drummer',
      'Label Executive',
      'Intern',
      'Voice Actor'
    ]),
  ];

  static const List<FakeItPrompt> fakeItPrompts = [
    FakeItPrompt('What is the best time to eat pizza?',
        'What is the worst time to take a nap?'),
    FakeItPrompt('Name a number between 1 and 10 for how spicy you like food.',
        'Name a number between 1 and 10 for how brave you are.'),
    FakeItPrompt('What is a movie you could watch 10 times?',
        'What is a movie you fell asleep watching?'),
    FakeItPrompt('What animal would make the worst roommate?',
        'What animal do you secretly wish you owned?'),
    FakeItPrompt('Write a realistic excuse for being 20 minutes late.',
        'Write a fake reason to leave a boring party early.'),
    FakeItPrompt('Name one thing you always bring on a road trip.',
        'Name one thing you always forget to pack.'),
    FakeItPrompt('Who in history would you invite to dinner?',
        'Who in history would make the worst Uber driver?'),
    FakeItPrompt(
        'What is the most overrated holiday?', 'What is your favorite season?'),
    FakeItPrompt('Name a superpower that sounds cool but is useless.',
        'Name the first superpower you would pick.'),
    FakeItPrompt('What food smells amazing but tastes terrible?',
        'What is your midnight comfort snack?'),
    FakeItPrompt('Name a song everyone knows the chorus to.',
        'Name a song that makes you immediately change the station.'),
    FakeItPrompt('What is the weirdest job you can imagine?',
        'What job did you want when you were 8?'),
    FakeItPrompt('How many hours of sleep do you ACTUALLY need?',
        'How many alarms do you set in the morning?'),
    FakeItPrompt('Name a place where you must stay completely silent.',
        'Name a great place for a loud group hangout.'),
    FakeItPrompt('What is one app you could never delete?',
        'What is the last app that annoyed you?'),
    FakeItPrompt(r'Name something you’d buy first if you won $1 million.',
        'Name something you’d refuse to buy even if rich.'),
    FakeItPrompt('What is the best snack for a long trip?',
        'What snack would you hide from your family?'),
    FakeItPrompt('Which fictional character would make a great neighbor?',
        'Which fictional character would be a terrible roommate?'),
    FakeItPrompt('What is something you are good at doing quickly?',
        'What is something you always take too long to do?'),
    FakeItPrompt('Name a useful thing to keep in a car.',
        'Name something strange to keep in a car.'),
    FakeItPrompt('What would you bring to a deserted island?',
        'What would you absolutely not bring to a deserted island?'),
    FakeItPrompt('Which household chore do you not mind doing?',
        'Which household chore do you avoid?'),
    FakeItPrompt('What is a good theme for a costume party?',
        'What is a confusing theme for a costume party?'),
    FakeItPrompt('Name a place that is relaxing to visit.',
        'Name a place that is stressful to visit.'),
    FakeItPrompt('What should every picnic basket include?',
        'What would ruin a picnic immediately?'),
    FakeItPrompt('What is the best thing about winter?',
        'What is the worst thing about winter?'),
    FakeItPrompt('What is a skill every adult should learn?',
        'What is a skill that sounds useful but is not?'),
    FakeItPrompt('Name something you would proudly display at home.',
        'Name something you would hide before guests arrive.'),
    FakeItPrompt('What makes a great birthday present?',
        'What makes a very awkward birthday present?'),
    FakeItPrompt('What would you do with a free afternoon?',
        'What would you do to avoid a boring afternoon?'),
    FakeItPrompt('Name a good reason to get up early.',
        'Name a bad reason to stay up all night.'),
    FakeItPrompt('Which animal would be a fun teacher?',
        'Which animal would be a terrible classmate?'),
    FakeItPrompt('What is a great thing to learn on vacation?',
        'What is something you do not want to learn on vacation?'),
    FakeItPrompt('What would you order at a fancy restaurant?',
        'What would you order at a very strange restaurant?'),
    FakeItPrompt('Name something that makes a home cozy.',
        'Name something that makes a home feel chaotic.'),
    FakeItPrompt('What is a good way to celebrate a small win?',
        'What is an over-the-top way to celebrate a small win?'),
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
    FactPair(
      'Space',
      'Sunlight takes about eight minutes to reach Earth.',
      'Sunlight takes about eight seconds to reach Earth.',
    ),
    FactPair(
      'Animals',
      'A wombat produces cube-shaped droppings.',
      'A wombat produces perfectly round droppings.',
    ),
    FactPair(
      'Science',
      'The Eiffel Tower can become slightly taller in hot weather as its metal expands.',
      'The Eiffel Tower becomes shorter in hot weather as its metal contracts.',
    ),
    FactPair(
      'Animals',
      'A shark’s skeleton is made mostly of cartilage rather than bone.',
      'A shark’s skeleton is made mostly of hollow bone rather than cartilage.',
    ),
    FactPair(
      'Geography',
      'Antarctica is the largest desert on Earth by area.',
      'The Sahara is the largest desert on Earth by area, including polar deserts.',
    ),
    FactPair(
      'Animals',
      'Sea otters sometimes hold hands while resting so they do not drift apart.',
      'Sea otters hold their breath for an hour by linking their paws together.',
    ),
    FactPair(
      'Nature',
      'The Moon is slowly moving away from Earth by a few centimeters each year.',
      'The Moon is slowly moving toward Earth by a few centimeters each year.',
    ),
    FactPair(
      'Space',
      'Venus is hotter on average than Mercury, despite being farther from the Sun.',
      'Mercury is hotter on average than Venus because it is closer to the Sun.',
    ),
    FactPair(
      'Animals',
      'A group of flamingos is often called a flamboyance.',
      'A group of flamingos is officially called a parliament.',
    ),
    FactPair(
      'Nature',
      'A banana plant is a large herb, not a woody tree.',
      'A banana plant is a palm tree that grows fruit on its branches.',
    ),
    FactPair(
      'Human Body',
      'Most adults have 206 bones, though the exact count can vary slightly.',
      'Most adults have 306 bones, though the exact count can vary slightly.',
    ),
    FactPair(
      'Animals',
      'Blue whales are the largest animals known to have lived on Earth.',
      'Blue whales are the largest fish known to have lived on Earth.',
    ),
    FactPair(
      'Science',
      'Saturn’s average density is lower than water’s.',
      'Saturn’s average density is higher than iron’s.',
    ),
  ];
}
