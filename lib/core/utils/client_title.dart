String formatClientName(
  String? name,
  String? gender, {
  bool addressed = false,
}) {
  final trimmed = name?.trim() ?? '';
  if (trimmed.isEmpty || (gender != 'MALE' && gender != 'FEMALE')) {
    return trimmed;
  }
  final bareName = trimmed.replaceFirst(
    RegExp(r'^(?:للسيدة|للسيد|السيدة|السيد)\s+'),
    '',
  );
  final title = switch ((gender, addressed)) {
    ('FEMALE', true) => 'للسيدة',
    ('FEMALE', false) => 'السيدة',
    (_, true) => 'للسيد',
    _ => 'السيد',
  };
  return '$title $bareName';
}
