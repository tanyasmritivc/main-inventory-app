import 'background_http.dart';
import 'item_search.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart' as dio;
import 'package:http/http.dart' as http;
import 'extraction_image.dart';
import 'package:http_parser/http_parser.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'ask_answer.dart';
import 'chat_source.dart';
import 'chat_item_action.dart';
import 'inventory_context.dart';

class SessionExpiredException implements Exception {
  @override
  String toString() => 'Session expired. Please sign in again.';
}

class AskRequestException implements Exception {
  const AskRequestException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Profile uploads must declare the image MIME type required by the API.
dio.MultipartFile profilePhotoMultipartFile({
  required List<int> bytes,
  required String filename,
}) {
  if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
    throw const FormatException('Profile photo must be smaller than 5 MB');
  }
  final extension = filename.split('.').last.toLowerCase();
  final mime = switch (extension) {
    'jpg' || 'jpeg' => 'image/jpeg',
    'png' => 'image/png',
    'webp' => 'image/webp',
    'heic' => 'image/heic',
    'heif' => 'image/heif',
    _ => null,
  };
  if (mime == null) throw const FormatException('Choose a supported image');
  return dio.MultipartFile.fromBytes(
    bytes,
    filename: 'avatar.$extension',
    contentType: MediaType.parse(mime),
  );
}

class ApiClient {
  ApiClient({
    required String baseUrl,
    dio.Dio? httpClient,
    this.inventoryContext,
    this.worldKey,
    this.chatSpaceId,
    this.chatSpaceName,
    String? boundAccount,
    bool Function()? isCurrent,
  }) : _dio =
           httpClient ??
           dio.Dio(
             dio.BaseOptions(
               baseUrl: baseUrl,
               connectTimeout: const Duration(seconds: 20),
               receiveTimeout: const Duration(seconds: 30),
             ),
           ),
       _boundAccount = boundAccount ?? inventoryContext?.accountId,
       _isCurrent = isCurrent,
       _teamId = null,
       _teamSpaceId = null {
    _dio.interceptors.add(
      dio.InterceptorsWrapper(
        onRequest: (options, handler) {
          try {
            assertCurrentContext();
            final path = options.path;
            if (worldKey != null) options.path = inventoryPath(path);
            if (inventoryContext != null && _inventoryRoutes.hasMatch(path)) {
              if (options.method == 'DELETE' &&
                  path.startsWith('/spaces/') &&
                  !canDeleteSpace) {
                throw const AskRequestException(
                  'Only inventory owners and admins can delete a Space.',
                );
              }
              final preview =
                  [
                    '/extract_from_image',
                    '/inventory/extract_from_image',
                  ].contains(path) &&
                  options.data is dio.FormData &&
                  (options.data as dio.FormData).fields.any(
                    (field) =>
                        field.key == 'preview_only' &&
                        ['true', '1'].contains(field.value.toLowerCase()),
                  );
              if (!canEdit &&
                  !_readOperation(options.method, path) &&
                  !preview) {
                throw const AskRequestException(
                  'You have view-only access to this inventory.',
                );
              }
              options.path = inventoryPath(path);
            }
          } catch (error) {
            handler.reject(
              dio.DioException(
                requestOptions: options,
                error: error,
                message: error.toString(),
              ),
            );
            return;
          }
          final token =
              Supabase.instance.client.auth.currentSession?.accessToken;
          // Explicit auth options capture the account that initiated a request.
          // Never replace that token after an account switch while queued.
          final hasAuthorization = options.headers.keys.any(
            (key) => key.toLowerCase() == 'authorization',
          );
          if (!hasAuthorization && token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onResponse: (response, handler) {
          try {
            assertCurrentContext();
            handler.next(response);
          } catch (error) {
            handler.reject(
              dio.DioException(
                requestOptions: response.requestOptions,
                error: error,
                message: error.toString(),
              ),
            );
          }
        },
      ),
    );
  }

  ApiClient.forTeamSpace(
    ApiClient source, {
    required String teamId,
    required String spaceId,
  }) : _dio = source._dio,
       _teamId = teamId,
       _teamSpaceId = spaceId,
       inventoryContext = source.inventoryContext,
       worldKey = source.worldKey,
       chatSpaceId = source.chatSpaceId,
       chatSpaceName = source.chatSpaceName,
       _boundAccount = source._boundAccount,
       _isCurrent = source._isCurrent;

  /// Separate interceptors keep an old upload bound to its original inventory.
  factory ApiClient.forInventory(
    ApiClient source,
    InventoryContext context, {
    required bool Function() isCurrent,
  }) => ApiClient(
    baseUrl: source.baseUrl,
    httpClient: dio.Dio(source._dio.options.copyWith())
      ..httpClientAdapter = source._dio.httpClientAdapter,
    inventoryContext: context,
    isCurrent: isCurrent,
  );

  factory ApiClient.forAccount(ApiClient source, String account) => ApiClient(
    baseUrl: source.baseUrl,
    httpClient: dio.Dio(source._dio.options.copyWith())
      ..httpClientAdapter = source._dio.httpClientAdapter,
    boundAccount: account,
  );

  factory ApiClient.forWorld(
    ApiClient source,
    String world, {
    required bool Function() isCurrent,
  }) => ApiClient(
    baseUrl: source.baseUrl,
    httpClient: dio.Dio(source._dio.options.copyWith())
      ..httpClientAdapter = source._dio.httpClientAdapter,
    worldKey: world,
    boundAccount: source.accountId,
    isCurrent: isCurrent,
  );

  factory ApiClient.forSpaceChat(
    ApiClient source,
    String spaceId,
    String name,
  ) {
    if (source.inventoryContext == null || spaceId.isEmpty) {
      throw const AskRequestException('Choose an available Space.');
    }
    return ApiClient(
      baseUrl: source.baseUrl,
      httpClient: dio.Dio(source._dio.options.copyWith())
        ..httpClientAdapter = source._dio.httpClientAdapter,
      inventoryContext: source.inventoryContext,
      // The authorized inventory supplies the organization boundary. Personal
      // Spaces retain their own endpoint; never infer a different organization.
      worldKey: source.inventoryContext!.isPersonal
          ? null
          : source.inventoryContext!.organizationId,
      chatSpaceId: spaceId,
      chatSpaceName: name,
      isCurrent: () {
        source.assertCurrentContext();
        return true;
      },
    );
  }

  final String? chatSpaceId, chatSpaceName;
  final String? worldKey;
  String get contextualChatLabel => chatSpaceId != null && worldKey != null
      ? 'Across accessible Spaces in ${inventoryContext!.organizationName ?? "this organization"}'
      : 'Only in ${chatSpaceName ?? inventoryContext!.name}';
  final InventoryContext? inventoryContext;
  final String? _boundAccount;
  final bool Function()? _isCurrent;
  bool get canEdit => inventoryContext?.canEdit ?? true;
  bool get canDeleteSpace =>
      inventoryContext == null ||
      ['owner', 'admin'].contains(inventoryContext!.role);
  String get cacheKey => inventoryContext == null
      ? (worldKey == null ? 'legacy' : '$accountId:world:$worldKey')
      : InventoryContext.cacheKeyFor(
          inventoryContext!.accountId,
          inventoryContext!.inventoryId,
        );
  static final _inventoryRoutes = RegExp(
    r'^/(?:search_items|add_item|update_item|delete_item|items|inventory|spaces|bins|documents|activity|review-items|conversations|checkouts|project-kits|sharing|chat-files|ai_command|ai_photo_question|ai_actions|ai_upload|extract_from_image|process_barcode|barcode_lookup|eezy|import|connectors)(?:[/?]|$)',
  );
  static bool _readOperation(String method, String path) =>
      ['GET', 'HEAD', 'OPTIONS'].contains(method) ||
      path.startsWith('/conversations') ||
      path.startsWith('/ai_actions/') ||
      [
        '/search_items',
        '/ai_command',
        '/ai_photo_question',
        '/ai_upload',
        '/chat-files',
        '/process_barcode',
        '/barcode_lookup',
        '/inventory/bom/analyze',
        '/eezy/chat',
      ].contains(path.split('?').first);

  Future<String> transcribeVoice(
    Uint8List wav, {
    required dio.CancelToken cancelToken,
  }) async {
    assertCurrentContext();
    final owner = accountId;
    final response = await _dio.post<Map<String, dynamic>>(
      '/voice/transcriptions',
      data: dio.FormData.fromMap({
        'file': dio.MultipartFile.fromBytes(
          wav,
          filename: 'voice.wav',
          contentType: MediaType('audio', 'wav'),
        ),
      }),
      cancelToken: cancelToken,
      options: dio.Options(
        receiveTimeout: const Duration(seconds: 55),
        sendTimeout: const Duration(seconds: 20),
      ),
    );
    assertCurrentContext();
    if (owner != accountId) throw SessionExpiredException();
    final text = response.data?['text'];
    if (text is! String || text.length > 10000) {
      throw const FormatException('Invalid transcription');
    }
    return text.trim();
  }

  void assertCurrentContext() {
    if ((_boundAccount != null && accountId != _boundAccount) ||
        (_isCurrent != null && !_isCurrent())) {
      throw const AskRequestException(
        'The account or inventory changed. Reopen this page and try again.',
      );
    }
  }

  String inventoryPath(String path) {
    assertCurrentContext();
    if (worldKey != null &&
        RegExp(
          r'^/(?:ai_command|ai_photo_question|conversations)(?:[/?]|$)',
        ).hasMatch(path)) {
      return '/worlds/${Uri.encodeComponent(worldKey!)}$path';
    }
    if (chatSpaceId != null &&
        RegExp(
          r'^/(?:ai_command|ai_photo_question|conversations|chat-files)(?:[/?]|$)',
        ).hasMatch(path)) {
      return '/inventories/${Uri.encodeComponent(inventoryContext!.inventoryId)}/space-chat/${Uri.encodeComponent(chatSpaceId!)}$path';
    }
    return inventoryContext != null && _inventoryRoutes.hasMatch(path)
        ? '/inventories/${Uri.encodeComponent(inventoryContext!.inventoryId)}$path'
        : path;
  }

  Future<ChatSource> readChatFile(List<int> bytes, String filename) async {
    assertCurrentContext();
    final response = await _dio.post<Map<String, dynamic>>(
      chatSpaceId != null
          ? inventoryPath('/chat-files')
          : '/worlds/${Uri.encodeComponent(worldKey!)}/chat-files',
      data: dio.FormData.fromMap({
        'file': dio.MultipartFile.fromBytes(bytes, filename: filename),
      }),
      options: _authOptions(),
    );
    assertCurrentContext();
    return ChatSource.fromJson(response.data!);
  }

  Future<Map<String, dynamic>> chatSourceChoices({
    String? inventoryId,
    required String kind,
    String query = '',
    int offset = 0,
  }) async {
    final result = await collaboration(
      '/worlds/${Uri.encodeComponent(worldKey!)}/chat-sources',
      query: {
        if (inventoryId != null) 'inventory_id': inventoryId,
        'kind': kind,
        'query': query,
        'offset': offset,
      },
    );
    assertCurrentContext();
    return result;
  }

  Future<Map<String, dynamic>> uploadOrder({
    required String organizationId,
    required String spaceId,
    required Uint8List bytes,
    required String filename,
    required bool confirm,
    required Map<String, String> fields,
  }) async {
    assertCurrentContext();
    final response = await _dio.post<Map<String, dynamic>>(
      '/commerce/organizations/$organizationId/orders/${confirm ? "import" : "preview"}',
      data: dio.FormData.fromMap({
        ...fields,
        'space_id': spaceId,
        'file': dio.MultipartFile.fromBytes(bytes, filename: filename),
      }),
      options: _authOptions().copyWith(
        receiveTimeout: const Duration(minutes: 2),
        sendTimeout: const Duration(minutes: 2),
      ),
    );
    assertCurrentContext();
    return response.data!;
  }

  /// Account-bound hierarchy APIs use the same JWT and server permissions as web.
  Future<Map<String, dynamic>> collaboration(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? data,
    Map<String, dynamic>? query,
  }) async {
    assertCurrentContext();
    final response = await _dio.request<Map<String, dynamic>>(
      path,
      data: data,
      queryParameters: query,
      options: _authOptions().copyWith(method: method),
    );
    return response.data ?? {};
  }

  final dio.Dio _dio;
  final String? _teamId;
  final String? _teamSpaceId;
  String get baseUrl => _dio.options.baseUrl;
  String? get teamId => _teamId;

  String _requireToken() {
    assertCurrentContext();
    final token = Supabase.instance.client.auth.currentSession?.accessToken;
    if (token == null || token.isEmpty) throw SessionExpiredException();
    return token;
  }

  dio.Options _authOptions({Map<String, dynamic>? extra}) {
    final token = _requireToken();
    return dio.Options(
      headers: <String, dynamic>{'Authorization': 'Bearer $token', ...?extra},
    );
  }

  dio.Options _longRunningOptions() {
    return dio.Options(
      receiveTimeout: const Duration(minutes: 2),
      sendTimeout: const Duration(minutes: 2),
    );
  }

  Future<void> registerPushDevice({
    required String token,
    required String environment,
  }) async {
    final result = await _dio.post<Map<String, dynamic>>(
      '/push/devices',
      data: {
        'device_token': token,
        'environment': environment,
        'personalization_destinations': true,
        'inventory_push_actions': true,
        'conversion_events': true,
      },
      options: _authOptions(),
    );
    if (result.data?['registered'] != true) {
      throw const FormatException(
        'Phone alert registration was not confirmed.',
      );
    }
  }

  Future<void> unregisterPushDevice(String token) async {
    await _dio.delete<void>(
      '/push/devices/${Uri.encodeComponent(token)}',
      options: _authOptions(),
    );
  }

  String? get accountId => Supabase.instance.client.auth.currentUser?.id;

  Future<void> sendTestPush() async {
    final result = await _dio.post<Map<String, dynamic>>(
      '/push/test',
      options: _authOptions(),
    );
    final count = result.data?['delivered'];
    if (count is! int || count < 1) {
      throw const FormatException('The test alert was not accepted.');
    }
  }

  Future<List<ActivityEntry>> getRecentActivity({int limit = 10}) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/activity/recent',
      queryParameters: {'limit': limit},
    );

