import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/recipe.dart';
import 'local_db.dart';
import 'offline_chef.dart';

class AppServices extends ChangeNotifier {
  AppServices._();
  static final instance = AppServices._();

  bool firebaseReady = false;
  bool isSignedIn = false;
  bool guestMode = false;
  String displayName = 'John';
  String email = '';
  String? photoUrl;
  ThemeMode themeMode = ThemeMode.light;
  bool notificationsEnabled = true;

  List<Recipe> recipes = [];
  List<String> ingredients = [];
  Set<String> favorites = {};
  List<HistoryEntry> historyEntries = [];
  SharedPreferences? prefs;

  Future<void> initialize({required bool firebaseReady}) async {
    this.firebaseReady = firebaseReady;
    prefs = await SharedPreferences.getInstance();
    await LocalDb.instance.init();

    final savedThemeIdx = prefs!.getInt('themeMode');
    if (savedThemeIdx != null &&
        savedThemeIdx >= 0 &&
        savedThemeIdx < ThemeMode.values.length) {
      themeMode = ThemeMode.values[savedThemeIdx];
    } else {
      themeMode = ThemeMode.light;
    }

    notificationsEnabled = prefs!.getBool('notificationsEnabled') ?? true;
    photoUrl = prefs!.getString('localPhotoPath');
    final savedGuest = prefs!.getString('guestDisplayName');
    if (savedGuest == null || savedGuest == 'Ayesha Khan' || savedGuest == 'Aisha Khan') { await prefs!.setString('guestDisplayName', 'John'); }

    final raw = await rootBundle.loadString('assets/data/recipes.json');
    recipes = (jsonDecode(raw) as List)
        .map((e) => Recipe.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    if (LocalDb.instance.isReady) {
      await LocalDb.instance.upsertRecipes(recipes);
    }

    final seeded = prefs!.getBool('seeded_sqflite_v1') ?? false;
    if (!seeded) {
      favorites = _pickSeedIds([
        'Tomato Omelette',
        'Vegetable Pasta',
        'Chicken Fried Rice',
        'Potato Cutlets',
        'Creamy Pasta',
        'Chicken Biryani',
      ]);

      final now = DateTime.now();
      final historySeeds = [
        ('Creamy Pasta', now.subtract(const Duration(hours: 2))),
        ('Tomato Omelette', now.subtract(const Duration(days: 1, hours: 1))),
        ('Mixed Vegetable Curry', now.subtract(const Duration(days: 2))),
        ('Chicken Fried Rice', now.subtract(const Duration(days: 3))),
      ];

      historyEntries = [];
      for (final (title, time) in historySeeds) {
        final match = recipes
            .where((r) => r.name.toLowerCase() == title.toLowerCase())
            .firstOrNull;
        if (match != null) {
          historyEntries.add(HistoryEntry(recipeId: match.id, viewedAt: time));
        }
      }

      ingredients = ['Egg', 'Tomato', 'Onion'];

      await LocalDb.instance.saveAllFavorites(favorites);
      await LocalDb.instance.saveHistory(historyEntries);
      await LocalDb.instance.saveIngredients(ingredients);
      await prefs!.setStringList('favorites', favorites.toList());
      await prefs!.setStringList('ingredients', ingredients);
      await prefs!.setBool('seeded_sqflite_v1', true);
    } else if (LocalDb.instance.isReady) {
      favorites = await LocalDb.instance.getFavorites();
      ingredients = await LocalDb.instance.getIngredients();
      historyEntries = await LocalDb.instance.getHistory();
    } else {
      favorites = (prefs!.getStringList('favorites') ?? []).toSet();
      ingredients = prefs!.getStringList('ingredients') ?? [];
      final rawHistory = prefs!.getStringList('history_v2') ?? [];
      historyEntries = rawHistory
          .map((s) {
            try {
              return HistoryEntry.fromJson(
                  Map<String, dynamic>.from(jsonDecode(s)));
            } catch (_) {
              return null;
            }
          })
          .whereType<HistoryEntry>()
          .toList();
    }

    OfflineChef.registerCatalog(recipes);

    if (firebaseReady) {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) _setUser(user);
      FirebaseAuth.instance.authStateChanges().listen((user) {
        if (user != null) {
          _setUser(user);
        } else if (!guestMode) {
          isSignedIn = false;
          notifyListeners();
        }
      });
    }
  }

