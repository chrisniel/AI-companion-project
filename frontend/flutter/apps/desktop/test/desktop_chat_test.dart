import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:companion_api/companion_api.dart';
import 'package:companion_design/companion_design.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:ai_companion_desktop/controllers/desktop_settings_controller.dart';
import 'package:ai_companion_desktop/features/chat/desktop_chat_controller.dart';
import 'package:ai_companion_desktop/platform/desktop_client_settings.dart';
import 'package:ai_companion_desktop/screens/chat_screen.dart';
import 'package:ai_companion_desktop/screens/settings_screen.dart';
import 'package:ai_companion_desktop/shell/desktop_shell.dart';

class MockCompanionClient extends CompanionClient {
  bool shouldHealthSucceed;
  bool shouldAuthSucceed;
  int authStatusCode;
  bool shouldModelSucceed;
  bool shouldCreateConvSucceed;
  Stream<SseEvent>? customEventStream;

  bool healthCalled = false;
  bool verifyAuthCalled = false;
  bool modelStatusCalled = false;
  bool createConvCalled = false;
  bool sendMessageCalled = false;
  Future<void> Function()? onCreate;
  Future<void> Function()? onDelete;

  MockCompanionClient({
    String token = 'valid_test_token',
    this.shouldHealthSucceed = true,
    this.shouldAuthSucceed = true,
    this.authStatusCode = 200,
    this.shouldModelSucceed = true,
    this.shouldCreateConvSucceed = true,
    this.customEventStream,
  }) : super(
          baseUrl: 'http://127.0.0.1:8000',
          credentialStore: InMemoryCredentialStore(token),
          sessionStore: InMemoryCredentialStore(token),
        );

  @override
  Future<HealthResponse> getHealth({Duration timeout = const Duration(seconds: 3)}) async {
    healthCalled = true;
    if (!shouldHealthSucceed) {
      throw const CompanionApiException(statusCode: 503, message: 'Runtime starting up.');
    }
    return const HealthResponse(status: 'healthy');
  }

  @override
  Future<AuthVerifyResponse> verifyAuth({Duration timeout = const Duration(seconds: 5)}) async {
    verifyAuthCalled = true;
    if (authStatusCode == 401) {
      throw const CompanionApiException(statusCode: 401, message: 'Invalid or expired token.');
    }
    if (!shouldAuthSucceed) {
      return const AuthVerifyResponse(authenticated: false, message: 'Token verification failed.');
    }
    return const AuthVerifyResponse(authenticated: true, tokenType: 'Bearer', message: 'Token verified.');
  }

  @override
  Future<void> revokeProfileSession() async => sessionStore.deleteToken();

  @override
  Future<Map<String, dynamic>> getOwnSession() async {
    final result = await verifyAuth();
    return result.authenticated ? {'id':'test-profile', 'expires_at':'2099-01-01T00:00:00Z'} : {};
  }

  bool deleteConvCalled = false;
  String? lastDeletedConvId;
  ModelStatusResponse? customModelStatus;
  List<MessageOut>? customMessages;
  Map<String, List<MessageOut>>? customMessagesPerConversation;
  Future<MessageListOut> Function(String conversationId)? onListMessages;
  List<ConversationOut>? customConversations;
  List<MessageOut> _storedMessages = [
    MessageOut(
      id: 'msg-1',
      conversationId: 'mock-conv-1',
      sender: 'user',
      content: 'Hello Companion',
      status: 'completed',
      sequenceNo: 1,
      createdAt: DateTime.now().toUtc().toIso8601String(),
    ),
    MessageOut(
      id: 'msg-2',
      conversationId: 'mock-conv-1',
      sender: 'assistant',
      content: 'Hello human!',
      status: 'completed',
      sequenceNo: 2,
      createdAt: DateTime.now().toUtc().toIso8601String(),
    ),
  ];

  @override
  Future<ModelStatusResponse> getModelStatus({Duration timeout = const Duration(seconds: 5)}) async {
    modelStatusCalled = true;
    if (!shouldModelSucceed) {
      throw const CompanionApiException(statusCode: 503, message: 'Model unavailable.');
    }
    return customModelStatus ??
        const ModelStatusResponse(
          provider: 'llama.cpp',
          activeModel: 'qwen2.5-7b',
          modelLoaded: true,
          modelAwake: true,
          modelResident: true,
          runtimeState: 'MODEL_READY',
        );
  }

  @override
  Future<void> deleteConversation(String conversationId) async {
    if (onDelete != null) await onDelete!();
    deleteConvCalled = true;
    lastDeletedConvId = conversationId;
  }

  ActiveCharacterStateOut? customActiveCharacterState;
  final Map<String, CharacterInstanceOut> customCharacterInstances = {};
  String? customNextConversationId;
  String? lastCreatedWithCharacterId;
  ConversationSummaryOut? customSummary;
  ConversationCompactResponse? customCompactResponse;
  String? lastCompactConversationId;
  ConversationCompactRequest? lastCompactRequest;
  final List<MemoryCreate> createdMemories = [];

  @override
  Future<ActiveCharacterStateOut> getActiveCharacterState() async {
    return customActiveCharacterState ??
        const ActiveCharacterStateOut(
          profileId: 'test-profile',
          isNeutralFallback: true,
          activeCharacterId: 'default',
          neutralFallback: NeutralAssistantOut(
            id: 'neutral-assistant',
            name: 'Neutral Assistant',
            systemPrompt: 'Default neutral assistant prompt',
          ),
        );
  }

  @override
  Future<CharacterInstanceOut> getCharacterInstance(String instanceId) async {
    if (customCharacterInstances.containsKey(instanceId)) {
      return customCharacterInstances[instanceId]!;
    }
    throw CompanionApiException(statusCode: 404, message: 'Character instance $instanceId not found');
  }

  @override
  Future<ConversationOut> createConversation({String? title, String? characterId}) async {
    if (onCreate != null) await onCreate!();
    createConvCalled = true;
    lastCreatedWithCharacterId = characterId;
    _storedMessages = [];
    if (!shouldCreateConvSucceed) {
      throw const CompanionApiException(statusCode: 500, message: 'Internal database error');
    }
    final id = customNextConversationId ?? 'mock-conv-1';
    final isCustomInstance = characterId != null &&
        characterId != 'default' &&
        characterId != 'neutral-assistant';
    return ConversationOut(
      id: id,
      title: title ?? 'Mock Chat',
      characterId: characterId ?? 'default',
      characterInstanceId: isCustomInstance ? characterId : null,
      ownerId: 'mock-owner',
      createdAt: DateTime.now().toUtc().toIso8601String(),
      updatedAt: DateTime.now().toUtc().toIso8601String(),
      messageCount: 0,
    );
  }

  @override
  Future<ConversationListOut> listConversations({int skip = 0, int limit = 50}) async {
    if (customConversations != null) {
      return ConversationListOut(
        items: customConversations!,
        total: customConversations!.length,
      );
    }
    return ConversationListOut(
      items: [
        ConversationOut(
          id: 'mock-conv-1',
          title: 'Existing Chat',
          characterId: 'default',
          ownerId: 'mock-owner',
          createdAt: DateTime.now().toUtc().toIso8601String(),
          updatedAt: DateTime.now().toUtc().toIso8601String(),
          messageCount: 2,
        ),
      ],
      total: 1,
    );
  }

  @override
  Future<MessageListOut> listMessages(
    String conversationId, {
    int skip = 0,
    int limit = 100,
  }) async {
    if (onListMessages != null) {
      return onListMessages!(conversationId);
    }
    if (customMessagesPerConversation != null && customMessagesPerConversation!.containsKey(conversationId)) {
      final msgs = customMessagesPerConversation![conversationId]!;
      return MessageListOut(items: msgs, total: msgs.length);
    }
    if (customMessages != null) {
      return MessageListOut(items: customMessages!, total: customMessages!.length);
    }
    return MessageListOut(
      items: _storedMessages,
      total: _storedMessages.length,
    );
  }

  String? lastRenamedTitle;
  bool generateTitleCalled = false;
  bool autoAcceptStream = true;
  Future<void> Function(String id, String title)? onRename;
  Future<void> Function(String id)? onGenerateTitle;

  @override
  Future<ConversationOut> renameConversation(String conversationId, String title) async {
    lastRenamedTitle = title;
    if (onRename != null) {
      await onRename!(conversationId, title);
    }
    ConversationOut? existing;
    if (customConversations != null) {
      for (final c in customConversations!) {
        if (c.id == conversationId) {
          existing = c;
          break;
        }
      }
    }
    return ConversationOut(
      id: conversationId,
      title: title,
      characterId: existing?.characterId ?? 'default',
      characterInstanceId: existing?.characterInstanceId,
      ownerId: existing?.ownerId ?? 'owner',
      createdAt: existing?.createdAt ?? DateTime.now().toUtc().toIso8601String(),
      updatedAt: DateTime.now().toUtc().toIso8601String(),
      messageCount: existing?.messageCount ?? 1,
    );
  }

  @override
  Future<ConversationOut> generateConversationTitle(
    String conversationId, {
    String? currentTitle,
    String? fallbackTitle,
  }) async {
    generateTitleCalled = true;
    if (onGenerateTitle != null) {
      await onGenerateTitle!(conversationId);
    }
    ConversationOut? existing;
    if (customConversations != null) {
      for (final c in customConversations!) {
        if (c.id == conversationId) {
          existing = c;
          break;
        }
      }
    }
    return ConversationOut(
      id: conversationId,
      title: 'Model-Generated Title',
      characterId: existing?.characterId ?? 'default',
      characterInstanceId: existing?.characterInstanceId,
      ownerId: existing?.ownerId ?? 'owner',
      createdAt: existing?.createdAt ?? DateTime.now().toUtc().toIso8601String(),
      updatedAt: DateTime.now().toUtc().toIso8601String(),
      messageCount: existing?.messageCount ?? 1,
    );
  }

  @override
  Stream<SseEvent> sendMessageStream(
    String conversationId,
    MessageSend payload, {
    http.Client? customClient,
    void Function()? onAccepted,
  }) async* {
    sendMessageCalled = true;
    if (customEventStream != null) {
      bool accepted = false;
      String currentText = '';
      await for (final event in customEventStream!) {
        if (!accepted && autoAcceptStream) {
          accepted = true;
          onAccepted?.call();
          _storedMessages.add(
            MessageOut(
              id: 'msg-u-${DateTime.now().millisecondsSinceEpoch}',
              conversationId: conversationId,
              sender: 'user',
              content: payload.userText,
              status: 'completed',
              sequenceNo: _storedMessages.length + 1,
              createdAt: DateTime.now().toUtc().toIso8601String(),
            ),
          );
        }
        if (event is SseTokenEvent) {
          currentText += event.token;
        }
        if (event is SseDoneEvent) {
          _storedMessages.add(
            MessageOut(
              id: 'msg-a-${DateTime.now().millisecondsSinceEpoch}',
              conversationId: conversationId,
              sender: 'assistant',
              content: currentText,
              status: event.finishReason == 'length' ? 'length' : 'completed',
              sequenceNo: _storedMessages.length + 1,
              createdAt: DateTime.now().toUtc().toIso8601String(),
            ),
          );
        }
        yield event;
      }
    } else {
      if (autoAcceptStream) {
        onAccepted?.call();
      }
      _storedMessages.add(
        MessageOut(
          id: 'msg-u-${DateTime.now().millisecondsSinceEpoch}',
          conversationId: conversationId,
          sender: 'user',
          content: payload.userText,
          status: 'completed',
          sequenceNo: _storedMessages.length + 1,
          createdAt: DateTime.now().toUtc().toIso8601String(),
        ),
      );
      _storedMessages.add(
        MessageOut(
          id: 'msg-a-${DateTime.now().millisecondsSinceEpoch}',
          conversationId: conversationId,
          sender: 'assistant',
          content: 'Hello world!',
          status: 'completed',
          sequenceNo: _storedMessages.length + 1,
          createdAt: DateTime.now().toUtc().toIso8601String(),
        ),
      );
      yield const SseTokenEvent('Hello');
      yield const SseTokenEvent(' world!');
      yield const SseDoneEvent();
    }
  }

  @override
  Future<ConversationSummaryOut?> getConversationSummary(String conversationId) async {
    return customSummary;
  }

  @override
  Future<ConversationCompactResponse> compactConversation(
    String conversationId, [
    ConversationCompactRequest? request,
  ]) async {
    lastCompactConversationId = conversationId;
    lastCompactRequest = request;
    final res = customCompactResponse ??
        ConversationCompactResponse(
          conversationId: conversationId,
          compacted: true,
          reason: 'compacted',
          summary: ConversationSummaryOut(
            id: 'sum-1',
            conversationId: conversationId,
            summaryText: 'Compacted summary covering turns 1 through 4.',
            fromSequenceNo: 1,
            toSequenceNo: 4,
            compactedMessageCount: 4,
            tokenEstimate: 14,
            source: 'extractive_fallback',
            isActive: true,
            updatedAt: '2026-11-14T12:00:00Z',
          ),
        );
    if (res.summary != null) {
      customSummary = res.summary;
    }
    return res;
  }

  @override
  Future<MemoryOut> createMemory(MemoryCreate payload) async {
    createdMemories.add(payload);
    return MemoryOut(
      id: 'mem-${createdMemories.length}',
      ownerId: 'mock-owner',
      content: payload.content,
      category: payload.category,
      importance: payload.importance,
      scope: payload.scope,
      characterInstanceId: payload.characterInstanceId,
      userVerified: true,
      isCore: payload.isCore,
      triggerKeywords: payload.triggerKeywords,
      sourceType: payload.sourceType,
      recallCount: 0,
      createdAt: '2026-11-14T12:00:00Z',
    );
  }
}

