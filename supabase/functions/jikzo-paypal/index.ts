// JIKZO Creative PayPal checkout — sandbox first
// Keep PAYPAL_CLIENT_ID and PAYPAL_CLIENT_SECRET in Supabase Function Secrets only.

const corsHeaders = {
  "Access-Control-Allow-Origin": "https://my-gaming-hub.github.io",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Vary": "Origin",
};

const PRODUCTS: Record<string, { name: string; zar: number }> = {
  "YouTube Thumbnail Pack": { name: "YouTube Thumbnail Pack", zar: 99 },
  "YouTube Channel Banner": { name: "YouTube Channel Banner", zar: 89 },
  "Stream Overlay Starter": { name: "Stream Overlay Starter", zar: 179 },
  "Gaming Profile Bundle": { name: "Gaming Profile Bundle", zar: 129 },
  "Social Media Post Pack": { name: "Social Media Post Pack", zar: 149 },
  "Instagram Story Pack": { name: "Instagram Story Pack", zar: 99 },
  "Business Flyer Design": { name: "Business Flyer Design", zar: 79 },
  "Business Logo Starter": { name: "Business Logo Starter", zar: 199 },
  "Business Brand Kit": { name: "Business Brand Kit", zar: 349 },
  "CV / Resume Design": { name: "CV / Resume Design", zar: 69 },
  "Professional Invoice Template": { name: "Professional Invoice Template", zar: 59 },
  "Small Business Starter Bundle": { name: "Small Business Starter Bundle", zar: 299 },
  "Phone Wallpaper Pack": { name: "Phone Wallpaper Pack", zar: 49 },
  "Desktop Wallpaper Pack": { name: "Desktop Wallpaper Pack", zar: 59 },
  "E-book Cover Design": { name: "E-book Cover Design", zar: 129 },
  "Podcast Cover Art": { name: "Podcast Cover Art", zar: 99 },
  "Gaming YouTube Intro": { name: "Gaming YouTube Intro", zar: 199 },
  "Short-Form Video Edit": { name: "Short-Form Video Edit", zar: 149 },
  "One-Page Website Starter": { name: "One-Page Website Starter", zar: 499 },
  "Creator Launch Bundle": { name: "Creator Launch Bundle", zar: 279 },
};

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });

async function paypalAccessToken(base: string, clientId: string, secret: string) {
  const credentials = btoa(clientId + ":" + secret);
  const response = await fetch(base + "/v1/oauth2/token", {
    method: "POST",
    headers: {
      "Authorization": "Basic " + credentials,
      "Content-Type": "application/x-www-form-urlencoded",
    },
    body: "grant_type=client_credentials",
  });
  const data = await response.json();
  if (!response.ok || !data.access_token) {
    throw new Error("PayPal authentication failed. Check the Client ID and Client Secret in Supabase.");
  }
  return data.access_token as string;
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "Method not allowed." }, 405);

  const origin = req.headers.get("origin") || "";
  if (origin && origin !== "https://my-gaming-hub.github.io") {
    return json({ error: "This checkout request is not from the JIKZO website." }, 403);
  }

  try {
    const clientId = Deno.env.get("PAYPAL_CLIENT_ID");
    const secret = Deno.env.get("PAYPAL_CLIENT_SECRET");
    const mode = (Deno.env.get("PAYPAL_MODE") || "sandbox").toLowerCase();
    if (!clientId || !secret) return json({ error: "PayPal credentials are missing from Supabase Function Secrets." }, 500);
    if (mode !== "sandbox" && mode !== "live") return json({ error: "PAYPAL_MODE must be sandbox or live." }, 500);

    const base = mode === "live" ? "https://api-m.paypal.com" : "https://api-m.sandbox.paypal.com";
    const body = await req.json();
    const action = body?.action;
    const accessToken = await paypalAccessToken(base, clientId, secret);

    if (action === "create") {
      const product = PRODUCTS[String(body?.product || "")];
      if (!product) return json({ error: "That product could not be found. Refresh the shop and try again." }, 400);

      // Convert the server-controlled ZAR price using the latest available reference rate.
      const fxResponse = await fetch("https://api.frankfurter.dev/v2/rate/ZAR/USD");
      const fx = await fxResponse.json();
      if (!fxResponse.ok || !Number.isFinite(fx?.rate) || fx.rate <= 0) {
        return json({ error: "The exchange rate service is unavailable. Please try again shortly." }, 503);
      }
      const usd = (Math.round(product.zar * fx.rate * 100) / 100).toFixed(2);
      if (Number(usd) <= 0) return json({ error: "The converted payment amount is too small." }, 400);

      const site = "https://my-gaming-hub.github.io/jikzo-creative/shop.html";
      const orderResponse = await fetch(base + "/v2/checkout/orders", {
        method: "POST",
        headers: {
          "Authorization": "Bearer " + accessToken,
          "Content-Type": "application/json",
          "PayPal-Request-Id": crypto.randomUUID(),
        },
        body: JSON.stringify({
          intent: "CAPTURE",
          purchase_units: [{
            description: product.name,
            custom_id: "JIKZO-" + product.name.replace(/[^A-Za-z0-9]/g, "").slice(0, 30),
            amount: { currency_code: "USD", value: usd },
          }],
          application_context: {
            brand_name: "JIKZO Creative",
            user_action: "PAY_NOW",
            shipping_preference: "NO_SHIPPING",
            return_url: site + "?paypal=return",
            cancel_url: site + "?paypal=cancel",
          },
        }),
      });
      const order = await orderResponse.json();
      if (!orderResponse.ok) {
        return json({ error: order?.message || "PayPal could not create the checkout. Please try again." }, 502);
      }
      const approval = order.links?.find((link: { rel: string; href: string }) => link.rel === "approve")?.href;
      if (!approval) return json({ error: "PayPal did not return an approval link." }, 502);

      return json({
        orderId: order.id,
        approvalUrl: approval,
        product: product.name,
        priceZar: product.zar,
        priceUsd: usd,
        exchangeRate: fx.rate,
        rateDate: fx.date,
      });
    }

    if (action === "capture") {
      const orderId = String(body?.orderId || "").trim();
      if (!/^[A-Z0-9-]{10,40}$/i.test(orderId)) return json({ error: "Invalid PayPal order reference." }, 400);
      const captureResponse = await fetch(base + "/v2/checkout/orders/" + encodeURIComponent(orderId) + "/capture", {
        method: "POST",
        headers: {
          "Authorization": "Bearer " + accessToken,
          "Content-Type": "application/json",
        },
      });
      const capture = await captureResponse.json();
      if (!captureResponse.ok) {
        return json({ error: capture?.message || "PayPal could not confirm this payment." }, 502);
      }
      const status = capture?.status || "UNKNOWN";
      return json({ status, orderId: capture?.id || orderId });
    }

    return json({ error: "Unknown checkout action." }, 400);
  } catch (error) {
    return json({ error: error instanceof Error ? error.message : "Unexpected checkout error." }, 500);
  }
});
