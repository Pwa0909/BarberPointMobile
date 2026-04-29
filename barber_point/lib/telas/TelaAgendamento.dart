import 'package:flutter/material.dart';

class Service {
  final String nome;
  final double preco;

  Service(this.nome, this.preco);
}

class TelaAgendamento extends StatelessWidget {
  TelaAgendamento({super.key});

  final services = [
    Service('Corte', 25.0),
    Service('Barba', 15.0),
    Service('Corte + Barba', 35.0),
    Service('Sobrancelha', 5.0),
  ];

  final horarios = [
    '08:00', '09:00', '10:00', '11:00',
    '13:00', '14:00', '15:00', '16:00', '17:00'
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Agendamento')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Serviços',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 10),

              ...services.map(
                (s) => ListTile(
                  tileColor: Colors.grey[900],
                  leading: const Icon(
                    Icons.content_cut,
                    color: Colors.amber,
                  ),
                  title: Text(s.nome),
                  trailing: Text(
                    'R\$ ${s.preco.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                'Horários',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 10),

              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: horarios
                    .map(
                      (h) => Chip(
                        label: Text(
                          h,
                          style: const TextStyle(color: Colors.black),
                        ),
                        backgroundColor: Colors.grey,
                      ),
                    )
                    .toList(),
              ),

              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (context) {
                        return AlertDialog(
                          title: const Text('Confirmar Agendamento'),
                          content: const Text(
                              'Deseja realmente confirmar este agendamento?'),
                          actions: [
                            TextButton(
                              onPressed: () {
                                Navigator.pop(context);
                              },
                              child: const Text('Cancelar'),
                            ),
                            ElevatedButton(
                              onPressed: () {
                                Navigator.pop(context);

                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content:
                                        Text('Agendamento confirmado!'),
                                  ),
                                );
                              },
                              child: const Text('Confirmar'),
                            ),
                          ],
                        );
                      },
                    );
                  },
                  child: const Text('Confirmar'),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}