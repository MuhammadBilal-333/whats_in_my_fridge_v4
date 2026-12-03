import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/recipe.dart';

class LocalDb {
  LocalDb._();
  static final instance = LocalDb._();

  Database? _db;
  bool get isReady => _db != null;

  Future<void> init() async {
    if (kIsWeb || _db != null) return;
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, 'whats_in_my_fridge.db');

    _db = await openDatabase(
      fullPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE recipes (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            category TEXT NOT NULL,
            cuisine TEXT NOT NULL,
            data_json TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE fridge_ingredients (
            name TEXT PRIMARY KEY
          )
        ''');

        await db.execute('''
          CREATE TABLE favorites (
            recipe_id TEXT PRIMARY KEY
          )
        ''');

        await db.execute('''
          CREATE TABLE history (
            recipe_id TEXT PRIMARY KEY,
            viewed_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE local_users (
            email TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            password TEXT NOT NULL
          )
        ''');
      },
    );
  }

  Future<void> upsertRecipes(List<Recipe> items) async {
    if (_db == null) return;
    final batch = _db!.batch();
    for (final r in items) {
      batch.insert(
        'recipes',
        {
          'id': r.id,
          'name': r.name,
          'category': r.category,
          'cuisine': r.cuisine,
          'data_json': jsonEncode({
            'id': r.id,
            'name': r.name,
            'imageUrl': r.imageUrl,
            'description': r.description,
            'category': r.category,
            'cuisine': r.cuisine,
            'difficulty': r.difficulty,
            'dietary': r.dietary,
            'ingredients': r.ingredients.map((e) => e.toJson()).toList(),
            'preparationTime': r.preparationTime,
            'cookingTime': r.cookingTime,
            'servings': r.servings,
            'rating': r.rating,
            'reviewCount': r.reviewCount,
            'instructions': r.instructions,
          }),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<Recipe>> getAllRecipes() async {
    if (_db == null) return [];
    final rows = await _db!.query('recipes');
    return rows
        .map((row) => Recipe.fromJson(
            Map<String, dynamic>.from(jsonDecode(row['data_json'] as String))))
        .toList();
  }

  Future<List<String>> getIngredients() async {
    if (_db == null) return [];
    final rows = await _db!.query('fridge_ingredients');
    return rows.map((r) => r['name'] as String).toList();
  }

  Future<void> saveIngredients(List<String> items) async {
    if (_db == null) return;
    final batch = _db!.batch();
    batch.delete('fridge_ingredients');
    for (final item in items) {
      batch.insert(
        'fridge_ingredients',
        {'name': item},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<Set<String>> getFavorites() async {
    if (_db == null) return {};
    final rows = await _db!.query('favorites');
    return rows.map((r) => r['recipe_id'] as String).toSet();
  }

  Future<void> setFavorite(String recipeId, bool isFav) async {
    if (_db == null) return;
    if (isFav) {
      await _db!.insert(
        'favorites',
        {'recipe_id': recipeId},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } else {
      await _db!.delete(
        'favorites',
        where: 'recipe_id = ?',
        whereArgs: [recipeId],
      );
    }
  }

  Future<void> saveAllFavorites(Set<String> ids) async {
    if (_db == null) return;
    final batch = _db!.batch();
    batch.delete('favorites');
    for (final id in ids) {
      batch.insert(
        'favorites',
        {'recipe_id': id},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<HistoryEntry>> getHistory() async {
    if (_db == null) return [];
    final rows = await _db!.query('history', orderBy: 'viewed_at DESC');
    return rows
        .map((r) => HistoryEntry(
              recipeId: r['recipe_id'] as String,
              viewedAt: DateTime.tryParse(r['viewed_at'] as String) ??
                  DateTime.now(),
            ))
        .toList();
  }

  Future<void> saveHistory(List<HistoryEntry> entries) async {
    if (_db == null) return;
    final batch = _db!.batch();
    batch.delete('history');
    for (final e in entries) {
      batch.insert(
        'history',
        {
          'recipe_id': e.recipeId,
          'viewed_at': e.viewedAt.toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> clearHistory() async {
    if (_db == null) return;
    await _db!.delete('history');
  }

  Future<void> saveLocalUser(String name, String email, String password) async {
    if (_db == null) return;
    await _db!.insert(
      'local_users',
      {
        'email': email.trim().toLowerCase(),
        'name': name.trim(),
        'password': password,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, Object?>?> getLocalUser(String email) async {
    if (_db == null) return null;
    final rows = await _db!.query(
      'local_users',
      where: 'email = ?',
      whereArgs: [email.trim().toLowerCase()],
      limit: 1,
    );
    return rows.isNotEmpty ? rows.first : null;
  }
}
