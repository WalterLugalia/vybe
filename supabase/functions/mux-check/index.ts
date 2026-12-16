// Deno.serve(async () => {
//   const tokenId = Deno.env.get("MUX_TOKEN_ID");
//   const tokenSecret = Deno.env.get("MUX_TOKEN_SECRET");

//   if (!tokenId || !tokenSecret) {
//     return Response.json(
//       { ok: false, reason: "Mux secrets are missing" },
//       { status: 500 },
//     );
//   }

//   const response = await fetch("https://api.mux.com/video/v1/assets?limit=1", {
//     headers: { Authorization: "Basic " + btoa(`${tokenId}:${tokenSecret}`) },
//   });

//   return Response.json({ ok: response.ok, muxStatus: response.status });
// });