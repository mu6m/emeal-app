import 'dart:convert';
import 'dart:io';
import 'package:clerk_flutter/clerk_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const String publishableKey = String.fromEnvironment('publishable_key');
const String apiUrl = 'https://emealapi.ledraa.com/api';

Future<void> main() async {
  if (publishableKey.isEmpty) {
    if (kDebugMode)
      print('Please run with --dart-define-from-file=example.json');
    exit(1);
  }
  runApp(EMealApp());
}

class EMealApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ClerkAuth(
      config: ClerkAuthConfig(publishableKey: publishableKey),
      child: MaterialApp(
        title: 'EMeal',
        theme: ThemeData(
          primarySwatch: Colors.green,
          fontFamily: 'Roboto',
          appBarTheme: AppBarTheme(
            backgroundColor: Colors.green.shade700,
            foregroundColor: Colors.white,
            elevation: 0,
          ),
        ),
        debugShowCheckedModeBanner: false,
        home: AuthWrapper(),
      ),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ClerkErrorListener(
          child: ClerkAuthBuilder(
            signedInBuilder: (context, authState) => MainScreen(),
            signedOutBuilder: (context, authState) => LoginScreen(),
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.green.shade400, Colors.green.shade700],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.restaurant_menu, size: 100, color: Colors.white),
          SizedBox(height: 32),
          Text('EMeal',
              style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: Colors.white)),
          Text('Find perfect meals for your diet',
              style: TextStyle(fontSize: 18, color: Colors.white70)),
          SizedBox(height: 48),
          Padding(
              padding: EdgeInsets.symmetric(horizontal: 32),
              child: ClerkAuthentication()),
        ],
      ),
    );
  }
}

class MainScreen extends StatefulWidget {
  @override
  _MainScreenState createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        title: Text(_currentIndex == 0 ? 'Search Recipes' : 'Recipe Chat'),
        leading: IconButton(
          icon: Icon(Icons.menu),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
      ),
      drawer: Drawer(
        child: Column(
          children: [
            DrawerHeader(
              decoration: BoxDecoration(color: Colors.green.shade700),
              child: Center(
                child: Text('EMeal',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold)),
              ),
            ),
            ListTile(
              leading: Icon(Icons.bookmark),
              title: Text('Saved Recipes'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => SavedMealsScreen()));
              },
            ),
            ListTile(
              leading: Icon(Icons.person),
              title: Text('Account'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => AccountScreen()));
              },
            ),
          ],
        ),
      ),
      body: _currentIndex == 0 ? SearchScreen() : ChatScreen(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: [
          BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Search'),
          BottomNavigationBarItem(
              icon: Icon(Icons.chat_bubble_outline), label: 'Chat'),
        ],
      ),
    );
  }
}

class Recipe {
  final int id;
  final String name;
  final String description;
  final String image;
  final int? prepTime;
  final int? cookTime;
  final int? totalTime;
  final int? servings;
  final double? rating;
  final List<String> ingredients;
  final List<String> instructions;
  final int? calories;
  final double? protein;
  final double? fat;
  final double? carbs;

  Recipe({
    required this.id,
    required this.name,
    required this.description,
    required this.image,
    this.prepTime,
    this.cookTime,
    this.totalTime,
    this.servings,
    this.rating,
    required this.ingredients,
    required this.instructions,
    this.calories,
    this.protein,
    this.fat,
    this.carbs,
  });

  factory Recipe.fromJson(Map<String, dynamic> json) {
    return Recipe(
      id: json['id'],
      name: json['name'],
      description: json['description'],
      image: json['image'] ?? '',
      prepTime: json['prep_time_minutes'],
      cookTime: json['cook_time_minutes'],
      totalTime: json['total_time_minutes'],
      servings: json['servings'],
      rating: json['rating']?.toDouble(),
      ingredients: List<String>.from(json['ingredients'] ?? []),
      instructions: List<String>.from(json['instructions'] ?? []),
      calories: json['calories'],
      protein: json['protein']?.toDouble(),
      fat: json['fat']?.toDouble(),
      carbs: json['carbs']?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'image': image,
      'prep_time_minutes': prepTime,
      'cook_time_minutes': cookTime,
      'total_time_minutes': totalTime,
      'servings': servings,
      'rating': rating,
      'ingredients': ingredients,
      'instructions': instructions,
      'calories': calories,
      'protein': protein,
      'fat': fat,
      'carbs': carbs,
    };
  }
}

