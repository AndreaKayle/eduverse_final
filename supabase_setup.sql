-- =====================================================
-- EDUVERSE SUPABASE DATABASE SETUP
-- =====================================================
-- Instructions:
-- 1. Go to your Supabase project dashboard
-- 2. Navigate to SQL Editor
-- 3. Create a new query and paste this entire script
-- 4. Run the script to create all tables and policies
-- =====================================================

-- Enable Row Level Security
ALTER DATABASE postgres SET "app.jwt_secret" TO 'your-jwt-secret';

-- =====================================================
-- 1. PROFILES TABLE (User accounts with roles)
-- =====================================================
CREATE TABLE IF NOT EXISTS profiles (
    id UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
    email TEXT UNIQUE NOT NULL,
    full_name TEXT,
    role TEXT NOT NULL CHECK (role IN ('teacher', 'student')),
    avatar_url TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- RLS Policies for profiles
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own profile" ON profiles
    FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update own profile" ON profiles
    FOR UPDATE USING (auth.uid() = id);

-- =====================================================
-- 2. MODULES TABLE (Learning modules created by teachers)
-- =====================================================
CREATE TABLE IF NOT EXISTS modules (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    title TEXT NOT NULL,
    description TEXT,
    subject TEXT NOT NULL,
    teacher_id UUID REFERENCES profiles(id) ON DELETE CASCADE NOT NULL,
    status TEXT DEFAULT 'active' CHECK (status IN ('active', 'archived', 'draft')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- RLS Policies for modules
ALTER TABLE modules ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Teachers can manage their modules" ON modules
    FOR ALL USING (
        auth.uid() = teacher_id OR 
        EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'teacher')
    );

CREATE POLICY "Students can view active modules" ON modules
    FOR SELECT USING (
        status = 'active' OR 
        EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'teacher')
    );

-- =====================================================
-- 3. LESSONS TABLE (Individual lessons within modules)
-- =====================================================
CREATE TABLE IF NOT EXISTS lessons (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    module_id UUID REFERENCES modules(id) ON DELETE CASCADE NOT NULL,
    title TEXT NOT NULL,
    description TEXT,
    content TEXT,
    order_index INTEGER DEFAULT 0,
    duration_minutes INTEGER,
    video_url TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- RLS Policies for lessons
ALTER TABLE lessons ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Teachers can manage lessons in their modules" ON lessons
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM modules 
            WHERE modules.id = lessons.module_id 
            AND modules.teacher_id = auth.uid()
        )
    );

CREATE POLICY "Students can view lessons in active modules" ON lessons
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM modules 
            WHERE modules.id = lessons.module_id 
            AND modules.status = 'active'
        )
    );

-- =====================================================
-- 4. VR SESSIONS TABLE (Virtual Reality sessions)
-- =====================================================
CREATE TABLE IF NOT EXISTS vr_sessions (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    title TEXT NOT NULL,
    description TEXT,
    module_id UUID REFERENCES modules(id) ON DELETE CASCADE,
    teacher_id UUID REFERENCES profiles(id) ON DELETE CASCADE NOT NULL,
    session_code TEXT UNIQUE,
    duration_minutes INTEGER,
    max_participants INTEGER,
    status TEXT DEFAULT 'scheduled' CHECK (status IN ('scheduled', 'active', 'completed', 'cancelled')),
    scheduled_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- RLS Policies for vr_sessions
ALTER TABLE vr_sessions ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Teachers can manage their VR sessions" ON vr_sessions
    FOR ALL USING (auth.uid() = teacher_id);

CREATE POLICY "Students can view active VR sessions" ON vr_sessions
    FOR SELECT USING (
        status IN ('scheduled', 'active') OR
        EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'teacher')
    );

-- =====================================================
-- 5. ASSIGNMENTS TABLE (Assignments for students)
-- =====================================================
CREATE TABLE IF NOT EXISTS assignments (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    module_id UUID REFERENCES modules(id) ON DELETE CASCADE NOT NULL,
    title TEXT NOT NULL,
    description TEXT,
    due_date TIMESTAMP WITH TIME ZONE,
    max_score INTEGER DEFAULT 100,
    created_by UUID REFERENCES profiles(id) ON DELETE CASCADE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- RLS Policies for assignments
ALTER TABLE assignments ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Teachers can manage assignments in their modules" ON assignments
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM modules 
            WHERE modules.id = assignments.module_id 
            AND modules.teacher_id = auth.uid()
        )
    );

CREATE POLICY "Students can view assignments in active modules" ON assignments
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM modules 
            WHERE modules.id = assignments.module_id 
            AND modules.status = 'active'
        )
    );

-- =====================================================
-- 6. SUBMISSIONS TABLE (Student assignment submissions)
-- =====================================================
CREATE TABLE IF NOT EXISTS submissions (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    assignment_id UUID REFERENCES assignments(id) ON DELETE CASCADE NOT NULL,
    student_id UUID REFERENCES profiles(id) ON DELETE CASCADE NOT NULL,
    content TEXT,
    file_url TEXT,
    status TEXT DEFAULT 'submitted' CHECK (status IN ('draft', 'submitted', 'graded')),
    score INTEGER,
    feedback TEXT,
    submitted_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    graded_at TIMESTAMP WITH TIME ZONE,
    graded_by UUID REFERENCES profiles(id) ON DELETE SET NULL,
    UNIQUE(assignment_id, student_id)
);

