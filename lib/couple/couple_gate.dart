import 'package:flutter/material.dart';

import '../core/settings.dart';
import 'cloud.dart';
import 'pairing.dart';

/// Écran d'accès commun aux applis du couple : vérifie que les deux
/// téléphones sont reliés (sinon propose de le faire) et affiche [builder]
/// quand tout est prêt.
class CoupleGate extends StatefulWidget {
  const CoupleGate({super.key, required this.title, required this.settings, required this.builder});

  final String title;
  final AppSettings settings;
  final Widget Function(BuildContext context, CoupleCloud cloud, Person me) builder;

  @override
  State<CoupleGate> createState() => _CoupleGateState();
}

class _CoupleGateState extends State<CoupleGate> {
  CoupleCloud? _cloud;
  Object? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final c = CoupleCloud.configured ? await CoupleCloud.instance() : null;
      if (mounted) setState(() => _cloud = c);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.settings,
      builder: (context, _) {
        final cloud = _cloud;
        final me = widget.settings.me;
        if (cloud != null && me != null && cloud.paired) {
          return widget.builder(context, cloud, me);
        }
        return Scaffold(
          appBar: AppBar(title: Text(widget.title)),
          body: _body(context),
        );
      },
    );
  }

  Widget _body(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final scheme = Theme.of(context).colorScheme;
    return ListView(padding: const EdgeInsets.all(20), children: [
      Icon(Icons.favorite_border, size: 48, color: scheme.primary),
      const SizedBox(height: 8),
      Text('Relier nos deux téléphones', style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
      const SizedBox(height: 8),
      const Text(
        'Cette appli est partagée entre vous deux : il faut d\'abord relier vos téléphones (une seule fois).',
        textAlign: TextAlign.center,
      ),
      if (_error != null) ...[
        const SizedBox(height: 12),
        Text(friendlyCloudError(_error!), textAlign: TextAlign.center, style: TextStyle(color: scheme.error)),
        TextButton(onPressed: _init, child: const Text('Réessayer')),
      ],
      const SizedBox(height: 16),
      PairingPanel(settings: widget.settings, onDone: _init),
    ]);
  }
}
