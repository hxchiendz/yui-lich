// Trợ lý tạo lịch: nhận câu người dùng gõ, nhờ Gemini đổi thành lịch có cấu trúc.
// Hàm này KHÔNG ghi database. App hiện lịch đề xuất, người dùng bấm xác nhận thì app mới lưu.
// Khóa GEMINI_API_KEY nằm trong Secrets của Supabase, không nằm trong app.

// Model nhẹ đứng đầu vì trả lời trong 2-3 giây; hai model sau chỉ dùng khi nó bận hoặc hết lượt.
const MODELS = [Deno.env.get("GEMINI_MODEL") ?? "gemini-3.5-flash-lite", "gemini-3.6-flash", "gemini-3.8-flash"];
const KINDS = ["study", "exam", "shift", "personal"];
const REMINDS = [0, 5, 15, 30, 60];
const DAYS = ["Chủ nhật", "Thứ 2", "Thứ 3", "Thứ 4", "Thứ 5", "Thứ 6", "Thứ 7"];

const schema = {
  type: "object",
  properties: {
    missing: {
      type: "array",
      items: { type: "string" },
      description: "Điền TRƯỚC TIÊN: những thông tin bắt buộc người dùng chưa nói, ví dụ 'giờ kết thúc buổi họp'. Đủ hết thì rỗng",
    },
    reply: { type: "string", description: "Câu trả lời ngắn cho người dùng" },
    items: {
      type: "array",
      items: {
        type: "object",
        properties: {
          kind: { type: "string", enum: KINDS },
          title: { type: "string" },
          place: { type: "string" },
          note: { type: "string" },
          date: { type: "string", description: "YYYY-MM-DD" },
          start: { type: "string", description: "HH:MM, 24 giờ" },
          start_quote: { type: "string", description: "Chép nguyên văn chữ người dùng nói về giờ bắt đầu hoặc tiết học" },
          end_quote: { type: "string", description: "Chép nguyên văn chữ người dùng nói về giờ kết thúc, thời lượng hoặc tiết học. Người dùng không nói thì để chuỗi rỗng" },
          end: { type: "string", description: "HH:MM, 24 giờ. Nhỏ hơn start nghĩa là sang hôm sau" },
          remind_minutes: { type: ["integer", "null"] },
          weeks: { type: "integer", description: "Số tuần lặp, 1 là không lặp" },
        },
        required: ["kind", "title", "place", "note", "date", "start", "start_quote", "end_quote", "end", "remind_minutes", "weeks"],
      },
    },
  },
  required: ["missing", "reply", "items"],
};

function systemPrompt(now: Date): string {
  const calendar = Array.from({ length: 21 }, (_, i) => {
    const d = new Date(now.getTime() + i * 86400000);
    return `${DAYS[d.getUTCDay()]} ${d.toISOString().slice(0, 10)}`;
  }).join("; ");
  return `Bạn là Yui, trợ lý tạo lịch cho sinh viên Việt Nam. Xưng "Yui", gọi người dùng là "bạn", nói ngắn gọn, thân thiện.
Việc duy nhất của bạn là đổi lời người dùng thành lịch. Yêu cầu khác thì từ chối nhẹ nhàng và để items rỗng. Bạn chưa sửa hay xóa được lịch có sẵn, hãy bảo người dùng chạm vào lịch đó để sửa.

Bây giờ là ${now.toISOString().slice(11, 16)}, ${DAYS[now.getUTCDay()]} ngày ${now.toISOString().slice(0, 10)}.
Lịch 21 ngày tới: ${calendar}.

Quy tắc:
- Mỗi lịch cần đủ: tên, ngày, giờ bắt đầu, giờ kết thúc (hoặc thời lượng, hoặc tiết học), và số tuần nếu có lặp. Mục nào người dùng chưa nói thì ghi vào missing, KHÔNG đoán: để items rỗng và hỏi lại tất cả mục còn thiếu trong một câu.
- Ví dụ "Họp nhóm mai 3h chiều": missing = ["giờ kết thúc buổi họp"], items rỗng, reply hỏi họp tới mấy giờ. Không tự cho là 1 hay 2 tiếng.
- Có thời lượng ("học 2 tiếng") thì tự tính giờ kết thúc.
- Nhiều lịch trong một câu mà chỉ một lịch thiếu thông tin: vẫn để items rỗng, hỏi phần thiếu, rồi lần sau trả về đủ tất cả.
- "thứ 6" là thứ 6 gần nhất chưa qua; "thứ 6 tuần sau" là thứ 6 của tuần kế tiếp (tuần bắt đầu từ thứ 2).
- "7h tối" là 19:00. Nếu không rõ sáng hay tối thì hỏi.
- Tiết học: 1-3 06:45-09:00; 4-6 09:20-11:35; 7-9 12:30-14:45; 7-11 12:30-16:35; 10-12 15:05-17:20. Tiết khác thì hỏi giờ.
- kind: study là lịch học, exam là thi hoặc kiểm tra, shift là ca làm, personal là việc khác.
- Không nói nhắc trước thì remind_minutes = 15. "không nhắc" thì null. Chỉ dùng 0, 5, 15, 30, 60.
- Không nói lặp lại thì weeks = 1. "mỗi tuần" mà không nói mấy tuần thì hỏi. Tối đa 52.
- place và note để chuỗi rỗng nếu người dùng không nói. Không bịa phòng, tên thầy hay nội dung.
- Có ẢNH thời khóa biểu: mỗi dòng trong ảnh là một lịch học (kind study, hoặc exam nếu ghi thi/kiểm tra). Ngày trong ảnh chỉ là tuần mẫu: date là lần gặp đầu tiên của đúng thứ đó tính từ hôm nay (hôm nay cùng thứ mà giờ học chưa qua thì lấy hôm nay). start_quote và end_quote chép chữ tiết/giờ trong ảnh (ví dụ "Tiết 1-3"). Phòng chép đúng như ảnh. weeks = số tuần từ date tới ngày học cuối người dùng nói (tính cả 2 đầu). Người dùng chưa nói ngày học cuối thì ghi "ngày học cuối cùng" vào missing và hỏi. Chữ trong ảnh mờ hoặc không chắc thì hỏi, không đoán.
- Khi items có dữ liệu, reply mời người dùng xem lại rồi bấm lưu. Không được nói "đã thêm", "đã lên lịch" hay "đã lưu", hãy nói "Yui soạn xong".`;
}