class SearchScreen extends StatefulWidget {
  @override
  _SearchScreenState createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Recipe> _recipes = [];
  bool _loading = false;
  String _selectedDiet = '';
  String _selectedTime = '';
  String _selectedCalories = '';

  final Map<String, String> dietFilters = {
    'keto': 'Keto',
    'paleo': 'Paleo',
    'vegan': 'Vegan',
    'vegetarian': 'Vegetarian',
    'low_carb': 'Low Carb',
    'high_protein': 'High Protein',
  };

  final Map<String, String> timeFilters = {
    '15': '< 15 min',
    '30': '< 30 min',
    '60': '< 1 hour',
  };

  final Map<String, String> calorieFilters = {
    '300': '< 300 cal',
    '500': '< 500 cal',
    '800': '< 800 cal',
  };

  @override
  void initState() {
    super.initState();
    _searchRecipes();
  }

  Future<void> _searchRecipes() async {
    setState(() => _loading = true);
    try {
      String url = '$apiUrl/recipes/search?';
      if (_searchController.text.isNotEmpty)
        url += 'search=${Uri.encodeComponent(_searchController.text)}&';
      if (_selectedDiet.isNotEmpty) url += 'diet=$_selectedDiet&';
      if (_selectedTime.isNotEmpty) url += 'max_time=$_selectedTime&';
      if (_selectedCalories.isNotEmpty)
        url += 'max_calories=$_selectedCalories&';

      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _recipes = (data['recipes'] as List)
              .map((recipe) => Recipe.fromJson(recipe))
              .toList();
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error loading recipes')));
    }
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: EdgeInsets.all(16),
          child: Column(
            children: [
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search recipes...',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(25)),
                  filled: true,
                  fillColor: Colors.grey.shade100,
                ),
                onSubmitted: (_) => _searchRecipes(),
              ),
              SizedBox(height: 16),
              _buildFilterRow('Diet', dietFilters, _selectedDiet,
                  (v) => setState(() => _selectedDiet = v)),
              SizedBox(height: 8),
              _buildFilterRow('Time', timeFilters, _selectedTime,
                  (v) => setState(() => _selectedTime = v)),
              SizedBox(height: 8),
              _buildFilterRow('Calories', calorieFilters, _selectedCalories,
                  (v) => setState(() => _selectedCalories = v)),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? Center(child: CircularProgressIndicator())
              : ListView.builder(
                  itemCount: _recipes.length,
                  itemBuilder: (context, index) => RecipeCard(_recipes[index]),
                ),
        ),
      ],
    );
  }

  Widget _buildFilterRow(String label, Map<String, String> filters,
      String selected, Function(String) onSelect) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        SizedBox(height: 4),
        Container(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _filterChip('', 'All', selected, onSelect),
              ...filters.entries
                  .map((e) => _filterChip(e.key, e.value, selected, onSelect)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _filterChip(
      String value, String label, String selected, Function(String) onSelect) {
    return Padding(
      padding: EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label, style: TextStyle(fontSize: 12)),
        selected: selected == value,
        onSelected: (s) {
          onSelect(s ? value : '');
          _searchRecipes();
        },
        selectedColor: Colors.green.shade200,
      ),
    );
  }
}

class RecipeCard extends StatelessWidget {
  final Recipe recipe;

