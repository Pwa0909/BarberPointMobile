import 'package:flutter/material.dart';

import '../dados/app_storage.dart';

class TelaHorarios extends StatefulWidget {
  const TelaHorarios({super.key});

  @override
  State<TelaHorarios> createState() => _TelaHorariosState();
}

class _TelaHorariosState extends State<TelaHorarios> {
  late Future<List<Agendamento>> _agendamentos;

  @override
  void initState() {
    super.initState();
    _recarregar();
  }

  void _recarregar() {
    _agendamentos = AppStorage.listarAgendamentos();
  }

  DateTime? _dataHoraAgendamento(Agendamento agendamento) {
    final partesData = agendamento.data.split('/');
    final partesHora = agendamento.hora.split(':');
    if (partesData.length != 3 || partesHora.length != 2) return null;

    final dia = int.tryParse(partesData[0]);
    final mes = int.tryParse(partesData[1]);
    final ano = int.tryParse(partesData[2]);
    final hora = int.tryParse(partesHora[0]);
    final minuto = int.tryParse(partesHora[1]);
    if (dia == null ||
        mes == null ||
        ano == null ||
        hora == null ||
        minuto == null) {
      return null;
    }
    return DateTime(ano, mes, dia, hora, minuto);
  }

  bool _podeCancelar(Agendamento agendamento) {
    final dataHora = _dataHoraAgendamento(agendamento);
    return dataHora != null &&
        dataHora.difference(DateTime.now()) >= const Duration(hours: 24);
  }

  Future<void> _cancelar(Agendamento agendamento) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancelar agendamento'),
        content: Text(
          'Deseja cancelar ${agendamento.servico} no dia ${agendamento.data} '
          'às ${agendamento.hora}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Voltar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancelar horário'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;
    try {
      await AppStorage.removerAgendamento(agendamento);
      if (!mounted) return;
      setState(_recarregar);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Agendamento cancelado.')));
    } on AppStorageErro catch (erro) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(erro.mensagem)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meus horários'),
        leading: const Icon(Icons.calendar_month, color: Colors.amber),
        actions: [
          IconButton(
            tooltip: 'Atualizar horários',
            onPressed: () => setState(_recarregar),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<List<Agendamento>>(
        future: _agendamentos,
        builder: (context, snapshot) => _conteudo(snapshot),
      ),
    );
  }

  Widget _conteudo(AsyncSnapshot<List<Agendamento>> snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.amber),
      );
    }

    if (snapshot.hasError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, color: Colors.amber, size: 48),
              const SizedBox(height: 12),
              const Text(
                'Não foi possível carregar seus horários.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                '${snapshot.error}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => setState(_recarregar),
                icon: const Icon(Icons.refresh),
                label: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      );
    }

    final agendamentos = snapshot.data ?? [];
    if (agendamentos.isEmpty) return _estadoVazio();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        _cabecalho(agendamentos.length),
        const SizedBox(height: 12),
        ...agendamentos.map(_cartaoAgendamento),
      ],
    );
  }

  Widget _cabecalho(int quantidade) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.amber.shade800, const Color(0xFF553600)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Sua agenda',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  quantidade == 1
                      ? 'Você tem 1 horário marcado.'
                      : 'Você tem $quantidade horários marcados.',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const CircleAvatar(
            radius: 28,
            backgroundColor: Color(0x33FFFFFF),
            child: Icon(Icons.event_available, color: Colors.white, size: 30),
          ),
        ],
      ),
    );
  }

  Widget _cartaoAgendamento(Agendamento agendamento) {
    final podeCancelar = _podeCancelar(agendamento);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.content_cut, color: Colors.amber),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  agendamento.servico,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (podeCancelar)
                IconButton(
                  tooltip: 'Cancelar agendamento',
                  onPressed: () => _cancelar(agendamento),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.redAccent.withValues(alpha: 0.12),
                  ),
                  icon: const Icon(Icons.event_busy, color: Colors.redAccent),
                ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: Color(0xFF383838)),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(Icons.calendar_today, color: Colors.amber, size: 18),
              const SizedBox(width: 8),
              Text(agendamento.data),
              const SizedBox(width: 20),
              const Icon(Icons.access_time, color: Colors.amber, size: 18),
              const SizedBox(width: 8),
              Text(agendamento.hora),
            ],
          ),
          if (!podeCancelar &&
              _dataHoraAgendamento(agendamento) != null &&
              _dataHoraAgendamento(agendamento)!.isAfter(DateTime.now())) ...[
            const SizedBox(height: 12),
            const Text(
              'Para cancelar com menos de 24 horas, ligue para 37 998733370.',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  Widget _estadoVazio() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.event_busy,
                color: Colors.amber,
                size: 52,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Sua agenda está vazia',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Quando você marcar um horário, ele aparecerá aqui.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }
}
