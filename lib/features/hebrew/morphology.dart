/// Plain-English description of an OSHB grammar code such as `HR/Ncfsa`
/// (Hebrew; a preposition joined to a common feminine singular noun in the
/// absolute state). The code is `H` (Hebrew) or `A` (Aramaic), then the parts
/// of the word separated by `/`, the last being the word itself.
///
/// Returns one description for each part. A part that is not understood comes
/// back as its code, so nothing is hidden.
List<String> describeMorph(String morph) {
  if (morph.length < 2) return [morph];
  final aramaic = morph.startsWith('A');
  final parts = morph.substring(1).split('/');
  return [for (final part in parts) _describePart(part, aramaic: aramaic)];
}

String _describePart(String code, {required bool aramaic}) {
  if (code.isEmpty) return code;
  final rest = code.substring(1);
  String at(int i) => i < rest.length ? rest[i] : '';
  final words = <String>[];

  void add(String? text) {
    if (text != null && text.isNotEmpty) words.add(text);
  }

  switch (code[0]) {
    case 'A':
      add('adjective');
      add(_adjectiveType[at(0)]);
      add(_gender[at(1)]);
      add(_number[at(2)]);
      add(_state[at(3)]);
    case 'C':
      add('conjunction');
    case 'D':
      add('adverb');
    case 'N':
      add('noun');
      add(_nounType[at(0)]);
      add(_gender[at(1)]);
      add(_number[at(2)]);
      add(_state[at(3)]);
    case 'P':
      add('pronoun');
      add(_pronounType[at(0)]);
      add(_person[at(1)]);
      add(_gender[at(2)]);
      add(_number[at(3)]);
    case 'R':
      add('preposition');
    case 'S':
      add('suffix');
      add(_suffixType[at(0)]);
      add(_person[at(1)]);
      add(_gender[at(2)]);
      add(_number[at(3)]);
    case 'T':
      add('particle');
      add(_particleType[at(0)]);
    case 'V':
      add('verb');
      add((aramaic ? _aramaicStem : _stem)[at(0)] ?? at(0));
      final aspect = at(1);
      add(_aspect[aspect]);
      if ('rsac'.contains(aspect) && aspect.isNotEmpty) {
        // Participles and infinitives have no person.
        add(_gender[at(2)]);
        add(_number[at(3)]);
        add(_state[at(4)]);
      } else {
        add(_person[at(2)]);
        add(_gender[at(3)]);
        add(_number[at(4)]);
      }
    default:
      return code;
  }
  return words.join(', ');
}

const _gender = {
  'b': 'both genders',
  'c': 'common',
  'f': 'feminine',
  'm': 'masculine',
};
const _number = {'d': 'dual', 'p': 'plural', 's': 'singular'};
const _state = {'a': 'absolute', 'c': 'construct', 'd': 'determined'};
const _person = {
  '1': 'first person',
  '2': 'second person',
  '3': 'third person',
};
const _nounType = {'c': 'common', 'g': 'gentilic', 'p': 'proper name'};
const _adjectiveType = {
  'a': 'adjective',
  'c': 'cardinal number',
  'g': 'gentilic',
  'o': 'ordinal number',
};
const _pronounType = {
  'd': 'demonstrative',
  'f': 'indefinite',
  'i': 'interrogative',
  'p': 'personal',
  'r': 'relative',
};
const _suffixType = {
  'd': 'directional he',
  'h': 'paragogic he',
  'n': 'paragogic nun',
  'p': 'pronominal',
};
const _particleType = {
  'a': 'affirmation',
  'd': 'definite article',
  'e': 'exhortation',
  'i': 'interrogative',
  'j': 'interjection',
  'm': 'demonstrative',
  'n': 'negative',
  'o': 'direct object marker',
  'r': 'relative',
};
const _aspect = {
  'p': 'perfect',
  'q': 'sequential perfect',
  'i': 'imperfect',
  'w': 'sequential imperfect',
  'h': 'cohortative',
  'j': 'jussive',
  'v': 'imperative',
  'r': 'active participle',
  's': 'passive participle',
  'a': 'infinitive absolute',
  'c': 'infinitive construct',
};
const _stem = {
  'q': 'Qal',
  'N': 'Niphal',
  'p': 'Piel',
  'P': 'Pual',
  'h': 'Hiphil',
  'H': 'Hophal',
  't': 'Hithpael',
  'o': 'Polel',
  'O': 'Polal',
  'r': 'Hithpolel',
  'm': 'Poel',
  'M': 'Poal',
  'k': 'Palel',
  'K': 'Pulal',
  'Q': 'Qal passive',
  'l': 'Pilpel',
  'L': 'Polpal',
  'f': 'Hithpalpel',
  'D': 'Nithpael',
  'j': 'Pealal',
  'i': 'Pilel',
  'u': 'Hothpaal',
  'c': 'Tiphil',
  'v': 'Hishtaphel',
  'w': 'Nithpalel',
  'y': 'Nithpoel',
  'z': 'Hithpoel',
};
const _aramaicStem = {
  'q': 'Peal',
  'Q': 'Peil',
  'u': 'Hithpeel',
  'p': 'Pael',
  'P': 'Ithpaal',
  'M': 'Hithpaal',
  'a': 'Aphel',
  'h': 'Haphel',
  's': 'Saphel',
  'e': 'Shaphel',
  'H': 'Hophal',
  'i': 'Ithpeel',
  't': 'Hishtaphel',
  'v': 'Ishtaphel',
  'w': 'Hithaphel',
  'o': 'Polel',
  'z': 'Ithpoal',
  'r': 'Hithpolel',
  'f': 'Hithpalpel',
  'b': 'Nithpael',
  'c': 'Pealal',
  'g': 'Pilpel',
};
