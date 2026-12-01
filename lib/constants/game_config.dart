import 'package:flutter/material.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';

class PointsConfig {
  static const int early1Day = 10;
  static const int early2Days = 12;
  static const int early3Days = 15;
  static const int early1Week = 20;
  static const int onTime = 8;
  static const int late1Day = 2;
  static const int late2Days = 1;
  static const int late3Plus = 0;
  static const int noDeadline = 3;
}

class StreakBonusTier {
  final int minStreak;
  final int bonus;
  const StreakBonusTier({required this.minStreak, required this.bonus});
}

const List<StreakBonusTier> streakBonusTiers = [
  StreakBonusTier(minStreak: 30, bonus: 25),
  StreakBonusTier(minStreak: 14, bonus: 15),
  StreakBonusTier(minStreak: 7, bonus: 10),
  StreakBonusTier(minStreak: 3, bonus: 5),
  StreakBonusTier(minStreak: 2, bonus: 2),
];

class LevelTier {
  final String name;
  final int minPoints;
  final Color color;
  const LevelTier({required this.name, required this.minPoints, required this.color});
}

const List<LevelTier> levels = [
  LevelTier(name: 'Beginner', minPoints: 0, color: Color(0xFF94A3B8)),
  LevelTier(name: 'Rising Star', minPoints: 150, color: Color(0xFF60A5FA)),
  LevelTier(name: 'Achiever', minPoints: 450, color: Color(0xFFA78BFA)),
  LevelTier(name: 'Scholar', minPoints: 900, color: Color(0xFF818CF8)),
  LevelTier(name: 'Expert', minPoints: 1800, color: Color(0xFF22D3EE)),
  LevelTier(name: 'Master', minPoints: 3500, color: Color(0xFFFBBF24)),
  LevelTier(name: 'Legend', minPoints: 7500, color: Color(0xFFF59E0B)),
];

class AchievementStatsCheck {
  final int completedTasks;
  final int points;
  final int bestStreak;
  const AchievementStatsCheck({
    required this.completedTasks,
    required this.points,
    required this.bestStreak,
  });
}

class AchievementDef {
  final String id;
  final String name;
  final String desc;
  final String icon;
  final Color color;
  final bool Function(AchievementStatsCheck) check;

  const AchievementDef({
    required this.id,
    required this.name,
    required this.desc,
    required this.icon,
    required this.color,
    required this.check,
  });
}

final List<AchievementDef> achievements = [
  AchievementDef(
    id: 'first_task',
    name: 'First Step',
    desc: 'Complete your first task',
    icon: 'target',
    color: const Color(0xFF22D3EE),
    check: (s) => s.completedTasks >= 1,
  ),
  AchievementDef(
    id: 'ten_tasks',
    name: 'Getting Momentum',
    desc: 'Complete 10 tasks',
    icon: 'notebook-check-outline',
    color: const Color(0xFF60A5FA),
    check: (s) => s.completedTasks >= 10,
  ),
  AchievementDef(
    id: 'twenty_five',
    name: 'Quarter Century',
    desc: 'Complete 25 tasks',
    icon: 'check-decagram',
    color: const Color(0xFF34D399),
    check: (s) => s.completedTasks >= 25,
  ),
  AchievementDef(
    id: 'fifty_tasks',
    name: 'Half Century',
    desc: 'Complete 50 tasks',
    icon: 'medal-outline',
    color: const Color(0xFFA78BFA),
    check: (s) => s.completedTasks >= 50,
  ),
  AchievementDef(
    id: 'hundred_tasks',
    name: 'Centurion',
    desc: 'Complete 100 tasks',
    icon: 'shield-star-outline',
    color: const Color(0xFF818CF8),
    check: (s) => s.completedTasks >= 100,
  ),
  AchievementDef(
    id: 'two_fifty_tasks',
    name: 'Grand Scholar',
    desc: 'Complete 250 tasks',
    icon: 'crown-outline',
    color: const Color(0xFFFBBF24),
    check: (s) => s.completedTasks >= 250,
  ),
  AchievementDef(
    id: 'streak_5',
    name: 'Ignited',
    desc: '5-day study streak',
    icon: 'fire',
    color: const Color(0xFFFB923C),
    check: (s) => s.bestStreak >= 5,
  ),
  AchievementDef(
    id: 'streak_14',
    name: 'Fortnight Warrior',
    desc: '14-day study streak',
    icon: 'lightning-bolt',
    color: const Color(0xFF22D3EE),
    check: (s) => s.bestStreak >= 14,
  ),
  AchievementDef(
    id: 'streak_30',
    name: 'Unstoppable',
    desc: '30-day study streak',
    icon: 'flare',
    color: const Color(0xFFF43F5E),
    check: (s) => s.bestStreak >= 30,
  ),
  AchievementDef(
    id: 'points_250',
    name: 'Point Collector',
    desc: 'Earn 250 points',
    icon: 'star-outline',
    color: const Color(0xFFFBBF24),
    check: (s) => s.points >= 250,
  ),
  AchievementDef(
    id: 'points_1000',
    name: 'Point Hunter',
    desc: 'Earn 1,000 points',
    icon: 'star-shooting-outline',
    color: const Color(0xFFC084FC),
    check: (s) => s.points >= 1000,
  ),
  AchievementDef(
    id: 'points_2500',
    name: 'Point Legend',
    desc: 'Earn 2,500 points',
    icon: 'trophy-award',
    color: const Color(0xFFF59E0B),
    check: (s) => s.points >= 2500,
  ),
];

