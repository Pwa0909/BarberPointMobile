import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class Agendamento {
  final String? id;
  final String? email;
  final String? nomeCliente;
  final String? telefone;
  final String servico;
  final String data;
  final String hora;

  const Agendamento({
    this.id,
    this.email,
    this.nomeCliente,
    this.telefone,
    required this.servico,
    required this.data,
    required this.hora,
  });

  factory Agendamento.fromJson(Map<String, dynamic> json) {
    return Agendamento(
      id: json['id'] as String?,
      email: json['email'] as String?,
      nomeCliente: json['nomeCliente'] as String?,
      telefone: json['telefone'] as String?,
      servico: json['servico'] as String,
      data: json['data'] as String,
      hora: json['hora'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
    if (id != null) 'id': id,
    if (email != null) 'email': email,
    if (nomeCliente != null) 'nomeCliente': nomeCliente,
    if (telefone != null) 'telefone': telefone,
    'servico': servico,
    'data': data,
    'hora': hora,
  };
}

class ServicoApp {
  final String id;
  final String nome;
  final double preco;

  const ServicoApp({required this.id, required this.nome, required this.preco});

  factory ServicoApp.fromJson(Map<String, dynamic> json) => ServicoApp(
    id: json['id'] as String,
    nome: json['nome'] as String,
    preco: (json['preco'] as num).toDouble(),
  );
}

class AppStorageErro implements Exception {
  final String mensagem;

  const AppStorageErro(this.mensagem);

  @override
  String toString() => mensagem;
}

class AppStorage {
  static const _sessaoKey = 'usuario_logado';
  static const _emailKey = 'email_usuario';
  static const _tipoUsuarioKey = 'tipo_usuario';
  static const _tokenKey = 'token_api';
  static const _apiConfigurada = String.fromEnvironment('API_URL');

  static String get _enderecoApi {
    final endereco = _apiConfigurada.trim().replaceFirst(RegExp(r'/+$'), '');
    if (endereco.isEmpty) {
      throw const AppStorageErro(
        'A API ainda não foi configurada. Compile o app com o endereço HTTPS '
        'da API compartilhada com o site.',
      );
    }

    final uri = Uri.tryParse(endereco);
    final httpsValido =
        uri != null && uri.scheme == 'https' && uri.hasAuthority;
    final httpLocalEmDebug =
        kDebugMode &&
        uri != null &&
        uri.scheme == 'http' &&
        (uri.host == 'localhost' || uri.host == '127.0.0.1');
    if (!httpsValido && !httpLocalEmDebug) {
      throw const AppStorageErro(
        'O endereço da API precisa usar HTTPS. Configure a URL pública do site.',
      );
    }
    return endereco;
  }

  static Future<http.Response> _enviarRequisicao(
    String metodo,
    String rota, {
    Map<String, String>? parametros,
    Map<String, dynamic>? dados,
  }) async {
    final endereco = Uri.parse(
      '$_enderecoApi/api/mobile$rota',
    ).replace(queryParameters: parametros);
    final preferences = await SharedPreferences.getInstance();
    final token = preferences.getString(_tokenKey);
    final cabecalhos = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
    try {
      switch (metodo) {
        case 'GET':
          return await http
              .get(endereco, headers: cabecalhos)
              .timeout(const Duration(seconds: 25));
        case 'POST':
          return await http
              .post(endereco, headers: cabecalhos, body: jsonEncode(dados))
              .timeout(const Duration(seconds: 25));
        case 'DELETE':
          return await http
              .delete(endereco, headers: cabecalhos)
              .timeout(const Duration(seconds: 25));
        default:
          throw const AppStorageErro('Não foi possível concluir essa ação.');
      }
    } on AppStorageErro {
      rethrow;
    } catch (_) {
      throw const AppStorageErro(
        'Não foi possível concluir. Verifique sua conexão e tente novamente.',
      );
    }
  }

  static Map<String, dynamic> _lerResposta(http.Response resposta) {
    if (resposta.statusCode >= 400) {
      throw AppStorageErro(_mensagemErro(resposta));
    }
    final dados = jsonDecode(resposta.body) as Map<String, dynamic>;
    return dados;
  }

  static String _mensagemErro(http.Response resposta) {
    try {
      final corpo = jsonDecode(resposta.body);
      if (corpo is Map<String, dynamic>) {
        return corpo['erro'] as String? ??
            corpo['message'] as String? ??
            'Não foi possível concluir essa ação.';
      }
    } catch (_) {
      // Respostas HTML de uma rota ainda não implantada também viram erro legível.
    }
    if (resposta.statusCode == 404) {
      return 'A API do BarberPoint ainda não está publicada. Atualize o site e tente novamente.';
    }
    return 'Não foi possível concluir essa ação.';
  }

  static Future<bool> estaLogado() async {
    final preferences = await SharedPreferences.getInstance();
    final sessaoAtiva = preferences.getBool(_sessaoKey) ?? false;
    final email = preferences.getString(_emailKey);
    return sessaoAtiva && email != null;
  }

  static Future<void> logarUsuario() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_sessaoKey, true);
  }

  static Future<void> deslogarUsuario() async {
    final preferences = await SharedPreferences.getInstance();
    if (preferences.getString(_tokenKey) != null) {
      try {
        await _enviarRequisicao('POST', '/logout');
      } catch (_) {
        // A sessão local deve ser encerrada mesmo sem conexão com a API.
      }
    }
    await preferences.setBool(_sessaoKey, false);
    await preferences.remove(_emailKey);
    await preferences.remove(_tipoUsuarioKey);
    await preferences.remove(_tokenKey);
  }

  static Future<bool> usuarioEhAdministrador() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getString(_tipoUsuarioKey) == 'admin';
  }

  static Future<List<Agendamento>> listarAgendamentos({
    bool todos = false,
    bool painelAdmin = false,
    String? data,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final email = preferences.getString(_emailKey);
    if (!todos && email == null) {
      throw const AppStorageErro(
        'Entre na sua conta para ver os agendamentos.',
      );
    }
    final resposta = await _enviarRequisicao(
      'GET',
      '/agendamentos',
      parametros: painelAdmin
          ? {'painel': '1', 'email': email!}
          : todos
          ? {'todos': '1', ...?(data == null ? null : {'data': data})}
          : {'email': email!},
    );
    if (resposta.statusCode >= 400) {
      throw AppStorageErro(_mensagemErro(resposta));
    }
    final lista = jsonDecode(resposta.body) as List<dynamic>;
    return lista
        .map((item) => Agendamento.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  static Future<List<ServicoApp>> listarServicos() async {
    final resposta = await _enviarRequisicao('GET', '/servicos');
    if (resposta.statusCode >= 400) {
      _lerResposta(resposta);
    }
    final lista = jsonDecode(resposta.body) as List<dynamic>;
    return lista
        .map((item) => ServicoApp.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  static Future<bool> salvarAgendamento(Agendamento agendamento) async {
    final preferences = await SharedPreferences.getInstance();
    final email = preferences.getString(_emailKey);
    if (email == null) {
      throw const AppStorageErro('Entre na sua conta para agendar.');
    }
    final resposta = await _enviarRequisicao(
      'POST',
      '/agendamentos',
      dados: {...agendamento.toJson(), 'email': email},
    );
    if (resposta.statusCode == 409) return false;
    _lerResposta(resposta);
    return true;
  }

  static Future<void> removerAgendamento(Agendamento agendamento) async {
    final preferences = await SharedPreferences.getInstance();
    final email = preferences.getString(_emailKey);
    if (email == null || agendamento.id == null) {
      throw const AppStorageErro(
        'Não foi possível identificar este agendamento.',
      );
    }
    final resposta = await _enviarRequisicao(
      'DELETE',
      '/agendamentos/${Uri.encodeComponent(agendamento.id!)}',
      parametros: {'email': email},
    );
    _lerResposta(resposta);
  }

  static Future<bool> salvarUsuario(
    String nome,
    String email,
    String telefone,
    String senha,
  ) async {
    final resposta = await _enviarRequisicao(
      'POST',
      '/usuarios',
      dados: {
        'nome': nome,
        'email': email,
        'telefone': telefone,
        'senha': senha,
      },
    );
    if (resposta.statusCode == 409) return false;
    _lerResposta(resposta);
    return true;
  }

  static Future<bool> validarUsuario(String email, String senha) async {
    final preferences = await SharedPreferences.getInstance();
    final resposta = await _enviarRequisicao(
      'POST',
      '/login',
      dados: {'email': email, 'senha': senha},
    );
    if (resposta.statusCode == 401) return false;
    final usuario = _lerResposta(resposta);
    await preferences.setBool(_sessaoKey, true);
    await preferences.setString(_emailKey, email.trim().toLowerCase());
    await preferences.setString(
      _tipoUsuarioKey,
      usuario['tipo'] as String? ?? 'cliente',
    );
    final token = usuario['token'] as String?;
    if (token != null) await preferences.setString(_tokenKey, token);
    return true;
  }
}
