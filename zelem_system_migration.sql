-- ZELEM Inventory Verification System
-- Interactive verification where users confirm their inventory and managers track completion

-- Create zelem_campaigns table
CREATE TABLE IF NOT EXISTS zelem_campaigns (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name TEXT NOT NULL,
    description TEXT,
    created_by UUID REFERENCES auth.users(id) NOT NULL,
    start_date TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    end_date TIMESTAMP WITH TIME ZONE,
    status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'completed', 'cancelled')),
    target_departments TEXT[] NOT NULL DEFAULT '{}',
    can_close_incomplete BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

-- Create zelem_responses table
CREATE TABLE IF NOT EXISTS zelem_responses (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    campaign_id UUID REFERENCES zelem_campaigns(id) ON DELETE CASCADE NOT NULL,
    user_id UUID REFERENCES auth.users(id) NOT NULL,
    signature_id UUID REFERENCES signatures(id),
    completed_at TIMESTAMP WITH TIME ZONE,
    department TEXT NOT NULL,
    total_discrepancies INTEGER NOT NULL DEFAULT 0,
    has_major_discrepancies BOOLEAN NOT NULL DEFAULT false,
    notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    UNIQUE(campaign_id, user_id)
);

-- Create zelem_device_confirmations table
CREATE TABLE IF NOT EXISTS zelem_device_confirmations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    response_id UUID REFERENCES zelem_responses(id) ON DELETE CASCADE NOT NULL,
    device_id UUID REFERENCES devices(id) NOT NULL,
    expected_quantity INTEGER NOT NULL,
    confirmed_quantity INTEGER NOT NULL,
    discrepancy_notes TEXT,
    discrepancy_percentage DECIMAL(5,2) GENERATED ALWAYS AS (
        CASE 
            WHEN expected_quantity = 0 THEN 0
            ELSE ABS(expected_quantity - confirmed_quantity)::DECIMAL / expected_quantity * 100
        END
    ) STORED,
    is_major_discrepancy BOOLEAN GENERATED ALWAYS AS (
        CASE 
            WHEN expected_quantity = 0 THEN false
            ELSE ABS(expected_quantity - confirmed_quantity)::DECIMAL / expected_quantity * 100 > 10
        END
    ) STORED,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    UNIQUE(response_id, device_id)
);

-- Create indexes
CREATE INDEX IF NOT EXISTS idx_zelem_campaigns_status ON zelem_campaigns(status);
CREATE INDEX IF NOT EXISTS idx_zelem_campaigns_created_by ON zelem_campaigns(created_by);
CREATE INDEX IF NOT EXISTS idx_zelem_campaigns_start_date ON zelem_campaigns(start_date);
CREATE INDEX IF NOT EXISTS idx_zelem_responses_campaign_id ON zelem_responses(campaign_id);
CREATE INDEX IF NOT EXISTS idx_zelem_responses_user_id ON zelem_responses(user_id);
CREATE INDEX IF NOT EXISTS idx_zelem_responses_completed_at ON zelem_responses(completed_at);
CREATE INDEX IF NOT EXISTS idx_zelem_device_confirmations_response_id ON zelem_device_confirmations(response_id);
CREATE INDEX IF NOT EXISTS idx_zelem_device_confirmations_device_id ON zelem_device_confirmations(device_id);

-- Enable RLS
ALTER TABLE zelem_campaigns ENABLE ROW LEVEL SECURITY;
ALTER TABLE zelem_responses ENABLE ROW LEVEL SECURITY;
ALTER TABLE zelem_device_confirmations ENABLE ROW LEVEL SECURITY;

-- RLS Policies for zelem_campaigns
CREATE POLICY "Admins and storekeepers can view all campaigns"
    ON zelem_campaigns FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM users
            WHERE id = auth.uid()
            AND role IN ('admin', 'storekeeper')
        )
    );

CREATE POLICY "Users can view campaigns for their department"
    ON zelem_campaigns FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM users
            WHERE id = auth.uid()
            AND department = ANY(target_departments)
        )
    );

