/// Short pages about growing padi, built into the app so they work without
/// internet. The text is written for this app from the facts in the listed
/// sources; it is not copied from them.
///
/// Pages hold no chemical product names and no doses, because the AI reads
/// them. The four diseases the scan knows come from [diseaseGuides], without
/// their chemical advice.
library;

import '../l10n/tr.dart';
import 'disease_info.dart';
import 'disease_info_ms.dart';
import 'padi_library_ms.dart';

class LibraryPage {
  final String id, title, topic, body;

  /// Other words people ask with, in English and Malay. Lower case.
  final List<String> keywords;

  /// Name of each source and, where there is one, its address.
  final List<(String, String?)> sources;

  /// Set for the diseases the scan knows, which have their own guide page.
  final DiseaseGuide? guide;

  const LibraryPage(
      {required this.id,
      required this.title,
      required this.topic,
      required this.body,
      required this.keywords,
      required this.sources,
      this.guide});
}

const _diseaseWords = {
  'rice_blast': ['blast', 'neck blast', 'karah'],
  'brown_spot': ['bintik perang'],
  'bacterial_leaf_blight': ['blb', 'blight', 'kresek', 'hawar daun'],
  'leaf_scald': ['scald'],
};

/// The library in the app's language.
List<LibraryPage> get padiLibrary => libraryIn(appLanguage);

final _libraries = <AppLanguage, List<LibraryPage>>{};

List<LibraryPage> libraryIn(AppLanguage language) =>
    _libraries[language] ??= List.unmodifiable(
        language == AppLanguage.ms ? _malayPages() : _englishPages());

List<LibraryPage> _englishPages() => [
      for (final guide in diseaseGuidesEn) _diseasePage(guide, 'Signs',
          'Spreads through', 'What to do'),
      ..._pages,
    ];

List<LibraryPage> _malayPages() => [
      for (final guide in diseaseGuidesMs) _diseasePage(guide, 'Tanda',
          'Merebak melalui', 'Apa perlu dibuat'),
      for (final page in _pages)
        LibraryPage(
            id: page.id,
            title: padiPagesMs[page.id]!.$1,
            topic: page.topic,
            body: padiPagesMs[page.id]!.$2,
            keywords: [...padiPagesMs[page.id]!.$3, ...page.keywords],
            sources: page.sources),
    ];

LibraryPage _diseasePage(
        DiseaseGuide guide, String signs, String spread, String care) =>
    LibraryPage(
        id: guide.id,
        title: guide.name,
        topic: 'Diseases',
        body: '${guide.description} '
            '$signs: ${guide.symptoms.join(' ')} '
            '$spread: ${guide.spread.join(' ')} '
            '$care: ${guide.care.join(' ')}',
        keywords: _diseaseWords[guide.id]!,
        sources: [(guide.source, null)],
        guide: guide);

const _irri = 'IRRI Rice Knowledge Bank';
const _irriFacts = 'http://www.knowledgebank.irri.org/training/fact-sheets';
const _irriSteps = 'http://www.knowledgebank.irri.org/step-by-step-production';
const _pestNet = 'Pacific Pests, Pathogens and Weeds';
const _lucid = 'https://apps.lucidcentral.org';

