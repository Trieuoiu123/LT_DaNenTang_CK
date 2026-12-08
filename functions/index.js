const { onRequest } = require('firebase-functions/v2/https');
const { defineSecret } = require('firebase-functions/params');
const admin = require('firebase-admin');
const { GoogleGenerativeAI } = require('@google/generative-ai');

admin.initializeApp();
const db = admin.firestore();
const geminiApiKey = defineSecret('GEMINI_API_KEY');

/**
 * Cloud Function proxy cho Chatbot AI đi chợ DNGO.
 * - Xác thực Firebase ID Token nếu client gửi Authorization header.
 * - Giữ GEMINI_API_KEY hoàn toàn trên server (Firebase Secret Manager).
 * - Truyền đầy đủ lịch sử hội thoại + ngữ cảnh nguyên liệu từ Firestore.
 */
exports.aiChat = onRequest(
  {
    region: 'asia-southeast1',
    cors: true,
    secrets: [geminiApiKey],
  },
  async (req, res) => {
    if (req.method !== 'POST') {
      return res.status(405).json({ success: false, message: 'Method Not Allowed' });
    }

    try {
      let uid = 'anonymous';
      const authHeader = req.headers.authorization || '';
      if (authHeader.startsWith('Bearer ')) {
        const idToken = authHeader.slice(7).trim();
        try {
          const decoded = await admin.auth().verifyIdToken(idToken);
          uid = decoded.uid;
        } catch (err) {
          return res.status(401).json({ success: false, message: 'Token Firebase không hợp lệ' });
        }
      }

      const { message, conversation_id: conversationIdInput, history = [] } = req.body || {};
      if (!message || typeof message !== 'string' || !message.trim()) {
        return res.status(400).json({ success: false, message: 'Thiếu nội dung tin nhắn' });
      }

      const conversationId =
        typeof conversationIdInput === 'string' && conversationIdInput.trim()
          ? conversationIdInput.trim()
          : `conv_${Date.now()}`;

      // RAG nhẹ: lấy tối đa 20 nguyên liệu hiện có từ Firestore làm ngữ cảnh gợi ý
      const ingredientsSnap = await db.collection('ingredients').limit(20).get();
      const catalog = ingredientsSnap.docs.map((doc) => ({
        ma_nguyen_lieu: doc.id,
        ...doc.data(),
      }));

      const apiKey = geminiApiKey.value() || process.env.GEMINI_API_KEY;
      if (!apiKey) {
        return res.status(503).json({
          success: false,
          message: 'GEMINI_API_KEY chưa được cấu hình trên Firebase Secrets.',
        });
      }

      const genAI = new GoogleGenerativeAI(apiKey);
      const model = genAI.getGenerativeModel({
        model: 'gemini-2.5-flash',
        generationConfig: {
          responseMimeType: 'application/json',
        },
        systemInstruction: `Bạn là trợ lý đi chợ thông minh DNGO.
Hãy trả lời bằng tiếng Việt ngắn gọn, hữu ích và LUÔN trả về JSON hợp lệ theo schema:
{
  "response_type": "text" | "suggestions",
  "message": "câu trả lời cho người dùng",
  "suggestions": {
    "mon_an": [{"ma_mon_an": "", "ten_mon_an": "", "hinh_anh": ""}],
    "nguyen_lieu": [{"ma_nguyen_lieu": "", "ten_nguyen_lieu": "", "don_vi": "", "dinh_luong": ""}]
  }
}
Danh sách nguyên liệu tham khảo trong chợ: ${JSON.stringify(catalog.slice(0, 12))}`,
      });

      const formattedHistory = Array.isArray(history)
        ? history
            .filter((h) => h && typeof h.content === 'string')
            .map((h) => ({
              role: h.role === 'assistant' ? 'model' : 'user',
              parts: [{ text: h.content }],
            }))
        : [];

      const chat = model.startChat({ history: formattedHistory });
      const result = await chat.sendMessage(message.trim());
      const rawText = result.response.text();

      let parsed;
      try {
        parsed = JSON.parse(rawText);
      } catch (_) {
        parsed = {
          response_type: 'text',
          message: rawText,
          suggestions: { mon_an: [], nguyen_lieu: [] },
        };
      }

      // Lưu lịch sử hội thoại vào Firestore
      const sessionRef = db.collection('chat_sessions').doc(conversationId);
      await sessionRef.set(
        {
          userId: uid,
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true }
      );
      await sessionRef.collection('messages').add({
        userMessage: message.trim(),
        assistantMessage: parsed.message || '',
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      return res.status(200).json({
        success: true,
        response_type: parsed.response_type || 'text',
        message: parsed.message || '',
        conversation_id: conversationId,
        suggestions: parsed.suggestions || { mon_an: [], nguyen_lieu: [] },
      });
    } catch (error) {
      console.error('[aiChat] Error:', error);
      const status = error?.status === 429 ? 429 : 500;
      return res.status(status).json({
        success: false,
        message: status === 429 ? 'Hệ thống AI đang quá tải, vui lòng thử lại sau.' : 'Lỗi xử lý AI.',
      });
    }
  }
);
