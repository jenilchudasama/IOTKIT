import { createClient } from 'jsr:@supabase/supabase-js@2';
import { corsFor, json } from '../_shared/cors.ts';

// Deletes the signed-in user. Profile, cart, wishlist and addresses are removed
// by the database cascade. Orders stay, with user_id cleared, for accounting.
Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsFor(req) });
  if (req.method !== 'POST') return json(req, { error: 'method not allowed' }, 405);

  try {
    const authHeader = req.headers.get('Authorization') ?? '';
    if (!authHeader) return json(req, { error: 'sign in first' }, 401);

    const userClient = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_ANON_KEY')!,
      { global: { headers: { Authorization: authHeader } } },
    );
    const { data: userData, error: userError } = await userClient.auth.getUser();
    if (userError || !userData.user) return json(req, { error: 'sign in first' }, 401);

    const admin = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    );
    const { error } = await admin.auth.admin.deleteUser(userData.user.id);
    if (error) return json(req, { error: error.message }, 500);

    return json(req, { deleted: true });
  } catch (e) {
    console.error('delete-account', e);
    return json(req, { error: 'Could not delete the account. Try again.' }, 500);
  }
});
