// import 'package:flutter/material.dart';
// import 'constants.dart';

// class GivingScreen extends StatefulWidget {
//   const GivingScreen({super.key});

//   @override
//   State<GivingScreen> createState() => _GivingScreenState();
// }

// class _GivingScreenState extends State<GivingScreen> {
//   List<Donation> donations = [];
//   bool isLoading = true;

//   @override
//   void initState() {
//     super.initState();
//     _loadDonations();
//   }

//   void _loadDonations() async {
//     await Future.delayed(const Duration(seconds: 1));
//     setState(() {
//       donations = [];
//       isLoading = false;
//     });
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Giving'),
//         backgroundColor: primaryColor,
//         foregroundColor: Colors.white,
//       ),
//       body: isLoading
//           ? const Center(child: CircularProgressIndicator())
//           : Column(
//               children: [
//                 _buildGivingHeader(),
//                 Expanded(
//                   child: donations.isEmpty
//                       ? _buildEmptyState()
//                       : _buildDonationsList(),
//                 ),
//               ],
//             ),
//       floatingActionButton: FloatingActionButton.extended(
//         onPressed: _showGiveDialog,
//         backgroundColor: primaryColor,
//         icon: const Icon(Icons.favorite, color: Colors.white),
//         label: const Text('Give Now', style: TextStyle(color: Colors.white)),
//       ),
//     );
//   }

//   Widget _buildGivingHeader() {
//     return Container(
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           colors: [primaryColor, primaryColor.withOpacity(0.8)],
//           begin: Alignment.topLeft,
//           end: Alignment.bottomRight,
//         ),
//       ),
//       child: Column(
//         children: [
//           const Text(
//             'Your Giving Makes a Difference',
//             style: TextStyle(
//               fontSize: 20,
//               fontWeight: FontWeight.bold,
//               color: Colors.white,
//             ),
//           ),
//           const SizedBox(height: 8),
//           Text(
//             'Support the ministry and help spread God\'s love',
//             style: TextStyle(
//               fontSize: 14,
//               color: Colors.white.withOpacity(0.9),
//             ),
//             textAlign: TextAlign.center,
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildEmptyState() {
//     return Center(
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           Icon(
//             Icons.favorite_outline,
//             size: 80,
//             color: Colors.grey[400],
//           ),
//           const SizedBox(height: 16),
//           Text(
//             'No donations yet',
//             style: TextStyle(
//               fontSize: 18,
//               fontWeight: FontWeight.w500,
//               color: Colors.grey[600],
//             ),
//           ),
//           const SizedBox(height: 8),
//           Text(
//             'Your generosity helps support our mission',
//             style: TextStyle(
//               fontSize: 14,
//               color: Colors.grey[500],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildDonationsList() {
//     return ListView.builder(
//       padding: const EdgeInsets.all(16),
//       itemCount: donations.length,
//       itemBuilder: (context, index) {
//         final donation = donations[index];
//         return Card(
//           margin: const EdgeInsets.only(bottom: 12),
//           child: ListTile(
//             leading: CircleAvatar(
//               backgroundColor: primaryColor,
//               child: const Icon(Icons.favorite, color: Colors.white),
//             ),
//             title: Text('${donation.currency} ${donation.amount}'),
//             subtitle: Text(donation.donationType),
//             trailing: Text(
//               _formatDate(donation.donatedAt),
//               style: TextStyle(color: Colors.grey[600], fontSize: 12),
//             ),
//           ),
//         );
//       },
//     );
//   }

//   void _showGiveDialog() {
//     final amountController = TextEditingController();
//     String selectedType = 'one-time';
    
//     showDialog(
//       context: context,
//       builder: (context) => StatefulBuilder(
//         builder: (context, setDialogState) => AlertDialog(
//           title: const Text('Make a Donation'),
//           content: Column(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               TextField(
//                 controller: amountController,
//                 keyboardType: TextInputType.number,
//                 decoration: const InputDecoration(
//                   labelText: 'Amount',
//                   prefixText: '\$ ',
//                   border: OutlineInputBorder(),
//                 ),
//               ),
//               const SizedBox(height: 16),
//               DropdownButtonFormField<String>(
//                 value: selectedType,
//                 decoration: const InputDecoration(
//                   labelText: 'Donation Type',
//                   border: OutlineInputBorder(),
//                 ),
//                 items: const [
//                   DropdownMenuItem(value: 'one-time', child: Text('One-time')),
//                   DropdownMenuItem(value: 'recurring', child: Text('Recurring')),
//                 ],
//                 onChanged: (value) {
//                   setDialogState(() {
//                     selectedType = value!;
//                   });
//                 },
//               ),
//             ],
//           ),
//           actions: [
//             TextButton(
//               onPressed: () => Navigator.pop(context),
//               child: const Text('Cancel'),
//             ),
//             ElevatedButton(
//               onPressed: () {
//                 if (amountController.text.isNotEmpty) {
//                   _processDonation(
//                     double.parse(amountController.text),
//                     selectedType,
//                   );
//                   Navigator.pop(context);
//                 }
//               },
//               style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
//               child: const Text('Donate', style: TextStyle(color: Colors.white)),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   void _processDonation(double amount, String type) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text('Processing \$${amount.toStringAsFixed(2)} donation...'),
//         backgroundColor: primaryColor,
//       ),
//     );
//   }

//   String _formatDate(DateTime date) {
//     return '${date.day}/${date.month}/${date.year}';
//   }
// }

// class Donation {
//   final int donationId;
//   final int? userId;
//   final double amount;
//   final String currency;
//   final String paymentGateway;
//   final String transactionId;
//   final String donationType;
//   final int? campaignId;
//   final DateTime donatedAt;

//   Donation({
//     required this.donationId,
//     this.userId,
//     required this.amount,
//     required this.currency,
//     required this.paymentGateway,
//     required this.transactionId,
//     required this.donationType,
//     this.campaignId,
//     required this.donatedAt,
//   });
// }