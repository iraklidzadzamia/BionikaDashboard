-- ============================================
-- BIONIKA Admin Panel - Database Migration 002
-- Create Views and Functions for JSONB Parsing
-- ============================================

-- Function: Extract phone numbers from JSONB messages
CREATE OR REPLACE FUNCTION extract_phone_from_messages(messages JSONB)
RETURNS TEXT AS $$
DECLARE
  phone_match TEXT;
BEGIN
  -- Extract phone numbers in formats: 5XX XXX XXX or +995 5XX XXX XXX
  SELECT string_agg(DISTINCT matched_phone, ', ')
  INTO phone_match
  FROM (
    SELECT (regexp_matches(
      msg->>'content', 
      '(\+995\s?)?5\d{2}[\s\-]?\d{3}[\s\-]?\d{3}',
      'g'
    ))[1] AS matched_phone
    FROM jsonb_array_elements(messages) AS msg
    WHERE msg->>'type' = 'human'
      AND msg->>'content' IS NOT NULL
  ) phones
  WHERE matched_phone IS NOT NULL;
  
  RETURN COALESCE(phone_match, NULL);
END;
$$ LANGUAGE plpgsql IMMUTABLE;

COMMENT ON FUNCTION extract_phone_from_messages IS 'Extracts Georgian phone numbers from chat message JSONB array';

-- Function: Extract client name from ManyChat metadata in first message
CREATE OR REPLACE FUNCTION extract_client_name(messages JSONB)
RETURNS TEXT AS $$
DECLARE
  first_name TEXT;
  last_name TEXT;
  full_name TEXT;
BEGIN
  -- Try to extract from first message metadata
  SELECT 
    msg->'metadata'->>'first_name',
    msg->'metadata'->>'last_name'
  INTO first_name, last_name
  FROM jsonb_array_elements(messages) AS msg
  WHERE msg->>'type' = 'human'
  LIMIT 1;
  
  -- Construct full name
  full_name := TRIM(COALESCE(first_name, '') || ' ' || COALESCE(last_name, ''));
  
  RETURN NULLIF(full_name, '');
END;
$$ LANGUAGE plpgsql IMMUTABLE;

-- Function: Detect language from message content
CREATE OR REPLACE FUNCTION detect_language(content TEXT)
RETURNS TEXT AS $$
BEGIN
  IF content ~ '[ა-ჰ]' THEN
    RETURN 'ka';
  ELSIF content ~ '[а-яА-ЯёЁ]' THEN
    RETURN 'ru';
  ELSIF content ~ '[a-zA-Z]' THEN
    RETURN 'en';
  ELSE
    RETURN 'unknown';
  END IF;
END;
$$ LANGUAGE plpgsql IMMUTABLE;

-- Function: Extract pet information from messages
CREATE OR REPLACE FUNCTION extract_pet_info(messages JSONB)
RETURNS JSONB AS $$
DECLARE
  pet_info JSONB := '{}'::jsonb;
  msg_content TEXT;
BEGIN
  -- Loop through messages to find pet information
  FOR msg_content IN 
    SELECT msg->>'content'
    FROM jsonb_array_elements(messages) AS msg
    WHERE msg->>'type' = 'human'
  LOOP
    -- Extract pet type (cat/dog)
    IF msg_content ~* '(кот|кошк|cat|კატ)' THEN
      pet_info := pet_info || '{"type": "cat"}'::jsonb;
    ELSIF msg_content ~* '(соба|пес|dog|ძაღლ)' THEN
      pet_info := pet_info || '{"type": "dog"}'::jsonb;
    END IF;
    
    -- Extract weight (e.g., "5 кг", "5kg")
    IF msg_content ~* '\d+\s*(кг|kg|კგ)' THEN
      pet_info := pet_info || jsonb_build_object(
        'weight', 
        (regexp_matches(msg_content, '(\d+)\s*(кг|kg|კგ)', 'i'))[1]
      );
    END IF;
  END LOOP;
  
  RETURN NULLIF(pet_info, '{}'::jsonb);
END;
$$ LANGUAGE plpgsql IMMUTABLE;

-- View: Extract contacts from chat histories
CREATE OR REPLACE VIEW v_contacts AS
SELECT 
  session_id,
  extract_client_name(message) AS client_name,
  extract_phone_from_messages(message) AS phone,
  MAX((msg->>'timestamp')::timestamp) AS last_interaction,
  COUNT(*) FILTER (WHERE msg->>'type' = 'human') AS message_count,
  detect_language(
    (SELECT msg->>'content' 
     FROM jsonb_array_elements(message) AS msg 
     WHERE msg->>'type' = 'human' 
     LIMIT 1)
  ) AS preferred_language
FROM n8n_chat_histories,
LATERAL jsonb_array_elements(message) AS msg
GROUP BY session_id, message
HAVING extract_phone_from_messages(message) IS NOT NULL
   OR extract_client_name(message) IS NOT NULL;

COMMENT ON VIEW v_contacts IS 'Extracted contact information from chat histories';

