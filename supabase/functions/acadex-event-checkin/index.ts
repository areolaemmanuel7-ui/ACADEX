import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";

const ALLOWED_ORIGINS = new Set([
  "https://areolaemmanuel7-ui.github.io",
  "https://acadexng.netlify.app",
]);

function corsHeaders(origin: string | null): Record<string, string> {
  const headers: Record<string, string> = {
    "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Access-Control-Max-Age": "86400",
    "Content-Type": "application/json",
    "Vary": "Origin",
  };
  if (origin && ALLOWED_ORIGINS.has(origin)) {
    headers["Access-Control-Allow-Origin"] = origin;
  }
  return headers;
}

Deno.serve(async (req: Request) => {
  const origin = req.headers.get("Origin");
  if (origin && !ALLOWED_ORIGINS.has(origin)) {
    return new Response("Origin not allowed", { status: 403 });
  }

  const headers = corsHeaders(origin);
  const reply = (status: number, body: Record<string, unknown>) =>
    new Response(JSON.stringify(body), { status, headers });

  if (req.method === "OPTIONS") return new Response("ok", { headers });
  if (req.method !== "POST") return reply(405, { error: "Method not allowed" });

  const authorization = req.headers.get("Authorization");
  if (!authorization) return reply(401, { error: "Sign in required" });

  try {
    const { event_id, token } = await req.json();
    if (
      typeof event_id !== "string" ||
      typeof token !== "string" ||
      token.length < 20 ||
      token.length > 200
    ) {
      return reply(400, { error: "Invalid ticket payload" });
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

    const userDb = createClient(supabaseUrl, anonKey, {
      global: { headers: { Authorization: authorization } },
      auth: { persistSession: false },
    });

    const { data: authData, error: authError } = await userDb.auth.getUser();
    if (authError || !authData.user) {
      return reply(401, { error: "Invalid session" });
    }

    const { data: allowed, error: permissionError } = await userDb.rpc(
      "acadex_can_checkin_event",
      { p_event_id: event_id },
    );
    if (permissionError) {
      console.error("ACADEX check-in permission check failed:", permissionError.message);
      return reply(500, { error: "Could not verify organiser permissions" });
    }
    if (allowed !== true) {
      return reply(403, {
        error: "Only the event organiser or an Events Module Admin can check in attendees",
      });
    }

    const digest = await crypto.subtle.digest(
      "SHA-256",
      new TextEncoder().encode(token),
    );
    const tokenHash = Array.from(new Uint8Array(digest))
      .map((byte) => byte.toString(16).padStart(2, "0"))
      .join("");

    const adminDb = createClient(supabaseUrl, serviceRoleKey, {
      auth: { persistSession: false },
    });

    const { data: ticket, error: ticketError } = await adminDb
      .from("acadex_event_tickets")
      .update({ checked_in_at: new Date().toISOString() })
      .eq("event_id", event_id)
      .eq("token_hash", tokenHash)
      .is("checked_in_at", null)
      .select("id, attendee_id, checked_in_at")
      .maybeSingle();

    if (ticketError) {
      console.error("ACADEX ticket redemption failed:", ticketError.message);
      return reply(500, { error: "Ticket verification failed" });
    }
    if (!ticket) {
      return reply(409, { error: "Ticket is invalid or has already been used" });
    }

    const [{ data: event }, { data: rsvp }, { data: student }] = await Promise.all([
      adminDb
        .from("campus_events")
        .select("id, title, event_date, location, organizer_name, ticket_info")
        .eq("id", event_id)
        .maybeSingle(),
      adminDb
        .from("event_rsvps")
        .select("status, payment_status, attendee_details")
        .eq("event_id", event_id)
        .eq("user_id", ticket.attendee_id)
        .maybeSingle(),
      adminDb
        .from("profiles")
        .select("full_name, username, university, department, academic_level")
        .eq("id", ticket.attendee_id)
        .maybeSingle(),
    ]);

    const { error: auditError } = await adminDb.from("acadex_admin_audit").insert({
      actor_id: authData.user.id,
      module_key: "events",
      action: "attendee_checked_in",
      target_table: "acadex_event_tickets",
      target_id: ticket.id,
      details: { event_id },
    });
    if (auditError) {
      console.error("ACADEX check-in audit write failed:", auditError.message);
    }

    return reply(200, {
      success: true,
      checked_in_at: ticket.checked_in_at,
      ticket: {
        id: ticket.id,
        attendee_id: ticket.attendee_id,
        student: student || {},
        payment_status: rsvp?.payment_status || "not_recorded",
        attendee_details: rsvp?.attendee_details || {},
        event_info: event?.ticket_info || {},
        event: event
          ? {
            title: event.title,
            event_date: event.event_date,
            location: event.location,
            organizer_name: event.organizer_name,
          }
          : {},
      },
    });
  } catch (error) {
    console.error(
      "ACADEX event check-in request failed:",
      error instanceof Error ? error.message : "Unknown error",
    );
    return reply(400, { error: "Invalid request" });
  }
});
