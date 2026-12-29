/// Patterned story background templates ("Template Eksklusif").
///
/// Centralized metadata makes it straightforward to toggle free vs. premium
/// status or sync template keys with the backend API later.
enum PatternTemplate {
  polkadot,
  stripes,
  clouds,
  gingham,
  stars,
  confetti,
  pastelRainbow,
  gridPaper,
  waves,
}

class PatternTemplateMeta {
  final PatternTemplate template;
  final String name;
  final bool isPremium;
  final String apiKey;
  final bool isDarkBackground;

  const PatternTemplateMeta({
    required this.template,
    required this.name,
    required this.isPremium,
    required this.apiKey,
    this.isDarkBackground = false,
  });
}

/// Ordered list of all 9 exclusive pattern templates shown in the 3x3 grid.
const List<PatternTemplateMeta> kPatternTemplates = [
  PatternTemplateMeta(
    template: PatternTemplate.polkadot,
    name: 'Polkadot',
    isPremium: false,
    apiKey: 'polkadot',
  ),
  PatternTemplateMeta(
    template: PatternTemplate.stripes,
    name: 'Garis-garis',
    isPremium: false,
    apiKey: 'stripes',
  ),
  PatternTemplateMeta(
    template: PatternTemplate.clouds,
    name: 'Awan',
    isPremium: false,
    apiKey: 'clouds',
  ),
  PatternTemplateMeta(
    template: PatternTemplate.gingham,
    name: 'Gingham',
    isPremium: true,
    apiKey: 'gingham',
  ),
  PatternTemplateMeta(
    template: PatternTemplate.stars,
    name: 'Bintang',
    isPremium: true,
    apiKey: 'stars',
    isDarkBackground: true,
  ),
  PatternTemplateMeta(
    template: PatternTemplate.confetti,
    name: 'Konfeti',
    isPremium: true,
    apiKey: 'confetti',
  ),
  PatternTemplateMeta(
    template: PatternTemplate.pastelRainbow,
    name: 'Pelangi pastel',
    isPremium: true,
    apiKey: 'pastelRainbow',
  ),
  PatternTemplateMeta(
    template: PatternTemplate.gridPaper,
    name: 'Kertas bergrid',
    isPremium: true,
    apiKey: 'gridPaper',
  ),
  PatternTemplateMeta(
    template: PatternTemplate.waves,
    name: 'Gelombang',
    isPremium: true,
    apiKey: 'waves',
  ),
];

PatternTemplateMeta patternTemplateMeta(PatternTemplate template) {
  for (final meta in kPatternTemplates) {
    if (meta.template == template) return meta;
  }
  return kPatternTemplates.first;
}

String patternTemplateToApi(PatternTemplate template) {
  return patternTemplateMeta(template).apiKey;
}

PatternTemplate? patternTemplateFromApi(String? value) {
  if (value == null) return null;
  final normalized = value.trim().toLowerCase();
  if (normalized.isEmpty) return null;
  for (final meta in kPatternTemplates) {
    if (meta.apiKey.toLowerCase() == normalized ||
        meta.template.name.toLowerCase() == normalized) {
      return meta.template;
    }
  }
  return null;
}
