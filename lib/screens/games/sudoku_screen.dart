import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SudokuScreen extends StatefulWidget {
  const SudokuScreen({super.key});
  @override
  State<SudokuScreen> createState() => _SudokuScreenState();
}

class _SudokuScreenState extends State<SudokuScreen> with SingleTickerProviderStateMixin {
  // 4x4 Sudoku for quick play
  late List<List<int>> _solution;
  late List<List<int>> _board;
  late List<List<bool>> _fixed;
  int? _selRow, _selCol;
  bool _won = false;
  bool _started = false;
  int _level = 1;
  int _xp = 0;
  int _hintsUsed = 0;
  int _mistakes = 0;
  
  late AnimationController _winController;

  int get _xpForNext => _level * 25;

  @override
  void initState() {
    super.initState();
    _loadProgress();
    _winController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
  }

  Future<void> _loadProgress() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _level = prefs.getInt('sudoku_level') ?? 1;
        _xp = prefs.getInt('sudoku_xp') ?? 0;
      });
    }
  }

  Future<void> _saveProgress() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('sudoku_level', _level);
    await prefs.setInt('sudoku_xp', _xp);
  }

  void _startGame() {
    _generate();
    _started = true;
    _hintsUsed = 0;
    _mistakes = 0;
    setState(() {});
  }

  void _generate() {
    _solution = _makeSolution();
    _board = List.generate(4, (r) => List.generate(4, (c) => _solution[r][c]));
    _fixed = List.generate(4, (_) => List.generate(4, (_) => true));
    
    // Remove cells based on level
    final rng = Random();
    final cellsToRemove = 6 + min(_level, 6); // 6-12 cells removed
    int removed = 0;
    while (removed < cellsToRemove) {
      final r = rng.nextInt(4), c = rng.nextInt(4);
      if (_board[r][c] != 0) {
        _board[r][c] = 0;
        _fixed[r][c] = false;
        removed++;
      }
    }
    _won = false;
    _selRow = null;
    _selCol = null;
  }

  List<List<int>> _makeSolution() {
    const bases = [
      [[1,2,3,4],[3,4,1,2],[2,1,4,3],[4,3,2,1]],
      [[2,1,4,3],[4,3,2,1],[1,2,3,4],[3,4,1,2]],
      [[3,4,1,2],[1,2,3,4],[4,3,2,1],[2,1,4,3]],
      [[4,3,2,1],[2,1,4,3],[3,4,1,2],[1,2,3,4]],
      [[1,3,2,4],[2,4,1,3],[3,1,4,2],[4,2,3,1]],
    ];
    return (bases[Random().nextInt(bases.length)] as List)
        .map((r) => List<int>.from(r as List))
        .toList()
        .cast<List<int>>();
  }

  void _place(int num) {
    if (_selRow == null || _selCol == null || _fixed[_selRow!][_selCol!] || _won) return;
    
    HapticFeedback.selectionClick();
    
    setState(() {
      _board[_selRow!][_selCol!] = num;
      
      // Check if wrong
      if (num != _solution[_selRow!][_selCol!]) {
        _mistakes++;
        HapticFeedback.heavyImpact();
      }
      
      _checkWin();
    });
  }

  void _clear() {
    if (_selRow == null || _selCol == null || _fixed[_selRow!][_selCol!] || _won) return;
    HapticFeedback.lightImpact();
    setState(() {
      _board[_selRow!][_selCol!] = 0;
    });
  }

  void _useHint() {
    if (_won) return;
    
    // Find an empty or wrong cell
    for (int r = 0; r < 4; r++) {
      for (int c = 0; c < 4; c++) {
        if (!_fixed[r][c] && _board[r][c] != _solution[r][c]) {
          HapticFeedback.mediumImpact();
          setState(() {
            _board[r][c] = _solution[r][c];
            _fixed[r][c] = true; // Mark as fixed so it shows differently
            _hintsUsed++;
            _checkWin();
          });
          return;
        }
      }
    }
  }

  void _checkWin() {
    for (int r = 0; r < 4; r++) {
      for (int c = 0; c < 4; c++) {
        if (_board[r][c] != _solution[r][c]) return;
      }
    }
    _won = true;
    HapticFeedback.heavyImpact();
    _winController.forward(from: 0);
    _onWin();
  }

  Future<void> _onWin() async {
    // Calculate XP based on performance
    int earnedXp = 15 - (_hintsUsed * 3) - (_mistakes * 2);
    earnedXp = earnedXp.clamp(5, 15);
    
    _xp += earnedXp;
    if (_xp >= _xpForNext) {
      _xp -= _xpForNext;
      _level++;
    }
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('game_points', (prefs.getInt('game_points') ?? 0) + 5);
    _saveProgress();
  }

  @override
  void dispose() {
    _winController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_started) return _buildStartScreen();
    return _buildGameScreen();
  }

  Widget _buildStartScreen() {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Wood background
          Image.asset('assets/images/games/chess/wood_table.jpg', fit: BoxFit.cover),
          Container(color: Colors.black.withOpacity(0.6)),
          
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  // Back button
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _glassButton(Icons.arrow_back, () => Navigator.pop(context)),
                  ),
                  const Spacer(),
                  
                  // Title
                  const Text('SUDOKU', style: TextStyle(
                    color: Colors.white,
                    fontSize: 48,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 8,
                    shadows: [Shadow(color: Colors.black54, blurRadius: 10, offset: Offset(2, 2))],
                  )),
                  const SizedBox(height: 8),
                  const Text('4×4 Quick Play', style: TextStyle(color: Colors.white60, fontSize: 16)),
                  
                  const SizedBox(height: 20),
                  
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4CAF50),
                      borderRadius: BorderRadius.circular(25),
                      boxShadow: [BoxShadow(color: Colors.green.withOpacity(0.4), blurRadius: 15)],
                    ),
                    child: Text('Level $_level', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                  ),
                  
                  const SizedBox(height: 8),
                  Text(
                    _level < 3 ? 'Beginner' : _level < 6 ? 'Easy' : _level < 10 ? 'Medium' : 'Expert',
                    style: const TextStyle(color: Colors.white54, fontSize: 14),
                  ),
                  
                  const SizedBox(height: 50),
                  
                  // Preview grid
                  Container(
                    width: 160,
                    height: 160,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4),
                      itemCount: 16,
                      itemBuilder: (_, i) {
                        final showNum = [0, 2, 5, 7, 10, 12, 15].contains(i);
                        return Container(
                          decoration: BoxDecoration(
                            border: Border(
                              right: BorderSide(color: i % 4 == 1 ? Colors.white38 : Colors.white12, width: i % 4 == 1 ? 2 : 1),
                              bottom: BorderSide(color: i ~/ 4 == 1 ? Colors.white38 : Colors.white12, width: i ~/ 4 == 1 ? 2 : 1),
                            ),
                          ),
                          child: Center(
                            child: Text(
                              showNum ? '${(i % 4) + 1}' : '',
                              style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 16, fontWeight: FontWeight.w700),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  
                  const SizedBox(height: 50),
                  
                  // Start button
                  GestureDetector(
                    onTap: _startGame,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF4CAF50), Color(0xFF2E7D32)]),
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [BoxShadow(color: Colors.green.withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 8))],
                      ),
                      child: const Text('START', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 2)),
                    ),
                  ),
                  
                  const Spacer(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGameScreen() {
    final screenWidth = MediaQuery.of(context).size.width;
    final gridSize = screenWidth - 64;
    final cellSize = gridSize / 4;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Wood background
          Image.asset('assets/images/games/chess/wood_table.jpg', fit: BoxFit.cover),
          Container(color: Colors.black.withOpacity(0.5)),
          
          SafeArea(
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      _glassButton(Icons.arrow_back, () => Navigator.pop(context)),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF4CAF50),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text('Lv $_level', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                      ),
                      const Spacer(),
                      _glassButton(Icons.refresh, () => setState(() { _generate(); _hintsUsed = 0; _mistakes = 0; })),
                    ],
                  ),
                ),
                
                // XP bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('XP', style: TextStyle(color: Colors.white60, fontSize: 10)),
                          Text('$_xp / $_xpForNext', style: const TextStyle(color: Color(0xFF4CAF50), fontSize: 10, fontWeight: FontWeight.w600)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: _xp / _xpForNext,
                          backgroundColor: Colors.white24,
                          valueColor: const AlwaysStoppedAnimation(Color(0xFF4CAF50)),
                          minHeight: 5,
                        ),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 12),
                
                // Stats row
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _statBadge(Icons.lightbulb_outline, '$_hintsUsed', 'Hints'),
                      const SizedBox(width: 24),
                      _statBadge(Icons.close, '$_mistakes', 'Mistakes'),
                    ],
                  ),
                ),
                
                const Spacer(),
                
                // Sudoku grid
                Container(
                  width: gridSize + 20,
                  height: gridSize + 20,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2D2D3A),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF4A4A5A), width: 3),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 30, offset: const Offset(0, 12)),
                    ],
                  ),
                  padding: const EdgeInsets.all(10),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4),
                      itemCount: 16,
                      itemBuilder: (_, i) => _buildCell(i ~/ 4, i % 4, cellSize),
                    ),
                  ),
                ),
                
                const Spacer(),
                
                // Win message
                if (_won)
                  AnimatedBuilder(
                    animation: _winController,
                    builder: (_, __) {
                      final scale = Curves.elasticOut.transform(_winController.value);
                      return Transform.scale(
                        scale: 0.5 + scale * 0.5,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [Color(0xFF4CAF50), Color(0xFF2E7D32)]),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [BoxShadow(color: Colors.green.withOpacity(0.4), blurRadius: 20)],
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.celebration, color: Colors.white, size: 28),
                              SizedBox(width: 12),
                              Text('Puzzle Complete! +5 points', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                
                if (!_won) const SizedBox(height: 20),
                
                // Number pad
                if (!_won)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: List.generate(4, (i) => _numberButton(i + 1)),
                    ),
                  ),
                
                const SizedBox(height: 16),
                
                // Action buttons
                if (!_won)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _actionButton(Icons.backspace_outlined, 'Clear', _clear),
                        const SizedBox(width: 20),
                        _actionButton(Icons.lightbulb_outline, 'Hint', _useHint),
                      ],
                    ),
                  ),
                
                const SizedBox(height: 24),
                
                // New puzzle button after win
                if (_won)
                  GestureDetector(
                    onTap: () => setState(() { _generate(); _hintsUsed = 0; _mistakes = 0; }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(25),
                        border: Border.all(color: Colors.white30),
                      ),
                      child: const Text('New Puzzle', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                    ),
                  ),
                
                if (_won) const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCell(int row, int col, double cellSize) {
    final val = _board[row][col];
    final selected = row == _selRow && col == _selCol;
    final fixed = _fixed[row][col];
    final wrong = val != 0 && val != _solution[row][col];
    final correct = val != 0 && val == _solution[row][col] && !fixed;

    Color bgColor;
    if (selected) {
      bgColor = const Color(0xFF4CAF50).withOpacity(0.3);
    } else if (wrong) {
      bgColor = Colors.red.withOpacity(0.2);
    } else {
      bgColor = (row ~/ 2 + col ~/ 2) % 2 == 0 
        ? const Color(0xFF3D3D4D)
        : const Color(0xFF353545);
    }

    return GestureDetector(
      onTap: () {
        if (!_won && !fixed) {
          HapticFeedback.selectionClick();
          setState(() { _selRow = row; _selCol = col; });
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: bgColor,
          border: Border(
            right: BorderSide(
              color: col == 1 ? Colors.white38 : Colors.white10,
              width: col == 1 ? 2 : 1,
            ),
            bottom: BorderSide(
              color: row == 1 ? Colors.white38 : Colors.white10,
              width: row == 1 ? 2 : 1,
            ),
          ),
        ),
        child: Center(
          child: Text(
            val == 0 ? '' : '$val',
            style: TextStyle(
              fontSize: cellSize * 0.5,
              fontWeight: FontWeight.w800,
              color: wrong 
                ? Colors.red[300]
                : correct
                  ? const Color(0xFF4CAF50)
                  : fixed 
                    ? Colors.white
                    : const Color(0xFF81C784),
            ),
          ),
        ),
      ),
    );
  }

  Widget _glassButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white30),
        ),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
    );
  }

  Widget _statBadge(IconData icon, String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white54, size: 18),
          const SizedBox(width: 8),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(color: Colors.white54, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _numberButton(int num) {
    return GestureDetector(
      onTap: () => _place(num),
      child: Container(
        width: 65,
        height: 65,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF4CAF50), Color(0xFF388E3C)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: Colors.green.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: Center(
          child: Text(
            '$num',
            style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900),
          ),
        ),
      ),
    );
  }

  Widget _actionButton(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white24),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white70, size: 20),
            const SizedBox(width: 8),
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
