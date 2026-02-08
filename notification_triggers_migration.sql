-- Migration to add notification logging and automatic triggers
-- Created: 2025-02-08

-- Create notification_logs table
CREATE TABLE IF NOT EXISTS notification_logs (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    notification_type TEXT NOT NULL CHECK (notification_type IN ('transaction_request', 'signature_required', 'campaign_assigned', 'low_stock', 'general')),
    title TEXT NOT NULL,
    body TEXT NOT NULL,
    sent_by UUID REFERENCES users(id),
    recipients TEXT[] NOT NULL,
    sent_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    results JSONB,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Add indexes
CREATE INDEX IF NOT EXISTS idx_notification_logs_type ON notification_logs(notification_type);
CREATE INDEX IF NOT EXISTS idx_notification_logs_sent_at ON notification_logs(sent_at DESC);
CREATE INDEX IF NOT EXISTS idx_notification_logs_sent_by ON notification_logs(sent_by);

-- Add comments
COMMENT ON TABLE notification_logs IS 'Logs of all push notifications sent via FCM';
COMMENT ON COLUMN notification_logs.notification_type IS 'Type of notification: transaction_request, signature_required, campaign_assigned, low_stock, general';
COMMENT ON COLUMN notification_logs.recipients IS 'Array of user IDs or topic names that received the notification';
COMMENT ON COLUMN notification_logs.results IS 'JSON array of FCM send results for each recipient';

-- Enable RLS
ALTER TABLE notification_logs ENABLE ROW LEVEL SECURITY;

-- RLS Policies
-- Admin and logistics can view all logs
CREATE POLICY "Admin and logistics can view notification logs"
    ON notification_logs FOR SELECT
    TO authenticated
    USING (
        EXISTS (
            SELECT 1 FROM users
            WHERE users.id = auth.uid()
            AND users.role IN ('admin', 'logistics')
        )
    );

-- Users can view their own sent notifications
CREATE POLICY "Users can view their sent notifications"
    ON notification_logs FOR SELECT
    TO authenticated
    USING (sent_by = auth.uid());

-- Service role can insert (for the edge function)
CREATE POLICY "Service role can insert notification logs"
    ON notification_logs FOR INSERT
    TO service_role
    WITH CHECK (true);

-- Grant permissions
GRANT SELECT ON notification_logs TO authenticated;
GRANT ALL ON notification_logs TO service_role;

-- Function to call the send-notification edge function from database triggers
CREATE OR REPLACE FUNCTION send_push_notification(
    p_user_ids UUID[],
    p_title TEXT,
    p_body TEXT,
    p_notification_type TEXT,
    p_data JSONB DEFAULT '{}'::JSONB
)
RETURNS VOID AS $$
DECLARE
    v_supabase_url TEXT;
    v_service_key TEXT;
    v_response TEXT;
BEGIN
    -- Get Supabase URL and service key from environment
    -- These should be set as database secrets
    v_supabase_url := current_setting('app.settings.supabase_url', true);
    v_service_key := current_setting('app.settings.service_key', true);
    
    -- Call the edge function using pg_net extension
    -- Note: This requires pg_net extension to be enabled
    PERFORM net.http_post(
        url := v_supabase_url || '/functions/v1/send-notification',
        headers := jsonb_build_object(
            'Content-Type', 'application/json',
            'Authorization', 'Bearer ' || v_service_key
        ),
        body := jsonb_build_object(
            'userIds', p_user_ids,
            'title', p_title,
            'body', p_body,
            'notificationType', p_notification_type,
            'data', p_data
        )
    );
EXCEPTION
    WHEN OTHERS THEN
        -- Log error but don't fail the transaction
        RAISE WARNING 'Failed to send push notification: %', SQLERRM;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger: Send notification when transaction requires signature
CREATE OR REPLACE FUNCTION notify_signature_required()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.status = 'pending_signature' AND (OLD.status IS NULL OR OLD.status != 'pending_signature') THEN
        -- Notify the user who needs to sign
        PERFORM send_push_notification(
            ARRAY[NEW.recipient_id],
            'נדרשת חתימה',
            'עסקת ציוד דורשת את חתימתך',
            'signature_required',
            jsonb_build_object(
                'transaction_id', NEW.id::TEXT,
                'device_name', (SELECT name FROM devices WHERE id = NEW.device_id)
            )
        );
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trigger_notify_signature_required ON transactions;
CREATE TRIGGER trigger_notify_signature_required
    AFTER INSERT OR UPDATE ON transactions
    FOR EACH ROW
    EXECUTE FUNCTION notify_signature_required();

-- Trigger: Send notification when transaction is requested/assigned
CREATE OR REPLACE FUNCTION notify_transaction_request()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' AND NEW.status = 'pending' THEN
        -- Notify logistics/admin about new transaction request
        PERFORM send_push_notification(
            ARRAY(SELECT id FROM users WHERE role IN ('admin', 'logistics')),
            'בקשת עסקה חדשה',
            'התקבלה בקשה לעסקת ציוד חדשה',
            'transaction_request',
            jsonb_build_object(
                'transaction_id', NEW.id::TEXT,
                'transaction_type', NEW.type
            )
        );
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trigger_notify_transaction_request ON transactions;
CREATE TRIGGER trigger_notify_transaction_request
    AFTER INSERT ON transactions
    FOR EACH ROW
    EXECUTE FUNCTION notify_transaction_request();

-- Trigger: Send notification when campaign is assigned
CREATE OR REPLACE FUNCTION notify_campaign_assignment()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        -- Notify the user who was assigned to the campaign
        PERFORM send_push_notification(
            ARRAY[NEW.user_id],
            'שובצת למבצע',
            'שובצת למבצע חדש: ' || (SELECT name FROM campaigns WHERE id = NEW.campaign_id),
            'campaign_assigned',
            jsonb_build_object(
                'campaign_id', NEW.campaign_id::TEXT,
                'campaign_name', (SELECT name FROM campaigns WHERE id = NEW.campaign_id)
            )
        );
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Note: This trigger assumes you have a campaign_assignments table
-- Uncomment if your schema includes campaigns
/*
DROP TRIGGER IF EXISTS trigger_notify_campaign_assignment ON campaign_assignments;
CREATE TRIGGER trigger_notify_campaign_assignment
    AFTER INSERT ON campaign_assignments
    FOR EACH ROW
    EXECUTE FUNCTION notify_campaign_assignment();
*/

-- Trigger: Send notification for low stock alerts
CREATE OR REPLACE FUNCTION notify_low_stock()
RETURNS TRIGGER AS $$
DECLARE
    v_threshold INTEGER := 5; -- Minimum quantity threshold
BEGIN
    IF NEW.quantity <= v_threshold AND (OLD.quantity IS NULL OR OLD.quantity > v_threshold) THEN
        -- Notify logistics/admin about low stock
        PERFORM send_push_notification(
            ARRAY(SELECT id FROM users WHERE role IN ('admin', 'logistics')),
            'התראת מלאי נמוך',
            'מלאי נמוך למוצר: ' || NEW.name || ' (נותרו ' || NEW.quantity || ')',
            'low_stock',
            jsonb_build_object(
                'device_id', NEW.id::TEXT,
                'device_name', NEW.name,
                'quantity', NEW.quantity::TEXT
            )
        );
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trigger_notify_low_stock ON devices;
CREATE TRIGGER trigger_notify_low_stock
    AFTER UPDATE ON devices
    FOR EACH ROW
    WHEN (NEW.quantity IS NOT NULL)
    EXECUTE FUNCTION notify_low_stock();

-- Grant execute permissions
GRANT EXECUTE ON FUNCTION send_push_notification TO service_role;
GRANT EXECUTE ON FUNCTION notify_signature_required TO service_role;
GRANT EXECUTE ON FUNCTION notify_transaction_request TO service_role;
GRANT EXECUTE ON FUNCTION notify_campaign_assignment TO service_role;
GRANT EXECUTE ON FUNCTION notify_low_stock TO service_role;
