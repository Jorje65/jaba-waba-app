import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ChessScreen extends StatefulWidget {
  const ChessScreen({super.key});
  @override
  State<ChessScreen> createState() => _ChessScreenState();
}

class _ChessScreenState extends State<ChessScreen> {
  late List<List<String>> _board;
  int? _selRow, _selCol;
  bool _whiteTurn = true;
  String? _message;
  bool _playerIsWhite = true;
  bool _started = false;
  List<String> _whiteCaptured = [];
  List<String> _blackCaptured = [];
  int _level = 1;
  int _xp = 0;
  bool _whiteInCheck = false;
  bool _blackInCheck = false;
  List<List<int>> _validMoves = [];
  int _themeIndex = 0;

  // Board themes - colors only, wood background is shared
  static const _themes = [
    _BoardTheme('Classic', Color(0xFFF0D9B5), Color(0xFFB58863), Color(0xFF769656)),
    _BoardTheme('Emerald', Color(0xFFEBECD0), Color(0xFF779556), Color(0xFFBBCA2A)),
    _BoardTheme('Ocean', Color(0xFFE3F2FD), Color(0xFF1565C0), Color(0xFF4FC3F7)),
    _BoardTheme('Royal', Color(0xFFFFF8E1), Color(0xFF5D4037), Color(0xFFFFD54F)),
  ];

  static const _init = [
    ['r','n','b','q','k','b','n','r'],
    ['p','p','p','p','p','p','p','p'],
    ['','','','','','','',''],
    ['','','','','','','',''],
    ['','','','','','','',''],
    ['','','','','','','',''],
    ['P','P','P','P','P','P','P','P'],
    ['R','N','B','Q','K','B','N','R'],
  ];

  static const _white = {'P','R','N','B','Q','K'};
  static const _black = {'p','r','n','b','q','k'};
  static const _values = {'P':1,'p':1,'N':3,'n':3,'B':3,'b':3,'R':5,'r':5,'Q':9,'q':9,'K':0,'k':0};
  
  static const _pieceAssets = {
    'K': 'assets/images/games/chess/pieces/w_king.png',
    'Q': 'assets/images/games/chess/pieces/w_queen.png',
    'R': 'assets/images/games/chess/pieces/w_rook.png',
    'B': 'assets/images/games/chess/pieces/w_bishop.png',
    'N': 'assets/images/games/chess/pieces/w_knight.png',
    'P': 'assets/images/games/chess/pieces/w_pawn.png',
    'k': 'assets/images/games/chess/pieces/b_king.png',
    'q': 'assets/images/games/chess/pieces/b_queen.png',
    'r': 'assets/images/games/chess/pieces/b_rook.png',
    'b': 'assets/images/games/chess/pieces/b_bishop.png',
    'n': 'assets/images/games/chess/pieces/b_knight.png',
    'p': 'assets/images/games/chess/pieces/b_pawn.png',
  };