  Set<String> _pickSeedIds(List<String> titles) {
    final ids = <String>{};
    for (final t in titles) {
      final found = recipes
          .where((r) => r.name.toLowerCase() == t.toLowerCase())
          .firstOrNull;
      if (found != null) ids.add(found.id);
    }
    return ids;
  }

  void _setUser(User user) {
    isSignedIn = true;
    guestMode = false;
    displayName = user.displayName?.trim().isNotEmpty == true
        ? user.displayName!
        : (user.email?.split('@').first ?? 'Cook');
    email = user.email ?? '';
    photoUrl = user.photoURL ?? prefs?.getString('localPhotoPath');
    notifyListeners();
  }

  Future<String?> signIn(String email, String password) async {
    OfflineChef.registerCatalog(recipes);

    if (firebaseReady) {
      try {
        final c = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        _setUser(c.user!);
        await LocalDb.instance.saveLocalUser(displayName, email, password);
        return null;
      } on FirebaseAuthException catch (e) {
        if (e.code != 'network-request-failed') {
          return e.message ?? 'Unable to sign in.';
        }
      }
    }

    final local = await LocalDb.instance.getLocalUser(email);
    if (local != null && local['password'] == password) {
      isSignedIn = true;
      guestMode = false;
      displayName = local['name'] as String;
      this.email = local['email'] as String;
      photoUrl = prefs?.getString('localPhotoPath');
      notifyListeners();
      return null;
    }
    return 'No matching offline account found. Connect to internet or use Continue as Guest.';
  }

  Future<String?> signUp(String name, String email, String password) async {
    await LocalDb.instance.saveLocalUser(name, email, password);
    OfflineChef.registerCatalog(recipes);

    if (firebaseReady) {
      try {
        final c = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        await c.user?.updateDisplayName(name.trim());
        _setUser(c.user!);
        displayName = name.trim();
        notifyListeners();
        return null;
      } on FirebaseAuthException catch (e) {
        if (e.code != 'network-request-failed') {
          return e.message ?? 'Unable to create account.';
        }
      }
    }

    isSignedIn = true;
    guestMode = false;
    displayName = name.trim();
    this.email = email.trim();
    photoUrl = prefs?.getString('localPhotoPath');
    notifyListeners();
    return null;
  }

  void continueAsGuest() {
    guestMode = true;
    isSignedIn = true;
    displayName = prefs?.getString('guestDisplayName') ?? 'John';
    email = 'guest@whatsinmyfridge.app';
    photoUrl = prefs?.getString('localPhotoPath');
    notifyListeners();
  }