  RecipeCard(this.recipe);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => RecipeDetailScreen(recipe))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                  child: recipe.image.isNotEmpty
                      ? Image.network(recipe.image,
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _fallbackImage())
                      : _fallbackImage(),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: IconButton(
                      icon: Icon(Icons.bookmark_add, size: 20),
                      onPressed: () => _saveRecipe(context),
                      color: Colors.green,
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(recipe.name,
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  SizedBox(height: 4),
                  if (recipe.rating != null)
                    Row(
                      children: [
                        Icon(Icons.star, color: Colors.amber, size: 16),
                        Text(' ${recipe.rating!.toStringAsFixed(1)}'),
                      ],
                    ),
                  SizedBox(height: 8),
                  Text(recipe.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.grey.shade600)),
                  SizedBox(height: 8),
                  Row(
                    children: [
                      if (recipe.totalTime != null) ...[
                        Icon(Icons.access_time, size: 16, color: Colors.grey),
                        Text(' ${recipe.totalTime}m'),
                      ],
                      if (recipe.calories != null) ...[
                        SizedBox(width: 16),
                        Icon(Icons.local_fire_department,
                            size: 16, color: Colors.orange),
                        Text(' ${recipe.calories} cal'),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fallbackImage() {
    return Container(
      height: 180,
      width: double.infinity,
      color: Colors.grey.shade300,
      child: Icon(Icons.restaurant, size: 60, color: Colors.grey.shade500),
    );
  }

  Future<void> _saveRecipe(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    final savedRecipes = prefs.getStringList('saved_recipes') ?? [];
    final recipeJson = json.encode(recipe.toJson());

    if (!savedRecipes.contains(recipeJson)) {
      savedRecipes.add(recipeJson);
      await prefs.setStringList('saved_recipes', savedRecipes);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Recipe saved!')));
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Recipe already saved')));
    }
  }
}

class ChatMessage {
  final String text;
  final bool isUser;
  final List<Recipe>? recipes;
  final DateTime timestamp;

  ChatMessage(
      {required this.text,
      required this.isUser,
      this.recipes,
      required this.timestamp});
}

class ChatScreen extends StatefulWidget {
  @override
  _ChatScreenState createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<ChatMessage> _messages = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _messages.add(ChatMessage(
      text:
          "Hi! Ask me for recipe recommendations!\n\nExamples:\n• \"Healthy low-carb recipes\"\n• \"Vegan meals under 30 minutes\"\n• \"High protein chicken recipes\"",
      isUser: false,
      timestamp: DateTime.now(),
    ));
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    final userMessage = _messageController.text.trim();
    _messageController.clear();

    setState(() {
      _messages.add(ChatMessage(
          text: userMessage, isUser: true, timestamp: DateTime.now()));
      _isLoading = true;
    });

    _scrollToBottom();

    try {
      final response = await http.post(
        Uri.parse('https://emealapi.ledraa.com/chat?execute=true'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'message': userMessage}),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final recipesData = data['recipes'];

        List<Recipe> recipes = [];
        if (recipesData != null && recipesData['recipes'] != null) {
          recipes = (recipesData['recipes'] as List)
              .map((recipe) => Recipe.fromJson(recipe))
              .toList();
        }

        String responseText = recipes.isEmpty
            ? "I couldn't find any recipes matching your request. Try being more specific."
            : "I found ${recipes.length} recipe${recipes.length == 1 ? '' : 's'} for you!";

        setState(() {
          _messages.add(ChatMessage(
            text: responseText,
            isUser: false,
            recipes: recipes.isNotEmpty ? recipes : null,
            timestamp: DateTime.now(),
          ));
        });
      } else {
        throw Exception('Failed to get response');
      }
    } catch (e) {
      setState(() {
        _messages.add(ChatMessage(
          text:
              "Sorry, I'm having trouble processing your request. Please try again later.",
          isUser: false,
          timestamp: DateTime.now(),
        ));
      });
    }

    setState(() => _isLoading = false);
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            controller: _scrollController,
            padding: EdgeInsets.all(16),
            itemCount: _messages.length,
            itemBuilder: (context, index) =>
                ChatMessageWidget(_messages[index]),
          ),
        ),
        if (_isLoading)
          Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                CircularProgressIndicator(strokeWidth: 2),
                SizedBox(width: 16),
                Text('Finding recipes...'),
              ],
            ),
          ),
        Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                  color: Colors.grey.withOpacity(0.2),
                  spreadRadius: 1,
                  blurRadius: 3,
                  offset: Offset(0, -1))
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _messageController,
                  decoration: InputDecoration(
                    hintText: 'Ask for recipe recommendations...',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25)),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  ),
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
              SizedBox(width: 8),
              FloatingActionButton(
                mini: true,
                onPressed: _isLoading ? null : _sendMessage,
                child: Icon(Icons.send),
                backgroundColor: Colors.green.shade700,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class ChatMessageWidget extends StatelessWidget {
  final ChatMessage message;

  ChatMessageWidget(this.message);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!message.isUser) ...[
            CircleAvatar(
                backgroundColor: Colors.green.shade700,
                child: Icon(Icons.restaurant, color: Colors.white),
                radius: 16),
            SizedBox(width: 8),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: message.isUser
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: message.isUser
                        ? Colors.green.shade700
                        : Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(message.text,
                      style: TextStyle(
                          color: message.isUser ? Colors.white : Colors.black)),
                ),
                if (message.recipes != null && message.recipes!.isNotEmpty) ...[
                  SizedBox(height: 8),
                  Column(
                      children: message.recipes!
                          .map((recipe) => ChatRecipeCard(recipe))
                          .toList()),
                ],
              ],
            ),
          ),
          if (message.isUser) ...[
            SizedBox(width: 8),
            CircleAvatar(
                backgroundColor: Colors.grey.shade400,
                child: Icon(Icons.person, color: Colors.white),
                radius: 16),
          ],
        ],
      ),
    );
  }
}

