class PersonaProfile {
  const PersonaProfile({
    required this.id,
    required this.name,
    required this.systemPrompt,
    required this.isDefault,
  });

  final String id;
  final String name;
  final String systemPrompt;
  final bool isDefault;
}
