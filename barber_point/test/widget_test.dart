import 'package:barber_point/telas/tela_inicial.dart';
import 'package:barber_point/telas/tela_cadastro.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('formata telefone brasileiro durante a digitação', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: TelaCadastro()));

    final campoTelefone = find.byType(TextField).at(2);
    await tester.enterText(campoTelefone, '11987654321');

    expect(
      tester.widget<TextField>(campoTelefone).controller!.text,
      '(11) 98765-4321',
    );
  });

  testWidgets('navega entre abas pelo BottomNavigationBar', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: TelaInicial()),
    );

    expect(find.text('Início'), findsNWidgets(2));
    expect(find.byType(BottomNavigationBar), findsOneWidget);

    await tester.tap(find.text('Agendar').last);
    await tester.pump();

    expect(find.text('Agendamento'), findsOneWidget);
    expect(find.text('Serviços'), findsOneWidget);
  });
}
