import 'package:flutter/material.dart';

import '../dados/app_storage.dart';
import 'tela_admin.dart';
import 'tela_inicial.dart';
import 'tela_login.dart';

class TelaSplash extends StatefulWidget {
  const TelaSplash({super.key});

  @override
  State<TelaSplash> createState() => _TelaSplashState();
}

class _TelaSplashState extends State<TelaSplash> {
  @override
  void initState() {
    super.initState();

    Future.delayed(const Duration(seconds: 3), () async {
      if (!mounted) return;

      final logado = await AppStorage.estaLogado();
      if (!mounted) return;

      if (logado) {
        final administrador = await AppStorage.usuarioEhAdministrador();
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) =>
                administrador ? const TelaAdmin() : const TelaInicial(),
          ),
        );
        return;
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const TelaLogin()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(child: Image.asset('assets/img/logo.png', width: 300)),
    );
  }
}
