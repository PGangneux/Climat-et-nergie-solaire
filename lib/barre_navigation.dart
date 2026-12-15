import 'package:flutter/material.dart';

/// Les sections de l'application, dans l'ordre d'affichage de la barre.
enum Section {
  climat('Climat', Icons.thermostat_outlined, Icons.thermostat),
  panneauSolaire(
    'Panneau solaire',
    Icons.solar_power_outlined,
    Icons.solar_power,
  ),
  rendement('Rendement', Icons.bolt_outlined, Icons.bolt),
  feuxForets(
    'Feux de forêt',
    Icons.local_fire_department_outlined,
    Icons.local_fire_department,
  );

  final String libelle;
  final IconData icone;
  final IconData iconeSelectionnee;

  const Section(this.libelle, this.icone, this.iconeSelectionnee);
}

/// Barre de navigation du bas.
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
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Divider(height: 1, thickness: 1, color: Colors.grey),
        NavigationBar(
          selectedIndex: sectionActive.index,
          onDestinationSelected: (index) =>
              onSectionChoisie(Section.values[index]),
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
        ),
      ],
    );
  }
}

/// Barre de navigation latérale pour tablette et ordinateur.
class RailNavigation extends StatelessWidget {
  final Section sectionActive;
  final ValueChanged<Section> onSectionChoisie;

  const RailNavigation({
    super.key,
    required this.sectionActive,
    required this.onSectionChoisie,
  });

  @override
  Widget build(BuildContext context) {
    return NavigationRail(
      selectedIndex: sectionActive.index,
      onDestinationSelected: (index) => onSectionChoisie(Section.values[index]),
      labelType: NavigationRailLabelType.all,
      destinations: [
        for (final section in Section.values)
          NavigationRailDestination(
            icon: Icon(section.icone),
            selectedIcon: Icon(section.iconeSelectionnee),
            label: Text(section.libelle),
          ),
      ],
    );
  }
}
