import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:image_picker/image_picker.dart';

import 'dart:typed_data';
import 'web_store_stub.dart'
    if (dart.library.js_interop) 'web_store.dart'
    as web;
import 'catalog.dart';
export 'catalog.dart';

class Preferences {
  int minutes = noTimeLimit,
      budget = 0,
      place = 0,
      company = 0,
      mood = 0,
      level = -1;
  Set<String> categories = {};
  bool matches(Mission m) =>
      (minutes == noTimeLimit || m.minutes <= minutes) &&
      m.cost <= budget &&
      m.allowsPlace(place) &&
      m.allowsCompany(company) &&
      (level == -1 || level == m.level) &&
      (categories.isEmpty || categories.contains(m.group));
  Map<String, dynamic> toJson() => {
    'minutes': minutes,
    'budget': budget,
    'place': place,
    'company': company,
    'mood': mood,
    'level': level,
    'categories': categories.toList(),
  };
  Preferences();
  Preferences.from(Map data) {
    minutes = data['minutes'] ?? noTimeLimit;
    budget = data['budget'];
    place = data['place'];
    company = data['company'];
    mood = data['mood'];
    level = data['level'];
    categories = Set<String>.from(data['categories']);
  }
  String get summary => [
    durationText(minutes),
    costText(budget),
    places[place],
    if (company > 0) companions[company],
    if (level >= 0) levels[level],
    if (categories.isNotEmpty) '${categories.length}개 분야',
  ].join('  ·  ');
}

String dateLabel(DateTime d) => '${d.year}년 ${d.month}월 ${d.day}일';

class Entry {
  final int id;
  final DateTime time;
  final String review;
  final String? photo;
  const Entry(this.id, this.time, this.review, this.photo);
  Mission get mission => missions[id];
  String get memoryKey => '${time.toIso8601String()}/$id';
  Map<String, dynamic> toJson() => {
    'id': id,
    'time': time.toIso8601String(),
    'review': review,
    'photo': photo,
  };
  Entry.fromJson(Map<String, dynamic> data)
    : this(
        data['id'],
        DateTime.parse(data['time']),
        data['review'],
        data['photo'],
      );
}

class Journal {
  final Directory? dir;
  Journal([this.dir]) : browser = false;
  final bool browser;
  Journal.browser() : browser = true, dir = null;
  Preferences prefs = Preferences();
  Set<int> favorites = {};
  Map<String, String> savedLetters = {};
  static const growthAt = [0, 3, 10, 30, 60, 100, 200, 365];
  static const growthBonus = 5;
  int get treeStage => growthAt.lastIndexWhere((n) => entries.length >= n);
  int get lastGrowthBonus =>
      entries.isNotEmpty && growthAt.contains(entries.length) ? growthBonus : 0;
  int _treeNuts = 0;
  Set<String> keepsakes = {};
  List<String> viewedMemories = [];

  Future<void> remember(Entry item, {bool toggle = false}) =>
      _enqueue(() async {
        final key = item.memoryKey;
        final prevSaved = keepsakes;
        final prevViewed = viewedMemories;
        if (toggle) {
          keepsakes = Set.of(keepsakes);
          if (!keepsakes.remove(key)) keepsakes.add(key);
        } else {
          viewedMemories = [
            key,
            ...viewedMemories.where((k) => k != key).take(11),
          ];
        }
        try {
          await _write(active, entries);
        } catch (_) {
          keepsakes = prevSaved;
          viewedMemories = prevViewed;
          rethrow;
        }
      });
  Future<void> toggleLetter(String date, String body) => _enqueue(() async {
    final next = Map.of(savedLetters);
    if (next.remove(date) == null) next[date] = body;
    final previous = savedLetters;
    savedLetters = next;
    try {
      await _write(active, entries);
    } catch (_) {
      savedLetters = previous;
      rethrow;
    }
  });
  List<int> recent = [];
  bool music = true, effects = true;
  int get xp => entries.fold(0, (s, e) => s + e.mission.xp);
  int get level => xp ~/ 50 + 1;
  Future<Uint8List> bytes(String name) =>
      browser ? web.photo(name) : photo(name).readAsBytes();
  // Serialize changes so a tap on a switch cannot overwrite a mission start.
  Future<void> _tail = Future.value();
  Future<void> _enqueue(Future<void> Function() action) {
    final result = _tail.then((_) => action());
    _tail = result.catchError((Object _) {});
    return result;
  }

