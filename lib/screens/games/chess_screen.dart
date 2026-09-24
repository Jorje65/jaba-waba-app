import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../theme.dart';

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

  // Using text characters for chess pieces
  // Black pieces: r=rook, n=knight, b=bishop, q=queen, k=king, p=pawn
  // White pieces: R=Rook, N=Knight, B=Bishop, Q=Queen, K=King, P=Pawn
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

  // Display mapping for pieces
  static const _display = {
    'K': '\u2654', 'Q': '\u2655', 'R': '\u2656', 'B': '\u2657', 'N': '\u2658', 'P': '\u2659',
    'k': '\u265A', 'q': '\u265B', 'r': '\u265C', 'b': '\u265D', 'n': '\u265E', 'p': '\u265F',
  };

  bool get _isPlayerTurn => _whiteTurn == _playerIsWhite;
  Set<String> get _ownPieces => _whiteTurn ? _white : _black;
  Set<String> get _enemyPieces => _whiteTurn ? _black : _white;
  int get _xpForNext => _level * 30;

  @override
  void initState() { super.initState(); _loadProgress(); }

  Future<void> _loadProgress() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() { _level = prefs.getInt('chess_level') ?? 1; _xp = prefs.getInt('chess_xp') ?? 0; });
  }

  Future<void> _saveProgress() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('chess_level', _level);
    await prefs.setInt('chess_xp', _xp);
  }

  void _start(bool asWhite) {
    _playerIsWhite = asWhite;
    _board = _init.map((r) => List<String>.from(r)).toList();
    _selRow = null; _selCol = null; _whiteTurn = true; _message = null;
    _whiteCaptured = []; _blackCaptured = [];
    _whiteInCheck = false; _blackInCheck = false;
    _started = true;
    setState(() {});
    if (!_isPlayerTurn) Future.delayed(const Duration(milliseconds: 500), _cpuMove);
  }

  void _tap(int row, int col) {
    if (_message != null || !_isPlayerTurn) return;
    final piece = _board[row][col];
    if (_ownPieces.contains(piece)) { setState(() { _selRow = row; _selCol = col; }); return; }
    if (_selRow != null && _selCol != null) {
      final moving = _board[_selRow!][_selCol!];
      if (_validMove(moving, _selRow!, _selCol!, row, col)) {
        _doMove(_selRow!, _selCol!, row, col);
        if (_message == null) Future.delayed(const Duration(milliseconds: 400), _cpuMove);
      }
    }
  }

  void _doMove(int fr, int fc, int tr, int tc) {
    final captured = _board[tr][tc];
    setState(() {
      if (captured.isNotEmpty) {
        if (_white.contains(captured)) _blackCaptured.add(captured);
        else _whiteCaptured.add(captured);
      }
      _board[tr][tc] = _board[fr][fc];
      _board[fr][fc] = '';
      _selRow = null; _selCol = null;
      _whiteTurn = !_whiteTurn;
      // Check detection
      _whiteInCheck = _isKingInCheck(true);
      _blackInCheck = _isKingInCheck(false);
      // Checkmate detection
      if (_whiteInCheck && !_hasLegalMoves(true)) { _message = 'Checkmate! Black wins!'; _onGameEnd(false); }
      else if (_blackInCheck && !_hasLegalMoves(false)) { _message = 'Checkmate! White wins!'; _onGameEnd(true); }
      else if (!_hasLegalMoves(_whiteTurn)) { _message = 'Stalemate!'; }
      else if (_whiteInCheck) { HapticFeedback.heavyImpact(); }
      else if (_blackInCheck) { HapticFeedback.heavyImpact(); }
    });
  }

  bool _isKingInCheck(bool whiteKing) {
    final king = whiteKing ? 'K' : 'k';
    final attackers = whiteKing ? _black : _white;
    int kr = -1, kc = -1;
    for (int r = 0; r < 8; r++) for (int c = 0; c < 8; c++) { if (_board[r][c] == king) { kr = r; kc = c; } }
    if (kr == -1) return false;
    for (int r = 0; r < 8; r++) for (int c = 0; c < 8; c++) {
      if (!attackers.contains(_board[r][c])) continue;
      if (_rawValid(_board[r][c], r, c, kr, kc, attackers)) return true;
    }
    return false;
  }

  bool _hasLegalMoves(bool forWhite) {
    final pieces = forWhite ? _white : _black;
    for (int r = 0; r < 8; r++) for (int c = 0; c < 8; c++) {
      if (!pieces.contains(_board[r][c])) continue;
      for (int tr = 0; tr < 8; tr++) for (int tc = 0; tc < 8; tc++) {
        if (_validMove(_board[r][c], r, c, tr, tc)) {
          // Simulate move and check if king still in check
          final saved = _board[tr][tc];
          _board[tr][tc] = _board[r][c]; _board[r][c] = '';
          final stillInCheck = _isKingInCheck(forWhite);
          _board[r][c] = _board[tr][tc]; _board[tr][tc] = saved;
          if (!stillInCheck) return true;
        }
      }
    }
    return false;
  }

  void _onGameEnd(bool whiteWon) async {
    final playerWon = whiteWon == _playerIsWhite;
    if (playerWon) {
      _xp += 10 + _level * 5;
      if (_xp >= _xpForNext) { _xp -= _xpForNext; _level++; }
    }
    _saveProgress();
  }

  void _cpuMove() {
    if (_message != null || _isPlayerTurn) return;
    final rng = Random();
    final moves = <List<int>>[];
    for (int r = 0; r < 8; r++) for (int c = 0; c < 8; c++) {
      if (!_ownPieces.contains(_board[r][c])) continue;
      for (int tr = 0; tr < 8; tr++) for (int tc = 0; tc < 8; tc++) {
        if (_validMove(_board[r][c], r, c, tr, tc)) moves.add([r, c, tr, tc]);
      }
    }
    if (moves.isEmpty) { setState(() => _message = 'Stalemate!'); return; }

    List<int> chosen;
    if (_level >= 5) { chosen = _bestMove(moves); }
    else if (_level >= 3) {
      final captures = moves.where((m) => _enemyPieces.contains(_board[m[2]][m[3]])).toList();
      chosen = captures.isNotEmpty ? _highestCapture(captures) : moves[rng.nextInt(moves.length)];
    } else {
      final captures = moves.where((m) => _enemyPieces.contains(_board[m[2]][m[3]])).toList();
      chosen = (captures.isNotEmpty && rng.nextDouble() < 0.6) ? captures[rng.nextInt(captures.length)] : moves[rng.nextInt(moves.length)];
    }
    _doMove(chosen[0], chosen[1], chosen[2], chosen[3]);
  }

  List<int> _highestCapture(List<List<int>> c) { c.sort((a, b) => (_values[_board[b[2]][b[3]]] ?? 0).compareTo(_values[_board[a[2]][a[3]]] ?? 0)); return c.first; }

  List<int> _bestMove(List<List<int>> moves) {
    final rng = Random();
    int best = -100; List<int> pick = moves[rng.nextInt(moves.length)];
    for (final m in moves) {
      int s = (_values[_board[m[2]][m[3]]] ?? 0) * 2;
      if ((m[2] == 3 || m[2] == 4) && (m[3] == 3 || m[3] == 4)) s += 1;
      final piece = _board[m[0]][m[1]];
      if (_isSquareAttacked(m[2], m[3])) s -= (_values[piece] ?? 0);
      if (s > best) { best = s; pick = m; }
    }
    return pick;
  }

  bool _isSquareAttacked(int tr, int tc) {
    final attackers = _whiteTurn ? _white : _black;
    for (int r = 0; r < 8; r++) for (int c = 0; c < 8; c++) {
      if (!attackers.contains(_board[r][c])) continue;
      if (_rawValid(_board[r][c], r, c, tr, tc, attackers)) return true;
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
    if (piece == 'P') { if (dc == 0 && dr == -1 && _board[tr][tc].isEmpty) return true; if (dc == 0 && dr == -2 && fr == 6 && _board[tr][tc].isEmpty && _board[5][fc].isEmpty) return true; if (dc.abs() == 1 && dr == -1 && enemy.contains(_board[tr][tc])) return true; return false; }
    if (piece == 'p') { if (dc == 0 && dr == 1 && _board[tr][tc].isEmpty) return true; if (dc == 0 && dr == 2 && fr == 1 && _board[tr][tc].isEmpty && _board[2][fc].isEmpty) return true; if (dc.abs() == 1 && dr == 1 && enemy.contains(_board[tr][tc])) return true; return false; }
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
    while (r != tr || c != tc) { if (_board[r][c].isNotEmpty) return false; r += dr; c += dc; }
    return true;
  }

  // Find king position
  List<int>? _findKing(String king) {
    for (int r = 0; r < 8; r++) for (int c = 0; c < 8; c++) { if (_board[r][c] == king) return [r, c]; }
    return null;
  }

  String _displayPiece(String piece) => _display[piece] ?? '';

  @override
  Widget build(BuildContext context) {
    if (!_started) return _sideSelection();
    final size = MediaQuery.of(context).size.width - 32;
    final whiteKingPos = _findKing('K');
    final blackKingPos = _findKing('k');

    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(backgroundColor: Colors.transparent, foregroundColor: kWhite,
        title: Row(mainAxisSize: MainAxisSize.min, children: [
          const Text('Level ', style: TextStyle(fontSize: 14, color: kGrey)),
          Text('$_level', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: kGold)),
        ]),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: () => setState(() => _started = false))]),
      body: Column(children: [
        // XP bar
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Row(children: [
          Text('XP $_xp/$_xpForNext', style: const TextStyle(color: kGrey, fontSize: 11)),
          const SizedBox(width: 8),
          Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(value: _xp / _xpForNext, backgroundColor: Colors.white12, color: kGold, minHeight: 6))),
        ])),
        const SizedBox(height: 6),
        // CPU captured
        _captureBar(_playerIsWhite ? _blackCaptured : _whiteCaptured, 'CPU'),
        const SizedBox(height: 4),
        // Board
        Center(child: Container(width: size, height: size,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.white24, width: 2)),
          child: GridView.builder(physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 8), itemCount: 64,
            itemBuilder: (_, i) {
              final row = _playerIsWhite ? i ~/ 8 : 7 - i ~/ 8;
              final col = _playerIsWhite ? i % 8 : 7 - i % 8;
              final isLight = (row + col) % 2 == 0;
              final selected = row == _selRow && col == _selCol;
              // Check highlight: king square turns red
              final isWhiteKingHere = whiteKingPos != null && row == whiteKingPos[0] && col == whiteKingPos[1];
              final isBlackKingHere = blackKingPos != null && row == blackKingPos[0] && col == blackKingPos[1];
              final inCheck = (isWhiteKingHere && _whiteInCheck) || (isBlackKingHere && _blackInCheck);

              Color cellColor;
              if (inCheck) { cellColor = kError.withOpacity(0.6); }
              else if (selected) { cellColor = kPrimary.withOpacity(0.6); }
              else { cellColor = isLight ? const Color(0xFFF0D9B5) : const Color(0xFFB58863); }

              return GestureDetector(onTap: () => _tap(row, col),
                child: Container(decoration: BoxDecoration(color: cellColor),
                  child: Center(child: Text(_displayPiece(_board[row][col]), style: TextStyle(fontSize: size / 8 * 0.7)))));
            }))),
        const SizedBox(height: 4),
        // Player captured
        _captureBar(_playerIsWhite ? _whiteCaptured : _blackCaptured, 'You'),
        const SizedBox(height: 8),
        // Status
        Text(
          _message ?? (_whiteInCheck ? 'White CHECK!' : _blackInCheck ? 'Black CHECK!' : _isPlayerTurn ? 'Your turn' : 'CPU thinking...'),
          style: TextStyle(color: (_whiteInCheck || _blackInCheck) && _message == null ? kError : kWhite, fontSize: 15, fontWeight: FontWeight.w700)),
        if (_message != null) Padding(padding: const EdgeInsets.only(top: 12),
          child: ElevatedButton(onPressed: () => setState(() => _started = false), child: const Text('New Game'))),
      ]),
    );
  }

  Widget _captureBar(List<String> pieces, String label) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 2), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(10)),
    child: Row(children: [
      Text(label, style: const TextStyle(color: kGrey, fontSize: 11, fontWeight: FontWeight.w600)),
      const SizedBox(width: 8),
      Expanded(child: Text(pieces.map(_displayPiece).join(' '), style: const TextStyle(fontSize: 16))),
    ]),
  );

  Widget _sideSelection() => Scaffold(
    backgroundColor: const Color(0xFF1A1A2E),
    appBar: AppBar(backgroundColor: Colors.transparent, foregroundColor: kWhite, title: const Text('Chess')),
    body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.castle_rounded, size: 64, color: kWhite),
      const SizedBox(height: 16),
      const Text('Choose Your Side', style: TextStyle(color: kWhite, fontSize: 22, fontWeight: FontWeight.w900)),
      const SizedBox(height: 12),
      Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(12)),
        child: Column(children: [
          Text('Level $_level', style: const TextStyle(color: kGold, fontWeight: FontWeight.w900, fontSize: 18)),
          const SizedBox(height: 4),
          Text('CPU: ${_level < 3 ? "Easy" : _level < 5 ? "Medium" : "Hard"}', style: const TextStyle(color: kGrey, fontSize: 12)),
        ])),
      const SizedBox(height: 28),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        _sideBtn(Icons.circle_outlined, 'White', 'You go first', true),
        const SizedBox(width: 16),
        _sideBtn(Icons.circle, 'Black', 'CPU goes first', false),
      ]),
    ])),
  );

  Widget _sideBtn(IconData icon, String label, String sub, bool white) => GestureDetector(
    onTap: () => _start(white),
    child: Container(width: 140, padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: const Color(0xFF2A2A3E), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white12)),
      child: Column(children: [
        Icon(icon, size: 40, color: kWhite),
        const SizedBox(height: 10),
        Text(label, style: const TextStyle(color: kWhite, fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 4),
        Text(sub, style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 11)),
      ])),
  );
}
