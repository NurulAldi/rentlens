import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/conversation.dart';
import '../models/message.dart';

class ChatRepository {
  final _c = Supabase.instance.client;

  /// Get or create conversation between two users
  Future<Conversation> getOrCreateConversation({
    required String otherUserId,
    String? productId,
    String? bookingId,
  }) async {
    try {
      final currentUserId = _c.auth.currentUser!.id;

      debugPrint(
        '🔍 Getting/creating conversation between $currentUserId and $otherUserId',
      );

      // Try to find existing conversation
      final existing = await _c
          .from('conversations')
          .select()
          .or(
            'and(participant_1_id.eq.$currentUserId,participant_2_id.eq.$otherUserId),'
            'and(participant_1_id.eq.$otherUserId,participant_2_id.eq.$currentUserId)',
          )
          .maybeSingle();

      if (existing != null) {
        debugPrint('✅ Found existing conversation');
        return Conversation.fromJson(existing);
      }

      // Create new conversation
      debugPrint('➕ Creating new conversation');
      final data = {
        'participant_1_id': currentUserId,
        'participant_2_id': otherUserId,
        'product_id': productId,
        'booking_id': bookingId,
      };

      final row = await _c.from('conversations').insert(data).select().single();

      return Conversation.fromJson(row);
    } catch (e) {
      debugPrint('❌ Error getting/creating conversation: $e');
      rethrow;
    }
  }

  /// Get all conversations for current user
  Future<List<Conversation>> getConversations() async {
    try {
      final currentUserId = _c.auth.currentUser!.id;

      debugPrint('🔍 Fetching conversations for user $currentUserId');

      final rows = await _c
          .from('conversations')
          .select('''
            *,
            participant_1:profiles!conversations_participant_1_id_fkey(username, profile_image),
            participant_2:profiles!conversations_participant_2_id_fkey(username, profile_image),
            product:products(name)
          ''')
          .or(
            'participant_1_id.eq.$currentUserId,participant_2_id.eq.$currentUserId',
          )
          .order('updated_at', ascending: false);

      final conversations = <Conversation>[];

      for (var row in rows) {
        // Determine who is the "other" user
        final isParticipant1 = row['participant_1_id'] == currentUserId;
        final otherUser = isParticipant1
            ? row['participant_2']
            : row['participant_1'];

        // Get unread count
        final unreadCount = await getUnreadCount(row['id'] as String);

        conversations.add(
          Conversation.fromJson({
            ...row,
            'other_user_name': otherUser['username'],
            'other_user_image': otherUser['profile_image'],
            'product_name': row['product'] != null
                ? row['product']['name']
                : null,
            'unread_count': unreadCount,
          }),
        );
      }

      debugPrint('✅ Fetched ${conversations.length} conversations');
      return conversations;
    } catch (e) {
      debugPrint('❌ Error fetching conversations: $e');
      return [];
    }
  }

  /// Get messages in a conversation
  Future<List<Message>> getMessages(String conversationId) async {
    try {
      debugPrint('🔍 Fetching messages for conversation $conversationId');

      final rows = await _c
          .from('messages')
          .select('''
            *,
            sender:profiles!messages_sender_id_fkey(username, profile_image)
          ''')
          .eq('conversation_id', conversationId)
          .order('created_at', ascending: true);

      final messages = rows.map<Message>((row) {
        return Message.fromJson({
          ...row,
          'sender_name': row['sender']['username'],
          'sender_image': row['sender']['profile_image'],
        });
      }).toList();

      debugPrint('✅ Fetched ${messages.length} messages');
      return messages;
    } catch (e) {
      debugPrint('❌ Error fetching messages: $e');
      return [];
    }
  }

  /// Send a message
  Future<Message> sendMessage({
    required String conversationId,
    required String content,
    String messageType = 'text',
    String? attachmentUrl,
  }) async {
    try {
      final currentUserId = _c.auth.currentUser!.id;

      debugPrint('📤 Sending message to conversation $conversationId');

      final data = {
        'conversation_id': conversationId,
        'sender_id': currentUserId,
        'content': content,
        'message_type': messageType,
        'attachment_url': attachmentUrl,
      };

      final row = await _c.from('messages').insert(data).select().single();

      // Update conversation's last message
      await _c
          .from('conversations')
          .update({
            'last_message': content,
            'last_message_time': DateTime.now().toIso8601String(),
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', conversationId);

      debugPrint('✅ Message sent');
      return Message.fromJson(row);
    } catch (e) {
      debugPrint('❌ Error sending message: $e');
      rethrow;
    }
  }

  /// Mark messages as read
  Future<void> markAsRead(String conversationId) async {
    try {
      final currentUserId = _c.auth.currentUser!.id;

      debugPrint('✅ Marking messages as read in conversation $conversationId');

      await _c
          .from('messages')
          .update({'is_read': true})
          .eq('conversation_id', conversationId)
          .neq('sender_id', currentUserId)
          .eq('is_read', false);

      debugPrint('✅ Messages marked as read');
    } catch (e) {
      debugPrint('❌ Error marking messages as read: $e');
    }
  }

  /// Get unread message count for a conversation
  Future<int> getUnreadCount(String conversationId) async {
    try {
      final currentUserId = _c.auth.currentUser!.id;

      final rows = await _c
          .from('messages')
          .select()
          .eq('conversation_id', conversationId)
          .neq('sender_id', currentUserId)
          .eq('is_read', false);

      return rows.length;
    } catch (e) {
      debugPrint('❌ Error getting unread count: $e');
      return 0;
    }
  }

  /// Get total unread messages across all conversations
  Future<int> getTotalUnreadCount() async {
    try {
      final currentUserId = _c.auth.currentUser!.id;

      final conversations = await _c
          .from('conversations')
          .select('id')
          .or(
            'participant_1_id.eq.$currentUserId,participant_2_id.eq.$currentUserId',
          );

      int total = 0;
      for (var conv in conversations) {
        total += await getUnreadCount(conv['id'] as String);
      }

      return total;
    } catch (e) {
      debugPrint('❌ Error getting total unread count: $e');
      return 0;
    }
  }

  /// Subscribe to new messages in a conversation (real-time)
  RealtimeChannel subscribeToMessages(
    String conversationId,
    void Function(Message) onNewMessage,
  ) {
    debugPrint('🔔 Subscribing to messages in conversation $conversationId');

    final channel = _c
        .channel('messages:$conversationId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'conversation_id',
            value: conversationId,
          ),
          callback: (payload) async {
            debugPrint('📨 New message received');
            final messageData = payload.newRecord;

            // Fetch sender profile information
            final senderId = messageData['sender_id'];
            final profileData = await _c
                .from('profiles')
                .select('username, profile_image')
                .eq('id', senderId)
                .single();

            // Add sender info to message data
            messageData['sender_name'] = profileData['username'];
            messageData['sender_image'] = profileData['profile_image'];

            final message = Message.fromJson(messageData);
            onNewMessage(message);
          },
        )
        .subscribe();

    return channel;
  }

  /// Unsubscribe from real-time updates
  Future<void> unsubscribe(RealtimeChannel channel) async {
    await _c.removeChannel(channel);
    debugPrint('🔕 Unsubscribed from real-time updates');
  }

  /// Delete a conversation
  Future<void> deleteConversation(String conversationId) async {
    try {
      debugPrint('🗑️ Deleting conversation $conversationId');

      await _c.from('conversations').delete().eq('id', conversationId);

      debugPrint('✅ Conversation deleted');
    } catch (e) {
      debugPrint('❌ Error deleting conversation: $e');
      rethrow;
    }
  }
}
