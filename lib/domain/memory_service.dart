import 'package:ai_compansion/data/repositories/memory_repository.dart';
import 'package:ai_compansion/data/repositories/persona_repository.dart';
import 'package:ai_compansion/domain/context_builder.dart';
import 'package:ai_compansion/domain/models/memory_entry.dart';
import 'package:ai_compansion/domain/models/persona.dart';

class MemoryService {
  MemoryService({
    this.memoryRepository,
    this.personaRepository,
    this.maxSystemChars = 4000,
  });

  final MemoryRepository? memoryRepository;
  final PersonaRepository? personaRepository;
  final int maxSystemChars;

  String buildSystemInstructions({
    required PersonaProfile persona,
    required List<MemoryEntryRecord> memories,
    int? maxChars,
  }) {
    return ContextBuilder.build(
      personaPrompt: persona.systemPrompt,
      memories: memories,
      maxChars: maxChars ?? maxSystemChars,
    );
  }

  Future<String> buildForPersona(String personaId, {int? maxChars}) async {
    final memoryRepo = memoryRepository;
    final personaRepo = personaRepository;
    if (memoryRepo == null || personaRepo == null) {
      throw StateError('MemoryService requires repositories for buildForPersona');
    }

    final persona = await personaRepo.getById(personaId);
    if (persona == null) {
      throw StateError('Persona not found: $personaId');
    }
    final memories = await memoryRepo.listAll();
    return buildSystemInstructions(
      persona: persona,
      memories: memories,
      maxChars: maxChars,
    );
  }
}