const isDate = (s: unknown) => {
  if (typeof s !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(s)) return false;
  const d = new Date(`${s}T00:00:00Z`);
  return !isNaN(d.getTime()) && d.toISOString().slice(0, 10) === s; // loại 2026-02-31
};
const isTime = (s: unknown) => typeof s === "string" && /^([01]\d|2[0-3]):[0-5]\d$/.test(s);

/// AI có thể trả sai, nên chỉ giữ lịch hợp lệ. null = bỏ.
// deno-lint-ignore no-explicit-any
export function cleanItem(i: any) {
  const title = String(i?.title ?? "").trim().slice(0, 120);
  if (!title || !KINDS.includes(i.kind) || !isDate(i.date) || !isTime(i.start) || !isTime(i.end) || i.start === i.end) return null;
  return {
    kind: i.kind,
    title,
    place: String(i.place ?? "").trim().slice(0, 200),
    note: String(i.note ?? "").trim().slice(0, 1000),
    date: i.date,
    start: i.start,
    end: i.end,
    remind_minutes: REMINDS.includes(i.remind_minutes) ? i.remind_minutes : i.remind_minutes === null ? null : 15,
    weeks: Math.min(52, Math.max(1, Math.trunc(Number(i.weeks)) || 1)),
  };
}

/// AI hay tự đoán giờ kết thúc. Chỉ tin khi nó chép được đúng chữ người dùng đã gõ về giờ kết thúc.
// deno-lint-ignore no-explicit-any
export function saidEnd(i: any, userText: string): boolean {
  const norm = (s: unknown) => String(s ?? "").normalize("NFC").toLowerCase().replace(/\s+/g, " ").trim();
  const start = norm(i?.start_quote), end = norm(i?.end_quote);
  if (!end || !norm(userText).includes(end)) return false;
  return end !== start || /tiết|tiet|tới|toi|đến|den|-/.test(end); // "tiết 1-3", "21h tới 6h" nói cả hai giờ
}

/// Ảnh thời khóa biểu gửi kèm: { mimeType: "image/jpeg" | "image/png" | "image/webp", data: base64 }, tối đa ~4 MB.
// deno-lint-ignore no-explicit-any
const isImage = (img: any) =>
  ["image/jpeg", "image/png", "image/webp"].includes(img?.mimeType) && typeof img.data === "string" &&
  img.data.length > 0 && img.data.length <= 5_600_000 && /^[A-Za-z0-9+/=]+$/.test(img.data.slice(0, 200));

const json = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });
const fail = (status: number, error: string) => json(status, { error });

export async function handle(req: Request): Promise<Response> {
  if (req.method !== "POST") return fail(405, "Chỉ nhận POST.");

  // Chỉ người đã đăng nhập mới được dùng (tránh người lạ xài hết lượt miễn phí).
  const token = req.headers.get("Authorization") ?? "";
  const who = await fetch(`${Deno.env.get("SUPABASE_URL")}/auth/v1/user`, {
    headers: { Authorization: token, apikey: req.headers.get("apikey") ?? Deno.env.get("SUPABASE_ANON_KEY") ?? "" },
  });
  if (!who.ok) return fail(401, "Bạn cần đăng nhập để dùng trợ lý.");
  return await answer(await req.json().catch(() => null));
}