  _BoardTheme get _theme => _themes[_themeIndex];
  bool get _isPlayerTurn => _whiteTurn == _playerIsWhite;
  Set<String> get _ownPieces => _whiteTurn ? _white : _black;
  Set<String> get _enemyPieces => _whiteTurn ? _black : _white;
  int get _xpForNext => _level * 30;

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _level = prefs.getInt('chess_level') ?? 1;
        _xp = prefs.getInt('chess_xp') ?? 0;
        _themeIndex = prefs.getInt('chess_theme') ?? 0;
      });
    }
  }

  Future<void> _saveProgress() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('chess_level', _level);
    await prefs.setInt('chess_xp', _xp);
    await prefs.setInt('chess_theme', _themeIndex);
  }

  void _cycleTheme() {
    setState(() => _themeIndex = (_themeIndex + 1) % _themes.length);
    _saveProgress();
    HapticFeedback.selectionClick();
  }

  void _start(bool asWhite) {
    _playerIsWhite = asWhite;
    _board = _init.map((r) => List<String>.from(r)).toList();
    _selRow = null;
    _selCol = null;
    _whiteTurn = true;
    _message = null;
    _whiteCaptured = [];
    _blackCaptured = [];
    _whiteInCheck = false;
    _blackInCheck = false;
    _validMoves = [];
    _started = true;
    setState(() {});
    if (!_isPlayerTurn) Future.delayed(const Duration(milliseconds: 600), _cpuMove);
  }

  void _tap(int row, int col) {
    if (_message != null || !_isPlayerTurn) return;
    final piece = _board[row][col];

    if (_ownPieces.contains(piece)) {
      _selRow = row;
      _selCol = col;
      _validMoves = _getValidMoves(row, col);
      setState(() {});
      HapticFeedback.selectionClick();
      return;
    }

    if (_selRow != null && _selCol != null) {
      if (_validMoves.any((m) => m[0] == row && m[1] == col)) {
        _doMove(_selRow!, _selCol!, row, col);
        if (_message == null) Future.delayed(const Duration(milliseconds: 500), _cpuMove);
      }
    }
  }

  List<List<int>> _getValidMoves(int fr, int fc) {
    final moves = <List<int>>[];
    final piece = _board[fr][fc];
    for (int tr = 0; tr < 8; tr++) {
      for (int tc = 0; tc < 8; tc++) {
        if (_validMove(piece, fr, fc, tr, tc)) {
          final saved = _board[tr][tc];
          _board[tr][tc] = _board[fr][fc];
          _board[fr][fc] = '';
          final inCheck = _isKingInCheck(_whiteTurn);
          _board[fr][fc] = _board[tr][tc];
          _board[tr][tc] = saved;
          if (!inCheck) moves.add([tr, tc]);
        }
      }
    }
    return moves;
  }

  void _doMove(int fr, int fc, int tr, int tc) {
    final captured = _board[tr][tc];
    HapticFeedback.mediumImpact();

    setState(() {
      if (captured.isNotEmpty) {
        if (_white.contains(captured)) _blackCaptured.add(captured);
        else _whiteCaptured.add(captured);
        HapticFeedback.heavyImpact();
      }

      final piece = _board[fr][fc];
      if (piece == 'P' && tr == 0) _board[fr][fc] = 'Q';
      if (piece == 'p' && tr == 7) _board[fr][fc] = 'q';

      _board[tr][tc] = _board[fr][fc];
      _board[fr][fc] = '';
      _selRow = null;
      _selCol = null;
      _validMoves = [];
      _whiteTurn = !_whiteTurn;

      _whiteInCheck = _isKingInCheck(true);
      _blackInCheck = _isKingInCheck(false);

      if (_whiteInCheck && !_hasLegalMoves(true)) {
        _message = _playerIsWhite ? 'Checkmate! You lose.' : 'Checkmate! You win!';
        _onGameEnd(!_playerIsWhite);
      } else if (_blackInCheck && !_hasLegalMoves(false)) {
        _message = _playerIsWhite ? 'Checkmate! You win!' : 'Checkmate! You lose.';
        _onGameEnd(_playerIsWhite);
      } else if (!_hasLegalMoves(_whiteTurn)) {
        _message = 'Stalemate!';
      } else if (_whiteInCheck || _blackInCheck) {
        HapticFeedback.heavyImpact();
      }
    });
  }

  bool _isKingInCheck(bool whiteKing) {
    final king = whiteKing ? 'K' : 'k';
    final attackers = whiteKing ? _black : _white;
    int kr = -1, kc = -1;
    for (int r = 0; r < 8; r++) {
      for (int c = 0; c < 8; c++) {
        if (_board[r][c] == king) { kr = r; kc = c; }
      }
    }
    if (kr == -1) return false;
    for (int r = 0; r < 8; r++) {
      for (int c = 0; c < 8; c++) {
        if (!attackers.contains(_board[r][c])) continue;
        if (_rawValid(_board[r][c], r, c, kr, kc, attackers)) return true;
      }
    }
    return false;
  }

  bool _hasLegalMoves(bool forWhite) {
    final pieces = forWhite ? _white : _black;
    for (int r = 0; r < 8; r++) {
      for (int c = 0; c < 8; c++) {
        if (!pieces.contains(_board[r][c])) continue;
        for (int tr = 0; tr < 8; tr++) {
          for (int tc = 0; tc < 8; tc++) {
            if (_validMove(_board[r][c], r, c, tr, tc)) {
              final saved = _board[tr][tc];
              _board[tr][tc] = _board[r][c];
              _board[r][c] = '';
              final stillInCheck = _isKingInCheck(forWhite);
              _board[r][c] = _board[tr][tc];
              _board[tr][tc] = saved;
              if (!stillInCheck) return true;
            }
          }
        }
      }
    }
    return false;
  }

  void _onGameEnd(bool playerWon) async {
    if (playerWon) {
      _xp += 10 + _level * 5;
      if (_xp >= _xpForNext) { _xp -= _xpForNext; _level++; }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('game_points', (prefs.getInt('game_points') ?? 0) + 5);
    }
    _saveProgress();
  }

  void _cpuMove() {
    if (_message != null || _isPlayerTurn) return;
    final rng = Random();
    final moves = <List<int>>[];
    for (int r = 0; r < 8; r++) {
      for (int c = 0; c < 8; c++) {
        if (!_ownPieces.contains(_board[r][c])) continue;
        for (int tr = 0; tr < 8; tr++) {
          for (int tc = 0; tc < 8; tc++) {
            if (_validMove(_board[r][c], r, c, tr, tc)) {
              final saved = _board[tr][tc];
              _board[tr][tc] = _board[r][c];
              _board[r][c] = '';
              final inCheck = _isKingInCheck(!_whiteTurn);
              _board[r][c] = _board[tr][tc];
              _board[tr][tc] = saved;
              if (!inCheck) moves.add([r, c, tr, tc]);
            }
          }
        }
      }
    }
    if (moves.isEmpty) { setState(() => _message = 'Stalemate!'); return; }

    List<int> chosen;
    if (_level >= 6) {
      chosen = _bestMove(moves);
    } else if (_level >= 4) {
      final captures = moves.where((m) => _enemyPieces.contains(_board[m[2]][m[3]])).toList();
      chosen = captures.isNotEmpty ? _highestCapture(captures) : moves[rng.nextInt(moves.length)];
    } else if (_level >= 2) {
      final captures = moves.where((m) => _enemyPieces.contains(_board[m[2]][m[3]])).toList();
      chosen = (captures.isNotEmpty && rng.nextDouble() < 0.7) ? captures[rng.nextInt(captures.length)] : moves[rng.nextInt(moves.length)];
    } else {
      chosen = moves[rng.nextInt(moves.length)];
    }
    _doMove(chosen[0], chosen[1], chosen[2], chosen[3]);
  }

  List<int> _highestCapture(List<List<int>> c) {
    c.sort((a, b) => (_values[_board[b[2]][b[3]]] ?? 0).compareTo(_values[_board[a[2]][a[3]]] ?? 0));
    return c.first;
  }

  List<int> _bestMove(List<List<int>> moves) {
    final rng = Random();
    int best = -100;
    List<int> pick = moves[rng.nextInt(moves.length)];
    for (final m in moves) {
      int s = (_values[_board[m[2]][m[3]]] ?? 0) * 3;
      if ((m[2] == 3 || m[2] == 4) && (m[3] == 3 || m[3] == 4)) s += 2;
      final piece = _board[m[0]][m[1]];
      if (_isSquareAttacked(m[2], m[3])) s -= (_values[piece] ?? 0) * 2;
      _board[m[2]][m[3]] = _board[m[0]][m[1]];
      _board[m[0]][m[1]] = '';
      if (_isKingInCheck(_whiteTurn)) s += 3;
      _board[m[0]][m[1]] = _board[m[2]][m[3]];
      _board[m[2]][m[3]] = '';
      if (s > best || (s == best && rng.nextBool())) { best = s; pick = m; }
    }
    return pick;
  }

  bool _isSquareAttacked(int tr, int tc) {
    final attackers = _whiteTurn ? _white : _black;
    for (int r = 0; r < 8; r++) {
      for (int c = 0; c < 8; c++) {
        if (!attackers.contains(_board[r][c])) continue;
        if (_rawValid(_board[r][c], r, c, tr, tc, attackers)) return true;
      }
    }
    return false;
  }

  bool _validMove(String piece, int fr, int fc, int tr, int tc) {
    if (fr == tr && fc == tc) return false;
    if (_ownPieces.contains(_board[tr][tc])) return false;
    return _rawValid(piece, fr, fc, tr, tc, _ownPieces);
  }

  bool _rawValid(String piece, int fr, int fc, int tr, int tc, Set<String> own) {
    if (fr == tr && fc == tc) return false;
    if (own.contains(_board[tr][tc])) return false;
    final dr = tr - fr, dc = tc - fc;
    final enemy = own == _white ? _black : _white;
    if (piece == 'P') {
      if (dc == 0 && dr == -1 && _board[tr][tc].isEmpty) return true;
      if (dc == 0 && dr == -2 && fr == 6 && _board[tr][tc].isEmpty && _board[5][fc].isEmpty) return true;
      if (dc.abs() == 1 && dr == -1 && enemy.contains(_board[tr][tc])) return true;
      return false;
    }
    if (piece == 'p') {
      if (dc == 0 && dr == 1 && _board[tr][tc].isEmpty) return true;
      if (dc == 0 && dr == 2 && fr == 1 && _board[tr][tc].isEmpty && _board[2][fc].isEmpty) return true;
      if (dc.abs() == 1 && dr == 1 && enemy.contains(_board[tr][tc])) return true;
      return false;
    }
    if (piece == 'N' || piece == 'n') return (dr.abs() == 2 && dc.abs() == 1) || (dr.abs() == 1 && dc.abs() == 2);
    if (piece == 'K' || piece == 'k') return dr.abs() <= 1 && dc.abs() <= 1;
    if (piece == 'R' || piece == 'r') return (dr == 0 || dc == 0) && _pathClear(fr, fc, tr, tc);
    if (piece == 'B' || piece == 'b') return dr.abs() == dc.abs() && _pathClear(fr, fc, tr, tc);
    if (piece == 'Q' || piece == 'q') return (dr == 0 || dc == 0 || dr.abs() == dc.abs()) && _pathClear(fr, fc, tr, tc);
    return false;
  }

  bool _pathClear(int fr, int fc, int tr, int tc) {
    final dr = (tr - fr).sign, dc = (tc - fc).sign;
    int r = fr + dr, c = fc + dc;
    while (r != tr || c != tc) {
      if (_board[r][c].isNotEmpty) return false;
      r += dr;
      c += dc;
    }
    return true;
  }

  Widget _buildPiece(String piece, double size) {
    final assetPath = _pieceAssets[piece];
    if (assetPath != null) {
      return Image.asset(
        assetPath,
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => _buildFallbackPiece(piece, size),
      );
    }
    return _buildFallbackPiece(piece, size);
  }

  Widget _buildFallbackPiece(String piece, double size) {
    const display = {
      'K': '♔', 'Q': '♕', 'R': '♖', 'B': '♗', 'N': '♘', 'P': '♙',
      'k': '♚', 'q': '♛', 'r': '♜', 'b': '♝', 'n': '♞', 'p': '♟',
    };
    return Text(display[piece] ?? '', style: TextStyle(fontSize: size * 0.7));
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
          // Wood table background
          Image.asset(
            'assets/images/games/chess/wood_table.jpg',
            fit: BoxFit.cover,
          ),
          // Dark overlay for readability
          Container(color: Colors.black.withOpacity(0.5)),
          // Tropical leaf decorations in corners
          CustomPaint(
            painter: _TropicalLeavesPainter(),
            size: Size.infinite,
          ),
          // Content
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _glassButton(Icons.arrow_back, () => Navigator.pop(context)),
                  ),
                  const Spacer(),
                  
                  // Title
                  const Text('CHESS', style: TextStyle(
                    color: Colors.white,
                    fontSize: 52,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 10,
                    shadows: [Shadow(color: Colors.black54, blurRadius: 10, offset: Offset(2, 2))],
                  )),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    decoration: BoxDecoration(
                      color: _theme.accentColor.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(25),
                      boxShadow: [BoxShadow(color: _theme.accentColor.withOpacity(0.4), blurRadius: 15)],
                    ),
                    child: Text('Level $_level', style: const TextStyle(color: Colors.black87, fontSize: 18, fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _level < 2 ? 'Beginner' : _level < 4 ? 'Easy' : _level < 6 ? 'Medium' : 'Hard',
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  
                  const SizedBox(height: 40),
                  
                  // Theme selector
                  const Text('Board Style', style: TextStyle(color: Colors.white60, fontSize: 12)),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_themes.length, (i) => GestureDetector(
                      onTap: () { setState(() => _themeIndex = i); _saveProgress(); HapticFeedback.selectionClick(); },
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        width: 55,
                        height: 55,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: i == _themeIndex ? Colors.white : Colors.white30,
                            width: i == _themeIndex ? 3 : 1,
                          ),
                          boxShadow: i == _themeIndex ? [
                            BoxShadow(color: Colors.white.withOpacity(0.3), blurRadius: 12),
                          ] : null,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Row(
                            children: [
                              Expanded(child: Container(color: _themes[i].lightSquare)),
                              Expanded(child: Container(color: _themes[i].darkSquare)),
                            ],
                          ),
                        ),
                      ),
                    )),
                  ),
                  const SizedBox(height: 10),
                  Text(_theme.name, style: TextStyle(color: _theme.accentColor, fontSize: 16, fontWeight: FontWeight.w600)),
                  
                  const SizedBox(height: 50),
                  
                  // Side selection
                  const Text('Choose Your Side', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _sideButton(true),
                      const SizedBox(width: 28),
                      _sideButton(false),
                    ],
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
        child: Icon(icon, color: Colors.white, size: 24),
      ),
    );
  }

  Widget _sideButton(bool white) {
    return GestureDetector(
      onTap: () => _start(white),
      child: Container(
        width: 140,
        padding: const EdgeInsets.symmetric(vertical: 28),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: white 
              ? [_theme.lightSquare, _theme.lightSquare.withOpacity(0.85)]
              : [_theme.darkSquare, _theme.darkSquare.withOpacity(0.85)],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(0.3), width: 2),
          boxShadow: [
            BoxShadow(color: Colors.black45, blurRadius: 20, offset: const Offset(0, 8)),
          ],
        ),
        child: Column(
          children: [
            SizedBox(width: 65, height: 65, child: _buildPiece(white ? 'K' : 'k', 65)),
            const SizedBox(height: 14),
            Text(
              white ? 'White' : 'Black',
              style: TextStyle(
                color: white ? Colors.black87 : Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGameScreen() {
    final screenWidth = MediaQuery.of(context).size.width;
    final boardSize = screenWidth - 48;
    final cellSize = boardSize / 8;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Wood table background
          Image.asset(
            'assets/images/games/chess/wood_table.jpg',
            fit: BoxFit.cover,
          ),
          // Slight dark overlay
          Container(color: Colors.black.withOpacity(0.3)),
          // Tropical leaves
          CustomPaint(
            painter: _TropicalLeavesPainter(subtle: true),
            size: Size.infinite,
          ),
          // Game content
          SafeArea(
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      _glassButton(Icons.arrow_back, () => Navigator.pop(context)),
                      const Spacer(),
                      GestureDetector(
                        onTap: _cycleTheme,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.white30),
                          ),
                          child: Row(
                            children: [
                              Container(width: 18, height: 18, decoration: BoxDecoration(
                                gradient: LinearGradient(colors: [_theme.lightSquare, _theme.darkSquare]),
                                borderRadius: BorderRadius.circular(4),
                              )),
                              const SizedBox(width: 8),
                              Text(_theme.name, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: _theme.accentColor,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text('Lv $_level', style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w700)),
                      ),
                      const Spacer(),
                      _glassButton(Icons.refresh, () => setState(() => _started = false)),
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
                          Text('$_xp / $_xpForNext', style: TextStyle(color: _theme.accentColor, fontSize: 10, fontWeight: FontWeight.w600)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: _xp / _xpForNext,
                          backgroundColor: Colors.white24,
                          valueColor: AlwaysStoppedAnimation(_theme.accentColor),
                          minHeight: 5,
                        ),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 10),
                _buildCaptureBar(_playerIsWhite ? _blackCaptured : _whiteCaptured, false),
                
                // Board with frame
                Expanded(
                  child: Center(
                    child: Container(
                      width: boardSize + 16,
                      height: boardSize + 16,
                      decoration: BoxDecoration(
                        color: const Color(0xFF3D2314),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF5D3A1A), width: 4),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 30, offset: const Offset(0, 12)),
                        ],
                      ),
                      padding: const EdgeInsets.all(8),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: GridView.builder(
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 8),
                          itemCount: 64,
                          itemBuilder: (_, i) {
                            final row = _playerIsWhite ? i ~/ 8 : 7 - i ~/ 8;
                            final col = _playerIsWhite ? i % 8 : 7 - i % 8;
                            return _buildCell(row, col, cellSize);
                          },
                        ),
                      ),
                    ),
                  ),
                ),
                
                _buildCaptureBar(_playerIsWhite ? _whiteCaptured : _blackCaptured, true),
                const SizedBox(height: 10),
                
                // Status
                _buildStatus(),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCell(int row, int col, double cellSize) {
    final isLight = (row + col) % 2 == 0;
    final selected = row == _selRow && col == _selCol;
    final isValidMove = _validMoves.any((m) => m[0] == row && m[1] == col);
    final isCapture = isValidMove && _board[row][col].isNotEmpty;
    
    final whiteKing = _board.expand((r) => r).toList().indexOf('K');
    final blackKing = _board.expand((r) => r).toList().indexOf('k');
    final thisIndex = row * 8 + col;
    final inCheck = (_whiteInCheck && thisIndex == whiteKing) || (_blackInCheck && thisIndex == blackKing);

    Color cellColor;
    if (inCheck) {
      cellColor = Colors.red[400]!;
    } else if (selected) {
      cellColor = _theme.accentColor.withOpacity(0.8);
    } else {
      cellColor = isLight ? _theme.lightSquare : _theme.darkSquare;
    }

    return GestureDetector(
      onTap: () => _tap(row, col),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        color: cellColor,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (isValidMove && !isCapture)
              Container(
                width: cellSize * 0.3,
                height: cellSize * 0.3,
                decoration: BoxDecoration(
                  color: _theme.accentColor.withOpacity(0.6),
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: _theme.accentColor.withOpacity(0.3), blurRadius: 6)],
                ),
              ),
            if (isCapture)
              Container(
                width: cellSize * 0.85,
                height: cellSize * 0.85,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.red.withOpacity(0.7), width: 3),
                ),
              ),
            if (_board[row][col].isNotEmpty)
              _buildPiece(_board[row][col], cellSize * 0.85),
          ],
        ),
      ),
    );
  }

  Widget _buildCaptureBar(List<String> pieces, bool isPlayer) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        children: [
          Icon(isPlayer ? Icons.person : Icons.smart_toy, color: Colors.white70, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Wrap(
              spacing: 4,
              children: pieces.map((p) => SizedBox(width: 22, height: 22, child: _buildPiece(p, 22))).toList(),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _theme.accentColor.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('+${pieces.fold(0, (sum, p) => sum + (_values[p] ?? 0))}', style: TextStyle(color: _theme.accentColor, fontSize: 13, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _buildStatus() {
    if (_message != null) {
      final isWin = _message!.contains('win');
      return Column(
        children: [
          Text(_message!, style: TextStyle(
            color: isWin ? _theme.accentColor : Colors.red[300],
            fontSize: 20,
            fontWeight: FontWeight.w700,
            shadows: const [Shadow(color: Colors.black38, blurRadius: 8)],
          )),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: () => setState(() => _started = false),
            style: ElevatedButton.styleFrom(
              backgroundColor: _theme.accentColor,
              foregroundColor: Colors.black87,
              padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
              elevation: 8,
            ),
            child: const Text('New Game', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          ),
        ],
      );
    }
    
    final status = _whiteInCheck ? 'White in CHECK!' : _blackInCheck ? 'Black in CHECK!' : _isPlayerTurn ? 'Your turn' : 'Thinking...';
    final color = (_whiteInCheck || _blackInCheck) ? Colors.orange : Colors.white;
    
    return Text(status, style: TextStyle(
      color: color,
      fontSize: 17,
      fontWeight: FontWeight.w600,
      shadows: const [Shadow(color: Colors.black38, blurRadius: 6)],
    ));
  }
}

class _BoardTheme {
  final String name;
  final Color lightSquare, darkSquare, accentColor;
  const _BoardTheme(this.name, this.lightSquare, this.darkSquare, this.accentColor);
}

// Painter for tropical palm leaves in corners
class _TropicalLeavesPainter extends CustomPainter {
  final bool subtle;
  _TropicalLeavesPainter({this.subtle = false});

  @override
  void paint(Canvas canvas, Size size) {
    final leafColor = subtle 
      ? const Color(0xFF1B5E20).withOpacity(0.4)
      : const Color(0xFF2E7D32).withOpacity(0.7);
    final leafColorDark = subtle
      ? const Color(0xFF0D3B1E).withOpacity(0.5)
      : const Color(0xFF1B5E20).withOpacity(0.8);
    
    // Draw leaf clusters in each corner
    _drawLeafCluster(canvas, Offset.zero, 0, size.width * 0.35, leafColor, leafColorDark);
    _drawLeafCluster(canvas, Offset(size.width, 0), pi / 2, size.width * 0.35, leafColor, leafColorDark);
    _drawLeafCluster(canvas, Offset(size.width, size.height), pi, size.width * 0.35, leafColor, leafColorDark);
    _drawLeafCluster(canvas, Offset(0, size.height), -pi / 2, size.width * 0.35, leafColor, leafColorDark);
  }

  void _drawLeafCluster(Canvas canvas, Offset corner, double baseAngle, double leafLength, Color color1, Color color2) {
    final rng = Random(corner.hashCode);
    
    // Draw 4-6 leaves per corner
    for (int i = 0; i < 5; i++) {
      final angle = baseAngle + (i - 2) * 0.25 + rng.nextDouble() * 0.15;
      final len = leafLength * (0.7 + rng.nextDouble() * 0.4);
      final color = i % 2 == 0 ? color1 : color2;
      _drawPalmLeaf(canvas, corner, angle, len, color);
    }
  }

  void _drawPalmLeaf(Canvas canvas, Offset start, double angle, double length, Color color) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    
    final path = Path();
    final tipX = start.dx + cos(angle) * length;
    final tipY = start.dy + sin(angle) * length;
    
    // Create curved leaf shape
    final midLen = length * 0.6;
    final width = length * 0.15;
    
    final perpAngle = angle + pi / 2;
    final ctrl1X = start.dx + cos(angle) * midLen + cos(perpAngle) * width;
    final ctrl1Y = start.dy + sin(angle) * midLen + sin(perpAngle) * width;
    final ctrl2X = start.dx + cos(angle) * midLen - cos(perpAngle) * width;
    final ctrl2Y = start.dy + sin(angle) * midLen - sin(perpAngle) * width;
    
    path.moveTo(start.dx, start.dy);
    path.quadraticBezierTo(ctrl1X, ctrl1Y, tipX, tipY);
    path.quadraticBezierTo(ctrl2X, ctrl2Y, start.dx, start.dy);
    path.close();
    
    canvas.drawPath(path, paint);
    
    // Draw leaf veins
    final veinPaint = Paint()
      ..color = color.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    
    // Center vein
    canvas.drawLine(start, Offset(tipX, tipY), veinPaint);
    
    // Side veins
    for (double t = 0.2; t < 0.9; t += 0.2) {
      final baseX = start.dx + (tipX - start.dx) * t;
      final baseY = start.dy + (tipY - start.dy) * t;
      final veinLen = width * (1 - t) * 1.5;
      
      canvas.drawLine(
        Offset(baseX, baseY),
        Offset(baseX + cos(perpAngle) * veinLen, baseY + sin(perpAngle) * veinLen),
        veinPaint,
      );
      canvas.drawLine(
        Offset(baseX, baseY),
        Offset(baseX - cos(perpAngle) * veinLen, baseY - sin(perpAngle) * veinLen),
        veinPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
