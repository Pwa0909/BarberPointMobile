import 'package:flutter/material.dart';

class TelaHorarios extends StatelessWidget {
  const TelaHorarios({super.key});

  final bookings = const [
    {'servico': 'Corte', 'hora': '10:00', 'data': '28/04'},
    {'servico': 'Barba', 'hora': '14:00', 'data': '29/04'},
    {'servico': 'Corte + Barba', 'hora': '16:00', 'data': '30/04'},
    {'servico': 'Sobrancelha', 'hora': '09:00', 'data': '01/05'},
    {'servico': 'Corte', 'hora': '11:30', 'data': '02/05'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Meus horários')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: bookings.length,
        itemBuilder: (context, index) {
          final item = bookings[index];

          return Card(
            color: Colors.grey[900],
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),

              leading: const Icon(
                Icons.content_cut, // ✂️
                color: Colors.amber,
                size: 28,
              ),

              title: Text(
                item['servico']!,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),

              subtitle: Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today, size: 14, color: Colors.grey),
                    const SizedBox(width: 5),
                    Text(item['data']!),

                    const SizedBox(width: 15),

                    const Icon(Icons.access_time, size: 14, color: Colors.grey),
                    const SizedBox(width: 5),
                    Text(item['hora']!),
                  ],
                ),
              ),

              trailing: const Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: Colors.grey,
              ),
            ),
          );
        },
      ),
    );
  }
}