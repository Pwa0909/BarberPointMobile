import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../dados/app_storage.dart';

class TelaCadastro extends StatefulWidget {
  const TelaCadastro({super.key});

  @override
  State<TelaCadastro> createState() => _TelaCadastroState();
}

class _TelaCadastroState extends State<TelaCadastro> {
  final _nomeController = TextEditingController();
  final _emailController = TextEditingController();
  final _telefoneController = TextEditingController();
  final _senhaController = TextEditingController();
  final _confirmacaoSenhaController = TextEditingController();
  final RegExp _emailValido = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void dispose() {
    _nomeController.dispose();
    _emailController.dispose();
    _telefoneController.dispose();
    _senhaController.dispose();
    _confirmacaoSenhaController.dispose();
    super.dispose();
  }

  Future<void> _cadastrar() async {
    final nome = _nomeController.text.trim();
    final email = _emailController.text.trim();
    final telefone = _telefoneController.text.replaceAll(RegExp(r'\D'), '');
    final senha = _senhaController.text;
    final confirmacaoSenha = _confirmacaoSenhaController.text;

    if (nome.isEmpty ||
        email.isEmpty ||
        telefone.isEmpty ||
        senha.isEmpty ||
        confirmacaoSenha.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preencha todos os campos.')),
      );
      return;
    }

    if (telefone.length != 10 && telefone.length != 11) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Informe o telefone com DDD, usando 10 ou 11 números.'),
        ),
      );
      return;
    }

    if (!_emailValido.hasMatch(email)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Digite um email válido.')));
      return;
    }

    if (senha.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A senha deve ter pelo menos 6 caracteres.'),
        ),
      );
      return;
    }

    if (senha != confirmacaoSenha) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('As senhas não conferem.')));
      return;
    }

    bool cadastrado;
    try {
      cadastrado = await AppStorage.salvarUsuario(nome, email, telefone, senha);
    } on AppStorageErro catch (erro) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(erro.mensagem)));
      return;
    }
    if (!mounted) return;
    if (!cadastrado) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Já existe uma conta cadastrada.')),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Cadastro realizado com sucesso.')),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cadastro'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF121212), Color(0xFF1E1E1E)],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Container(
              width: 420,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person_add_alt_1,
                      size: 70,
                      color: Colors.amber,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Crie sua conta',
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 20),

                  TextField(
                    controller: _nomeController,
                    decoration: const InputDecoration(labelText: 'Nome'),
                  ),
                  const SizedBox(height: 15),
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  const SizedBox(height: 15),
                  TextField(
                    controller: _telefoneController,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [_FormatadorTelefoneBrasil()],
                    decoration: const InputDecoration(
                      labelText: 'Telefone com DDD',
                      hintText: '(11) 98765-4321',
                      prefixIcon: Icon(Icons.phone),
                    ),
                  ),
                  const SizedBox(height: 15),
                  TextField(
                    controller: _senhaController,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Senha'),
                  ),
                  const SizedBox(height: 15),
                  TextField(
                    controller: _confirmacaoSenhaController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Confirmar senha',
                    ),
                  ),
                  const SizedBox(height: 24),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _cadastrar,
                      child: const Text('Cadastrar'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FormatadorTelefoneBrasil extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue valorAntigo,
    TextEditingValue novoValor,
  ) {
    final cursorAntigo = novoValor.selection.baseOffset
        .clamp(0, novoValor.text.length)
        .toInt();
    final digitosAntesDoCursor = novoValor.text
        .substring(0, cursorAntigo)
        .replaceAll(RegExp(r'\D'), '')
        .length;
    final digitos = novoValor.text.replaceAll(RegExp(r'\D'), '');
    final telefone = digitos.length > 11 ? digitos.substring(0, 11) : digitos;

    String formatado;
    if (telefone.isEmpty) {
      formatado = '';
    } else if (telefone.length == 1) {
      formatado = '($telefone';
    } else {
      final ddd = telefone.substring(0, 2);
      final numero = telefone.substring(2);
      if (numero.isEmpty) {
        formatado = '($ddd)';
      } else {
        final tamanhoInicial = telefone.length > 10 ? 5 : 4;
        final prefixo = '($ddd) ';
        formatado = numero.length <= tamanhoInicial
            ? '$prefixo$numero'
            : '$prefixo${numero.substring(0, tamanhoInicial)}-'
                  '${numero.substring(tamanhoInicial)}';
      }
    }

    var digitosContados = 0;
    var cursorNovo = formatado.length;
    for (var indice = 0; indice < formatado.length; indice++) {
      if (RegExp(r'\d').hasMatch(formatado[indice])) {
        digitosContados++;
        if (digitosContados == digitosAntesDoCursor) {
          cursorNovo = indice + 1;
          break;
        }
      }
    }

    return TextEditingValue(
      text: formatado,
      selection: TextSelection.collapsed(offset: cursorNovo),
    );
  }
}
