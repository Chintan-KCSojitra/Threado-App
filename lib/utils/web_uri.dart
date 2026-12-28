/// Only public supplier links may omit the scheme. Image sources must be
/// explicitly HTTP(S) or one of the packaged assets handled by the caller.
Uri? webUri(Object? raw, {bool allowBareDomain = false}) {
  if (raw is! String) return null;
  final value = raw.trim();
  if (value.isEmpty || RegExp(r'[\s\\\x00-\x1f\x7f]').hasMatch(value)) return null;
  final absolute = RegExp(r'^https?://', caseSensitive: false).hasMatch(value);
  if (!absolute && (!allowBareDomain || value.contains('://') || value.startsWith('/'))) return null;
  final uri = Uri.tryParse(absolute ? value : 'https://$value');
  if (uri == null || !uri.hasAuthority || uri.userInfo.isNotEmpty || uri.authority.contains('@')) return null;
  if (uri.hasPort && (uri.port < 1 || uri.port > 65535)) return null;
  final host = uri.host;
  if (host.isEmpty || host.contains('%')) return null;
  if (!absolute && !host.contains('.')) return null;
  if (!host.contains(':')) {
    final labels = host.endsWith('.') ? host.substring(0, host.length - 1).split('.') : host.split('.');
    if (labels.any((label) => !_domainLabel.hasMatch(label))) return null;
  }
  return uri;
}

final _domainLabel = RegExp(r'^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$', caseSensitive: false);

String? supplierLink(Object? value) => webUri(value, allowBareDomain: true)?.toString();
