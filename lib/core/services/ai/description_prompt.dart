import '../../utils/disease_info.dart';

/// The guide's facts for one disease, and nothing else, for the model to put
/// in its own words. Chemical advice is left out on purpose: the app only
/// shows it word for word from the guide.
String descriptionPrompt(DiseaseGuide guide) => '''
You help padi farmers. Describe the disease below in short sentences of plain English: what it is, what to look for, then what helps it spread.
Use only these facts. Do not add anything. Do not mention chemicals, sprays or doses.
Keep separate signs in separate sentences, and say which part of the plant each one is on. Do not join a sign on the leaf with a sign on the grain.

Disease: ${guide.name}
About: ${guide.description}
Signs: ${guide.symptoms.join(' ')}
Spreads through: ${guide.spread.join(' ')}
''';