const _pages = <LibraryPage>[
  // Pests
  LibraryPage(
    id: 'brown_planthopper',
    title: 'Brown planthopper',
    topic: 'Pests',
    body: 'A small brown insect, about 4 mm, that sucks sap low down on the '
        'plant. Check the shaded base of the hills. Plants turn yellow, then '
        'brown and dry in patches, called hopperburn. It matters most from '
        'tillering to flowering.\n\n'
        'What helps: plant tolerant varieties at about the same time as your '
        'neighbours, split the nitrogen, and drain the field for 3 to 4 days '
        'when the attack is starting. Spiders, ladybirds and dragonflies eat '
        'it. Spraying broad insecticides kills them and can make the outbreak '
        'worse, so ask your agriculture office before spraying.',
    keywords: ['planthopper', 'bph', 'hopperburn', 'bena perang', 'bena'],
    sources: [
      (
        _pestNet,
        '$_lucid/ppp_v9/text/web_full/entities/rice_brown_planthopper_064.htm'
      )
    ],
  ),
  LibraryPage(
    id: 'stem_borer',
    title: 'Stem borer',
    topic: 'Pests',
    body: 'The caterpillars of several moths bore into the stem. Before '
        'flowering the middle shoot dies and pulls out easily (deadheart). '
        'After flowering the panicle stands white and empty (whitehead). Look '
        'for small holes and droppings, and split the stem to find the larva. '
        'Rats and neck blast can look similar.\n\n'
        'What helps: plant with your neighbours, pick off egg masses in the '
        'nursery, cut the leaf tips before transplanting, raise the water '
        'now and then to drown eggs, split the nitrogen, and after harvest '
        'cut the stubble low, plough and flood.',
    keywords: [
      'borer',
      'deadheart',
      'whitehead',
      'moth',
      'caterpillar',
      'ulat batang',
      'empty panicle'
    ],
    sources: [(_irri, '$_irriFacts/pest-management/insects/item/stem-borer')],
  ),
  LibraryPage(
    id: 'rice_seed_bug',
    title: 'Rice seed bug',
    topic: 'Pests',
    body: 'A long, narrow brown bug, about 15 mm, that smells bad when '
        'disturbed. From flowering to the dough stage it sucks the soft '
        'grains, which become small, shrivelled, discoloured or empty. Check '
        'in the early morning or late afternoon.\n\n'
        'What helps: clear weeds in and around the field before planting, and '
        'plant at the same time as your neighbours so the bugs cannot move '
        'from field to field. A sweep net works on small plots. If you find '
        'more than about 10 bugs in 20 hills, ask your agriculture office '
        'about treatment.',
    keywords: [
      'seed bug',
      'bug',
      'stink',
      'kesing',
      'pianggang',
      'empty grain'
    ],
    sources: [(_pestNet, '$_lucid/ppp_v9/pdf/web_full/rice_seed_bug_299.pdf')],
  ),
  LibraryPage(
    id: 'leaf_folder',
    title: 'Leaf folder',
    topic: 'Pests',
    body: 'A green caterpillar that ties the leaf edges together with silk and '
        'feeds inside the roll. It leaves whitish stripes, and a badly hit '
        'field can look scorched.\n\n'
        'What helps: the crop usually recovers from damage in the first 40 '
        'days, so do not spray early. Remove weeds on the bunds, do not use '
        'too much nitrogen, and plough or flood the stubble after harvest. '
        'Many natural enemies attack it.',
    keywords: [
      'folded leaves',
      'rolled leaf',
      'leafroller',
      'caterpillar',
      'ulat gulung daun',
      'ulat lipat daun'
    ],
    sources: [
      (_pestNet, '$_lucid/ppp/text/web_full/entities/rice_leaf_folder_414.htm')
    ],
  ),
  LibraryPage(
    id: 'golden_apple_snail',
    title: 'Golden apple snail',
    topic: 'Pests',
    body: 'A large snail with bright pink egg clusters above the water. It '
        'cuts young seedlings just above the soil. Direct-seeded fields suffer '
        'most.\n\n'
        'What helps: lower the water to 1 or 2 cm while the plants are young, '
        'collect snails and eggs by hand, put stakes in the field so they lay '
        'eggs where you can collect them, and dig shallow canals along the '
        'edges to gather them. Transplanting 3 to 4 week old seedlings loses '
        'fewer plants than direct seeding. Ducks can help once seedlings are '
        'about 4 weeks old.',
    keywords: [
      'snail',
      'siput',
      'siput gondang',
      'pink eggs',
      'missing seedlings'
    ],
    sources: [
      (
        _pestNet,
        '$_lucid/ppp/text/web_full/entities/golden_apple_snail_441.htm'
      )
    ],
  ),
  LibraryPage(
    id: 'rats',
    title: 'Rats',
    topic: 'Pests',
    body: 'Rats feed at night. Tillers cut near the base at a slant, missing '
        'seedlings, chewed grain, burrows and runways on the bunds are the '
        'signs.\n\n'
        'What helps: work together with neighbours, plant within 2 weeks of '
        'each other, and start trapping before the rats breed, early in the '
        'season. Keep bunds narrow (under 30 cm), fill holes, clear weeds and '
        'clean up spilled grain. Where rats are a yearly problem, a trap '
        'barrier system helps: a small plot planted 2 to 3 weeks early, fenced '
        'with traps in the fence. Use only registered baits, away from '
        'children and animals.',
    keywords: ['rat', 'rodent', 'tikus', 'burrow'],
    sources: [
      (
        'IRRI Rodent management',
        'http://rodent-management.irri.org/home/managing-rats-2'
      ),
      (
        'Plantwise',
        'https://blog.plantwise.org/2023/05/02/integrated-rodent-management-rice-production/'
      ),
    ],
  ),

  // Diseases the scan does not know
  LibraryPage(
    id: 'tungro',
    title: 'Tungro and green leafhopper',
    topic: 'Diseases',
    body: 'Tungro is a virus disease carried by the green leafhopper. Young '
        'leaves look mottled, older leaves turn yellow to orange-yellow, and '
        'plants are stunted. Sick plants appear in spots first, then spread. '
        'The scan in this app cannot detect it.\n\n'
        'What helps: there is no cure for a sick plant. Plant resistant '
        'varieties, plant together with neighbours, leave a rice-free break of '
        'about a month where it was bad, keep nurseries away from infected '
        'fields, avoid too much nitrogen, remove grassy weeds and plough under '
        'badly hit crops. Tell your agriculture office.',
    keywords: [
      'virus',
      'leafhopper',
      'penyakit merah',
      'yellow orange leaves',
      'stunted'
    ],
    sources: [
      (
        'PhilRice',
        'https://www.philrice.gov.ph/wp-content/uploads/2023/02/Major-diseases-of-the-rice-plant-in-the-Philippines.pdf'
      ),
      (_pestNet, '$_lucid/ppp_v9/pdf/web_full/rice_green_leafhopper_417.pdf'),
    ],
  ),
  LibraryPage(
    id: 'sheath_blight',
    title: 'Sheath blight',
    topic: 'Diseases',
    body: 'A fungus that starts near the water line as oval grey-green spots '
        'on the leaf sheath. They become grey-white with brown edges and climb '
        'up to the leaves as banded patches. The scan in this app cannot '
        'detect it.\n\n'
        'What helps: do not plant too densely, avoid too much nitrogen, drain '
        'the field for a few days at maximum tillering, and plough under '
        'stubble and weeds after harvest. Ask your agriculture office if it '
        'keeps spreading.',
    keywords: ['sheath', 'hawar seludang', 'water line'],
    sources: [
      (
        'PhilRice',
        'https://www.philrice.gov.ph/wp-content/uploads/2023/02/Major-diseases-of-the-rice-plant-in-the-Philippines.pdf'
      )
    ],
  ),
  LibraryPage(
    id: 'leaf_streak',
    title: 'Bacterial leaf streak',
    topic: 'Diseases',
    body: 'A bacterium that makes narrow, dark, water-soaked streaks between '
        'the leaf veins. They turn yellow to brown, sometimes with amber '
        'drops. Its marks have straight edges, while bacterial leaf blight has '
        'wavy edges. The scan in this app cannot detect it.\n\n'
        'It survives in old straw, spreads in water, rain and seed, and gets '
        'in through wounds, including insect damage. Use clean seed, clear '
        'infected straw and ask your agriculture office.',
    keywords: ['streak', 'streaks between veins'],
    sources: [
      (
        'Oregon State University',
        'https://bpp.oregonstate.edu/sites/agscid7/files/bpp/attachments/bacterial-leaf-streak-of-rice.pdf'
      )
    ],
  ),
  LibraryPage(
    id: 'false_smut',
    title: 'False smut',
    topic: 'Diseases',
    body: 'A fungus that turns some grains into velvety balls, more than twice '
        'the size of a grain, orange at first and later greenish black. Usually '
        'only a few grains on a panicle are hit. Warm, humid, cloudy weather '
        'at flowering favours it.\n\n'
        'What helps: use certified seed, remove the balls early before they '
        'release spores, keep nitrogen moderate, and after harvest remove or '
        'plough in the straw and stubble.',
    keywords: ['smut', 'balls on grain', 'orange balls', 'black balls'],
    sources: [
      (_pestNet, '$_lucid/ppp/text/web_full/entities/rice_false_smut_428.htm')
    ],
  ),
  LibraryPage(
    id: 'stem_rot',
    title: 'Stem rot',
    topic: 'Diseases',
    body: 'A fungus that starts as black spots on the leaf sheath near the '
        'water, then rots the stem. Plants fall over and grains are chalky or '
        'empty. Too much nitrogen and too little potassium make it worse.\n\n'
        'What helps: balance nitrogen and potassium, drain the field now and '
        'then, and plough in straw and stubble after harvest.',
    keywords: ['lodging', 'stem falls', 'rotting stem', 'reput batang'],
    sources: [(_pestNet, '$_lucid/ppp_v9/pdf/web_full/rice_stem_rot_430.pdf')],
  ),

  // Fertiliser and soil
  LibraryPage(
    id: 'nitrogen',
    title: 'Nitrogen fertiliser timing',
    topic: 'Fertiliser and soil',
    body: 'Too little nitrogen: older leaves turn pale yellow-green and there '
        'are few tillers. Too much: more pests and diseases.\n\n'
        'Give nitrogen in split doses, not all at once. A leaf colour chart '
        'helps you decide: from about 14 days after transplanting until just '
        'after panicle initiation, every 7 to 10 days, hold the youngest fully '
        'open leaf of 10 plants against the chart, in your own shade. If the '
        'average is paler than the level advised for your variety, top-dress. '
        'Your agriculture office can give the amounts for your soil.',
    keywords: [
      'nitrogen',
      'urea',
      'fertiliser',
      'fertilizer',
      'baja',
      'leaf colour chart',
      'pale leaves',
      'yellow leaves',
      'top dressing'
    ],
    sources: [(_irri, '$_irriSteps/growth/soil-fertility/leaf-color-chart')],
  ),
  LibraryPage(
    id: 'phosphorus_potassium',
    title: 'Phosphorus and potassium shortage',
    topic: 'Fertiliser and soil',
    body: 'Too little phosphorus: plants are stunted and dark green, with '
        'upright leaves, thin stems and few tillers.\n\n'
        'Too little potassium: tips and edges of older leaves turn '
        'yellow-brown or get dark brown dead spots, and upper leaves are short '
        'and droop.\n\n'
        'A soil test shows what is missing. Add the missing nutrient as your '
        'agriculture office advises.',
    keywords: [
      'phosphorus',
      'potassium',
      'deficiency',
      'fertiliser',
      'fertilizer',
      'baja',
      'brown leaf edges',
      'soil test'
    ],
    sources: [
      (
        'Kerala Department of Agriculture',
        'https://keralaagriculture.gov.in/wp-content/uploads/2021/04/Nutrient-Deficiency-in-Rice.pdf'
      )
    ],
  ),
  LibraryPage(
    id: 'zinc_iron',
    title: 'Zinc shortage and iron toxicity',
    topic: 'Fertiliser and soil',
    body: 'Too little zinc: dusty brown spots on the upper leaves of stunted '
        'plants, often 2 to 4 weeks after transplanting, with patchy growth.\n\n'
        'Too much iron, common in flooded acid soils: leaves turn brown or '
        'bronze and roots are weak. What helps: balanced fertiliser, '
        'especially potassium, liming acid soil, tolerant varieties, and '
        'draining the field around mid-tillering.',
    keywords: ['zinc', 'iron', 'bronzing', 'bronze leaves', 'rusty water'],
    sources: [
      (
        'Kerala Department of Agriculture',
        'https://keralaagriculture.gov.in/wp-content/uploads/2021/04/Nutrient-Deficiency-in-Rice.pdf'
      ),
      (
        'Plantix',
        'https://plantix.net/en/library/plant-diseases/900010/iron-toxicity-in-rice/'
      ),
    ],
  ),
  LibraryPage(
    id: 'acid_soil',
    title: 'Acid soil',
    topic: 'Fertiliser and soil',
    body: 'Some padi soils in Malaysia, mostly on coastal plains, are very '
        'acid. They hold too much aluminium and iron and too little '
        'phosphorus, so yields are low.\n\n'
        'Liming, usually with ground magnesium limestone, corrects this. Test '
        'the soil first and ask your agriculture office how much to use.',
    keywords: [
      'acid',
      'ph',
      'lime',
      'gml',
      'limestone',
      'tanah berasid',
      'kapur',
      'soil'
    ],
    sources: [
      (
        'Frontiers in Sustainable Food Systems, 2023',
        'https://www.frontiersin.org/journals/sustainable-food-systems/articles/10.3389/fsufs.2023.1093605/full'
      )
    ],
  ),

  // Water and weeds
  LibraryPage(
    id: 'water',
    title: 'Water saving: wet and dry',
    topic: 'Water and weeds',
    body: 'Alternate wetting and drying saves water without losing yield. '
        'Start 1 to 2 weeks after transplanting, or 2 to 3 weeks later if '
        'there are many weeds. Sink a tube with holes 15 cm into the soil. '
        'When the water inside drops to 15 cm below the surface, flood again '
        'to about 5 cm.\n\n'
        'Keep the field flooded from one week before to one week after '
        'flowering.',
    keywords: [
      'water',
      'irrigation',
      'flood',
      'drain',
      'awd',
      'dry',
      'air',
      'pengairan'
    ],
    sources: [
      (
        _irri,
        '$_irriFacts/water-management/saving-water-alternate-wetting-drying-awd'
      )
    ],
  ),
  LibraryPage(
    id: 'weedy_rice',
    title: 'Weedy rice (padi angin)',
    topic: 'Water and weeds',
    body: 'Weedy rice looks much like the crop, sheds its grain early and '
        'mainly spreads in dirty seed. Left alone it can take up to 70% of the '
        'harvest.\n\n'
        'What helps: use certified clean seed, stop it early before it sets '
        'seed, clean machines that come from other fields, and prepare the '
        'land well. MARDI has a wet direct seeding method, ClearWR, made to '
        'reduce it over two seasons. Ask your agriculture office about it.',
    keywords: ['padi angin', 'weedy rice', 'red rice', 'weed', 'clearwr'],
    sources: [
      (
        'MARDI, reported by Bernama',
        'https://bernama.com/en/news.php?id=1873578'
      )
    ],
  ),
  LibraryPage(
    id: 'grass_weeds',
    title: 'Grass weeds',
    topic: 'Water and weeds',
    body: 'Barnyard grass (rumput sambau) and Chinese sprangletop (rumput '
        'miang) compete strongly with young padi, most of all in direct-seeded '
        'fields.\n\n'
        'What helps: use clean seed, level the land, keep bunds in good '
        'repair, hold water on the field once the crop is established, and '
        'pull out the grasses that remain before they seed. For herbicides, '
        'ask your agriculture office which are registered now.',
    keywords: ['weed', 'grass', 'barnyard', 'sambau', 'rumput', 'rumpai'],
    sources: [('FAO', 'https://www.fao.org/4/u8955e/u8955e0i.htm')],
  ),

  // Planting
  LibraryPage(
    id: 'land_and_planting',
    title: 'Land preparation and planting',
    topic: 'Planting',
    body: 'Puddle and level the field well. Direct seeding needs more even '
        'land and better water control than transplanting. Use clean, '
        'certified seed.\n\n'
        'Transplanting: move seedlings while young, soon after lifting them, '
        'with 2 to 3 seedlings per hill, shallow, about 20 by 20 cm apart. '
        'Fill gaps within 7 to 10 days.\n\n'
        'Direct wet seeding uses about 60 kg of seed per hectare in the source '
        'used here; local advice may differ.',
    keywords: [
      'transplant',
      'seedling',
      'seed',
      'seed rate',
      'spacing',
      'nursery',
      'planting',
      'level',
      'plough',
      'tanam',
      'semai',
      'benih'
    ],
    sources: [
      (
        'Tamil Nadu Agricultural University',
        'http://www.agritech.tnau.ac.in/expert_system/paddy/cultivationpractices2.html'
      )
    ],
  ),
  LibraryPage(
    id: 'growth_stages',
    title: 'Growth stages and seasons',
    topic: 'Planting',
    body: 'Padi grows in three phases. Vegetative: germination, seedling and '
        'tillering; its length depends on the variety. Reproductive: about 35 '
        'days, from panicle initiation through booting and heading to '
        'flowering. Ripening: about 30 days, from milky grain to mature '
        'grain.\n\n'
        'Malaysia has two seasons a year: the main season, roughly August to '
        'February, and the off season, roughly March to July, which needs '
        'irrigation. Dates differ by area.',
    keywords: [
      'stage',
      'tillering',
      'booting',
      'flowering',
      'ripening',
      'how long',
      'season',
      'musim'
    ],
    sources: [
      (
        'Rice Knowledge Bank, Assam Agricultural University',
        'https://rkbassam.aau.ac.in/uploads/factsheets/pdf/66576da6e47e2.pdf'
      ),
      (
        'Frontiers in Sustainable Food Systems, 2023',
        'https://www.frontiersin.org/journals/sustainable-food-systems/articles/10.3389/fsufs.2023.1093605/full'
      ),
    ],
  ),
  LibraryPage(
    id: 'varieties',
    title: 'Padi varieties in Malaysia',
    topic: 'Planting',
    body: 'Figures from a 2023 review; real results depend on the field.\n'
        'MR219: 105 to 112 days, 6.5 to 10.5 t/ha.\n'
        'MR297 (Siraj): 110 to 115 days, 8.6 to 9.5 t/ha, bred to resist '
        'blast and tungro.\n'
        'MR303 (Sempadan): 104 to 106 days, up to 10 t/ha, for poorer soils.\n'
        'MR253: 100 to 104 days, 5.5 to 6.8 t/ha, for peat and acid soils.\n\n'
        'Resistance can weaken over the years, and newer varieties come out. '
        'Ask your agriculture office which certified seed to use this season.',
    keywords: [
      'variety',
      'varieties',
      'mr219',
      'mr297',
      'mr303',
      'mr253',
      'siraj',
      'sempadan',
      'varieti',
      'benih',
      'yield'
    ],
    sources: [
      (
        'Frontiers in Sustainable Food Systems, 2023',
        'https://www.frontiersin.org/journals/sustainable-food-systems/articles/10.3389/fsufs.2023.1093605/full'
      )
    ],
  ),

  // Harvest
  LibraryPage(
    id: 'harvest',
    title: 'When to harvest',
    topic: 'Harvest and storage',
    body: 'Harvest when 80 to 85% of the grains are straw coloured, usually '
        'about 30 days after flowering, at 20 to 25% grain moisture. Grains '
        'low on the panicle should be hard.\n\n'
        'Thresh within 24 hours and do not leave cut padi in big piles.',
    keywords: ['harvest', 'thresh', 'tuai', 'menuai', 'ripe'],
    sources: [
      (
        'Rice Knowledge Bank, Assam Agricultural University',
        'https://rkbassam.aau.ac.in/harvesting'
      )
    ],
  ),
  LibraryPage(
    id: 'drying_storage',
    title: 'Drying and storing grain',
    topic: 'Harvest and storage',
    body: 'Dry the grain as soon as possible on a clean sheet or floor, in a '
        'layer 3 to 5 cm thick, and turn it at least every 30 minutes. Cover '
        'it from rain.\n\n'
        'Store at 14% moisture or less, and seed at 12% or less, somewhere '
        'cool, dry and clean. Sealed containers are best for seed. Keeping it '
        'as padi (with husk) protects it better than milled rice.',
    keywords: [
      'dry',
      'drying',
      'store',
      'storage',
      'moisture',
      'mould',
      'simpan',
      'jemur'
    ],
    sources: [
      (
        _irri,
        '$_irriFacts/postharvest-management/storage-fact-sheet-category/item/grain-storage-fact-sheet'
      ),
      (
        'Rice Knowledge Bank, Assam Agricultural University',
        'https://rkbassam.aau.ac.in/harvesting'
      ),
    ],
  ),

  // Safety
  LibraryPage(
    id: 'spray_safety',
    title: 'Spraying safely',
    topic: 'Safety',
    body: 'Use only registered products and follow the label. Ask your '
        'agriculture office if you are not sure.\n\n'
        'Wear a mask, goggles, gloves, boots, a hat and long overalls when '
        'mixing and spraying. Do not eat, drink or smoke. Wash afterwards and '
        'wash those clothes separately. Keep chemicals in their own containers, '
        'locked away from children and food. Never reuse empty containers.\n\n'
        'If someone is poisoned, get medical help at once and take the label '
        'with you.',
    keywords: [
      'spray',
      'pesticide',
      'insecticide',
      'fungicide',
      'herbicide',
      'chemical',
      'poison',
      'safety',
      'racun',
      'sembur'
    ],
    sources: [
      (
        _pestNet,
        '$_lucid/ppp_v9/pdf/web_full/pesticide_label__how_to_read_it_288.pdf'
      )
    ],
  ),
];
