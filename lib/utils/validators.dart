/// Input validators shared across authentication forms.
String? validateEmail(String? value) {
  final trimmed = (value ?? '').trim();
  if (trimmed.isEmpty) {
    return 'Email wajib diisi';
  }
  final emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  if (!emailPattern.hasMatch(trimmed)) {
    return 'Format email tidak valid';
  }
  return null;
}

String? validatePassword(String? value) {
  final text = value ?? '';
  if (text.isEmpty) {
    return 'Password wajib diisi';
  }
  if (text.length < 6) {
    return 'Password minimal 6 karakter';
  }
  return null;
}

String? validateDisplayName(String? value) {
  final trimmed = (value ?? '').trim();
  if (trimmed.isEmpty) {
    return 'Nama wajib diisi';
  }
  return null;
}
