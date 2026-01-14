import 'package:flutter/material.dart';
import 'thank_you.dart';
import 'constants.dart';
import 'services/local_storage_service.dart';
import 'services/payment_service.dart';

class GiveScreen extends StatefulWidget {
  const GiveScreen({super.key});

  @override
  _GiveScreenState createState() => _GiveScreenState();
}

class _GiveScreenState extends State<GiveScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String selectedFrequency = '';
  String selectedAmount = '';
  String selectedCampaign = '';
  TextEditingController customAmountController = TextEditingController();
  List<Map<String, dynamic>> donationHistory = [];
  bool isNaira = true;
  
  final List<String> quickAmounts = ['25', '50', '100', '250', '500'];
  final List<String> frequencies = ['Weekly', 'Bi-weekly', 'Monthly', 'Quarterly'];
  
  final List<Campaign> campaigns = [
    Campaign(
      'Clean Water Initiative',
      'Providing clean water access to communities in need',
      75000,
      45000,
      Icons.water_drop,
      Colors.blue,
    ),
    Campaign(
      'Education Support',
      'Supporting education programs for underprivileged children',
      50000,
      32000,
      Icons.school,
      Colors.green,
    ),
    Campaign(
      'Community Building',
      'Building stronger communities through infrastructure',
      100000,
      68000,
      Icons.home_work,
      Colors.orange,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadDonationHistory();
  }

  Future<void> _loadDonationHistory() async {
    final storage = await LocalStorageService.getInstance();
    final history = await storage.getDonationHistory();
    setState(() {
      donationHistory = history;
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    customAmountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text('Give & Support'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(text: 'One-Time'),
            Tab(text: 'Recurring'),
            Tab(text: 'Campaigns'),
            Tab(text: 'History'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Impact Header
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: primaryColor,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: Column(
              children: [
                Text(
                  'Your Impact This Year',
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.white70,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  '₦450,000',
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 15),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildImpactStat('Projects Funded', '3', Icons.construction),
                    _buildImpactStat('Communities', '12', Icons.location_city),
                  ],
                ),
              ],
            ),
          ),
          
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildOneTimeTab(),
                _buildRecurringTab(),
                _buildCampaignsTab(),
                _buildHistoryTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImpactStat(String label, String value, IconData icon) {
    return Column(
      children: [
        Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        SizedBox(height: 5),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.white70,
          ),
        ),
      ],
    );
  }

  Widget _buildOneTimeTab() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Choose Amount',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          SizedBox(height: 15),
          
          // Quick Amount Buttons
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: quickAmounts.map((amount) => _buildAmountButton(amount)).toList(),
          ),
          
          SizedBox(height: 20),
          
          // Custom Amount
          Text(
            'Custom Amount',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          SizedBox(height: 10),
          TextField(
            controller: customAmountController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              prefixText: '₦ ',
              hintText: 'Enter amount',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: primaryColor),
              ),
            ),
            onChanged: (value) {
              setState(() {
                selectedAmount = value;
              });
            },
          ),
          
          SizedBox(height: 30),
          
          // Donation Impact
          // Container(
          //   padding: EdgeInsets.all(20),
          //   decoration: BoxDecoration(
          //     gradient: LinearGradient(
          //       colors: [primaryColor.withOpacity(0.1), Colors.white],
          //       begin: Alignment.topLeft,
          //       end: Alignment.bottomRight,
          //     ),
          //     borderRadius: BorderRadius.circular(15),
          //     border: Border.all(color: primaryColor.withOpacity(0.2)),
          //   ),
          //   child: Column(
          //     crossAxisAlignment: CrossAxisAlignment.start,
          //     children: [
          //       Row(
          //         children: [
          //           Icon(Icons.favorite, color: primaryColor),
          //           SizedBox(width: 10),
          //           Text(
          //             'Your Impact',
          //             style: TextStyle(
          //               fontSize: 18,
          //               fontWeight: FontWeight.bold,
          //               color: Colors.black87,
          //             ),
          //           ),
          //         ],
          //       ),
          //       SizedBox(height: 15),
          //       _buildImpactItem('\$25 can provide clean water for 1 family for a month'),
          //       _buildImpactItem('\$50 can fund educational materials for 5 children'),
          //       _buildImpactItem('\$100 can support a community health program'),
          //     ],
          //   ),
          // ),
          
          // SizedBox(height: 30),
          
          // Donate Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _canDonate() ? () => _processDonation() : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                padding: EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'Donate ${_getSelectedAmount()}',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecurringTab() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Set Up Recurring Donation',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          SizedBox(height: 15),
          
          // Amount Selection
          Text(
            'Monthly Amount',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: quickAmounts.map((amount) => _buildAmountButton(amount)).toList(),
          ),
          
          SizedBox(height: 20),
          
          // Custom Amount
          Text(
            'Custom Amount',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          SizedBox(height: 10),
          TextField(
            controller: customAmountController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              prefixText: '₦ ',
              hintText: 'Enter amount',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: primaryColor),
              ),
            ),
            onChanged: (value) {
              setState(() {
                selectedAmount = value;
              });
            },
          ),
          
          // Frequency Selection (Commented out)
          // Text(
          //   'Frequency',
          //   style: TextStyle(
          //     fontSize: 16,
          //     fontWeight: FontWeight.bold,
          //     color: Colors.black87,
          //   ),
          // ),
          // SizedBox(height: 10),
          // ...frequencies.map((freq) => _buildFrequencyTile(freq)),
          
          SizedBox(height: 30),
          
          // Recurring Benefits
          // Container(
          //   padding: EdgeInsets.all(20),
          //   decoration: BoxDecoration(
          //     color: Colors.white,
          //     borderRadius: BorderRadius.circular(15),
          //     boxShadow: [
          //       BoxShadow(
          //         color: Colors.black.withOpacity(0.05),
          //         blurRadius: 10,
          //         offset: Offset(0, 5),
          //       ),
          //     ],
          //   ),
          //   child: Column(
          //     crossAxisAlignment: CrossAxisAlignment.start,
          //     children: [
          //       Text(
          //         'Benefits of Recurring Giving',
          //         style: TextStyle(
          //           fontSize: 18,
          //           fontWeight: FontWeight.bold,
          //           color: Colors.black87,
          //         ),
          //       ),
          //       SizedBox(height: 15),
          //       _buildBenefitItem(Icons.autorenew, 'Automatic and convenient'),
          //       _buildBenefitItem(Icons.trending_up, 'Maximize your impact over time'),
          //       _buildBenefitItem(Icons.receipt, 'Easy tax reporting'),
          //       _buildBenefitItem(Icons.pause, 'Cancel or modify anytime'),
          //     ],
          //   ),
          // ),
          
          // SizedBox(height: 30),
          
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _canSetupRecurring() ? () => _setupRecurring() : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                padding: EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'Set Up Recurring Donation',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCampaignsTab() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Active Campaigns',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          SizedBox(height: 15),
          
          ...campaigns.map((campaign) => _buildCampaignCard(campaign)),
        ],
      ),
    );
  }

  Widget _buildHistoryTab() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Donation History',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          SizedBox(height: 15),
          
          if (donationHistory.isEmpty)
            Center(
              child: Column(
                children: [
                  SizedBox(height: 50),
                  Icon(Icons.history, size: 64, color: Colors.grey[400]),
                  SizedBox(height: 16),
                  Text(
                    'No donations yet',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey[600],
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Your donation history will appear here',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[500],
                    ),
                  ),
                ],
              ),
            )
          else
            ...donationHistory.map((donation) => _buildDonationHistoryCard(donation)),
        ],
      ),
    );
  }

  Widget _buildDonationHistoryCard(Map<String, dynamic> donation) {
    final date = DateTime.parse(donation['date']);
    final formattedDate = '${date.day}/${date.month}/${date.year}';
    
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ThankYouScreen(
              amount: donation['amount'].toString(),
              currency: 'USD',
              symbol: '\$',
            ),
          ),
        );
      },
      child: Container(
        margin: EdgeInsets.only(bottom: 15),
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: primaryColor.withOpacity(0.2)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.favorite, color: primaryColor, size: 20),
            ),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    donation['type'],
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    formattedDate,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '₦${(donation['amount'] * 750).toStringAsFixed(0)}',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'View Receipt',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[500],
                  ),
                ),
              ],
            ),
            SizedBox(width: 8),
            Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey[400]),
          ],
        ),
      ),
    );
  }

  Widget _buildAmountButton(String amount) {
    bool isSelected = selectedAmount == amount;
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedAmount = amount;
          customAmountController.text = amount;
        });
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? primaryColor : Colors.white,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(
            color: isSelected ? primaryColor : Colors.grey[300]!,
          ),
          boxShadow: isSelected ? [
            BoxShadow(
              color: primaryColor.withOpacity(0.3),
              blurRadius: 8,
              offset: Offset(0, 4),
            ),
          ] : null,
        ),
        child: Text(
          '${isNaira ? '₦' : '\$'}$amount',
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.black87,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }


  Widget _buildCampaignCard(Campaign campaign) {
    double progress = campaign.raised / campaign.goal;
    return Container(
      margin: EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: campaign.color.withOpacity(0.1),
              borderRadius: BorderRadius.vertical(top: Radius.circular(15)),
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: campaign.color.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(campaign.icon, color: campaign.color, size: 24),
                ),
                SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        campaign.title,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        campaign.description,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '₦${(campaign.raised * 750).toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: campaign.color,
                      ),
                    ),
                    Text(
                      'Goal: ₦${(campaign.goal * 750).toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 10),
                LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.grey[200],
                  valueColor: AlwaysStoppedAnimation<Color>(campaign.color),
                  minHeight: 8,
                ),
                SizedBox(height: 10),
                Text(
                  '${(progress * 100).toInt()}% funded',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
                SizedBox(height: 15),
                ElevatedButton(
                  onPressed: () => _donateToCampaign(campaign),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: campaign.color,
                    minimumSize: Size(double.infinity, 45),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    'Support This Campaign',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Widget _buildImpactItem(String text) {
  //   return Padding(
  //     padding: EdgeInsets.only(bottom: 8),
  //     child: Row(
  //       crossAxisAlignment: CrossAxisAlignment.start,
  //       children: [
  //         Container(
  //           margin: EdgeInsets.only(top: 6),
  //           width: 6,
  //           height: 6,
  //           decoration: BoxDecoration(
  //             color: primaryColor,
  //             shape: BoxShape.circle,
  //           ),
  //         ),
  //         SizedBox(width: 10),
  //         Expanded(
  //           child: Text(
  //             text,
  //             style: TextStyle(
  //               fontSize: 14,
  //               color: Colors.grey[700],
  //             ),
  //           ),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  // Widget _buildBenefitItem(IconData icon, String text) {
  //   return Padding(
  //     padding: EdgeInsets.only(bottom: 12),
  //     child: Row(
  //       children: [
  //         Icon(icon, color: primaryColor, size: 20),
  //         SizedBox(width: 12),
  //         Expanded(
  //           child: Text(
  //             text,
  //             style: TextStyle(
  //               fontSize: 14,
  //               color: Colors.grey[700],
  //             ),
  //           ),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  bool _canDonate() {
    return selectedAmount.isNotEmpty || customAmountController.text.isNotEmpty;
  }

  bool _canSetupRecurring() {
    return selectedAmount.isNotEmpty || customAmountController.text.isNotEmpty;
  }

  String _getSelectedAmount() {
    if (customAmountController.text.isNotEmpty) {
      return '${isNaira ? '₦' : '\$'}${customAmountController.text}';
    } else if (selectedAmount.isNotEmpty) {
      return '${isNaira ? '₦' : '\$'}$selectedAmount';
    }
    return '';
  }

  void _processDonation() async {
    String amount = customAmountController.text.isNotEmpty 
        ? customAmountController.text 
        : selectedAmount;
    
    if (amount.isEmpty) return;
    
    // Show payment method selection
    _showPaymentMethodDialog(double.parse(amount), 'One-Time');
  }

  void _showPaymentMethodDialog(double amount, String type) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
        ),
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              width: 50,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            SizedBox(height: 20),
            
            // Title and amount
            Column(
              children: [
                Text(
                  'Choose Payment Method',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                SizedBox(height: 8),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Amount: ₦${amount.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: primaryColor,
                    ),
                  ),
                ),
              ],
            ),
            
            SizedBox(height: 30),
            
            // Payment methods
            ...PaymentService.getAvailablePaymentMethods('US').map(
              (method) => Container(
                margin: EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[200]!),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: ListTile(
                  contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  leading: Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      PaymentService.getPaymentMethodIcon(method),
                      color: primaryColor,
                      size: 24,
                    ),
                  ),
                  title: Text(
                    PaymentService.getPaymentMethodName(method),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  subtitle: Text(
                    _getPaymentMethodDescription(method),
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                  trailing: Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                    color: Colors.grey[400],
                  ),
                  onTap: () async {
                    Navigator.pop(context);
                    await _processPayment(amount, type, method);
                  },
                ),
              ),
            ),
            
            SizedBox(height: 20),
            
            // Security note
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.security,
                    color: Colors.green,
                    size: 20,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Your payment is secured with 256-bit SSL encryption',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.green[700],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  String _getPaymentMethodDescription(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.stripe:
        return 'Visa, Mastercard, American Express';
      case PaymentMethod.paypal:
        return 'Pay with your PayPal account';
      case PaymentMethod.flutterwave:
        return 'Bank transfer, mobile money, cards';
      case PaymentMethod.razorpay:
        return 'UPI, cards, net banking, wallets';
    }
  }

  Future<void> _processPayment(double amount, String type, PaymentMethod method) async {
    // Show loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Center(
        child: CircularProgressIndicator(color: primaryColor),
      ),
    );

    try {
      final result = await PaymentService.processDonation(
        context: context,
        amount: amount,
        currency: isNaira ? 'NGN' : 'USD',
        paymentMethod: method,
        donorEmail: 'user@example.com', // Get from user profile
      );

      Navigator.pop(context); // Close loading

      if (result['success'] == true) {
        // Save successful donation to local storage
        final storage = await LocalStorageService.getInstance();
        await storage.saveDonation({
          'amount': amount,
          'type': type,
          'date': DateTime.now().toIso8601String(),
          'payment_method': method.name,
          'status': 'completed',
        });
        
        _loadDonationHistory();
        
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ThankYouScreen(
              amount: amount.toString(),
              currency: isNaira ? 'NGN' : 'USD',
              symbol: isNaira ? '₦' : '\$',
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Payment failed'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      Navigator.pop(context); // Close loading
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Payment error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _setupRecurring() async {
    String amount = customAmountController.text.isNotEmpty 
        ? customAmountController.text 
        : selectedAmount;
    
    if (amount.isEmpty) return;
    
    _showPaymentMethodDialog(double.parse(amount), 'Recurring');
  }

  void _donateToCampaign(Campaign campaign) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: EdgeInsets.all(20),
        height: MediaQuery.of(context).size.height * 0.6,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 50,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            SizedBox(height: 20),
            Text(
              'Support ${campaign.title}',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 20),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: quickAmounts.map((amount) => _buildAmountButton(amount)).toList(),
            ),
            Spacer(),
            ElevatedButton(
              onPressed: selectedAmount.isNotEmpty ? () {
                Navigator.pop(context);
                _processDonation();
              } : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: campaign.color,
                minimumSize: Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'Donate ${_getSelectedAmount()}',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class Campaign {
  final String title;
  final String description;
  final double goal;
  final double raised;
  final IconData icon;
  final Color color;

  Campaign(this.title, this.description, this.goal, this.raised, this.icon, this.color);
}