  Future<void> save() => _enqueue(() => _write(active, entries));
  Future<void> favorite(int id) async {
    final prev = Set<int>.of(favorites);
    if (!favorites.remove(id)) favorites.add(id);
    try {
      await save();
    } catch (_) {
      favorites = prev;
      rethrow;
    }
  }

  List<Entry> entries = [];
  int? active;
  static const side = 5;
  static const plotCount = side * side;
  List<int> plots = List.filled(plotCount, 0)..[6] = 1;
  // Item IDs are persisted in plots. Keep the original four in order.
  static const prices = [0, 5, 10, 15, 12, 10, 5, 8, 15, 5, 10, 12, 5];
  static List<int> _readPlots(List<dynamic> saved) {
    // The old 3x3 diamond was saved back-to-front, left-to-right.
    // New indices are row-major along the two diagonal axes.
    const legacySlots = [6, 11, 7, 16, 12, 8, 17, 13, 18];
    final result = List<int>.filled(plotCount, 0);
    for (final (i, id) in saved.take(plotCount).indexed) {
      if (id is int && id >= 0 && id < prices.length) {
        result[saved.length == 9 ? legacySlots[i] : i] = id;
      }
    }
    return result;
  }

  int get balance =>
      5 +
      _treeNuts +
      entries.fold<int>(0, (s, e) => s + e.mission.nuts) -
      plots.fold(0, (total, id) => total + prices[id]);
  Future<void> decorate(int index, int item) => _enqueue(() async {
    if (balance + prices[plots[index]] < prices[item]) {
      throw StateError('도토리가 부족해요.');
    }
    final next = List<int>.of(plots)..[index] = item;
    await _write(active, entries, next);
  });

  final _random = Random();
  final List<int> _rests = [];
  int? _lastRest;
  int drawRest([int? previous]) {
    final last = previous ?? _lastRest;
    if (_rests.isEmpty) {
      _rests.addAll([
        for (final (i, m) in missions.indexed)
          if (m.rest) i,
      ]);
      _rests.shuffle(_random);
    }
    if (_rests.last == last) {
      if (_rests.length == 1) {
        _rests.clear();
        return drawRest(last);
      }
      _rests.insert(0, _rests.removeLast());
    }
    return _lastRest = _rests.removeLast();
  }

  List<int> options(Preferences p) => [
    for (final (i, m) in missions.indexed)
      if (!m.rest && p.matches(m)) i,
  ];
  int draw([int? previous]) {
    var pool = options(prefs);
    if (pool.isEmpty) throw StateError('조건에 맞는 미션이 없어요.');
    // Offer an easy first step, then keep the full range for every reroll.
    if (prefs.minutes == noTimeLimit &&
        entries.isEmpty &&
        recent.isEmpty &&
        previous == null) {
      final short = pool.where((i) => missions[i].minutes <= 5).toList();
      if (short.isNotEmpty) pool = short;
    }
    final history = [
      if (previous != null) previous,
      ...recent.take(12),
      ...entries.take(6).map((e) => e.id),
    ];
    for (final i in history) {
      if (pool.length > 1) pool.remove(i);
    }
    final families = history.map((i) => missions[i].family).toSet();
    final themes = history.map((i) => missions[i].theme).toSet();
    final fresh = pool
        .where(
          (i) =>
              !families.contains(missions[i].family) &&
              !themes.contains(missions[i].theme),
        )
        .toList();
    if (fresh.isNotEmpty) pool = fresh;
    final matched = pool.where((i) => missions[i].suits(prefs.mood)).toList();
    if (matched.isNotEmpty && _random.nextDouble() < .8) pool = matched;
    final id = pool[_random.nextInt(pool.length)];
    recent = [id, ...recent.where((x) => x != id).take(19)];
    return id;
  }