    final data = res.data ?? {};
    final activities = (data['activities'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    return activities.map(ActivityEntry.fromJson).toList();
  }

  Future<UploadDocumentResult> uploadDocument({
    required dio.MultipartFile file,
    String? itemId,
  }) async {
    final form = dio.FormData.fromMap({
      'file': file,
      if (itemId != null) 'item_id': itemId,
    });
    final res = await _dio.post<Map<String, dynamic>>(
      '/documents/upload',
      data: form,
      options: _longRunningOptions(),
    );
    final data = res.data ?? {};
    return UploadDocumentResult.fromJson(data);
  }

  Future<Map<String, dynamic>> uploadConnectorSource({
    required dio.MultipartFile file,
    required String location,
    String kind = 'inventory',
    String? shareId,
    String? spaceId,
    bool direct = false,
  }) async {
    assertCurrentContext();
    final response = await _dio.post<Map<String, dynamic>>(
      '/connectors/imports',
      data: dio.FormData.fromMap({
        'file': file,
        'location': location,
        'kind': kind,
        if (direct) 'direct': true,
        if (spaceId != null) 'space_id': spaceId,
        if (shareId != null) 'share_id': shareId,
      }),
      options: _longRunningOptions(),
    );
    assertCurrentContext();
    return response.data ?? {};
  }

  Future<Map<String, dynamic>> connectorImport(
    String id, {
    String action = '',
    Map<String, dynamic>? data,
  }) async {
    assertCurrentContext();
    final response = await _dio.request<Map<String, dynamic>>(
      '/connectors/imports/$id${action.isEmpty ? '' : '/$action'}',
      data: data,
      options: _longRunningOptions().copyWith(
        method: data == null ? 'GET' : 'POST',
      ),
    );
    assertCurrentContext();
    final result = response.data ?? {};
    if (action == 'commit' || action == 'import') {
      final counts = result['counts'];
      if (result['id'] != id ||
          !['complete', 'importing'].contains(result['status']) ||
          counts is! Map ||
          [
            'imported',
            'skipped',
            'failed',
            'pending',
          ].any((key) => counts[key] is! int || (counts[key] as int) < 0)) {
        throw const FormatException(
          'The import result could not be verified. Resume safely to check saved results.',
        );
      }
    }
    return result;
  }

  Future<SpreadsheetImportResult> importSpreadsheet({
    required dio.MultipartFile file,
    required String location,
    String? shareId,
  }) async {
    final form = dio.FormData.fromMap({
      'file': file,
      'location': location,
      if (shareId != null && shareId.isNotEmpty) 'share_id': shareId,
    });
    final res = await _dio.post<Map<String, dynamic>>(
      '/import/spreadsheet/stocktake',
      data: form,
      options: _longRunningOptions(),
    );
    return SpreadsheetImportResult.fromJson(res.data ?? const {});
  }

  Future<BomAnalysisResult> analyzeBom({
    required dio.MultipartFile file,
    required String location,
    String? shareId,
  }) async {
    final form = dio.FormData.fromMap({
      'file': file,
      'location': location,
      if (shareId != null && shareId.isNotEmpty) 'share_id': shareId,
    });
    final res = await _dio.post<Map<String, dynamic>>(
      '/inventory/bom/analyze',
      data: form,
      options: _longRunningOptions(),
    );
    return BomAnalysisResult.fromJson(res.data ?? const {});
  }

  Future<List<ProjectKitSummary>> getProjectKits({
    required String location,
    String? shareId,
  }) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/project-kits',
      queryParameters: {
        'location': location,
        if (shareId != null && shareId.isNotEmpty) 'share_id': shareId,
      },
    );
    return ((res.data?['kits'] as List<dynamic>?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ProjectKitSummary.fromJson)
        .toList();
  }

  Future<ProjectKitDetail> createProjectKit({
    required dio.MultipartFile file,
    required String name,
    required String location,
    String? shareId,
  }) async {
    final form = dio.FormData.fromMap({
      'file': file,
      'name': name,
      'location': location,
      if (shareId != null && shareId.isNotEmpty) 'share_id': shareId,
    });
    final res = await _dio.post<Map<String, dynamic>>(
      '/project-kits',
      data: form,
      options: _longRunningOptions(),
    );
    return ProjectKitDetail.fromJson(res.data ?? const {});
  }

  Future<ProjectKitDetail> getProjectKit(String id) async {
    final res = await _dio.get<Map<String, dynamic>>('/project-kits/$id');
    return ProjectKitDetail.fromJson(res.data ?? const {});
  }