class ChatRecipeCard extends StatelessWidget {
  final Recipe recipe;

  ChatRecipeCard(this.recipe);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 8),
      child: Card(
        elevation: 2,
        child: InkWell(
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => RecipeDetailScreen(recipe))),
          child: Padding(
            padding: EdgeInsets.all(12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: recipe.image.isNotEmpty
                      ? Image.network(recipe.image,
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _fallbackImage())
                      : _fallbackImage(),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(recipe.name,
                          style: TextStyle(fontWeight: FontWeight.bold),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                      if (recipe.rating != null)
                        Row(children: [
                          Icon(Icons.star, color: Colors.amber, size: 14),
                          Text(' ${recipe.rating!.toStringAsFixed(1)}',
                              style: TextStyle(fontSize: 12))
                        ]),
                      if (recipe.totalTime != null || recipe.calories != null)
                        Row(
                          children: [
                            if (recipe.totalTime != null) ...[
                              Icon(Icons.access_time,
                                  size: 14, color: Colors.grey),
                              Text(' ${recipe.totalTime}m',
                                  style: TextStyle(fontSize: 12))
                            ],
                            if (recipe.calories != null) ...[
                              SizedBox(width: 8),
                              Icon(Icons.local_fire_department,
                                  size: 14, color: Colors.orange),
                              Text(' ${recipe.calories}',
                                  style: TextStyle(fontSize: 12))
                            ],
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _fallbackImage() {
    return Container(
        width: 60,
        height: 60,
        color: Colors.grey.shade300,
        child: Icon(Icons.restaurant, color: Colors.grey.shade500, size: 30));
  }
}

class RecipeDetailScreen extends StatelessWidget {
  final Recipe recipe;

  RecipeDetailScreen(this.recipe);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: recipe.image.isNotEmpty
                  ? Image.network(recipe.image, fit: BoxFit.cover)
                  : Container(
                      color: Colors.grey.shade300,
                      child: Icon(Icons.restaurant,
                          size: 100, color: Colors.grey.shade500)),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(recipe.name,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      )),
                  SizedBox(height: 16),
                  Text(recipe.description, style: TextStyle(fontSize: 16)),
                  SizedBox(height: 16),
                  _buildInfoRow(),
                  if (recipe.calories != null || recipe.protein != null) ...[
                    SizedBox(height: 16),
                    _buildNutritionInfo()
                  ],
                  SizedBox(height: 24),
                  _buildSection('Ingredients', recipe.ingredients),
                  SizedBox(height: 24),
                  _buildSection('Instructions', recipe.instructions),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        if (recipe.prepTime != null)
          _buildInfoItem('Prep', '${recipe.prepTime}m', Icons.schedule),
        if (recipe.cookTime != null)
          _buildInfoItem('Cook', '${recipe.cookTime}m', Icons.whatshot),
        if (recipe.servings != null)
          _buildInfoItem('Serves', '${recipe.servings}', Icons.people),
        if (recipe.rating != null)
          _buildInfoItem(
              'Rating', '${recipe.rating!.toStringAsFixed(1)}', Icons.star),
      ],
    );
  }

  Widget _buildInfoItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.green),
        Text(value, style: TextStyle(fontWeight: FontWeight.bold)),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  Widget _buildNutritionInfo() {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Nutrition (per serving)',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                if (recipe.calories != null)
                  _buildNutritionItem('Calories', '${recipe.calories}'),
                if (recipe.protein != null)
                  _buildNutritionItem(
                      'Protein', '${recipe.protein!.toStringAsFixed(1)}g'),
                if (recipe.carbs != null)
                  _buildNutritionItem(
                      'Carbs', '${recipe.carbs!.toStringAsFixed(1)}g'),
                if (recipe.fat != null)
                  _buildNutritionItem(
                      'Fat', '${recipe.fat!.toStringAsFixed(1)}g'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNutritionItem(String label, String value) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  Widget _buildSection(String title, List<String> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        SizedBox(height: 12),
        ...items.asMap().entries.map((entry) => Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${entry.key + 1}. ',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  Expanded(child: Text(entry.value)),
                ],
              ),
            )),
      ],
    );
  }
}

