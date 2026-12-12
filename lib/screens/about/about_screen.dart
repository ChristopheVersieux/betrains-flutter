import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../services/app_services.dart';
import '../../widgets/segmented_tile.dart';
import '../app_shell.dart';

/// About / extras screen (Android: `ExtraFragment` / `fragment_extra.xml`).
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final openUrl = AppScope.of(context).openUrl;

    return Scaffold(
      appBar: AppBar(
        leading: AppDrawerButton.maybeOf(context),
        title: Text(l10n.navAbout),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // Hero
          Card(
            color: scheme.primaryContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.asset(
                      'assets/images/wazalogo.jpg',
                      height: 96,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.train,
                        size: 56,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'BeTrains',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'for Flutter',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),
          Text(
            'Contact',
            style: theme.textTheme.titleSmall?.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),

          Card(
            color: scheme.surfaceContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Christophe Versieux',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Feel free to contact me for feedback or support.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () => openUrl(
                            Uri.parse(
                              'mailto:christophe.versieux+betrains@gmail.com?subject=BeTrains',
                            ),
                          ),
                          icon: const Icon(Icons.email_outlined),
                          label: const Text('Email'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () =>
                              openUrl(Uri.parse('https://wa.me/33622280414')),
                          icon: const Icon(Icons.chat_outlined),
                          label: const Text('WhatsApp'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),
          Text(
            'Credits',
            style: theme.textTheme.titleSmall?.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),

          SegmentedTile(
            position: SegmentPosition.first,
            onTap: () => openUrl(Uri.parse('http://sph1re.fr/')),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 6,
              ),
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  'assets/images/guiard.jpg',
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Icon(Icons.brush),
                ),
              ),
              title: const Text(
                'Sph1re',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text('Graphic & Design'),
              trailing: const Icon(Icons.open_in_new),
            ),
          ),
          SegmentedTile(
            position: SegmentPosition.last,
            onTap: () => openUrl(Uri.parse('http://cookicons.co/')),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 6,
              ),
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  'assets/images/thankcook.jpg',
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Icon(Icons.palette_outlined),
                ),
              ),
              title: const Text(
                'Cookicons',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text('Premium Material Iconography'),
              trailing: const Icon(Icons.open_in_new),
            ),
          ),

          const SizedBox(height: 20),
          Text(
            'Legal',
            style: theme.textTheme.titleSmall?.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),

          SegmentedTile(
            position: SegmentPosition.single,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'All train data provided by iRail.be (https://docs.irail.be/).\n\n'
                'Train icons by MLGTraffic (http://www.mlgtraffic.net/) under '
                'Creative Commons Attribution-NonCommercial-ShareAlike 3.0 License.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
