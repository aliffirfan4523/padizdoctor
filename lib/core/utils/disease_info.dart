import '../l10n/tr.dart';
import 'disease_info_ms.dart';

/// Built-in guide for one disease, in plain words. The text comes from the
/// project's own knowledge base (`knowledge_base/*.txt` in the backend).
class DiseaseGuide {
  final String id, name, look, description, chemical, source;
  final List<String> symptoms, spread, care;

  /// Diseases that look similar: the id, and how to tell it apart.
  final Map<String, String> confusedWith;
  const DiseaseGuide({
    required this.id,
    required this.name,
    required this.look,
    required this.description,
    required this.symptoms,
    required this.spread,
    required this.care,
    required this.chemical,
    required this.confusedWith,
    required this.source,
  });

  /// The result screen and the reports split this into its two sections.
  String get treatmentText => 'Organic: ${care.join(' ')}\nChemical: $chemical';
}

/// The guides in the app's language.
List<DiseaseGuide> get diseaseGuides =>
    appLanguage == AppLanguage.ms ? diseaseGuidesMs : diseaseGuidesEn;

const diseaseGuidesEn = <DiseaseGuide>[
  DiseaseGuide(
    id: 'rice_blast',
    name: 'Rice Blast',
    look: 'Long marks, pointed at both ends',
    description: 'A fungus, also called leaf blast, collar blast or neck '
        'blast. It can attack padi from seedling to grain filling.',
    symptoms: [
      'Starts as small white or grey-green spots with a dark border.',
      'Grows into long, pointed marks with a pale centre and a brown edge.',
      'Marks can join up and dry out the whole leaf.',
      'It can also attack the neck of the panicle, the stalk just under the '
          'grain head. The grain then comes out empty or broken.',
    ],
    spread: [
      'Wind and rain splash.',
      'Leaves that stay wet, cool nights and dew.',
      'Dry soil and too much nitrogen.',
    ],
    care: [
      'Hold back on extra nitrogen and split it across the season.',
      'Keep the water steady.',
      'Use clean seed and a resistant variety next season.',
    ],
    chemical: 'Consider a registered fungicide when the risk is high or the '
        'disease has just started. Follow the label and ask your agriculture '
        'office which one to use.',
    confusedWith: {
      'brown_spot': 'Rounder marks, often with a yellow edge.',
      'leaf_scald': 'Bands from the leaf tip, not separate marks.',
    },
    source: 'IRRI Rice Knowledge Bank, UC IPM',
  ),
  DiseaseGuide(
    id: 'brown_spot',
    name: 'Brown Spot',
    look: 'Many small round or oval marks',
    description: 'A fungus that is common on stressed padi, in poor soil or '
        'fields short of water. It can appear at any stage.',
    symptoms: [
      'Starts as small brown or purple-brown spots.',
      'Grows into round or oval marks, some with a grey centre or yellow '
          'edge.',
      'Many spots can join up and kill parts of the leaf.',
      'On grain, it leaves brown spots and lowers quality.',
    ],
    spread: [
      'Infected seed, straw and weeds.',
      'Spores carried in the air.',
      'Poor soil, poor drainage and lack of water.',
    ],
    care: [
      'Test the soil and correct what it lacks, especially potassium and '
          'silicon.',
      'Improve watering and drainage.',
      'Clear infected straw and grassy weeds.',
      'Use clean seed, and do not save seed from a badly infected crop.',
    ],
    chemical: 'Registered seed treatments or field sprays may be used when '
        'disease pressure is high. Follow the label and local advice.',
    confusedWith: {'rice_blast': 'Longer marks, pointed at both ends.'},
    source: 'CABI Plantwise, IRRI, EPPO',
  ),
  DiseaseGuide(
    id: 'bacterial_leaf_blight',
    name: 'Bacterial Leaf Blight',
    look: 'Pale stripe with a wavy edge',
    description: 'A bacterium, also called BLB or kresek. The earlier it '
        'starts, the more harvest you can lose.',
    symptoms: [
      'Water-soaked streaks start at the leaf tip, the edge or a wound.',
      'They grow along the leaf and turn yellow, straw-coloured or '
          'grey-white, with a wavy edge.',
      'Milky drops can appear on young marks on humid mornings.',
      'Seedlings can wilt, roll up and die.',
    ],
    spread: [
      'Strong wind and heavy rain.',
      'Flood and irrigation water from infected plants.',
      'Wounds on the leaf, and too much nitrogen.',
    ],
    care: [
      'Avoid too much nitrogen.',
      'Keep the field well drained.',
      'Clear weeds, volunteer seedlings and infected straw and stubble.',
      'Stay out of the field while leaves are wet, so you do not wound them.',
      'Plant a resistant variety next season.',
    ],
    chemical: 'Sprays rarely cure this disease. Follow your agriculture '
        'office and use registered products only, as the label says.',
    confusedWith: {
      'leaf_scald': 'Bands from the leaf tip, not separate marks.',
    },
    source: 'IRRI Rice Knowledge Bank, Britannica',
  ),
  DiseaseGuide(
    id: 'leaf_scald',
    name: 'Leaf Scald',
    look: 'Light and dark bands from the tip',
    description: 'A fungus that dries out large parts of older leaves, mostly '
        'late in the season.',
    symptoms: [
      'Grey-green, water-soaked patches start at the leaf tip or edge.',
      'They spread into light tan and red-brown bands.',
      'The growing edge can look yellow or gold.',
      'The dead part dries to a straw colour.',
    ],
    spread: [
      'Wet weather and splashing water.',
      'Plants set close together, and too much nitrogen.',
      'Infected seed and stubble.',
    ],
    care: [
      'Avoid too much nitrogen.',
      'Give plants more space next season.',
      'Remove weeds in and around the field.',
      'Plow under stubble where recommended.',
      'Start next season with certified clean seed. Little can be done once '
          'it has spread.',
    ],
    chemical: 'Registered seed treatments or leaf sprays may help in some '
        'fields. Follow the label and local advice.',
    confusedWith: {
      'bacterial_leaf_blight':
          'A fresh cut leaf held in clear water lets out a milky stream.',
      'rice_blast': 'Longer marks, pointed at both ends.',
    },
    source: 'RRDI Sri Lanka, Plantix, IRRI',
  ),
];

String _key(String id) => id.toLowerCase().replaceAll(RegExp('[_ ]'), '');

DiseaseGuide? diseaseGuide(String? diseaseId) {
  if (diseaseId == null) return null;
  for (final guide in diseaseGuides) {
    if (_key(guide.id) == _key(diseaseId)) return guide;
  }
  return null;
}

/// The same fields as a document in the Firestore `Disease` collection.
Map<String, dynamic>? localDiseaseInfo(String? diseaseId) {
  final guide = diseaseGuide(diseaseId);
  return guide == null
      ? null
      : {'disease_name': guide.name, 'description': guide.description};
}
