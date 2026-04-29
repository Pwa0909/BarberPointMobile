import 'package:flutter/material.dart';
import 'package:barber_point/telas/TelaAgendamento.dart';
import 'package:barber_point/telas/TelaHorarios.dart';

class TelaHome extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Início')),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            menu(context, 'Agendar horário', Icons.calendar_today, TelaAgendamento()),
            SizedBox(height: 15),
            menu(context, 'Meus horários', Icons.access_time,TelaHorarios()),
          ],
        ),
      ),
    );
  }

  Widget menu(BuildContext context, String title, IconData icon, Widget page) {
    return GestureDetector(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => page));
      },
      child: Container(
        padding: EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.grey[900],
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.amber),
            SizedBox(width: 15),
            Text(title),
            Spacer(),
            Icon(Icons.arrow_forward_ios, size: 16)
          ],
        ),
      ),
    );
  }
}