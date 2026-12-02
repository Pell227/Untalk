import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/user_service.dart';
import '../../services/supabase_storage_service.dart';

const Color _primary = Color(0xFF1877F2);
const Color _background = Color(0xFFF8F9FC);

const List<String> _interests = [
  'Technology',
  'Gaming',
  'Music',
  'Sports',
  'Photography',
  'Travel',
  'Fashion',
  'Education',
  'Food',
  'Movies',
  'Art',
  'Fitness',
];

Future<bool?> showUntalkOnboarding(BuildContext context) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => const UntalkOnboardingDialog(),
  );
}

class UntalkOnboardingDialog extends StatefulWidget {
  const UntalkOnboardingDialog({super.key});

  @override
  State<UntalkOnboardingDialog> createState() => _UntalkOnboardingDialogState();
}

class _UntalkOnboardingDialogState extends State<UntalkOnboardingDialog> {
  int _currentStep = 0;

  bool _isSaving = false;
  String? _errorMessage;

  File? _profileImage;
  File? _coverImage;

  final ImagePicker _imagePicker = ImagePicker();

  final TextEditingController _bioController = TextEditingController();

  final TextEditingController _cityController = TextEditingController();

  final TextEditingController _countryController = TextEditingController(
    text: 'Indonesia',
  );

  final Set<String> _selectedInterests = {};

  final List<String> _stepTitles = [
    'Complete Your Profile',
    'Choose Your Interests',
    'Your Location',
  ];

  @override
  void dispose() {
    _bioController.dispose();
    _cityController.dispose();
    _countryController.dispose();
    super.dispose();
  }

  // ==========================================
  // IMAGE PICKER
  // ==========================================

  Future<void> _pickProfileImage() async {
    if (_isSaving) return;

    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1080,
      );

      if (pickedFile == null || !mounted) return;

