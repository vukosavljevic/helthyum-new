import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import 'package:dio/dio.dart';
import '../viewmodels/meal_plan_viewmodel.dart';

class AuthService {
  // For iOS Simulator, use localhost:3000
  static const String baseUrl = 'https://api.helthyum.com';
  static const String tokenKey = 'auth_token';
  static const String userKey = 'user_data';

  final SharedPreferences _prefs;
  late final Dio _dio;

  AuthService(this._prefs) {
    _dio = Dio();
  }

  // Get stored token
  Future<String?> getToken() async {
    return _prefs.getString(tokenKey);
  }

  // Get stored user
  Future<User?> getCurrentUser() async {
    final userStr = _prefs.getString(userKey);
    if (userStr != null) {
      return User.fromJson(json.decode(userStr));
    }
    return null;
  }

  // Get user profile from API
  Future<User> getUserProfile() async {
    try {
      final token = await getToken();
      if (token == null) {
        throw Exception('No authentication token found');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/user/me'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('Profile Response status: ${response.statusCode}');
      print('Profile Response body: ${response.body}');

      if (response.statusCode == 200) {
        final userData = json.decode(response.body);
        final user = User.fromJson(userData);
        
        await _saveUserData(user);
        
        return user;
      } else {
        final error = json.decode(response.body);
        throw Exception(error['message'] ?? 'Failed to get user profile');
      }
    } catch (e) {
      print('Get profile error: $e');
      throw Exception('Failed to get user profile: $e');
    }
  }

  // Store user session
  Future<void> _saveUserSession(String token, User user) async {
    await _prefs.setString(tokenKey, token);
    await _saveUserData(user);
  }

  // Store user data
  Future<void> _saveUserData(User user) async {
    await _prefs.setString(userKey, json.encode(user.toJson()));
  }

  // Clear user session
  Future<void> logout() async {
    await _prefs.remove(tokenKey);
    await _prefs.remove(userKey);
    
    // Reset the MealPlanViewModel instance
    MealPlanViewModel.resetInstance();
  }

  Future<User> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'email': email,
          'password': password,
        }),
      );

      print('Login Response status: ${response.statusCode}');
      print('Login Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final token = data['token'];
        
        // Store the token first
        await _prefs.setString(tokenKey, token);
        
        // Get user profile after successful login
        final user = await getUserProfile();
        
        await updateUserTasks('/me/dailyTasks', {'dailyLoginCompleted': true});
        
        return user;
      } else {
        final error = json.decode(response.body);
        throw Exception(error['message'] ?? 'Login failed');
      }
    } catch (e) {
      print('Login error: $e');
      throw Exception('Failed to connect to server: $e');
    }
  }

  Future<User> register(String username, String email, String password, String country, String countryCode) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'username': username,
          'email': email,
          'password': password,
          'country' : country,
          'countryCode' : countryCode
        }),
      );

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 201) {
        final data = json.decode(response.body);
        final token = data['token'];
        
        final user = User(
          id: '',
          username: username,
          email: email,
          isPremium: false,
        );
        
        await _saveUserSession(token, user);
        return user;
      } else {
        final error = json.decode(response.body);
        throw Exception(error['message'] ?? 'Registration failed');
      }
    } catch (e) {
      print('Register error: $e');
      throw Exception('Failed to connect to server: $e');
    }
  }

  Future<void> updateUserProfile(String age, String height, String weight) async {
    try {
      final token = await getToken();
      if (token == null) throw 'No authentication token found';

      // Parse values from strings to integers
      int? parsedAge;
      int? parsedHeight;
      int? parsedWeight;
      
      try {
        parsedAge = int.tryParse(age);
        parsedHeight = int.tryParse(height);
        parsedWeight = int.tryParse(weight);
      } catch (e) {
        print('Error parsing profile values: $e');
      }

      // Format the data according to backend requirements
      final updateData = {
        'age': parsedAge,
        'height': parsedHeight,
        'weight': parsedWeight,
      };

      final response = await http.patch(
        Uri.parse('$baseUrl/user/me'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode(updateData),
      );

      print('Update Profile Response status: ${response.statusCode}');
      print('Update Profile Response body: ${response.body}');

      if (response.statusCode == 200) {
        // Update local storage
        try {
          final responseBody = response.body;
          // Check if response body is not empty
          if (responseBody.isNotEmpty) {
            // Try to decode the response as JSON
            final dynamic decodedResponse = json.decode(responseBody);
            
            // Make sure the response is a valid JSON object (Map)
            if (decodedResponse is Map<String, dynamic>) {
              final updatedUser = User.fromJson(decodedResponse);
              await _saveUserData(updatedUser);
            } else {
              print('Warning: Response is not a valid user object. Skipping local update.');
            }
          }
        } catch (e) {
          print('Error parsing user data from response: $e');
          // Continue without updating local storage
        }
      } else {
        try {
          final dynamic error = json.decode(response.body);
          if (error is Map<String, dynamic> && error.containsKey('message')) {
            throw Exception(error['message']);
          } else {
            throw Exception('Failed to update user preferences: ${response.statusCode}');
          }
        } catch (e) {
          throw Exception('Failed to update user preferences: ${response.statusCode}');
        }
      }
    } catch (e) {
      print('Update profile error: $e');
      throw Exception('Failed to update profile: $e');
    }
  }

  Future<void> updateUserSettings(Map<String, dynamic> settings) async {
    try {
      final token = await getToken();
      if (token == null) throw Exception('No authentication token found');

      final formattedSettings = {
        'dailyCalorieGoal': settings['dailyCalorieGoal'],
        'weeklyWeightGoal': settings['weeklyWeightGoal'],
        'country': settings['country'],
        'countryCode': settings['countryCode'],
        'dailyBudget': settings['dailyBudget'],
        'dietaryPreferences': settings['dietaryPreferences'] ?? [],
        'dietaryRestrictions': settings['dietaryRestrictions'] ?? [],
        'defaultTown': settings['defaultTown'] ?? 'Zagreb',
      };

      final response = await http.patch(
        Uri.parse('$baseUrl/user/me/settings'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(formattedSettings),
      );

      print('Update Settings Response status: ${response.statusCode}');
      print('Update Settings Response body: ${response.body}');

      if (response.statusCode == 200) {
        // Update local user data
        try {
          final responseBody = response.body;
          // Check if response body is not empty
          if (responseBody.isNotEmpty) {
            // Try to decode the response as JSON
            final dynamic userData = jsonDecode(responseBody);
            
            // Make sure the response is a valid JSON object (Map)
            if (userData is Map<String, dynamic>) {
              final user = User.fromJson(userData);
              await _saveUserData(user);
            } else {
              print('Warning: Response is not a valid user object. Skipping local update.');
            }
          }
        } catch (e) {
          print('Error parsing user data from response: $e');
          // Continue without updating local storage
        }
      } else {
        try {
          final dynamic error = jsonDecode(response.body);
          if (error is Map<String, dynamic> && error.containsKey('message')) {
            throw Exception(error['message']);
          } else {
            throw Exception('Failed to update user settings: ${response.statusCode}');
          }
        } catch (e) {
          throw Exception('Failed to update user settings: ${response.statusCode}');
        }
      }
    } catch (e) {
      print('Error updating user settings: $e');
      throw Exception('Failed to update user settings: $e');
    }
  }

  // Update user XP and level
  Future<Map<String, dynamic>?> updateUserXPAndLevel(int xpAmount, bool leveledUp) async {
    try {
      final token = await getToken();
      if (token == null) {
        throw Exception('No token found');
      }

      // Get current user before update
      final currentUser = await getCurrentUser();
      print("Before update - Level: ${currentUser?.level}, XP: ${currentUser?.xp}");

      final Map<String, dynamic> requestBody = {
        'xp': xpAmount,
        'resetXP': false, // Never reset XP on the server, we'll handle it locally
        'noLevelUp': true, // Tell the server not to handle level up logic
        'clientHandled': true, // Add a flag to indicate client is handling XP
      };
      
      if (leveledUp) {
        requestBody['levelUp'] = true;
      }

      print("Sending XP update request: $requestBody");

      final response = await http.patch(
        Uri.parse('$baseUrl/user/me/xp'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(requestBody),
      );

      print('XP/Level update response status: ${response.statusCode}');
      print('XP/Level update response body: ${response.body}');

      if (response.statusCode == 200) {
        // We'll return the response data, but we won't use it to update the local user data
        // The ViewModel will handle the local update based on its own calculations
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to update XP/Level: ${response.statusCode}');
      }
    } catch (e) {
      print('Error updating XP/Level: $e');
      return null;
    }
  }

  // Update user XP (backward compatibility)
  Future<Map<String, dynamic>?> updateUserXP(int xpAmount) async {
    return updateUserXPAndLevel(xpAmount, false);
  }

  // Store user data locally without making an API call
  Future<void> saveUserDataLocally(User user) async {
    await _saveUserData(user);
    print("Saved user data locally - Level: ${user.level}, XP: ${user.xp}");
  }

  /// Toggle meal completion status on the backend
  Future<Map<String, dynamic>?> toggleMealCompletion(String mealId) async {
    try {
      final token = await getToken();
      if (token == null) {
        throw Exception('No authentication token found');
      }

      // Add noXP=true query parameter to prevent the server from awarding XP
      final response = await http.patch(
        Uri.parse('$baseUrl/meals/$mealId/complete?noXP=true'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        print('Meal completion toggled successfully: $responseData');
        return responseData;
      } else {
        print('Failed to toggle meal completion: ${response.statusCode} - ${response.body}');
        return null;
      }
    } catch (e) {
      print('Error toggling meal completion: $e');
      return null;
    }
  }

  Future<bool> updateLastLoginAndCheckStreak() async {
    try {
      final token = await getToken();
      if (token == null) {
        print("STREAK AUTH: No token found");
        return false;
      }

      final response = await http.get(
        Uri.parse('$baseUrl/user/me'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode != 200) {
        print("STREAK AUTH: Failed to get user from API");
        return false;
      }

      // Parse the user data from server response
      final userData = json.decode(response.body);
      final serverUser = User.fromJson(userData);
      
      // Step 2: Check if this is the first login of the day
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      
      // If lastLogin is null, this is the first login ever
      if (serverUser.lastLogin == null) {
        print("STREAK AUTH: First login ever detected");
        
        // Set streak to 1 for first login
        final updatedUser = User(
          id: serverUser.id,
          username: serverUser.username,
          email: serverUser.email,
          isPremium: serverUser.isPremium,
          createdAt: serverUser.createdAt,
          lastLogin: now,
          age: serverUser.age,
          height: serverUser.height,
          weight: serverUser.weight,
          settings: serverUser.settings,
          image: serverUser.image,
          currentStreak: 1, // First day streak
          mealsEaten: serverUser.mealsEaten,
          xp: serverUser.xp,
          level: serverUser.level,
          meals: serverUser.meals,
          dailyLoginCompleted: serverUser.dailyLoginCompleted,
          premiumExpirationDate: serverUser.premiumExpirationDate,
          dailyMealCompleted: serverUser.dailyMealCompleted,
          weeklyStreakChallenge: serverUser.weeklyStreakChallenge,
          dailyTasksLastReset: serverUser.dailyTasksLastReset,
          weeklyTasksLastReset: serverUser.weeklyTasksLastReset,
        );
        
        // Step 3: Only now update lastLogin on server after checking
        await updateUserLastLoginOnServer(now);
        
        // Step 4: Save to local storage after server update is complete
        await saveUserDataLocally(updatedUser);
        
        print("STREAK AUTH: Updated first login - streak set to 1");
        return true;
      }
      
      // Get the server's last login date (without time)
      final lastLogin = DateTime(
        serverUser.lastLogin!.year,
        serverUser.lastLogin!.month,
        serverUser.lastLogin!.day,
      );
      
      print("STREAK AUTH: Last login date from server: $lastLogin");
      
      // If last login was today already, not first login of the day
      if (lastLogin == today) {
        print("STREAK AUTH: Not first login of the day (same day)");
        return false;
      }
      
      // If last login was yesterday, increment streak
      final yesterday = DateTime(now.year, now.month, now.day - 1);
      int newStreak = serverUser.currentStreak ?? 0;
      
      print("STREAK AUTH: Yesterday was: $yesterday, last login: $lastLogin");
      
      if (lastLogin == yesterday) {
        // Consecutive day, increment streak
        newStreak += 1;
        print("STREAK AUTH: Consecutive login - incrementing streak to $newStreak");
      } else if (lastLogin.isBefore(yesterday)) {
        // Not consecutive, reset streak to 1
        newStreak = 1;
        print("STREAK AUTH: Streak broken - resetting to 1");
      } else {
        // This case should not happen (last login in the future)
        print("STREAK AUTH: WARNING - Last login date appears to be in the future!");
        newStreak = 1;
      }
      
      // Update user with new streak
      final updatedUser = User(
        id: serverUser.id,
        username: serverUser.username,
        email: serverUser.email,
        isPremium: serverUser.isPremium,
        createdAt: serverUser.createdAt,
        lastLogin: now,
        age: serverUser.age,
        height: serverUser.height,
        weight: serverUser.weight,
        settings: serverUser.settings,
        image: serverUser.image,
        currentStreak: newStreak,
        mealsEaten: serverUser.mealsEaten,
        xp: serverUser.xp,
        level: serverUser.level,
        meals: serverUser.meals,
        dailyLoginCompleted: serverUser.dailyLoginCompleted,
        premiumExpirationDate: serverUser.premiumExpirationDate,
        dailyMealCompleted: serverUser.dailyMealCompleted,
        weeklyStreakChallenge: serverUser.weeklyStreakChallenge,
        dailyTasksLastReset: serverUser.dailyTasksLastReset,
        weeklyTasksLastReset: serverUser.weeklyTasksLastReset,
      );
      
      // Update server first
      await updateUserLastLoginOnServer(now);
      
      // Then update local storage
      await saveUserDataLocally(updatedUser);
      
      print("STREAK AUTH: Updated streak to $newStreak and last login to $now");
      return true; // Show streak popup
    } catch (e) {
      print("STREAK AUTH: Error updating streak: $e");
      return false;
    }
  }
  
  // Update user's lastLogin date on the server
  Future<void> updateUserLastLoginOnServer(DateTime lastLogin) async {
    try {
      final token = await getToken();
      if (token == null) {
        throw Exception('No authentication token found');
      }

      final response = await http.patch(
        Uri.parse('$baseUrl/user/me/lastLogin'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode({
          'lastLogin': lastLogin.toIso8601String(),
        }),
      );

      if (response.statusCode != 200) {
        print('Failed to update lastLogin on server: ${response.statusCode}');
      }
    } catch (e) {
      print('Error updating lastLogin on server: $e');
    }
  }
  
  // Update user tasks (daily tasks and weekly challenges)
  Future<Map<String, dynamic>?> updateUserTasks(String endpoint, Map<String, dynamic> taskData) async {
    try {
      final token = await getToken();
      if (token == null) {
        throw Exception('No authentication token found');
      }

      final response = await http.patch(
        Uri.parse('$baseUrl/user$endpoint'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode(taskData),
      );

      print('Update Tasks Response status: ${response.statusCode}');
      print('Update Tasks Response body: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        
        // Update the user data in local storage if the response includes user data
        if (responseData['xp'] != null && responseData['level'] != null) {
          final currentUser = await getCurrentUser();
          if (currentUser != null) {
            // Create an updated user with the new XP and level
            final updatedUserJson = currentUser.toJson();
            updatedUserJson['xp'] = responseData['xp'];
            updatedUserJson['level'] = responseData['level'];
            
            // Add task completion status
            if (responseData['dailyLoginCompleted'] != null) {
              updatedUserJson['dailyLoginCompleted'] = responseData['dailyLoginCompleted'];
            }
            if (responseData['dailyMealCompleted'] != null) {
              updatedUserJson['dailyMealCompleted'] = responseData['dailyMealCompleted'];
            }
            if (responseData['weeklyStreakChallenge'] != null) {
              updatedUserJson['weeklyStreakChallenge'] = responseData['weeklyStreakChallenge'];
            }
            
            // Save the updated user
            await _saveUserData(User.fromJson(updatedUserJson));
          }
        }
        
        return responseData;
      } else {
        final error = json.decode(response.body);
        throw Exception(error['message'] ?? 'Failed to update user tasks');
      }
    } catch (e) {
      print('Error updating user tasks: $e');
      return null;
    }
  }
  
  // Reset user tasks (for testing or manual reset)
  Future<bool> resetUserTasks({bool resetWeekly = false}) async {
    try {
      final token = await getToken();
      if (token == null) {
        throw Exception('No authentication token found');
      }

      final response = await http.post(
        Uri.parse('$baseUrl/user/me/resetTasks'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode({
          'resetWeekly': resetWeekly,
        }),
      );

      if (response.statusCode == 200) {
        // Update the user data in local storage
        final responseData = json.decode(response.body);
        final currentUser = await getCurrentUser();
        if (currentUser != null) {
          final updatedUserJson = currentUser.toJson();
          updatedUserJson['dailyLoginCompleted'] = false;
          updatedUserJson['dailyMealCompleted'] = false;
          if (resetWeekly) {
            updatedUserJson['weeklyStreakChallenge'] = false;
          }
          await _saveUserData(User.fromJson(updatedUserJson));
        }
        return true;
      } else {
        return false;
      }
    } catch (e) {
      print('Error resetting user tasks: $e');
      return false;
    }
  }

  // Helper method to fix and correct last login date if it's in the future
  Future<bool> fixLastLoginDateIfNeeded() async {
    try {
      // Get user data directly from server to ensure it's up-to-date
      final token = await getToken();
      if (token == null) {
        return false;
      }

      final response = await http.get(
        Uri.parse('$baseUrl/user/me'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode != 200) {
        return false;
      }

      final userData = json.decode(response.body);
      final serverUser = User.fromJson(userData);
      
      final now = DateTime.now();
      
      // Check if last login is in the future
      if (serverUser.lastLogin != null && serverUser.lastLogin!.isAfter(now)) {
        print("STREAK FIX: Last login is in the future! Fixing date from ${serverUser.lastLogin} to $now");
        
        // Update the server first with corrected time
        await updateUserLastLoginOnServer(now);
        
        // Then update local storage
        final updatedUser = User(
          id: serverUser.id,
          username: serverUser.username,
          email: serverUser.email,
          isPremium: serverUser.isPremium,
          createdAt: serverUser.createdAt,
          lastLogin: now, // Fix to current time
          age: serverUser.age,
          height: serverUser.height,
          weight: serverUser.weight,
          settings: serverUser.settings,
          image: serverUser.image,
          currentStreak: serverUser.currentStreak,
          mealsEaten: serverUser.mealsEaten,
          xp: serverUser.xp,
          level: serverUser.level,
          meals: serverUser.meals,
          dailyLoginCompleted: serverUser.dailyLoginCompleted,
          premiumExpirationDate: serverUser.premiumExpirationDate,
          dailyMealCompleted: serverUser.dailyMealCompleted,
          weeklyStreakChallenge: serverUser.weeklyStreakChallenge,
          dailyTasksLastReset: serverUser.dailyTasksLastReset,
          weeklyTasksLastReset: serverUser.weeklyTasksLastReset,
        );
        
        await saveUserDataLocally(updatedUser);
        return true;
      }
      
      return false;
    } catch (e) {
      print("STREAK FIX: Error fixing lastLogin date: $e");
      return false;
    }
  }
  
  // Increment meals eaten counter for the user
  Future<bool> incrementMealsEaten() async {
    return updateMealsEaten(1);
  }
  
  // Update meals eaten count
  Future<bool> updateMealsEaten(int increment, {bool reset = false}) async {
    try {
      final token = await getToken();
      if (token == null) {
        print("MEALS EATEN: No token found");
        return false;
      }

      // First, get the current count to verify before updating
      final currentCount = await getMealsEatenCount();
      print("MEALS EATEN: Current count before update: $currentCount");

      final response = await http.patch(
        Uri.parse('$baseUrl/user/me/meals-eaten'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode({
          'increment': increment,
          'reset': reset
        }),
      );

      if (response.statusCode != 200) {
        print("MEALS EATEN: Failed to update meals eaten count");
        return false;
      }

      final data = json.decode(response.body);
      final newCount = data['mealsEaten'] ?? 0;
      print("MEALS EATEN: Successfully updated. Server count: $newCount (Increment: $increment, Reset: $reset)");
      
      // Update the local user data
      final currentUser = await getCurrentUser();
      if (currentUser != null) {
        final updatedUser = User(
          id: currentUser.id,
          username: currentUser.username,
          email: currentUser.email,
          isPremium: currentUser.isPremium,
          createdAt: currentUser.createdAt,
          lastLogin: currentUser.lastLogin,
          age: currentUser.age,
          height: currentUser.height,
          weight: currentUser.weight,
          settings: currentUser.settings,
          image: currentUser.image,
          currentStreak: currentUser.currentStreak,
          mealsEaten: newCount,
          xp: currentUser.xp,
          level: currentUser.level,
          meals: currentUser.meals,
          dailyLoginCompleted: currentUser.dailyLoginCompleted,
          premiumExpirationDate: currentUser.premiumExpirationDate,
          dailyMealCompleted: currentUser.dailyMealCompleted,
          weeklyStreakChallenge: currentUser.weeklyStreakChallenge,
          dailyTasksLastReset: currentUser.dailyTasksLastReset,
          weeklyTasksLastReset: currentUser.weeklyTasksLastReset,
        );
        await _saveUserData(updatedUser);
        print("MEALS EATEN: Updated local storage with new count: $newCount");
      }
      
      return true;
    } catch (e) {
      print("MEALS EATEN: Error updating meals eaten count: $e");
      return false;
    }
  }
  
  // Reset meals eaten counter
  Future<bool> resetMealsEaten() async {
    return updateMealsEaten(0, reset: true);
  }
  
  // Get current meals eaten count
  Future<int> getMealsEatenCount() async {
    try {
      final token = await getToken();
      if (token == null) {
        print("MEALS EATEN: No token found");
        return 0;
      }

      // First check local storage
      final localUser = await getCurrentUser();
      final localCount = localUser?.mealsEaten ?? 0;
      print("MEALS EATEN: Local count from storage: $localCount");

      final response = await http.get(
        Uri.parse('$baseUrl/user/me/meals-eaten'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode != 200) {
        print("MEALS EATEN: Failed to get meals eaten count from server");
        return localCount; // Return local count if server request fails
      }

      final data = json.decode(response.body);
      final serverCount = data['mealsEaten'] ?? 0;
      print("MEALS EATEN: Server returned count: $serverCount");
      return serverCount;
    } catch (e) {
      print("MEALS EATEN: Error getting meals eaten count: $e");
      
      // Fallback to local count
      final localUser = await getCurrentUser();
      return localUser?.mealsEaten ?? 0;
    }
  }
} 