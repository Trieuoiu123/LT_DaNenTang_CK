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

      // RAG: lấy tối đa 50 nguyên liệu hiện có từ Firestore làm ngữ cảnh gợi ý
      const ingredientsSnap = await db.collection('ingredients').limit(50).get();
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
Danh sách nguyên liệu tham khảo trong chợ: ${JSON.stringify(catalog)}`,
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

      const rawSuggestions = parsed.suggestions && typeof parsed.suggestions === 'object'
        ? parsed.suggestions
        : { mon_an: [], nguyen_lieu: [] };
      const enrichedIngredients = Array.isArray(rawSuggestions.nguyen_lieu)
        ? rawSuggestions.nguyen_lieu.map((item) => {
            const id = (item && item.ma_nguyen_lieu ? item.ma_nguyen_lieu : '').toString();
            const name = (item && item.ten_nguyen_lieu ? item.ten_nguyen_lieu : '').toString();
            const matched =
              catalog.find((c) => c.ma_nguyen_lieu === id) ||
              catalog.find((c) => name && (c.ten_nguyen_lieu || '').toLowerCase().includes(name.toLowerCase()));
            const resolvedId = matched ? matched.ma_nguyen_lieu : id;
            const firstSeller = matched && Array.isArray(matched.sellers) && matched.sellers.length > 0
              ? matched.sellers[0]
              : null;
            return {
              ma_nguyen_lieu: resolvedId,
              ten_nguyen_lieu: matched ? matched.ten_nguyen_lieu : name,
              don_vi: (item && item.don_vi ? item.don_vi : matched ? matched.don_vi : '').toString(),
              dinh_luong: item && item.dinh_luong !== undefined ? String(item.dinh_luong) : '1',
              hinh_anh: (item && item.hinh_anh ? item.hinh_anh : matched ? matched.hinh_anh : '').toString(),
              gian_hang_suggest: firstSeller
                ? {
                    ma_gian_hang: firstSeller.ma_gian_hang || '',
                    ten_gian_hang: firstSeller.ten_gian_hang || '',
                    vi_tri: firstSeller.vi_tri || '',
                    gia: String(firstSeller.gia_cuoi || firstSeller.gia_goc || 0),
                    don_vi_ban: firstSeller.don_vi_ban || matched.don_vi || 'Kg',
                    so_luong: Number(firstSeller.so_luong_ban || 10),
                  }
                : null,
              actions: {
                can_view_detail: Boolean(resolvedId),
                can_add_to_cart: Boolean(resolvedId && firstSeller),
                detail_endpoint: `/api/buyer/nguyen-lieu/${resolvedId}`,
                add_to_cart_endpoint: firstSeller ? '/api/buyer/cart/items' : null,
              },
            };
          })
        : [];

      return res.status(200).json({
        success: true,
        response_type: parsed.response_type || 'text',
        message: parsed.message || '',
        conversation_id: conversationId,
        suggestions: {
          mon_an: Array.isArray(rawSuggestions.mon_an) ? rawSuggestions.mon_an : [],
          nguyen_lieu: enrichedIngredients,
        },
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