CREATE POLICY "Only admins can create campaigns"
    ON zelem_campaigns FOR INSERT
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM users
            WHERE id = auth.uid()
            AND role = 'admin'
        )
    );

CREATE POLICY "Only admins can update campaigns"
    ON zelem_campaigns FOR UPDATE
    USING (
        EXISTS (
            SELECT 1 FROM users
            WHERE id = auth.uid()
            AND role = 'admin'
        )
    );

-- RLS Policies for zelem_responses
CREATE POLICY "Users can view their own responses"
    ON zelem_responses FOR SELECT
    USING (user_id = auth.uid());

CREATE POLICY "Admins and storekeepers can view all responses"
    ON zelem_responses FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM users
            WHERE id = auth.uid()
            AND role IN ('admin', 'storekeeper')
        )
    );

CREATE POLICY "Users can create their own responses"
    ON zelem_responses FOR INSERT
    WITH CHECK (user_id = auth.uid());

CREATE POLICY "Users can update their own responses"
    ON zelem_responses FOR UPDATE
    USING (user_id = auth.uid());

-- RLS Policies for zelem_device_confirmations
CREATE POLICY "Users can view confirmations for their responses"
    ON zelem_device_confirmations FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM zelem_responses
            WHERE id = response_id
            AND user_id = auth.uid()
        )
    );

CREATE POLICY "Admins and storekeepers can view all confirmations"
    ON zelem_device_confirmations FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM users
            WHERE id = auth.uid()
            AND role IN ('admin', 'storekeeper')
        )
    );

CREATE POLICY "Users can create confirmations for their responses"
    ON zelem_device_confirmations FOR INSERT
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM zelem_responses
            WHERE id = response_id
            AND user_id = auth.uid()
        )
    );

CREATE POLICY "Users can update confirmations for their responses"
    ON zelem_device_confirmations FOR UPDATE
    USING (
        EXISTS (
            SELECT 1 FROM zelem_responses
            WHERE id = response_id
            AND user_id = auth.uid()
        )
    );

-- Create function to calculate campaign completion percentage
CREATE OR REPLACE FUNCTION get_campaign_completion_percentage(campaign_uuid UUID)
RETURNS DECIMAL(5,2)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    total_users INTEGER;
    completed_users INTEGER;
    completion_percentage DECIMAL(5,2);
BEGIN
    -- Get total users in target departments
    SELECT COUNT(DISTINCT id) INTO total_users
    FROM users
    WHERE department = ANY(
        SELECT unnest(target_departments)
        FROM zelem_campaigns
        WHERE id = campaign_uuid
    );

    -- Get completed responses
    SELECT COUNT(*) INTO completed_users
    FROM zelem_responses
    WHERE campaign_id = campaign_uuid
    AND completed_at IS NOT NULL;

    -- Calculate percentage
    IF total_users = 0 THEN
        completion_percentage := 0;
    ELSE
        completion_percentage := (completed_users::DECIMAL / total_users * 100);
    END IF;

    RETURN completion_percentage;
END;
$$;

