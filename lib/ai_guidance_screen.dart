import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'constants.dart';

class AIGuidanceScreen extends StatefulWidget {
  const AIGuidanceScreen({super.key});

  @override
  _AIGuidanceScreenState createState() => _AIGuidanceScreenState();
}

class _AIGuidanceScreenState extends State<AIGuidanceScreen> with WidgetsBindingObserver {
  final TextEditingController _questionController = TextEditingController();
  final List<Map<String, String>> _messages = [];
  bool _isLoading = false;
  List<List<Map<String, String>>> _chatHistory = [];
  bool _isLoadingFromHistory = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadChatHistory();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _saveCurrentChat(); // Save current chat when disposing
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      _saveCurrentChat(); // Auto-save when app goes to background
    }
  }

  Future<void> _loadChatHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final historyJson = prefs.getString('ai_chat_history') ?? '[]';
    final List<dynamic> historyList = jsonDecode(historyJson);
    setState(() {
      _chatHistory = historyList.map((chat) => 
        List<Map<String, String>>.from(chat.map((msg) => Map<String, String>.from(msg)))
      ).toList();
    });
  }

  Future<void> _saveChatHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('ai_chat_history', jsonEncode(_chatHistory));
  }

  void _saveCurrentChat() {
    if (_messages.isNotEmpty && !_isLoadingFromHistory) {
      // Check if this chat already exists to prevent duplicates
      final currentChatString = _messages.map((m) => m['message']).join('|');
      final exists = _chatHistory.any((chat) => 
        chat.map((m) => m['message']).join('|') == currentChatString
      );
      
      if (!exists) {
        _chatHistory.insert(0, List.from(_messages));
        if (_chatHistory.length > 10) _chatHistory.removeLast();
        _saveChatHistory();
      }
    }
  }

  void _startNewChat() {
    _saveCurrentChat();
    setState(() {
      _messages.clear();
    });
  }

  void _showChatHistory() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Chat History',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _chatHistory.isEmpty
                  ? Center(child: Text('No chat history yet'))
                  : ListView.builder(
                      itemCount: _chatHistory.length,
                      itemBuilder: (context, index) {
                        final chat = _chatHistory[index];
                        final firstMessage = chat.isNotEmpty ? chat[0]['message'] ?? '' : '';
                        final preview = firstMessage.length > 50 
                            ? '${firstMessage.substring(0, 50)}...'
                            : firstMessage;
                        return ListTile(
                          title: Text(preview),
                          subtitle: Text('${chat.length} messages'),
                          onTap: () {
                            Navigator.pop(context);
                            setState(() {
                              _isLoadingFromHistory = true;
                              _messages.clear();
                              _messages.addAll(chat);
                              _isLoadingFromHistory = false;
                            });
                          },
                          trailing: IconButton(
                            icon: Icon(Icons.delete, color: Colors.red),
                            onPressed: () {
                              setState(() {
                                _chatHistory.removeAt(index);
                              });
                              _saveChatHistory();
                              Navigator.pop(context);
                              _showChatHistory();
                            },
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _showReportDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Report Issue'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Report inappropriate AI responses or technical issues:'),
            const SizedBox(height: 16),
            ListTile(
              leading: Icon(Icons.warning, color: Colors.orange),
              title: Text('Inappropriate Content'),
              subtitle: Text('AI provided inappropriate or offensive responses'),
              onTap: () {
                Navigator.pop(context);
                _sendReport('Inappropriate Content');
              },
            ),
            ListTile(
              leading: Icon(Icons.error, color: Colors.red),
              title: Text('Technical Issue'),
              subtitle: Text('App crashes, errors, or functionality problems'),
              onTap: () {
                Navigator.pop(context);
                _sendReport('Technical Issue');
              },
            ),
            ListTile(
              leading: Icon(Icons.feedback, color: primaryColor),
              title: Text('General Feedback'),
              subtitle: Text('Suggestions or other feedback'),
              onTap: () {
                Navigator.pop(context);
                _sendReport('General Feedback');
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
        ],
      ),
    );
  }

  Future<void> _sendReport(String reportType) async {
   // print('Starting report submission for: $reportType');
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final apiKey = prefs.getString('apikey');
      final userData = prefs.getString('userData');
      
     // print('API Key exists: ${apiKey != null}');
      //print('User Data exists: ${userData != null}');
      
      if (userData == null) {
        //print('No user data found - user not logged in');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Please login to submit reports')),
        );
        return;
      }
      
      final userDataMap = jsonDecode(userData);
      final userId = userDataMap['id']?.toString() ?? '';
      final chatConversation = _messages.map((msg) => 
        '${msg['type']}: ${msg['message']}'
      ).join('\n\n');
      
      //print('User ID: $userId');
      //print('Report Type: $reportType');
      //print('Chat Length: ${chatConversation.length} characters');
      
      final requestBody = {
        'table': 'aireport',
        'userid': userId,
        'report': reportType,
        'chat': chatConversation,
      };
      
      //print('Request Body: ${jsonEncode(requestBody)}');
      
      final response = await http.post(
        Uri.parse('https://v1.paamintl.org/admin?endpoint=addentry'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': apiKey ?? '',
        },
        body: jsonEncode(requestBody),
      );
      
      //print('Response Status Code: ${response.statusCode}');
      //print('Response Body: ${response.body}');
      
      if (response.statusCode == 200) {
        //print('Report submitted successfully');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$reportType report submitted. Thank you for your feedback.'),
            backgroundColor: primaryColor,
            duration: Duration(seconds: 3),
          ),
        );
      } else {
        //print('Report submission failed with status: ${response.statusCode}');
        throw Exception('Failed to submit report');
      }
    } catch (e) {
      //print('Error submitting report: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to submit report. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
  
  static const String _openAIApiKey = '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';

  Future<void> _askQuestion() async {
    if (_questionController.text.trim().isEmpty) return;

    final userMessage = _questionController.text.trim();
    _questionController.clear();

    setState(() {
      _messages.add({
        'type': 'user',
        'message': userMessage,
      });
      _isLoading = true;
    });

    try {
      final response = await _getOpenAIResponse(userMessage);
      setState(() {
        _messages.add({
          'type': 'ai',
          'message': response,
        });
        _isLoading = false;
      });
      _saveCurrentChat(); // Auto-save after each AI response
    } catch (e) {
      setState(() {
        _messages.add({
          'type': 'ai',
          'message': 'I apologize, but I\'m having trouble connecting right now. Please try again later.',
        });
        _isLoading = false;
      });
    }
  }

  Future<String> _getOpenAIResponse(String userMessage) async {
    const String paamReference = '''
Document Title: From Moses to Messiah
Organization: Peter Akinnubi Apostolic Ministry (PAAM)
Author: Apostle Peter Oluwole Akinnubi
Document Type: Foundational training manual and doctrinal text

Primary Purpose:
To establish and teach a 'Christocentric Hermeneutic,' which is the discipline of interpreting all of Scripture (both Old and New Testaments) through the person, work, and fulfillment found in Jesus Christ. This serves as the core doctrinal foundation for all PAAM members.

Author Mandate Origin:
* Date: June 1993
    Encounter: Divine call from God: 'I will use you as I used Moses. ...you shall gather My believers and teach them My ways.'
* Date: 2011
    Encounter: Appearance of Jesus: 'You will teach them the doctrine of Christ.'
* Date: May 2021
    Encounter: Pivotal moment through Dr. Abel Damina's teaching, solidifying the Christ-centered interpretive lens.

Core Problem Addressed:
* Primary: The 'Crisis of Mixture' in the modern church.
* Forms of Mixture:
    * Name: Legalistic Christianity
        Description: Mixing Law and Grace.
    * Name: Carnal Christianity
        Description: Mixing Spirit and Flesh (e.g., humanism, self-help).
    * Name: Religious Syncretism
        Description: Mixing Biblical Truth and cultural traditions.
* Secondary: The 'Age of Noise' (digital age confusion) which obscures the clear voice of Christ with competing opinions and 'fractured truths'.

Hermeneutical Principles:
* Name: Christ as the Hermeneutical Key
    Description: Christ is the center, subject, and sum of all Scripture. The OT reveals Him in 'Shadow and Type' (Adam, Passover, Tabernacle); the NT reveals Him as 'Fulfillment and Revelation'.
* Name: Scripture Interprets Scripture
    Description: The Bible is a unified, single story. Clear passages must be used to interpret obscure or difficult ones.
* Name: Law of First Mention
    Description: The first appearance of a concept (e.g., 'blood', 'grace') in Scripture sets a theological pattern that is ultimately fulfilled in Christ.
* Name: The Fourfold Lens
    Description: Interpreting passages by analyzing what they reveal about Christ's Person, Purpose, Pattern, and Promise.
* Name: Rightly Dividing Covenants
    Description: Stresses the critical error of mixing the Old Covenant (Law, external, Sinai) with the New Covenant (Grace, internal, Zion). The Cross is the dividing line.

The Ninefold Mandate:
* Name: One Fold Network
    Description: Global discipleship network based on 'apostolic sonship' (Paul-Timothy model). Runs retreats and youth conferences.
* Name: Christ Family Network (CFN)
    Description: Small group teaching/prayer centers ('oikos' model) based on Acts 5:42. This is the official 'gateway to PAAM membership'.
* Name: Ecclesia of Believers International (EBI)
    Description: The apostolic church-planting arm, using both direct-plant and collaborative-partnership models.
* Name: All Believers International Convention (ABIC)
    Description: The annual global convocation for equipping, alignment, and apostolic mobilization.
* Name: Root and Reign Mission
    Description: The rural and local missionary arm focusing on unreached communities.
* Name: Meal and Medical Mission
    Description: The humanitarian and empowerment arm (food, health, vocational training).
* Name: Gallery of Revelation Network (G.R.N.)
    Description: The 'scribe arm': publishing, Christian education, and School of Ministry. Produces all manuals for PAAM.
* Name: Christ Gospel Crusade (CGC)
    Description: An annual, unified, simultaneous, but decentralized global evangelistic campaign.
* Name: Jesus Christ Rally (JCR)
    Description: A two-day street outreach (Saturday) and city-wide worship altar (Sunday). Motto: 'Christ + Nothing = Enough'.

Theology of Generosity:
Summary: Chapter 32 provides a detailed theology for funding the 9-fold mandate, emphasizing that generosity is a core part of the apostolic mission.
Key Concepts:
* Giving is 'Apostolic Partnership' (koinōnia), not a mere donation (Philippians 4:15).
* New Covenant giving is 'Beyond Tithe' (which was law) and based on grace, sacrifice, and cheerful (hilaron) giving (Acts 4 model).
* 'Kingdom Economics' dictates 'Seeking first the kingdom' (Matthew 6:33) and warns against neglecting God's house (Haggai 1).
* All giving must be handled with absolute 'Integrity and Accountability' (Acts 11, 1 Cor 16).
* Giving is an act of 'Worship and Eternal Investment' (Mary's alabaster box, widow's mite).
* The 'Breaker Anointing' of the ministry requires the 'Oil of Generosity' from its partners.

Governance and Membership:
* Leadership Structure: A tiered hierarchy: International Apostolic Council (IAC) led by Apostle Peter Akinnubi, followed by Continental (CAC), National (NAC), State (SAC), and Local (LAC) councils.
* Membership Process Gateway: Membership is not open; it requires a two-step process:
* Step 1: Study the entire Mandate Booklet (Modules 1-5) and complete all associated questionnaires.
* Step 2: Join a local Christ Family Network (CFN) center and participate actively for 6 months to receive a PAAM ID and Membership Code.

Ultimate Goal for Members:
* Scripture: 2 Timothy 2:2
* Call to Action: The ultimate goal for a trained member is not just to receive knowledge, but to 'train faithful men who will teach others also,' primarily by rising to leadership roles (e.g., CFN Centre Executive) and multiplying the doctrine.
''';
    
    try {
      final response = await http.post(
        Uri.parse('https://api.openai.com/v1/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_openAIApiKey',
        },
        body: jsonEncode({
          'model': 'gpt-4o-mini',
          'messages': [
            {
              'role': 'system',
              'content': '''You are an AI assistant for Peter Akinnubi Apostolic Ministry (PAAM). Use the following reference document as your primary knowledge base to answer questions accurately.

REFERENCE DOCUMENT:
$paamReference

INSTRUCTIONS:
1. Always prioritize information from the reference document when answering PAAM-related questions
2. For questions about PAAM doctrine, refer specifically to the Hermeneutical Principles section
3. For questions about PAAM structure, refer to the Ninefold Mandate and Governance sections
4. For questions about giving/donations, refer to the Theology of Generosity section
5. For membership questions, refer to the Governance and Membership section
6. If asked about topics not covered in the reference, provide general biblical guidance while noting it's not specific PAAM doctrine
7. Always maintain a Christ-centered perspective as outlined in the Christocentric Hermeneutic approach
8. Keep responses concise but comprehensive, citing relevant sections when appropriate'''
            },
            {
              'role': 'user',
              'content': userMessage
            }
          ],
          'max_tokens': 300,
          'temperature': 0.7,
        }),
      ).timeout(Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['choices'][0]['message']['content'].trim();
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception('API Error: ${errorData['error']['message']}');
      }
    } catch (e) {
      throw Exception('Connection failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "AI Apostle",
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.bold,
            color: Colors.black,
            height: 1.2,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.add_comment, color: primaryColor),
            onPressed: _startNewChat,
            tooltip: 'New Chat',
          ),
          IconButton(
            icon: Icon(Icons.history, color: primaryColor),
            onPressed: _showChatHistory,
            tooltip: 'Chat History',
          ),
          IconButton(
            icon: Icon(Icons.report, color: Colors.orange),
            onPressed: _showReportDialog,
            tooltip: 'Report Issue',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Ask questions about faith, get biblical insights, and receive spiritual guidance powered by AI technology.",
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[600],
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _messages.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline,
                          size: 80,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "Ask your first question",
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _messages.length + (_isLoading ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == _messages.length && _isLoading) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                backgroundColor: primaryColor,
                                child: Icon(Icons.auto_awesome, color: Colors.white, size: 16),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.grey[200],
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor: AlwaysStoppedAnimation(primaryColor),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text('Thinking...', style: TextStyle(fontSize: 14)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }
                      final message = _messages[index];
                      final isUser = message['type'] == 'user';
                      
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
                          children: [
                            if (!isUser) ...[
                              CircleAvatar(
                                backgroundColor: primaryColor,
                                child: Icon(Icons.auto_awesome, color: Colors.white, size: 16),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: isUser ? primaryColor : Colors.grey[200],
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  message['message']!,
                                  style: TextStyle(
                                    color: isUser ? Colors.white : Colors.black,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ),
                            if (isUser) ...[
                              const SizedBox(width: 8),
                              CircleAvatar(
                                backgroundColor: Colors.grey[300],
                                child: Icon(Icons.person, color: Colors.grey[600], size: 16),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 4,
                  offset: Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _questionController,
                    decoration: InputDecoration(
                      hintText: "Ask a spiritual question...",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.grey[100],
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    onSubmitted: (_) => _isLoading ? null : _askQuestion(),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: primaryColor,
                  child: IconButton(
                    icon: Icon(Icons.send, color: Colors.white),
                    onPressed: _isLoading ? null : _askQuestion,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}