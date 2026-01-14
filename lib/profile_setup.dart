import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:country_code_picker/country_code_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:developer' as developer;
import 'constants.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  _ProfileSetupScreenState createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _occupationController = TextEditingController();

  String? _selectedCountry;
  String? _selectedState;
  List<String> _states = [];
  bool _isLoading = false;

  final Map<String, List<String>> _countryStates = {
    'Nigeria': [
      'Abia',
      'Adamawa',
      'Akwa Ibom',
      'Anambra',
      'Bauchi',
      'Bayelsa',
      'Benue',
      'Borno',
      'Cross River',
      'Delta',
      'Ebonyi',
      'Edo',
      'Ekiti',
      'Enugu',
      'FCT',
      'Gombe',
      'Imo',
      'Jigawa',
      'Kaduna',
      'Kano',
      'Katsina',
      'Kebbi',
      'Kogi',
      'Kwara',
      'Lagos',
      'Nasarawa',
      'Niger',
      'Ogun',
      'Ondo',
      'Osun',
      'Oyo',
      'Plateau',
      'Rivers',
      'Sokoto',
      'Taraba',
      'Yobe',
      'Zamfara',
    ],
    'United States': [
      'Alabama',
      'Alaska',
      'Arizona',
      'Arkansas',
      'California',
      'Colorado',
      'Connecticut',
      'Delaware',
      'Florida',
      'Georgia',
      'Hawaii',
      'Idaho',
      'Illinois',
      'Indiana',
      'Iowa',
      'Kansas',
      'Kentucky',
      'Louisiana',
      'Maine',
      'Maryland',
      'Massachusetts',
      'Michigan',
      'Minnesota',
      'Mississippi',
      'Missouri',
      'Montana',
      'Nebraska',
      'Nevada',
      'New Hampshire',
      'New Jersey',
      'New Mexico',
      'New York',
      'North Carolina',
      'North Dakota',
      'Ohio',
      'Oklahoma',
      'Oregon',
      'Pennsylvania',
      'Rhode Island',
      'South Carolina',
      'South Dakota',
      'Tennessee',
      'Texas',
      'Utah',
      'Vermont',
      'Virginia',
      'Washington',
      'West Virginia',
      'Wisconsin',
      'Wyoming',
    ],
    'United Kingdom': ['England', 'Scotland', 'Wales', 'Northern Ireland'],
    'Canada': [
      'Alberta',
      'British Columbia',
      'Manitoba',
      'New Brunswick',
      'Newfoundland and Labrador',
      'Northwest Territories',
      'Nova Scotia',
      'Nunavut',
      'Ontario',
      'Prince Edward Island',
      'Quebec',
      'Saskatchewan',
      'Yukon',
    ],
    'Ghana': [
      'Ashanti',
      'Brong-Ahafo',
      'Central',
      'Eastern',
      'Greater Accra',
      'Northern',
      'Upper East',
      'Upper West',
      'Volta',
      'Western',
    ],
    'South Africa': [
      'Eastern Cape',
      'Free State',
      'Gauteng',
      'KwaZulu-Natal',
      'Limpopo',
      'Mpumalanga',
      'Northern Cape',
      'North West',
      'Western Cape',
    ],
    'Kenya': [
      'Central',
      'Coast',
      'Eastern',
      'Nairobi',
      'North Eastern',
      'Nyanza',
      'Rift Valley',
      'Western',
    ],
    'Australia': [
      'New South Wales',
      'Queensland',
      'South Australia',
      'Tasmania',
      'Victoria',
      'Western Australia',
      'Australian Capital Territory',
      'Northern Territory',
    ],
    'India': [
      'Andhra Pradesh',
      'Arunachal Pradesh',
      'Assam',
      'Bihar',
      'Chhattisgarh',
      'Goa',
      'Gujarat',
      'Haryana',
      'Himachal Pradesh',
      'Jharkhand',
      'Karnataka',
      'Kerala',
      'Madhya Pradesh',
      'Maharashtra',
      'Manipur',
      'Meghalaya',
      'Mizoram',
      'Nagaland',
      'Odisha',
      'Punjab',
      'Rajasthan',
      'Sikkim',
      'Tamil Nadu',
      'Telangana',
      'Tripura',
      'Uttar Pradesh',
      'Uttarakhand',
      'West Bengal',
      'Delhi',
    ],
  };

  @override
  void initState() {
    super.initState();
    _updateStates();
  }

  void _updateStates() {
    setState(() {
      _states = _countryStates[_selectedCountry ?? ''] ?? [];
      _selectedState = null;
    });
  }

  Future<void> _completeProfile() async {
    //print('=== PROFILE SETUP: Starting profile completion ===');

    final city = _cityController.text.trim();
    final address = _addressController.text.trim();
    final occupation = _occupationController.text.trim();


    if (_selectedCountry == null ||
        _selectedState == null ||
        city.isEmpty ||
        address.isEmpty ||
        occupation.isEmpty) {
      //print('ERROR: Missing required fields');
      _showMessage('Please fill all fields');
      return;
    }

    setState(() => _isLoading = true);
    _showMessage('Saving profile...');

    try {
      //print('Attempting to save profile to database...');
      final saveSuccess = await _saveProfileToDatabase();

      if (saveSuccess) {
       // print('Database save successful');
        _showMessage('Profile saved successfully!');

        //print('Marking profile as completed locally...');
        await _markProfileAsCompleted();
        //print('Local profile completion marked');

       // print('Navigating to home screen...');
        Navigator.pushReplacementNamed(context, '/home');
      } else {
        //print('Database save failed - not navigating');
        _showMessage('Failed to save profile to database. Please try again.');
      }
    } catch (e) {
     // print('ERROR in _completeProfile: $e');
      _showMessage('Error saving profile data');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<bool> _saveProfileToDatabase() async {
   // print('=== PROFILE SETUP API DEBUG ===');
    final prefs = await SharedPreferences.getInstance();
    final userEmail = prefs.getString('userEmail') ?? '';
    final apiKey = prefs.getString('apikey');
    final userData = prefs.getString('userData') ?? '';
    
    // print('UserEmail: $userEmail');
    // print('ApiKey exists: ${apiKey != null}');
    // print('UserData exists: ${userData.isNotEmpty}');
    
    if (userEmail.isEmpty || apiKey == null || userData.isEmpty) {
      //print('ERROR: Missing credentials');
      _showMessage('Missing user credentials. Please login again.');
      return false;
    }

    final userDataArr = jsonDecode(userData);
    final pubKey = userDataArr['pubkey'];
   // print('PubKey: $pubKey');

    final requestBody = {
      'pubkey': pubKey,
      'country': _selectedCountry ?? '',
      'state': _selectedState ?? '',
      'city': _cityController.text.trim(),
      'address': _addressController.text.trim(),
      'occupation': _occupationController.text.trim(),
      'progress': 2
    };

    // print('Request URL: https://v1.paamintl.org/user?endpoint=updateprofile');
    // print('Request Headers: {Content-Type: application/json, Authorization: $apiKey}');
    // print('Request Body: ${jsonEncode(requestBody)}');

    try {
      final uri = Uri.parse('https://v1.paamintl.org/user').replace(
        queryParameters: {
          'endpoint': 'updateuserprofile',
          'country': _selectedCountry ?? '',
          'state': _selectedState ?? '',
          'city': _cityController.text.trim(),
          'address': _addressController.text.trim(),
          'occupation': _occupationController.text.trim(),
          'progress': '2',
        },
      );
      
      final response = await http.get(
        uri,
        headers: {
          'Authorization': apiKey,
        },
      ).timeout(Duration(seconds: 15));

      // print('Response Status Code: ${response.statusCode}');
      // print('Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
       // print('Parsed Response Data: $responseData');
        if (responseData['status'] == 'success') {
          //print('SUCCESS: Profile updated successfully');
          final prefs = await SharedPreferences.getInstance();
           await prefs.setInt('regStatus', responseData['data']['progress'] ?? 1);
          await prefs.setString('userData', jsonEncode(responseData['data']));
          return true;
        } else {
          //print('ERROR: Server returned error - ${responseData['message']}');
          _showMessage(responseData['message'] ?? 'Server error occurred');
          return false;
        }
      } else {
        //print('ERROR: HTTP ${response.statusCode} - ${response.body}');
        _showMessage('Network error: ${response.statusCode}');
        return false;
      }
    } catch (e) {
     // print('EXCEPTION: $e');
      _showMessage('Connection failed. Check your internet.');
      return false;
    }
  }

  Future<void> _markProfileAsCompleted() async {
    developer.log('=== MARKING PROFILE AS COMPLETED ===');

    final prefs = await SharedPreferences.getInstance();
    final userEmail = prefs.getString('userEmail') ?? '';
    final userName = prefs.getString('userName') ?? '';

    // Save profile completion flag with user-specific key
    final profileCompletedResult = await prefs.setBool(
      '${userEmail}_profile_completed',
      true,
    );
    developer.log('Set profile_completed to true: $profileCompletedResult');

    // Save profile data locally with user-specific keys
    final nameResult = await prefs.setString('${userEmail}_name', userName);
    final phoneResult = await prefs.setString(
      '${userEmail}_phone',
      prefs.getString('userPhone') ?? '',
    );
    final countryResult = await prefs.setString(
      '${userEmail}_country',
      _selectedCountry ?? '',
    );
    final stateResult = await prefs.setString(
      '${userEmail}_state',
      _selectedState ?? '',
    );
    final cityResult = await prefs.setString(
      '${userEmail}_city',
      _cityController.text.trim(),
    );
    final addressResult = await prefs.setString(
      '${userEmail}_address',
      _addressController.text.trim(),
    );
    final occupationResult = await prefs.setString(
      '${userEmail}_occupation',
      _occupationController.text.trim(),
    );

    developer.log('Local storage results:');
    developer.log('Phone saved: $phoneResult');
    developer.log('Country saved: $countryResult');
    developer.log('State saved: $stateResult');
    developer.log('City saved: $cityResult');
    developer.log('Address saved: $addressResult');
    developer.log('Occupation saved: $occupationResult');

    // Verify the data was saved
    final savedProfileCompleted = prefs.getBool('profile_completed');
    final savedCountry = prefs.getString('country');
    final savedState = prefs.getString('state');
    final savedCity = prefs.getString('city');
    final savedAddress = prefs.getString('address');
    final savedOccupation = prefs.getString('occupation');

    developer.log('=== VERIFICATION OF SAVED DATA ===');
    developer.log('Saved profile_completed: $savedProfileCompleted');
    developer.log('Saved country: $savedCountry');
    developer.log('Saved state: $savedState');
    developer.log('Saved city: $savedCity');
    developer.log('Saved address: $savedAddress');
    developer.log('Saved occupation: $savedOccupation');
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: primaryColor,
        title: const Text(
          'Complete Profile',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pushReplacementNamed(context, '/login'),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Complete Your Profile',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'All fields are required to complete your profile.',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 30),

              _buildCountryPicker(),
              const SizedBox(height: 16),

              _buildStateDropdown(),
              const SizedBox(height: 16),

              _buildTextField(
                controller: _cityController,
                label: 'City *',
                hint: 'Enter your city',
              ),
              const SizedBox(height: 16),

              _buildTextField(
                controller: _addressController,
                label: 'Address *',
                hint: 'Enter your address',
              ),
              const SizedBox(height: 16),

              _buildTextField(
                controller: _occupationController,
                label: 'Occupation *',
                hint: 'Enter your occupation',
              ),
              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _completeProfile,
                  style: primaryButtonStyle.copyWith(
                    minimumSize: const WidgetStatePropertyAll(
                      Size(double.infinity, 55),
                    ),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          'Complete Profile',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCountryPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Country *',
          style: TextStyle(fontSize: 16, color: Colors.grey[700]),
        ),
        const SizedBox(height: 8),
        Container(
          height: 56,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey),
            borderRadius: BorderRadius.circular(4),
          ),
          child: CountryCodePicker(
            onChanged: (country) {
              setState(() {
                _selectedCountry = country.name;
                _updateStates();
              });
            },
            initialSelection: null,
            showCountryOnly: true,
            showOnlyCountryWhenClosed: true,
            alignLeft: false,
            textStyle: TextStyle(
              color: _selectedCountry == null ? Colors.grey[600] : Colors.black,
            ),
            builder: (country) {
              return Row(
                children: [
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _selectedCountry ?? 'Select Country',
                      style: TextStyle(
                        color: _selectedCountry == null
                            ? Colors.grey[600]
                            : Colors.black,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  const Icon(Icons.arrow_drop_down),
                  const SizedBox(width: 8),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildStateDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'State *',
          style: TextStyle(fontSize: 16, color: Colors.grey[700]),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _selectedState,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: 'Select your state',
          ),
          items: _states.map((String state) {
            return DropdownMenuItem<String>(value: state, child: Text(state));
          }).toList(),
          onChanged: (String? newValue) {
            setState(() {
              _selectedState = newValue;
            });
          },
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
  }) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
      ),
    );
  }
}
