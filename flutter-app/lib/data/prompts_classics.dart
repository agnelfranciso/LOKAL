class FastMoneyQuestion {
  final String prompt;
  final Map<String, int> answers; // lowercase keyword -> survey points
  const FastMoneyQuestion(this.prompt, this.answers);
}

class ClassicsData {
  static const Map<String, List<String>> tiltDecks = {
    'Animals': [
      'Penguin', 'Kangaroo', 'Giraffe', 'Octopus', 'Flamingo', 'Sloth',
      'Elephant', 'Dolphin', 'Koala', 'Chameleon', 'Hedgehog', 'Peacock',
      'Ostrich', 'Raccoon', 'Platypus', 'Walrus', 'Gorilla', 'Cheetah',
    ],
    'Movies & TV': [
      'Titanic', 'Inception', 'Frozen', 'Jurassic Park', 'Shrek', 'The Matrix',
      'Harry Potter', 'Toy Story', 'Avatar', 'Spider-Man', 'Stranger Things',
      'Breaking Bad', 'Finding Nemo', 'The Lion King', 'Top Gun', 'Home Alone',
    ],
    'Act It Out': [
      'Brushing teeth', 'Parallel parking', 'Baking a cake', 'Changing a tire',
      'Taking a selfie', 'Skiing', 'Surfing', 'Riding a rollercoaster',
      'Fishing', 'Hailing a taxi', 'Playing drums', 'Cooking pancakes',
      'Walking a dog', 'Lifting weights', 'Juggling', 'Sneezing quietly',
    ],
    'Food': [
      'Spaghetti', 'Sushi', 'Cheeseburger', 'Croissant', 'Guacamole',
      'Tacos', 'Lasagna', 'Pancakes', 'Burrito', 'Ramen', 'Tiramisu',
      'Watermelon', 'Pretzel', 'Cinnamon Roll', 'Nachos', 'Fried Rice',
    ],
    'Random Mix': [
      'Karaoke', 'Wi-Fi Router', 'Astronaut', 'Rollercoaster', 'Ninja',
      'Fireworks', 'Skateboard', 'Tornado', 'Time Machine', 'Vampire',
      'Trampoline', 'Submarine', 'Pirate', 'Magician', 'Escalator', 'Volcano',
    ],
  };

  static const List<String> whoAmI = [
    'Sherlock Holmes', 'Darth Vader', 'Taylor Swift', 'Albert Einstein',
    'Spider-Man', 'Cleopatra', 'Mario', 'Gandalf', 'Batman', 'Beyoncé',
    'Harry Potter', 'Shrek', 'Wonder Woman', 'Elon Musk', 'Jack Sparrow',
    'Pikachu', 'Lionel Messi', 'Mickey Mouse', 'Iron Man', 'Gordon Ramsay',
    'Elsa (Frozen)', 'SpongeBob', 'Indiana Jones', 'Yoda', 'Doraemon',
    'Superman', 'Leonardo da Vinci', 'Hermione Granger', 'Barack Obama',
    'Freddie Mercury', 'Barbie', 'Wolverine', 'Dracula', 'Captain America',
  ];

  static const List<String> wrongAnswersOnly = [
    'What color is the sky on a sunny day?',
    'What do you use to brush your teeth?',
    'What planet do humans live on?',
    'What do cows drink?',
    'What goes up when rain comes down?',
    'How many wheels does a standard bicycle have?',
    'What do you wear on your feet before shoes?',
    'Which animal is known as man’s best friend?',
    'What is frozen water called?',
    'What do you press to call an elevator?',
    'Where does Santa Claus live?',
    'Which meal is eaten first in the morning?',
    'What shape is a classic soccer ball?',
    'What is the opposite of hot?',
    'What do bees make?',
    'Which organ pumps blood around your body?',
    'What instrument has black and white keys?',
    'What fruit keeps the doctor away?',
    'What do you use to cut paper?',
    'What shines in the sky at night?',
  ];

  static const List<String> tenTangleScenarios = [
    'Trying to look cool right after tripping on the stairs.',
    'Giving a motivational speech to a tired potato.',
    'Pretending you absolutely LOVE an awful birthday gift.',
    'Ordering food at a drive-thru in the most dramatic way.',
    'Acting like you totally remember someone’s name (you don’t).',
    'Telling your boss why you are 45 minutes late.',
    'Reacting to stepping on a LEGO barefoot.',
    'Hyping up your friend before they send a risky text.',
    'Selling an ordinary pencil like it’s a luxury sports car.',
    'Trying to stay quiet while sneezing in a library.',
    'Explaining Wi-Fi to a medieval knight.',
    'Accepting an Oscar award for Best Napper.',
  ];

