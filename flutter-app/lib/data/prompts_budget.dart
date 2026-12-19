class BudgetItem {
  final String name;
  final int price;
  final String note;
  const BudgetItem(this.name, this.price, this.note);
}

class BudgetTheme {
  final String title;
  final String subtitle;
  final List<BudgetItem> items;
  const BudgetTheme(this.title, this.subtitle, this.items);
}

class SuitcaseItem {
  final String name;
  final int value;
  final bool isContraband;
  const SuitcaseItem(this.name, this.value, {this.isContraband = false});
}

class BudgetData {
  static const List<BudgetTheme> themes = [
    BudgetTheme(
      'Zombie Apocalypse Kit',
      r'Build the smartest survival loadout with $20.',
      [
        BudgetItem('Steel Crowbar', 6, 'Tool + weapon'),
        BudgetItem('Solar Radio', 5, 'News + light'),
        BudgetItem('Water Filter Straw', 7, 'Unlimited safe water'),
        BudgetItem('First Aid Kit', 6, 'Saves lives'),
        BudgetItem('Duct Tape Roll', 3, 'Fixes everything'),
        BudgetItem('Thermal Blanket', 2, 'Compact warmth'),
        BudgetItem('Peanut Butter Jar', 3, 'High energy'),
        BudgetItem('Rope (50ft)', 4, 'Climbing & traps'),
        BudgetItem('Bike & Lock', 8, 'Silent speed'),
        BudgetItem('Flare Gun', 4, 'Signal or scare'),
        BudgetItem('Binoculars', 3, 'Scout ahead'),
        BudgetItem('Instant Noodles x6', 2, 'Moral boost'),
      ],
    ),
    BudgetTheme(
      'Ultimate Road Trip',
      r'Pack the best cross-country car vibe for $20.',
      [
        BudgetItem('Bluetooth Speaker', 6, 'Window-down vibes'),
        BudgetItem('Roadside Cooler', 7, 'Ice-cold drinks'),
        BudgetItem('Polaroid Camera', 6, 'Instant memories'),
        BudgetItem('Unlimited Coffee', 5, 'Driver fuel'),
        BudgetItem('Snack Megapack', 4, 'Chips & candy'),
        BudgetItem('Neck Pillows x2', 3, 'Cozy naps'),
        BudgetItem('Aux Cord Backup', 1, 'Never fails'),
        BudgetItem('Sunset Playlist', 2, 'Golden hour'),
        BudgetItem('Window Shades', 2, 'Zero glare'),
        BudgetItem('Air Freshener', 1, 'Fresh cabin'),
        BudgetItem('Disposable Plates', 1, 'Picnic stop'),
        BudgetItem('Scenic Detour Map', 4, 'Hidden gems'),
      ],
    ),
    BudgetTheme(
      'Dream House Party',
      r'Throw the most legendary night on a $20 budget.',
      [
        BudgetItem('Pro DJ Setup', 8, 'Nonstop bangers'),
        BudgetItem('Wood-Fired Pizza', 6, 'Everyone happy'),
        BudgetItem('Disco & LED Lights', 4, 'Instant mood'),
        BudgetItem('Photo Booth', 5, 'Viral shots'),
        BudgetItem('Mocktail Bar', 5, 'Fancy drinks'),
        BudgetItem('Karaoke Mic', 4, 'Guaranteed chaos'),
        BudgetItem('Party Games Pack', 3, 'LOKAL included!'),
        BudgetItem('Glow Bracelets', 2, 'Retro energy'),
        BudgetItem('Extra Seating', 2, 'No floor sitting'),
        BudgetItem('Ice Machine', 3, 'Chilled cups'),
        BudgetItem('Dessert Table', 4, 'Sugar rush'),
        BudgetItem('Midnight Tacos', 5, 'Second wind'),
      ],
    ),
    BudgetTheme(
      'Deserted Island Escape',
      r'Pick your rescue & survival combo for $20.',
      [
        BudgetItem('Fishing Spear', 6, 'Daily food'),
        BudgetItem('Flint Firestarter', 5, 'Warmth + cook'),
        BudgetItem('Waterproof Tent', 7, 'Dry shelter'),
        BudgetItem('Machete', 6, 'Clear & build'),
        BudgetItem('Satellite Beacon', 9, 'Rescue chance'),
        BudgetItem('Solar Charger', 4, 'Power up'),
        BudgetItem('Hammock', 3, 'Sleep off ground'),
        BudgetItem('Steel Pot', 3, 'Boil water'),
        BudgetItem('Compass', 2, 'Stay oriented'),
        BudgetItem('Sunscreen Barrel', 3, 'No sunburn'),
        BudgetItem('Deck of Cards', 1, 'Boredom killer'),
        BudgetItem('Dry Socks x5', 2, 'Pure luxury'),
      ],
    ),
    BudgetTheme(
      'Mountain Cabin Weekend',
      r'Create the coziest cabin getaway for $20.',
      [
        BudgetItem('Wood Stove', 8, 'Warmth all night'),
        BudgetItem('Fluffy Duvet', 6, 'Sleep like a champion'),
        BudgetItem('Hot Chocolate Kit', 3, 'Marshmallows included'),
        BudgetItem('Board Game Stack', 4, 'Rainy-day entertainment'),
        BudgetItem('Snowshoes', 5, 'Explore fresh snow'),
        BudgetItem('Portable Projector', 7, 'Movie night anywhere'),
        BudgetItem('Wool Socks', 2, 'Toasty toes'),
        BudgetItem('Cast-Iron Pan', 4, 'One-pan breakfast'),
        BudgetItem('Binoculars', 3, 'Spot wildlife'),
        BudgetItem('Sauna Pass', 8, 'Melt away the cold'),
        BudgetItem('Thermos', 2, 'Coffee stays hot'),
        BudgetItem('Puzzle Book', 1, 'Quiet-hour fun'),
      ],
    ),
    BudgetTheme(
      'Space Explorer Kit',
      r'Choose a mission-ready space kit for $20.',
      [
        BudgetItem('Oxygen Reserve', 9, 'More time outside'),
        BudgetItem('Repair Toolkit', 6, 'Fix the ship'),
        BudgetItem('Star Map', 4, 'Find the way home'),
        BudgetItem('Compact Greenhouse', 8, 'Grow fresh food'),
        BudgetItem('Comms Beacon', 7, 'Call mission control'),
        BudgetItem('Radiation Shield', 9, 'Protect the crew'),
        BudgetItem('Water Recycler', 8, 'Reuse every drop'),
        BudgetItem('Space-Safe Snacks', 3, 'A morale boost'),
        BudgetItem('Extra Gloves', 2, 'Keep a spare pair'),
        BudgetItem('Camera Drone', 5, 'Capture the mission'),
        BudgetItem('Sleep Pod', 6, 'Rest between shifts'),
        BudgetItem('Lucky Mission Patch', 1, 'For confidence'),
      ],
    ),
    BudgetTheme(
      'Backyard Festival',
      r'Turn an ordinary yard into a $20 mini-festival.',
      [
        BudgetItem('Live Band', 9, 'The headline act'),
        BudgetItem('String Lights', 4, 'Golden-hour glow'),
        BudgetItem('Taco Stand', 7, 'Everyone gets dinner'),
        BudgetItem('Lawn Projector', 6, 'Outdoor movie screen'),
        BudgetItem('Inflatable Stage', 8, 'Big entrance energy'),
        BudgetItem('Lemonade Cooler', 3, 'Cold drinks for all'),
        BudgetItem('Karaoke Machine', 5, 'Crowd participation'),
        BudgetItem('Beanbag Chairs', 4, 'Lounge in comfort'),
        BudgetItem('Bubble Machine', 2, 'Instant dance floor'),
        BudgetItem('Photo Backdrop', 3, 'Festival memories'),
        BudgetItem('Reusable Cups', 1, 'Less cleanup'),
        BudgetItem('Rain Canopy', 5, 'Keep the party going'),
      ],
    ),
    BudgetTheme(
      'Pet Rescue Starter Kit',
      r'Build the best first-day kit for a rescued pet.',
      [
        BudgetItem('Veterinary Checkup', 9, 'Start with health'),
        BudgetItem('Comfy Pet Bed', 5, 'A safe place to rest'),
        BudgetItem('Food Starter Pack', 4, 'Meals for the week'),
        BudgetItem('Secure Carrier', 6, 'Safe trips together'),
        BudgetItem('ID Tag & Collar', 2, 'Help them get home'),
        BudgetItem('Training Sessions', 7, 'Build good habits'),
        BudgetItem('Chew Toys', 3, 'Keep them engaged'),
        BudgetItem('Grooming Kit', 4, 'Fresh and comfortable'),
        BudgetItem('Baby Gate', 3, 'Create a quiet zone'),
        BudgetItem('Pet Camera', 6, 'Check in while away'),
        BudgetItem('Treat Jar', 2, 'Celebrate small wins'),
        BudgetItem('Adoption Photo', 1, 'Remember day one'),
      ],
    ),
  ];

