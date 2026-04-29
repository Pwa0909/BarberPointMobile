import 'package:flutter/material.dart';

class TelaCadastro extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Cadastro')),
      body: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          children: [
            TextField(decoration: InputDecoration(labelText: 'Nome')),
            SizedBox(height: 15),
            TextField(decoration: InputDecoration(labelText: 'Email')),
            SizedBox(height: 15),
            TextField(
              obscureText: true,
              decoration: InputDecoration(labelText: 'Senha'),
            ),
            SizedBox(height: 25),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cadastrar'),
            )
          ],
        ),
      ),
    );
  }
}