  static const List<String> comedyGodPrompts = [
    'The worst possible Wi-Fi network name for a hospital:',
    'A rejected slogan for a budget airline:',
    'The real reason aliens haven’t visited Earth yet:',
    'What your dog is secretly texting its friends about you:',
    'The worst thing to hear your pilot whisper into the mic:',
    'A terrible name for a cozy Italian restaurant:',
    'Something you should NEVER put on your resume:',
    'The real purpose of the little pocket in jeans:',
    'An honest tagline for Monday mornings:',
    'The worst advice a fortune cookie could ever give:',
    'A superpower that would get you banned from grocery stores:',
    'What dinosaurs were actually arguing about before the meteor:',
    'The title of your autobiography based on last week:',
    'A weird thing to say right before the elevator doors close:',
  ];

  static const List<FastMoneyQuestion> fastMoneyQuestions = [
    FastMoneyQuestion('Name something people always lose.', {
      'keys': 34, 'phone': 28, 'wallet': 14, 'remote': 10, 'socks': 8, 'glasses': 6,
    }),
    FastMoneyQuestion('Name a food people eat with their hands.', {
      'pizza': 38, 'burger': 24, 'fries': 14, 'taco': 10, 'wings': 8, 'sandwich': 6,
    }),
    FastMoneyQuestion('Name something you bring to the beach.', {
      'towel': 35, 'sunscreen': 28, 'sunglasses': 14, 'umbrella': 10, 'water': 7, 'chair': 6,
    }),
    FastMoneyQuestion('Name an animal you see at the zoo.', {
      'lion': 32, 'elephant': 24, 'monkey': 18, 'giraffe': 12, 'tiger': 8, 'zebra': 6,
    }),
    FastMoneyQuestion('Name something people do first in the morning.', {
      'brush': 28, 'coffee': 24, 'phone': 22, 'shower': 12, 'pee': 8, 'stretch': 6,
    }),
    FastMoneyQuestion('Name a popular pizza topping.', {
      'pepperoni': 42, 'cheese': 20, 'mushroom': 14, 'sausage': 10, 'olive': 8, 'onion': 6,
    }),
    FastMoneyQuestion('Name a place where you have to wait in line.', {
      'store': 26, 'airport': 24, 'bank': 16, 'dmv': 14, 'bathroom': 12, 'cinema': 8,
    }),
    FastMoneyQuestion('Name a sport played with a round ball.', {
      'soccer': 32, 'basketball': 30, 'tennis': 14, 'baseball': 10, 'golf': 8, 'volleyball': 6,
    }),
    FastMoneyQuestion('Name something cold in your kitchen.', {
      'ice': 34, 'milk': 22, 'fridge': 18, 'freezer': 10, 'water': 9, 'beer': 7,
    }),
    FastMoneyQuestion('Name a color of the rainbow.', {
      'red': 32, 'blue': 24, 'green': 16, 'yellow': 12, 'orange': 8, 'purple': 8,
    }),
  ];

  static const List<String> goBigCategories = [
    'Countries in the world',
    'Fruits you can buy at a supermarket',
    'Famous movies from any era',
    'Animals found in the wild',
    'Things inside a modern house',
    'Foods served hot',
    'Cities with over 1 million people',
    'Musical artists or bands',
    'Sports & Olympic events',
    'Hobbies people do at home',
    'Things made of metal',
    'Items you pack for vacation',
  ];

  static const List<String> fakeStoryPrompts = [
    'A time you accidentally broke something expensive.',
    'The weirdest encounter you ever had with a stranger.',
    'A time you got totally lost somewhere unfamiliar.',
    'The funniest misunderstanding you caused with a text.',
    'A ridiculous injury or scrape from childhood.',
    'A wild coincidence that nobody believed at first.',
    'The strangest food you actually tried while traveling.',
    'A time you pretended to be an expert at something.',
    'The most awkward celebrity look-alike moment.',
    'A prank that went slightly off-script.',
  ];

  static const Map<String, List<String>> mirrorCategories = {
    'Poses': [
      'Superhero landing', 'Thinking statue', 'Surprised cat', 'Runway model',
      'Dramatic soap opera faint', 'Victory trophy lift', 'Sleeping ninja',
      'Balancing on a tightrope', 'Cowboy showdown', 'Pop star microphone drop',
    ],
    'Emotions': [
      'Just won the lottery', 'Stepped in wet socks', 'Smelled burnt toast',
      'Forgot your phone at home', 'Saw a tiny puppy', 'Heard a wild rumor',
      'Trying not to sneeze', 'Pretending to listen', 'Tasting sour lemon',
    ],
    'Voices & Sounds': [
      'Movie trailer narrator', 'Excited sports commentator', 'Sleepy robot',
      'Posh royal tea host', 'Pirate captain', 'Tiny cartoon mouse',
      'Dramatic opera singer', 'Whispering nature host',
    ],
  };
}
