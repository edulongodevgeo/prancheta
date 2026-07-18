import 'package:flutter/material.dart';

import '../data/match_history_repository.dart';
import '../models/saved_match.dart';
import '../widgets/brutal_widgets.dart';
import '../widgets/match_share_card.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _repository = MatchHistoryRepository();
  late Future<List<SavedMatch>> _matches;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() => _matches = _repository.loadAll();

  Future<void> _edit(SavedMatch match) async {
    final title = TextEditingController(text: match.title);
    final notes = TextEditingController(text: match.notes);
    final edited = await showDialog<SavedMatch>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: const RoundedRectangleBorder(
          side: BorderSide(color: ink, width: 3),
        ),
        title: const Text('EDITAR REGISTRO'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: title,
                maxLength: 50,
                decoration: const InputDecoration(
                  labelText: 'Nome da partida',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notes,
                maxLength: 180,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Anotações',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('CANCELAR'),
          ),
          FilledButton(
            onPressed: () {
              final value = title.text.trim();
              if (value.isEmpty) return;
              Navigator.pop(
                dialogContext,
                match.copyWith(title: value, notes: notes.text.trim()),
              );
            },
            child: const Text('SALVAR'),
          ),
        ],
      ),
    );
    title.dispose();
    notes.dispose();
    if (edited == null) return;
    await _repository.save(edited);
    if (!mounted) return;
    setState(_reload);
  }

  Future<void> _delete(SavedMatch match) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: const RoundedRectangleBorder(
          side: BorderSide(color: ink, width: 3),
        ),
        title: const Text('REMOVER PARTIDA?'),
        content: Text(
          '“${match.title}” será apagada apenas deste dispositivo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('CANCELAR'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: signalRed),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('REMOVER'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _repository.delete(match.id);
    final refreshed = await _repository.loadAll();
    if (!mounted) return;
    setState(() => _matches = Future.value(refreshed));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Partida removida do histórico.')),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: paper,
    appBar: AppBar(
      backgroundColor: ink,
      foregroundColor: Colors.white,
      title: const Text(
        'HISTÓRICO',
        style: TextStyle(fontWeight: FontWeight.w900),
      ),
    ),
    body: FutureBuilder<List<SavedMatch>>(
      future: _matches,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final matches = snapshot.data ?? [];
        if (matches.isEmpty) return const _EmptyHistory();
        return ListView.separated(
          padding: const EdgeInsets.all(14),
          itemCount: matches.length,
          separatorBuilder: (_, _) => const SizedBox(height: 14),
          itemBuilder: (context, index) {
            final match = matches[index];
            return _HistoryCard(
              match: match,
              onShare: () => showMatchShareDialog(context, match),
              onEdit: () => _edit(match),
              onDelete: () => _delete(match),
            );
          },
        );
      },
    ),
  );
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.bookmark_border, size: 62),
          const SizedBox(height: 12),
          const Text(
            'NENHUMA PARTIDA SALVA',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 7),
          const Text(
            'Ao terminar uma simulação, salve os cenários que merecem voltar à prancheta.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          BrutalButton(
            label: 'VOLTAR À HOME',
            icon: Icons.arrow_back,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    ),
  );
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.match,
    required this.onShare,
    required this.onEdit,
    required this.onDelete,
  });

  final SavedMatch match;
  final VoidCallback onShare;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  String _rate(double value) => '${value.round()}%';

  @override
  Widget build(BuildContext context) {
    final date = match.createdAt.toLocal();
    final stats = match.stats;
    return BrutalBox(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Container(
            color: ink,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        match.title.toUpperCase(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} • ${match.scores.length} SIMULAÇÕES',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Editar',
                  onPressed: onEdit,
                  color: signalYellow,
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Remover',
                  onPressed: onDelete,
                  color: Colors.white,
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _result(
                        match.yellowTeamName,
                        stats.yellowWins,
                        _rate(match.yellowWinRate),
                        Color(match.yellowTeamColor),
                        Color(match.yellowTeamColor).computeLuminance() > .48
                            ? ink
                            : Colors.white,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _result(
                        'EMPATES',
                        stats.draws,
                        _rate(match.drawRate),
                        Color(match.blueTeamColor).computeLuminance() > .48
                            ? ink
                            : Colors.white,
                        ink,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _result(
                        match.blueTeamName,
                        stats.blueWins,
                        _rate(match.blueWinRate),
                        Color(match.blueTeamColor),
                        Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${match.yellowFormation}  ×  ${match.blueFormation}',
                        style: const TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: onShare,
                      icon: const Icon(Icons.ios_share, size: 16),
                      label: const Text('VER / COMPARTILHAR'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _result(
    String label,
    int value,
    String rate,
    Color color,
    Color foreground,
  ) => Container(
    color: color,
    padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
    child: Column(
      children: [
        Text(
          '$value',
          style: TextStyle(
            color: foreground,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          '$label • $rate',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: foreground,
            fontSize: 7,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    ),
  );
}
