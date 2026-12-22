// import { createClient } from "npm:@supabase/supabase-js@2";

// const UUID =
//   /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

// function json(body: unknown, status = 200): Response {
//   return Response.json(body, { status });
// }

// function serverKey(): string | null {
//   const custom = Deno.env.get("SB_SECRET_KEY");
//   if (custom) {
//     return custom;
//   }

//   const keys = Deno.env.get("SUPABASE_SECRET_KEYS");
//   if (keys) {
//     try {
//       const parsed = JSON.parse(keys) as Record<string, string>;
//       const first = parsed["default"] ?? Object.values(parsed)[0];
//       if (first) {
//         return first;
//       }
//     } catch {
//       // Fall through to the older key below.
//     }
//   }

//   return Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? null;
// }

// Deno.serve(async (request) => {
//   if (request.method !== "POST") {
//     return json({ error: "method_not_allowed" }, 405);
//   }

//   const token = request.headers
//     .get("Authorization")
//     ?.replace(/^Bearer\s+/i, "");
//   if (!token) {
//     return json({ error: "unauthorized" }, 401);
//   }

//   const url = Deno.env.get("SUPABASE_URL");
//   const key = serverKey();
//   const muxId = Deno.env.get("MUX_TOKEN_ID");
//   const muxSecret = Deno.env.get("MUX_TOKEN_SECRET");
//   if (!url || !key || !muxId || !muxSecret) {
//     return json({ error: "server_not_configured" }, 500);
//   }

//   const admin = createClient(url, key, { auth: { persistSession: false } });

//   const { data: userData, error: userError } = await admin.auth.getUser(token);
//   if (userError || !userData.user) {
//     return json({ error: "unauthorized" }, 401);
//   }
//   const userId = userData.user.id;

//   const body = await request.json().catch(() => null);
//   const videoId = body?.videoId;
//   if (typeof videoId !== "string" || !UUID.test(videoId)) {
//     return json({ error: "invalid_video_id" }, 400);
//   }

//   const { data: video, error: findError } = await admin
//     .from("videos")
//     .select("id, user_id, status, mux_asset_id")
//     .eq("id", videoId)
//     .maybeSingle();
//   if (findError) {
//     return json({ error: "could_not_read_video" }, 500);
//   }
//   if (!video || video.user_id !== userId) {
//     return json({ error: "not_found" }, 404);
//   }
//   if (video.status === "deleted") {
//     return json({ ok: true });
//   }

//   const muxHeaders = {
//     Authorization: "Basic " + btoa(`${muxId}:${muxSecret}`),
//   };

//   const { data: sessions } = await admin
//     .from("video_upload_sessions")
//     .select("id, mux_upload_id")
//     .eq("video_id", video.id)
//     .in("status", ["created", "uploading"]);

//   for (const session of sessions ?? []) {
//     if (session.mux_upload_id) {
//       await fetch(
//         `https://api.mux.com/video/v1/uploads/${
//           encodeURIComponent(session.mux_upload_id)
//         }/cancel`,
//         { method: "PUT", headers: muxHeaders },
//       ).catch(() => undefined);
//     }
//     await admin
//       .from("video_upload_sessions")
//       .update({ status: "cancelled" })
//       .eq("id", session.id);
//   }

//   if (video.mux_asset_id) {
//     const muxResponse = await fetch(
//       `https://api.mux.com/video/v1/assets/${
//         encodeURIComponent(video.mux_asset_id)
//       }`,
//       { method: "DELETE", headers: muxHeaders },
//     );
//     if (!muxResponse.ok && muxResponse.status !== 404) {
//       return json({ error: "mux_unavailable" }, 502);
//     }
//   }

//   const { error: updateError } = await admin
//     .from("videos")
//     .update({ status: "deleted" })
//     .eq("id", video.id);
//   if (updateError) {
//     return json({ error: "could_not_delete_video" }, 500);
//   }

//   return json({ ok: true });
// });