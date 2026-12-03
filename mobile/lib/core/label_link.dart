/// The URL already printed on item, Space and bin labels. It identifies a
/// destination only. The signed-in account must resolve it through the API.
class LabelLink {
  const LabelLink._(this.item, this.space, this.inventory);
  final String? item, space, inventory;

  static LabelLink? fromBarcode(Uri uri) {
    if (uri.scheme == 'findez' &&
        uri.host == 'space' &&
        uri.userInfo.isEmpty &&
        !uri.hasPort) {
      final name = uri.pathSegments.join('/');
      return name.trim().isEmpty ? null : LabelLink._(null, name, null);
    }
    return parse(uri);
  }

  static LabelLink? parse(Uri uri) {
    if (uri.scheme != 'https' ||
        !const {'findez.ai', 'www.findez.ai'}.contains(uri.host) ||
        uri.userInfo.isNotEmpty ||
        uri.port != 443 ||
        !const {'/inventory', '/open-app'}.contains(uri.path)) {
      return null;
    }
    final params = uri.queryParametersAll;
    if (params.entries.any(
      (entry) =>
          !const {'item', 'inventory', 'space'}.contains(entry.key) ||
          entry.value.length != 1 ||
          entry.value.single.trim().isEmpty ||
          entry.value.single.length > 256 ||
          entry.value.single.contains(RegExp(r'[\x00-\x1f\x7f]')),
    )) {
      return null;
    }
    final item = params['item']?.single;
    final space = params['space']?.single;
    final inventory = params['inventory']?.single;
    final id = RegExp(r'^[a-zA-Z0-9_-]+$');
    if ((item == null) == (space == null) ||
        (item != null && !id.hasMatch(item)) ||
        (inventory != null && !id.hasMatch(inventory))) {
      return null;
    }
    return LabelLink._(item, space, inventory);
  }
}
