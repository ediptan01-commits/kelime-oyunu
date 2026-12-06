import 'package:material_ui/material_ui.dart';

/// Colours of the crossword tiles and the letter wheel, sold in the shop.
class BoardTheme {
  final String id;
  final String name;
  final int price;
  final Color tileTop, tileBottom; // a revealed crossword tile
  final Color empty; // a hidden crossword tile
  final Color border;
  final Color letter;
  final Color wheelTop, wheelBottom; // a letter on the wheel
  final Color pickedTop, pickedBottom; // a letter being used
  final Color line;

  const BoardTheme({
    required this.id,
    required this.name,
    required this.price,
    required this.tileTop,
    required this.tileBottom,
    required this.empty,
    required this.border,
    required this.letter,
    required this.wheelTop,
    required this.wheelBottom,
    required this.pickedTop,
    required this.pickedBottom,
    required this.line,
  });
}

const classicTheme = BoardTheme(
    id: 'klasik',
    name: 'Klasik',
    price: 0,
    tileTop: Color(0xffffffff),
    tileBottom: Color(0xffffe6b0),
    empty: Color(0xd9fff6e0),
    border: Color(0xffe8a53a),
    letter: Color(0xff0a2a4d),
    wheelTop: Color(0xffffffff),
    wheelBottom: Color(0xffffeccc),
    pickedTop: Color(0xffffe08a),
    pickedBottom: Color(0xffffb73b),
    line: Color(0xddffb73b),
  );

const boardThemes = [
  classicTheme,
  BoardTheme(
    id: 'gece',
    name: 'Gece Mavisi',
    price: 400,
    tileTop: Color(0xff2f6fb0),
    tileBottom: Color(0xff123d6b),
    empty: Color(0xcc0b2747),
    border: Color(0xff8fd0ff),
    letter: Color(0xffffffff),
    wheelTop: Color(0xff2f6fb0),
    wheelBottom: Color(0xff123d6b),
    pickedTop: Color(0xff8fd0ff),
    pickedBottom: Color(0xff3aa0ff),
    line: Color(0xdd8fd0ff),
  ),
  BoardTheme(
    id: 'lale',
    name: 'Lale',
    price: 600,
    tileTop: Color(0xffffe3ee),
    tileBottom: Color(0xffff9cc0),
    empty: Color(0xd9fff0f5),
    border: Color(0xffd6336c),
    letter: Color(0xff6b0f33),
    wheelTop: Color(0xffffeef4),
    wheelBottom: Color(0xffffc2d6),
    pickedTop: Color(0xffff8fb5),
    pickedBottom: Color(0xffe64980),
    line: Color(0xdde64980),
  ),
  BoardTheme(
    id: 'zumrut',
    name: 'Zümrüt',
    price: 800,
    tileTop: Color(0xffe6fff0),
    tileBottom: Color(0xff8ee2ad),
    empty: Color(0xd9effff5),
    border: Color(0xff1e9e57),
    letter: Color(0xff0b3d22),
    wheelTop: Color(0xffeffff5),
    wheelBottom: Color(0xffbff0d1),
    pickedTop: Color(0xff7be0a2),
    pickedBottom: Color(0xff22b05f),
    line: Color(0xdd22b05f),
  ),
  BoardTheme(
    id: 'turkuaz',
    name: 'Çini Turkuazı',
    price: 1000,
    tileTop: Color(0xffe3fbff),
    tileBottom: Color(0xff7fd8e6),
    empty: Color(0xd9effcff),
    border: Color(0xff0c8599),
    letter: Color(0xff053b47),
    wheelTop: Color(0xffeffcff),
    wheelBottom: Color(0xffb5ecf5),
    pickedTop: Color(0xff66d9e8),
    pickedBottom: Color(0xff1098ad),
    line: Color(0xdd1098ad),
  ),
  BoardTheme(
    id: 'saray',
    name: 'Saray Altını',
    price: 1500,
    tileTop: Color(0xfffff2b3),
    tileBottom: Color(0xffffc233),
    empty: Color(0xcc3b2a05),
    border: Color(0xff8a5a00),
    letter: Color(0xff3b2200),
    wheelTop: Color(0xfffff2b3),
    wheelBottom: Color(0xffffc233),
    pickedTop: Color(0xffffffff),
    pickedBottom: Color(0xffffe08a),
    line: Color(0xddfff2b3),
  ),
];

BoardTheme themeById(String id) => boardThemes.firstWhere((t) => t.id == id, orElse: () => boardThemes.first);
