/// EN/ES text for RUMOR's own UI chrome (titles, labels, buttons, messages).
/// Separate from the gossip content variants, which come from the database.
const Map<String, Map<String, String>> _strings = {
  'confidantes_tooltip': {'en': 'Confidantes', 'es': 'Confidentes'},
  'spill_action': {'en': 'Spill', 'es': 'Suéltalo'},
  'play_narration': {'en': 'Play narration', 'es': 'Reproducir narración'},
  'sponsored': {'en': 'Sponsored', 'es': 'Patrocinado'},
  'no_gossip': {'en': 'No gossip here yet.', 'es': 'Todavía no hay chisme aquí.'},
  'could_not_load_gossip': {
    'en': 'Could not load gossip',
    'es': 'No se pudo cargar el chisme',
  },
  'no_script': {
    'en': 'No script for this language/flavor combination yet.',
    'es': 'Todavía no hay guion para esta combinación de idioma y estilo.',
  },
  'flavor_investigative': {'en': 'Investigative', 'es': 'Investigativo'},
  'flavor_dramatic': {'en': 'Dramatic', 'es': 'Dramático'},
  'flavor_roast': {'en': 'Roast', 'es': 'Sin piedad'},
  'flavor_geek': {'en': 'Geek', 'es': 'Curioso'},
  'spill_title_prefix': {'en': 'Spill —', 'es': 'Suéltalo —'},
  'spill_thanks': {
    'en': "Thanks for spilling. This goes into next week's round before "
        'anything publishes.',
    'es': 'Gracias por soltarlo. Esto entra a la ronda de la próxima semana '
        'antes de publicarse.',
  },
  'spill_empty_error': {'en': 'Say something first.', 'es': 'Primero di algo.'},
  'spill_submit_error': {
    'en': 'Could not submit',
    'es': 'No se pudo enviar',
  },
  'spill_placeholder': {'en': "What's the tea?", 'es': '¿Qué está pasando?'},
  'spill_mood_label': {'en': 'Mood', 'es': 'Ánimo'},
  'spill_submit': {'en': 'Submit', 'es': 'Enviar'},
  'spill_submitting': {'en': 'Submitting...', 'es': 'Enviando...'},
};

String t(String key, String language) {
  return _strings[key]?[language] ?? _strings[key]?['en'] ?? key;
}
