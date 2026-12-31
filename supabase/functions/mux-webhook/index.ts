// import { createClient, type SupabaseClient } from "npm:@supabase/supabase-js@2";

// const TOLERANCE_SECONDS = 300;
// const UUID =
//   /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

// type MuxData = Record<string, any>;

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

// function hexToBytes(hex: string): Uint8Array | null {
//   if (hex.length === 0 || hex.length % 2 !== 0 || /[^0-9a-f]/i.test(hex)) {
//     return null;
//   }
//   const bytes = new Uint8Array(hex.length / 2);
//   for (let i = 0; i < bytes.length; i++) {
//     bytes[i] = parseInt(hex.slice(i * 2, i * 2 + 2), 16);
//   }
//   return bytes;
// }

// async function isValidSignature(
//   rawBody: string,
//   header: string | null,
//   secret: string,
// ): Promise<boolean> {
//   if (!header) {
//     return false;
//   }

//   const parts = Object.fromEntries(
//     header.split(",").map((part) => {
//       const index = part.indexOf("=");
//       return [part.slice(0, index).trim(), part.slice(index + 1).trim()];
//     }),
//   );
//   const timestamp = Number(parts.t);
//   const signature = hexToBytes(parts.v1 ?? "");
//   if (!Number.isInteger(timestamp) || !signature) {
//     return false;
//   }
//   if (Math.abs(Date.now() / 1000 - timestamp) > TOLERANCE_SECONDS) {
//     return false;
//   }

//   const encoder = new TextEncoder();
//   const key = await crypto.subtle.importKey(
//     "raw",
//     encoder.encode(secret),
//     { name: "HMAC", hash: "SHA-256" },
//     false,
//     ["verify"],
//   );
//   return await crypto.subtle.verify(
//     "HMAC",
//     key,
//     signature,
//     encoder.encode(`${timestamp}.${rawBody}`),
//   );
// }

// function check(error: { message: string } | null): void {
//   if (error) {
//     throw new Error(error.message);
//   }
// }

// function videoIdFrom(data: MuxData): string | null {
//   const value = data.passthrough;
//   return typeof value === "string" && UUID.test(value) ? value : null;
// }

// async function deleteMuxAsset(assetId: string): Promise<void> {
//   const tokenId = Deno.env.get("MUX_TOKEN_ID");
//   const tokenSecret = Deno.env.get("MUX_TOKEN_SECRET");
//   if (!tokenId || !tokenSecret) {
//     throw new Error("Mux secrets are missing.");
//   }

//   const response = await fetch(
//     `https://api.mux.com/video/v1/assets/${encodeURIComponent(assetId)}`,
//     {
//       method: "DELETE",
//       headers: { Authorization: "Basic " + btoa(`${tokenId}:${tokenSecret}`) },
//     },
//   );
//   if (!response.ok && response.status !== 404) {
//     throw new Error(`Mux refused to delete the asset (${response.status}).`);
//   }
// }

// async function onUploadAssetCreated(admin: SupabaseClient, data: MuxData) {
//   const uploadId = data.id;
//   const assetId = data.asset_id;
//   if (typeof uploadId !== "string" || typeof assetId !== "string") {
//     return;
//   }

//   const { data: session, error } = await admin
//     .from("video_upload_sessions")
//     .update({ status: "completed" })
//     .eq("mux_upload_id", uploadId)
//     .select("video_id")
//     .maybeSingle();
//   check(error);
//   if (!session) {
//     return;
//   }

//       const { data: video, error: findError } = await admin
//     .from("videos")
//     .select("status")
//     .eq("id", session.video_id)
//     .maybeSingle();
//   check(findError);
//   if (video?.status === "deleted") {
//     await deleteMuxAsset(assetId);
//     return;
//   }

//   const { error: videoError } = await admin
//     .from("videos")
//     .update({ mux_asset_id: assetId, status: "processing" })
//     .eq("id", session.video_id)
//     .in("status", ["uploading", "uploaded"]);
//   check(videoError);
// }

// async function onAssetReady(admin: SupabaseClient, data: MuxData) {
//   const videoId = videoIdFrom(data);
//   const assetId = data.id;
//   if (!videoId || typeof assetId !== "string") {
//     return;
//   }

