const functions = require("firebase-functions/v2");
const firestore = require("firebase-functions/v2/firestore");
const admin = require("firebase-admin");

// Globalne opcije za sve v2 funkcije
functions.setGlobalOptions({ maxInstances: 10 });

admin.initializeApp();

// Helper: pošalji notifikaciju na listu tokena
async function sendPushToTokens(tokens, title, body, data) {
  if (!tokens || tokens.length === 0) {
    console.log("Nema FCM tokena, ne šaljem push.");
    return;
  }

  const message = {
    notification: {
      title,
      body,
    },
    data: data,
    tokens: tokens,
  };

  const response = await admin.messaging().sendEachForMulticast(message);
  console.log("FCM send response:", response.successCount, "uspješno.");
}

// Trigger na novu poruku u chatu: chats/{chatId}/messages/{messageId}
exports.onNewChatMessage = firestore.onDocumentCreated(
  "chats/{chatId}/messages/{messageId}",
  async (event) => {
    const snap = event.data;
    if (!snap) {
      console.log("Nema podataka u eventu.");
      return;
    }

    const messageData = snap.data();
    const chatId = event.params.chatId;

    const senderId = messageData.senderId;
    const text = messageData.text || "";
    const type = messageData.type || "text";

    console.log("Nova poruka u chatu:", chatId, "od:", senderId);

    if (!senderId) {
      console.log("Nema senderId u poruci, prekidam.");
      return;
    }

    // Uzmi chat dokument da saznaš korisnike i imena
    const chatRef = admin.firestore().collection("chats").doc(chatId);
    const chatSnap = await chatRef.get();

    if (!chatSnap.exists) {
      console.log("Chat ne postoji:", chatId);
      return;
    }

    const chat = chatSnap.data();
    const users = chat.users || [];
    const userNames = chat.userNames || {};
    const businessName = chat.businessName || null;

    if (!Array.isArray(users) || users.length < 2) {
      console.log("Neispravan users array za chat:", chatId, users);
      return;
    }

    // Primatelj je drugi korisnik u nizu
    const recipientId = users.find((u) => u !== senderId);
    if (!recipientId) {
      console.log("Primatelj nije pronađen za chat:", chatId);
      return;
    }

    const senderName =
      userNames[senderId] ||
      businessName ||
      "Nova poruka";

    let bodyText = "";
    if (type === "image") {
      bodyText = "Poslana je slika";
    } else if (text && text.trim().length > 0) {
      bodyText = text.trim();
    } else {
      bodyText = "Nova poruka";
    }

    // Data payload za navigaciju u aplikaciji
    const dataPayload = {
      chatId: chatId,
      otherUserId: senderId,
      otherUserName: senderName,
    };

    // Čitamo jedan token iz users/{recipientId}.fcmToken
    const userDoc = await admin
      .firestore()
      .collection("users")
      .doc(recipientId)
      .get();

    if (!userDoc.exists) {
      console.log("User doc ne postoji za:", recipientId);
      return;
    }

    const userData = userDoc.data() || {};
    const singleToken = userData.fcmToken;

    if (!singleToken) {
      console.log("Nema fcmToken za user:", recipientId);
      return;
    }

    const tokens = [singleToken];

    await sendPushToTokens(tokens, senderName, bodyText, dataPayload);
  }
);