-- Create function to get campaign statistics
CREATE OR REPLACE FUNCTION get_campaign_statistics(campaign_uuid UUID)
RETURNS TABLE (
    total_users INTEGER,
    completed_responses INTEGER,
    pending_responses INTEGER,
    total_discrepancies INTEGER,
    major_discrepancies INTEGER,
    completion_percentage DECIMAL(5,2)
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    RETURN QUERY
    WITH campaign_users AS (
        SELECT COUNT(DISTINCT id) as total
        FROM users
        WHERE department = ANY(
            SELECT unnest(target_departments)
            FROM zelem_campaigns
            WHERE id = campaign_uuid
        )
    ),
    response_stats AS (
        SELECT 
            COUNT(*) FILTER (WHERE completed_at IS NOT NULL) as completed,
            COUNT(*) FILTER (WHERE completed_at IS NULL) as pending,
            SUM(total_discrepancies) as discrepancies,
            COUNT(*) FILTER (WHERE has_major_discrepancies = true) as major_disc
        FROM zelem_responses
        WHERE campaign_id = campaign_uuid
    )
    SELECT 
        cu.total::INTEGER,
        COALESCE(rs.completed::INTEGER, 0),
        (cu.total - COALESCE(rs.completed::INTEGER, 0))::INTEGER,
        COALESCE(rs.discrepancies::INTEGER, 0),
        COALESCE(rs.major_disc::INTEGER, 0),
        CASE 
            WHEN cu.total = 0 THEN 0::DECIMAL(5,2)
            ELSE (COALESCE(rs.completed::DECIMAL, 0) / cu.total * 100)::DECIMAL(5,2)
        END
    FROM campaign_users cu
    CROSS JOIN response_stats rs;
END;
$$;

-- Create trigger to update zelem_responses.has_major_discrepancies
CREATE OR REPLACE FUNCTION update_response_major_discrepancies()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    -- Update the parent response's has_major_discrepancies flag
    UPDATE zelem_responses
    SET has_major_discrepancies = EXISTS (
        SELECT 1 FROM zelem_device_confirmations
        WHERE response_id = NEW.response_id
        AND is_major_discrepancy = true
    )
    WHERE id = NEW.response_id;
    
    RETURN NEW;
END;
$$;

CREATE TRIGGER trigger_update_response_major_discrepancies
AFTER INSERT OR UPDATE ON zelem_device_confirmations
FOR EACH ROW
EXECUTE FUNCTION update_response_major_discrepancies();

-- Create trigger to update zelem_responses.total_discrepancies
CREATE OR REPLACE FUNCTION update_response_total_discrepancies()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    -- Update the parent response's total_discrepancies count
    UPDATE zelem_responses
    SET total_discrepancies = (
        SELECT COUNT(*)
        FROM zelem_device_confirmations
        WHERE response_id = NEW.response_id
        AND expected_quantity != confirmed_quantity
    )
    WHERE id = NEW.response_id;
    
    RETURN NEW;
END;
$$;

CREATE TRIGGER trigger_update_response_total_discrepancies
AFTER INSERT OR UPDATE ON zelem_device_confirmations
FOR EACH ROW
EXECUTE FUNCTION update_response_total_discrepancies();

-- Create function to close campaign
CREATE OR REPLACE FUNCTION close_campaign(campaign_uuid UUID)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    campaign_record RECORD;
    completion_pct DECIMAL(5,2);
BEGIN
    -- Get campaign details
    SELECT * INTO campaign_record
    FROM zelem_campaigns
    WHERE id = campaign_uuid;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Campaign not found';
    END IF;

    -- Get completion percentage
    completion_pct := get_campaign_completion_percentage(campaign_uuid);

    -- Check if can close
    IF completion_pct < 100 AND NOT campaign_record.can_close_incomplete THEN
        RAISE EXCEPTION 'Cannot close campaign - not all users have responded (% complete)', completion_pct;
    END IF;

    -- Update campaign status
    UPDATE zelem_campaigns
    SET status = 'completed',
        end_date = NOW(),
        updated_at = NOW()
    WHERE id = campaign_uuid;

    RETURN true;
END;
$$;

-- Grant execute permissions
GRANT EXECUTE ON FUNCTION get_campaign_completion_percentage TO authenticated;
GRANT EXECUTE ON FUNCTION get_campaign_statistics TO authenticated;
GRANT EXECUTE ON FUNCTION close_campaign TO authenticated;

-- Add comments
COMMENT ON TABLE zelem_campaigns IS 'ZELEM verification campaigns - interactive inventory verification';
COMMENT ON TABLE zelem_responses IS 'User responses to ZELEM campaigns with signature and completion tracking';
COMMENT ON TABLE zelem_device_confirmations IS 'Device-by-device confirmation with discrepancy tracking';
COMMENT ON COLUMN zelem_device_confirmations.discrepancy_percentage IS 'Auto-calculated percentage difference between expected and confirmed';
COMMENT ON COLUMN zelem_device_confirmations.is_major_discrepancy IS 'Auto-calculated flag for discrepancies > 10%';