-- View: Extract booking information from messages
CREATE OR REPLACE VIEW v_bookings AS
WITH parsed_messages AS (
  SELECT 
    session_id,
    msg,
    msg->>'content' AS content,
    msg->>'type' AS msg_type,
    (msg->>'timestamp')::timestamp AS msg_time
  FROM n8n_chat_histories,
  LATERAL jsonb_array_elements(message) AS msg
  WHERE msg->>'type' IN ('ai', 'human')
)
SELECT 
  session_id,
  -- Extract appointment date/time (RFC3339 format)
  (regexp_matches(
    content, 
    '(\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\+04:00)',
    'g'
  ))[1]::timestamp AS appointment_time,
  
  -- Detect service type from content
  CASE 
    WHEN content ~* '(консультац|კონსულტაცია|consultation)' THEN 'consultation'
    WHEN content ~* '(груминг|გრუმინგი|grooming)' THEN 'grooming'
    WHEN content ~* '(вакцин|ვაქცინ|vaccin)' THEN 'vaccination'
    WHEN content ~* '(микрочип|მიკროჩიპ|microchip)' THEN 'microchip'
    WHEN content ~* '(паспорт|პასპორტ|passport)' THEN 'vet_passport'
    WHEN content ~* '(эхо|ექო|ultrasound)' THEN 'ultrasound'
    WHEN content ~* '(анализ|ანალიზ|test|lab)' THEN 'lab'
    WHEN content ~* '(стомат|სტომატ|dent)' THEN 'dentistry'
    WHEN content ~* '(госпитал|ჰოსპიტალ|hospital)' THEN 'hospitalization'
    WHEN content ~* '(кастр|стерил|კასტრ|სტერილ|spay|neuter)' THEN 'surgery'
    ELSE 'other'
  END AS service_type,
  
  -- Detect booking status
  CASE
    WHEN content ~* '(подтвержд|დადასტურ|confirmed|✅)' THEN 'confirmed'
    WHEN content ~* '(отмен|გაუქმ|cancel|❌)' THEN 'cancelled'
    WHEN content ~* '(перенос|გადატან|reschedul)' THEN 'rescheduled'
    ELSE 'pending'
  END AS status,
  
  msg_time,
  content
FROM parsed_messages
WHERE content ~* '\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}'
  AND msg_type = 'ai'
ORDER BY session_id, msg_time DESC;

COMMENT ON VIEW v_bookings IS 'Extracted booking information from AI responses containing appointment times';

-- View: Daily chat statistics
CREATE OR REPLACE VIEW v_daily_statistics AS
SELECT 
  DATE((msg->>'timestamp')::timestamp) AS date,
  COUNT(DISTINCT session_id) AS unique_sessions,
  COUNT(*) FILTER (WHERE msg->>'type' = 'human') AS user_messages,
  COUNT(*) FILTER (WHERE msg->>'type' = 'ai') AS bot_messages,
  
  -- Language detection
  COUNT(*) FILTER (WHERE detect_language(msg->>'content') = 'ka') AS georgian_messages,
  COUNT(*) FILTER (WHERE detect_language(msg->>'content') = 'ru') AS russian_messages,
  COUNT(*) FILTER (WHERE detect_language(msg->>'content') = 'en') AS english_messages,
  
  -- Average response time (mock - would need actual implementation)
  AVG(LENGTH(msg->>'content')) FILTER (WHERE msg->>'type' = 'ai') AS avg_bot_response_length
FROM n8n_chat_histories,
LATERAL jsonb_array_elements(message) AS msg
WHERE (msg->>'timestamp')::timestamp IS NOT NULL
GROUP BY DATE((msg->>'timestamp')::timestamp)
ORDER BY date DESC;

COMMENT ON VIEW v_daily_statistics IS 'Daily aggregated statistics of chat activity';

-- View: Service popularity
CREATE OR REPLACE VIEW v_service_popularity AS
SELECT 
  service_type,
  COUNT(*) AS booking_count,
  COUNT(*) FILTER (WHERE status = 'confirmed') AS confirmed_count,
  COUNT(*) FILTER (WHERE status = 'cancelled') AS cancelled_count,
  COUNT(DISTINCT session_id) AS unique_clients
FROM v_bookings
WHERE service_type != 'other'
GROUP BY service_type
ORDER BY booking_count DESC;

COMMENT ON VIEW v_service_popularity IS 'Popularity statistics for each service type';

-- Materialized view for performance (refresh periodically)
CREATE MATERIALIZED VIEW IF NOT EXISTS mv_dashboard_stats AS
SELECT 
  COUNT(DISTINCT session_id) AS total_sessions,
  COUNT(*) AS total_messages,
  (SELECT COUNT(*) FROM v_bookings) AS total_bookings,
  (SELECT COUNT(*) FROM v_contacts WHERE phone IS NOT NULL) AS total_contacts,
  (SELECT COUNT(DISTINCT DATE((msg->>'timestamp')::timestamp)) 
   FROM n8n_chat_histories, jsonb_array_elements(message) AS msg) AS days_active,
  MAX((msg->>'timestamp')::timestamp) AS last_activity
FROM n8n_chat_histories,
LATERAL jsonb_array_elements(message) AS msg;

COMMENT ON MATERIALIZED VIEW mv_dashboard_stats IS 'Cached dashboard statistics for performance';

-- Create index for refresh performance
CREATE UNIQUE INDEX IF NOT EXISTS mv_dashboard_stats_unique ON mv_dashboard_stats ((1));

-- Grant permissions
GRANT SELECT ON v_contacts TO authenticated;
GRANT SELECT ON v_bookings TO authenticated;
GRANT SELECT ON v_daily_statistics TO authenticated;
GRANT SELECT ON v_service_popularity TO authenticated;
GRANT SELECT ON mv_dashboard_stats TO authenticated;
