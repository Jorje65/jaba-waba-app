import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme.dart';

class CrosswordScreen extends StatefulWidget {
  const CrosswordScreen({super.key});
  @override
  State<CrosswordScreen> createState() => _CrosswordScreenState();
}

class _CrosswordScreenState extends State<CrosswordScreen> {
  static const _puzzles = [
    {'words': ['JUICE','MANGO','MINT','BERRY','LEMON'], 'size': 8},
    {'words': ['FRESH','GINGER','PASSION','LIME','DETOX'], 'size': 8},
    {'words': ['ENERGY','FOCUS','HYDRATE','WELLNESS','GYM'], 'size': 8},
  ];

  late List<List<String>> _grid;
  late List<String> _words;
  final Set<String> _found = {};
  final Set<int> _selectedCells = {};
  final Set<int> _foundCells = {};
  int _puzzleIdx = 0;
  int? _dragStart;

  @override
  void initState() { super.initState(); _generate(); }

  void _generate() {
    final puzzle = _puzzles[_puzzleIdx % _puzzles.length];
    _words = List<String>.from(puzzle['words'] as List);
    final size = puzzle['size'] as int;
    _grid = List.generate(size, (_) => List.generate(size, (_) => ''));
    _found.clear(); _selectedCells.clear(); _foundCells.clear();
    final rng = Random();

    // Place words
    for (final word in _words) {
      bool placed = false;
      for (int attempt = 0; attempt < 100 && !placed; attempt++) {
        final dir = rng.nextInt(3); // 0=horizontal, 1=vertical, 2=diagonal
        final r = rng.nextInt(size);
        final c = rng.nextInt(size);
        if (_canPlace(word, r, c, dir, size)) { _place(word, r, c, dir); placed = true; }
      }
    }
    // Fill empty with random letters
    for (int r = 0; r < size; r++) for (int c = 0; c < size; c++) {
      if (_grid[r][c].isEmpty) _grid[r][c] = String.fromCharCode(65 + rng.nextInt(26));
    }
    setState(() {});
  }

  bool _canPlace(String word, int r, int c, int dir, int size) {
    final dr = dir == 1 || dir == 2 ? 1 : 0;
    final dc = dir == 0 || dir == 2 ? 1 : 0;
    for (int i = 0; i < word.length; i++) {
      final nr = r + i * dr, nc = c + i * dc;
      if (nr >= size || nc >= size) return false;
      if (_grid[nr][nc].isNotEmpty && _grid[nr][nc] != word[i]) return false;
    }
    return true;
  }

  void _place(String word, int r, int c, int dir) {
    final dr = dir == 1 || dir == 2 ? 1 : 0;
    final dc = dir == 0 || dir == 2 ? 1 : 0;
    for (int i = 0; i < word.length; i++) _grid[r + i * dr][c + i * dc] = word[i];
  }

  void _onSelect(int idx) {
    setState(() => _selectedCells.add(idx));
  }

  void _onSelectEnd() {
    final size = (_puzzles[_puzzleIdx % _puzzles.length]['size'] as int);
    // Build word from selected cells
    final chars = _selectedCells.map((i) => _grid[i ~/ size][i % size]).join();
    final reversed = chars.split('').reversed.join();
    for (final word in _words) {
      if ((chars.contains(word) || reversed.contains(word)) && !_found.contains(word)) {
        HapticFeedback.mediumImpact();
        _found.add(word);
        _foundCells.addAll(_selectedCells);
        break;
      }
    }
    setState(() => _selectedCells.clear());
    if (_found.length == _words.length) {
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) setState(() { _puzzleIdx++; _generate(); });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = (_puzzles[_puzzleIdx % _puzzles.length]['size'] as int);
    final gridSize = MediaQuery.of(context).size.width - 32;

    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(backgroundColor: Colors.transparent, foregroundColor: kWhite, title: Text('Word Search #${_puzzleIdx + 1}')),
      body: Column(children: [
        const SizedBox(height: 8),
        // Words to find
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Wrap(spacing: 8, runSpacing: 6,
          children: _words.map((w) => Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: _found.contains(w) ? kSuccess.withOpacity(0.2) : Colors.white.withOpacity(0.08), borderRadius: BorderRadius.circular(8)),
            child: Text(w, style: TextStyle(color: _found.contains(w) ? kSuccess : kWhite, fontWeight: FontWeight.w700, fontSize: 13,
              decoration: _found.contains(w) ? TextDecoration.lineThrough : null)),
          )).toList())),
        const SizedBox(height: 16),
        // Grid
        Center(child: GestureDetector(
          onPanStart: (d) { final idx = _hitTest(d.localPosition, gridSize, size); if (idx != null) _onSelect(idx); },
          onPanUpdate: (d) { final idx = _hitTest(d.localPosition, gridSize, size); if (idx != null) _onSelect(idx); },
          onPanEnd: (_) => _onSelectEnd(),
          child: Container(width: gridSize, height: gridSize,
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.03), borderRadius: BorderRadius.circular(12)),
            child: GridView.builder(physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: size), itemCount: size * size,
              itemBuilder: (_, i) {
                final r = i ~/ size, c = i % size;
                final selected = _selectedCells.contains(i);
                final found = _foundCells.contains(i);
                return Container(
                  decoration: BoxDecoration(
                    color: found ? kSuccess.withOpacity(0.3) : selected ? kPrimary.withOpacity(0.4) : null,
                    border: Border.all(color: Colors.white.withOpacity(0.05))),
                  child: Center(child: Text(_grid[r][c], style: TextStyle(color: found ? kSuccess : kWhite, fontSize: gridSize / size * 0.5, fontWeight: FontWeight.w800))),
                );
              })),
        )),
        const SizedBox(height: 16),
        Text('${_found.length}/${_words.length} found', style: const TextStyle(color: kGrey, fontSize: 13)),
        if (_found.length == _words.length) const Padding(padding: EdgeInsets.only(top: 12),
          child: Text('All found! Loading next...', style: TextStyle(color: kSuccess, fontWeight: FontWeight.w700))),
      ]),
    );
  }

  int? _hitTest(Offset pos, double gridSize, int size) {
    final cellSize = gridSize / size;
    final col = (pos.dx / cellSize).floor();
    final row = (pos.dy / cellSize).floor();
    if (row < 0 || row >= size || col < 0 || col >= size) return null;
    return row * size + col;
  }
}