  static const List<SuitcaseItem> suitcaseItems = [
    SuitcaseItem('Rubber Duck', 1),
    SuitcaseItem('Half-Eaten Bagel', 2),
    SuitcaseItem('Scented Candle', 3),
    SuitcaseItem('Polaroid Photo', 4),
    SuitcaseItem('Leather Wallet', 5),
    SuitcaseItem('Vintage Watch', 6),
    SuitcaseItem('Concert Tickets', 7),
    SuitcaseItem('Gold Ring', 8),
    SuitcaseItem('Diamond Watch', 9),
    SuitcaseItem('Signed Trophy', 10),
    SuitcaseItem('Mystery Contraband', 0, isContraband: true),
    SuitcaseItem('Stolen Crown', 0, isContraband: true),
    SuitcaseItem('Exploding Glitter', 0, isContraband: true),
    SuitcaseItem('Pocket Watch', 1),
    SuitcaseItem('Travel Journal', 2),
    SuitcaseItem('Silver Compass', 3),
    SuitcaseItem('Silk Scarf', 4),
    SuitcaseItem('Wireless Earbuds', 5),
    SuitcaseItem('Vintage Camera', 6),
    SuitcaseItem('Signed First Edition', 7),
    SuitcaseItem('Sapphire Necklace', 8),
    SuitcaseItem('Rare Trading Card', 9),
    SuitcaseItem('Antique Music Box', 10),
    SuitcaseItem('Tiny Cactus', 1),
    SuitcaseItem('Box of Chocolates', 2),
    SuitcaseItem('Handmade Mug', 3),
    SuitcaseItem('Concert Poster', 4),
    SuitcaseItem('Designer Sunglasses', 5),
    SuitcaseItem('Mechanical Keyboard', 6),
    SuitcaseItem('Signed Football', 7),
    SuitcaseItem('Emerald Brooch', 8),
    SuitcaseItem('Golden Pocket Token', 9),
    SuitcaseItem('Museum Diamond', 10),
    SuitcaseItem('Rubber Chicken', 1),
    SuitcaseItem('Unopened Mystery Box', 2),
    SuitcaseItem('Wind-Up Robot', 3),
    SuitcaseItem('Lucky Dice', 4),
    SuitcaseItem('Old Map', 5),
    SuitcaseItem('Handheld Game Console', 6),
    SuitcaseItem('Signed Cookbook', 7),
    SuitcaseItem('Pearl Cufflinks', 8),
    SuitcaseItem('Rare Vinyl Record', 9),
    SuitcaseItem('Crystal Trophy', 10),
    SuitcaseItem('Fake Passport', 0, isContraband: true),
    SuitcaseItem('Unmarked Keycard', 0, isContraband: true),
    SuitcaseItem('Borrowed Museum Statue', 0, isContraband: true),
    SuitcaseItem('Unlicensed Drone', 0, isContraband: true),
    SuitcaseItem('Mystery Lab Sample', 0, isContraband: true),
    SuitcaseItem('Invisible Ink Notes', 0, isContraband: true),
    SuitcaseItem('Unclaimed Crown Jewel', 0, isContraband: true),
    SuitcaseItem('Definitely Not a Cake', 0, isContraband: true),
  ];
}
