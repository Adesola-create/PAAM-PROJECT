import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'constants.dart';
import 'services/api_service.dart';
import 'services/sync_service.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
// import 'services/data_manager.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  File? _profileImage;
  String _name = "";
  String _email = "";
  String _phone = "";
  String _country = "";
  String _state = "";
  String _city = "";
  String _address = "";
  String _occupation = "";

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  Future<void> _loadProfileData() async {
    final prefs = await SharedPreferences.getInstance();
    final userEmail = prefs.getString('userEmail') ?? '';
    final userData = prefs.getString('userData') ?? '';
    final user = jsonDecode(userData);

  

    // Load user-specific data from SharedPreferences
    setState(() {
      _name =
          prefs.getString('${userEmail}_name') ??
          prefs.getString('userName') ??
          "User";
      _email = userEmail;
      _phone = user['phone'];
      _country = user['country'];
      _state = user['state'];
      _city = user['city'];
      _address = user['address'];
      _occupation = user['occupation'];

      String? imagePath = prefs.getString('${userEmail}_profile_image_path');
      if (imagePath != null && imagePath.isNotEmpty) {
        _profileImage = File(imagePath);
      }
    });
  }

  void _showImagePickerOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Update Profile Picture',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildImageOption(Icons.camera_alt, 'Camera', () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                }),
                _buildImageOption(Icons.photo_library, 'Gallery', () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                }),
                if (_profileImage != null)
                  _buildImageOption(Icons.delete, 'Remove', () {
                    Navigator.pop(context);
                    setState(() => _profileImage = null);
                  }),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildImageOption(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: primaryColor, size: 30),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontSize: 14)),
        ],
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: source,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 85,
    );

    if (image != null) {
      setState(() {
        _profileImage = File(image.path);
      });
      await _saveImagePath(image.path);
    }
  }

  Future<void> _saveImagePath(String path) async {
    final prefs = await SharedPreferences.getInstance();
    final userEmail = prefs.getString('userEmail') ?? '';
    await prefs.setString('${userEmail}_profile_image_path', path);
  }

  Future<void> _editProfile() async {
    final updatedData = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditProfileScreen(
          currentName: _name,
          currentEmail: _email,
          currentPhone: _phone,
          currentCountry: _country,
          currentState: _state,
          currentCity: _city,
          currentAddress: _address,
          currentOccupation: _occupation,
          currentImage: _profileImage,
        ),
      ),
    );

    if (updatedData != null && mounted) {
      setState(() {
        _name = updatedData['name'];
        _email = updatedData['email'];
        _phone = updatedData['phone'];
        _country = updatedData['country'];
        _state = updatedData['state'];
        _city = updatedData['city'];
        _address = updatedData['address'];
        _occupation = updatedData['occupation'];
        _profileImage = updatedData['image'];
      });
    }
  }

  Widget buildInfoCard(String label, String value, IconData icon) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: primaryColor, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value.isEmpty ? "Not provided" : value,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: value.isEmpty ? Colors.grey : Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [primaryColor, primaryColor.withOpacity(0.8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 20),
                    Center(
                      child: Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          GestureDetector(
                            onTap: _showImagePickerOptions,
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 4,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.2),
                                    blurRadius: 20,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: CircleAvatar(
                                radius: 50,
                                backgroundColor: Colors.grey[200],
                                backgroundImage: _profileImage != null
                                    ? FileImage(_profileImage!)
                                    : null,
                                child: _profileImage == null
                                    ? Icon(
                                        Icons.person,
                                        size: 50,
                                        color: Colors.grey[400],
                                      )
                                    : null,
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 5,
                            right: 5,
                            child: GestureDetector(
                              onTap: _showImagePickerOptions,
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: primaryColor,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.camera_alt,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 15),
                    Text(
                      _name,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        "PAAM Member",
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(top: 20, bottom: 100),
              child: Column(
                children: [
                  buildInfoCard("Email Address", _email, Icons.email_outlined),
                  buildInfoCard("Phone Number", _phone, Icons.phone_outlined),
                  buildInfoCard("Country", _country, Icons.public_outlined),
                  buildInfoCard("State", _state, Icons.location_city_outlined),
                  buildInfoCard("City", _city, Icons.location_on_outlined),
                  buildInfoCard("Address", _address, Icons.home_outlined),
                  buildInfoCard("Occupation", _occupation, Icons.work_outline),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        width: double.infinity,
        child: FloatingActionButton.extended(
          onPressed: _editProfile,
          icon: const Icon(Icons.edit_outlined, color: Colors.white),
          label: const Text(
            "Edit Profile",
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          backgroundColor: primaryColor,
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}

class EditProfileScreen extends StatefulWidget {
  final String currentName;
  final String currentEmail;
  final String currentPhone;
  final String currentCountry;
  final String currentState;
  final String currentCity;
  final String currentAddress;
  final String currentOccupation;
  final File? currentImage;

  const EditProfileScreen({
    super.key,
    required this.currentName,
    required this.currentEmail,
    required this.currentPhone,
    required this.currentCountry,
    required this.currentState,
    required this.currentCity,
    required this.currentAddress,
    required this.currentOccupation,
    this.currentImage,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  File? _profileImage;

  late TextEditingController _firstNameController;
  late TextEditingController _lastNameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _countryController;
  late TextEditingController _stateController;
  late TextEditingController _cityController;
  late TextEditingController _addressController;
  late TextEditingController _occupationController;

  @override
  void initState() {
    super.initState();
    _profileImage = widget.currentImage;
    
    // Split current name into first and last name
    List<String> nameParts = widget.currentName.split(' ');
    String firstName = nameParts.isNotEmpty ? nameParts[0] : '';
    String lastName = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '';
    
    _firstNameController = TextEditingController(text: firstName);
    _lastNameController = TextEditingController(text: lastName);
    _emailController = TextEditingController(text: widget.currentEmail);
    _phoneController = TextEditingController(text: widget.currentPhone);
    _countryController = TextEditingController(text: widget.currentCountry);
    _stateController = TextEditingController(text: widget.currentState);
    _cityController = TextEditingController(text: widget.currentCity);
    _addressController = TextEditingController(text: widget.currentAddress);
    _occupationController = TextEditingController(
      text: widget.currentOccupation,
    );
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 85,
    );

    if (image != null) {
      setState(() {
        _profileImage = File(image.path);
      });
    }
  }

  Future<Map<String, dynamic>> _updateProfileToDatabase() async {
    final prefs = await SharedPreferences.getInstance();
    final userEmail = prefs.getString('userEmail') ?? '';
    final userData = prefs.getString('userData') ?? '';
    final user = jsonDecode(userData);

    if (userEmail.isEmpty) {
      return {'status': 'error', 'message': 'No user email found'};
    }


    try {
      final uri = Uri.parse('https://v1.paamintl.org/user').replace(
        queryParameters: {
          'endpoint': 'updateprofile',
      'firstname': _firstNameController.text.trim(),
      'lastname': _lastNameController.text.trim(),
      'phone': _phoneController.text.trim(),
      'country': _countryController.text.trim(),
      'state': _stateController.text.trim(),
      'city': _cityController.text.trim(),
      'address': _addressController.text.trim(),
      'occupation': _occupationController.text.trim(),       
       },
      );
      final response = await http.get(
        uri,
        headers: {
          'Authorization': user['apikey'],
        },
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
//       if(responseData['status'] == 'success'){
//  prefs.setString('userData', jsonEncode(responseData['data']));
//       }
        return responseData;
      } else {
        return {
          'status': 'error',
          'message': 'Server error ${response.statusCode}',
        };
      }
    } catch (e) {
      return {'status': 'error', 'message': 'Network error: $e'};
    }
  }

  Future<void> _saveProfileLocally() async {
    final prefs = await SharedPreferences.getInstance();
    final userEmail = prefs.getString('userEmail') ?? '';

    if (_profileImage != null) {
      await prefs.setString(
        '${userEmail}_profile_image_path',
        _profileImage!.path,
      );
    }
  }

  Future<void> _saveProfile() async {
    if (_formKey.currentState!.validate()) {
      try {
        // Save profile locally first
        await _saveProfileLocally();

        // Upload profile picture if changed
        if (_profileImage != null) {
          try {
            await ApiService.uploadProfilePicture(_profileImage!);
          } catch (e) {
            // Ignore upload errors, continue with profile update
          }
        }

        // Try to update profile on server
        final response = await _updateProfileToDatabase();

        if (mounted) {
          if (response['status'] == 'success') {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Profile updated successfully'),
                backgroundColor: primaryColor,
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Profile saved locally. Server update failed. ${response['message']}'),
                backgroundColor: Colors.black54,
              ),
            );
          }
        }
      } catch (e) {
        // Save locally as fallback
        await _saveProfileLocally();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Profile saved locally. Network error occurred.'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }

      if (mounted) {
        Navigator.pop(context, {
          'name': '${_firstNameController.text} ${_lastNameController.text}'.trim(),
          'email': _emailController.text,
          'phone': _phoneController.text,
          'country': _countryController.text,
          'state': _stateController.text,
          'city': _cityController.text,
          'address': _addressController.text,
          'occupation': _occupationController.text,
          'image': _profileImage,
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildTextField(
                _firstNameController,
                "First Name",
                Icons.person_outline,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                _lastNameController,
                "Last Name",
                Icons.person_outline,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                _emailController,
                "Email Address",
                Icons.email_outlined,
                enabled: false,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                _phoneController,
                "Phone Number",
                Icons.phone_outlined,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                _countryController,
                "Country",
                Icons.public_outlined,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                _stateController,
                "State",
                Icons.location_city_outlined,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                _cityController,
                "City",
                Icons.location_on_outlined,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                _addressController,
                "Address",
                Icons.home_outlined,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                _occupationController,
                "Occupation",
                Icons.work_outline,
              ),
              const SizedBox(height: 16),

              // Profile Picture Section
              // GestureDetector(
              //   onTap: _pickImage,
              //   child: Container(
              //     height: 120,
              //     decoration: BoxDecoration(
              //       border: Border.all(color: Colors.grey),
              //       borderRadius: BorderRadius.circular(8),
              //     ),
              //     child: _profileImage != null
              //         ? ClipRRect(
              //             borderRadius: BorderRadius.circular(8),
              //             child: Image.file(_profileImage!, fit: BoxFit.cover),
              //           )
              //         : Column(
              //             mainAxisAlignment: MainAxisAlignment.center,
              //             children: [
              //               Icon(Icons.add_a_photo, size: 40, color: Colors.grey),
              //               Text('Tap to add profile picture', style: TextStyle(color: Colors.grey)),
              //             ],
              //           ),
              //   ),
              // ),
              // const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _saveProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    "Save Changes",
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool enabled = true,
  }) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: const OutlineInputBorder(),
        filled: !enabled,
        fillColor: enabled ? null : Colors.grey[100],
      ),
      validator: enabled
          ? (value) => value == null || value.isEmpty ? "Enter $label" : null
          : null,
    );
  }
}
