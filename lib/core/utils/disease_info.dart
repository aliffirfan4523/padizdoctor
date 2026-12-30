/// Built-in guide for one disease. The text comes from the project's own
/// knowledge base (`knowledge_base/*.txt` in the backend).
class DiseaseGuide {
  final String name, description, source;
  final List<String> symptoms, care, chemical;
  const DiseaseGuide({
    required this.name,
    required this.description,
    required this.symptoms,
    required this.care,
    required this.chemical,
    required this.source,
  });

  /// The result screen splits this into its two treatment sections.
  String get treatmentText =>
      'Organic: ${_bullets(care)}\nChemical: ${_bullets(chemical)}';

  static String _bullets(List<String> lines) =>
      lines.map((line) => '• $line').join('\n');
}

const _guides = <String, DiseaseGuide>{
  'bacterialleafblight': DiseaseGuide(
    name: 'Bacterial Leaf Blight',
    description: 'A bacterial disease caused by Xanthomonas oryzae pv. oryzae.',
    symptoms: [
      'Early seedling infection can cause kresek, where seedlings wilt, roll, turn grayish green, then yellow to straw-colored, and may die.',
      'On older plants, water-soaked streaks often start from leaf tips, leaf margins, or wounded leaf tissue.',
      'Lesions expand lengthwise along the blade and may become yellow-orange, straw-colored, grayish white, or necrotic.',
      'Lesion margins are often wavy instead of perfectly straight.',
      'Milky bacterial ooze can appear on young lesions during humid mornings and later dry into yellowish beads.',
      'Severe cases dry large areas of the leaf, reduce photosynthetic area, and lower grain quality.',
      'A quick field check is to cut a fresh lesion and place it in clear water; bacterial streaming or turbid ooze supports bacterial blight diagnosis.',
    ],
    care: [
      'Plant resistant or tolerant varieties recommended by local agriculture offices.',
      'Use balanced fertilizer and avoid excessive nitrogen.',
      'Maintain good drainage in nurseries and conventionally flooded fields.',
      'Keep fields clean by removing weed hosts, volunteer seedlings, infected straw, ratoons, and stubble.',
      'Plow under or properly dispose of infected residues after harvest.',
      'Allow fallow fields to dry where practical to reduce survival of disease agents in soil and residues.',
      'Avoid field operations that wound plants when leaves are wet.',
    ],
    chemical: [
      'Chemical rescue is usually limited for bacterial diseases; follow local extension guidance and registered product labels only.',
    ],
    source: 'IRRI Rice Knowledge Bank',
  ),
  'riceblast': DiseaseGuide(
    name: 'Rice Blast',
    description: 'A fungal disease caused by Magnaporthe oryzae.',
    symptoms: [
      'Initial leaf blast appears as small white, gray-green, or dark bordered spots.',
      'Older leaf lesions are commonly elliptical, spindle-shaped, or diamond-shaped with gray to whitish centers and brown to reddish-brown margins.',
      'Lesions can enlarge and merge, causing drying and death of whole leaves.',
      'Collar blast infects the junction of the leaf blade and sheath and can kill the attached leaf blade.',
      'Node blast darkens or rots nodes and may weaken stems.',
      'Neck or panicle blast can rot the panicle neck, causing empty grains, incomplete grain filling, or panicles that break or hang.',
    ],
    care: [
      'Plant resistant or tolerant varieties suited to the local area.',
      'Use clean, pathogen-free seed where possible.',
      'Avoid excessive nitrogen and split nitrogen applications according to crop need.',
      'Maintain good water management and avoid prolonged drought stress.',
      'Destroy or plow under infected residues where recommended.',
      'Improve spacing and canopy airflow where dense stands favor long leaf wetness.',
      'Avoid using infected straw as a silicon source or field amendment.',
      'Silicon nutrition can help strengthen rice plants where soils are deficient, but use clean materials.',
    ],
    chemical: [
      'Consider registered fungicides for high-risk fields or early disease development; follow local labels and extension recommendations.',
    ],
    source: 'IRRI Rice Knowledge Bank, UC IPM',
  ),
  'brownspot': DiseaseGuide(
    name: 'Brown Spot',
    description: 'A fungal disease caused by Cochliobolus miyabeanus.',
    symptoms: [
      'The disease can occur at all rice stages and on several plant parts.',
      'Leaf symptoms often begin as small brown, dark brown, or purple-brown spots.',
      'Spots later become round or oval brown lesions and may show gray centers or yellow halos.',
      'Many spots can merge, causing larger necrotic areas and death of parts of the leaf blade.',
      'Seedling blight can occur when infected seed is planted.',
      'Grain infection can cause brown spots, black discoloration, and lower grain quality.',
      'Typical foliar symptoms are often easiest to see from tillering stage onward.',
    ],
    care: [
      'Use healthy, clean seed from reliable sources.',
      'Improve soil fertility based on soil testing, especially potassium and silicon where deficient.',
      'Improve water management to reduce drought stress and poor drainage stress.',
      'Remove infected straw and weed hosts such as Echinochloa species and Leersia hexandra where practical.',
      'Use resistant varieties where available.',
      'Avoid saving seed from heavily infected crops.',
    ],
    chemical: [
      'Treat seed with registered seed treatments or hot water treatment only where locally recommended and technically feasible.',
      'Registered fungicides may be used as seed treatments or field sprays when disease pressure is high; follow local labels and extension advice.',
    ],
    source: 'CABI Plantwise, IRRI Rice Knowledge Bank',
  ),
  'leafscald': DiseaseGuide(
    name: 'Leaf Scald',
    description: 'A fungal disease caused by Monographella albescens.',
    symptoms: [
      'Light or gray-green water-soaked lesions commonly start from leaf tips or leaf edges.',
      'Lesions expand from the tip or margin and can create a scalded or burnt appearance.',
      'Many cases show alternating light tan and darker reddish-brown bands or chevron-like patterns.',
      'The leading edge of active lesions may appear yellow or gold, making affected fields look yellowish.',
      'Edge lesions may look mottled or indistinct rather than sharply bordered.',
      'Affected leaf tissue dries and turns straw-colored.',
      'Panicle infection can discolor florets or hulls from light to dark reddish brown.',
      'Severe panicle infection may cause sterility or abortion of developing kernels.',
    ],
    care: [
      'Use certified seed free from the disease where available.',
      'Plant resistant varieties when available locally.',
      'Avoid excessive nitrogen; use recommended rates or leaf color chart guidance.',
      'Increase transplanting spacing or reduce dense canopy conditions where practical.',
      'Keep silicon nutrition adequate where soils are deficient.',
      'Remove weeds in and around fields.',
      'Plow under rice stubble and remove infected ratoons where recommended.',
      'Manage infected fields with next-season prevention because in-season rescue options are limited.',
    ],
    chemical: [
      'Registered fungicide seed treatments or foliar sprays may reduce disease in some systems; follow local labels and extension advice.',
    ],
    source: 'Sri Lanka RRDI, Plantix, IRRI Rice Knowledge Bank',
  ),
};

DiseaseGuide? diseaseGuide(String? diseaseId) =>
    _guides[diseaseId?.toLowerCase().replaceAll(RegExp('[_ ]'), '')];

/// The same fields as a document in the Firestore `Disease` collection.
Map<String, dynamic>? localDiseaseInfo(String? diseaseId) {
  final guide = diseaseGuide(diseaseId);
  return guide == null
      ? null
      : {'disease_name': guide.name, 'description': guide.description};
}
