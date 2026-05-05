import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../widgets/leaderboard_info_modal.dart';

class LeaderboardUser {
  final String id;
  final String username;
  final String? image;
  final int xp;
  final int level;

  LeaderboardUser({
    required this.id,
    required this.username,
    this.image,
    required this.xp,
    required this.level,
  });

  factory LeaderboardUser.fromJson(Map<String, dynamic> json) {
    // Calculate the correct level and XP based on total XP
    final totalXp = json['xp'] ?? 0;
    final calculatedLevel = json['level'];

    return LeaderboardUser(
      id: json['_id'] ?? json['id'] ?? '',
      username: json['username'] ?? 'Unknown',
      image: json['image'],
      xp: totalXp,
      level: calculatedLevel,
    );
  }
}

class LevelsScreen extends StatefulWidget {
  const LevelsScreen({super.key});

  @override
  State<LevelsScreen> createState() => _LevelsScreenState();
}

class _LevelsScreenState extends State<LevelsScreen> {
  bool _isLoading = true;
  List<LeaderboardUser> _users = [];
  String? _currentUserId;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchLeaderboard();
  }

  Future<void> _fetchLeaderboard() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Get current user ID
      final prefs = await SharedPreferences.getInstance();
      final authService = AuthService(prefs);
      final currentUser = await authService.getCurrentUser();
      _currentUserId = currentUser?.id;

      // Fetch all users
      final token = await authService.getToken();
      if (token == null) {
        throw Exception('No authentication token found');
      }

      final response = await http.get(
        Uri.parse('${ApiService.baseUrl}/user/all'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> usersJson = json.decode(response.body);
        
        // Convert to LeaderboardUser objects
        final users = usersJson.map((user) => LeaderboardUser.fromJson(user)).toList();
        
        // Sort by level first (highest first), then by XP (highest first) for same level
        users.sort((a, b) {
          final levelComparison = b.level.compareTo(a.level);
          if (levelComparison != 0) return levelComparison;
          return b.xp.compareTo(a.xp);
        });
        
        setState(() {
          _users = users;
          _isLoading = false;
        });
      } else {
        throw Exception('Failed to load users: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _error = 'Failed to load leaderboard: $e';
        _isLoading = false;
      });
      print('Error fetching leaderboard: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFFFFFFF),
      body: SafeArea(
        child: _isLoading
            ? _buildLoadingState()
            : _error != null
                ? _buildErrorState()
                : _buildLeaderboard(),
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            color: Color(0xFF3B82F6),
          ),
          SizedBox(height: 16),
          Text(
            'Loading leaderboard...',
            style: TextStyle(
              color: const Color(0xFF111418),
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              color: Colors.red.withOpacity(0.8),
              size: 48,
            ),
            const SizedBox(height: 16),
            Text(
              'Error Loading Leaderboard',
              style: TextStyle(
                color: const Color(0xFF111418),
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _error ?? 'An unknown error occurred',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: const Color(0xFF5F6470),
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _fetchLeaderboard,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF3B82F6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Try Again',
                style: TextStyle(
                  color: const Color(0xFF111418),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLeaderboard() {
    // Extract top 3 users
    final List<LeaderboardUser> topUsers = _users.length > 3 
        ? _users.sublist(0, 3) 
        : _users;
    
    // Remaining users
    final List<LeaderboardUser> remainingUsers = _users.length > 3 
        ? _users.sublist(3) 
        : [];

    return RefreshIndicator(
      onRefresh: _fetchLeaderboard,
      color: const Color(0xFF3B82F6),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Leaderboard',
                    style: TextStyle(
                      color: const Color(0xFF111418),
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _showLeaderboardInfo(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF3B82F6).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFF3B82F6).withOpacity(0.2),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.emoji_events,
                            color: const Color(0xFF3B82F6),
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Top Users',
                            style: TextStyle(
                              color: const Color(0xDD111418),
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              
              // Top 3 Users
              if (topUsers.isNotEmpty)
                _buildTopUsersSection(topUsers),
              
              const SizedBox(height: 32),
              
              // Divider with text
              Row(
                children: [
                  Expanded(
                    child: Divider(
                      color: const Color(0xFFF3F4F6),
                      thickness: 1,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'Rankings',
                      style: TextStyle(
                        color: const Color(0xFF5F6470),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Divider(
                      color: const Color(0xFFF3F4F6),
                      thickness: 1,
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 16),
              
              // Remaining Users List
              ...List.generate(
                remainingUsers.length,
                (index) => _buildLeaderboardItem(
                  index + 4,
                  remainingUsers[index],
                  isCurrentUser: remainingUsers[index].id == _currentUserId,
                ),
              ),
              
              // If no users are available
              if (_users.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Column(
                      children: [
                        Icon(
                          Icons.people_outline,
                          color: const Color(0xFF9AA0A6),
                          size: 48,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No users found',
                          style: TextStyle(
                            color: const Color(0xFF5F6470),
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopUsersSection(List<LeaderboardUser> topUsers) {
    // Arrange users in the order: 2nd, 1st, 3rd
    final List<Widget> topUserWidgets = [];
    
    // Add 2nd place (if available)
    if (topUsers.length > 1) {
      topUserWidgets.add(_buildTopUser(topUsers[1], '2nd', 2));
    }
    
    // Add 1st place (if available)
    if (topUsers.isNotEmpty) {
      topUserWidgets.add(_buildTopUser(topUsers[0], '1st', 1));
    }
    
    // Add 3rd place (if available)
    if (topUsers.length > 2) {
      topUserWidgets.add(_buildTopUser(topUsers[2], '3rd', 3));
    }
    
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: topUserWidgets,
    );
  }

  Widget _buildTopUser(LeaderboardUser user, String position, int rank) {
    final bool isCurrentUser = user.id == _currentUserId;
    final double height = rank == 1 ? 160 : 140;
    
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        // Profile image with position badge
        Stack(
          children: [
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFFAFAFA),
                border: Border.all(
                  color: isCurrentUser
                      ? const Color(0xFF3B82F6).withOpacity(0.5)
                      : const Color(0xFF3B82F6).withOpacity(0.2),
                  width: isCurrentUser ? 2 : 1,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(35),
                child: user.image != null && user.image!.isNotEmpty
                    ? Image.network(
                        user.image!,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Icon(
                            Icons.person,
                            color: const Color(0xFF5F6470),
                            size: 35,
                          );
                        },
                      )
                    : Icon(
                        Icons.person,
                        color: const Color(0xFF5F6470),
                        size: 35,
                      ),
              ),
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: rank == 1
                      ? Colors.amber
                      : rank == 2
                          ? Colors.grey.shade300
                          : Colors.brown.shade300,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Color(0xFFFFFFFF),
                    width: 2,
                  ),
                ),
                child: Text(
                  position,
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          width: 90,
          height: height,
          decoration: BoxDecoration(
            color: const Color(0xFFFAFAFA),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isCurrentUser
                  ? const Color(0xFF3B82F6).withOpacity(0.3)
                  : const Color(0xFFF3F4F6),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Level badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF3B82F6).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Level ${user.level}',
                  style: const TextStyle(
                    color: Color(0xFF3B82F6),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // Username
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  user.username,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: const Color(0xFF111418),
                    fontSize: 14,
                    fontWeight: isCurrentUser ? FontWeight.bold : FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 4),
              // XP
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.star,
                    color: const Color(0xFFFFC107),
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${user.xp} XP',
                    style: const TextStyle(
                      color: Color(0xFFFFC107),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              // Current user indicator
              if (isCurrentUser) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3B82F6).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'You',
                    style: TextStyle(
                      color: Color(0xFF3B82F6),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLeaderboardItem(int rank, LeaderboardUser user, {bool isCurrentUser = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCurrentUser
              ? const Color(0xFF3B82F6).withOpacity(0.3)
              : const Color(0xFFF3F4F6),
        ),
      ),
      child: Row(
        children: [
          // Enhanced Rank Circle
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFFAFAFA),
              border: Border.all(
                color: const Color(0xFF3B82F6).withOpacity(0.3),
                width: 1.5,
              ),
            ),
            child: Center(
              child: Text(
                '$rank',
                style: const TextStyle(
                  color: const Color(0xFF111418),
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          // User profile image
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFFE5E7EB),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: user.image != null && user.image!.isNotEmpty
                  ? Image.network(
                      user.image!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Icon(
                          Icons.person,
                          color: const Color(0xFF5F6470),
                          size: 24,
                        );
                      },
                    )
                  : Icon(
                      Icons.person,
                      color: const Color(0xFF5F6470),
                      size: 24,
                    ),
            ),
          ),
          const SizedBox(width: 16),
          // Username and level
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        user.username,
                        style: TextStyle(
                          color: const Color(0xFF111418),
                          fontSize: 16,
                          fontWeight: isCurrentUser ? FontWeight.bold : FontWeight.normal,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),

                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Level ${user.level}',
                  style: TextStyle(
                    color: const Color(0xFF5F6470),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          // XP
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFFFC107).withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFFFFC107).withOpacity(0.2),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.star,
                  color: const Color(0xFFFFC107),
                  size: 14,
                ),
                const SizedBox(width: 4),
                Text(
                  '${user.xp}',
                  style: const TextStyle(
                    color: Color(0xFFFFC107),
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showLeaderboardInfo(BuildContext context) {
    final topUsers = _users.take(3).toList();
    final highestLevel = _users.isNotEmpty ? _users.first.level : 0;
    final totalUsers = _users.length;
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => LeaderboardInfoModal(
        topUsers: topUsers,
        highestLevel: highestLevel,
        totalUsers: totalUsers,
      ),
    );
  }
} 