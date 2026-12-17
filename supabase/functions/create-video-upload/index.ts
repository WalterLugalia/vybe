// import { createClient } from "npm:@supabase/supabase-js@2";

// const UPLOAD_TIMEOUT_SECONDS = 3600;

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

//   const { data: video, error: videoError } = await admin
//     .from("videos")
//     .insert({ user_id: userId })
//     .select("id")
//     .single();
//   if (videoError || !video) {
//     if (videoError?.code === "23503") {
//       return json({ error: "profile_required" }, 403);
//     }
//     return json({ error: "could_not_create_video" }, 500);
//   }

//   const discard = async () => {
//     await admin.from("videos").update({ status: "deleted" }).eq("id", video.id);
//   };

//   const muxResponse = await fetch("https://api.mux.com/video/v1/uploads", {
//     method: "POST",
//     headers: {
//       "Content-Type": "application/json",
//       Authorization: "Basic " + btoa(`${muxId}:${muxSecret}`),
//     },
//     body: JSON.stringify({
//       cors_origin: "*",
//       timeout: UPLOAD_TIMEOUT_SECONDS,
//       new_asset_settings: {
//         playback_policies: ["public"],
//         video_quality: "basic",
//         passthrough: video.id,
//       },
//     }),
//   });
//   if (!muxResponse.ok) {
//     await discard();
//     return json({ error: "mux_unavailable" }, 502);
//   }

//   const upload = (await muxResponse.json()).data as { id: string; url: string };
//   const expiresAt = new Date(
//     Date.now() + UPLOAD_TIMEOUT_SECONDS * 1000,
//   ).toISOString();

//   const { data: session, error: sessionError } = await admin
//     .from("video_upload_sessions")
//     .insert({
//       video_id: video.id,
//       user_id: userId,
//       mux_upload_id: upload.id,
//       expires_at: expiresAt,
//     })
//     .select("id")
//     .single();
//   if (sessionError || !session) {
//     await discard();
//     return json({ error: "could_not_create_session" }, 500);
//   }

//   const { error: statusError } = await admin
//     .from("videos")
//     .update({ status: "uploading" })
//     .eq("id", video.id);
//   if (statusError) {
//     await discard();
//     return json({ error: "could_not_start_upload" }, 500);
//   }

//   return json(
//     {
//       videoId: video.id,
//       uploadSessionId: session.id,
//       uploadUrl: upload.url,
//       expiresAt,
//     },
//     201,
//   );
// });