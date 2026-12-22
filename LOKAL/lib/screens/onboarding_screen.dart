import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../models/app_prefs.dart';
import '../theme/lokal_theme.dart';

class OnboardingScreen extends StatefulWidget {
  final UserPrefs prefs;
  final ValueChanged<UserPrefs> onComplete;

  const OnboardingScreen({
    super.key,
    required this.prefs,
    required this.onComplete,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _ctrl = PageController();
  late final TextEditingController _nameCtrl;
  int _page = 0;
  late int _colorIdx;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(
      text: widget.prefs.playerName == 'Player' ? '' : widget.prefs.playerName,
    );
    _colorIdx = widget.prefs.avatarColorIndex;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  void _next() {
    if (_page < 2) {
      _ctrl.animateToPage(
        _page + 1,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    } else {
      final name = _nameCtrl.text.trim().isEmpty ? 'Player' : _nameCtrl.text.trim();
      widget.onComplete(
        widget.prefs.copyWith(
          onboardingDone: true,
          playerName: name,
          avatarColorIndex: _colorIdx,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF0A0A0C);
    const card = Color(0xFF161618);
    const border = Color(0xFF28282C);
    const secondary = Color(0xFF98989F);

    final headlines = [
      '32 Party Games.\nZero Ads. 100% Free.',
      'One Phone or\nOffline LAN.',
      'Pick Your\nPlayer Tag.',
    ];

    return CupertinoPageScaffold(
      backgroundColor: bg,
      resizeToAvoidBottomInset: false,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (_page > 0)
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(32, 32),
                      onPressed: () => _ctrl.previousPage(
                        duration: const Duration(milliseconds: 320),
                        curve: Curves.easeOutCubic,
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(CupertinoIcons.chevron_left,
                              size: 14, color: secondary),
                          SizedBox(width: 2),
                          Text('Back',
                              style: TextStyle(fontSize: 14, color: secondary)),
                        ],
                      ),
                    )
                  else
                    const SizedBox(width: 48),
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.asset(
                          'assets/images/lokal_logo.png',
                          width: 26,
                          height: 26,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'LOKAL',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.6,
                          color: CupertinoColors.white,
                        ),
                      ),
                    ],
                  ),
                  if (_page < 2)
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(48, 32),
                      onPressed: () => _ctrl.animateToPage(
                        2,
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeOutCubic,
                      ),
                      child: const Text(
                        'Skip',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: LokalTheme.blue,
                        ),
                      ),
                    )
                  else
                    const SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _ctrl,
                physics: const BouncingScrollPhysics(),
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  _slideOne(card, border, secondary),
                  _slideTwo(card, border, secondary),
                  _slideThree(card, border, secondary),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    headlines[_page],
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.7,
                      height: 1.12,
                      color: CupertinoColors.white,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: List.generate(
                      3,
                      (i) => AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.only(right: 8),
                        width: i == _page ? 22 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: i == _page
                              ? CupertinoColors.white
                              : const Color(0xFF3A3A3C),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  GlassButton.custom(
                    onTap: _next,
                    width: double.infinity,
                    height: 54,
                    shape: LokalTheme.btnShape,
                    style: GlassButtonStyle.prominent,
                    tintColor: LokalTheme.blue,
                    child: Text(
                      _page < 2 ? 'Continue' : 'Enter LOKAL',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: CupertinoColors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _slideOne(Color card, Color border, Color secondary) {
    final badges = [
      ('Impostor', CupertinoIcons.eye_fill, LokalTheme.pink),
      ('Werewolf', CupertinoIcons.moon_stars_fill, LokalTheme.indigo),
      ('Hot Bomb', CupertinoIcons.flame_fill, LokalTheme.red),
      ('Comedy God', CupertinoIcons.smiley_fill, LokalTheme.yellow),
      ('Tilt It', CupertinoIcons.device_phone_landscape, LokalTheme.blue),
      ('Qupid', CupertinoIcons.heart_fill, LokalTheme.purple),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: border),
          ),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: [
              for (final b in badges)
                Container(
                  width: 130,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  decoration: BoxDecoration(
                    color: b.$3.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: b.$3.withValues(alpha: 0.35)),
                  ),
                  child: Column(
                    children: [
                      Icon(b.$2, size: 26, color: b.$3),
                      const SizedBox(height: 8),
                      Text(
                        b.$1,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: CupertinoColors.white,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _slideTwo(Color card, Color border, Color secondary) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _featureCard(
              card,
              border,
              CupertinoIcons.device_phone_portrait,
              LokalTheme.orange,
              'Pass & Play',
              'Hand one phone around the circle for classics like Hot Bomb, Tilt It & Charades.',
            ),
            const SizedBox(height: 14),
            _featureCard(
              card,
              border,
              CupertinoIcons.wifi,
              LokalTheme.green,
              'Offline LAN Rooms',
              'Host a public room or share a private room key from any multiplayer game — no internet needed.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _featureCard(
    Color card,
    Color border,
    IconData icon,
    Color accent,
    String title,
    String body,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: accent, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: CupertinoColors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.35,
                    color: Color(0xFF98989F),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _slideThree(Color card, Color border, Color secondary) {
    final activeColor =
        LokalTheme.avatarColors[_colorIdx % LokalTheme.avatarColors.length];
    final rawName = _nameCtrl.text.trim();
    final displayName = rawName.isEmpty ? 'Player' : rawName;
    final initial = displayName[0].toUpperCase();

    Widget colorDot(int i) {
      final c = LokalTheme.avatarColors[i];
      final selected = i == _colorIdx;
      return GestureDetector(
        onTap: () => setState(() => _colorIdx = i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: c,
            shape: BoxShape.circle,
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: c.withValues(alpha: 0.55),
                      blurRadius: 12,
                      spreadRadius: 1,
                    )
                  ]
                : null,
            border: selected
                ? Border.all(color: CupertinoColors.white, width: 2.5)
                : Border.all(color: CupertinoColors.white.withValues(alpha: 0.12), width: 1),
          ),
          child: selected
              ? const Icon(CupertinoIcons.checkmark,
                  size: 15, color: CupertinoColors.white)
              : null,
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
      child: Column(
        children: [
          const SizedBox(height: 10),
          // Live Player Card with subtle radial glow
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  activeColor.withValues(alpha: 0.18),
                  card,
                  const Color(0xFF121216),
                ],
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: activeColor.withValues(alpha: 0.35),
                width: 1.1,
              ),
            ),
            child: Column(
              children: [
                // Glowing Avatar Circle
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: activeColor.withValues(alpha: 0.22),
                    shape: BoxShape.circle,
                    border: Border.all(color: activeColor, width: 2.2),
                    boxShadow: [
                      BoxShadow(
                        color: activeColor.withValues(alpha: 0.35),
                        blurRadius: 24,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    initial,
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                      color: activeColor,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    color: CupertinoColors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: activeColor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Ready for LAN & Pass-and-Play',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: activeColor,
                    ),
                  ),
                ),
                const SizedBox(height: 22),

                // Nickname Input
                CupertinoTextField(
                  controller: _nameCtrl,
                  onChanged: (_) => setState(() {}),
                  placeholder: 'Enter your nickname',
                  placeholderStyle: TextStyle(color: secondary),
                  prefix: Padding(
                    padding: const EdgeInsets.only(left: 14),
                    child: Icon(CupertinoIcons.person_fill,
                        size: 16, color: activeColor),
                  ),
                  style: const TextStyle(
                    color: CupertinoColors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1F1F25),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: CupertinoColors.white.withValues(alpha: 0.08),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Balanced 2x5 color palette (no orphan dots!)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [for (var i = 0; i < 5; i++) colorDot(i)],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [for (var i = 5; i < 10; i++) colorDot(i)],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
