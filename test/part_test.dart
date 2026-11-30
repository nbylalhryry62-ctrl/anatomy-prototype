import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:anatomy_prototype/part.dart';

void main() {
  test('model catalogue has 202 distinct indices and valid labels', () {
    final rows =
        (jsonDecode(File('assets/data/parts.json').readAsStringSync()) as List)
            .map((e) => BonePart.fromJson(e as Map<String, dynamic>))
            .toList();
    expect(rows.length, 202);
    expect(rows.map((e) => e.index).toSet().length, 202);
    expect(
      rows.every((e) => e.name.isNotEmpty && e.fma.startsWith('FMA')),
      isTrue,
    );
    expect(rows.first.matches('ATLAS'), isTrue);
    expect(rows.first.matches('not-a-bone'), isFalse);
  });
}
