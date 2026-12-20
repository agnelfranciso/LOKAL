import 'package:flutter/cupertino.dart';
import 'package:lokal_lite/widgets/lite_glass_compat.dart';
import '../models/app_prefs.dart';
import '../models/game_catalog.dart';
import '../services/haptics_service.dart';
import '../services/lan_session.dart';
import '../theme/lokal_theme.dart';
import '../widgets/game_icon_badge.dart';
import '../widgets/lokal_widgets.dart';
import 'game_detail_sheet.dart';

enum _PlayModeFilter {
  all('All Modes'),
  singleDevice('Single Device'),
  multiDevice('LAN Multi-Device');

  final String label;
  const _PlayModeFilter(this.label);
}

class HomeGamesScreen extends StatefulWidget {
  final UserPrefs prefs;
  final ValueChanged<UserPrefs> onUpdatePrefs;
  final LanSession lanSession;

  const HomeGamesScreen({
    super.key,
    required this.prefs,
    required this.onUpdatePrefs,
    required this.lanSession,
  });

  @override
  State<HomeGamesScreen> createState() => _HomeGamesScreenState();
}

class _HomeGamesScreenState extends State<HomeGamesScreen> {
  GameCategory? _selectedCategory;
  _PlayModeFilter _modeFilter = _PlayModeFilter.all;
  String _query = '';

  List<GameInfo> get _filteredGames {
    return GameCatalog.all.where((g) {
      if (widget.prefs.familySafe &&
          (g.category == GameCategory.couples || g.id == 'share_or_shot')) {
        return false;
      }
      if (_modeFilter == _PlayModeFilter.singleDevice &&
          !g.mode.supportsPassAndPlay) {
        return false;
      }
      if (_modeFilter == _PlayModeFilter.multiDevice && !g.mode.supportsLan) {
        return false;
      }
      if (_selectedCategory == null &&
          _query.trim().isEmpty &&
          g.category == GameCategory.couples) {
        return false;
      }
      if (_selectedCategory != null && g.category != _selectedCategory) {
        return false;
      }
      if (_query.trim().isNotEmpty) {
        final q = _query.trim().toLowerCase();
        return g.title.toLowerCase().contains(q) ||
            g.tagline.toLowerCase().contains(q) ||
            g.category.title.toLowerCase().contains(q);
      }
      return true;
    }).toList();
  }

  void _openGame(GameInfo game) {
    HapticsService.tap();
    showGameDetailSheet(
      context: context,
      game: game,
      prefs: widget.prefs,
      onUpdatePrefs: widget.onUpdatePrefs,
      lanSession: widget.lanSession,
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final border = LokalTheme.border(context);
    final chipBg = LokalTheme.chip(context);
    final topPad = MediaQuery.paddingOf(context).top + 60;
    final modeGames = GameCatalog.all.where((g) {
      if (widget.prefs.familySafe &&
          (g.category == GameCategory.couples || g.id == 'share_or_shot')) {
        return false;
      }
      if (_selectedCategory == null &&
          _query.trim().isEmpty &&
          g.category == GameCategory.couples) {
        return false;
      }
      if (_modeFilter == _PlayModeFilter.singleDevice) {
        return g.mode.supportsPassAndPlay;
      }
      if (_modeFilter == _PlayModeFilter.multiDevice) {
        return g.mode.supportsLan;
      }
      return true;
    }).toList();
    final games = _filteredGames;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: SizedBox.expand(
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(16, topPad, 16, 8),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // Search Bar
                    CupertinoSearchTextField(
                      placeholder: 'Search ${GameCatalog.all.length} party games…',
                      backgroundColor: card,
                      borderRadius: BorderRadius.circular(14),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 11),
                      style: TextStyle(color: primary, fontSize: 15),
                      placeholderStyle:
                          TextStyle(color: secondary, fontSize: 15),
                      onChanged: (v) => setState(() => _query = v),
                    ),
                    const SizedBox(height: 12),

                    // Single Device vs LAN Multi-Device Filter
                    GlassSegmentedControl(
                      segments: [
                        for (final f in _PlayModeFilter.values)
                          GlassSegment(label: f.label),
                      ],
                      selectedIndex: _modeFilter.index,
                      onSegmentSelected: (idx) {
                        HapticsService.tap();
                        setState(
                            () => _modeFilter = _PlayModeFilter.values[idx]);
                      },
                    ),
                    const SizedBox(height: 12),

                    // Category Pills
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        children: [
                          _CategoryPill(
                            label: 'All (${modeGames.length})',
                            selected: _selectedCategory == null,
                            accent: LokalTheme.blue,
                            chipBg: chipBg,
                            primary: primary,
                            onTap: () =>
                                setState(() => _selectedCategory = null),
                          ),
                          const SizedBox(width: 8),
                          for (final cat in GameCategory.values)
                            if (!widget.prefs.familySafe ||
                                cat != GameCategory.couples) ...[
                              _CategoryPill(
                                label: cat.shortTitle,
                                icon: cat.icon,
                                selected: _selectedCategory == cat,
                                accent: cat.accent,
                                chipBg: chipBg,
                                primary: primary,
                                onTap: () => setState(() {
                                  _selectedCategory =
                                      _selectedCategory == cat ? null : cat;
                                }),
                              ),
                              const SizedBox(width: 8),
                            ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Text(
                          '${_selectedCategory?.title.toUpperCase() ?? "ALL GAMES"} (${games.length})',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                            color: secondary,
                          ),
                        ),
                        const Spacer(),
                        if (widget.prefs.familySafe)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: LokalTheme.green.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: const Text(
                              'Family Safe On',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: LokalTheme.green,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    if (games.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: card,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: border),
                        ),
                        child: Column(
                          children: [
                            Icon(CupertinoIcons.search,
                                size: 32, color: secondary),
                            const SizedBox(height: 10),
                            Text(
                              'No matching games',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ]),
                ),
              ),
              if (games.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
                  sliver: SliverGrid(
                    key: ValueKey(
                      '${_modeFilter.name}_${_selectedCategory?.name ?? "all"}_$_query',
                    ),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: MediaQuery.sizeOf(context).width >= 900
                          ? 4
                          : (MediaQuery.sizeOf(context).width >= 600 ? 3 : 2),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio:
                          MediaQuery.sizeOf(context).width >= 600 ? 1.22 : 1.16,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (ctx, idx) {
                        final g = games[idx];
                        return GestureDetector(
                          onTap: () => _openGame(g),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: card,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: border, width: 0.8),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    GameIconBadge(game: g, size: 42),
                                    const Spacer(),
                                    ModeIcons(mode: g.mode, size: 13),
                                  ],
                                ),
                                const Spacer(),
                                Text(
                                  g.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.3,
                                    color: primary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  g.tagline,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    height: 1.25,
                                    color: secondary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${g.minPlayers == g.maxPlayers ? "${g.minPlayers}p" : "${g.minPlayers}–${g.maxPlayers}p"} · ${g.durationMins}m',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: g.accent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                      childCount: games.length,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final Color accent;
  final Color chipBg;
  final Color primary;
  final VoidCallback onTap;

  const _CategoryPill({
    required this.label,
    this.icon,
    required this.selected,
    required this.accent,
    required this.chipBg,
    required this.primary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? accent : chipBg,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 13,
                color: selected ? CupertinoColors.white : accent,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: selected ? CupertinoColors.white : primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
