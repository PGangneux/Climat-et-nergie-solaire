import 'package:flutter/material.dart';

/// Les sections de l'application, dans l'ordre d'affichage de la barre.
enum Section {
  climat('Climat', Icons.thermostat_outlined, Icons.thermostat),
  panneauSolaire('Panneau solaire', Icons.solar_power_outlined, Icons.solar_power),
  rendement('Rendement', Icons.bolt_outlined, Icons.bolt),
  feuxForets('Feux de forêt', Icons.local_fire_department_outlined,
      Icons.local_fire_department);

  final String libelle;
  final IconData icone;
  final IconData iconeSelectionnee;

  const Section(this.libelle, this.icone, this.iconeSelectionnee);
}

/// Barre de navigation du bas (Material 3).
/// À utiliser dans `Scaffold(bottomNavigationBar: ...)`.
class BarreNavigation extends StatelessWidget {
  final Section sectionActive;
  final ValueChanged<Section> onSectionChoisie;

  const BarreNavigation({
    super.key,
    required this.sectionActive,
    required this.onSectionChoisie,
  });

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: sectionActive.index,
      onDestinationSelected: (index) => onSectionChoisie(Section.values[index]),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      destinations: [
        for (final section in Section.values)
          NavigationDestination(
            icon: Icon(section.icone),
            selectedIcon: Icon(section.iconeSelectionnee),
            label: section.libelle,
            tooltip: section.libelle,
          ),
      ],
    );
  }
}

/// Page temporaire pour les sections pas encore développées.
class PageEnConstruction extends StatelessWidget {
  final Section section;

  const PageEnConstruction({super.key, required this.section});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(section.iconeSelectionnee, size: 48),
          const SizedBox(height: 12),
          Text(
            '${section.libelle} : bientôt disponible',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
    );
  }
}