const String defaultAvatar = 'icon:book-open-page-variant:#2563EB';

const List<String> iconAvatars = [
  'school',
  'book-open-page-variant',
  'notebook-edit',
  'brain',
  'rocket-launch',
  'lightning-bolt',
  'trophy',
  'crown',
  'star-four-points',
  'atom',
  'dna',
  'microscope',
  'telescope',
  'calculator-variant',
  'code-braces',
  'laptop',
  'compass-outline',
  'target',
  'fire',
  'shield-star',
  'diamond-stone',
  'lightbulb-on',
  'palette',
  'music',
  'headphones',
  'gamepad-variant',
  'basketball',
  'earth',
  'moon-waning-crescent',
  'owl',
  'robot',
  'alien',
  'wizard-hat',
  'sword-cross',
  'coffee',
  'leaf',
];

const List<Color> avatarColors = [
  Color(0xFF2563EB),
  Color(0xFF4F46E5),
  Color(0xFF0EA5E9),
  Color(0xFF059669),
  Color(0xFFD97706),
  Color(0xFFDB2777),
];

class NewsIconOption {
  final String id;
  final String label;
  const NewsIconOption({required this.id, required this.label});
}

const List<NewsIconOption> newsIcons = [
  NewsIconOption(id: 'bullhorn', label: 'Announcement'),
  NewsIconOption(id: 'rocket-launch', label: 'Release'),
  NewsIconOption(id: 'creation', label: 'Feature'),
  NewsIconOption(id: 'lightbulb-on', label: 'Tip'),
  NewsIconOption(id: 'trophy', label: 'Milestone'),
  NewsIconOption(id: 'target', label: 'Goal'),
  NewsIconOption(id: 'star', label: 'Highlight'),
  NewsIconOption(id: 'fire', label: 'Hot'),
  NewsIconOption(id: 'diamond-stone', label: 'Premium'),
  NewsIconOption(id: 'alert-circle', label: 'Notice'),
];

const String adminEmail = 'malikabhishek.mn@gmail.com';
const String adminUid = '4ZGrNre1ZTVKRL6DUygg1QaFPA3';

class SortOption {
  final String value;
  final String label;
  final String icon;
  const SortOption({required this.value, required this.label, required this.icon});
}

const List<SortOption> sortOptions = [
  SortOption(value: 'deadline', label: 'Deadline (Soonest)', icon: 'calendar-clock'),
  SortOption(value: 'created', label: 'Newest first', icon: 'clock-outline'),
  SortOption(value: 'oldest', label: 'Oldest first', icon: 'history'),
  SortOption(value: 'points', label: 'Points (High first)', icon: 'star'),
  SortOption(value: 'alpha', label: 'A -> Z', icon: 'sort-alphabetical-ascending'),
  SortOption(value: 'alpha-desc', label: 'Z -> A', icon: 'sort-alphabetical-descending'),
];

