import 'package:flutter/material.dart';
import 'dart:math';
import '../models/voter_model.dart';
import '../services/pdf_service.dart';
import '../services/groq_service.dart';
import '../services/pdf_text_service.dart';
import '../services/firestore_voter_service.dart';

class VoterSelfCheckScreen extends StatefulWidget {
  const VoterSelfCheckScreen({super.key});

  @override
  State<VoterSelfCheckScreen> createState() => _VoterSelfCheckScreenState();
}

class _VoterSelfCheckScreenState extends State<VoterSelfCheckScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _voterIdController = TextEditingController();
  final _captchaController = TextEditingController();

  String? _selectedState;
  String _captchaText = '';
  bool _isSearching = false;
  bool _hasSearched = false;
  Voter? _foundVoter;
  bool _isVerified = false;
  String _verificationMessage = '';
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  // List of Indian states
  final List<String> _indianStates = [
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
    'Andaman and Nicobar Islands',
    'Chandigarh',
    'Dadra and Nagar Haveli and Daman and Diu',
    'Delhi',
    'Jammu and Kashmir',
    'Ladakh',
    'Lakshadweep',
    'Puducherry',
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeIn,
    );
    _animationController.forward();
    _generateCaptcha();
  }

  void _generateCaptcha() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random();
    setState(() {
      _captchaText = String.fromCharCodes(
        Iterable.generate(
          6,
          (_) => chars.codeUnitAt(random.nextInt(chars.length)),
        ),
      );
    });
  }

  Future<void> _searchVoterDetails() async {
  if (!_formKey.currentState!.validate()) {
    return;
  }

  // Validate captcha
  if (_captchaController.text.trim().toUpperCase() != _captchaText) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Invalid CAPTCHA. Please try again.'),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 2),
      ),
    );
    _generateCaptcha();
    _captchaController.clear();
    return;
  }

  setState(() {
    _isSearching = true;
    _hasSearched = false;
    _foundVoter = null;
    _isVerified = false;
    _verificationMessage = '';
  });

  try {
    final voterId = _voterIdController.text.trim();
    final state = _selectedState!;

    // Show PDF extraction message
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Text('Extracting PDF text... (runs once per session)'),
              ),
            ],
          ),
          duration: Duration(seconds: 3),
          backgroundColor: Color(0xFF1565C0),
        ),
      );
    }

    // Extract text from PDF (this is cached after first run)
    final pdfText = await PdfOcrService.extractTextFromAssets();

    if (pdfText.isEmpty) {
      throw Exception('Failed to extract text from PDF');
    }

    print('PDF text extracted: ${pdfText.length} characters');

    // Show AI verification message
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
              SizedBox(width: 12),
              Text('Smart AI search in progress...'),
            ],
          ),
          duration: Duration(seconds: 3),
          backgroundColor: Color(0xFF1565C0),
        ),
      );
    }

    // Use HYBRID approach (regex + AI) - FASTEST method
    final result = await GroqService.verifyVoterHybrid(
      voterId: voterId,
      state: state,
      pdfText: pdfText,
    );

    setState(() {
      _hasSearched = true;
      _isVerified = result['verified'] ?? false;
      _verificationMessage = result['message'] ?? '';

      if (_isVerified && result['voterData'] != null) {
        final voterData = result['voterData'];
        _foundVoter = Voter(
          voterId: voterData['voterId'],
          name: voterData['name'] ?? 'Unknown',
          guardianName: voterData['guardianName'],
          relation: voterData['relation'],
          age: voterData['age'],
          gender: voterData['gender'],
          houseNumber: voterData['houseNumber'],
          constituencyNo: voterData['constituencyNo'],
          constituencyName: voterData['constituencyName'],
          sectionNo: voterData['sectionNo'],
          serialNo: voterData['serialNo'],
        );

        // Store verified voter in Firestore
        FirestoreVoterService.storeVerifiedVoter(_foundVoter!);
      }
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isVerified 
                ? '✓ Verified Successfully!' 
                : '✗ Not Found in PDF'
          ),
          backgroundColor: _isVerified ? Colors.green : Colors.orange,
          duration: const Duration(seconds: 2),
        ),
      );
    }

    _generateCaptcha();
    _captchaController.clear();
  } catch (e) {
    print('Error searching voter: $e');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
    }
    _generateCaptcha();
    _captchaController.clear();
  } finally {
    setState(() {
      _isSearching = false;
    });
  }
}
  Future<void> _generatePDF() async {
    if (_foundVoter == null) return;

    try {
      setState(() {
        _isSearching = true;
      });

      await PdfService.generateAndPreviewVerificationPdf(_foundVoter!, context);
    } catch (e) {
      print('Error generating PDF: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error generating PDF: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() {
        _isSearching = false;
      });
    }
  }

  @override
  void dispose() {
    _voterIdController.dispose();
    _captchaController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFFFF8E7), Color(0xFFFFF0E0)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 180,
              floating: false,
              pinned: true,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
              flexibleSpace: FlexibleSpaceBar(
                title: const Text(
                  'Voter Self Check',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFFAA0000),
                        Color(0xFFFFD700),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        right: -50,
                        top: 20,
                        child: Container(
                          width: 200,
                          height: 200,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.1),
                          ),
                        ),
                      ),
                      Positioned(
                        left: -30,
                        bottom: -30,
                        child: Container(
                          width: 150,
                          height: 150,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.1),
                          ),
                        ),
                      ),
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 40),
                          child: Icon(
                            Icons.how_to_reg_rounded,
                            size: 64,
                            color: Colors.white.withOpacity(0.3),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // AI-Powered Info Card
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                const Color(0xFF1565C0).withOpacity(0.1),
                                const Color(0xFF42A5F5).withOpacity(0.05),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: const Color(0xFF1565C0).withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1565C0),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.psychology_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'AI-Powered PDF Verification',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: const Color(0xFF1565C0).withOpacity(0.9),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Using Llama 3 AI to verify your details directly from voter list PDF',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: const Color(0xFF1565C0).withOpacity(0.7),
                                        height: 1.3,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                         // ===== ADD THIS TEST BUTTON HERE =====
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.orange.shade300,
                            width: 2,
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Icon(Icons.bug_report, color: Colors.orange.shade700),
                                const SizedBox(width: 8),
                                Text(
                                  'DEBUG MODE',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.orange.shade700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton.icon(
                              onPressed: _isSearching ? null : () async {
                                setState(() {
                                  _isSearching = true;
                                });
                                
                                try {
                                  print('========== STARTING PDF EXTRACTION TEST ==========');
                                final text = await PdfOcrService.extractTextFromAssets();
                                  print('=== FULL EXTRACTED TEXT ===');
                                  print(text);
                                  print('=== END OF EXTRACTED TEXT ===');
                                  print('Total Length: ${text.length} characters');
                                  print('Number of lines: ${text.split('\n').length}');
                                  
                                  // Show first 500 characters in a dialog
                                  if (mounted) {
                                    showDialog(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: const Text('PDF Extraction Result'),
                                        content: SingleChildScrollView(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                'Total Length: ${text.length} chars',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.green,
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              Text(
                                                'Lines: ${text.split('\n').length}',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.blue,
                                                ),
                                              ),
                                              const SizedBox(height: 16),
                                              const Text(
                                                'First 500 characters:',
                                                style: TextStyle(fontWeight: FontWeight.bold),
                                              ),
                                              const SizedBox(height: 8),
                                              Container(
                                                padding: const EdgeInsets.all(12),
                                                decoration: BoxDecoration(
                                                  color: Colors.grey.shade100,
                                                  borderRadius: BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  text.substring(0, text.length < 500 ? text.length : 500),
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    fontFamily: 'monospace',
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(context),
                                            child: const Text('Close'),
                                          ),
                                        ],
                                      ),
                                    );
                                  }
                                  
                                  // Also show success snackbar
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Extracted ${text.length} characters. Check console for full text.',
                                        ),
                                        backgroundColor: text.length > 1000 
                                            ? Colors.green 
                                            : Colors.orange,
                                        duration: const Duration(seconds: 3),
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  print('========== PDF EXTRACTION ERROR ==========');
                                  print('Error: $e');
                                  print('Stack trace:');
                                  print(StackTrace.current);
                                  
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Error: ${e.toString()}'),
                                        backgroundColor: Colors.red,
                                        duration: const Duration(seconds: 4),
                                      ),
                                    );
                                  }
                                } finally {
                                  setState(() {
                                    _isSearching = false;
                                  });
                                }
                              },
                              icon: _isSearching 
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.science),
                              label: Text(_isSearching ? 'Testing...' : 'Test PDF Extraction'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.orange.shade600,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 12,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'This will extract text from PDF and show results',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.orange.shade700,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                      // ===== END OF TEST BUTTON =====

                        // Voter ID Card
                        _buildModernCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionHeader(
                                'Voter ID',
                                Icons.credit_card_rounded,
                                const Color(0xFF1565C0),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _voterIdController,
                                decoration: InputDecoration(
                                  hintText: 'Enter your Voter ID number',
                                  hintStyle: TextStyle(color: Colors.grey.shade400),
                                  prefixIcon: Icon(
                                    Icons.badge_rounded,
                                    color: Colors.grey.shade400,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: BorderSide(color: Colors.grey.shade300),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: BorderSide(color: Colors.grey.shade300),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: const BorderSide(
                                        color: Color(0xFF1565C0), width: 2),
                                  ),
                                  filled: true,
                                  fillColor: Colors.white,
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 16),
                                ),
                                style: const TextStyle(fontSize: 15),
                                keyboardType: TextInputType.text,
                                textCapitalization: TextCapitalization.characters,
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Please enter your Voter ID';
                                  }
                                  if (value.trim().length < 5) {
                                    return 'Please enter a valid Voter ID';
                                  }
                                  return null;
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // State Dropdown Card
                        _buildModernCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionHeader(
                                'State',
                                Icons.location_on_rounded,
                                const Color(0xFF1565C0),
                              ),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<String>(
                                value: _selectedState,
                                decoration: InputDecoration(
                                  hintText: 'Select your state',
                                  hintStyle: TextStyle(color: Colors.grey.shade400),
                                  prefixIcon: Icon(
                                    Icons.map_rounded,
                                    color: Colors.grey.shade400,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: BorderSide(color: Colors.grey.shade300),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: BorderSide(color: Colors.grey.shade300),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: const BorderSide(
                                        color: Color(0xFF1565C0), width: 2),
                                  ),
                                  filled: true,
                                  fillColor: Colors.white,
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 16),
                                ),
                                style: const TextStyle(fontSize: 15, color: Color(0xFF1A1A1A)),
                                items: _indianStates.map((String state) {
                                  return DropdownMenuItem<String>(
                                    value: state,
                                    child: Text(state),
                                  );
                                }).toList(),
                                onChanged: (String? newValue) {
                                  setState(() {
                                    _selectedState = newValue;
                                  });
                                },
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Please select your state';
                                  }
                                  return null;
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // CAPTCHA Card
                        _buildModernCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionHeader(
                                'Security Verification',
                                Icons.security_rounded,
                                const Color(0xFF1565C0),
                              ),
                              const SizedBox(height: 16),
                              
                              // CAPTCHA Display
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade200,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.grey.shade400,
                                    width: 2,
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        _captchaText,
                                        style: TextStyle(
                                          fontSize: 28,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 8,
                                          color: Colors.grey.shade800,
                                          fontFamily: 'monospace',
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                    IconButton(
                                      icon: Icon(
                                        Icons.refresh_rounded,
                                        color: const Color(0xFF1565C0),
                                        size: 28,
                                      ),
                                      onPressed: _generateCaptcha,
                                      tooltip: 'Refresh CAPTCHA',
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              
                              // CAPTCHA Input
                              TextFormField(
                                controller: _captchaController,
                                decoration: InputDecoration(
                                  hintText: 'Enter the text shown above',
                                  hintStyle: TextStyle(color: Colors.grey.shade400),
                                  prefixIcon: Icon(
                                    Icons.vpn_key_rounded,
                                    color: Colors.grey.shade400,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: BorderSide(color: Colors.grey.shade300),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: BorderSide(color: Colors.grey.shade300),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: const BorderSide(
                                        color: Color(0xFF1565C0), width: 2),
                                  ),
                                  filled: true,
                                  fillColor: Colors.white,
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 16),
                                ),
                                style: const TextStyle(fontSize: 15),
                                textCapitalization: TextCapitalization.characters,
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Please enter the CAPTCHA';
                                  }
                                  return null;
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 30),

                        // Search Button with AI Icon
                        Container(
                          height: 58,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: _isSearching
                                  ? [
                                      Colors.grey.shade400,
                                      Colors.grey.shade500
                                    ]
                                  : [
                                      const Color(0xFF1565C0),
                                      const Color(0xFF42A5F5)
                                    ],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: _isSearching
                                ? null
                                : [
                                    BoxShadow(
                                      color: const Color(0xFF1565C0)
                                          .withOpacity(0.4),
                                      blurRadius: 16,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                          ),
                          child: ElevatedButton(
                            onPressed: _isSearching ? null : _searchVoterDetails,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                            child: _isSearching
                                ? const SizedBox(
                                    height: 24,
                                    width: 24,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 3,
                                    ),
                                  )
                                : const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.psychology_rounded,
                                          color: Colors.white, size: 22),
                                      SizedBox(width: 12),
                                      Text(
                                        'Verify with AI',
                                        style: TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                        const SizedBox(height: 40),

                        // Verification Result Section
                        if (_hasSearched) ...[
                          _buildVerificationResult(),
                          const SizedBox(height: 20),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVerificationResult() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _isVerified ? Colors.green.shade50 : Colors.red.shade50,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _isVerified ? Colors.green : Colors.red,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: (_isVerified ? Colors.green : Colors.red).withOpacity(0.2),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _isVerified ? Colors.green : Colors.red,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: (_isVerified ? Colors.green : Colors.red).withOpacity(0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(
                  _isVerified ? Icons.verified_rounded : Icons.cancel_rounded,
                  color: Colors.white,
                  size: 32,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isVerified ? 'VERIFIED BY AI' : 'NOT VERIFIED',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: _isVerified ? Colors.green.shade800 : Colors.red.shade800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _verificationMessage.isNotEmpty 
                          ? _verificationMessage 
                          : (_isVerified
                              ? 'AI verified your details in voter list PDF'
                              : 'AI could not find matching records in PDF'),
                      style: TextStyle(
                        fontSize: 13,
                        color: _isVerified ? Colors.green.shade700 : Colors.red.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Voter Details Section (only if verified)
          if (_isVerified && _foundVoter != null) ...[
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info_outline_rounded, 
                          color: Colors.green.shade800, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Voter Information',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.green.shade800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildInfoRow('Name', _foundVoter!.name, Icons.person),
                  const SizedBox(height: 12),
                  _buildInfoRow('Voter ID', _foundVoter!.voterId ?? 'N/A', Icons.badge),
                  const SizedBox(height: 12),
                  _buildInfoRow('House Number', _foundVoter!.houseNumber ?? 'N/A', Icons.home),
                  const SizedBox(height: 12),
                  _buildInfoRow('Guardian Name', _foundVoter!.guardianName ?? 'N/A', Icons.family_restroom),
                  if (_foundVoter!.relation != null) ...[
                    const SizedBox(height: 12),
                    _buildInfoRow('Relation', _foundVoter!.relation!, Icons.link),
                  ],
                  if (_foundVoter!.age != null) ...[
                    const SizedBox(height: 12),
                    _buildInfoRow('Age', _foundVoter!.age.toString(), Icons.calendar_today),
                  ],
                  if (_foundVoter!.gender != null) ...[
                    const SizedBox(height: 12),
                    _buildInfoRow('Gender', _foundVoter!.gender!, Icons.wc),
                  ],
                  if (_foundVoter!.constituencyName != null) ...[
                    const SizedBox(height: 12),
                    _buildInfoRow('Constituency', _foundVoter!.constituencyName!, Icons.location_city),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Download Certificate Button
            Container(
              height: 54,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.green.shade600,
                    Colors.green.shade400,
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.green.withOpacity(0.4),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ElevatedButton.icon(
                onPressed: _generatePDF,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.download_rounded, color: Colors.white, size: 24),
                label: const Text(
                  'Download Certificate',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, IconData icon) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: Colors.green.shade700),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1A1A1A),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildModernCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            color: color,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color.withOpacity(0.9),
          ),
        ),
      ],
    );
  }
}