  int get bestStreak {
    final days =
        entries
            .map((e) => DateTime.utc(e.time.year, e.time.month, e.time.day))
            .toSet()
            .toList()
          ..sort();
    int best = 0, run = 0;
    for (final (i, day) in days.indexed) {
      run = i > 0 && day.difference(days[i - 1]).inDays == 1 ? run + 1 : 1;
      best = max(best, run);
    }
    return best;
  }

  int get streak {
    final dates = entries
        .map((e) => DateTime.utc(e.time.year, e.time.month, e.time.day))
        .toSet();
    final now = DateTime.now();
    var day = DateTime.utc(now.year, now.month, now.day);
    const one = Duration(days: 1);
    if (!dates.contains(day)) day = day.subtract(one);
    int total = 0;
    while (dates.contains(day)) {
      total++;
      day = day.subtract(one);
    }
    return total;
  }

  File get _file => File('${dir!.path}/journal.json');
  File photo(String name) => File('${dir!.path}/$name');
  Future<void> load() async {
    final raw = browser
        ? await web.read()
        : (dir != null && await _file.exists()
              ? await _file.readAsString()
              : null);
    if (raw == null) return;
    final data = jsonDecode(raw);
    favorites = Set<int>.from(data['favorites'] ?? []);
    savedLetters = Map<String, String>.from(data['savedLetters'] ?? {});
    keepsakes = Set<String>.from(data['keepsakes'] ?? []);
    viewedMemories = List<String>.from(data['viewedMemories'] ?? []);
    _treeNuts = data['treeNuts'] ?? 0;
    recent = List<int>.from(data['recent'] ?? []);
    music = data['music'] ?? true;
    effects = data['effects'] ?? true;
    if (data['prefs'] != null) prefs = Preferences.from(data['prefs']);
    active = data['active'];
    if (data['plots'] != null) plots = _readPlots(data['plots']);
    entries = [for (final value in data['entries']) Entry.fromJson(value)];
  }

  Future<void> _write(
    int? next,
    List<Entry> values, [
    List<int>? layout,
  ]) async {
    // Award only on a new completion, never for a migrated journal or a reread.
    final nextTreeNuts =
        _treeNuts +
        (values.length == entries.length + 1 && growthAt.contains(values.length)
            ? growthBonus
            : 0);
    final raw = jsonEncode({
      'treeNuts': nextTreeNuts,
      'keepsakes': keepsakes.toList(),
      'viewedMemories': viewedMemories,
      'active': next,
      'entries': values,
      'plots': layout ?? plots,
      'prefs': prefs,
      'favorites': favorites.toList(),
      'savedLetters': savedLetters,
      'recent': recent,
      'music': music,
      'effects': effects,
    });
    if (browser) {
      await web.write(raw);
    } else if (dir != null) {
      final tmp = File('${_file.path}.tmp');
      await tmp.writeAsString(raw, flush: true);
      await tmp.rename(_file.path);
    }
    entries = values;
    _treeNuts = nextTreeNuts;
    if (layout != null) plots = layout;
    active = next;
  }

  Future<void> start(int id) => _enqueue(() => _write(id, entries));
  Future<void> finish(String review, XFile? picked, {int? restId}) => _enqueue(
    () async {
      final id = restId ?? active!;
      if (restId != null && !missions[id].rest) throw ArgumentError.value(id);
      final time = DateTime.now();
      final name = picked == null ? null : '${time.microsecondsSinceEpoch}.jpg';
      if (name != null) {
        if (browser) {
          await web.put(name, await picked!.readAsBytes());
        } else {
          await picked!.saveTo(photo(name).path);
        }
      }
      try {
        await _write(restId == null ? null : active, [
          Entry(id, time, review.trim(), name),
          ...entries,
        ]);
      } catch (_) {
        if (name != null) {
          if (browser) {
            await web.remove(name);
          } else {
            await photo(name).delete();
          }
        }
        rethrow;
      }
    },
  );
}
