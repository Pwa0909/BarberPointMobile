import 'package:flutter/material.dart';

import '../dados/app_storage.dart';

class Servico {
  final String nome;
  final double preco;

  const Servico(this.nome, this.preco);
}

class TelaAgendamento extends StatefulWidget {
  const TelaAgendamento({super.key});

  @override
  State<TelaAgendamento> createState() => _TelaAgendamentoState();
}

class _TelaAgendamentoState extends State<TelaAgendamento> {
  final _servicos = const [
    Servico('Corte', 25.0),
    Servico('Barba', 15.0),
    Servico('Corte + Barba', 35.0),
    Servico('Sobrancelha', 5.0),
  ];
  final _horarios = List.generate(19, (indice) {
    final minutos = 8 * 60 + indice * 30;
    final hora = minutos ~/ 60;
    final minuto = minutos % 60;
    return '${hora.toString().padLeft(2, '0')}:'
        '${minuto.toString().padLeft(2, '0')}';
  });
  String? _servicoSelecionado;
  String? _horarioSelecionado;
  DateTime _dataSelecionada = DateTime.now();
  List<Agendamento> _agendamentos = [];

  @override
  void initState() {
    super.initState();
    _carregarAgendamentos();
  }

  Future<void> _carregarAgendamentos() async {
    try {
      final agendamentos = await AppStorage.listarAgendamentos(todos: true);
      if (mounted) setState(() => _agendamentos = agendamentos);
    } on AppStorageErro catch (erro) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(erro.mensagem)));
    }
  }

  String _dataFormatada(DateTime data) {
    return '${data.day.toString().padLeft(2, '0')}/'
        '${data.month.toString().padLeft(2, '0')}/${data.year}';
  }

  bool _horarioOcupado(String horario) {
    return _agendamentos.any(
      (item) =>
          item.data == _dataFormatada(_dataSelecionada) && item.hora == horario,
    );
  }

  bool _horarioJaPassou(String horario) {
    if (!DateUtils.isSameDay(_dataSelecionada, DateTime.now())) return false;
    final partes = horario.split(':');
    final dataHora = DateTime(
      _dataSelecionada.year,
      _dataSelecionada.month,
      _dataSelecionada.day,
      int.parse(partes[0]),
      int.parse(partes[1]),
    );
    return !dataHora.isAfter(DateTime.now());
  }

  Future<void> _selecionarData() async {
    final data = await showDatePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
      initialDate: _dataSelecionada,
    );
    if (data != null) {
      setState(() {
        _dataSelecionada = data;
        _horarioSelecionado = null;
      });
      await _carregarAgendamentos();
    }
  }

  Future<void> _salvar() async {
    if (_servicoSelecionado == null || _horarioSelecionado == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Escolha o serviço e o horário.')),
      );
      return;
    }
    if (_horarioJaPassou(_horarioSelecionado!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não é possível agendar um horário que já passou.'),
        ),
      );
      return;
    }
    bool salvo;
    try {
      salvo = await AppStorage.salvarAgendamento(
        Agendamento(
          servico: _servicoSelecionado!,
          data: _dataFormatada(_dataSelecionada),
          hora: _horarioSelecionado!,
        ),
      );
    } on AppStorageErro catch (erro) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(erro.mensagem)));
      return;
    }
    if (!mounted) return;
    if (!salvo) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Este horário já está ocupado.')),
      );
      await _carregarAgendamentos();
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Agendamento salvo.')));
    await _carregarAgendamentos();
    setState(() {
      _servicoSelecionado = null;
      _horarioSelecionado = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Agendamento')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Serviços',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          ..._servicos.map((servico) {
            final selecionado = _servicoSelecionado == servico.nome;
            return GestureDetector(
              onTap: () => setState(() => _servicoSelecionado = servico.nome),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: selecionado
                      ? Colors.amber.withValues(alpha: 0.15)
                      : Colors.grey[900],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selecionado ? Colors.amber : Colors.grey.shade700,
                    width: selecionado ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      selecionado ? Icons.check_circle : Icons.circle_outlined,
                      color: selecionado ? Colors.amber : Colors.white70,
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text(servico.nome)),
                    Text('R\$ ${servico.preco.toStringAsFixed(2)}'),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: _selecionarData,
            icon: const Icon(Icons.calendar_today),
            label: Text(
              'Data: ${_dataSelecionada.day.toString().padLeft(2, '0')}/'
              '${_dataSelecionada.month.toString().padLeft(2, '0')}/'
              '${_dataSelecionada.year}',
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Horários',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          Wrap(
            spacing: 8,
            children: _horarios.map((horario) {
              final ocupado = _horarioOcupado(horario);
              final passou = _horarioJaPassou(horario);
              return ChoiceChip(
                label: Text(horario),
                selected: _horarioSelecionado == horario,
                onSelected: ocupado || passou
                    ? null
                    : (_) => setState(() => _horarioSelecionado = horario),
              );
            }).toList(),
          ),
          const SizedBox(height: 30),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _salvar,
              icon: const Icon(Icons.save),
              label: const Text('Salvar agendamento'),
            ),
          ),
        ],
      ),
    );
  }
}