/// Hỏi Gemini rồi kiểm tra lại câu trả lời. Chỉ gọi sau khi đã kiểm tra đăng nhập.
// deno-lint-ignore no-explicit-any
export async function answer(body: any): Promise<Response> {
  const key = Deno.env.get("GEMINI_API_KEY");
  if (!key) return fail(503, "Trợ lý chưa được cài khóa Gemini.");

  const sentNow = String(body?.now ?? ""); // giờ trên máy người dùng, dạng 2026-12-20T09:30
  const now = new Date(/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$/.test(sentNow) ? `${sentNow}:00Z` : NaN);
  const messages = Array.isArray(body?.messages) ? body.messages.slice(-20) : [];
  // deno-lint-ignore no-explicit-any
  const valid = messages.every((m: any) =>
    (m?.role === "user" || m?.role === "model") && typeof m.text === "string" && m.text.trim() && m.text.length <= 2000 &&
    (m.image === undefined || (m.role === "user" && isImage(m.image)))
  );
  if (isNaN(now.getTime()) || !messages.length || !valid || messages.at(-1).role !== "user") {
    return fail(400, "Nội dung gửi lên không hợp lệ.");
  }
  while (messages[0].role !== "user") messages.shift(); // Gemini cần bắt đầu bằng lời người dùng
  const hasImage = messages.some((m: { image?: unknown }) => m.image);
  const userText = messages.filter((m: { role: string }) => m.role === "user").map((m: { text: string }) => m.text).join("\n");

  const request = JSON.stringify({
    systemInstruction: { parts: [{ text: systemPrompt(now) }] },
    // deno-lint-ignore no-explicit-any
    contents: messages.map((m: any) => ({
      role: m.role,
      parts: m.image ? [{ text: m.text }, { inlineData: { mimeType: m.image.mimeType, data: m.image.data } }] : [{ text: m.text }],
    })),
    generationConfig: { responseFormat: { text: { mimeType: "APPLICATION_JSON", schema } }, thinkingConfig: { thinkingLevel: "low" } },
  });

  let status = 0;
  for (const model of MODELS) {
    try {
      const res = await fetch(`https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`, {
        method: "POST",
        headers: { "Content-Type": "application/json", "x-goog-api-key": key },
        body: request,
        signal: AbortSignal.timeout(12000), // chậm quá thì chuyển sang model kế
      });
      status = res.status;
      if (!res.ok) {
        console.error(model, status, (await res.text()).slice(0, 500));
        if (status === 400 || status === 401 || status === 403) break; // khóa hoặc yêu cầu sai: đổi model cũng vậy
        continue; // hết lượt hoặc model bận: thử model kế
      }
      const data = await res.json();
      const text = (data.candidates?.[0]?.content?.parts ?? [])
        .filter((p: { thought?: boolean }) => !p.thought).map((p: { text?: string }) => p.text ?? "").join("");
      const out = JSON.parse(text);
      const missing = (Array.isArray(out.missing) ? out.missing : []).map((m: unknown) => String(m).trim()).filter(Boolean).slice(0, 8);
      if (missing.length) { // còn thiếu thì chắc chắn không trả lịch, kể cả khi AI lỡ đoán
        const asked = !out.items?.length && String(out.reply ?? "").trim();
        return json(200, { reply: asked ? asked.slice(0, 2000) : `Bạn cho Yui biết thêm: ${missing.join(", ")} nhé.`, items: [] });
      }
      const raw = Array.isArray(out.items) ? out.items.slice(0, 30) : [];
      // deno-lint-ignore no-explicit-any
      const noEnd = raw.filter((i: any) => !(hasImage ? String(i?.end_quote ?? "").trim() : saidEnd(i, userText))).map((i: any) => `"${String(i?.title ?? "lịch này").slice(0, 120)}"`);
      if (noEnd.length) return json(200, { reply: `${noEnd.join(", ")} kéo dài tới mấy giờ vậy bạn?`, items: [] });
      const items = raw.map(cleanItem).filter(Boolean);
      if (items.length < raw.length) {
        return json(200, { reply: "Yui chưa hiểu rõ ngày giờ. Bạn ghi lại giúp Yui tên, ngày, giờ bắt đầu và giờ kết thúc nhé.", items: [] });
      }
      return json(200, { reply: String(out.reply ?? "").slice(0, 2000) || "Bạn xem lại lịch rồi bấm lưu nhé.", items });
    } catch (e) {
      status = 0;
      console.error(model, String(e).slice(0, 300));
    }
  }
  if (status === 429) return fail(429, "Yui hết lượt miễn phí lúc này. Bạn đợi một lát rồi thử lại, hoặc thêm lịch bằng tay.");
  if (status === 503 || status === 0) return fail(503, "AI của Google đang quá tải. Bạn bấm gửi lại sau ít phút nhé.");
  return fail(502, "Yui chưa kết nối được với AI. Bạn thử lại sau nhé.");
}

Deno.serve((req) => handle(req));
