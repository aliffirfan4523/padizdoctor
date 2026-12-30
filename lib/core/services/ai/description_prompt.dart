import '../../utils/disease_info.dart';

/// The guide's facts for one disease, and nothing else, for the model to put
/// in its own words. Chemical advice is left out on purpose: the app only
/// shows it word for word from the guide.
String descriptionPrompt(DiseaseGuide guide) => '''
You help padi farmers. Describe the disease below in 3 or 4 short sentences of plain English: what it is, what to look for and what helps it spread.
Use only these facts. Do not add anything. Do not mention chemicals, sprays or doses.

Disease: ${guide.name}
About: ${guide.description}
Signs: ${guide.symptoms.join(' ')}
Spreads through: ${guide.spread.join(' ')}
''';
