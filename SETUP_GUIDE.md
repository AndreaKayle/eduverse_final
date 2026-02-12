# EduVerse App - Complete Setup Guide

## 🎯 Overview
This is your complete EduVerse application with role-based authentication, teacher/student portals, and full Supabase integration.

## 📋 Prerequisites
- Flutter SDK (latest stable version)
- A Supabase account (free tier works)
- Android Studio / VS Code with Flutter extensions

## 🚀 Setup Instructions

### Step 1: Supabase Setup

1. **Create a new Supabase project:**
   - Go to https://app.supabase.com
   - Click "New Project"
   - Fill in project details and wait for setup to complete

2. **Run the database schema:**
   - Open your Supabase project dashboard
   - Navigate to "SQL Editor" in the left sidebar
   - Click "New Query"
   - Copy and paste the entire contents of `supabase_setup.sql`
   - Click "Run" to execute the script
   - You should see "Success. No rows returned" message

3. **Configure Storage Buckets:**
   - Navigate to "Storage" in the left sidebar
   - The script already creates buckets, but verify they exist:
     - `modules` (public)
     - `assignments` (public)
     - `submissions` (private)
     - `avatars` (public)

4. **Get your API credentials:**
   - Navigate to "Project Settings" → "API"
   - Copy your:
     - Project URL (e.g., `https://xxxxx.supabase.co`)
     - anon/public key (the long string under "Project API keys")

### Step 2: Configure the App

1. **Update Supabase credentials in `lib/main.dart`:**
   ```dart
   await Supabase.initialize(
     url: 'YOUR_SUPABASE_URL_HERE',
     anonKey: 'YOUR_SUPABASE_ANON_KEY_HERE',
   );
   ```
   Replace `YOUR_SUPABASE_URL_HERE` and `YOUR_SUPABASE_ANON_KEY_HERE` with your actual credentials.

2. **Install dependencies:**
   ```bash
   flutter pub get
   ```

3. **Run the app:**
   ```bash
   flutter run
   ```

## 👥 User Roles

### Teacher Features:
- ✅ Create and manage modules
- ✅ Upload lessons and learning materials
- ✅ Create assignments
- ✅ Create VR sessions
- ✅ View student submissions
- ✅ Grade assignments
- ✅ Track student progress

### Student Features:
- ✅ View available modules
- ✅ Access lessons and materials
- ✅ Submit assignments
- ✅ View grades and feedback
- ✅ Join VR sessions
- ✅ Track learning progress

## 🔐 Authentication Flow

### Registration:
1. User selects role (Student or Teacher)
2. Fills in registration form
3. Account is created with selected role
4. Profile is automatically created in `profiles` table

### Login:
1. User enters credentials
2. System authenticates and checks role from `profiles` table
3. User is redirected to appropriate dashboard (Student or Teacher)

## 📚 Key Features

### 1. Role-Based Login
- Single login screen
- Credentials are validated against role in database
- Teachers and students use different login URLs:
  - Student: `/login`
  - Teacher: `/teacher-login`

### 2. Teacher Portal
- **Dashboard**: Overview of modules, students, and recent activity
- **Modules**: Create and manage learning modules
- **Students**: View enrolled students and their progress
- **VR Management**: Create and schedule VR learning sessions
- **Profile**: Manage account settings

### 3. Student Portal
- **Home**: Quick access to assignments and modules
- **Modules**: Browse and access learning materials
- **Assignments**: View and submit assignments
- **Grades**: Check scores and feedback
- **VR**: Join virtual reality sessions
- **Profile**: View and update account

### 4. Content Synchronization
- When teachers create modules/lessons/assignments, they automatically appear for students
- Students enrolled in modules can see all associated content
- Real-time updates through Supabase

### 5. Assignment Submission System
- Students can submit text answers
- Optional file attachments
- Teachers receive submissions in their dashboard
- Grading system with feedback

## 🗄️ Database Structure

### Tables:
- **profiles**: User accounts with roles
- **modules**: Learning modules created by teachers
- **lessons**: Individual lessons within modules
- **assignments**: Homework and tasks
- **submissions**: Student assignment submissions
- **vr_sessions**: Virtual reality learning sessions
- **enrollments**: Student-module relationships

### Storage Buckets:
- **modules**: Teacher-uploaded module materials
- **assignments**: Assignment files and resources
- **submissions**: Student submission files
- **avatars**: User profile pictures

## 🔧 Troubleshooting

### Issue: "Invalid API credentials"
- Solution: Double-check your Supabase URL and anon key in `main.dart`

### Issue: "Failed to load modules"
- Solution: Ensure the database schema was run successfully
- Check RLS policies are enabled

### Issue: "Cannot submit assignment"
- Solution: Verify storage buckets are created and accessible

### Issue: Navigation errors
- Solution: The app uses GoRouter - ensure you're not mixing navigation methods

## 📱 Testing the App

### Create Test Accounts:

1. **Test Teacher:**
   - Register with email: `teacher@test.com`
   - Select "Teacher" role
   - Password: `test1234`

2. **Test Student:**
   - Register with email: `student@test.com`
   - Select "Student" role
   - Password: `test1234`

### Test Workflow:

1. **As Teacher:**
   - Login to teacher portal
   - Create a new module
   - Add lessons to the module
   - Create an assignment
   - Create a VR session

2. **As Student:**
   - Login to student portal
   - Enroll in the module (if auto-enrollment isn't set)
   - View lessons
   - Submit assignment
   - Check grades

## 🎨 Customization

### Update App Theme:
- Colors: `lib/students/utils/app_colors.dart` and `lib/teachers/theme/app_colors.dart`
- Text styles: `lib/teachers/theme/app_text_styles.dart`
- Theme: `lib/teachers/theme/app_theme.dart`

### Update App Name:
- Modify `pubspec.yaml` → `name` field
- Update import statements if name changes

## 📦 Dependencies

Key packages used:
- `supabase_flutter`: Database and authentication
- `go_router`: Navigation and routing
- `file_picker`: File upload functionality
- `google_fonts`: Typography
- `fl_chart`: Charts and graphs
- `flutter_animate`: Animations

## 🆘 Support

For issues or questions:
1. Check Supabase logs in your project dashboard
2. Review Flutter debug console for errors
3. Verify database tables and policies are set up correctly

## 📝 Notes

- The app uses Row Level Security (RLS) - users can only access their own data
- File uploads are stored in Supabase Storage
- Real-time updates can be implemented using Supabase Realtime subscriptions
- The app is configured for both mobile and web deployment

## 🔄 Next Steps

1. Test all features thoroughly
2. Customize branding and colors
3. Add more content to modules
4. Implement push notifications (optional)
5. Add analytics tracking (optional)
6. Deploy to Play Store / App Store

---

**Good luck with your EduVerse app! 🎓**