//   const playbackId = data.playback_ids?.[0]?.id;
//   if (typeof playbackId !== "string") {
//     throw new Error("The asset is ready but has no playback id.");
//   }

//   const { error } = await admin
//     .from("videos")
//     .update({
//       status: "ready",
//       mux_asset_id: assetId,
//       mux_playback_id: playbackId,
//       duration_seconds: data.duration ?? null,
//       aspect_ratio: data.aspect_ratio ?? null,
//       error_message: null,
//     })
//     .eq("id", videoId)
//     .in("status", ["uploading", "uploaded", "processing", "ready"]);
//   check(error);
// }

// async function onAssetErrored(admin: SupabaseClient, data: MuxData) {
//   const videoId = videoIdFrom(data);
//   if (!videoId) {
//     return;
//   }

//   const messages = data.errors?.messages;
//   const message = Array.isArray(messages) && messages.length > 0
//     ? messages.join(" ")
//     : "Mux could not process this video.";

//   const { error } = await admin
//     .from("videos")
//     .update({ status: "failed", error_message: message })
//     .eq("id", videoId)
//     .in("status", ["uploading", "uploaded", "processing"]);
//   check(error);
// }

// async function onUploadEnded(
//   admin: SupabaseClient,
//   data: MuxData,
//   sessionStatus: "cancelled" | "failed",
// ) {
//   const uploadId = data.id;
//   if (typeof uploadId !== "string") {
//     return;
//   }

//   const { data: session, error } = await admin
//     .from("video_upload_sessions")
//     .update({ status: sessionStatus })
//     .eq("mux_upload_id", uploadId)
//     .select("video_id")
//     .maybeSingle();
//   check(error);
//   if (!session) {
//     return;
//   }

//   const { error: videoError } = await admin
//     .from("videos")
//     .update({
//       status: "failed",
//       error_message: sessionStatus === "cancelled"
//         ? "The upload was cancelled."
//         : "The upload did not complete.",
//     })
//     .eq("id", session.video_id)
//     .in("status", ["uploading", "uploaded"]);
//   check(videoError);
// }

// async function onAssetDeleted(admin: SupabaseClient, data: MuxData) {
//   const videoId = videoIdFrom(data);
//   if (!videoId) {
//     return;
//   }

//   const { error } = await admin
//     .from("videos")
//     .update({ status: "deleted" })
//     .eq("id", videoId)
//     .neq("status", "deleted");
//   check(error);
// }

// Deno.serve(async (request) => {
//   if (request.method !== "POST") {
//     return json({ error: "method_not_allowed" }, 405);
//   }

//   const secret = Deno.env.get("MUX_WEBHOOK_SECRET");
//   const url = Deno.env.get("SUPABASE_URL");
//   const key = serverKey();
//   if (!secret || !url || !key) {
//     return json({ error: "server_not_configured" }, 500);
//   }

//   const rawBody = await request.text();
//   const signature = request.headers.get("mux-signature");
//   if (!(await isValidSignature(rawBody, signature, secret))) {
//     return json({ error: "invalid_signature" }, 401);
//   }

//   let event: { type?: string; data?: MuxData };
//   try {
//     event = JSON.parse(rawBody);
//   } catch {
//     return json({ error: "invalid_body" }, 400);
//   }

//   const admin = createClient(url, key, { auth: { persistSession: false } });
//   const data = event.data ?? {};

//   try {
//     switch (event.type) {
//       case "video.upload.asset_created":
//         await onUploadAssetCreated(admin, data);
//         break;
//       case "video.asset.ready":
//         await onAssetReady(admin, data);
//         break;
//       case "video.asset.errored":
//         await onAssetErrored(admin, data);
//         break;
//       case "video.upload.cancelled":
//         await onUploadEnded(admin, data, "cancelled");
//         break;
//       case "video.upload.errored":
//         await onUploadEnded(admin, data, "failed");
//         break;
//       case "video.asset.deleted":
//         await onAssetDeleted(admin, data);
//         break;
//       default:
//         return json({ ignored: event.type ?? "unknown" });
//     }
//   } catch (error) {
//     console.error("mux-webhook failed", event.type, error);
//     return json({ error: "processing_failed" }, 500);
//   }

//   return json({ ok: true });
// });