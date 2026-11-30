const { onValueCreated } = require('firebase-functions/v2/database');
const { initializeApp } = require('firebase-admin/app');
const { getDatabase } = require('firebase-admin/database');
const { getMessaging } = require('firebase-admin/messaging');

initializeApp();

exports.onDirectMessageCreated = onValueCreated(
  '/chats/direct/{threadId}/messages/{messageId}',
  async (event) => {
    const message = event.data.val();
    if (!message || !message.text) return;

    const threadId = event.params.threadId;
    const senderId = message.senderId || '';
    const senderName = message.senderName || 'Pesan Baru';

    // Format threadId pada ChatsConfig: "${uidA}_${uidB}"
    const uids = threadId.split('_');
    const receiverUid = uids.find((id) => id && id !== senderId);
    if (!receiverUid) return;

    const db = getDatabase();
    const tokenSnap = await db
      .ref(`members/matrix_member/${receiverUid}/fcmToken`)
      .get();

    const fcmToken = tokenSnap.val();
    if (!fcmToken) return;

    await getMessaging().send({
      token: fcmToken,
      notification: {
        title: senderName,
        body: message.text,
      },
      data: {
        type: 'direct_chat',
        peerUid: senderId,
        threadId: threadId,
      },
      android: {
        priority: 'high',
        notification: {
          channelId: 'chats_channel',
        },
      },
    });
  }
);