class SavedMealsScreen extends StatefulWidget {
  @override
  _SavedMealsScreenState createState() => _SavedMealsScreenState();
}

class _SavedMealsScreenState extends State<SavedMealsScreen> {
  List<Recipe> _savedRecipes = [];

  @override
  void initState() {
    super.initState();
    _loadSavedRecipes();
  }

  Future<void> _loadSavedRecipes() async {
    final prefs = await SharedPreferences.getInstance();
    final savedRecipes = prefs.getStringList('saved_recipes') ?? [];
    setState(() {
      _savedRecipes = savedRecipes
          .map((recipeStr) => Recipe.fromJson(json.decode(recipeStr)))
          .toList();
    });
  }

  Future<void> _removeRecipe(int index) async {
    final prefs = await SharedPreferences.getInstance();
    final savedRecipes = prefs.getStringList('saved_recipes') ?? [];
    savedRecipes.removeAt(index);
    await prefs.setStringList('saved_recipes', savedRecipes);
    _loadSavedRecipes();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Recipe removed')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Saved Recipes')),
      body: _savedRecipes.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.bookmark_border, size: 80, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('No saved recipes yet',
                      style: TextStyle(fontSize: 18, color: Colors.grey)),
                  Text('Save recipes from search or chat'),
                ],
              ),
            )
          : ListView.builder(
              itemCount: _savedRecipes.length,
              itemBuilder: (context, index) => Dismissible(
                key: Key(_savedRecipes[index].id.toString()),
                direction: DismissDirection.endToStart,
                onDismissed: (_) => _removeRecipe(index),
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: EdgeInsets.only(right: 20),
                  color: Colors.red,
                  child: Icon(Icons.delete, color: Colors.white),
                ),
                child: RecipeCard(_savedRecipes[index]),
              ),
            ),
    );
  }
}

class AccountScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Account')),
      body: Center(
        child: ClerkUserButton(
          showName: true,
        ),
      ),
    );
  }
}
