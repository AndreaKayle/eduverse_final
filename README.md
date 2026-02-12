# 🎓 EduVerse - Complete Learning Management System

A fully-featured Flutter application for virtual learning with role-based authentication, content management, and assignment submission system.

## 📦 What's Included

This complete package contains:
- ✅ **Role-Based Login System** (Teacher & Student portals)
- ✅ **Teacher Content Management** (Create modules, lessons, assignments, VR sessions)
- ✅ **Student Learning Portal** (View content, submit assignments, track progress)
- ✅ **Assignment Submission System** (Submit work, receive grades & feedback)
- ✅ **Database Integration** (Your own Supabase backend)
- ✅ **Fixed Navigation** (Proper back buttons throughout)
- ✅ **Real-time Sync** (Teacher uploads appear instantly for students)

---

## 🚀 Quick Setup (5 Minutes)

### 1. Create Supabase Project
- Visit https://app.supabase.com
- Click "New Project"
- Wait for initialization

### 2. Setup Database
- Navigate to SQL Editor in Supabase
- Open `supabase_setup.sql` from this project
- Copy entire contents and run in SQL Editor

### 3. Get Credentials
- Go to Project Settings → API
- Copy your Project URL and anon key

### 4. Configure App
Edit `lib/main.dart` line 36-39:
```dart
await Supabase.initialize(
  url: 'YOUR_SUPABASE_URL_HERE',
  anonKey: 'YOUR_SUPABASE_ANON_KEY_HERE',
);
```

### 5. Run App
```bash
flutter pub get
flutter run
```

---

## 👥 User Roles & Features

### 👨‍🏫 Teacher Portal
- **Dashboard**: Overview of modules, students, and activity
- **Modules Management**: Create and organize learning modules
- **Content Creation**: Upload lessons, materials, and resources
- **Assignment System**: Create assignments with due dates
- **VR Sessions**: Schedule virtual reality learning experiences
- **Submissions Review**: View and grade student work
- **Student Management**: Track enrollment and progress

### 👨‍🎓 Student Portal
- **Home Dashboard**: Quick access to important information
- **Modules**: Browse and access learning content
- **Lessons**: View teacher-uploaded materials
- **Assignments**: Submit homework and projects
- **Grades**: Check scores and teacher feedback
- **VR Entry**: Join virtual reality sessions
- **Profile**: Manage account settings

---

## 🔐 Authentication Flow

### Registration
1. User selects role (Student or Teacher)
2. Provides name, email, and password
3. Account created with role metadata
4. Profile automatically created in database

### Login
1. User enters credentials
2. System validates email and password
3. Fetches user role from database
4. Redirects to appropriate dashboard

### Role Verification
- Teachers must have `role: 'teacher'` in profiles table
- Students must have `role: 'student'` in profiles table
- Wrong role credentials are rejected

---

## 📚 Content Synchronization

### How It Works:
1. **Teacher Creates Module** → Stored in `modules` table
2. **Module Appears for Students** → RLS policies grant read access
3. **Teacher Adds Lesson** → Linked to module via foreign key
4. **Student Sees Lesson** → Real-time through Supabase
5. **Teacher Creates Assignment** → Visible to enrolled students
6. **Student Submits** → Stored in `submissions` table
7. **Teacher Grades** → Feedback appears for student

---

## 🗄️ Database Schema

```sql
profiles          (User accounts with roles)
modules           (Learning modules)
lessons           (Individual lessons)
assignments       (Homework tasks)
submissions       (Student work)
vr_sessions       (VR experiences)
enrollments       (Student-module relationships)
```

---

## 🎨 Project Structure

```
eduverse_complete/
├── lib/
│   ├── main.dart                    # App entry, routing, Supabase config
│   ├── students/                    # Student portal
│   │   └── screens/
│   │       ├── login_screen.dart           # Role-based login
│   │       ├── register_screen.dart        # Register with role selection
│   │       ├── assignments_screen.dart     # Submit assignments
│   │       └── ...
│   └── teachers/                    # Teacher portal
│       ├── screens/
│       │   ├── teacher_modules_screen.dart      # Create/manage modules
│       │   ├── teacher_submissions_screen.dart  # View & grade work
│       │   └── ...
│       └── widgets/
│           └── main_layout.dart     # Navigation with fixed back buttons
├── supabase_setup.sql               # Complete database schema
├── QUICKSTART.md                    # 5-minute setup guide
├── SETUP_GUIDE.md                   # Detailed instructions
└── README.md                        # This file
```

---

## 🔧 Key Technologies

- **Flutter** - Cross-platform mobile framework
- **Supabase** - Backend database and authentication
- **GoRouter** - Navigation and routing
- **File Picker** - File upload functionality
- **Google Fonts** - Typography
- **Flutter Animate** - Smooth animations

---

## 🐛 Troubleshooting

### "Invalid API credentials"
- Double-check Supabase URL and anon key in main.dart

### "Failed to load modules"
- Verify SQL script ran successfully
- Check RLS policies are enabled

### "Cannot submit assignment"
- Ensure storage buckets are created
- Verify file picker permissions

### Navigation errors
- Clear app data and restart

---

## 🔐 Security Features

- **Row Level Security (RLS)** on all tables
- **Authentication** via Supabase Auth
- **Role-based access control**
- **Secure file storage**

---

## 📱 Platform Support

- ✅ Android
- ✅ iOS  
- ✅ Web
- ✅ Desktop (Windows, macOS, Linux)

---

## 📄 Documentation

- `QUICKSTART.md` - 5-minute setup
- `SETUP_GUIDE.md` - Complete walkthrough
- `supabase_setup.sql` - Database schema with comments

---

**Ready to revolutionize online learning? Start your EduVerse journey now!** 🚀