-- RLS Policies for submissions
ALTER TABLE submissions ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Students can manage their own submissions" ON submissions
    FOR ALL USING (auth.uid() = student_id);

CREATE POLICY "Teachers can view and grade submissions" ON submissions
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM assignments a
            JOIN modules m ON m.id = a.module_id
            WHERE a.id = submissions.assignment_id
            AND m.teacher_id = auth.uid()
        )
    );

-- =====================================================
-- 7. ENROLLMENTS TABLE (Student-Module relationships)
-- =====================================================
CREATE TABLE IF NOT EXISTS enrollments (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    student_id UUID REFERENCES profiles(id) ON DELETE CASCADE NOT NULL,
    module_id UUID REFERENCES modules(id) ON DELETE CASCADE NOT NULL,
    enrolled_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    progress INTEGER DEFAULT 0,
    UNIQUE(student_id, module_id)
);

-- RLS Policies for enrollments
ALTER TABLE enrollments ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Students can view their enrollments" ON enrollments
    FOR SELECT USING (auth.uid() = student_id);

CREATE POLICY "Teachers can view enrollments in their modules" ON enrollments
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM modules 
            WHERE modules.id = enrollments.module_id 
            AND modules.teacher_id = auth.uid()
        )
    );

CREATE POLICY "Students can enroll in active modules" ON enrollments
    FOR INSERT WITH CHECK (
        auth.uid() = student_id AND
        EXISTS (
            SELECT 1 FROM modules 
            WHERE modules.id = enrollments.module_id 
            AND modules.status = 'active'
        )
    );

-- =====================================================
-- 8. STORAGE BUCKETS (For file uploads)
-- =====================================================
-- Run these in the Storage section of Supabase Dashboard:
-- 1. Create bucket: 'modules'
-- 2. Create bucket: 'assignments'
-- 3. Create bucket: 'submissions'
-- 4. Create bucket: 'avatars'

-- Storage policies for modules bucket
INSERT INTO storage.buckets (id, name, public) 
VALUES ('modules', 'modules', true) 
ON CONFLICT (id) DO NOTHING;

INSERT INTO storage.buckets (id, name, public) 
VALUES ('assignments', 'assignments', true) 
ON CONFLICT (id) DO NOTHING;

INSERT INTO storage.buckets (id, name, public) 
VALUES ('submissions', 'submissions', false) 
ON CONFLICT (id) DO NOTHING;

INSERT INTO storage.buckets (id, name, public) 
VALUES ('avatars', 'avatars', true) 
ON CONFLICT (id) DO NOTHING;

-- =====================================================
-- 9. FUNCTIONS AND TRIGGERS
-- =====================================================

-- Function to create profile on signup
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.profiles (id, email, full_name, role)
    VALUES (
        NEW.id,
        NEW.email,
        COALESCE(NEW.raw_user_meta_data->>'full_name', NEW.email),
        COALESCE(NEW.raw_user_meta_data->>'role', 'student')
    );
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger to auto-create profile
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Add update triggers to relevant tables
DROP TRIGGER IF EXISTS update_profiles_updated_at ON profiles;
CREATE TRIGGER update_profiles_updated_at
    BEFORE UPDATE ON profiles
    FOR EACH ROW EXECUTE FUNCTION update_updated_at();

DROP TRIGGER IF EXISTS update_modules_updated_at ON modules;
CREATE TRIGGER update_modules_updated_at
    BEFORE UPDATE ON modules
    FOR EACH ROW EXECUTE FUNCTION update_updated_at();

DROP TRIGGER IF EXISTS update_lessons_updated_at ON lessons;
CREATE TRIGGER update_lessons_updated_at
    BEFORE UPDATE ON lessons
    FOR EACH ROW EXECUTE FUNCTION update_updated_at();

DROP TRIGGER IF EXISTS update_assignments_updated_at ON assignments;
CREATE TRIGGER update_assignments_updated_at
    BEFORE UPDATE ON assignments
    FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- =====================================================
-- 10. INDEXES FOR PERFORMANCE
-- =====================================================
CREATE INDEX IF NOT EXISTS idx_profiles_role ON profiles(role);
CREATE INDEX IF NOT EXISTS idx_modules_teacher ON modules(teacher_id);
CREATE INDEX IF NOT EXISTS idx_modules_status ON modules(status);
CREATE INDEX IF NOT EXISTS idx_lessons_module ON lessons(module_id);
CREATE INDEX IF NOT EXISTS idx_assignments_module ON assignments(module_id);
CREATE INDEX IF NOT EXISTS idx_submissions_assignment ON submissions(assignment_id);
CREATE INDEX IF NOT EXISTS idx_submissions_student ON submissions(student_id);
CREATE INDEX IF NOT EXISTS idx_enrollments_student ON enrollments(student_id);
CREATE INDEX IF NOT EXISTS idx_enrollments_module ON enrollments(module_id);
CREATE INDEX IF NOT EXISTS idx_vr_sessions_teacher ON vr_sessions(teacher_id);

-- =====================================================
-- SETUP COMPLETE!
-- =====================================================
-- Next steps:
-- 1. Update the Supabase URL and anon key in main.dart
-- 2. Configure storage policies in Supabase Dashboard
-- 3. Test authentication with both teacher and student roles
-- =====================================================
