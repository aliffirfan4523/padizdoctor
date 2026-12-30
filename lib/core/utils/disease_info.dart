/// Name and short description for the four diseases the model can detect, so
/// scans saved on the phone don't need the Firestore `Disease` collection.
const _diseases = <String, Map<String, dynamic>>{
  'bacterialleafblight': {
    'disease_name': 'Bacterial Leaf Blight',
    'description': 'A bacterial disease caused by Xanthomonas oryzae pv. '
        'oryzae. Water-soaked streaks often start at leaf tips or margins, '
        'then turn yellow to straw-colored with wavy edges.',
  },
  'riceblast': {
    'disease_name': 'Rice Blast',
    'description': 'A fungal disease caused by Magnaporthe oryzae. Leaf '
        'lesions are commonly spindle or diamond-shaped, with gray to whitish '
        'centers and brown margins.',
  },
  'brownspot': {
    'disease_name': 'Brown Spot',
    'description': 'A fungal disease caused by Cochliobolus miyabeanus. Small '
        'brown spots become round or oval lesions, sometimes with gray '
        'centers or yellow halos.',
  },
  'leafscald': {
    'disease_name': 'Leaf Scald',
    'description': 'A fungal disease caused by Monographella albescens. '
        'Lesions spread from leaf tips or edges and look scalded, often with '
        'alternating light tan and reddish-brown bands.',
  },
};

Map<String, dynamic>? localDiseaseInfo(String? diseaseId) =>
    _diseases[diseaseId?.toLowerCase().replaceAll(RegExp('[_ ]'), '')];