      setState(() {
        _profileImage = File(pickedFile.path);
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Gagal memilih foto profil.';
      });
    }
  }

  Future<void> _pickCoverImage() async {
    if (_isSaving) return;

    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1920,
      );

      if (pickedFile == null || !mounted) return;

      setState(() {
        _coverImage = File(pickedFile.path);
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Gagal memilih cover photo.';
      });
    }
  }

  // ==========================================
  // ONBOARDING SAVE
  // ==========================================

  Future<void> _nextStep() async {
    if (_isSaving) return;

    if (_currentStep < 2) {
      setState(() {
        _currentStep++;
        _errorMessage = null;
      });
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      setState(() {
        _errorMessage = 'Pengguna tidak ditemukan. Silakan login kembali.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final storageService = SupabaseStorageService();

      String? photoUrl;
      String? coverUrl;

      // Upload profile picture
      if (_profileImage != null) {
        photoUrl = await storageService.uploadImage(
          file: _profileImage!,
          folder: 'profiles/${user.uid}',
        );
      } else {
        photoUrl = user.photoURL;
      }

      // Upload cover photo
      if (_coverImage != null) {
        coverUrl = await storageService.uploadImage(
          file: _coverImage!,
          folder: 'covers/${user.uid}',
        );
      }

      // Save onboarding data to Firestore
      await UserService().completeOnboarding(
        uid: user.uid,
        bio: _bioController.text.trim(),
        interests: _selectedInterests.toList(),
        photoUrl: photoUrl,
        coverUrl: coverUrl,
        country: _countryController.text.trim().isEmpty
            ? null
            : _countryController.text.trim(),
        city: _cityController.text.trim().isEmpty
            ? null
            : _cityController.text.trim(),
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage =
            'Gagal mengunggah gambar atau menyimpan data. '
            'Silakan coba lagi.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _previousStep() {
    if (_currentStep > 0 && !_isSaving) {
      setState(() {
        _currentStep--;
        _errorMessage = null;
      });
    }
  }

  // ==========================================
  // MAIN DIALOG
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430, maxHeight: 650),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHeader(),
            _buildProgress(),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 12),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: _buildCurrentStep(),
                ),
              ),
            ),
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // HEADER
  // ==========================================

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 20, 16, 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Welcome to Untalk!',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF202127),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _stepTitles[_currentStep],
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF777B84),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _isSaving ? null : () => Navigator.pop(context, false),
            icon: const Icon(Icons.close),
            color: Colors.grey,
          ),
        ],
      ),
    );
  }

  // ==========================================
  // PROGRESS INDICATOR
  // ==========================================

  Widget _buildProgress() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Row(
        children: List.generate(3, (index) {
          final active = index <= _currentStep;

          return Expanded(
            child: Container(
              height: 5,
              margin: EdgeInsets.only(right: index == 2 ? 0 : 7),
              decoration: BoxDecoration(
                color: active ? _primary : const Color(0xFFE8EAF0),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );
        }),
      ),
    );
  }

  // ==========================================
  // STEP CONTROLLER
  // ==========================================

  Widget _buildCurrentStep() {
    switch (_currentStep) {
      case 0:
        return _buildProfileStep();
      case 1:
        return _buildInterestStep();
      default:
        return _buildLocationStep();
    }
  }

  // ==========================================
  // STEP 1: PROFILE
  // ==========================================

  Widget _buildProfileStep() {
    return Column(
      key: const ValueKey('profile'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildIllustration(
          Icons.person_outline_rounded,
          'Make your profile yours',
          'Let others know more about you.',
        ),

        const SizedBox(height: 24),

        const Text(
          'Profile Picture',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),

        const SizedBox(height: 12),

        Center(
          child: GestureDetector(
            onTap: _isSaving ? null : _pickProfileImage,
            child: Stack(
              children: [
                CircleAvatar(
                  radius: 48,
                  backgroundColor: const Color(0xFFEAF1FF),
                  backgroundImage: _profileImage != null
                      ? FileImage(_profileImage!)
                      : null,
                  child: _profileImage == null
                      ? const Icon(
                          Icons.person_outline_rounded,
                          color: _primary,
                          size: 38,
                        )
                      : null,
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: const BoxDecoration(
                      color: _primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.camera_alt,
                      color: Colors.white,
                      size: 17,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 8),

        const Center(
          child: Text(
            'Tap to choose your profile picture',
            style: TextStyle(fontSize: 11, color: Color(0xFF777B84)),
          ),
        ),

        const SizedBox(height: 22),

        const Text(
          'Cover Photo',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),

        const SizedBox(height: 10),

        GestureDetector(
          onTap: _isSaving ? null : _pickCoverImage,
          child: Container(
            height: 120,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F4FA),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE3E8F0)),
              image: _coverImage != null
                  ? DecorationImage(
                      image: FileImage(_coverImage!),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: _coverImage == null
                ? const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_photo_alternate_outlined,
                        color: _primary,
                        size: 30,
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Add a cover photo',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF777B84),
                        ),
                      ),
                    ],
                  )
                : Align(
                    alignment: Alignment.bottomRight,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.edit,
                          color: Colors.white,
                          size: 17,
                        ),
                      ),
                    ),
                  ),
          ),
        ),

        const SizedBox(height: 20),

        const Text(
          'About You',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),

        const SizedBox(height: 8),

        TextField(
          controller: _bioController,
          maxLines: 3,
          maxLength: 150,
          decoration: InputDecoration(
            hintText: 'Write something about yourself...',
            hintStyle: const TextStyle(fontSize: 12),
            filled: true,
            fillColor: _background,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // STEP 2: INTERESTS
  // ==========================================

  Widget _buildInterestStep() {
    return Column(
      key: const ValueKey('interests'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildIllustration(
          Icons.favorite_border_rounded,
          'What do you love?',
          'Select topics you are interested in.',
        ),

        const SizedBox(height: 24),

        const Text(
          'Choose your interests',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),

        const SizedBox(height: 5),

        const Text(
          'You can select multiple categories.',
          style: TextStyle(fontSize: 12, color: Color(0xFF777B84)),
        ),

        const SizedBox(height: 16),

        Wrap(
          spacing: 9,
          runSpacing: 10,
          children: _interests.map((interest) {
            final selected = _selectedInterests.contains(interest);

            return FilterChip(
              label: Text(interest),
              selected: selected,
              showCheckmark: true,
              selectedColor: const Color(0xFFE5EFFF),
              checkmarkColor: _primary,
              backgroundColor: Colors.white,
              side: BorderSide(
                color: selected ? _primary : const Color(0xFFE2E5EB),
              ),
              labelStyle: TextStyle(
                fontSize: 12,
                color: selected ? _primary : const Color(0xFF555963),
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
              ),
              onSelected: _isSaving
                  ? null
                  : (value) {
                      setState(() {
                        if (value) {
                          _selectedInterests.add(interest);
                        } else {
                          _selectedInterests.remove(interest);
                        }
                      });
                    },
            );
          }).toList(),
        ),
      ],
    );
  }

  // ==========================================
  // STEP 3: LOCATION
  // ==========================================

  Widget _buildLocationStep() {
    return Column(
      key: const ValueKey('location'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildIllustration(
          Icons.location_on_outlined,
          'Where are you from?',
          'Help us personalize your experience.',
        ),

        const SizedBox(height: 28),

        _buildTextField(
          label: 'Country',
          hint: 'Enter your country',
          controller: _countryController,
          icon: Icons.public,
        ),

        const SizedBox(height: 18),

        _buildTextField(
          label: 'City',
          hint: 'Enter your city',
          controller: _cityController,
          icon: Icons.location_city,
        ),

        const SizedBox(height: 20),

        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F6FF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline, color: _primary, size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Your location is optional and will help '
                  'us personalize your experience.',
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.5,
                    color: Color(0xFF52647D),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==========================================
  // ILLUSTRATION
  // ==========================================

  Widget _buildIllustration(IconData icon, String title, String subtitle) {
    return Column(
      children: [
        Container(
          width: 70,
          height: 70,
          decoration: const BoxDecoration(
            color: Color(0xFFEAF1FF),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 34, color: _primary),
        ),

        const SizedBox(height: 14),

        Text(
          title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 6),

        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, color: Color(0xFF777B84)),
        ),
      ],
    );
  }

  // ==========================================
  // LOCATION TEXT FIELD
  // ==========================================

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),

        const SizedBox(height: 8),

        TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, size: 20),
            filled: true,
            fillColor: _background,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // FOOTER
  // ==========================================

  Widget _buildFooter() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
      child: Column(
        children: [
          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red, fontSize: 12),
              ),
            ),

          Row(
            children: [
              if (_currentStep > 0)
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isSaving ? null : _previousStep,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Back'),
                  ),
                ),

              if (_currentStep > 0) const SizedBox(width: 10),

              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _nextStep,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          _currentStep == 2 ? "Let's Get Started" : 'Continue',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          TextButton(
            onPressed: _isSaving ? null : () => Navigator.pop(context, false),
            child: const Text(
              'Maybe later',
              style: TextStyle(color: Color(0xFF777B84), fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