/// Maps every MDI icon string key stored in Firestore / constants to an IconData.
IconData resolveMdiIcon(String? name) {
  switch (name) {
    case 'school':
      return MdiIcons.school;
    case 'book-open-page-variant':
      return MdiIcons.bookOpenPageVariant;
    case 'notebook-edit':
      return MdiIcons.notebookEdit;
    case 'notebook-check-outline':
      return MdiIcons.notebookCheckOutline;
    case 'check-decagram':
      return MdiIcons.checkDecagram;
    case 'medal-outline':
      return MdiIcons.medalOutline;
    case 'shield-star-outline':
      return MdiIcons.shieldStarOutline;
    case 'crown-outline':
      return MdiIcons.crownOutline;
    case 'brain':
      return MdiIcons.brain;
    case 'rocket-launch':
      return MdiIcons.rocketLaunch;
    case 'lightning-bolt':
      return MdiIcons.lightningBolt;
    case 'trophy':
      return MdiIcons.trophy;
    case 'trophy-award':
      return MdiIcons.trophyAward;
    case 'crown':
      return MdiIcons.crown;
    case 'star-four-points':
      return MdiIcons.starFourPoints;
    case 'star-outline':
      return MdiIcons.starOutline;
    case 'star-shooting-outline':
      return MdiIcons.starShootingOutline;
    case 'star':
      return MdiIcons.star;
    case 'atom':
      return MdiIcons.atom;
    case 'dna':
      return MdiIcons.dna;
    case 'microscope':
      return MdiIcons.microscope;
    case 'telescope':
      return MdiIcons.telescope;
    case 'calculator-variant':
      return MdiIcons.calculatorVariant;
    case 'code-braces':
      return MdiIcons.codeBraces;
    case 'laptop':
      return MdiIcons.laptop;
    case 'compass-outline':
      return MdiIcons.compassOutline;
    case 'target':
      return MdiIcons.target;
    case 'fire':
      return MdiIcons.fire;
    case 'flare':
      return MdiIcons.flare;
    case 'shield-star':
      return MdiIcons.shieldStar;
    case 'diamond-stone':
      return MdiIcons.diamondStone;
    case 'lightbulb-on':
      return MdiIcons.lightbulbOn;
    case 'palette':
      return MdiIcons.palette;
    case 'music':
      return MdiIcons.music;
    case 'headphones':
      return MdiIcons.headphones;
    case 'gamepad-variant':
      return MdiIcons.gamepadVariant;
    case 'basketball':
      return MdiIcons.basketball;
    case 'earth':
      return MdiIcons.earth;
    case 'moon-waning-crescent':
      return MdiIcons.moonWaningCrescent;
    case 'owl':
      return MdiIcons.owl;
    case 'robot':
      return MdiIcons.robot;
    case 'alien':
      return MdiIcons.alien;
    case 'wizard-hat':
      return MdiIcons.wizardHat;
    case 'sword-cross':
      return MdiIcons.swordCross;
    case 'coffee':
      return MdiIcons.coffee;
    case 'leaf':
      return MdiIcons.leaf;
    case 'bullhorn':
      return MdiIcons.bullhorn;
    case 'creation':
      return MdiIcons.creation;
    case 'alert-circle':
      return MdiIcons.alertCircle;
    case 'alert-circle-outline':
      return MdiIcons.alertCircleOutline;
    case 'calendar-clock':
      return MdiIcons.calendarClock;
    case 'clock-outline':
      return MdiIcons.clockOutline;
    case 'history':
      return MdiIcons.history;
    case 'sort-alphabetical-ascending':
      return MdiIcons.sortAlphabeticalAscending;
    case 'sort-alphabetical-descending':
      return MdiIcons.sortAlphabeticalDescending;
    case 'delete-outline':
      return MdiIcons.deleteOutline;
    case 'broom':
      return MdiIcons.broom;
    case 'logout':
      return MdiIcons.logout;
    case 'email-check-outline':
      return MdiIcons.emailCheckOutline;
    default:
      return MdiIcons.bookOpenPageVariant;
  }
}
