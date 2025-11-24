-- ============================================
-- BIONIKA Admin Panel - Database Migration 003
-- Row Level Security Policies
-- ============================================

-- Enable RLS on n8n_chat_histories if not already enabled
ALTER TABLE n8n_chat_histories ENABLE ROW LEVEL SECURITY;

-- Policy: Only authenticated users can read chat histories
DROP POLICY IF EXISTS "Authenticated users can read chat histories" ON n8n_chat_histories;
CREATE POLICY "Authenticated users can read chat histories"
ON n8n_chat_histories FOR SELECT
TO authenticated
USING (true);

-- Policy: Only authenticated users can insert (for future n8n workflow integration)
DROP POLICY IF EXISTS "Authenticated users can insert chat histories" ON n8n_chat_histories;
CREATE POLICY "Authenticated users can insert chat histories"
ON n8n_chat_histories FOR INSERT
TO authenticated
WITH CHECK (true);

-- Policy: Allow service role (n8n) to do everything
DROP POLICY IF EXISTS "Service role can do everything on chat histories" ON n8n_chat_histories;
CREATE POLICY "Service role can do everything on chat histories"
ON n8n_chat_histories FOR ALL
TO service_role
USING (true)
WITH CHECK (true);

-- Create admin_users table for authentication
CREATE TABLE IF NOT EXISTS admin_users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email TEXT UNIQUE NOT NULL,
  full_name TEXT,
  role TEXT DEFAULT 'admin' CHECK (role IN ('admin', 'viewer')),
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  last_login_at TIMESTAMP WITH TIME ZONE
);

-- Create index on email
CREATE INDEX idx_admin_users_email ON admin_users(email);

-- Enable RLS on admin_users
ALTER TABLE admin_users ENABLE ROW LEVEL SECURITY;

-- Policy: Users can read their own profile
DROP POLICY IF EXISTS "Users can read own profile" ON admin_users;
CREATE POLICY "Users can read own profile"
ON admin_users FOR SELECT
TO authenticated
USING (auth.uid() = id OR auth.email() = email);

-- Policy: Users can update their own profile
DROP POLICY IF EXISTS "Users can update own profile" ON admin_users;
CREATE POLICY "Users can update own profile"
ON admin_users FOR UPDATE
TO authenticated
USING (auth.uid() = id)
WITH CHECK (auth.uid() = id);

-- Add trigger to update updated_at
CREATE TRIGGER update_admin_users_updated_at
    BEFORE UPDATE ON admin_users
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- Insert initial admin user (update email to your email)
-- This user will be able to log in once you set up Supabase Auth
INSERT INTO admin_users (email, full_name, role)
VALUES ('admin@bionika.vet', 'Admin User', 'admin')
ON CONFLICT (email) DO NOTHING;

COMMENT ON TABLE admin_users IS 'Admin users who can access the dashboard';
COMMENT ON COLUMN admin_users.role IS 'admin (full access) or viewer (read-only)';

-- Grant permissions
GRANT SELECT, UPDATE ON admin_users TO authenticated;
