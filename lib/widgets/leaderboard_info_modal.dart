import 'package:flutter/material.dart';
import '../screens/levels_screen.dart';

class LeaderboardInfoModal extends StatelessWidget {
  final List<LeaderboardUser> topUsers;
  final int highestLevel;
  final int totalUsers;

  const LeaderboardInfoModal({
    super.key,
    required this.topUsers,
    required this.highestLevel,
    required this.totalUsers,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: BoxDecoration(
        color: Color(0xFFFFFFFF),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(
          color: const Color(0xFF3B82F6).withOpacity(0.2),
        ),
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFE5E7EB),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Leaderboard Stats',
                    style: TextStyle(
                      color: const Color(0xFF111418),
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Stats Grid
                  Row(
                    children: [
                      _buildStatCard(
                        'Highest Level',
                        '$highestLevel',
                        Icons.military_tech,
                        const Color(0xFF3B82F6),
                      ),
                      const SizedBox(width: 16),
                      _buildStatCard(
                        'Total Users',
                        '$totalUsers',
                        Icons.groups,
                        const Color(0xFF10B981),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  // Top Users Section
                  const Text(
                    'Hall of Fame',
                    style: TextStyle(
                      color: const Color(0xFF111418),
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...topUsers.asMap().entries.map((entry) {
                    final index = entry.key;
                    final user = entry.value;
                    return _buildHallOfFameItem(index + 1, user);
                  }),
                  const SizedBox(height: 32),
                  // How it works section
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAFAFA),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFFF3F4F6),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              color: const Color(0xFF3B82F6),
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'How It Works',
                              style: TextStyle(
                                color: const Color(0xFF111418),
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildInfoItem(
                          'Complete meals to earn XP',
                          Icons.restaurant_menu,
                        ),
                        _buildInfoItem(
                          'Level up by earning XP',
                          Icons.trending_up,
                        ),
                        _buildInfoItem(
                          'Compete with other users',
                          Icons.people,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: color.withOpacity(0.2),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              color: color,
              size: 24,
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                color: const Color(0xFF5F6470),
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHallOfFameItem(int rank, LeaderboardUser user) {
    final colors = [
      const Color(0xFFFFD700), // Gold
      const Color(0xFFC0C0C0), // Silver
      const Color(0xFFCD7F32), // Bronze
    ];
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: colors[rank - 1].withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors[rank - 1].withOpacity(0.1),
              border: Border.all(
                color: colors[rank - 1],
                width: 2,
              ),
            ),
            child: Center(
              child: Text(
                '$rank',
                style: TextStyle(
                  color: colors[rank - 1],
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.username,
                  style: const TextStyle(
                    color: const Color(0xFF111418),
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Level ${user.level} • ${user.xp} XP',
                  style: TextStyle(
                    color: const Color(0xFF5F6470),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.emoji_events,
            color: colors[rank - 1],
            size: 24,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(String text, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(
            icon,
            color: const Color(0xFF5F6470),
            size: 16,
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              color: const Color(0xFF5F6470),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
} 