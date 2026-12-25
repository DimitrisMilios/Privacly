import '../../models/policy_config.dart';
import '../constants/legal_clauses.dart';

/// Narrow seam for generating Legal Document artifacts from a [PolicyConfig].
///
/// Allows [DocumentPreviewViewModel] to be unit-tested for debounced and lazy
/// artifact generation without reaching into private ViewModel internals.
abstract class DocumentArtifactGenerator {
  const DocumentArtifactGenerator();

  LegalDocument buildPrivacyPolicy(PolicyConfig config);
  LegalDocument buildTermsAndConditions(PolicyConfig config);
  String buildMarkdown(PolicyConfig config);
  String buildStandaloneHtml(PolicyConfig config);
}

/// Production artifact generator backed by [LegalClauses].
class LegalClausesArtifactGenerator extends DocumentArtifactGenerator {
  const LegalClausesArtifactGenerator();

  @override
  LegalDocument buildPrivacyPolicy(PolicyConfig config) => LegalClauses.buildPrivacyPolicy(config);

  @override
  LegalDocument buildTermsAndConditions(PolicyConfig config) => LegalClauses.buildTermsAndConditions(config);

  @override
  String buildMarkdown(PolicyConfig config) => LegalClauses.buildMarkdown(config);

  @override
  String buildStandaloneHtml(PolicyConfig config) => LegalClauses.buildStandaloneHtml(config);
}
