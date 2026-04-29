import 'package:flutter/material.dart';
import 'package:barber_point/telas/TelaHome.dart';
import 'package:barber_point/telas/TelaCadastro.dart';

class TelaLogin extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.content_cut, size: 80, color: Colors.amber),
            SizedBox(height: 10),
            Text('BarberPoint', style: TextStyle(fontSize: 32)),
            SizedBox(height: 30),

            TextField(decoration: InputDecoration(labelText: 'Usuário')),
            SizedBox(height: 15),
            TextField(
              obscureText: true,
              decoration: InputDecoration(labelText: 'Senha'),
            ),

            SizedBox(height: 25),

            ElevatedButton(
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => TelaHome()),
                );
              },
              child: Text('Entrar'),
            ),

            TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => TelaCadastro()),
                );
              },
              child: Text('Criar conta'),
            )
          ],
        ),
      ),
    );
  }
}