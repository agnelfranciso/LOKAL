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
  ];
}