  Future<ProjectKitDetail> reserveProjectKit(String id) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/project-kits/$id/reserve',
    );
    return ProjectKitDetail.fromJson(res.data ?? const {});
  }

  Future<ProjectKitDetail> releaseProjectKitReservations(String id) async {
    final res = await _dio.delete<Map<String, dynamic>>(
      '/project-kits/$id/reservations',
    );
    return ProjectKitDetail.fromJson(res.data ?? const {});
  }

  Future<void> deleteProjectKit(String id) async =>
      _dio.delete<void>('/project-kits/$id');

  Future<List<DocumentEntry>> getDocuments({String? itemId}) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/documents',
      queryParameters: itemId != null ? {'item_id': itemId} : null,
    );
    final data = res.data ?? {};
    final docs = (data['documents'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    return docs.map(DocumentEntry.fromJson).toList();
  }

  Future<String> openDocumentUrl({required String storagePath}) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/documents/open',
      queryParameters: <String, dynamic>{'storage_path': storagePath},
      options: _authOptions(),
    );
    final url = (res.data?['url'] ?? '').toString();
    if (url.isEmpty) throw StateError('Document URL missing');
    return url;
  }

  Future<void> renameDocument({
    required String storagePath,
    required String displayName,
  }) async {
    await _dio.patch<void>(
      '/documents/rename',
      data: <String, dynamic>{
        'storage_path': storagePath,
        'display_name': displayName,
      },
      options: _authOptions(),
    );
  }

  Future<void> linkDocument({
    required String storagePath,
    String? itemId,
  }) async {
    await _dio.patch<void>(
      '/documents/link',
      data: <String, dynamic>{'storage_path': storagePath, 'item_id': itemId},
      options: _authOptions(),
    );
  }

  Future<void> deleteDocument({required String storagePath}) async {
    await _dio.delete<void>(
      '/documents',
      queryParameters: <String, dynamic>{'storage_path': storagePath},
      options: _authOptions(),
    );
  }

  Future<BarcodeLookupResult> barcodeLookup({required String barcode}) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/barcode_lookup',
      data: <String, dynamic>{'barcode': barcode},
    );
    final data = res.data ?? {};
    return BarcodeLookupResult.fromJson(data);
  }

  Future<SearchItemsResult> searchItems({required String query}) async {
    if (_teamId != null && _teamSpaceId != null) {
      final data = await getTeamSpaceItems(_teamId, _teamSpaceId);
      var items = List<Map<String, dynamic>>.from(
        data['items'] ?? const [],
      ).map(InventoryItem.fromJson).toList();
      final normalized = query.trim().toLowerCase();
      if (normalized.isNotEmpty) {
        items = items.where((item) => item.searchScore(query) > 0).toList();
      }
      return SearchItemsResult(items: items, parsed: const {});
    }
    final res = await _dio.post<Map<String, dynamic>>(
      '/search_items',
      data: <String, dynamic>{'query': query},
      options: _authOptions(),
    );

    final data = res.data ?? {};
    final items = (data['items'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    final parsed =
        (data['parsed'] as Map<String, dynamic>? ?? const <String, dynamic>{});
    return SearchItemsResult(
      items: items.map(InventoryItem.fromJson).toList(),
      parsed: parsed,
    );
  }

  Future<InventoryItem> addItem({required AddItemRequest item}) async {
    if (_teamId != null && _teamSpaceId != null) {
      return addTeamSpaceItem(_teamId, _teamSpaceId, item);
    }
    final res = await _dio.post<Map<String, dynamic>>(
      '/add_item',
      data: item.toJson(),
      options: _authOptions(),
    );
    final data = res.data ?? {};
    final out = (data['item'] as Map<String, dynamic>? ?? {});
    return InventoryItem.fromJson(out);
  }

  Future<InventoryItem> updateItem({required UpdateItemRequest request}) async {
    if (_teamId != null && _teamSpaceId != null) {
      return updateTeamSpaceItem(_teamId, _teamSpaceId, request);
    }
    final res = await _dio.patch<Map<String, dynamic>>(
      '/update_item',
      data: request.toJson(),
      options: _authOptions(),
    );
    final data = res.data ?? {};
    final out = (data['item'] as Map<String, dynamic>? ?? {});
    return InventoryItem.fromJson(out);
  }

  String _itemPhotosPath(String itemId, {String? shareId, String? photoId}) {
    final encodedItemId = Uri.encodeComponent(itemId);
    final base = shareId != null && shareId.isNotEmpty
        ? '/sharing/${Uri.encodeComponent(shareId)}/items/$encodedItemId/photos'
        : _teamId != null && _teamSpaceId != null
        ? '/teams/${Uri.encodeComponent(_teamId)}/spaces/${Uri.encodeComponent(_teamSpaceId)}/items/$encodedItemId/photos'
        : '/items/$encodedItemId/photos';
    return photoId == null ? base : '$base/${Uri.encodeComponent(photoId)}';
  }

  Future<List<ItemPhoto>> getItemPhotos({
    required String itemId,
    String? shareId,
  }) async {
    final res = await _dio.get<Map<String, dynamic>>(
      _itemPhotosPath(itemId, shareId: shareId),
      options: _authOptions(),
    );
    return (res.data?['photos'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ItemPhoto.fromJson)
        .toList();
  }

  Future<ItemPhotoMutationResult> addItemPhoto({
    required String itemId,
    required List<int> bytes,
    required String filename,
    String? shareId,
  }) async {
    final form = dio.FormData.fromMap({
      'file': dio.MultipartFile.fromBytes(bytes, filename: filename),
    });
    final res = await _dio.post<Map<String, dynamic>>(
      _itemPhotosPath(itemId, shareId: shareId),
      data: form,
      options: _authOptions(),
    );
    return ItemPhotoMutationResult.fromJson(res.data ?? const {});
  }

  Future<ItemPhotoMutationResult> deleteItemPhoto({
    required String itemId,
    required String photoId,
    String? shareId,
  }) async {
    final res = await _dio.delete<Map<String, dynamic>>(
      _itemPhotosPath(itemId, shareId: shareId, photoId: photoId),
      options: _authOptions(),
    );
    return ItemPhotoMutationResult.fromJson(res.data ?? const {});
  }

  Future<bool> deleteItem({required String itemId}) async {
    if (_teamId != null && _teamSpaceId != null) {
      await deleteTeamSpaceItem(_teamId, _teamSpaceId, itemId);
      return true;
    }
    final res = await _dio.delete<Map<String, dynamic>>(
      '/delete_item',
      queryParameters: <String, dynamic>{'item_id': itemId},
      options: _authOptions(),
    );
    final data = res.data ?? {};
    return (data['deleted'] == true);
  }

  Future<MultiExtractResult> extractInventoryFromImage({
    required List<int> bytes,
    required String filename,
    dio.CancelToken? cancelToken,
    ValueChanged<String>? onProgress,
  }) async {
    if (cancelToken?.isCancelled == true) throw cancelToken!.cancelError!;
    onProgress?.call('Preparing your photo...');
    final outBytes = await compute(
      prepareExtractionImage,
      Uint8List.fromList(bytes),
    );
    if (cancelToken?.isCancelled == true) throw cancelToken!.cancelError!;
    final outName =
        filename.toLowerCase().endsWith('.jpg') ||
            filename.toLowerCase().endsWith('.jpeg')
        ? filename
        : '${filename.split('.').first}.jpg';
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      assertCurrentContext();
      final request = http.MultipartRequest(
        'POST',
        Uri.parse(
          '${baseUrl.replaceFirst(RegExp(r"/$"), "")}${inventoryPath('/inventory/extract_from_image')}',
        ),
      );
      request.headers['Authorization'] = 'Bearer ${_requireToken()}';
      request.headers['Accept'] = 'text/event-stream';
      request.fields['preview_only'] = 'true';
      request.files.add(
        http.MultipartFile.fromBytes('file', outBytes, filename: outName),
      );
      final client = assistantHttpClient();
      var active = true;
      unawaited(
        cancelToken?.whenCancel.then((_) {
          if (active) client.close();
        }),
      );
      try {
        onProgress?.call('Uploading your photo...');
        final response = await client.send(request);
        if (response.statusCode != 200) {
          throw dio.DioException(
            requestOptions: dio.RequestOptions(path: request.url.path),
            type: dio.DioExceptionType.badResponse,
            response: dio.Response(
              requestOptions: dio.RequestOptions(path: request.url.path),
              statusCode: response.statusCode,
            ),
          );
        }
        if (!(response.headers['content-type'] ?? '').contains(
          'text/event-stream',
        )) {
          final text = await response.stream.bytesToString();
          assertCurrentContext();
          return MultiExtractResult.fromJson(
            jsonDecode(text) as Map<String, dynamic>,
          );
        }
        await for (final line
            in response.stream
                .transform(utf8.decoder)
                .transform(const LineSplitter())) {
          assertCurrentContext();
          if (cancelToken?.isCancelled == true) throw cancelToken!.cancelError!;
          if (!line.startsWith('data: ')) continue;
          final event = jsonDecode(line.substring(6)) as Map<String, dynamic>;
          if (event['type'] == 'status') {
            onProgress?.call(event['message'] as String);
          }
          if (event['type'] == 'error') {
            throw AskRequestException(event['message'] as String);
          }
          if (event['type'] == 'done') {
            return MultiExtractResult.fromJson(
              event['result'] as Map<String, dynamic>,
            );
          }
        }
        throw const AskRequestException(
          'Photo analysis was interrupted. Please retry.',
        );
      } finally {
        active = false;
        client.close();
      }
    }
    final file = dio.MultipartFile.fromBytes(outBytes, filename: outName);
    final form = dio.FormData.fromMap({'file': file, 'preview_only': true});
    debugPrint(
      'FINDEZ api: POST ${_dio.options.baseUrl}/inventory/extract_from_image',
    );
    onProgress?.call('Uploading your photo...');
    final options = _longRunningOptions();
    if (onProgress != null) {
      options.responseType = dio.ResponseType.stream;
      options.headers = {...?options.headers, 'Accept': 'text/event-stream'};
    }
    final res = await _dio.post<dynamic>(
      '/inventory/extract_from_image',
      data: form,
      cancelToken: cancelToken,
      options: options,
      onSendProgress: onProgress == null
          ? null
          : (sent, total) {
              if (total > 0 && sent >= total) {
                onProgress('Photo uploaded. Waiting for analysis...');
              }
            },
    );
    if (res.data is dio.ResponseBody) {
      final body = res.data as dio.ResponseBody;
      final contentType = res.headers.value('content-type') ?? '';
      if (!contentType.contains('text/event-stream')) {
        // Older API releases return the original JSON contract, without a retry.
        final text = await utf8.decoder.bind(body.stream).join();
        return MultiExtractResult.fromJson(
          jsonDecode(text) as Map<String, dynamic>,
        );
      }
      await for (final line
          in body.stream
              .cast<List<int>>()
              .transform(utf8.decoder)
              .transform(const LineSplitter())) {
        if (cancelToken?.isCancelled == true) throw cancelToken!.cancelError!;
        if (!line.startsWith('data: ')) continue;
        final event = jsonDecode(line.substring(6)) as Map<String, dynamic>;
        if (event['type'] == 'status') {
          onProgress?.call(event['message'] as String);
        }
        if (event['type'] == 'error') {
          throw AskRequestException(event['message'] as String);
        }
        if (event['type'] == 'done') {
          onProgress?.call('Preparing your review...');
          return MultiExtractResult.fromJson(
            event['result'] as Map<String, dynamic>,
          );
        }
      }
      throw const AskRequestException(
        'Photo analysis was interrupted. Please retry.',
      );
    }
    return MultiExtractResult.fromJson(
      Map<String, dynamic>.from(res.data ?? {}),
    );
  }

  Future<BulkCreateResult> bulkCreateInventory({
    required List<ExtractedInventoryItem> items,
    List<String>? requestIds,
    bool saveAsIs = false,
  }) async {
    if (requestIds != null && requestIds.length != items.length) {
      throw ArgumentError('Every capture needs its own request ID.');
    }
    if (items.any(
      (item) =>
          (saveAsIs || !item.needsReview) && item.reviewStatus == 'pending',
    )) {
      final inserted = <InventoryItem>[];
      final accepted = <int>[];
      final failures = <Map<String, dynamic>>[];
      for (var i = 0; i < items.length; i++) {
        final item = items[i];
        try {
          if ((saveAsIs || !item.needsReview) &&
              item.reviewStatus == 'pending') {
            final id = item.reviewId;
            if (id == null || id.isEmpty) {
              throw StateError('Missing review identity');
            }
            inserted.add(await resolveReviewItem(reviewId: id, item: item));
            accepted.add(i);
          } else {
            final result = await bulkCreateInventory(
              items: [item],
              saveAsIs: saveAsIs,
              requestIds: requestIds == null ? null : [requestIds[i]],
            );
            if (result.confirmedIndices(1).contains(0)) {
              inserted.addAll(result.inserted);
              accepted.add(i);
            } else {
              failures.add({
                'index': i,
                'reason': 'Saving could not be confirmed. Retry this item.',
              });
            }
          }
        } catch (_) {
          failures.add({
            'index': i,
            'reason': 'Saving could not be confirmed. Retry this item.',
          });
        }
      }
      return BulkCreateResult(
        inserted: inserted,
        failures: failures,
        acceptedIndices: accepted,
      );
    }
    final res = await _dio.post<Map<String, dynamic>>(
      '/inventory/bulk_create',
      options: _authOptions(),
      data: <String, dynamic>{
        'items': items
            .asMap()
            .entries
            .map(
              (entry) => {
                ...entry.value.toJson(),
                if (requestIds != null)
                  'client_request_id': requestIds[entry.key],
              },
            )
            .toList(),
      },
    );
    final data = res.data ?? {};
    return BulkCreateResult.fromJson(data);
  }

  Future<ReviewQueueResult> getReviewItems({int limit = 100}) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/review-items',
      queryParameters: {'limit': limit},
      options: _authOptions(),
    );
    return ReviewQueueResult.fromJson(res.data ?? const {});
  }

  Future<ReviewItem> updateReviewItem({
    required String reviewId,
    required ExtractedInventoryItem item,
  }) async {
    final res = await _dio.request<Map<String, dynamic>>(
      '/review-items/${Uri.encodeComponent(reviewId)}',
      data: item.reviewStatus == 'preview'
          ? item.toJson()
          : item.toReviewJson(),
      options: _authOptions().copyWith(
        method: item.reviewStatus == 'preview' ? 'POST' : 'PATCH',
      ),
    );
    return ReviewItem.fromJson(
      (res.data?['review_item'] as Map<String, dynamic>?) ?? const {},
    );
  }

  Future<InventoryItem> resolveReviewItem({
    required String reviewId,
    required ExtractedInventoryItem item,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/review-items/${Uri.encodeComponent(reviewId)}/resolve',
      data: item.toReviewJson(),
      options: _authOptions(),
    );
    return InventoryItem.fromJson(
      (res.data?['item'] as Map<String, dynamic>?) ?? const {},
    );
  }

  Future<void> dismissReviewItem({required String reviewId}) async {
    await _dio.delete<Map<String, dynamic>>(
      '/review-items/${Uri.encodeComponent(reviewId)}',
      options: _authOptions(),
    );
  }

  Future<VerifiedCatalogPart> getVerifiedCatalogPart(String catalogId) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/inventory/catalog/$catalogId',
      options: _authOptions(),
    );
    return VerifiedCatalogPart.fromJson(res.data ?? const {});
  }

  Future<CatalogCompatibilityResult> getCompatibleCatalogParts(
    String catalogId,
  ) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/inventory/catalog/$catalogId/compatible',
      options: _authOptions(),
    );
    return CatalogCompatibilityResult.fromJson(res.data ?? const {});
  }

  Future<AiCommandResult> aiCommand({required String message}) async {
    // No artificial delay.
    final res = await _dio.post<Map<String, dynamic>>(
      '/ai_command',
      data: {'message': message},
      options: _longRunningOptions(),
    );

    final data = res.data ?? {};
    return AiCommandResult.fromJson(data);
  }

  Future<Map<String, dynamic>> createShare({
    required String shareName,
    required String permission,
  }) async {
    final resp = await _dio.post<Map<String, dynamic>>(
      '/sharing/create',
      data: {'share_name': shareName, 'permission': permission},
      options: _authOptions(),
    );
    return resp.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> previewInvitation(
    String kind,
    String code,
  ) async {
    final result = await _dio.post<Map<String, dynamic>>(
      '/invitations/preview',
      data: {'kind': kind, 'code': code},
      options: _authOptions(),
    );
    return result.data ?? {};
  }

  Future<Map<String, dynamic>> getSpaceInvite(String shareId) async {
    final result = await _dio.get<Map<String, dynamic>>(
      '/sharing/${Uri.encodeComponent(shareId)}/invite',
      options: _authOptions(),
    );
    return result.data ?? {};
  }

  Future<List<dynamic>> getMyShares() async {
    final resp = await _dio.get<List<dynamic>>(
      '/sharing/my-shares',
      options: _authOptions(),
    );
    return resp.data as List<dynamic>;
  }

  Future<void> deleteShare(String shareId) async {
    await _dio.delete<void>('/sharing/$shareId', options: _authOptions());
  }

  Future<void> leaveShare({required String shareId}) async {
    await _dio.delete<Map<String, dynamic>>(
      '/sharing/$shareId/leave',
      options: _authOptions(),
    );
  }

  Future<Map<String, dynamic>?> getOnboardingAnswers() async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/profile/onboarding',
      options: _authOptions(),
    );
    final answers = res.data?['answers'];
    if (answers == null) return null;
    if (answers is! Map<String, dynamic>) {
      throw const FormatException('Invalid setup answers');
    }
    return answers;
  }

  Future<void> saveOnboardingAnswers(Map<String, dynamic> answers) async {
    final res = await _dio.put<Map<String, dynamic>>(
      '/profile/onboarding',
      data: answers,
      options: _authOptions(),
    );
    if (res.data?['saved'] != true) {
      throw const FormatException('Setup answers were not confirmed');
    }
  }

  Future<Map<String, dynamic>> getMyProfile() async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/profile/me',
      options: _authOptions(),
    );
    return res.data ?? {};
  }

  Future<void> updateProfile({
    String? displayName,
    String? contactEmail,
    String? avatarColor,
    String? organization,
    String? profileRole,
  }) async {
    final data = <String, dynamic>{};
    if (displayName != null) data['display_name'] = displayName;
    if (contactEmail != null) data['contact_email'] = contactEmail;
    if (avatarColor != null) data['avatar_color'] = avatarColor;
    if (organization != null) data['organization'] = organization;
    if (profileRole != null) data['profile_role'] = profileRole;
    await _dio.patch<Map<String, dynamic>>(
      '/profile/update',
      data: data,
      options: _authOptions(),
    );
  }

  Future<String> uploadProfilePhoto({
    required List<int> bytes,
    required String filename,
  }) async {
    final form = dio.FormData.fromMap({
      'photo': profilePhotoMultipartFile(bytes: bytes, filename: filename),
    });
    final res = await _dio.post<Map<String, dynamic>>(
      '/profile/photo',
      data: form,
      options: _authOptions(),
    );
    return (res.data?['avatar_url'] ?? '').toString();
  }

  Future<void> deleteProfilePhoto() async {
    await _dio.delete<Map<String, dynamic>>(
      '/profile/photo',
      options: _authOptions(),
    );
  }

  Future<List<Map<String, dynamic>>> getShareMembers({
    required String shareId,
  }) async {
    final res = await _dio.get<List<dynamic>>(
      '/sharing/$shareId/members',
      options: _authOptions(),
    );
    return (res.data ?? []).cast<Map<String, dynamic>>();
  }

  Future<List<dynamic>> getJoinedShares() async {
    final resp = await _dio.get<List<dynamic>>(
      '/sharing/joined',
      options: _authOptions(),
    );
    return resp.data as List<dynamic>;
  }

  Future<List<dynamic>> getShareInventory(String shareId) async {
    final resp = await _dio.get<List<dynamic>>(
      '/sharing/$shareId/inventory',
      options: _authOptions(),
    );
    return resp.data as List<dynamic>;
  }

  /// Uses the existing membership-authorized shared-item update contract.
  Future<InventoryItem> updateSharedItem({
    required String shareId,
    required UpdateItemRequest request,
  }) async {
    final data = request.toJson()..remove('item_id');
    final response = await _dio.patch<Map<String, dynamic>>(
      '/sharing/${Uri.encodeComponent(shareId)}/items/${Uri.encodeComponent(request.itemId)}',
      data: data,
      options: _authOptions(),
    );
    return InventoryItem.fromJson(
      response.data?['item'] as Map<String, dynamic>? ?? {},
    );
  }

  Future<Map<String, dynamic>> joinShare(String code) async {
    final resp = await _dio.post<Map<String, dynamic>>(
      '/sharing/join',
      data: {'share_code': code.toUpperCase()},
      options: _authOptions(),
    );
    return resp.data as Map<String, dynamic>;
  }

  Future<List<ConversationSummary>> listConversations() async {
    final res = await _dio.get<List<dynamic>>(
      '/conversations',
      options: _authOptions(),
    );
    return (res.data ?? [])
        .cast<Map<String, dynamic>>()
        .map(ConversationSummary.fromJson)
        .toList();
  }

  Future<ConversationDetail> getConversation(String id) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/conversations/$id',
      options: _authOptions(),
    );
    final data = res.data ?? {};
    final rows = (data['messages'] as List? ?? []).cast<Map<String, dynamic>>();
    // Earlier replies may contain snapshots of the same capture. Its own
    // message is updated in place when stock is saved, including on retries.
    final captures = <String, Map>{};
    for (final row in rows) {
      final context = row['answer_context'];
      final capture = context is Map ? context['chat_capture'] : null;
      if (capture is Map && row['id'] is String && row['id'] == capture['id']) {
        captures[row['id'] as String] = capture;
      }
    }
    return ConversationDetail(
      conversation: ConversationSummary.fromJson(
        (data['conversation'] as Map<String, dynamic>? ?? {}),
      ),
      messages: rows.map((row) {
        final context = row['answer_context'];
        if (context is Map<String, dynamic>) {
          final snapshot = context['chat_capture'];
          final id =
              context['chat_capture_id'] ??
              (snapshot is Map ? snapshot['id'] : null);
          final capture = captures[id];
          if (capture != null && row['id'] != id) {
            return ConversationMessage.fromJson({
              ...row,
              'answer_context': {...context, 'chat_capture': capture},
            });
          }
        }
        return ConversationMessage.fromJson(row);
      }).toList(),
    );
  }

  Future<void> deleteConversation(String id) async {
    await _dio.delete<void>('/conversations/$id', options: _authOptions());
  }

  String _photoAttachmentPath(Map<String, dynamic> card) {
    assertCurrentContext();
    if (worldKey == null) {
      throw const AskRequestException('Open your organization chat first.');
    }
    return '/worlds/${Uri.encodeComponent(worldKey!)}/conversations/${Uri.encodeComponent(card['conversation_id'] as String)}/photo-attachments/${Uri.encodeComponent(card['id'] as String)}';
  }

  Map<String, dynamic> _photoReceipt(
    Map<String, dynamic> result,
    Map<String, dynamic> original,
  ) {
    assertCurrentContext();
    final card = parsePhotoAttachment(result['attachment']);
    if (card == null ||
        card['id'] != original['id'] ||
        card['conversation_id'] != original['conversation_id']) {
      throw const AskRequestException(
        'The photo receipt could not be checked. Retry this same card.',
      );
    }
    return card;
  }

  Future<Map<String, dynamic>> getChatPhotoAttachment(
    Map<String, dynamic> card,
  ) async {
    final response = await collaboration(_photoAttachmentPath(card));
    return _photoReceipt(response, card);
  }

  Future<Map<String, dynamic>> decideChatPhotoAttachment(
    Map<String, dynamic> card,
    String decision, {
    Map<String, dynamic>? choice,
  }) async {
    final response = await collaboration(
      _photoAttachmentPath(card),
      method: 'POST',
      data: {
        'decision': decision,
        if (choice != null) 'item_id': choice['item_id'],
        if (choice != null) 'inventory_id': choice['inventory_id'],
      },
    );
    return _photoReceipt(response, card);
  }

  Future<ChatItemActionResult> decideChatItemAction({
    required ChatItemAction action,
    required String decision,
    dio.CancelToken? cancelToken,
  }) async {
    assertCurrentContext();
    if (worldKey == null &&
        (inventoryContext == null ||
            inventoryContext!.inventoryId != action.inventoryId)) {
      throw const AskRequestException(
        'Open the inventory containing this action before continuing.',
      );
    }
    if (!const ['confirm', 'cancel'].contains(decision)) {
      throw ArgumentError('Invalid decision');
    }
    if (decision == 'confirm' && !canEdit) {
      throw const AskRequestException(
        'You have view-only access to this inventory.',
      );
    }
    final response = await _dio.post<Map<String, dynamic>>(
      worldKey == null
          ? '/ai_actions/${action.id}'
          : '/worlds/$worldKey/inventories/${action.inventoryId}/ai_actions/${action.id}',
      data: {'decision': decision},
      options: _authOptions().copyWith(
        receiveTimeout: const Duration(seconds: 60),
      ),
      cancelToken: cancelToken,
    );
    assertCurrentContext();
    final data = response.data ?? {};
    final updated = ChatItemAction.parse(data['action']);
    if (updated == null ||
        updated.id != action.id ||
        updated.inventoryId != action.inventoryId ||
        updated.operation != action.operation ||
        updated.status == 'pending') {
      throw const AskRequestException(
        'The action receipt could not be checked. Retry this same card safely.',
      );
    }
    return ChatItemActionResult(
      action: updated,
      assistantMessage: data['assistant_message'] as String?,
      replyId: data['reply_id'] as String?,
      answerError: data['answer_error'] as String?,
    );
  }

  Stream<AiStreamEvent> aiCommandStream({
    required String message,
    String? conversationId,
    String? requestId,
    List<ChatSource> sources = const [],
  }) => _commandStream(
    message: message,
    conversationId: conversationId,
    requestId: requestId,
    sources: sources,
  );

  Stream<AiStreamEvent> retryChatResponse({
    required String message,
    required String conversationId,
    required String messageId,
  }) => _commandStream(
    // The retry endpoint resolves the original prompt from messageId. Its
    // request schema still requires nonempty text for photo-only prompts.
    message: message.trim().isEmpty ? 'Retry this response.' : message,
    conversationId: conversationId,
    retryOf: messageId,
  );

  Stream<AiStreamEvent> _commandStream({
    required String message,
    String? conversationId,
    String? requestId,
    String? retryOf,
    List<ChatSource> sources = const [],
  }) async* {
    final baseUrl = _dio.options.baseUrl.endsWith('/')
        ? _dio.options.baseUrl.substring(0, _dio.options.baseUrl.length - 1)
        : _dio.options.baseUrl;
    final token = Supabase.instance.client.auth.currentSession?.accessToken;
    if (token == null) throw StateError('Not authenticated');

    final uri = Uri.parse(
      '$baseUrl${inventoryPath('/ai_command?stream=true')}',
    );
    final request = http.Request('POST', uri);
    request.headers['Content-Type'] = 'application/json';
    request.headers['Accept'] = 'text/event-stream';
    request.headers['Authorization'] = 'Bearer $token';
    request.body = json.encode(<String, dynamic>{
      'message': message,
      if (worldKey != null && retryOf != null) 'retry_of': retryOf,
      if (worldKey != null && requestId != null) 'request_id': requestId,
      if (conversationId != null) 'conversation_id': conversationId,
      'supports_item_actions': true,
      'supports_item_management': true,
      'supports_task_actions': true,
      'supports_photo_attachment': true,
      if (worldKey != null && chatSpaceId == null) 'supports_capture': true,
      if ((worldKey != null || chatSpaceId != null) && sources.isNotEmpty)
        'sources': sources.map((s) => s.toJson()).toList(),
    });

    yield* _sendAiRequest(
      request,
      (status) => switch (status) {
        401 => 'Session expired. Please sign in again.',
        403 =>
          'Access or chat allowance changed. Check your selected sources and account.',
        404 =>
          'This chat or a selected source is unavailable. Remove the source or start a new chat.',
        422 =>
          'The selected sources could not be read together. Try fewer files or different sources.',
        429 => 'Too many requests. Please wait a moment.',
        _ => 'Your request could not be completed. Please try again.',
      },
    ).map((event) {
      assertCurrentContext();
      return event;
    });
  }

  Stream<AiStreamEvent> aiPhotoQuestionStream({
    required String message,
    required AskPhoto photo,
    String? requestId,
    String? conversationId,
    List<ChatSource> sources = const [],
    bool previewOnly = false,
  }) async* {
    if (photo.bytes.isEmpty || photo.bytes.length > AskPhoto.maxBytes) {
      throw const AskRequestException(
        'Choose a valid photo smaller than 10 MB.',
      );
    }
    final request = http.MultipartRequest(
      'POST',
      Uri.parse(
        '${baseUrl.replaceFirst(RegExp(r"/$"), "")}${inventoryPath('/ai_photo_question')}',
      ),
    );
    request.headers['Accept'] = 'text/event-stream';
    request.headers['Authorization'] = 'Bearer ${_requireToken()}';
    request.fields['message'] = message;
    request.fields['supports_item_actions'] = 'true';
    request.fields['supports_item_management'] = 'true';
    request.fields['supports_task_actions'] = 'true';
    request.fields['supports_photo_attachment'] = 'true';
    if (worldKey != null) {
      if (requestId != null) request.fields['request_id'] = requestId;
      if (chatSpaceId == null) {
        request.fields['supports_capture'] = 'true';
        request.fields['auto_extract'] = photo.autoExtract.toString();
        request.fields['preview_only'] = previewOnly.toString();
      }
      if (sources.isNotEmpty) {
        request.fields['sources'] = json.encode(
          sources.map((s) => s.toJson()).toList(),
        );
      }
    }
    if (chatSpaceId != null && sources.isNotEmpty) {
      request.fields['sources'] = json.encode(
        sources.map((s) => s.toJson()).toList(),
      );
    }
    if (conversationId != null) {
      request.fields['conversation_id'] = conversationId;
    }
    request.files.add(
      http.MultipartFile.fromBytes('file', photo.bytes, filename: 'photo.jpg'),
    );
    yield* _sendAiRequest(
      request,
      (status) => switch (status) {
        401 => 'Session expired. Please sign in again.',
        403 =>
          'Access or allowance changed. Check your selected sources and account.',
        404 =>
          'This chat or a selected source is unavailable. Remove the source or start a new chat.',
        413 => 'Choose a photo smaller than 10 MB.',
        400 || 422 => 'Choose a valid photo and a shorter question.',
        429 => 'Too many photo requests. Please wait a moment.',
        _ => 'Your photo question could not be completed. Please try again.',
      },
    ).map((event) {
      assertCurrentContext();
      return event;
    });
  }

  Future<Map<String, dynamic>> getMyLimits() async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/me/limits',
      options: _authOptions(),
    );
    return res.data ?? {};
  }

  Future<Map<String, dynamic>> joinTeam(String code) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/teams/join',
      data: {'code': code.toUpperCase()},
      options: _authOptions(),
    );
    return res.data ?? {};
  }

  Future<List<Map<String, dynamic>>> listTeams() async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/teams',
      options: _authOptions(),
    );
    return List<Map<String, dynamic>>.from(res.data?['teams'] ?? const []);
  }

  Future<Map<String, dynamic>> createTeam({
    required String name,
    required String program,
    String? customCategory,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/teams',
      data: {
        'name': name,
        'program': program,
        'rookie': false,
        if (program == 'custom') 'custom_category': customCategory,
      },
      options: _authOptions(),
    );
    return Map<String, dynamic>.from(res.data?['team'] ?? const {});
  }

  Future<Map<String, dynamic>> getTeamBoard(String teamId) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/teams/$teamId/board',
      options: _authOptions(),
    );
    return res.data ?? {};
  }

  Future<Map<String, dynamic>> getTeamWorkspace(String teamId) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/teams/$teamId/workspace',
      options: _authOptions(),
    );
    return res.data ?? {};
  }

  Future<Map<String, dynamic>> getTeamSpaces(String teamId) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/teams/$teamId/spaces',
      options: _authOptions(),
    );
    return res.data ?? {};
  }

  Future<Map<String, dynamic>> createTeamSpace(
    String teamId,
    String name,
  ) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/teams/$teamId/spaces',
      data: {'name': name},
      options: _authOptions(),
    );
    return res.data ?? {};
  }

  Future<Map<String, dynamic>> attachTeamSpace(
    String teamId,
    String spaceId,
  ) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/teams/$teamId/spaces/attach',
      data: {'space_id': spaceId},
      options: _authOptions(),
    );
    return res.data ?? {};
  }

  Future<void> detachTeamSpace(String teamId, String spaceId) async {
    await _dio.delete<Map<String, dynamic>>(
      '/teams/$teamId/spaces/$spaceId',
      options: _authOptions(),
    );
  }

  Future<Map<String, dynamic>> getTeamSpaceItems(
    String teamId,
    String spaceId,
  ) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/teams/$teamId/spaces/$spaceId/items',
      options: _authOptions(),
    );
    return res.data ?? {};
  }

  Future<InventoryItem> addTeamSpaceItem(
    String teamId,
    String spaceId,
    AddItemRequest item,
  ) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/teams/$teamId/spaces/$spaceId/items',
      data: item.toJson(),
      options: _authOptions(),
    );
    return InventoryItem.fromJson(res.data?['item'] ?? {});
  }

  Future<InventoryItem> updateTeamSpaceItem(
    String teamId,
    String spaceId,
    UpdateItemRequest request,
  ) async {
    final res = await _dio.patch<Map<String, dynamic>>(
      '/teams/$teamId/spaces/$spaceId/items/${request.itemId}',
      data: request.toJson(),
      options: _authOptions(),
    );
    return InventoryItem.fromJson(res.data?['item'] ?? {});
  }

  Future<void> deleteTeamSpaceItem(
    String teamId,
    String spaceId,
    String itemId,
  ) async {
    await _dio.delete<Map<String, dynamic>>(
      '/teams/$teamId/spaces/$spaceId/items/$itemId',
      options: _authOptions(),
    );
  }

  Future<List<Map<String, dynamic>>> getTeamMembers(String teamId) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/teams/$teamId/members',
      options: _authOptions(),
    );
    return List<Map<String, dynamic>>.from(res.data?['members'] ?? const []);
  }

  Future<void> updateTeamMemberRole(
    String teamId,
    String userId,
    String role,
  ) async {
    await _dio.patch<Map<String, dynamic>>(
      '/teams/$teamId/members/$userId',
      data: {'role': role},
      options: _authOptions(),
    );
  }

  Future<void> removeTeamMember(String teamId, String userId) async {
    await _dio.delete<Map<String, dynamic>>(
      '/teams/$teamId/members/$userId',
      options: _authOptions(),
    );
  }

  Future<String> rotateTeamJoinCode(String teamId) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/teams/$teamId/join-code/rotate',
      options: _authOptions(),
    );
    return res.data?['join_code']?.toString() ?? '';
  }

  Future<Map<String, dynamic>> getTeamInvite(String teamId) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/teams/$teamId/invite',
      options: _authOptions(),
    );
    return res.data ?? {};
  }

  Future<Map<String, dynamic>> emailTeamInvite(
    String teamId,
    String email,
  ) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/teams/$teamId/invite',
      data: {'email': email.trim()},
      options: _authOptions(),
    );
    return res.data ?? {};
  }

  Future<void> deleteTeam(String teamId) async {
    await _dio.delete<Map<String, dynamic>>(
      '/teams/$teamId',
      options: _authOptions(),
    );
  }

  Future<void> leaveTeam(String teamId) async {
    await _dio.delete<Map<String, dynamic>>(
      '/teams/$teamId/leave',
      options: _authOptions(),
    );
  }

  Future<List<Map<String, dynamic>>> getTeamActivity(String teamId) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/teams/$teamId/activity',
      options: _authOptions(),
    );
    return List<Map<String, dynamic>>.from(res.data?['activity'] ?? const []);
  }

  Future<Map<String, dynamic>> getTeamDocuments(String teamId) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/teams/$teamId/documents',
      options: _authOptions(),
    );
    return res.data ?? {};
  }

  Future<Map<String, dynamic>> uploadTeamDocument(
    String teamId,
    dio.MultipartFile file,
  ) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/teams/$teamId/documents',
      data: dio.FormData.fromMap({'file': file}),
      options: _authOptions().copyWith(
        receiveTimeout: const Duration(minutes: 2),
        sendTimeout: const Duration(minutes: 2),
      ),
    );
    return Map<String, dynamic>.from(res.data?['document'] ?? const {});
  }

  Future<String> openTeamDocumentUrl(String teamId, String documentId) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/teams/$teamId/documents/$documentId/open',
      options: _authOptions(),
    );
    return res.data?['url']?.toString() ?? '';
  }

  Future<void> deleteTeamDocument(String teamId, String documentId) async {
    await _dio.delete<void>(
      '/teams/$teamId/documents/$documentId',
      options: _authOptions(),
    );
  }

  Future<Map<String, dynamic>> getNotifications() async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/notifications',
      options: _authOptions(),
    );
    return res.data ?? {};
  }

  Future<void> markNotificationsRead() async {
    await _dio.post<Map<String, dynamic>>(
      '/notifications/read',
      options: _authOptions(),
    );
  }

  Future<Map<String, dynamic>?> syncNotificationStockRules(
    Map<String, int?> rules, {
    bool importOnly = false,
  }) async {
    try {
      final result = await collaboration(
        '/notifications/stock-rules',
        method: 'POST',
        data: {
          'rules': [
            for (final entry in rules.entries)
              {'item_id': entry.key, 'threshold': entry.value},
          ],
          'import_only': importOnly,
        },
      );
      return Map<String, dynamic>.from(result['rules'] as Map);
    } on dio.DioException catch (e) {
      // Older deployments do not expose the policy yet. All other failures
      // remain visible; a failed network write must never look successful.
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getNotificationPreferences() =>
      collaboration('/notifications/preferences');

  Future<Map<String, dynamic>> updateNotificationPreferences(
    int revision,
    Map<String, dynamic> changes,
  ) => collaboration(
    '/notifications/preferences',
    method: 'PATCH',
    data: {...changes, 'expected_revision': revision},
  );

  Future<void> dismissNotification(String id) async {
    await collaboration(
      '/notifications/${Uri.encodeComponent(id)}/dismiss',
      method: 'POST',
    );
  }

  Future<void> clearNotifications() async {
    await collaboration('/notifications/clear', method: 'POST');
  }

  Future<Map<String, dynamic>> createTeamBoardTask(
    String teamId, {
    required String title,
    String description = '',
    String taskType = 'task',
    String priority = 'normal',
    String? assignedTo,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/teams/$teamId/board',
      data: {
        'title': title,
        'description': description,
        'task_type': taskType,
        'priority': priority,
        if (assignedTo != null) 'assigned_to': assignedTo,
      },
      options: _authOptions(),
    );
    return Map<String, dynamic>.from(res.data?['task'] ?? const {});
  }

  Future<Map<String, dynamic>> updateTeamBoardTask(
    String teamId,
    String taskId,
    Map<String, dynamic> updates,
  ) async {
    final res = await _dio.patch<Map<String, dynamic>>(
      '/teams/$teamId/board/$taskId',
      data: updates,
      options: _authOptions(),
    );
    return Map<String, dynamic>.from(res.data?['task'] ?? const {});
  }

  Future<void> deleteTeamBoardTask(String teamId, String taskId) async {
    await _dio.delete<void>(
      '/teams/$teamId/board/$taskId',
      options: _authOptions(),
    );
  }

  // POST /checkouts/checkout
  Future<Map<String, dynamic>> checkoutItem({
    required String itemId,
    required String checkedOutBy,
    String? spaceName,
    String? dueBackAt,
    String? notes,
    int? checkoutQuantity,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/checkouts/checkout',
      data: {
        'item_id': itemId,
        'checked_out_by': checkedOutBy,
        if (spaceName != null) 'space_name': spaceName,
        if (dueBackAt != null) 'due_back_at': dueBackAt,
        if (notes != null) 'notes': notes,
        if (checkoutQuantity != null) 'checkout_quantity': checkoutQuantity,
      },
      options: _authOptions(),
    );
    return res.data ?? {};
  }

  Future<void> returnItem({required String checkoutId}) async {
    await _dio.post<Map<String, dynamic>>(
      '/checkouts/return',
      data: {'checkout_id': checkoutId},
      options: _authOptions(),
    );
  }

  Future<List<Map<String, dynamic>>> getActiveCheckouts() async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/checkouts/active',
      options: _authOptions(),
    );
    final data = res.data ?? {};
    return (data['checkouts'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> getItemCheckouts({
    required String itemId,
  }) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/checkouts/item/$itemId',
      options: _authOptions(),
    );
    final data = res.data ?? {};
    return (data['checkouts'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
  }

  Future<void> removeMember({
    required String shareId,
    required String memberId,
  }) async {
    await _dio.delete<void>(
      '/sharing/$shareId/members/$memberId',
      options: _authOptions(),
    );
  }

  Future<List<Map<String, dynamic>>> getShareCheckouts({
    required String shareId,
  }) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/checkouts/active',
      queryParameters: {'share_id': shareId},
      options: _authOptions(),
    );
    final data = res.data ?? {};
    return (data['checkouts'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
  }

  Future<SpaceCheckoutsResult> getSpaceCheckouts({
    required String shareId,
  }) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/checkouts/space',
      queryParameters: {'share_id': shareId},
      options: _authOptions(),
    );
    final data = res.data ?? {};
    return SpaceCheckoutsResult(
      active: (data['active'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>(),
      returned: (data['returned'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>(),
    );
  }

  Future<List<ActivityEntry>> getShareActivity({
    required String location,
    int limit = 30,
  }) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/activity/recent',
      queryParameters: {'location': location, 'limit': limit},
    );
    final data = res.data ?? {};
    final activities = (data['activities'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    return activities.map(ActivityEntry.fromJson).toList();
  }

  Future<List<Map<String, dynamic>>> listSpaces() async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/spaces',
      options: _authOptions(),
    );
    final data = res.data ?? {};
    return (data['spaces'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> createSpace({required String name}) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/spaces',
      data: <String, dynamic>{'name': name},
      options: _authOptions(),
    );
    final data = res.data ?? {};
    return (data['space'] as Map<String, dynamic>? ?? {});
  }

  Future<Map<String, dynamic>> renameSpace({
    required String spaceId,
    required String name,
  }) async {
    final res = await _dio.patch<Map<String, dynamic>>(
      '/spaces/$spaceId',
      data: <String, dynamic>{'name': name},
      options: _authOptions(),
    );
    final data = res.data ?? {};
    return (data['space'] as Map<String, dynamic>? ?? {});
  }

  Future<bool> deleteSpace({required String spaceId}) async {
    final res = await _dio.delete<Map<String, dynamic>>(
      '/spaces/$spaceId',
      options: _authOptions(),
    );
    final data = res.data ?? {};
    return data['deleted'] == true;
  }
}

/// Cancellation owns the HTTP client, including while waiting for headers.
Stream<AiStreamEvent> _sendAiRequest(
  http.BaseRequest request,
  String Function(int) errorMessage,
) {
  final client = assistantHttpClient();
  var ended = false, clientClosed = false;
  StreamSubscription<AiStreamEvent>? subscription;
  late StreamController<AiStreamEvent> controller;
  void closeClient() {
    if (!clientClosed) {
      clientClosed = true;
      client.close();
    }
  }

  void finish([Object? error, StackTrace? stack]) {
    if (ended) return;
    ended = true;
    closeClient();
    if (error != null) controller.addError(error, stack);
    unawaited(subscription?.cancel());
    unawaited(controller.close());
  }

  controller = StreamController<AiStreamEvent>(
    onListen: () async {
      try {
        final response = client is BackgroundHttpClient
            ? await client.send(request)
            : await client.send(request).timeout(const Duration(minutes: 2));
        if (ended) return;
        if (response.statusCode != 200) {
          throw AskRequestException(errorMessage(response.statusCode));
        }
        subscription = decodeAiCommandEvents(response.stream).listen(
          (event) {
            if (!ended) controller.add(event);
          },
          onError: finish,
          onDone: finish,
        );
        if (controller.isPaused) subscription!.pause();
      } catch (error, stack) {
        finish(error, stack);
      }
    },
    onPause: () => subscription?.pause(),
    onResume: () => subscription?.resume(),
    onCancel: () {
      ended = true;
      closeClient();
      return subscription?.cancel();
    },
  );
  return controller.stream;
}

class AiStreamEvent {
  AiStreamEvent({
    required this.type,
    this.message,
    this.delta,
    this.tool,
    this.result,
    this.assistantMessage,
    this.conversationId,
    this.messageId,
    this.createdAt,
    this.answerContext,
    this.navHint,
  });

  final String type;
  final String? message;
  final String? delta;
  final String? tool;
  final Object? result;
  final String? assistantMessage;
  final String? conversationId;
  final String? messageId;
  final DateTime? createdAt;
  final AskAnswerContext? answerContext;
  final Map<String, dynamic>? navHint;

  factory AiStreamEvent.fromJson(Map<String, dynamic> json) {
    return AiStreamEvent(
      type:
          (json['type'] ??
                  (json.containsKey('error')
                      ? 'error'
                      : json.containsKey('content')
                      ? 'delta'
                      : ''))
              .toString(),
      message: json['message']?.toString(),
      delta: (json['delta'] ?? json['content'])?.toString(),
      tool: json['tool']?.toString(),
      result: json['result'],
      assistantMessage: json['assistant_message']?.toString(),
      conversationId: json['conversation_id']?.toString(),
      messageId: json['message_id']?.toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      answerContext: json['answer_context'] is Map<String, dynamic>
          ? AskAnswerContext.fromJson(
              json['answer_context'] as Map<String, dynamic>,
            )
          : null,
      navHint: json['nav_hint'] is Map<String, dynamic>
          ? json['nav_hint'] as Map<String, dynamic>
          : null,
    );
  }
}

Stream<AiStreamEvent> decodeAiCommandEvents(Stream<List<int>> bytes) {
  final data = <String>[];
  StreamSubscription<String>? subscription;
  var ended = false;
  late StreamController<AiStreamEvent> controller;
  void finish([Object? error, StackTrace? stack]) {
    if (ended) return;
    ended = true;
    if (error != null) controller.addError(error, stack);
    unawaited(subscription?.cancel());
    unawaited(controller.close());
  }

  void consume() {
    if (ended || data.isEmpty) return;
    final payload = data.join('\n');
    data.clear();
    try {
      if (payload == '[DONE]') {
        throw const AskRequestException(
          'This response was interrupted. Please retry.',
        );
      }
      final decoded = json.decode(payload);
      if (decoded is! Map<String, dynamic>) return;
      final event = AiStreamEvent.fromJson(decoded);
      if (event.type == 'error') {
        throw AskRequestException(switch (decoded['code']) {
          'photo_timeout' =>
            'Photo analysis took too long. Try a clearer, closer photo.',
          'photo_failed' =>
            'Your photo could not be analyzed. Please try again.',
          'history_save_failed' =>
            'I could not save this reply. Retry to check the result of this request.',
          'world_chat_failed' =>
            'I could not finish this response. Retry to check the result of this request.',
          _ => 'This response was interrupted. Please retry.',
        });
      }
      controller.add(event);
      if (event.type == 'done') finish();
    } catch (error, stack) {
      finish(error, stack);
    }
  }

  controller = StreamController<AiStreamEvent>(
    onListen: () {
      subscription = bytes
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .timeout(const Duration(minutes: 2))
          .listen(
            (line) {
              if (ended) return;
              if (line.startsWith('data:')) {
                data.add(line.substring(5).trimLeft());
              } else if (line.isEmpty) {
                consume();
              }
            },
            onError: finish,
            onDone: () {
              consume();
              if (!ended) {
                finish(
                  const AskRequestException(
                    'This response was interrupted. Please retry.',
                  ),
                );
              }
            },
          );
    },
    onCancel: () {
      ended = true;
      return subscription?.cancel();
    },
  );
  return controller.stream;
}

class ConversationSummary {
  ConversationSummary({
    required this.id,
    required this.title,
    required this.updatedAt,
    required this.createdAt,
  });

  final String id;
  final String title;
  final DateTime updatedAt;
  final DateTime createdAt;

  factory ConversationSummary.fromJson(Map<String, dynamic> json) {
    return ConversationSummary(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      updatedAt:
          DateTime.tryParse((json['updated_at'] ?? '').toString()) ??
          DateTime.now(),
      createdAt:
          DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

class ConversationMessage {
  ConversationMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.createdAt,
    this.answerContext,
  });

  final String id;
  final String role;
  final String content;
  final DateTime createdAt;
  final AskAnswerContext? answerContext;

  factory ConversationMessage.fromJson(Map<String, dynamic> json) {
    return ConversationMessage(
      id: (json['id'] ?? '').toString(),
      role: (json['role'] ?? '').toString(),
      content: (json['content'] ?? '').toString(),
      answerContext: json['answer_context'] is Map<String, dynamic>
          ? AskAnswerContext.fromJson(
              json['answer_context'] as Map<String, dynamic>,
            )
          : null,
      createdAt:
          DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

class ConversationDetail {
  ConversationDetail({required this.conversation, required this.messages});

  final ConversationSummary conversation;
  final List<ConversationMessage> messages;
}

class ActivityEntry {
  ActivityEntry({
    required this.activityId,
    required this.summary,
    required this.createdAt,
  });

  final String activityId;
  final String summary;
  final DateTime createdAt;

  factory ActivityEntry.fromJson(Map<String, dynamic> json) {
    return ActivityEntry(
      activityId: (json['activity_id'] ?? '').toString(),
      summary: (json['summary'] ?? '').toString(),
      createdAt:
          DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

class DocumentEntry {
  DocumentEntry({
    required this.documentId,
    required this.filename,
    required this.displayName,
    required this.mimeType,
    required this.url,
    required this.createdAt,
  });

  final String documentId;
  final String filename;
  final String? displayName;
  final String? mimeType;
  final String? url;
  final DateTime createdAt;

  factory DocumentEntry.fromJson(Map<String, dynamic> json) {
    final storagePath = (json['storage_path'] ?? '').toString();
    final docId = (json['document_id'] ?? '').toString();
    return DocumentEntry(
      documentId: storagePath.isNotEmpty ? storagePath : docId,
      filename: (json['filename'] ?? '').toString(),
      displayName: (json['display_name'] ?? '').toString().trim().isEmpty
          ? null
          : json['display_name']?.toString(),
      mimeType: json['mime_type']?.toString(),
      url: json['url']?.toString(),
      createdAt:
          DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

class SpreadsheetImportResult {
  SpreadsheetImportResult({
    required this.inserted,
    required this.failures,
    required this.totalFound,
  });

  final int inserted;
  final int failures;
  final int totalFound;

  factory SpreadsheetImportResult.fromJson(Map<String, dynamic> json) {
    int count(String key) {
      final value = json[key];
      return value is num ? value.toInt() : int.tryParse('$value') ?? 0;
    }

    return SpreadsheetImportResult(
      inserted: count('inserted'),
      failures: count('failures'),
      totalFound: count('total_found'),
    );
  }
}

class BomAnalysisResult {
  BomAnalysisResult({
    required this.location,
    required this.summary,
    required this.items,
  });
  final String location;
  final BomAnalysisSummary summary;
  final List<BomAnalysisItem> items;

  factory BomAnalysisResult.fromJson(Map<String, dynamic> json) =>
      BomAnalysisResult(
        location: (json['location'] ?? '').toString(),
        summary: BomAnalysisSummary.fromJson(
          (json['summary'] as Map<String, dynamic>?) ?? const {},
        ),
        items: ((json['items'] as List<dynamic>?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(BomAnalysisItem.fromJson)
            .toList(),
      );
}

class BomAnalysisSummary {
  BomAnalysisSummary({
    required this.totalLines,
    required this.readyLines,
    required this.partialLines,
    required this.missingLines,
    required this.readinessPercent,
  });
  final int totalLines,
      readyLines,
      partialLines,
      missingLines,
      readinessPercent;

  factory BomAnalysisSummary.fromJson(Map<String, dynamic> json) {
    int number(String key) => (json[key] as num?)?.toInt() ?? 0;
    return BomAnalysisSummary(
      totalLines: number('total_lines'),
      readyLines: number('ready_lines'),
      partialLines: number('partial_lines'),
      missingLines: number('missing_lines'),
      readinessPercent: number('readiness_percent'),
    );
  }
}

class BomAnalysisItem {
  BomAnalysisItem({
    required this.name,
    required this.partNumber,
    required this.brand,
    required this.requiredQuantity,
    required this.availableQuantity,
    required this.missingQuantity,
    required this.reservedQuantity,
    required this.unreservedAvailableQuantity,
    required this.status,
  });
  final String name, status;
  final String? partNumber, brand;
  final int requiredQuantity,
      availableQuantity,
      missingQuantity,
      reservedQuantity,
      unreservedAvailableQuantity;

  factory BomAnalysisItem.fromJson(Map<String, dynamic> json) {
    int number(String key) => (json[key] as num?)?.toInt() ?? 0;
    String? optional(String key) {
      final value = (json[key] ?? '').toString().trim();
      return value.isEmpty ? null : value;
    }

    return BomAnalysisItem(
      name: (json['name'] ?? 'Unnamed item').toString(),
      partNumber: optional('part_number'),
      brand: optional('brand'),
      requiredQuantity: number('required_quantity'),
      availableQuantity: number('available_quantity'),
      missingQuantity: number('missing_quantity'),
      reservedQuantity: number('reserved_quantity'),
      unreservedAvailableQuantity: number('unreserved_available_quantity'),
      status: (json['status'] ?? 'missing').toString(),
    );
  }
}

class ProjectKitSummary {
  ProjectKitSummary({
    required this.id,
    required this.name,
    required this.location,
    required this.updatedAt,
  });
  final String id, name, location;
  final DateTime updatedAt;
  factory ProjectKitSummary.fromJson(Map<String, dynamic> json) =>
      ProjectKitSummary(
        id: (json['id'] ?? '').toString(),
        name: (json['name'] ?? 'Untitled Project').toString(),
        location: (json['location'] ?? '').toString(),
        updatedAt:
            DateTime.tryParse((json['updated_at'] ?? '').toString()) ??
            DateTime.now(),
      );
}

class ProjectKitDetail extends ProjectKitSummary {
  ProjectKitDetail({
    required super.id,
    required super.name,
    required super.location,
    required super.updatedAt,
    required this.summary,
    required this.items,
    required this.canReserve,
  });
  final BomAnalysisSummary summary;
  final List<BomAnalysisItem> items;
  final bool canReserve;
  factory ProjectKitDetail.fromJson(Map<String, dynamic> json) {
    final base = ProjectKitSummary.fromJson(json);
    return ProjectKitDetail(
      id: base.id,
      name: base.name,
      location: base.location,
      updatedAt: base.updatedAt,
      summary: BomAnalysisSummary.fromJson(
        (json['summary'] as Map<String, dynamic>?) ?? const {},
      ),
      canReserve: json['can_reserve'] != false,
      items: ((json['items'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(BomAnalysisItem.fromJson)
          .toList(),
    );
  }
}

class UploadDocumentResult {
  UploadDocumentResult({required this.filename, required this.activitySummary});

  final String filename;
  final String activitySummary;

  factory UploadDocumentResult.fromJson(Map<String, dynamic> json) {
    final doc = (json['document'] as Map<String, dynamic>? ?? {});
    return UploadDocumentResult(
      filename: (doc['filename'] ?? '').toString(),
      activitySummary: (json['activity_summary'] ?? '').toString(),
    );
  }
}

class BarcodeLookupResult {
  BarcodeLookupResult({
    this.name,
    this.brand,
    this.model,
    this.category,
    this.imageUrl,
    this.foundInInventory = false,
    this.existingItem,
  });

  final String? name;
  final String? brand;
  final String? model;
  final String? category;
  final String? imageUrl;
  final bool foundInInventory;
  final Map<String, dynamic>? existingItem;

  factory BarcodeLookupResult.fromJson(Map<String, dynamic> json) {
    return BarcodeLookupResult(
      name: json['name']?.toString(),
      brand: json['brand']?.toString(),
      model: json['model']?.toString(),
      category: json['category']?.toString(),
      imageUrl: json['image_url']?.toString(),
      foundInInventory: json['found_in_inventory'] == true,
      existingItem: json['existing_item'] as Map<String, dynamic>?,
    );
  }
}

class ImportedItemField {
  const ImportedItemField({required this.name, required this.value});
  final String name;
  final dynamic value;

  String get displayValue => value == null || value == ''
      ? 'Empty'
      : value is Map || value is List
      ? jsonEncode(value)
      : value.toString();
}

class ImportedItemData {
  const ImportedItemData({
    required this.filename,
    required this.sheet,
    required this.fields,
  });
  final String filename;
  final String sheet;
  final List<ImportedItemField> fields;

  factory ImportedItemData.fromJson(Map<String, dynamic> json) =>
      ImportedItemData(
        filename: (json['filename'] ?? '').toString(),
        sheet: (json['sheet'] ?? '').toString(),
        fields: (json['fields'] as List? ?? const [])
            .whereType<Map>()
            .map(
              (field) => ImportedItemField(
                name: (field['name'] ?? '').toString(),
                value: field['value'],
              ),
            )
            .toList(),
      );
}

class InventoryItem {
  /// Use stable IDs whenever both the item and the selected Space have one.
  /// Older records identify their Space by location within the scoped inventory.
  bool belongsToSpace(String? selectedId, String selectedName) {
    if (selectedId != null &&
        selectedId.isNotEmpty &&
        spaceId?.isNotEmpty == true) {
      return spaceId == selectedId;
    }
    return location == selectedName;
  }

  InventoryItem({
    required this.itemId,
    required this.name,
    required this.category,
    required this.quantity,
    required this.location,
    required this.createdAt,
    this.spaceId,
    this.imageUrl,
    this.barcode,
    this.purchaseSource,
    this.notes,
    this.subcategory,
    this.brand,
    this.partNumber,
    this.tags,
    this.confidence,
    this.catalogId,
    this.importData,
    this.unitPrice,
    this.currency,
    this.expiresOn,
    this.reorderEnabled = false,
    this.reorderThreshold,
    this.reorderQuantity,
  });

  final double? unitPrice;
  final String? currency, expiresOn;
  final bool reorderEnabled;
  final int? reorderThreshold, reorderQuantity;
  final String itemId;
  final String name;
  final String category;
  final int quantity;
  final String location;
  final String? spaceId;
  final String? imageUrl;
  final String? barcode;
  final String? purchaseSource;
  final String? notes;
  final String? subcategory;
  final String? brand;
  final String? partNumber;
  final List<String>? tags;
  final double? confidence;
  final String? catalogId;
  final ImportedItemData? importData;
  final DateTime createdAt;

  /// Search the details users can actually see, including imported columns.
  int searchScore(String query) => scoreItemSearch(
    query: query,
    name: name,
    identifiers: [partNumber ?? '', barcode ?? ''],
    fields: [
      name,
      partNumber ?? '',
      barcode ?? '',
      category,
      location,
      brand ?? '',
      subcategory ?? '',
      notes ?? '',
      purchaseSource ?? '',
      ...?tags,
      ...?importData?.fields
          .where((field) => field.value != null)
          .map((field) => field.displayValue),
    ],
  );

  /// The identifier users scan first in inventory lists. Catalogued parts are
  /// commonly organized by part number, so prefer it whenever one is present.
  String get displayName {
    final part = partNumber?.trim() ?? '';
    return part.isNotEmpty ? part : name;
  }

  /// The human-readable description shown below the primary identifier.
  String? get displayDescription {
    final part = partNumber?.trim() ?? '';
    final description = name.trim();
    return part.isNotEmpty && description.isNotEmpty ? description : null;
  }

  factory InventoryItem.fromJson(Map<String, dynamic> json) {
    return InventoryItem(
      unitPrice: double.tryParse('${json['unit_price'] ?? ''}'),
      currency: json['currency']?.toString(),
      expiresOn: json['expires_on']?.toString(),
      reorderEnabled: json['reorder_enabled'] == true,
      reorderThreshold: (json['reorder_threshold'] as num?)?.toInt(),
      reorderQuantity: (json['reorder_quantity'] as num?)?.toInt(),
      itemId: (json['item_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      quantity: (json['quantity'] is num)
          ? (json['quantity'] as num).toInt()
          : int.tryParse((json['quantity'] ?? '0').toString()) ?? 0,
      location: (json['location'] ?? '').toString(),
      spaceId: json['space_id']?.toString(),
      imageUrl: json['image_url']?.toString(),
      barcode: json['barcode']?.toString(),
      purchaseSource: json['purchase_source']?.toString(),
      notes: json['notes']?.toString(),
      subcategory: json['subcategory']?.toString(),
      brand: json['brand']?.toString(),
      partNumber: json['part_number']?.toString(),
      tags: (json['tags'] as List<dynamic>?)?.map((e) => e.toString()).toList(),
      confidence: (json['confidence'] is num)
          ? (json['confidence'] as num).toDouble()
          : double.tryParse((json['confidence'] ?? '').toString()),
      catalogId: json['catalog_id']?.toString(),
      importData: json['import_data'] is Map
          ? ImportedItemData.fromJson(
              Map<String, dynamic>.from(json['import_data'] as Map),
            )
          : null,
      createdAt:
          DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

class ItemPhoto {
  const ItemPhoto({
    required this.photoId,
    required this.imageUrl,
    required this.isPrimary,
    this.createdAt,
  });

  final String photoId;
  final String imageUrl;
  final bool isPrimary;
  final DateTime? createdAt;

  factory ItemPhoto.fromJson(Map<String, dynamic> json) {
    return ItemPhoto(
      photoId: (json['photo_id'] ?? '').toString(),
      imageUrl: (json['image_url'] ?? '').toString(),
      isPrimary: json['is_primary'] == true,
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()),
    );
  }
}

class ItemPhotoMutationResult {
  const ItemPhotoMutationResult({required this.item, required this.photos});

  final InventoryItem item;
  final List<ItemPhoto> photos;

  factory ItemPhotoMutationResult.fromJson(Map<String, dynamic> json) {
    return ItemPhotoMutationResult(
      item: InventoryItem.fromJson(
        Map<String, dynamic>.from(json['item'] as Map? ?? const {}),
      ),
      photos: (json['photos'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ItemPhoto.fromJson)
          .toList(),
    );
  }
}

class AddItemRequest {
  AddItemRequest({
    required this.name,
    required this.category,
    required this.quantity,
    required this.location,
    this.imageUrl,
    this.barcode,
    this.purchaseSource,
    this.notes,
  });

  final String name;
  final String category;
  final int quantity;
  final String location;
  final String? imageUrl;
  final String? barcode;
  final String? purchaseSource;
  final String? notes;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'name': name,
      'category': category,
      'quantity': quantity,
      'location': location,
      if (imageUrl != null) 'image_url': imageUrl,
      if (barcode != null) 'barcode': barcode,
      if (purchaseSource != null) 'purchase_source': purchaseSource,
      if (notes != null) 'notes': notes,
    };
  }
}

class UpdateItemRequest {
  UpdateItemRequest({
    required this.itemId,
    this.name,
    this.category,
    this.quantity,
    this.location,
    this.imageUrl,
    this.barcode,
    this.purchaseSource,
    this.brand,
    this.partNumber,
    this.subcategory,
    this.tags,
    this.notes,
  });

  final String itemId;
  final String? name;
  final String? category;
  final int? quantity;
  final String? location;
  final String? imageUrl;
  final String? barcode;
  final String? purchaseSource;
  final String? brand;
  final String? partNumber;
  final String? subcategory;
  final List<String>? tags;
  final String? notes;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'item_id': itemId,
      if (name != null) 'name': name,
      if (category != null) 'category': category,
      if (quantity != null) 'quantity': quantity,
      if (location != null) 'location': location,
      if (imageUrl != null) 'image_url': imageUrl,
      if (barcode != null) 'barcode': barcode,
      if (purchaseSource != null) 'purchase_source': purchaseSource,
      if (brand != null) 'brand': brand,
      if (partNumber != null) 'part_number': partNumber,
      if (subcategory != null) 'subcategory': subcategory,
      if (tags != null) 'tags': tags,
      if (notes != null) 'notes': notes,
    };
  }
}

class SearchItemsResult {
  SearchItemsResult({required this.items, required this.parsed});

  final List<InventoryItem> items;
  final Map<String, dynamic> parsed;
}

class ExtractedInventoryItem {
  ExtractedInventoryItem({
    required this.name,
    required this.category,
    required this.quantity,
    this.subcategory,
    this.brand,
    this.partNumber,
    this.barcode,
    this.tags,
    this.confidence,
    this.imageUrl,
    this.sourceFrameUrl,
    this.notes,
    this.location,
    this.catalogMatch,
    this.scanEvidence,
    this.reviewId,
    this.reviewStatus,
    this.reviewToken,
  });

  String name;
  String category;
  int quantity;
  String? subcategory;
  String? brand;
  String? partNumber;
  String? barcode;
  List<String>? tags;
  double? confidence;
  String? imageUrl;
  String? sourceFrameUrl;
  String? notes;
  String? location;
  VerifiedCatalogMatch? catalogMatch;
  ScanEvidence? scanEvidence;
  String? reviewId;
  String? reviewStatus;
  String? reviewToken;

  bool get needsReview => scanEvidence?.needsReview == true;
  bool get isPendingReview =>
      needsReview && reviewId != null && reviewStatus == 'pending';

  factory ExtractedInventoryItem.fromJson(Map<String, dynamic> json) {
    return ExtractedInventoryItem(
      name: (json['name'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      subcategory: json['subcategory']?.toString(),
      quantity: (json['quantity'] is num)
          ? (json['quantity'] as num).toInt()
          : int.tryParse((json['quantity'] ?? '1').toString()) ?? 1,
      brand: json['brand']?.toString(),
      partNumber: json['part_number']?.toString(),
      barcode: json['barcode']?.toString(),
      tags: (json['tags'] as List<dynamic>?)?.map((e) => e.toString()).toList(),
      confidence: (json['confidence'] is num)
          ? (json['confidence'] as num).toDouble()
          : double.tryParse((json['confidence'] ?? '').toString()),
      imageUrl: json['image_url']?.toString(),
      sourceFrameUrl: json['source_frame_url']?.toString(),
      notes: json['notes']?.toString(),
      location: json['location']?.toString(),
      catalogMatch: json['catalog_match'] is Map<String, dynamic>
          ? VerifiedCatalogMatch.fromJson(
              json['catalog_match'] as Map<String, dynamic>,
            )
          : null,
      scanEvidence: json['scan_evidence'] is Map
          ? ScanEvidence.fromJson(
              Map<String, dynamic>.from(json['scan_evidence'] as Map),
            )
          : null,
      reviewId: json['review_id']?.toString(),
      reviewStatus: json['review_status']?.toString(),
      reviewToken: json['review_token']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'name': name,
      'category': category,
      'quantity': quantity,
      if (subcategory != null) 'subcategory': subcategory,
      if (brand != null) 'brand': brand,
      if (partNumber != null) 'part_number': partNumber,
      if (barcode != null) 'barcode': barcode,
      if (tags != null) 'tags': tags,
      if (confidence != null) 'confidence': confidence,
      if (imageUrl != null) 'image_url': imageUrl,
      if (sourceFrameUrl != null) 'source_frame_url': sourceFrameUrl,
      if (notes != null) 'notes': notes,
      if (location != null) 'location': location,
      if (catalogMatch != null)
        'catalog_match': {
          'catalog_id': catalogMatch!.catalogId,
          'verified': catalogMatch!.verified,
        },
      if (scanEvidence != null) 'scan_evidence': scanEvidence!.toJson(),
      if (reviewId != null) 'review_id': reviewId,
      if (reviewStatus != null) 'review_status': reviewStatus,
      if (reviewToken != null) 'review_token': reviewToken,
    };
  }

  Map<String, dynamic> toReviewJson() {
    return <String, dynamic>{
      'name': name,
      'category': category,
      'quantity': quantity,
      if (subcategory != null) 'subcategory': subcategory,
      if (brand != null) 'brand': brand,
      if (partNumber != null) 'part_number': partNumber,
      if (barcode != null) 'barcode': barcode,
      if (tags != null) 'tags': tags,
      if (confidence != null) 'confidence': confidence,
      if (imageUrl != null) 'image_url': imageUrl,
      if (notes != null) 'notes': notes,
      'location': (location ?? '').trim().isEmpty ? 'Unsorted' : location,
    };
  }
}

class ScanEvidence {
  const ScanEvidence({
    this.quantityBasis,
    this.quantityUnit,
    this.quantityNote,
    this.quantityConfidence,
    this.groupedObservations,
    this.identificationReasoning,
    this.identityConfidence,
    this.ocrText,
    this.ocrConfidence,
    this.lengthMm,
    this.widthMm,
    this.measurementConfidence,
    this.measurementMethod,
    this.measurementAssumption,
    this.barcodeSymbology,
    this.barcodeConfidence,
    this.detectionConfidence,
    this.reviewReasons = const [],
    this.warnings = const [],
    this.needsReview = false,
  });

  final String? quantityBasis;
  final String? quantityUnit;
  final String? quantityNote;
  final double? quantityConfidence;
  final int? groupedObservations;
  bool get quantityMissing =>
      quantityBasis != 'user_confirmed' &&
      (quantityBasis == 'unknown' ||
          reviewReasons.any(
            (r) => r.contains('Quantity is a candidate placeholder'),
          ));
  ScanEvidence confirmedQuantity() => ScanEvidence.fromJson({
    ...toJson(),
    'quantity_basis': 'user_confirmed',
    'quantity_confidence': null,
  });
  final String? identificationReasoning;
  final double? identityConfidence;
  final String? ocrText;
  final double? ocrConfidence;
  final double? lengthMm;
  final double? widthMm;
  final String? measurementConfidence;
  final String? measurementMethod;
  final String? measurementAssumption;
  final String? barcodeSymbology;
  final double? barcodeConfidence;
  final double? detectionConfidence;
  final List<String> reviewReasons;
  final List<String> warnings;
  final bool needsReview;

  static double? _number(dynamic value) => value is num
      ? value.toDouble()
      : double.tryParse((value ?? '').toString());

  factory ScanEvidence.fromJson(Map<String, dynamic> json) {
    return ScanEvidence(
      quantityBasis: json['quantity_basis']?.toString(),
      quantityUnit: json['quantity_unit']?.toString(),
      quantityNote: json['quantity_note']?.toString(),
      quantityConfidence: _number(json['quantity_confidence']),
      groupedObservations: (json['grouped_observations'] as num?)?.toInt(),
      identificationReasoning: json['identification_reasoning']?.toString(),
      identityConfidence: _number(json['identity_confidence']),
      ocrText: json['ocr_text']?.toString(),
      ocrConfidence: _number(json['ocr_confidence']),
      lengthMm: _number(json['length_mm']),
      widthMm: _number(json['width_mm']),
      measurementConfidence: json['measurement_confidence']?.toString(),
      measurementMethod: json['measurement_method']?.toString(),
      measurementAssumption: json['measurement_assumption']?.toString(),
      barcodeSymbology: json['barcode_symbology']?.toString(),
      barcodeConfidence: _number(json['barcode_confidence']),
      detectionConfidence: _number(json['detection_confidence']),
      reviewReasons: (json['review_reasons'] as List<dynamic>? ?? const [])
          .map((value) => value.toString())
          .toList(),
      warnings: (json['warnings'] as List<dynamic>? ?? const [])
          .map((value) => value.toString())
          .toList(),
      needsReview: json['needs_review'] == true,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    if (quantityBasis != null) 'quantity_basis': quantityBasis,
    if (quantityUnit != null) 'quantity_unit': quantityUnit,
    if (quantityNote != null) 'quantity_note': quantityNote,
    if (quantityConfidence != null) 'quantity_confidence': quantityConfidence,
    if (groupedObservations != null)
      'grouped_observations': groupedObservations,
    if (identificationReasoning != null)
      'identification_reasoning': identificationReasoning,
    if (identityConfidence != null) 'identity_confidence': identityConfidence,
    if (ocrText != null) 'ocr_text': ocrText,
    if (ocrConfidence != null) 'ocr_confidence': ocrConfidence,
    if (lengthMm != null) 'length_mm': lengthMm,
    if (widthMm != null) 'width_mm': widthMm,
    if (measurementConfidence != null)
      'measurement_confidence': measurementConfidence,
    if (measurementMethod != null) 'measurement_method': measurementMethod,
    if (measurementAssumption != null)
      'measurement_assumption': measurementAssumption,
    if (barcodeSymbology != null) 'barcode_symbology': barcodeSymbology,
    if (barcodeConfidence != null) 'barcode_confidence': barcodeConfidence,
    if (detectionConfidence != null)
      'detection_confidence': detectionConfidence,
    'review_reasons': reviewReasons,
    'warnings': warnings,
    'needs_review': needsReview,
  };
}

class ReviewItem extends ExtractedInventoryItem {
  ReviewItem({
    required this.id,
    required this.status,
    required super.name,
    required super.category,
    required super.quantity,
    super.subcategory,
    super.brand,
    super.partNumber,
    super.barcode,
    super.tags,
    super.confidence,
    super.imageUrl,
    super.sourceFrameUrl,
    super.notes,
    super.location,
    super.catalogMatch,
    super.scanEvidence,
    this.createdAt,
  }) : super(reviewId: id, reviewStatus: status);

  final String id;
  final String status;
  final DateTime? createdAt;

  factory ReviewItem.fromJson(Map<String, dynamic> json) {
    final item = ExtractedInventoryItem.fromJson({
      ...json,
      'review_id': json['review_id'],
      'review_status': json['status'],
    });
    return ReviewItem(
      id: (json['review_id'] ?? '').toString(),
      status: (json['status'] ?? 'pending').toString(),
      name: item.name,
      category: item.category,
      quantity: item.quantity,
      subcategory: item.subcategory,
      brand: item.brand,
      partNumber: item.partNumber,
      barcode: item.barcode,
      tags: item.tags,
      confidence: item.confidence,
      imageUrl: item.imageUrl,
      sourceFrameUrl: item.sourceFrameUrl,
      notes: item.notes,
      location: item.location,
      catalogMatch: item.catalogMatch,
      scanEvidence: item.scanEvidence,
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()),
    );
  }
}

class ReviewQueueResult {
  const ReviewQueueResult({required this.items, required this.pendingCount});

  final List<ReviewItem> items;
  final int pendingCount;

  factory ReviewQueueResult.fromJson(Map<String, dynamic> json) {
    return ReviewQueueResult(
      items: (json['items'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ReviewItem.fromJson)
          .toList(),
      pendingCount: (json['pending_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class VerifiedCatalogMatch {
  const VerifiedCatalogMatch({
    required this.catalogId,
    required this.verified,
    required this.source,
    this.productUrl,
    this.specifications = const {},
    this.compatibility = const {},
  });

  final bool verified;
  final String catalogId;
  final String source;
  final String? productUrl;
  final Map<String, dynamic> specifications;
  final Map<String, dynamic> compatibility;

  factory VerifiedCatalogMatch.fromJson(Map<String, dynamic> json) {
    return VerifiedCatalogMatch(
      catalogId: (json['catalog_id'] ?? '').toString(),
      verified: json['verified'] == true,
      source: (json['source'] ?? '').toString(),
      productUrl: json['product_url']?.toString(),
      specifications: json['specifications'] is Map
          ? Map<String, dynamic>.from(json['specifications'] as Map)
          : const {},
      compatibility: json['compatibility'] is Map
          ? Map<String, dynamic>.from(json['compatibility'] as Map)
          : const {},
    );
  }
}

class VerifiedCatalogPart {
  const VerifiedCatalogPart({
    required this.catalogId,
    required this.name,
    required this.brand,
    required this.partNumber,
    required this.specifications,
    required this.compatibility,
    this.description,
    this.productUrl,
  });

  final String catalogId;
  final String name;
  final String brand;
  final String partNumber;
  final String? description;
  final String? productUrl;
  final Map<String, dynamic> specifications;
  final Map<String, dynamic> compatibility;

  factory VerifiedCatalogPart.fromJson(Map<String, dynamic> json) {
    return VerifiedCatalogPart(
      catalogId: (json['catalog_id'] ?? '').toString(),
      name: (json['canonical_name'] ?? '').toString(),
      brand: (json['brand'] ?? '').toString(),
      partNumber: (json['part_number'] ?? '').toString(),
      description: json['description']?.toString(),
      productUrl: json['product_url']?.toString(),
      specifications: json['specifications'] is Map
          ? Map<String, dynamic>.from(json['specifications'] as Map)
          : const {},
      compatibility: json['compatibility'] is Map
          ? Map<String, dynamic>.from(json['compatibility'] as Map)
          : const {},
    );
  }
}

class CompatibleCatalogPart {
  const CompatibleCatalogPart({
    required this.catalogId,
    required this.name,
    required this.brand,
    required this.partNumber,
    required this.sharedInterfaces,
    this.productUrl,
  });

  final String catalogId;
  final String name;
  final String brand;
  final String partNumber;
  final String? productUrl;
  final List<String> sharedInterfaces;

  factory CompatibleCatalogPart.fromJson(Map<String, dynamic> json) {
    return CompatibleCatalogPart(
      catalogId: (json['catalog_id'] ?? '').toString(),
      name: (json['canonical_name'] ?? '').toString(),
      brand: (json['brand'] ?? '').toString(),
      partNumber: (json['part_number'] ?? '').toString(),
      productUrl: json['product_url']?.toString(),
      sharedInterfaces:
          (json['shared_interfaces'] as List<dynamic>? ?? const [])
              .map((value) => value.toString())
              .toList(),
    );
  }
}

class CatalogCompatibilityResult {
  const CatalogCompatibilityResult({
    required this.interfaces,
    required this.matches,
  });

  final List<String> interfaces;
  final List<CompatibleCatalogPart> matches;

  factory CatalogCompatibilityResult.fromJson(Map<String, dynamic> json) {
    return CatalogCompatibilityResult(
      interfaces: (json['interfaces'] as List<dynamic>? ?? const [])
          .map((value) => value.toString())
          .toList(),
      matches: (json['matches'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(CompatibleCatalogPart.fromJson)
          .toList(),
    );
  }
}

class MultiExtractSummary {
  MultiExtractSummary({required this.totalDetected, required this.categories});

  final int totalDetected;
  final Map<String, int> categories;

  factory MultiExtractSummary.fromJson(Map<String, dynamic> json) {
    final raw =
        (json['categories'] as Map<String, dynamic>? ??
        const <String, dynamic>{});
    return MultiExtractSummary(
      totalDetected: (json['total_detected'] is num)
          ? (json['total_detected'] as num).toInt()
          : int.tryParse((json['total_detected'] ?? '0').toString()) ?? 0,
      categories: raw.map(
        (k, v) => MapEntry(
          k,
          (v is num) ? v.toInt() : int.tryParse(v.toString()) ?? 0,
        ),
      ),
    );
  }
}

class MultiExtractResult {
  MultiExtractResult({required this.items, required this.summary});

  final List<ExtractedInventoryItem> items;
  final MultiExtractSummary summary;

  factory MultiExtractResult.fromJson(Map<String, dynamic> json) {
    final items = (json['items'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    final summary =
        (json['summary'] as Map<String, dynamic>? ?? const <String, dynamic>{});
    return MultiExtractResult(
      items: items.map(ExtractedInventoryItem.fromJson).toList(),
      summary: MultiExtractSummary.fromJson(summary),
    );
  }
}

class BulkCreateResult {
  BulkCreateResult({
    required this.inserted,
    required this.failures,
    this.acceptedIndices,
  });

  final List<InventoryItem> inserted;
  final List<Map<String, dynamic>> failures;
  final List<int>? acceptedIndices;

  Set<int> confirmedIndices(int submittedCount) {
    final indices = acceptedIndices;
    if (indices == null) {
      return failures.isEmpty && inserted.length == submittedCount
          ? Set<int>.from(List.generate(submittedCount, (index) => index))
          : <int>{};
    }
    final accepted = indices.toSet();
    if (accepted.length != indices.length ||
        accepted.length != inserted.length ||
        accepted.any((index) => index < 0 || index >= submittedCount) ||
        failures.any((failure) => accepted.contains(failure['index']))) {
      throw const FormatException(
        'Saving could not be confirmed. Your draft is safe to retry.',
      );
    }
    return accepted;
  }

  factory BulkCreateResult.fromJson(Map<String, dynamic> json) {
    final inserted = (json['inserted'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    final failures = (json['failures'] as List<dynamic>? ?? [])
        .map((e) => (e as Map).cast<String, dynamic>())
        .toList();
    return BulkCreateResult(
      inserted: inserted.map(InventoryItem.fromJson).toList(),
      failures: failures,
      acceptedIndices: !json.containsKey('accepted_indices')
          ? null
          : json['accepted_indices'] is List
          ? (json['accepted_indices'] as List)
                .map((value) => value is int ? value : -1)
                .toList()
          : [-1],
    );
  }
}

class SpaceCheckoutsResult {
  SpaceCheckoutsResult({required this.active, required this.returned});
  final List<Map<String, dynamic>> active;
  final List<Map<String, dynamic>> returned;
}

class AiCommandResult {
  AiCommandResult({
    required this.tool,
    required this.result,
    required this.assistantMessage,
  });

  final String? tool;
  final Map<String, dynamic>? result;
  final String assistantMessage;

  factory AiCommandResult.fromJson(Map<String, dynamic> json) {
    return AiCommandResult(
      tool: json['tool']?.toString(),
      result: (json['result'] as Map?)?.cast<String, dynamic>(),
      assistantMessage: (json['assistant_message'] ?? '').toString(),
    );
  }
}