  Future<void> updateDisplayName(String newName) async {
    final clean = newName.trim();
    if (clean.isEmpty) return;
    displayName = clean;
    if (guestMode) {
      await prefs?.setString('guestDisplayName', clean);
    } else if (firebaseReady && FirebaseAuth.instance.currentUser != null) {
      try {
        await FirebaseAuth.instance.currentUser!.updateDisplayName(clean);
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> signOut() async {
    if (firebaseReady && !guestMode) {
      try {
        await FirebaseAuth.instance.signOut();
      } catch (_) {}
    }
    isSignedIn = false;
    guestMode = false;
    displayName = 'John';
    email = '';
    notifyListeners();
  }

  Future<String?> uploadProfilePhoto(String filePath) async {
    photoUrl = filePath;
    await prefs?.setString('localPhotoPath', filePath);
    notifyListeners();

    if (!firebaseReady ||
        guestMode ||
        FirebaseAuth.instance.currentUser == null ||
        kIsWeb) {
      return null;
    }
    try {
      final user = FirebaseAuth.instance.currentUser!;
      final ref = FirebaseStorage.instance
          .ref()
          .child('profile_photos/${user.uid}.jpg');
      await ref.putFile(File(filePath));
      final downloadUrl = await ref.getDownloadURL();
      photoUrl = downloadUrl;
      await prefs?.setString('localPhotoPath', downloadUrl);
      await user.updatePhotoURL(downloadUrl);
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set(
        {'displayName': displayName, 'email': email, 'photoUrl': downloadUrl},
        SetOptions(merge: true),
      );
      notifyListeners();
    } catch (_) {}
    return null;
  }

  Future<void> setTheme(ThemeMode mode) async {
    themeMode = mode;
    await prefs?.setInt('themeMode', mode.index);
    notifyListeners();
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    notificationsEnabled = enabled;
    await prefs?.setBool('notificationsEnabled', enabled);
    notifyListeners();
  }

  void addIngredient(String value) {
    final parts =
        value.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty);
    var changed = false;
    for (final v in parts) {
      if (!ingredients.any((e) => e.toLowerCase() == v.toLowerCase())) {
        ingredients.add(v);
        changed = true;
      }
    }
    if (changed) {
      LocalDb.instance.saveIngredients(ingredients);
      prefs?.setStringList('ingredients', ingredients);
      notifyListeners();
    }
  }

  void removeIngredient(String v) {
    ingredients.remove(v);
    LocalDb.instance.saveIngredients(ingredients);
    prefs?.setStringList('ingredients', ingredients);
    notifyListeners();
  }

  void clearIngredients() {
    ingredients.clear();
    LocalDb.instance.saveIngredients(ingredients);
    prefs?.setStringList('ingredients', ingredients);
    notifyListeners();
  }

  static const Map<String, String> _desiAliases = {
    'aloo': 'potato', 'alu': 'potato', 'matar': 'pea', 'mutter': 'pea',
    'gajar': 'carrot', 'anda': 'egg', 'anday': 'egg', 'pyaz': 'onion',
    'pyaaz': 'onion', 'tamatar': 'tomato', 'daal': 'lentil', 'dal': 'lentil',
    'gosht': 'beef', 'mutton': 'beef', 'qeema': 'beef', 'keema': 'beef',
    'bhindi': 'okra', 'palak': 'spinach', 'chawal': 'rice', 'doodh': 'milk',
    'murghi': 'chicken', 'dahi': 'yogurt', 'lehsan': 'garlic', 'adrak': 'ginger',
    'mirch': 'chili', 'chana': 'chickpea', 'choley': 'chickpea', 'chai': 'tea',
    'suji': 'semolina', 'besan': 'gram flour', 'aata': 'flour', 'roti': 'flour',
  };

  String _norm(String s) {
    var clean = s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9 ]'), '').trim();
    if (_desiAliases.containsKey(clean)) return _desiAliases[clean]!;
    for (final entry in _desiAliases.entries) {
      if (clean == entry.key) return entry.value;
    }
    if (clean.endsWith('es') && clean.length > 4) {
      clean = clean.substring(0, clean.length - 2);
    } else if (clean.endsWith('s') && clean.length > 3) {
      clean = clean.substring(0, clean.length - 1);
    }
    return clean;
  }

  bool _ingredientMatches(String recipeIngredient, Set<String> userNorms) {
    final target = _norm(recipeIngredient);
    if (target.isEmpty) return false;
    for (final u in userNorms) {
      if (u.isEmpty) continue;
      if (target == u || target.contains(u) || u.contains(target)) {
        return true;
      }
    }
    return false;
  }

  /// Matches only main (non-pantry-spice) ingredients so basic salt/oil/spices
  /// never block a recipe from being 100% ready.
  ({int matched, int missing, double percent, List<String> missingNames}) match(
      Recipe r) {
    final have = ingredients.map(_norm).toSet();
    final mainNames = r.ingredients
        .map((e) => e.name)
        .where((n) => !OfflineChef.isPantryBasic(n))
        .toList();
    final checkList = mainNames.isNotEmpty
        ? mainNames
        : r.ingredients.map((e) => e.name).toList();

    final matched = checkList.where((n) => _ingredientMatches(n, have)).length;
    final missing =
        checkList.where((n) => !_ingredientMatches(n, have)).toList();
    return (
      matched: matched,
      missing: missing.length,
      percent: checkList.isEmpty ? 0 : (matched / checkList.length) * 100,
      missingNames: missing,
    );
  }

  /// Recipes that can be cooked RIGHT NOW with 0 outside main ingredients.
  List<Recipe> get readyNowRecipes {
    if (ingredients.isEmpty) return [];
    final exact = recipes.where((r) {
      final m = match(r);
      return m.matched > 0 && m.missing == 0;
    }).toList();
    exact.sort((a, b) => match(b).matched.compareTo(match(a).matched));
    return exact;
  }

  /// Close matches from the 107-recipe dataset missing at most 2 outside items.
  List<Recipe> get nearMatchRecipes {
    if (ingredients.isEmpty) return [];
    final close = recipes.where((r) {
      final m = match(r);
      return m.matched > 0 && m.missing >= 1 && m.missing <= 2;
    }).toList();
    close.sort((a, b) {
      final ma = match(a);
      final mb = match(b);
      final cmpMissing = ma.missing.compareTo(mb.missing);
      if (cmpMissing != 0) return cmpMissing;
      return mb.percent.compareTo(ma.percent);
    });
    return close;
  }

  /// Instant offline custom recipe built strictly from the user's fridge items.
  Recipe? get customFridgeRecipe =>
      ingredients.isEmpty ? null : OfflineChef.buildExactFridgeRecipe(ingredients);

  List<Recipe> get recommendations {
    if (ingredients.isEmpty) return recipes.take(10).toList();
    final exactMatches = readyNowRecipes;
    return <Recipe>[
      ...exactMatches,
      if (customFridgeRecipe != null) customFridgeRecipe!,
    ];
  }

  void toggleFavorite(Recipe r) {
    final adding = !favorites.contains(r.id);
    if (adding) {
      favorites.add(r.id);
    } else {
      favorites.remove(r.id);
    }
    LocalDb.instance.setFavorite(r.id, adding);
    prefs?.setStringList('favorites', favorites.toList());
    _syncFavorite(r);
    notifyListeners();
  }

  Future<void> _syncFavorite(Recipe r) async {
    if (firebaseReady &&
        !guestMode &&
        FirebaseAuth.instance.currentUser != null) {
      try {
        final ref = FirebaseFirestore.instance
            .collection('users')
            .doc(FirebaseAuth.instance.currentUser!.uid)
            .collection('favorites')
            .doc(r.id);
        if (favorites.contains(r.id)) {
          await ref.set(
              {'recipeId': r.id, 'updatedAt': FieldValue.serverTimestamp()});
        } else {
          await ref.delete();
        }
      } catch (_) {}
    }
  }

  bool isFavorite(Recipe r) => favorites.contains(r.id);

  void addHistory(Recipe r) {
    historyEntries.removeWhere((e) => e.recipeId == r.id);
    historyEntries.insert(
      0,
      HistoryEntry(recipeId: r.id, viewedAt: DateTime.now()),
    );
    if (historyEntries.length > 50) {
      historyEntries = historyEntries.take(50).toList();
    }
    LocalDb.instance.saveHistory(historyEntries);
    _persistHistoryPrefs();
    notifyListeners();
  }

  Future<void> clearHistory() async {
    historyEntries.clear();
    await LocalDb.instance.clearHistory();
    await _persistHistoryPrefs();
    notifyListeners();
  }

  Future<void> _persistHistoryPrefs() async {
    await prefs?.setStringList(
      'history_v2',
      historyEntries.map((e) => jsonEncode(e.toJson())).toList(),
    );
  }

  List<Recipe> get favoriteRecipes =>
      recipes.where((r) => favorites.contains(r.id)).toList();

  List<({Recipe recipe, DateTime viewedAt})> get historyItems {
    final result = <({Recipe recipe, DateTime viewedAt})>[];
    for (final entry in historyEntries) {
      final recipe = recipes.where((r) => r.id == entry.recipeId).firstOrNull;
      if (recipe != null) {
        result.add((recipe: recipe, viewedAt: entry.viewedAt));
      }
    }
    return result;
  }

  List<Recipe> get historyRecipes => historyItems.map((e) => e.recipe).toList();
}

