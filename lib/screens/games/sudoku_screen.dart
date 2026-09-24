import 'dart:math';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../theme.dart';

class SudokuScreen extends StatefulWidget {
  const SudokuScreen({super.key});
  @override
  State<SudokuScreen> createState() => _SudokuScreenState();
}

class _SudokuScreenState extends State<SudokuScreen> {
  // 4x4 Sudoku for quick play
  late List<List<int>> _solution;
  late List<List<int>> _board;
  late List<List<bool>> _fixed;
  int? _selRow, _selCol;
  bool _won = false;

  @override
  void initState() { super.initState(); _generate(); }

  void _generate() {
    _solution = _makeSolution();
    _board = List.generate(4, (r) => List.generate(4, (c) => _solution[r][c]));
    _fixed = List.generate(4, (_) => List.generate(4, (_) => true));
    // Remove some cells
    final rng = Random();
    int removed = 0;
    while (removed < 8) {
      final r = rng.nextInt(4), c = rng.nextInt(4);
      if (_board[r][c] != 0) { _board[r][c] = 0; _fixed[r][c] = false; removed++; }
    }
    _won = false;
  }

  List<List<int>> _makeSolution() {
    // Simple valid 4x4 sudoku
    const bases = [
      [[1,2,3,4],[3,4,1,2],[2,1,4,3],[4,3,2,1]],
      [[2,1,4,3],[4,3,2,1],[1,2,3,4],[3,4,1,2]],
      [[3,4,1,2],[1,2,3,4],[4,3,2,1],[2,1,4,3]],
    ];
    return (bases[Random().nextInt(bases.length)] as List).map((r) => List<int>.from(r as List)).toList().cast<List<int>>();
  }

  void _place(int num) {
    if (_selRow == null || _selCol == null || _fixed[_selRow!][_selCol!] || _won) return;
    setState(() {
      _board[_selRow!][_selCol!] = num;
      _checkWin();
    });
  }

  void _checkWin() {
    for (int r = 0; r < 4; r++) for (int c = 0; c < 4; c++) {
      if (_board[r][c] != _solution[r][c]) return;
    }
    _won = true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sudoku'), leading: BackButton(onPressed: () => context.pop())),
      body: Padding(padding: const EdgeInsets.all(20), child: Column(children: [
        if (_won) Container(
          padding: const EdgeInsets.all(16), margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(color: kSuccess.withOpacity(0.1), borderRadius: BorderRadius.circular(14)),
          child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.celebration_rounded, color: kSuccess),
            SizedBox(width: 8),
            Text('🎉 You won! +5 loyalty points', style: TextStyle(fontWeight: FontWeight.w700, color: kSuccess)),
          ]),
        ),
        // Grid
        Container(
          decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? Color(0xFF1E1E2A) : kWhite, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 12)]),
          child: GridView.builder(
            shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4),
            itemCount: 16,
            itemBuilder: (_, i) {
              final r = i ~/ 4, c = i % 4;
              final val = _board[r][c];
              final selected = r == _selRow && c == _selCol;
              final fixed = _fixed[r][c];
              final wrong = val != 0 && val != _solution[r][c];
              return GestureDetector(
                onTap: () => setState(() { _selRow = r; _selCol = c; }),
                child: Container(
                  decoration: BoxDecoration(
                    color: selected ? kPrimary.withOpacity(0.1) : wrong ? kError.withOpacity(0.05) : null,
                    border: Border(
                      right: BorderSide(color: c == 1 ? kDark : kLightGrey, width: c == 1 ? 2 : 1),
                      bottom: BorderSide(color: r == 1 ? kDark : kLightGrey, width: r == 1 ? 2 : 1),
                    ),
                  ),
                  child: Center(child: Text(
                    val == 0 ? '' : '$val',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800,
                      color: wrong ? kError : fixed ? kDark : kPrimary),
                  )),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 24),
        // Number pad
        Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(4, (i) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: GestureDetector(
            onTap: () => _place(i + 1),
            child: Container(width: 56, height: 56, decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [kPrimary, kPrimaryLight]), borderRadius: BorderRadius.circular(14)),
              child: Center(child: Text('${i + 1}', style: const TextStyle(color: kWhite, fontSize: 22, fontWeight: FontWeight.w800)))),
          ),
        ))),
        const SizedBox(height: 16),
        TextButton.icon(onPressed: () => setState(_generate), icon: const Icon(Icons.refresh_rounded), label: const Text('New Puzzle')),
      ])),
    );
  }
}
