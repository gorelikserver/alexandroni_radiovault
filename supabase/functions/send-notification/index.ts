// Supabase Edge Function for sending FCM push notifications
// Deploy with: supabase functions deploy send-notification

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

interface NotificationPayload {
  userId?: string;
  userIds?: string[];
  topic?: string;
  title: string;
  body: string;
  data?: Record<string, string>;
  notificationType: 'transaction_request' | 'signature_required' | 'campaign_assigned' | 'low_stock' | 'general';
}

serve(async (req) => {
  // Handle CORS preflight requests
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    // Get the authorization header
    const authHeader = req.headers.get('Authorization');
    if (!authHeader) {
      throw new Error('Missing authorization header');
    }

    // Create Supabase client
    const supabaseClient = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_ANON_KEY') ?? '',
      {
        global: {
          headers: { Authorization: authHeader },
        },
      }
    );

    // Verify the user is authenticated
    const {
      data: { user },
      error: userError,
    } = await supabaseClient.auth.getUser();

    if (userError || !user) {
      throw new Error('Unauthorized');
    }

    // Parse request body
    const payload: NotificationPayload = await req.json();

    // Validate required fields
    if (!payload.title || !payload.body || !payload.notificationType) {
      throw new Error('Missing required fields: title, body, or notificationType');
    }

    // Get FCM server key from environment
    const fcmServerKey = Deno.env.get('FCM_SERVER_KEY');
    if (!fcmServerKey) {
      throw new Error('FCM_SERVER_KEY not configured');
    }

    const results = [];

    // Send to specific user(s)
    if (payload.userId || payload.userIds) {
      const userIdsToNotify = payload.userId ? [payload.userId] : payload.userIds!;

      // Get FCM tokens for the specified users
      const { data: users, error: usersError } = await supabaseClient
        .from('users')
        .select('id, fcm_token, full_name')
        .in('id', userIdsToNotify)
        .not('fcm_token', 'is', null);

      if (usersError) {
        throw new Error(`Failed to fetch users: ${usersError.message}`);
      }

      // Send notification to each user's FCM token
      for (const user of users || []) {
        if (user.fcm_token) {
          const fcmResult = await sendFCMNotification(
            fcmServerKey,
            user.fcm_token,
            payload.title,
            payload.body,
            {
              ...payload.data,
              notification_type: payload.notificationType,
              user_id: user.id,
            }
          );
          results.push({
            userId: user.id,
            userName: user.full_name,
            success: fcmResult.success,
            error: fcmResult.error,
          });
        }
      }
    }

    // Send to topic
    if (payload.topic) {
      const fcmResult = await sendFCMTopicNotification(
        fcmServerKey,
        payload.topic,
        payload.title,
        payload.body,
        {
          ...payload.data,
          notification_type: payload.notificationType,
        }
      );
      results.push({
        topic: payload.topic,
        success: fcmResult.success,
        error: fcmResult.error,
      });
    }

    // Log notification to database
    await supabaseClient.from('notification_logs').insert({
      notification_type: payload.notificationType,
      title: payload.title,
      body: payload.body,
      sent_by: user.id,
      recipients: payload.userId ? [payload.userId] : payload.userIds || [`topic:${payload.topic}`],
      sent_at: new Date().toISOString(),
      results: results,
    });

    return new Response(
      JSON.stringify({
        success: true,
        message: 'Notifications sent',
        results: results,
      }),
      {
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        status: 200,
      }
    );
  } catch (error) {
    console.error('Error sending notification:', error);
    return new Response(
      JSON.stringify({
        success: false,
        error: error.message,
      }),
      {
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        status: 400,
      }
    );
  }
});

async function sendFCMNotification(
  serverKey: string,
  token: string,
  title: string,
  body: string,
  data: Record<string, string>
): Promise<{ success: boolean; error?: string }> {
  try {
    const response = await fetch('https://fcm.googleapis.com/fcm/send', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `key=${serverKey}`,
      },
      body: JSON.stringify({
        to: token,
        notification: {
          title: title,
          body: body,
          sound: 'default',
          priority: 'high',
          badge: '1',
        },
        data: data,
        priority: 'high',
      }),
    });

    const result = await response.json();

    if (!response.ok || result.failure === 1) {
      return { success: false, error: result.results?.[0]?.error || 'FCM send failed' };
    }

    return { success: true };
  } catch (error) {
    return { success: false, error: error.message };
  }
}

async function sendFCMTopicNotification(
  serverKey: string,
  topic: string,
  title: string,
  body: string,
  data: Record<string, string>
): Promise<{ success: boolean; error?: string }> {
  try {
    const response = await fetch('https://fcm.googleapis.com/fcm/send', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `key=${serverKey}`,
      },
      body: JSON.stringify({
        to: `/topics/${topic}`,
        notification: {
          title: title,
          body: body,
          sound: 'default',
          priority: 'high',
          badge: '1',
        },
        data: data,
        priority: 'high',
      }),
    });

    const result = await response.json();

    if (!response.ok) {
      return { success: false, error: result.error || 'FCM topic send failed' };
    }

    return { success: true };
  } catch (error) {
    return { success: false, error: error.message };
  }
}
