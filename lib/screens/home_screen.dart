import 'package:flutter/material.dart';

import '../widgets/brutal_widgets.dart';
import 'history_screen.dart';
import 'setup_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _openAbout(BuildContext context) => showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog(
      insetPadding: const EdgeInsets.all(18),
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(),
      child: BrutalBox(
        padding: EdgeInsets.zero,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                color: signalYellow,
                padding: const EdgeInsets.all(18),
                child: const Text(
                  'SOBRE O PRANCHETA',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    const Text(
                      'Uma experiência de estratégia futebolística que transforma atributos, formações e posicionamentos em partidas rápidas, probabilidades e decisões visuais.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      color: ink,
                      child: const Text(
                        'Todos os direitos da ideia e do desenvolvimento pertencem ao Desenvolvedor Eduardo Schmidt Longo.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          height: 1.4,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    BrutalButton(
                      label: 'ENTENDI',
                      onPressed: () => Navigator.pop(dialogContext),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: paper,
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(child: AppBrand()),
                    IconButton(
                      tooltip: 'Sobre',
                      onPressed: () => _openAbout(context),
                      icon: const Icon(Icons.info_outline),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: ink, width: 3),
                        shape: const RoundedRectangleBorder(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Container(
                  decoration: const BoxDecoration(
                    color: ink,
                    boxShadow: [
                      BoxShadow(color: signalBlue, offset: Offset(8, 8)),
                    ],
                  ),
                  padding: const EdgeInsets.fromLTRB(18, 24, 18, 22),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'A PARTIDA COMEÇA ANTES DO APITO.',
                        style: TextStyle(
                          color: signalYellow,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                        ),
                      ),
                      SizedBox(height: 10),
                      Text(
                        'ESTRATÉGIA\nEM MOVIMENTO.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 38,
                          height: .9,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -2,
                        ),
                      ),
                      SizedBox(height: 15),
                      Text(
                        'Monte os times. Ajuste cada atributo. Simule até 100 cenários e transforme futebol em probabilidades.',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          height: 1.45,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),
                BrutalButton(
                  label: 'NOVA SIMULAÇÃO',
                  icon: Icons.sports_soccer,
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const SetupScreen(),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                BrutalButton(
                  label: 'PARTIDAS SALVAS',
                  icon: Icons.bookmarks_outlined,
                  color: Colors.white,
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const HistoryScreen(),
                    ),
                  ),
                ),
                const SizedBox(height: 26),
                Row(
                  children: [
                    Expanded(
                      child: _feature(
                        Icons.grid_view,
                        'CAMPO TÁTICO',
                        'Posições e territórios',
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: _feature(
                        Icons.query_stats,
                        'ATÉ 100×',
                        'Probabilidades reais',
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: _feature(
                        Icons.ios_share,
                        'CARD SOCIAL',
                        'Pronto para compartilhar',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 25),
                TextButton.icon(
                  onPressed: () => _openAbout(context),
                  icon: const Icon(Icons.copyright, size: 16),
                  label: const Text('SOBRE E DIREITOS'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _feature(IconData icon, String title, String subtitle) => Container(
    constraints: const BoxConstraints(minHeight: 112),
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: ink, width: 3),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 22),
        const SizedBox(height: 12),
        Text(
          title,
          style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900),
        ),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 8,
            height: 1.2,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}
