/// Shared format rule for learner IDs and course IDs.
///
/// Identifiers are case-sensitive and are rejected, never trimmed or
/// normalised, when they do not match: silently "fixing" an ID could make a
/// request act on a different learner than the caller intended.
///
/// Dart's `$` only matches at the very end of the input (multi-line mode is
/// off), so a trailing newline is rejected as well.
final RegExp _identifierPattern = RegExp(r'^[A-Za-z0-9_-]{1,32}$');

/// Human-readable description of the identifier rule, used in result messages.
const String identifierRuleDescription =
    '1-32 characters using only letters, digits, "_" or "-"';

/// Whether [value] is an acceptable learner or course identifier.
bool isValidIdentifier(String value) => _identifierPattern.hasMatch(value);