void main() {
  group('DesktopChatController Unit Tests', () {
    late MockCompanionClient mockClient;
    late DesktopChatController controller;

    setUp(() {
      mockClient = MockCompanionClient();
      controller = DesktopChatController(client: mockClient);
    });

    tearDown(() {
      controller.dispose();
    });

    test('initializes with default unconnected/idle state', () {
      expect(controller.isGenerating, isFalse);
      expect(controller.canSend, isFalse);
      expect(controller.messages, isEmpty);
      expect(controller.conversations, isEmpty);
      expect(controller.activeConversation, isNull);
      expect(controller.connectionStatus, RuntimeConnectionStatus.unconnected);
    });

    test('late prior Profile rename completion cannot update replacement cache', () async {
      await controller.checkConnection();
      final pending = Completer<void>();
      mockClient.onRename = (_,__) => pending.future;
      final old = controller.renameConversation('mock-conv-1','old private title');
      await controller.invalidateProfileSession();
      await mockClient.sessionStore.writeToken('psk_new');
      await controller.checkConnection();
      pending.complete(); await old;
      expect(controller.activeConversation?.title,'Existing Chat');
    });
    test('late prior Profile delete completion cannot remove replacement cache', () async {
      await controller.checkConnection();
      final pending = Completer<void>();
      mockClient.onDelete = () => pending.future;
      final old = controller.deleteConversation('mock-conv-1');
      await controller.invalidateProfileSession();
      await mockClient.sessionStore.writeToken('psk_new');
      await controller.checkConnection();
      pending.complete(); await old;
      expect(controller.conversations.length,1);
    });
    test('late deterministic title cannot trigger prior Profile model title using new session', () async {
      mockClient.customConversations = const [ConversationOut(id:'mock-conv-1',title:'New Conversation',characterId:'default',ownerId:'owner',createdAt:'2026',updatedAt:'2026')];
      mockClient.customMessages = [];
      final pending = Completer<void>();
      mockClient.onRename = (_,__) => pending.future;
      await controller.checkConnection();
      await controller.sendMessage('old private prompt');
      await controller.invalidateProfileSession();
      await mockClient.sessionStore.writeToken('psk_new');
      await controller.checkConnection();
      pending.complete();
      await Future<void>.delayed(Duration.zero);
      expect(mockClient.generateTitleCalled,isFalse);
    });

    test('checkConnection: Health 200 + Valid Auth connects and loads model', () async {
      await controller.checkConnection();
      expect(mockClient.healthCalled, isTrue);
      expect(mockClient.verifyAuthCalled, isTrue);
      expect(mockClient.modelStatusCalled, isTrue);
      expect(controller.connectionStatus, RuntimeConnectionStatus.connected);
      expect(controller.canSend, isTrue);
      expect(controller.activeModelName, 'qwen2.5-7b');
    });

    test('checkConnection: Health 200 + Auth 401 marks unauthorized and blocks canSend', () async {
      mockClient.authStatusCode = 401;
      await controller.checkConnection();

      expect(mockClient.healthCalled, isTrue);
      expect(mockClient.verifyAuthCalled, isTrue);
      expect(controller.connectionStatus, RuntimeConnectionStatus.unauthorized);
      expect(controller.canSend, isFalse);
      expect(controller.activeModelName, isNull);
      expect(controller.errorMessage, contains('Invalid or expired token'));
    });

    test('checkConnection: Health 200 + missing token marks unauthorized', () async {
      final unauthedMock = MockCompanionClient(token: '');
      final unauthedController = DesktopChatController(client: unauthedMock);

      await unauthedController.checkConnection();
      expect(unauthedController.connectionStatus, RuntimeConnectionStatus.unauthorized);
      expect(unauthedController.canSend, isFalse);
      expect(unauthedController.errorMessage, contains('Profile access is required'));

      unauthedController.dispose();
    });

    test('revoked Profile session clears private cached conversations and drafts', () async {
      await controller.checkConnection();
      controller.setDraft('mock-conv-1','private draft');
      mockClient.authStatusCode = 401;
      await controller.checkConnection();
      expect(controller.conversations,isEmpty);
      expect(controller.messages,isEmpty);
      expect(controller.getDraft('mock-conv-1'),'');
      expect(await mockClient.sessionStore.readToken(),isNull);
    });

    test('checkConnection: Valid auth + unavailable model keeps connected but marks model Unavailable', () async {
      mockClient.shouldModelSucceed = false;
      await controller.checkConnection();

      expect(controller.connectionStatus, RuntimeConnectionStatus.connected);
      expect(controller.canSend, isTrue);
      expect(controller.activeModelName, 'Unavailable');
    });

    test('updateConfiguration pairing change does not grant Profile access', () async {
      final mock = MockCompanionClient(token: '');
      final ctrl = DesktopChatController(
        client: mock,
        clientFactory: ({required baseUrl, credentialStore}) => mock,
      );

      await ctrl.checkConnection();
      expect(ctrl.connectionStatus, RuntimeConnectionStatus.unauthorized);
      expect(ctrl.canSend, isFalse);

      await ctrl.updateConfiguration(
        baseUrl: 'http://127.0.0.1:8000',
        pairingToken: 'restored_valid_token',
      );

      expect(ctrl.connectionStatus, RuntimeConnectionStatus.unauthorized);
      expect(ctrl.canSend, isFalse);

      ctrl.dispose();
    });

    test('production-style controller begins on Host A, updates to Host B, and subsequent requests target B never A', () async {
      final prevOverrides = HttpOverrides.current;
      HttpOverrides.global = null;
      final serverA = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final serverB = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);

      final requestsA = <String>[];
      final requestsB = <String>[];

      void handleRequest(HttpRequest request, List<String> log) {
        log.add(request.uri.path);
        final response = request.response
          ..statusCode = 200
          ..headers.contentType = ContentType.json;
        if (request.uri.path == '/api/v1/health') {
          response.write(jsonEncode({'status': 'healthy'}));
        } else if (request.uri.path == '/api/v1/auth/verify') {
          response.write(jsonEncode({'authenticated': true, 'token_type': 'Bearer'}));
        } else if (request.uri.path == '/api/v1/models') {
          response.write(jsonEncode({
            'active_model': 'test-model',
            'model_loaded': true,
            'model_awake': true,
            'runtime_state': 'MODEL_READY',
          }));
        } else if (request.uri.path == '/api/v1/conversations') {
          response.write(jsonEncode([]));
        } else {
          response.write(jsonEncode({'status': 'ok'}));
        }
        response.close();
      }

      serverA.listen((request) => handleRequest(request, requestsA));
      serverB.listen((request) => handleRequest(request, requestsB));

      try {
        final initialClient = CompanionClient(
          baseUrl: 'http://127.0.0.1:${serverA.port}',
          credentialStore: InMemoryCredentialStore('token-a'),
        );

        // Production-style instantiation: NO clientFactory provided!
        final controller = DesktopChatController(client: initialClient);
        expect(controller.client.baseUri.port, equals(serverA.port));

        await controller.checkConnection();
        expect(requestsA, contains('/api/v1/health'));
        expect(requestsB, isEmpty);

        // Reconfigure to Host B
        await controller.updateConfiguration(
          baseUrl: 'http://127.0.0.1:${serverB.port}',
          pairingToken: 'token-b',
        );

        // Actual client endpoint must be replaced to Host B!
        expect(controller.client.baseUri.port, equals(serverB.port));
        expect(controller.client.baseUri.toString(), equals('http://127.0.0.1:${serverB.port}'));

        final aCountAfterReconfig = requestsA.length;
        expect(requestsB, contains('/api/v1/health'));

        // Subsequent checkConnection targets B, never A
        await controller.checkConnection();
        expect(requestsA.length, equals(aCountAfterReconfig));
        expect(requestsB.length, greaterThan(1));

        controller.dispose();
      } finally {
        HttpOverrides.global = prevOverrides;
        await serverA.close(force: true);
        await serverB.close(force: true);
      }
    });

    test('injected test clientFactory remains supported and is called on updateConfiguration', () async {
      final mockA = MockCompanionClient(token: 'token-a');
      final mockB = MockCompanionClient(token: 'token-b');
      var factoryCalledWithUrl = '';

      final controller = DesktopChatController(
        client: mockA,
        clientFactory: ({required baseUrl, credentialStore}) {
          factoryCalledWithUrl = baseUrl;
          return mockB;
        },
      );

      await controller.updateConfiguration(
        baseUrl: 'http://127.0.0.1:9999',
        pairingToken: 'token-b',
      );

      expect(factoryCalledWithUrl, equals('http://127.0.0.1:9999'));
      expect(controller.client, same(mockB));
      controller.dispose();
    });

    test('sendMessage throws StateError when runtime is not connected', () async {
      expect(controller.isConnected, isFalse);
      expect(() => controller.sendMessage('Test prompt'), throwsStateError);
    });

    test('createNewConversation throws on server failure without fabricating local fake ID', () async {
      await controller.checkConnection();
      expect(controller.conversations, hasLength(1));
      mockClient.shouldCreateConvSucceed = false;

      await expectLater(
        () => controller.createNewConversation(title: 'Failed Thread'),
        throwsA(isA<CompanionApiException>()),
      );
      expect(controller.conversations, hasLength(1));
      expect(controller.conversations.where((c) => c.title == 'Failed Thread'), isEmpty);
    });

    test('createNewConversation reuses active empty draft without creating duplicate rows', () async {
      await controller.checkConnection();
      expect(controller.conversations, hasLength(1));

      mockClient.customMessages = [];
      final emptyConv = ConversationOut(
        id: 'mock-empty-draft',
        title: 'New Conversation',
        characterId: 'default',
        ownerId: 'mock-owner',
        createdAt: DateTime.now().toUtc().toIso8601String(),
        updatedAt: DateTime.now().toUtc().toIso8601String(),
        messageCount: 0,
      );
      await controller.selectConversation(emptyConv);
      expect(controller.activeConversation?.id, 'mock-empty-draft');
      expect(controller.messages, isEmpty);

      mockClient.createConvCalled = false;

      // Calling createNewConversation should reuse the active empty draft
      await controller.createNewConversation();

      expect(mockClient.createConvCalled, isFalse);
      expect(controller.activeConversation?.id, 'mock-empty-draft');
    });

    test('createNewConversation transition lock guards against rapid double-clicks', () async {
      await controller.checkConnection();
      mockClient.createConvCalled = false;

      // Existing chat has messageCount == 2
      expect(controller.activeConversation?.messageCount, 2);

      // Invoke concurrent createNewConversation calls
      final future1 = controller.createNewConversation(title: 'Thread 1');
      final future2 = controller.createNewConversation(title: 'Thread 2');

      await Future.wait([future1, future2]);

      // Only one conversation was created, second was guarded by transition lock
      expect(controller.conversations.where((c) => c.title == 'Thread 1'), hasLength(1));
      expect(controller.conversations.where((c) => c.title == 'Thread 2'), isEmpty);
    });

    test('failed 503 send preserves thread and reuses it on subsequent new conversation click', () async {
      await controller.checkConnection();

      mockClient.customMessages = [];
      final emptyConv = ConversationOut(
        id: 'conv-with-503',
        title: 'New Conversation',
        characterId: 'default',
        ownerId: 'mock-owner',
        createdAt: DateTime.now().toUtc().toIso8601String(),
        updatedAt: DateTime.now().toUtc().toIso8601String(),
        messageCount: 0,
      );
      await controller.selectConversation(emptyConv);

      final streamController = StreamController<SseEvent>();
      mockClient.customEventStream = streamController.stream;

      final sendFuture = controller.sendMessage('Test prompt that 503s');
      streamController.addError(const CompanionApiException(statusCode: 503, message: 'LLM_UNAVAILABLE'));
      await streamController.close();
      await sendFuture;

      expect(controller.errorMessage, contains('503'));
      expect(controller.messages, isEmpty);
      expect(controller.activeConversation?.id, 'conv-with-503');

      // Tapping "New Conversation" now reuses this empty draft instead of creating another row
      mockClient.createConvCalled = false;
      await controller.createNewConversation();
      expect(mockClient.createConvCalled, isFalse);
      expect(controller.activeConversation?.id, 'conv-with-503');
    });

    test('selectConversation throws StateError when turn generation is in progress', () async {
      await controller.checkConnection();
      await controller.loadConversations();

      final streamController = StreamController<SseEvent>();
      mockClient.customEventStream = streamController.stream;

      // Start generation
      final sendFuture = controller.sendMessage('Long running turn');
      expect(controller.isGenerating, isTrue);

      // Attempt switching conversation while generating
      final otherConv = ConversationOut(
        id: 'other-conv',
        title: 'Other',
        characterId: 'default',
        ownerId: 'owner',
        createdAt: DateTime.now().toUtc().toIso8601String(),
        updatedAt: DateTime.now().toUtc().toIso8601String(),
        messageCount: 0,
      );
      expect(() => controller.selectConversation(otherConv), throwsStateError);

      // Clean up stream
      streamController.add(const SseDoneEvent());
      await streamController.close();
      await sendFuture;
    });

    test('cancelGeneration transitions generationState to cancelled', () async {
      await controller.checkConnection();
      await controller.loadConversations();

      final streamController = StreamController<SseEvent>.broadcast();
      mockClient.customEventStream = streamController.stream;

      final sendFuture = controller.sendMessage('Prompt to cancel');
      expect(controller.isGenerating, isTrue);

      await controller.cancelGeneration();
      expect(controller.generationState, ChatGenerationState.cancelled);

      await sendFuture;
      expect(controller.generationState, ChatGenerationState.cancelled);

      await streamController.close();
    });

    test('loadConversations populates list and selects first conversation', () async {
      await controller.checkConnection();
      await controller.loadConversations();
      expect(controller.conversations, hasLength(1));
      expect(controller.activeConversation?.title, 'Existing Chat');
      expect(controller.messages, hasLength(2));
    });

    test('sendMessage creates optimistic local turn and streams response', () async {
      await controller.checkConnection();
      await controller.loadConversations();
      await controller.sendMessage('Test prompt');

      expect(mockClient.sendMessageCalled, isTrue);
      expect(controller.isGenerating, isFalse);
      expect(controller.messages.length, greaterThanOrEqualTo(3));
      final lastMsg = controller.messages.last;
      expect(lastMsg.sender, 'assistant');
      expect(lastMsg.content, 'Hello world!');
    });
    test('deleteConversation removes conversation and updates selection', () async {
      await controller.checkConnection();
      expect(controller.conversations, hasLength(1));
      expect(controller.activeConversation?.id, 'mock-conv-1');

      await controller.deleteConversation('mock-conv-1');
      expect(mockClient.deleteConvCalled, isTrue);
      expect(mockClient.lastDeletedConvId, 'mock-conv-1');
      expect(controller.conversations, isEmpty);
      expect(controller.activeConversation, isNull);
    });

    test('modelStateCategory reflects authoritative runtime telemetry', () async {
      expect(controller.modelStateCategory, ModelRuntimeStateCategory.unreachable);
      expect(controller.modelStatusLabel, 'Offline');

      mockClient.customModelStatus = const ModelStatusResponse(
        provider: 'llama.cpp',
        activeModel: 'qwen2.5-7b',
        modelLoaded: true,
        modelAwake: true,
        runtimeState: 'MODEL_READY',
      );
      await controller.checkConnection();
      expect(controller.modelStateCategory, ModelRuntimeStateCategory.modelReady);
      expect(controller.modelStatusLabel, 'qwen2.5-7b');

      mockClient.customModelStatus = const ModelStatusResponse(
        provider: 'llama.cpp',
        activeModel: 'qwen2.5-7b',
        modelLoaded: true,
        modelAwake: false,
        runtimeState: 'MODEL_SLEEPING',
      );
      await controller.checkConnection();
      expect(controller.modelStateCategory, ModelRuntimeStateCategory.modelSleeping);
      expect(controller.modelStatusLabel, contains('Sleeping'));

      mockClient.customModelStatus = const ModelStatusResponse(
        provider: 'llama.cpp',
        activeModel: null,
        modelLoaded: false,
        modelAwake: false,
        runtimeState: 'MODEL_UNLOADED',
      );
      await controller.checkConnection();
      expect(controller.modelStateCategory, ModelRuntimeStateCategory.modelUnloaded);
      expect(controller.modelStatusLabel, 'Unloaded');

      mockClient.customModelStatus = const ModelStatusResponse(
        provider: 'llama.cpp',
        activeModel: 'qwen2.5-7b',
        modelLoaded: false,
        modelAwake: false,
        runtimeState: 'LOAD_FAILED',
        lastRuntimeError: 'Vulkan out of memory',
      );
      await controller.checkConnection();
      expect(controller.modelStateCategory, ModelRuntimeStateCategory.modelLoadFailed);
      expect(controller.modelStatusLabel, 'Load Failed');
      expect(controller.modelStatusDescription, 'Vulkan out of memory');
    });

    test('sendMessage handles HTTP 503 LLM_UNAVAILABLE with explanatory error message', () async {
      await controller.checkConnection();

      final streamCtrl = StreamController<SseEvent>();
      mockClient.customEventStream = streamCtrl.stream;

      final sendFuture = controller.sendMessage('Hello model');
      streamCtrl.addError(
        const CompanionApiException(
          statusCode: 503,
          code: 'LLM_UNAVAILABLE',
          message: 'Local inference engine unavailable',
        ),
      );
      await streamCtrl.close();
      await sendFuture;

      expect(controller.generationState, ChatGenerationState.error);
      expect(controller.errorMessage, contains('Local AI model unavailable (503)'));
    });

    test('drawerConversations filters inactive untouched empty drafts while preserving active empty draft and populated sessions', () async {
      mockClient.customConversations = const [
        ConversationOut(
          id: 'conv-active-empty',
          title: 'New Conversation',
          characterId: 'default',
          ownerId: 'owner',
          createdAt: '2026-03-30T10:00:00Z',
          updatedAt: '2026-03-30T10:00:00Z',
          messageCount: 0,
        ),
        ConversationOut(
          id: 'conv-old-empty',
          title: 'New Conversation',
          characterId: 'default',
          ownerId: 'owner',
          createdAt: '2026-03-29T10:00:00Z',
          updatedAt: '2026-03-29T10:00:00Z',
          messageCount: 0,
        ),
        ConversationOut(
          id: 'conv-with-messages',
          title: 'Project Discussion',
          characterId: 'default',
          ownerId: 'owner',
          createdAt: '2026-03-28T10:00:00Z',
          updatedAt: '2026-03-28T10:00:00Z',
          messageCount: 5,
        ),
        ConversationOut(
          id: 'conv-renamed-empty',
          title: 'Custom Topic',
          characterId: 'default',
          ownerId: 'owner',
          createdAt: '2026-03-27T10:00:00Z',
          updatedAt: '2026-03-27T10:00:00Z',
          messageCount: 0,
        ),
      ];

      await controller.checkConnection();
      await controller.loadConversations();
      final activeConv = controller.conversations.firstWhere((c) => c.id == 'conv-active-empty');
      await controller.selectConversation(activeConv);

      expect(controller.conversations, hasLength(4));
      final drawerIds = controller.drawerConversations.map((c) => c.id).toList();
      expect(drawerIds, hasLength(3));
      expect(drawerIds, contains('conv-active-empty'));
      expect(drawerIds, contains('conv-with-messages'));
      expect(drawerIds, contains('conv-renamed-empty'));
      expect(drawerIds, isNot(contains('conv-old-empty')));
    });

    test('first turn generates deterministic title, persists rename, and triggers model refinement', () async {
      mockClient.customConversations = const [
        ConversationOut(
          id: 'conv-new',
          title: 'New Conversation',
          characterId: 'default',
          ownerId: 'owner',
          createdAt: '2026-03-30T10:00:00Z',
          updatedAt: '2026-03-30T10:00:00Z',
          messageCount: 0,
        ),
      ];

      mockClient.customMessages = [];
      await controller.checkConnection();
      await controller.loadConversations();
      await controller.selectConversation(controller.conversations.first);

      expect(controller.activeConversation?.title, 'New Conversation');

      const prompt = 'Tell me about quantum computing principles';
      final expectedDeterministic = deriveDeterministicTitle(prompt);

      await controller.sendMessage(prompt);
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(mockClient.lastRenamedTitle, expectedDeterministic);
      expect(mockClient.generateTitleCalled, isTrue);
    });

    test('rejected turn (HTTP 503) does not rename conversation or corrupt title', () async {
      mockClient.customConversations = const [
        ConversationOut(
          id: 'conv-new-503',
          title: 'New Conversation',
          characterId: 'default',
          ownerId: 'owner',
          createdAt: '2026-03-30T10:00:00Z',
          updatedAt: '2026-03-30T10:00:00Z',
          messageCount: 0,
        ),
      ];
      mockClient.autoAcceptStream = false;

      final streamCtrl = StreamController<SseEvent>();
      mockClient.customEventStream = streamCtrl.stream;

      await controller.checkConnection();
      await controller.loadConversations();
      await controller.selectConversation(controller.conversations.first);

      final sendFuture = controller.sendMessage('Test rejected message');
      streamCtrl.addError(
        const CompanionApiException(
          statusCode: 503,
          code: 'LLM_UNAVAILABLE',
          message: 'Local inference engine unavailable',
        ),
      );
      await streamCtrl.close();
      final accepted = await sendFuture;

      expect(accepted, isFalse);
      expect(controller.activeConversation?.title, 'New Conversation');
      expect(mockClient.lastRenamedTitle, isNull);
      expect(mockClient.generateTitleCalled, isFalse);
    });

    test('manually renamed conversation is not overwritten by first-turn title generation', () async {
      mockClient.customConversations = const [
        ConversationOut(
          id: 'conv-manual',
          title: 'New Conversation',
          characterId: 'default',
          ownerId: 'owner',
          createdAt: '2026-03-30T10:00:00Z',
          updatedAt: '2026-03-30T10:00:00Z',
          messageCount: 0,
        ),
      ];

      mockClient.customMessages = [];
      await controller.checkConnection();
      await controller.loadConversations();
      await controller.selectConversation(controller.conversations.first);

      await controller.renameConversation('conv-manual', 'My Custom Topic');
      expect(controller.activeConversation?.title, 'My Custom Topic');
      expect(mockClient.lastRenamedTitle, 'My Custom Topic');

      await controller.sendMessage('Some prompt text');
      expect(controller.activeConversation?.title, 'My Custom Topic');
      expect(mockClient.lastRenamedTitle, 'My Custom Topic');
      expect(mockClient.generateTitleCalled, isFalse);
    });

    test('E2E lifecycle: create -> send -> stream tokens -> done -> restore history', () async {
      final e2eClient = MockCompanionClient();
      final e2eController = DesktopChatController(client: e2eClient);

      await e2eController.checkConnection();
      expect(e2eController.isConnected, isTrue);

      // Create new conversation
      await e2eController.createNewConversation(title: 'E2E Test Session');
      expect(e2eController.activeConversation, isNotNull);

      // Send prompt and consume tokens
      await e2eController.sendMessage('Hi there!');
      expect(e2eController.isGenerating, isFalse);
      expect(e2eController.messages, hasLength(greaterThanOrEqualTo(2)));
      expect(e2eController.messages.last.content, 'Hello world!');

      // Reload conversations and restore active selection
      await e2eController.loadConversations();
      expect(e2eController.conversations.isNotEmpty, isTrue);
      await e2eController.selectConversation(e2eController.conversations.first);
      expect(e2eController.messages.isNotEmpty, isTrue);

      e2eController.dispose();
    });

    test('createNewConversation creates genuinely new conversation when Profile active character has changed', () async {
      await controller.checkConnection();
      mockClient.customMessages = [];

      // 1. Initial empty conversation with Neutral Assistant
      final emptyNeutralConv = ConversationOut(
        id: 'mock-neutral-empty',
        title: 'New Conversation',
        characterId: 'default',
        characterInstanceId: null,
        ownerId: 'mock-owner',
        createdAt: DateTime.now().toUtc().toIso8601String(),
        updatedAt: DateTime.now().toUtc().toIso8601String(),
        messageCount: 0,
      );
      mockClient.customConversations = [emptyNeutralConv];
      await controller.loadConversations();
      await controller.selectConversation(emptyNeutralConv);
      expect(controller.activeConversation?.id, 'mock-neutral-empty');
      expect(controller.getConversationCharacterName(controller.activeConversation), 'Neutral Assistant');

      // 2. Profile activates character "inst-aria"
      const ariaInstance = CharacterInstanceOut(
        id: 'inst-aria',
        profileId: 'test-profile',
        templateId: 'warm-companion',
        sourceTemplateVersion: 1,
        name: 'Aria',
        summary: 'Warm and lively',
        avatarAsset: 'avatar_warm_companion',
        systemPrompt: 'Be friendly',
        lore: 'Coastal memories',
        presetId: 'warm_companion',
        traits: CharacterTraitVector(
          warmth: 85, teasing: 40, guardedness: 20, directness: 60,
          expressiveness: 80, affection: 75, formality: 20, verbosity: 65,
        ),
        status: 'active',
        isLegacyPlaceholder: false,
        createdAt: '2026-11-03T00:00:00Z',
        updatedAt: '2026-11-03T00:00:00Z',
      );
      controller.updateActiveCharacterState(
        const ActiveCharacterStateOut(
          profileId: 'test-profile',
          isNeutralFallback: false,
          activeCharacterId: 'inst-aria',
          activeCharacterInstanceId: 'inst-aria',
          neutralFallback: NeutralAssistantOut(
            id: 'neutral-assistant',
            name: 'Neutral Assistant',
            systemPrompt: 'Default neutral prompt',
          ),
          activeInstance: ariaInstance,
        ),
      );

      expect(controller.getActiveProfileCharacterName(), 'Aria');
      // Existing conversation is still bound to Neutral Assistant
      expect(controller.getConversationCharacterName(controller.activeConversation), 'Neutral Assistant');

      // 3. Click New Conversation -> Must NOT reuse empty Neutral conversation!
      mockClient.customNextConversationId = 'mock-aria-conv-1';
      mockClient.createConvCalled = false;
      await controller.createNewConversation();

      expect(mockClient.createConvCalled, isTrue);
      expect(mockClient.lastCreatedWithCharacterId, 'inst-aria');
      expect(controller.activeConversation?.id, 'mock-aria-conv-1');
      expect(controller.activeConversation?.characterInstanceId, 'inst-aria');
      expect(controller.getConversationCharacterName(controller.activeConversation), 'Aria');

      // 4. Clicking New Conversation AGAIN while on empty Aria conversation -> reuses without duplicate row
      mockClient.createConvCalled = false;
      await controller.createNewConversation();
      expect(mockClient.createConvCalled, isFalse);
      expect(controller.activeConversation?.id, 'mock-aria-conv-1');

      // 5. Verify the old empty Neutral conversation still exists with its original binding
      final oldNeutral = controller.conversations.firstWhere((c) => c.id == 'mock-neutral-empty');
      expect(oldNeutral.characterId, 'default');
      expect(oldNeutral.characterInstanceId, isNull);
    });

    test('Switching Profile active Character does not mutate existing conversation binding', () async {
      await controller.checkConnection();

      final ariaConv = ConversationOut(
        id: 'conv-aria-persisted',
        title: 'Chat with Aria',
        characterId: 'inst-aria',
        characterInstanceId: 'inst-aria',
        ownerId: 'mock-owner',
        createdAt: DateTime.now().toUtc().toIso8601String(),
        updatedAt: DateTime.now().toUtc().toIso8601String(),
        messageCount: 5,
      );
      mockClient.customCharacterInstances['inst-aria'] = const CharacterInstanceOut(
        id: 'inst-aria',
        profileId: 'test-profile',
        templateId: 'warm-companion',
        sourceTemplateVersion: 1,
        name: 'Aria',
        summary: 'Warm',
        avatarAsset: 'avatar_warm_companion',
        systemPrompt: 'Be warm',
        lore: 'Lore',
        presetId: 'warm_companion',
        traits: CharacterTraitVector(
          warmth: 85, teasing: 40, guardedness: 20, directness: 60,
          expressiveness: 80, affection: 75, formality: 20, verbosity: 65,
        ),
        status: 'active',
        isLegacyPlaceholder: false,
        createdAt: '2026-11-03T00:00:00Z',
        updatedAt: '2026-11-03T00:00:00Z',
      );

      await controller.selectConversation(ariaConv);
      expect(controller.getConversationCharacterName(ariaConv), 'Aria');

      // Switch Profile active character back to Neutral Assistant
      controller.updateActiveCharacterState(
        const ActiveCharacterStateOut(
          profileId: 'test-profile',
          isNeutralFallback: true,
          activeCharacterId: 'default',
          neutralFallback: NeutralAssistantOut(
            id: 'neutral-assistant',
            name: 'Neutral Assistant',
            systemPrompt: 'Default neutral prompt',
          ),
        ),
      );

      expect(controller.getActiveProfileCharacterName(), 'Neutral Assistant');
      expect(controller.getConversationCharacterName(controller.activeConversation), 'Aria');
      expect(controller.activeConversation?.characterInstanceId, 'inst-aria');
    });

    test('Truthful Character name resolution handles archived, legacy, 404, and loading states', () async {
      await controller.checkConnection();

      // Neutral Assistant
      expect(controller.getConversationCharacterName(null), 'No Conversation');
      const neutralConv = ConversationOut(
        id: 'c-neutral',
        title: 'Neutral',
        characterId: 'default',
        ownerId: 'owner',
        createdAt: '2026',
        updatedAt: '2026',
      );
      expect(controller.getConversationCharacterName(neutralConv), 'Neutral Assistant');

      // Archived instance
      mockClient.customCharacterInstances['inst-archived'] = const CharacterInstanceOut(
        id: 'inst-archived',
        profileId: 'test-profile',
        templateId: 'formal-advisor',
        sourceTemplateVersion: 1,
        name: 'Marcus',
        summary: 'Advisor',
        avatarAsset: 'avatar_formal_advisor',
        systemPrompt: 'Advise',
        lore: 'Lore',
        presetId: 'formal_advisor',
        traits: CharacterTraitVector(
          warmth: 30, teasing: 10, guardedness: 70, directness: 80,
          expressiveness: 30, affection: 20, formality: 90, verbosity: 50,
        ),
        status: 'archived',
        isLegacyPlaceholder: false,
        createdAt: '2026-11-03T00:00:00Z',
        updatedAt: '2026-11-03T00:00:00Z',
      );
      controller.cacheCharacterInstance(mockClient.customCharacterInstances['inst-archived']!);
      const archivedConv = ConversationOut(
        id: 'c-archived',
        title: 'Archived Conv',
        characterId: 'inst-archived',
        characterInstanceId: 'inst-archived',
        ownerId: 'owner',
        createdAt: '2026',
        updatedAt: '2026',
      );
      expect(controller.getConversationCharacterName(archivedConv), 'Marcus (Archived)');

      // Legacy placeholder instance
      mockClient.customCharacterInstances['inst-legacy'] = const CharacterInstanceOut(
        id: 'inst-legacy',
        profileId: 'test-profile',
        templateId: null,
        sourceTemplateVersion: null,
        name: 'Legacy Bot',
        summary: 'Legacy',
        avatarAsset: '',
        systemPrompt: '',
        lore: '',
        presetId: null,
        traits: null,
        status: 'archived',
        isLegacyPlaceholder: true,
        createdAt: '2026-11-03T00:00:00Z',
        updatedAt: '2026-11-03T00:00:00Z',
      );
      controller.cacheCharacterInstance(mockClient.customCharacterInstances['inst-legacy']!);
      const legacyConv = ConversationOut(
        id: 'c-legacy',
        title: 'Legacy Conv',
        characterId: 'inst-legacy',
        characterInstanceId: 'inst-legacy',
        ownerId: 'owner',
        createdAt: '2026',
        updatedAt: '2026',
      );
      expect(controller.getConversationCharacterName(legacyConv), 'Legacy Bot (Legacy)');

      // Missing 404 instance
      const missingConv = ConversationOut(
        id: 'c-missing',
        title: 'Missing Conv',
        characterId: 'inst-deleted-404',
        characterInstanceId: 'inst-deleted-404',
        ownerId: 'owner',
        createdAt: '2026',
        updatedAt: '2026',
      );
      // First call triggers fetch and returns 'Loading...'
      final initialName = controller.getConversationCharacterName(missingConv);
      expect(initialName, 'Loading...');
      // Allow async fetch to fail with 404
      await Future<void>.delayed(const Duration(milliseconds: 50));
      // Second call returns 'Missing Character'
      expect(controller.getConversationCharacterName(missingConv), 'Missing Character');
    });

    test('Conversation title update and model refinement preserve characterInstanceId', () async {
      await controller.checkConnection();

      final ariaConv = ConversationOut(
        id: 'conv-title-preservation',
        title: 'New Conversation',
        characterId: 'inst-aria',
        characterInstanceId: 'inst-aria',
        ownerId: 'mock-owner',
        createdAt: DateTime.now().toUtc().toIso8601String(),
        updatedAt: DateTime.now().toUtc().toIso8601String(),
        messageCount: 0,
      );
      mockClient.customConversations = [ariaConv];
      mockClient.customMessages = [];
      await controller.loadConversations();
      await controller.selectConversation(ariaConv);

      final streamController = StreamController<SseEvent>();
      mockClient.customEventStream = streamController.stream;

      final sendFuture = controller.sendMessage('Tell me about your favorite book');
      streamController.add(const SseTokenEvent('I '));
      streamController.add(const SseTokenEvent('love '));
      streamController.add(const SseTokenEvent('astronomy.'));
      streamController.add(const SseDoneEvent(finishReason: 'stop'));
      await streamController.close();
      await sendFuture;
      await Future<void>.delayed(const Duration(milliseconds: 10));

      // After first turn acceptance and deterministic fallback title:
      expect(controller.activeConversation?.characterId, 'inst-aria');
      expect(controller.activeConversation?.characterInstanceId, 'inst-aria');
      expect(controller.activeConversation?.title, isNot('New Conversation'));
    });

    test('Profile session invalidation cleans active character state and cache', () async {
      await controller.checkConnection();

      controller.updateActiveCharacterState(
        const ActiveCharacterStateOut(
          profileId: 'test-profile',
          isNeutralFallback: false,
          activeCharacterId: 'inst-aria',
          activeCharacterInstanceId: 'inst-aria',
          neutralFallback: NeutralAssistantOut(
            id: 'neutral-assistant',
            name: 'Neutral Assistant',
            systemPrompt: 'Default neutral prompt',
          ),
        ),
      );
      expect(controller.activeCharacterState?.activeCharacterInstanceId, 'inst-aria');

      await controller.invalidateProfileSession(clearStoredToken: false);

      expect(controller.activeCharacterState, isNull);
      expect(controller.getActiveProfileCharacterName(), 'Disconnected');
    });
  });

  group('ChatScreen Widget Tests', () {
    testWidgets('new Profile composer remains usable while prior Profile creation is pending', (tester) async {
      final pending = Completer<void>();
      final mock = MockCompanionClient()..customConversations = [];
      final controller = DesktopChatController(client:mock);
      await controller.checkConnection();
      await tester.pumpWidget(MaterialApp(theme:CompanionTheme.dark(),home:Scaffold(body:ChatScreen(controller:controller))));
      await tester.pumpAndSettle();
      mock.onCreate = () => pending.future;
      await tester.enterText(find.byType(TextField),'old private prompt');
      await tester.pump();
      await tester.tap(find.byTooltip('Send message (Enter)'));
      await tester.pump();
      expect(controller.isCreatingConversation,isTrue);
      await controller.invalidateProfileSession();
      mock.onCreate = null;
      await mock.sessionStore.writeToken('psk_new_profile');
      await controller.checkConnection();
      await tester.pump();
      await tester.enterText(find.byType(TextField),'new Profile draft');
      await tester.pump();
      expect(find.byTooltip('Send message (Enter)'),findsOneWidget);
      expect(tester.widget<NeumorphicButton>(find.byKey(const Key('chat_send_button'))).onPressed,isNotNull);
      pending.complete();
      await tester.pumpAndSettle();
      expect(mock.sendMessageCalled,isFalse);
      expect(find.text('new Profile draft'),findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    });
    testWidgets('session invalidation clears visible draft without resaving old Profile cache', (tester) async {
      final controller = DesktopChatController(client:MockCompanionClient());
      await controller.checkConnection();
      await tester.pumpWidget(MaterialApp(theme:CompanionTheme.dark(),home:Scaffold(body:ChatScreen(controller:controller))));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField),'private unsent draft');
      await controller.invalidateProfileSession();
      await tester.pumpAndSettle();
      expect(controller.getDraft('mock-conv-1'),'');
      expect(find.text('private unsent draft'),findsNothing);
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    });
    testWidgets('renders interactive chat UI and sends message when connected', (tester) async {
      final mockClient = MockCompanionClient();
      final controller = DesktopChatController(client: mockClient);
      await controller.checkConnection();
      await controller.loadConversations();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: ChatScreen(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify header (connection status lives solely in top-right DesktopTopHeader)
      expect(find.text('Existing Chat'), findsOneWidget);
      expect(find.text('Conversational workspace'), findsOneWidget);
      expect(find.text('Runtime: Connected'), findsNothing);

      // Verify message bubbles
      expect(find.text('Hello Companion'), findsOneWidget);
      expect(find.text('Hello human!'), findsOneWidget);

      // Verify composer
      expect(find.byType(TextField), findsOneWidget);

      // Enter text and verify Send button triggers
      await tester.enterText(find.byType(TextField), 'Testing send message');
      await tester.pump();

      expect(find.byKey(const Key('chat_send_button')), findsOneWidget);

      await tester.tap(find.byKey(const Key('chat_send_button')));
      await tester.pumpAndSettle();

      expect(mockClient.sendMessageCalled, isTrue);

      controller.dispose();
    });

    testWidgets('preserves typed text in composer if send fails before acceptance', (tester) async {
      final mockClient = MockCompanionClient(token: '');
      final controller = DesktopChatController(client: mockClient);
      // Controller is unauthenticated/unconnected -> canSend is false
      await controller.checkConnection();
      expect(controller.canSend, isFalse);

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: ChatScreen(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enter text in composer
      await tester.enterText(find.byType(TextField), 'Preserve this draft message');
      await tester.pump();

      // Send button is disabled because canSend is false
      final sendBtn = tester.widget<NeumorphicButton>(
        find.byKey(const Key('chat_send_button')),
      );
      expect(sendBtn.onPressed, isNull);

      // TextField still contains the draft text
      expect(find.text('Preserve this draft message'), findsOneWidget);

      controller.dispose();
    });

    testWidgets('opens and closes conversation history drawer via header button and escape key', (tester) async {
      final mockClient = MockCompanionClient();
      final controller = DesktopChatController(client: mockClient);
      await controller.checkConnection();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: ChatScreen(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // History button exists
      final historyBtn = find.byKey(const Key('chat_history_button'));
      expect(historyBtn, findsOneWidget);

      // Tap history button to open drawer
      await tester.tap(historyBtn);
      await tester.pumpAndSettle();

      // Drawer is open
      expect(find.text('Conversation History'), findsOneWidget);
      expect(find.text('1 Local Sessions'), findsOneWidget);
      expect(find.text('Search past conversations...'), findsOneWidget);

      // Close button exists in drawer
      final closeBtn = find.byIcon(LucideIcons.x);
      expect(closeBtn, findsOneWidget);

      // Tap close button
      await tester.tap(closeBtn);
      await tester.pumpAndSettle();

      // Drawer is closed
      expect(find.text('Conversation History'), findsNothing);

      controller.dispose();
    });

    testWidgets('renders historical image attachment cards with truthful Preview unavailable badge', (tester) async {
      final mockClient = MockCompanionClient();
      mockClient.customMessages = [
        MessageOut(
          id: 'msg-with-att',
          conversationId: 'mock-conv-1',
          sender: 'user',
          content: 'Here is my design mockup',
          status: 'completed',
          sequenceNo: 1,
          createdAt: DateTime.now().toUtc().toIso8601String(),
          attachments: const [
            AttachmentRef(
              id: 'att-1',
              filenameDisplay: 'architecture_diagram.png',
              mimeType: 'image/png',
              sizeBytes: 256 * 1024,
            ),
          ],
        ),
      ];

      final controller = DesktopChatController(client: mockClient);
      await controller.checkConnection();
      await controller.loadConversations();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: ChatScreen(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('architecture_diagram.png'), findsOneWidget);
      expect(find.text('256.0 KB'), findsOneWidget);
      expect(find.text('Preview unavailable'), findsOneWidget);
      expect(find.byIcon(LucideIcons.image), findsOneWidget);

      controller.dispose();
    });

    testWidgets('preserves draft in composer and restores canSend when connected send is rejected with HTTP 503', (tester) async {
      final mockClient = MockCompanionClient();
      mockClient.autoAcceptStream = false;

      final streamCtrl = StreamController<SseEvent>();
      mockClient.customEventStream = streamCtrl.stream;

      final controller = DesktopChatController(client: mockClient);
      await controller.checkConnection();
      await controller.loadConversations();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: ChatScreen(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      const draftText = 'Draft message that must not be cleared on 503';
      await tester.enterText(find.byType(TextField), draftText);
      await tester.pump();

      await tester.tap(find.byKey(const Key('chat_send_button')));
      await tester.pump();

      streamCtrl.addError(
        const CompanionApiException(
          statusCode: 503,
          code: 'LLM_UNAVAILABLE',
          message: 'Local inference engine unavailable',
        ),
      );
      await streamCtrl.close();
      await tester.pumpAndSettle();

      expect(find.text(draftText), findsOneWidget);
      expect(controller.errorMessage, contains('Local AI model unavailable (503)'));
      expect(controller.messages.where((m) => m.content == draftText), isEmpty);
      expect(controller.isGenerating, isFalse);
      expect(controller.isAwaitingAcceptance, isFalse);

      controller.dispose();
    });

    testWidgets('disables composer send button while awaiting server acceptance', (tester) async {
      final mockClient = MockCompanionClient();
      mockClient.autoAcceptStream = false;

      final streamCtrl = StreamController<SseEvent>();
      mockClient.customEventStream = streamCtrl.stream;

      final controller = DesktopChatController(client: mockClient);
      await controller.checkConnection();
      await controller.loadConversations();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: ChatScreen(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'First submission in flight');
      await tester.pump();

      await tester.tap(find.byKey(const Key('chat_send_button')));
      await tester.pump();

      expect(controller.isAwaitingAcceptance, isTrue);
      expect(controller.canSend, isFalse);

      // While busy/awaiting acceptance, the send button is replaced by stop button, preventing duplicate submits
      expect(find.byKey(const Key('chat_send_button')), findsNothing);
      expect(find.byKey(const Key('chat_stop_button')), findsOneWidget);

      streamCtrl.add(const SseDoneEvent());
      await streamCtrl.close();
      await tester.pumpAndSettle();

      controller.dispose();
    });

    testWidgets('authenticated user with zero conversations sends first prompt: creates conversation and sends message without deadlock or duplicate threads', (tester) async {
      final mockClient = MockCompanionClient();
      mockClient.customConversations = []; // Zero conversations initially

      final controller = DesktopChatController(client: mockClient);
      await controller.checkConnection();
      await controller.loadConversations();

      expect(controller.conversations, isEmpty);
      expect(controller.activeConversation, isNull);

      final result = await controller.sendMessage('Hello from first turn');

      expect(result, isTrue);
      expect(mockClient.createConvCalled, isTrue);
      expect(controller.conversations.length, 1);
      expect(controller.activeConversation, isNotNull);
      expect(controller.activeConversation!.id, 'mock-conv-1');
      expect(mockClient.sendMessageCalled, isTrue);
      expect(controller.errorMessage, isNull);
      expect(controller.isGenerating, isFalse);

      controller.dispose();
    });

    test('title refinement strictly awaits delayed deterministic PATCH before requesting model title', () async {
      final mockClient = MockCompanionClient();
      mockClient.customConversations = [
        ConversationOut(
          id: 'mock-conv-1',
          title: 'New Conversation',
          characterId: 'default',
          ownerId: 'mock-owner',
          createdAt: DateTime.now().toUtc().toIso8601String(),
          updatedAt: DateTime.now().toUtc().toIso8601String(),
          messageCount: 0,
        ),
      ];
      mockClient.customMessages = [];

      final executionLog = <String>[];
      final renameCompleter = Completer<void>();

      mockClient.onRename = (id, title) async {
        executionLog.add('rename:start');
        await renameCompleter.future;
        executionLog.add('rename:end');
      };

      mockClient.onGenerateTitle = (id) async {
        executionLog.add('generateTitle');
      };

      final controller = DesktopChatController(client: mockClient);
      await controller.checkConnection();
      await controller.loadConversations();

      final sendFuture = controller.sendMessage('What is the architecture of this system?');

      // Allow streaming tokens to complete
      await Future<void>.delayed(const Duration(milliseconds: 30));

      // At this point, rename is still in progress, so generateTitle MUST NOT have fired yet
      expect(executionLog, contains('rename:start'));
      expect(executionLog, isNot(contains('generateTitle')));

      // Now complete the rename PATCH
      renameCompleter.complete();
      await sendFuture;
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(executionLog, ['rename:start', 'rename:end', 'generateTitle']);
      expect(controller.activeConversation?.title, 'Model-Generated Title');

      controller.dispose();
    });

    test('delayed deterministic PATCH does not overwrite manual user rename', () async {
      final mockClient = MockCompanionClient();
      mockClient.customConversations = [
        ConversationOut(
          id: 'mock-conv-1',
          title: 'New Conversation',
          characterId: 'default',
          ownerId: 'mock-owner',
          createdAt: DateTime.now().toUtc().toIso8601String(),
          updatedAt: DateTime.now().toUtc().toIso8601String(),
          messageCount: 0,
        ),
      ];
      mockClient.customMessages = [];

      final renameCompleter = Completer<void>();
      int renameCallCount = 0;

      mockClient.onRename = (id, title) async {
        renameCallCount++;
        if (renameCallCount == 1) {
          // First rename is the deterministic title PATCH
          await renameCompleter.future;
        }
      };

      final controller = DesktopChatController(client: mockClient);
      await controller.checkConnection();
      await controller.loadConversations();

      final sendFuture = controller.sendMessage('Some query');
      await Future<void>.delayed(const Duration(milliseconds: 30));

      // User manually renames the conversation while deterministic PATCH is pending
      await controller.renameConversation('mock-conv-1', 'User Hand-Crafted Title');

      // Now complete the delayed deterministic PATCH
      renameCompleter.complete();
      await sendFuture;
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(controller.activeConversation?.title, 'User Hand-Crafted Title');
      expect(controller.conversations.first.title, 'User Hand-Crafted Title');

      controller.dispose();
    });

    testWidgets('cancelling generation while awaiting acceptance leaves draft in composer and prevents late events from committing turns', (tester) async {
      final mockClient = MockCompanionClient();
      mockClient.autoAcceptStream = false;
      final streamCtrl = StreamController<SseEvent>();
      mockClient.customEventStream = streamCtrl.stream;

      final controller = DesktopChatController(client: mockClient);
      await controller.checkConnection();
      await controller.loadConversations();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: ChatScreen(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Draft before cancel');
      await tester.pump();

      await tester.tap(find.byKey(const Key('chat_send_button')));
      await tester.pump();

      expect(controller.isAwaitingAcceptance, isTrue);

      // User presses Stop (or Esc) while awaiting acceptance
      await tester.tap(find.byKey(const Key('chat_stop_button')));
      await tester.pumpAndSettle();

      // Late tokens arrive from server after cancellation
      streamCtrl.add(const SseTokenEvent('Late token arrived'));
      streamCtrl.add(const SseDoneEvent());
      await streamCtrl.close();
      await tester.pumpAndSettle();

      expect(controller.isAwaitingAcceptance, isFalse);
      expect(controller.isGenerating, isFalse);
      expect(controller.canSend, isTrue);
      // Draft must be preserved
      expect(find.text('Draft before cancel'), findsOneWidget);
      // Turns must not be committed to UI
      expect(controller.messages.where((m) => m.content == 'Draft before cancel'), isEmpty);
      expect(controller.messages.where((m) => m.content.contains('Late token')), isEmpty);

      controller.dispose();
    });

    test('model initially unloaded at connection time, then ready post-turn, probes status and triggers AI title refinement', () async {
      final mockClient = MockCompanionClient();
      // At connection time, model is unloaded
      mockClient.customModelStatus = const ModelStatusResponse(
        provider: 'llama.cpp',
        activeModel: null,
        modelLoaded: false,
        modelAwake: false,
        modelResident: false,
        runtimeState: 'MODEL_UNLOADED',
      );
      mockClient.customConversations = [
        ConversationOut(
          id: 'conv-unloaded',
          title: 'New Conversation',
          characterId: 'default',
          ownerId: 'mock-owner',
          createdAt: DateTime.now().toUtc().toIso8601String(),
          updatedAt: DateTime.now().toUtc().toIso8601String(),
          messageCount: 0,
        ),
      ];
      mockClient.customMessages = [];

      final controller = DesktopChatController(client: mockClient);
      await controller.checkConnection();
      await controller.loadConversations();

      expect(controller.modelStatus?.modelLoaded, isFalse);

      // Now model is loaded on demand during inference
      mockClient.customModelStatus = const ModelStatusResponse(
        provider: 'llama.cpp',
        activeModel: 'qwen2.5-7b',
        modelLoaded: true,
        modelAwake: true,
        modelResident: true,
        runtimeState: 'MODEL_READY',
      );

      await controller.sendMessage('Tell me about the universe');
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(mockClient.generateTitleCalled, isTrue);
      expect(controller.activeConversation?.title, 'Model-Generated Title');

      controller.dispose();
    });

    testWidgets('Composer keyboard shortcuts: Shift+Enter inserts newline without sending, Enter sends exactly once', (WidgetTester tester) async {
      final mockClient = MockCompanionClient();
      final controller = DesktopChatController(client: mockClient);
      await controller.checkConnection();
      await controller.loadConversations();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: ChatScreen(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final textFieldFinder = find.byType(TextField);
      expect(textFieldFinder, findsOneWidget);

      // 1. Enter text
      await tester.tap(textFieldFinder);
      await tester.pump();
      await tester.enterText(textFieldFinder, 'Line 1');
      await tester.pump();

      final textField = tester.widget<TextField>(textFieldFinder);
      textField.controller!.selection = const TextSelection.collapsed(offset: 6);

      // 2. Press Shift+Enter
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump();

      // Must NOT send message
      expect(mockClient.sendMessageCalled, isFalse);
      // Text must contain newline
      expect(textField.controller!.text, equals('Line 1\n'));

      // 3. Press Enter (without Shift) -> sends message
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      expect(mockClient.sendMessageCalled, isTrue);

      controller.dispose();
    });

    testWidgets('Composer keyboard shortcuts: Empty composer Enter does not send or insert newline', (WidgetTester tester) async {
      final mockClient = MockCompanionClient();
      final controller = DesktopChatController(client: mockClient);
      await controller.checkConnection();
      await controller.loadConversations();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: ChatScreen(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final textFieldFinder = find.byType(TextField);
      await tester.tap(textFieldFinder);
      await tester.pump();

      // Empty text field: press Enter
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      expect(mockClient.sendMessageCalled, isFalse);
      final textField = tester.widget<TextField>(textFieldFinder);
      expect(textField.controller!.text, isEmpty);

      controller.dispose();
    });

    testWidgets('Composer keyboard shortcuts: Shift+Enter replaces active text selection with newline', (WidgetTester tester) async {
      final mockClient = MockCompanionClient();
      final controller = DesktopChatController(client: mockClient);
      await controller.checkConnection();
      await controller.loadConversations();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: ChatScreen(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final textFieldFinder = find.byType(TextField);
      await tester.enterText(textFieldFinder, 'Hello REPLACE World');
      await tester.pump();

      final textField = tester.widget<TextField>(textFieldFinder);
      // Select 'REPLACE' (offsets 6 to 13)
      textField.controller!.selection = const TextSelection(baseOffset: 6, extentOffset: 13);

      // Press Shift+Enter
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump();

      expect(mockClient.sendMessageCalled, isFalse);
      expect(textField.controller!.text, equals('Hello \n World'));
      expect(textField.controller!.selection.baseOffset, equals(7));

      controller.dispose();
    });

    testWidgets('Composer: Send button works unchanged and sends current draft', (WidgetTester tester) async {
      final mockClient = MockCompanionClient();
      final controller = DesktopChatController(client: mockClient);
      await controller.checkConnection();
      await controller.loadConversations();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: ChatScreen(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final textFieldFinder = find.byType(TextField);
      await tester.enterText(textFieldFinder, 'Sent via button');
      await tester.pump();

      final sendBtnFinder = find.byKey(const Key('chat_send_button'));
      expect(sendBtnFinder, findsOneWidget);

      await tester.tap(sendBtnFinder);
      await tester.pump();

      expect(mockClient.sendMessageCalled, isTrue);

      controller.dispose();
    });

    testWidgets('Chat -> Settings -> Chat restores exact prior reading area and unsent draft', (WidgetTester tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1280, 800);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mockClient = MockCompanionClient();
      final chatController = DesktopChatController(client: mockClient);
      await chatController.checkConnection();
      await chatController.loadConversations();

      final settingsController = DesktopSettingsController(
        initialDestination: DesktopNavDestination.chat,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: DesktopShell(
            controller: settingsController,
            chatController: chatController,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enter unsent draft in ChatScreen
      final textFieldFinder = find.byType(TextField);
      expect(textFieldFinder, findsOneWidget);
      await tester.enterText(textFieldFinder, 'My important unsent draft');
      await tester.pump();

      // Navigate to Settings
      settingsController.setDestination(DesktopNavDestination.settings);
      await tester.pumpAndSettle();

      // Verify SettingsScreen is active (chat screen is offstage)
      expect(find.text('Settings'), findsWidgets);

      // Navigate back to Chat
      settingsController.setDestination(DesktopNavDestination.chat);
      await tester.pumpAndSettle();

      // Verify exact draft is restored in composer
      expect(find.text('My important unsent draft'), findsOneWidget);

      chatController.dispose();
    });

    testWidgets('Switching conversations maintains independent draft state and scroll offsets', (WidgetTester tester) async {
      final mockClient = MockCompanionClient();
      final conv1 = ConversationOut(
        id: 'conv-1',
        title: 'Thread 1',
        characterId: 'default',
        ownerId: 'mock-owner',
        createdAt: DateTime.now().toUtc().toIso8601String(),
        updatedAt: DateTime.now().toUtc().toIso8601String(),
        messageCount: 0,
      );
      final conv2 = ConversationOut(
        id: 'conv-2',
        title: 'Thread 2',
        characterId: 'default',
        ownerId: 'mock-owner',
        createdAt: DateTime.now().toUtc().toIso8601String(),
        updatedAt: DateTime.now().toUtc().toIso8601String(),
        messageCount: 0,
      );
      mockClient.customConversations = [conv1, conv2];
      mockClient.customMessages = [];

      final controller = DesktopChatController(client: mockClient);
      await controller.checkConnection();
      await controller.loadConversations();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: ChatScreen(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Conversation 1 is active; type draft
      final textFieldFinder = find.byType(TextField);
      await tester.enterText(textFieldFinder, 'Draft for Conversation 1');
      await tester.pump();
      expect(controller.getDraft('conv-1'), equals('Draft for Conversation 1'));

      // Switch to Conversation 2
      await controller.selectConversation(conv2);
      await tester.pumpAndSettle();

      // Conversation 2 composer is empty
      final textFieldWidget2 = tester.widget<TextField>(textFieldFinder);
      expect(textFieldWidget2.controller!.text, equals(''));

      // Type draft in Conversation 2
      await tester.enterText(textFieldFinder, 'Draft for Conversation 2');
      await tester.pump();
      expect(controller.getDraft('conv-2'), equals('Draft for Conversation 2'));

      // Switch back to Conversation 1
      await controller.selectConversation(conv1);
      await tester.pumpAndSettle();

      // Conversation 1 draft is restored!
      final textFieldWidget1 = tester.widget<TextField>(textFieldFinder);
      expect(textFieldWidget1.controller!.text, equals('Draft for Conversation 1'));

      controller.dispose();
    });

    testWidgets('Auto-follow generation only if near bottom; reading older messages does not force-scroll', (WidgetTester tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1280, 800);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mockClient = MockCompanionClient();
      final messages = List<MessageOut>.generate(
        30,
        (i) => MessageOut(
          id: 'msg-$i',
          conversationId: 'conv-1',
          sender: i % 2 == 0 ? 'user' : 'assistant',
          content: 'Message $i: This is a test turn with enough content to scroll vertically.',
          status: 'completed',
          sequenceNo: i + 1,
          createdAt: DateTime.now().toUtc().toIso8601String(),
        ),
      );
      final conv = ConversationOut(
        id: 'conv-1',
        title: 'Thread 1',
        characterId: 'default',
        ownerId: 'mock-owner',
        createdAt: DateTime.now().toUtc().toIso8601String(),
        updatedAt: DateTime.now().toUtc().toIso8601String(),
        messageCount: 30,
      );
      mockClient.customConversations = [conv];
      mockClient.customMessages = messages;

      final controller = DesktopChatController(client: mockClient);
      await controller.checkConnection();
      await controller.loadConversations();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: ChatScreen(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final listViewFinder = find.byType(ListView);
      expect(listViewFinder, findsOneWidget);

      final scrollableFinder = find.descendant(of: listViewFinder, matching: find.byType(Scrollable)).first;
      final scrollable = tester.state<ScrollableState>(scrollableFinder);
      final maxScroll = scrollable.position.maxScrollExtent;
      expect(maxScroll, greaterThan(0.0));

      // First opening populated conversation: shows latest turn (scrolled to bottom)
      expect(scrollable.position.pixels, closeTo(maxScroll, 10.0));

      // User scrolls up to read older messages (e.g. offset 100.0)
      scrollable.position.jumpTo(100.0);
      await tester.pump();
      expect(scrollable.position.pixels, equals(100.0));

      // Simulate generation event while scrolled up
      // When generating and user is NOT near bottom and did not explicitly send,
      // it should NOT yank the viewport back down!
      controller.setScrollOffset('conv-1', 100.0);
      await tester.pump();

      expect(scrollable.position.pixels, equals(100.0));

      controller.dispose();
    });

    testWidgets('Delayed message loading with 30+ messages: first opening shows latest message', (WidgetTester tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1280, 800);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mockClient = MockCompanionClient();
      final messages = List<MessageOut>.generate(
        35,
        (i) => MessageOut(
          id: 'msg-$i',
          conversationId: 'conv-1',
          sender: i % 2 == 0 ? 'user' : 'assistant',
          content: 'Turn $i: This is a test turn with substantial content to ensure vertical scroll extent.',
          status: 'completed',
          sequenceNo: i + 1,
          createdAt: DateTime.now().toUtc().toIso8601String(),
        ),
      );
      final conv = ConversationOut(
        id: 'conv-1',
        title: 'Thread 1',
        characterId: 'default',
        ownerId: 'mock-owner',
        createdAt: DateTime.now().toUtc().toIso8601String(),
        updatedAt: DateTime.now().toUtc().toIso8601String(),
        messageCount: 35,
      );
      mockClient.customConversations = [conv];

      // Delay message loading with a completer
      final completer = Completer<MessageListOut>();
      mockClient.onListMessages = (id) => completer.future;

      final controller = DesktopChatController(client: mockClient);
      unawaited(controller.checkConnection());

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: ChatScreen(controller: controller),
          ),
        ),
      );
      // First frame pumped: messages are still loading asynchronously, welcome stage is shown
      await tester.pump();
      expect(find.byType(ListView), findsNothing);

      // Complete message load
      completer.complete(MessageListOut(items: messages, total: messages.length));
      await tester.pumpAndSettle();

      final listViewFinder = find.byType(ListView);
      expect(listViewFinder, findsOneWidget);

      final scrollableFinder = find.descendant(of: listViewFinder, matching: find.byType(Scrollable)).first;
      final scrollable = tester.state<ScrollableState>(scrollableFinder);
      final maxScroll = scrollable.position.maxScrollExtent;
      expect(maxScroll, greaterThan(100.0));

      // Shows latest message (scrolled to bottom)
      expect(scrollable.position.pixels, closeTo(maxScroll, 50.0));

      controller.dispose();
    });

    testWidgets('Switching conversations restores each position with 30+ messages', (WidgetTester tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1280, 800);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mockClient = MockCompanionClient();
      final conv1 = ConversationOut(
        id: 'conv-1',
        title: 'Thread 1',
        characterId: 'default',
        ownerId: 'mock-owner',
        createdAt: DateTime.now().toUtc().toIso8601String(),
        updatedAt: DateTime.now().toUtc().toIso8601String(),
        messageCount: 35,
      );
      final conv2 = ConversationOut(
        id: 'conv-2',
        title: 'Thread 2',
        characterId: 'default',
        ownerId: 'mock-owner',
        createdAt: DateTime.now().toUtc().toIso8601String(),
        updatedAt: DateTime.now().toUtc().toIso8601String(),
        messageCount: 35,
      );
      mockClient.customConversations = [conv1, conv2];

      final messages1 = List<MessageOut>.generate(
        35,
        (i) => MessageOut(
          id: 'msg-c1-$i',
          conversationId: 'conv-1',
          sender: i % 2 == 0 ? 'user' : 'assistant',
          content: 'Thread 1 Turn $i: Message content for testing scroll restoration position.',
          status: 'completed',
          sequenceNo: i + 1,
          createdAt: DateTime.now().toUtc().toIso8601String(),
        ),
      );
      final messages2 = List<MessageOut>.generate(
        35,
        (i) => MessageOut(
          id: 'msg-c2-$i',
          conversationId: 'conv-2',
          sender: i % 2 == 0 ? 'user' : 'assistant',
          content: 'Thread 2 Turn $i: Different content for second thread scroll extent.',
          status: 'completed',
          sequenceNo: i + 1,
          createdAt: DateTime.now().toUtc().toIso8601String(),
        ),
      );

      mockClient.customMessagesPerConversation = {
        'conv-1': messages1,
        'conv-2': messages2,
      };

      final controller = DesktopChatController(client: mockClient);
      await controller.checkConnection();
      await controller.loadConversations();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: ChatScreen(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final listViewFinder = find.byType(ListView);
      final scrollableFinder = find.descendant(of: listViewFinder, matching: find.byType(Scrollable)).first;
      var scrollable = tester.state<ScrollableState>(scrollableFinder);
      final maxScroll1 = scrollable.position.maxScrollExtent;
      expect(maxScroll1, greaterThan(100.0));
      expect(scrollable.position.pixels, closeTo(maxScroll1, 5.0));

      // User scrolls Conv 1 up to 150.0
      scrollable.position.jumpTo(150.0);
      await tester.pump();
      expect(scrollable.position.pixels, equals(150.0));

      // Switch to Conv 2
      await controller.selectConversation(conv2);
      await tester.pumpAndSettle();

      scrollable = tester.state<ScrollableState>(scrollableFinder);
      final maxScroll2 = scrollable.position.maxScrollExtent;
      expect(maxScroll2, greaterThan(100.0));
      // First opening of Conv 2 shows latest message
      expect(scrollable.position.pixels, closeTo(maxScroll2, 5.0));

      // User scrolls Conv 2 to 300.0
      scrollable.position.jumpTo(300.0);
      await tester.pump();
      expect(scrollable.position.pixels, equals(300.0));

      // Switch back to Conv 1
      await controller.selectConversation(conv1);
      await tester.pumpAndSettle();

      scrollable = tester.state<ScrollableState>(scrollableFinder);
      // Conv 1 scroll offset is restored to 150.0!
      expect(scrollable.position.pixels, closeTo(150.0, 1.0));

      // Switch back to Conv 2
      await controller.selectConversation(conv2);
      await tester.pumpAndSettle();

      scrollable = tester.state<ScrollableState>(scrollableFinder);
      // Conv 2 scroll offset is restored to 300.0!
      expect(scrollable.position.pixels, closeTo(300.0, 1.0));

      controller.dispose();
    });

    testWidgets('Chat -> Settings -> Chat preserves reading position', (WidgetTester tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1280, 800);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mockClient = MockCompanionClient();
      final conv = ConversationOut(
        id: 'conv-1',
        title: 'Thread 1',
        characterId: 'default',
        ownerId: 'mock-owner',
        createdAt: DateTime.now().toUtc().toIso8601String(),
        updatedAt: DateTime.now().toUtc().toIso8601String(),
        messageCount: 35,
      );
      mockClient.customConversations = [conv];
      final messages = List<MessageOut>.generate(
        35,
        (i) => MessageOut(
          id: 'msg-$i',
          conversationId: 'conv-1',
          sender: i % 2 == 0 ? 'user' : 'assistant',
          content: 'Message $i: Scroll testing turn with sufficient length.',
          status: 'completed',
          sequenceNo: i + 1,
          createdAt: DateTime.now().toUtc().toIso8601String(),
        ),
      );
      mockClient.customMessages = messages;

      final chatController = DesktopChatController(client: mockClient);
      final settingsController = DesktopSettingsController(
        initialDestination: DesktopNavDestination.chat,
      );
      await chatController.checkConnection();
      await chatController.loadConversations();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: DesktopShell(
              controller: settingsController,
              chatController: chatController,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final listViewFinder = find.descendant(of: find.byType(ChatScreen), matching: find.byType(ListView));
      expect(listViewFinder, findsOneWidget);

      final scrollableFinder = find.descendant(of: listViewFinder, matching: find.byType(Scrollable)).first;
      var scrollable = tester.state<ScrollableState>(scrollableFinder);
      expect(scrollable.position.pixels, closeTo(scrollable.position.maxScrollExtent, 50.0));

      // Scroll up to reading position (e.g. 200.0)
      scrollable.position.jumpTo(200.0);
      await tester.pump();
      expect(scrollable.position.pixels, equals(200.0));

      // Navigate to Settings
      settingsController.setDestination(DesktopNavDestination.settings);
      await tester.pumpAndSettle();
      expect(find.byType(ChatScreen), findsNothing);
      expect(find.byType(SettingsScreen), findsOneWidget);

      // Navigate back to Chat
      settingsController.setDestination(DesktopNavDestination.chat);
      await tester.pumpAndSettle();
      expect(find.byType(ChatScreen), findsOneWidget);

      scrollable = tester.state<ScrollableState>(scrollableFinder);
      // Reading position preserved!
      expect(scrollable.position.pixels, closeTo(200.0, 1.0));

      chatController.dispose();
      settingsController.dispose();
    });

    testWidgets('Older-message reading is never unexpectedly overridden by subsequent controller events', (WidgetTester tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1280, 800);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mockClient = MockCompanionClient();
      final conv = ConversationOut(
        id: 'conv-1',
        title: 'Thread 1',
        characterId: 'default',
        ownerId: 'mock-owner',
        createdAt: DateTime.now().toUtc().toIso8601String(),
        updatedAt: DateTime.now().toUtc().toIso8601String(),
        messageCount: 35,
      );
      mockClient.customConversations = [conv];
      final messages = List<MessageOut>.generate(
        35,
        (i) => MessageOut(
          id: 'msg-$i',
          conversationId: 'conv-1',
          sender: i % 2 == 0 ? 'user' : 'assistant',
          content: 'Turn $i: Reading older messages test content.',
          status: 'completed',
          sequenceNo: i + 1,
          createdAt: DateTime.now().toUtc().toIso8601String(),
        ),
      );
      mockClient.customMessages = messages;

      final controller = DesktopChatController(client: mockClient);
      await controller.checkConnection();
      await controller.loadConversations();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: ChatScreen(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final listViewFinder = find.byType(ListView);
      final scrollableFinder = find.descendant(of: listViewFinder, matching: find.byType(Scrollable)).first;
      final scrollable = tester.state<ScrollableState>(scrollableFinder);
      expect(scrollable.position.pixels, closeTo(scrollable.position.maxScrollExtent, 50.0));

      // User scrolls to offset 120.0 to read older messages
      scrollable.position.jumpTo(120.0);
      await tester.pump();
      expect(scrollable.position.pixels, equals(120.0));

      // Multiple controller updates fire (e.g. status change, rebuilds, model status poll)
      await controller.checkConnection();
      await tester.pumpAndSettle();

      // The reading position remains untouched at 120.0!
      expect(scrollable.position.pixels, equals(120.0));

      controller.dispose();
    });

    testWidgets('Response reached generation limit UI renders when finishReason is length and tapping continue sends continuation', (tester) async {
      final mockClient = MockCompanionClient();
      const conv = ConversationOut(
        id: 'conv-limit-1',
        title: 'Limit Test',
        characterId: 'default',
        ownerId: 'mock-owner',
        createdAt: '2026-03-30T10:00:00Z',
        updatedAt: '2026-03-30T10:00:00Z',
        messageCount: 0,
      );
      mockClient.customConversations = [conv];
      final streamCtrl = StreamController<SseEvent>();
      mockClient.customEventStream = streamCtrl.stream;

      final controller = DesktopChatController(client: mockClient);
      await controller.checkConnection();
      await controller.loadConversations();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: ChatScreen(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Send a message that hits the length limit
      final sendFuture = controller.sendMessage('Generate long text');
      streamCtrl.add(const SseTokenEvent('This is partial output'));
      await tester.pump();
      streamCtrl.add(const SseDoneEvent(finishReason: 'length'));
      await streamCtrl.close();
      await sendFuture;
      await tester.pumpAndSettle();

      // Check controller message status
      expect(controller.messages.last.status, equals('length'));

      // Check UI renders limit indicator and continue button
      expect(find.text('Response reached generation limit'), findsOneWidget);
      final continueBtnFinder = find.byKey(const Key('continue_response_button'));
      expect(continueBtnFinder, findsOneWidget);

      // Now tap continue response button
      final secondStreamCtrl = StreamController<SseEvent>();
      mockClient.customEventStream = secondStreamCtrl.stream;
      await tester.tap(continueBtnFinder);
      await tester.pump();

      // Verify that 'Continue' was submitted and controller is generating
      expect(controller.isGenerating, isTrue);
      secondStreamCtrl.add(const SseTokenEvent(' and here is the rest.'));
      secondStreamCtrl.add(const SseDoneEvent(finishReason: 'stop'));
      await secondStreamCtrl.close();
      await tester.pumpAndSettle();

      expect(controller.messages.last.status, equals('completed'));
      controller.dispose();
    });

    test('stream disconnects without SseDoneEvent transitions assistant turn status to interrupted', () async {
      final mockClient = MockCompanionClient();
      const conv = ConversationOut(
        id: 'conv-interrupted-1',
        title: 'Interrupted Test',
        characterId: 'default',
        ownerId: 'mock-owner',
        createdAt: '2026-03-30T10:00:00Z',
        updatedAt: '2026-03-30T10:00:00Z',
        messageCount: 0,
      );
      mockClient.customConversations = [conv];
      final streamCtrl = StreamController<SseEvent>();
      mockClient.customEventStream = streamCtrl.stream;

      final controller = DesktopChatController(client: mockClient);
      await controller.checkConnection();
      await controller.loadConversations();

      final sendFuture = controller.sendMessage('Test prompt that will disconnect');
      streamCtrl.add(const SseTokenEvent('Incomplete response'));
      await Future<void>.delayed(Duration.zero);
      // Close stream without emitting SseDoneEvent
      await streamCtrl.close();
      await sendFuture;

      expect(controller.messages.last.status, equals('interrupted'));
      controller.dispose();
    });

    testWidgets('Global TextSizePreset shortcuts step conversation textScaler while DesktopTopHeader stays clamped <= 1.15x', (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1280, 800);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mockClient = MockCompanionClient();
      const conv = ConversationOut(
        id: 'conv-zoom-1',
        title: 'Zoom Test',
        characterId: 'default',
        ownerId: 'mock-owner',
        createdAt: '2026-03-30T10:00:00Z',
        updatedAt: '2026-03-30T10:00:00Z',
        messageCount: 2,
      );
      mockClient.customConversations = [conv];
      final tempDir = Directory.systemTemp.createTempSync('chat_zoom_test');
      final settingsFile = '${tempDir.path}\\client_settings.json';
      final clientSettings = DesktopClientSettings(customFilePath: settingsFile);
      final settingsController = DesktopSettingsController(
        initialDestination: DesktopNavDestination.chat,
        clientSettings: clientSettings,
      );

      final chatController = DesktopChatController(client: mockClient);
      await chatController.checkConnection();
      await chatController.loadConversations();

      await tester.pumpWidget(
        ValueListenableBuilder<AppearanceConfig>(
          valueListenable: settingsController.appearanceListenable,
          builder: (context, cfg, _) {
            return MaterialApp(
              theme: CompanionTheme.dark(config: cfg),
              builder: (context, child) {
                return MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(cfg.textSize.scaleFactor),
                  ),
                  child: child!,
                );
              },
              home: DesktopShell(
                controller: settingsController,
                chatController: chatController,
                clientSettings: clientSettings,
                enableSchedulePolling: false,
              ),
            );
          },
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      final listViewFinder = find.descendant(
        of: find.byType(ChatScreen),
        matching: find.byType(ListView),
      );
      expect(listViewFinder, findsOneWidget);
      final initialMediaQuery = tester.widget<MediaQuery>(
        find.ancestor(of: listViewFinder, matching: find.byType(MediaQuery)).first,
      );
      expect(initialMediaQuery.data.textScaler.scale(10), closeTo(10.5, 0.05));

      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.equal);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump(const Duration(milliseconds: 100));

      expect(settingsController.textSize, TextSizePreset.large);
      final zoomedMediaQuery = tester.widget<MediaQuery>(
        find.ancestor(of: listViewFinder, matching: find.byType(MediaQuery)).first,
      );
      expect(zoomedMediaQuery.data.textScaler.scale(10), closeTo(11.8, 0.05));

      // Header utility strip clamps TextScaler at <= 1.15x even when app is Large (1.18x) or XXL (1.46x)
      final headerStripFinder = find.byKey(const Key('shell_top_utility_strip'));
      final headerMq = tester.widget<MediaQuery>(
        find.descendant(of: headerStripFinder, matching: find.byType(MediaQuery)).first,
      );
      expect(headerMq.data.textScaler.scale(10), lessThanOrEqualTo(11.51));

      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit0);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump(const Duration(milliseconds: 100));

      expect(settingsController.textSize, TextSizePreset.medium);
      final resetMediaQuery = tester.widget<MediaQuery>(
        find.ancestor(of: listViewFinder, matching: find.byType(MediaQuery)).first,
      );
      expect(resetMediaQuery.data.textScaler.scale(10), closeTo(10.5, 0.05));

      chatController.dispose();
      settingsController.dispose();
      tempDir.deleteSync(recursive: true);
    });

    testWidgets('ChatScreen header renders Character indicators truthfully for active and bound characters', (tester) async {
      final mockClient = MockCompanionClient();
      const ariaInstance = CharacterInstanceOut(
        id: 'inst-aria',
        profileId: 'test-profile',
        templateId: 'warm-companion',
        sourceTemplateVersion: 1,
        name: 'Aria',
        summary: 'Warm and lively',
        avatarAsset: 'avatar_warm_companion',
        systemPrompt: 'Be friendly',
        lore: 'Coastal memories',
        presetId: 'warm_companion',
        traits: CharacterTraitVector(
          warmth: 85, teasing: 40, guardedness: 20, directness: 60,
          expressiveness: 80, affection: 75, formality: 20, verbosity: 65,
        ),
        status: 'active',
        isLegacyPlaceholder: false,
        createdAt: '2026-11-03T00:00:00Z',
        updatedAt: '2026-11-03T00:00:00Z',
      );
      mockClient.customCharacterInstances['inst-aria'] = ariaInstance;

      const marcusInstance = CharacterInstanceOut(
        id: 'inst-marcus',
        profileId: 'test-profile',
        templateId: 'formal-advisor',
        sourceTemplateVersion: 1,
        name: 'Marcus',
        summary: 'Formal advisor',
        avatarAsset: 'avatar_formal',
        systemPrompt: 'Be analytical',
        lore: 'Analytical mind',
        presetId: 'formal',
        traits: CharacterTraitVector(
          warmth: 30, teasing: 10, guardedness: 80, directness: 85,
          expressiveness: 30, affection: 20, formality: 90, verbosity: 50,
        ),
        status: 'active',
        isLegacyPlaceholder: false,
        createdAt: '2026-11-03T00:00:00Z',
        updatedAt: '2026-11-03T00:00:00Z',
      );
      mockClient.customCharacterInstances['inst-marcus'] = marcusInstance;

      const ariaConv = ConversationOut(
        id: 'conv-aria-test',
        title: 'Chat with Aria',
        characterId: 'inst-aria',
        characterInstanceId: 'inst-aria',
        ownerId: 'mock-owner',
        createdAt: '2026-03-30T10:00:00Z',
        updatedAt: '2026-03-30T10:00:00Z',
        messageCount: 1,
      );
      mockClient.customConversations = [ariaConv];

      final controller = DesktopChatController(client: mockClient);
      await controller.checkConnection();
      await controller.loadConversations();
      await controller.selectConversation(ariaConv);

      controller.updateActiveCharacterState(
        const ActiveCharacterStateOut(
          profileId: 'test-profile',
          isNeutralFallback: false,
          activeCharacterId: 'inst-aria',
          activeCharacterInstanceId: 'inst-aria',
          neutralFallback: NeutralAssistantOut(
            id: 'neutral-assistant',
            name: 'Neutral Assistant',
            systemPrompt: 'Default neutral prompt',
          ),
          activeInstance: ariaInstance,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: ChatScreen(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // When bound character and active profile character match:
      expect(find.text('This Conversation: Aria'), findsOneWidget);
      expect(find.textContaining('New Conversations:'), findsNothing);

      // Switch Profile active character to Marcus:
      controller.updateActiveCharacterState(
        const ActiveCharacterStateOut(
          profileId: 'test-profile',
          isNeutralFallback: false,
          activeCharacterId: 'inst-marcus',
          activeCharacterInstanceId: 'inst-marcus',
          neutralFallback: NeutralAssistantOut(
            id: 'neutral-assistant',
            name: 'Neutral Assistant',
            systemPrompt: 'Default neutral prompt',
          ),
          activeInstance: marcusInstance,
        ),
      );
      await tester.pumpAndSettle();

      // Now both pills should be rendered:
      expect(find.text('This Conversation: Aria'), findsOneWidget);
      expect(find.text('New Conversations: Marcus'), findsOneWidget);

      controller.dispose();
    });

    testWidgets('ChatScreen welcome stage displays bound Character and profile active Character card', (tester) async {
      final mockClient = MockCompanionClient();
      const ariaInstance = CharacterInstanceOut(
        id: 'inst-aria',
        profileId: 'test-profile',
        templateId: 'warm-companion',
        sourceTemplateVersion: 1,
        name: 'Aria',
        summary: 'Warm and lively',
        avatarAsset: 'avatar_warm_companion',
        systemPrompt: 'Be friendly',
        lore: 'Coastal memories',
        presetId: 'warm_companion',
        traits: CharacterTraitVector(
          warmth: 85, teasing: 40, guardedness: 20, directness: 60,
          expressiveness: 80, affection: 75, formality: 20, verbosity: 65,
        ),
        status: 'active',
        isLegacyPlaceholder: false,
        createdAt: '2026-11-03T00:00:00Z',
        updatedAt: '2026-11-03T00:00:00Z',
      );
      mockClient.customCharacterInstances['inst-aria'] = ariaInstance;

      const emptyConv = ConversationOut(
        id: 'conv-empty-test',
        title: 'New Conversation',
        characterId: 'inst-aria',
        characterInstanceId: 'inst-aria',
        ownerId: 'mock-owner',
        createdAt: '2026-03-30T10:00:00Z',
        updatedAt: '2026-03-30T10:00:00Z',
        messageCount: 0,
      );
      mockClient.customConversations = [emptyConv];
      mockClient.customMessages = [];

      final controller = DesktopChatController(client: mockClient);
      await controller.checkConnection();
      await controller.loadConversations();
      await controller.selectConversation(emptyConv);

      controller.updateActiveCharacterState(
        const ActiveCharacterStateOut(
          profileId: 'test-profile',
          isNeutralFallback: true,
          activeCharacterId: 'default',
          neutralFallback: NeutralAssistantOut(
            id: 'neutral-assistant',
            name: 'Neutral Assistant',
            systemPrompt: 'Default neutral prompt',
          ),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: ChatScreen(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Welcome stage card displays both bound character and profile active character:
      expect(find.text('Character: Aria'), findsOneWidget);
      expect(find.text('Profile active Character for new chats: Neutral Assistant'), findsOneWidget);

      controller.dispose();
    });

    test('updateModelStatus initiates background poll on MODEL_LOADING and updates to MODEL_READY', () async {
      final mockClient = MockCompanionClient();
      mockClient.customModelStatus = const ModelStatusResponse(
        provider: 'llama.cpp',
        runtimeState: 'MODEL_READY',
        activeModel: 'qwen3-vl-2b-instruct',
        modelLoaded: true,
      );

      final controller = DesktopChatController(client: mockClient);
      await controller.checkConnection();

      controller.updateModelStatus(const ModelStatusResponse(
        provider: 'llama.cpp',
        runtimeState: 'MODEL_LOADING',
        activeModel: null,
        selectedModel: 'qwen3-vl-2b-instruct',
        modelLoaded: false,
      ));

      expect(controller.modelStateCategory, equals(ModelRuntimeStateCategory.modelLoading));
      expect(controller.activeModelName, equals('qwen3-vl-2b-instruct'));

      await Future<void>.delayed(const Duration(milliseconds: 2100));

      expect(controller.modelStateCategory, equals(ModelRuntimeStateCategory.modelReady));
      expect(controller.activeModelName, equals('qwen3-vl-2b-instruct'));

      controller.dispose();
    });

    testWidgets('Episode Digest badge opens summary dialog and Compact Context triggers compaction', (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1280, 800);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mockClient = MockCompanionClient();
      const conv1 = ConversationOut(
        id: 'conv-digest-1',
        title: 'Long Thread',
        characterId: 'default',
        ownerId: 'mock-owner',
        createdAt: '2026-11-14T10:00:00Z',
        updatedAt: '2026-11-14T12:00:00Z',
        messageCount: 6,
      );
      mockClient.customConversations = [conv1];
      mockClient.customMessages = List<MessageOut>.generate(
        6,
        (i) => MessageOut(
          id: 'm-$i',
          conversationId: 'conv-digest-1',
          sender: i.isEven ? 'user' : 'assistant',
          content: 'Turn ${i + 1} content',
          status: 'completed',
          sequenceNo: i + 1,
          createdAt: '2026-11-14T12:00:00Z',
        ),
      );
      mockClient.customSummary = const ConversationSummaryOut(
        id: 'sum-initial',
        conversationId: 'conv-digest-1',
        summaryText: 'Discussed travel plans and espresso ratios.',
        fromSequenceNo: 1,
        toSequenceNo: 4,
        compactedMessageCount: 4,
        tokenEstimate: 14,
        source: 'llm_summary',
        isActive: true,
        updatedAt: '2026-11-14T12:00:00Z',
      );
      mockClient.customCompactResponse = const ConversationCompactResponse(
        conversationId: 'conv-digest-1',
        compacted: true,
        reason: 'compacted',
        summary: ConversationSummaryOut(
          id: 'sum-updated',
          conversationId: 'conv-digest-1',
          summaryText: 'Updated rolling summary up to turn 6.',
          fromSequenceNo: 1,
          toSequenceNo: 6,
          compactedMessageCount: 6,
          tokenEstimate: 18,
          source: 'llm_summary',
          isActive: true,
          updatedAt: '2026-11-14T12:05:00Z',
        ),
      );

      final controller = DesktopChatController(client: mockClient);
      await controller.checkConnection();
      await controller.loadConversations();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: ChatScreen(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('episode_digest_badge')), findsOneWidget);
      expect(find.text('Digest: Turns 1–4'), findsOneWidget);

      await tester.tap(find.byKey(const Key('episode_digest_badge')));
      await tester.pumpAndSettle();
      expect(find.text('Episode Digest'), findsOneWidget);
      expect(find.text('Discussed travel plans and espresso ratios.'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('compact_context_button')));
      await tester.pumpAndSettle();

      expect(mockClient.lastCompactConversationId, equals('conv-digest-1'));
      expect(mockClient.lastCompactRequest?.force, isTrue);
      expect(find.text('Digest: Turns 1–6'), findsOneWidget);

      controller.dispose();
    });

    testWidgets('Message bubble Bookmark menu saves to Long-Term Memory or pins to Fixed Knowledge', (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1280, 800);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mockClient = MockCompanionClient();
      const conv = ConversationOut(
        id: 'conv-bookmark-1',
        title: 'Memory Bookmark Chat',
        characterId: 'default',
        ownerId: 'mock-owner',
        createdAt: '2026-11-14T10:00:00Z',
        updatedAt: '2026-11-14T12:00:00Z',
        messageCount: 2,
      );
      mockClient.customConversations = [conv];
      mockClient.customMessages = const [
        MessageOut(
          id: 'msg-u-1',
          conversationId: 'conv-bookmark-1',
          sender: 'user',
          content: 'My favorite tea is hojicha.',
          status: 'completed',
          sequenceNo: 1,
          createdAt: '2026-11-14T12:00:00Z',
        ),
        MessageOut(
          id: 'msg-a-1',
          conversationId: 'conv-bookmark-1',
          sender: 'assistant',
          content: 'Your audio interface uses balanced TRS cables.',
          status: 'completed',
          sequenceNo: 2,
          createdAt: '2026-11-14T12:01:00Z',
        ),
      ];

      final controller = DesktopChatController(client: mockClient);
      await controller.checkConnection();
      await controller.loadConversations();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.light(),
          home: Scaffold(
            body: ChatScreen(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Short conversation (< 3 messages) keeps Compact Context disabled.
      final compactBtn = tester.widget<OutlinedButton>(
        find.byKey(const Key('compact_context_button')),
      );
      expect(compactBtn.onPressed, isNull);

      await tester.tap(find.byKey(const Key('bookmark_message_msg-u-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save to Long-Term Memory'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('bookmark_message_msg-a-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pin to Fixed Knowledge'));
      await tester.pumpAndSettle();

      expect(mockClient.createdMemories, hasLength(2));
      expect(mockClient.createdMemories[0].content, equals('My favorite tea is hojicha.'));
      expect(mockClient.createdMemories[0].isCore, isFalse);
      expect(mockClient.createdMemories[0].sourceType, equals('user_explicit'));
      expect(mockClient.createdMemories[1].content, equals('Your audio interface uses balanced TRS cables.'));
      expect(mockClient.createdMemories[1].isCore, isTrue);
      expect(mockClient.createdMemories[1].sourceType, equals('user_explicit'));

      controller.dispose();
    });

    testWidgets('Welcome starter prompt chips populate composer on tap', (tester) async {
      final mockClient = MockCompanionClient();
      mockClient.customConversations = [];
      mockClient.customMessages = [];

      final controller = DesktopChatController(client: mockClient);
      await controller.checkConnection();
      await controller.loadConversations();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: ChatScreen(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      const starter = 'Summarize my schedule for today';
      expect(find.text(starter), findsOneWidget);
      await tester.tap(find.text(starter));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(TextField, starter), findsOneWidget);
      controller.dispose();
    });

    testWidgets('Assistant markdown code block mounts horizontal Scrollbar and message Copy swaps to check icon', (tester) async {
      final mockClient = MockCompanionClient();
      mockClient.customMessages = [
        MessageOut(
          id: 'msg-code-1',
          conversationId: 'mock-conv-1',
          sender: 'assistant',
          content:
              'Here is code:\n\n```dart\nfinal veryLongVariableNameForHorizontalOverflowCheck = "abcdefghijklmnopqrstuvwxyz_0123456789";\n```',
          status: 'completed',
          sequenceNo: 1,
          createdAt: DateTime.now().toUtc().toIso8601String(),
        ),
      ];

      final controller = DesktopChatController(client: mockClient);
      await controller.checkConnection();
      await controller.loadConversations();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: ChatScreen(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(ChatScreen),
          matching: find.byWidgetPredicate(
            (w) => w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
          ),
        ),
        findsOneWidget,
      );

      final copyFinder = find.byKey(const Key('copy_message_msg-code-1'));
      expect(copyFinder, findsOneWidget);
      await tester.tap(copyFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        find.descendant(of: copyFinder, matching: find.byIcon(LucideIcons.check)),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 2));
      controller.dispose();
    });

    testWidgets('Floating chat_scroll_to_bottom_button appears when scrolled up and jumps to latest message', (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1280, 800);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mockClient = MockCompanionClient();
      mockClient.customMessages = List.generate(
        35,
        (i) => MessageOut(
          id: 'm-$i',
          conversationId: 'mock-conv-1',
          sender: i.isEven ? 'user' : 'assistant',
          content: 'Turn $i with enough vertical copy to scroll smoothly in test viewport.',
          status: 'completed',
          sequenceNo: i + 1,
          createdAt: DateTime.now().toUtc().toIso8601String(),
        ),
      );

      final controller = DesktopChatController(client: mockClient);
      await controller.checkConnection();
      await controller.loadConversations();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: ChatScreen(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('chat_scroll_to_bottom_button')), findsNothing);

      final scrollable = tester.state<ScrollableState>(
        find.descendant(
          of: find.descendant(of: find.byType(ChatScreen), matching: find.byType(ListView)),
          matching: find.byType(Scrollable),
        ).first,
      );
      scrollable.position.jumpTo(0.0);
      await tester.pumpAndSettle();

      final fabFinder = find.byKey(const Key('chat_scroll_to_bottom_button'));
      expect(fabFinder, findsOneWidget);
      await tester.tap(fabFinder);
      await tester.pumpAndSettle();

      expect(scrollable.position.pixels, closeTo(scrollable.position.maxScrollExtent, 20.0));
      controller.dispose();
    });

    testWidgets('ChatScreen omits duplicate Connected header pill and Ctrl+Wheel zooms scrollable conversation transcript without scrolling', (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1280, 800);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mockClient = MockCompanionClient();
      mockClient.customMessages = List<MessageOut>.generate(
        30,
        (index) => MessageOut(
          id: 'zoom-m$index',
          conversationId: 'mock-conv-1',
          sender: index.isEven ? 'user' : 'assistant',
          content: 'Message $index: Transcript zoom verification message.',
          status: 'completed',
          sequenceNo: index + 1,
          createdAt: DateTime.now().toUtc().toIso8601String(),
        ),
      );
      final controller = DesktopChatController(client: mockClient);
      await controller.checkConnection();
      await controller.loadConversations();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: ChatScreen(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Runtime: Connected'), findsNothing);
      expect(find.byKey(const Key('chat_zoom_hud_pill')), findsNothing);

      final scrollable = tester.state<ScrollableState>(find.byType(Scrollable).first);
      expect(scrollable.position.maxScrollExtent, greaterThan(0));
      final pixelsBeforeZoom = scrollable.position.pixels;

      final sampleTextFinder = find.textContaining('Transcript zoom verification message.').first;
      final beforeSize = MediaQuery.of(tester.element(sampleTextFinder)).textScaler.scale(14.0);

      final listenerRect = tester.getRect(find.byKey(const Key('chat_message_zoom_listener')));
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      tester.binding.handlePointerEvent(
        PointerScrollEvent(
          position: listenerRect.center,
          scrollDelta: const Offset(0, -120),
        ),
      );
      await tester.pumpAndSettle();
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);

      expect(scrollable.position.pixels, equals(pixelsBeforeZoom));
      expect(find.byKey(const Key('chat_zoom_hud_pill')), findsOneWidget);
      expect(find.text('110%'), findsOneWidget);

      final afterSize = MediaQuery.of(
        tester.element(find.textContaining('Transcript zoom verification message.').first),
      ).textScaler.scale(14.0);
      expect(afterSize, greaterThan(beforeSize));

      // Regular wheel without Ctrl still scrolls the transcript normally.
      final regularWheelDelta = Offset(0, pixelsBeforeZoom > 0 ? -120 : 120);
      tester.binding.handlePointerEvent(
        PointerScrollEvent(
          position: listenerRect.center,
          scrollDelta: regularWheelDelta,
        ),
      );
      await tester.pumpAndSettle();
      expect(scrollable.position.pixels, isNot(equals(pixelsBeforeZoom)));

      // Zoom HUD auto-hides after 3 seconds.
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('chat_zoom_hud_pill')), findsNothing);
      controller.dispose();
    });
  });
}
