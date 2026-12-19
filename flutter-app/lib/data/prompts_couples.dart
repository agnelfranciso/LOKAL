import 'prompts_party.dart';

class CouplesData {
  static const Map<String, List<String>> qupidDecks = {
    'Warm Up': [
      'What first caught your attention about me?',
      'What small everyday thing makes you smile instantly?',
      'What’s your ideal lazy Sunday morning together?',
      'Which song immediately reminds you of us?',
      'What is one memory of us that you replay when you’re having a rough day?',
      'Coffee date, late-night drive, or cooking at home?',
      'What’s a tiny habit of mine you secretly find adorable?',
    ],
    'Playful': [
      'If we started a YouTube channel tomorrow, what would it be about?',
      'Who would survive longer on a deserted island — be honest!',
      'What fictional couple reminds you of us most?',
      'If you could steal one outfit or skill from me, which one?',
      'Who takes longer to pick a movie on Friday night?',
      'What’s the funniest inside joke nobody else would ever understand?',
      'Rate my texting speed from 1 to 10 with a quick defense.',
    ],
    'Deep Dive': [
      'When do you feel most truly understood by me?',
      'What is something you’re currently working through that I can support better?',
      'What does feeling "safe" in a relationship mean to you?',
      'How has your idea of love changed over the last few years?',
      'What is one compliment you don’t hear nearly often enough?',
      'When you’re stressed, do you prefer advice, distraction, or quiet company?',
    ],
    'Future': [
      'Describe a place we haven’t traveled to yet that you want us to visit.',
      'What tradition would you love for us to start this year?',
      'Where do you picture us waking up on a random Tuesday five years from now?',
      'What is one big dream you want us cheering each other on for?',
      'If we had a completely free weekend with zero budget limits, what’s the plan?',
    ],
    'Spicy': [
      'What is your favorite unexpected way I show affection?',
      'What outfit or look of mine instantly gets your attention?',
      'Where is the most romantic place you’ve ever imagined kissing?',
      'What is a flirty text you love getting out of nowhere?',
      'What’s one adventurous date night idea we haven’t tried yet?',
    ],
  };

  static const List<String> questionsForLove = [
    'What makes you feel most appreciated after a long day?',
    'What is a childhood comfort that still matters to you?',
    'Which moment made you realize you really trusted me?',
    'What is one thing I do that instantly calms you down?',
    'How do you like to celebrate small wins?',
    'What is a movie scene that feels like how you want life to feel?',
    'What does your dream weekend reset look like?',
    'What’s something thoughtful someone once did that you’ve never forgotten?',
    'What quality in friends or partners matters most to you right now?',
    'If we wrote a letter to ourselves one year from now, what should it say?',
  ];

  static const List<WyrPrompt> aOrB = [
    WyrPrompt('Sunrise', 'Sunset'),
    WyrPrompt('Mountains', 'Beach'),
    WyrPrompt('Coffee', 'Matcha / Tea'),
    WyrPrompt('Texting', 'Calling'),
    WyrPrompt('Night Owl', 'Early Bird'),
    WyrPrompt('Sweet', 'Savory'),
    WyrPrompt('Window Seat', 'Aisle Seat'),
    WyrPrompt('Cats', 'Dogs'),
    WyrPrompt('Comedy', 'Thriller'),
    WyrPrompt('Rainy Day In', 'Sunny Day Out'),
    WyrPrompt('City Energy', 'Quiet Cabin'),
    WyrPrompt('Board Games', 'Video Games'),
    WyrPrompt('Spontaneous', 'Planned'),
    WyrPrompt('Sneakers', 'Boots'),
    WyrPrompt('Gold', 'Silver'),
    WyrPrompt('Home Cooked', 'Takeout'),
  ];

  static const List<WyrPrompt> tormentOfChoice = [
    WyrPrompt('Never hear your favorite song again', 'Never watch your favorite movie again'),
    WyrPrompt('Know the exact date you’ll retire', 'Always get 2x luck for random surprises'),
    WyrPrompt('Live somewhere that is always winter', 'Live somewhere that is always humid summer'),
    WyrPrompt('Never use social media again', 'Never stream videos/shows again'),
    WyrPrompt('Always speak your exact thoughts aloud', 'Never be able to read facial expressions'),
    WyrPrompt('Restart life from age 10 with memories', r'Jump forward 10 years with $500k'),
    WyrPrompt('Give up air conditioning forever', 'Give up hot showers forever'),
    WyrPrompt(r'Only eat plain rice & eggs for a year for $100k', r'Keep eating normally for $0'),
    WyrPrompt('Know every secret about space', 'Know every secret about the ocean'),
    WyrPrompt('Always feel slightly too warm', 'Always feel slightly too cold'),
  ];

  static const List<String> discussionStarters = [
    'What is a completely harmless hill you are willing to die on?',
    'If you had to teach a 1-hour college class with zero prep, what topic?',
    'What invention from the last 20 years surprised you the most?',
    'What is a nostalgic smell that instantly teleports you back in time?',
    'If every job paid the exact same salary, what would you do?',
    'What movie ending would you rewrite if you had total control?',
    'What is the most underrated city, snack, or hobby you know?',
    'Do you think humans will live comfortably on Mars in our lifetime?',
    'What is the best piece of practical advice you ever got?',
    'If you could pause time for 24 hours once, how would you spend it?',
    'What everyday object would confuse a time traveler from 1800 the most?',
    'What’s one small habit that noticeably improved your life?',
  ];
}
