import 'package:flutter/material.dart';

import '../dados/app_storage.dart';
import 'tela_agendamento.dart';
import 'tela_horarios.dart';
import 'tela_login.dart';

class TelaInicial extends StatefulWidget {
  const TelaInicial({super.key});

  @override
  State<TelaInicial> createState() => _TelaInicialState();
}

class _TelaInicialState extends State<TelaInicial> {
  int _indiceSelecionado = 0;
  int _versaoHorarios = 0;

  List<Widget> get _telas => [
    _InicioView(
      abrirAgendamento: () => _selecionarAba(1),
      abrirHorarios: () => _selecionarAba(2),
    ),
    const TelaAgendamento(),
    TelaHorarios(key: ValueKey(_versaoHorarios)),
  ];

  void _selecionarAba(int index) {
    setState(() {
      _indiceSelecionado = index;
      if (index == 2) _versaoHorarios++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _indiceSelecionado, children: _telas),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _indiceSelecionado,
        selectedItemColor: Colors.amber,
        onTap: _selecionarAba,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Início'),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_month),
            label: 'Agendar',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.access_time),
            label: 'Meus horários',
          ),
        ],
      ),
    );
  }
}

class _InicioView extends StatelessWidget {
  final VoidCallback abrirAgendamento;
  final VoidCallback abrirHorarios;

  const _InicioView({
    required this.abrirAgendamento,
    required this.abrirHorarios,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Início'),
        actions: [
          IconButton(
            tooltip: 'Sair',
            onPressed: () async {
              final confirmar = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Sair'),
                  content: const Text('Deseja realmente sair da conta?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancelar'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Sair'),
                    ),
                  ],
                ),
              );

              if (confirmar != true) return;

              await AppStorage.deslogarUsuario();
              if (context.mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const TelaLogin()),
                  (route) => false,
                );
              }
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Bem-vindo ao BarberPoint',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Row(
            children: [
              Icon(Icons.cloud_done, color: Colors.amber, size: 18),
              SizedBox(width: 8),
              Text('Consulte seus horários sempre que precisar'),
            ],
          ),
          const SizedBox(height: 18),
          Card(
            color: Colors.amber.shade900,
            child: const ListTile(
              leading: Icon(Icons.info_outline, color: Colors.amber),
              title: Text('Aviso importante'),
              subtitle: Text(
                'Avise com pelo menos 1 dia de antecedência para cancelar.',
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: Colors.grey[900],
            child: const ListTile(
              leading: Icon(Icons.phone, color: Colors.amber),
              title: Text('Contato'),
              subtitle: Text('37 998733370'),
            ),
          ),
          const SizedBox(height: 28),
          const Text(
            'O que você deseja fazer?',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          _BotaoInicio(
            titulo: 'Agendar horário',
            descricao: 'Escolha um serviço, uma data e um horário.',
            icone: Icons.calendar_month,
            aoTocar: abrirAgendamento,
          ),
          const SizedBox(height: 12),
          _BotaoInicio(
            titulo: 'Meus horários',
            descricao: 'Veja todos os seus agendamentos salvos.',
            icone: Icons.access_time,
            aoTocar: abrirHorarios,
          ),
          const SizedBox(height: 28),
          const Text(
            'Serviços disponíveis',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          const _Servico(nome: 'Corte', preco: 'R\$ 25,00'),
          const _Servico(nome: 'Barba', preco: 'R\$ 15,00'),
          const _Servico(nome: 'Corte + Barba', preco: 'R\$ 35,00'),
          const _Servico(nome: 'Sobrancelha', preco: 'R\$ 5,00'),
        ],
      ),
    );
  }
}

class _BotaoInicio extends StatelessWidget {
  final String titulo;
  final String descricao;
  final IconData icone;
  final VoidCallback aoTocar;

  const _BotaoInicio({
    required this.titulo,
    required this.descricao,
    required this.icone,
    required this.aoTocar,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.grey[900],
      child: ListTile(
        onTap: aoTocar,
        leading: Icon(icone, color: Colors.amber, size: 30),
        title: Text(titulo),
        subtitle: Text(descricao),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      ),
    );
  }
}

class _Servico extends StatelessWidget {
  final String nome;
  final String preco;

  const _Servico({required this.nome, required this.preco});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.content_cut, color: Colors.amber),
      title: Text(nome),
      trailing: Text(preco),
    );
  }
}
