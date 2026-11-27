// Smoke test mínimo: a tela de Login constrói e mostra os campos esperados.
// (O boilerplate original testava um "MyApp"/contador que nunca existiu
// neste projeto — substituído aqui.)

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:anura_classifier/screens/login_screen.dart';
import 'package:anura_classifier/services/inference_service.dart';

void main() {
  testWidgets('Login screen shows email/password fields and Entrar button',
      (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      home: LoginScreen(inferenceService: InferenceService()),
    ));

    expect(find.text('E-mail'), findsOneWidget);
    expect(find.text('Senha'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);
  });
}
