import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:runanywhere/runanywhere.dart';

import '../services/model_service.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_app_bar.dart';
import '../widgets/model_loader_widget.dart';

class StructuredOutputView extends StatefulWidget {
  const StructuredOutputView({super.key});

  @override
  State<StructuredOutputView> createState() => _StructuredOutputViewState();
}

class _StructuredOutputViewState extends State<StructuredOutputView> {
  final TextEditingController _promptController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isLoading = false;
  String? _error;
  Map<String, dynamic>? _structuredData;
  String? _rawResponse;
  String _selectedExample = 'Pasta Recipe';
  String _selectedModelId = 'smollm2-360m-instruct-q8_0';

  final List<Map<String, String>> _examples = [
    {
      'name': 'Pasta Recipe',
      'prompt': 'Create a simple pasta recipe',
      'schema': '''{
                "type": "object",
                "properties": {
                  "name": { "type": "string" },
                  "ingredients": { "type": "array", "items": { "type": "string" } },
                  "steps": { "type": "array", "items": { "type": "string" } },
                  "cookingTime": { "type": "integer" }
                },
                "required": ["name", "ingredients", "steps", "cookingTime"]
              }''',
      'typeName': 'Recipe'
    },
    {
      'name': 'Quiz Question',
      'prompt': 'Create a math quiz about addition',
      'schema': '''{
  "type": "object",
  "properties": {
    "question": { "type": "string" },
    "options": { "type": "array", "items": { "type": "string" } },
    "correctAnswerIndex": { "type": "integer" }
  },
  "required": ["question", "options", "correctAnswerIndex"]
}''',
      'typeName': 'QuizQuestion'
    },
    {
      'name': 'Contact Form',
      'prompt': 'John Doe, email john@example.com, phone 0812345678',
      'schema': '''{
  "type": "object",
  "properties": {
    "fullName": { "type": "string" },
    "email": { "type": "string" },
    "phone": { "type": "string" },
    "country": { "type": "string" }
  },
  "required": ["fullName", "email"]
}''',
      'typeName': 'ContactForm'
    },
    {
      'name': 'Invoice Parser',
      'prompt': 'Invoice #1234 dated Jan 15, items: laptop \$999, mouse \$25',
      'schema': '''{
  "type": "object",
  "properties": {
    "invoiceNumber": { "type": "string" },
    "date": { "type": "string" },
    "items": {
      "type": "array",
      "items": {
        "type": "object",
        "properties": {
          "name": { "type": "string" },
          "price": { "type": "number" }
        }
      }
    },
    "total": { "type": "number" }
  },
  "required": ["invoiceNumber", "date", "items"]
}''',
      'typeName': 'Invoice'
    }
  ];

  @override
  void initState() {
    super.initState();
    _loadExample();
  }

  @override
  void dispose() {
    _promptController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _loadExample() {
    final example = _examples.firstWhere((e) => e['name'] == _selectedExample);
    setState(() {
      _promptController.text = example['prompt']!;
      _structuredData = null;
      _rawResponse = null;
      _error = null;
    });
  }

  Future<void> _generateStructuredOutput() async {
    if (_promptController.text.trim().isEmpty) return;

    setState(() {
      _isLoading = true;
      _error = null;
      _structuredData = null;
      _rawResponse = null;
    });

    try {
      // Check if LLM model is loaded
      if (!RunAnywhere.isModelLoaded) {
        throw Exception('LLM model not loaded. Please load the model first.');
      }

      final example =
          _examples.firstWhere((e) => e['name'] == _selectedExample);
      final schema = example['schema']!;
      final typeName = example['typeName']!;

      final result = await RunAnywhere.generate(
        _promptController.text,
        options: LLMGenerationOptions(
          structuredOutput: StructuredOutputConfig(
            typeName: typeName,
            schema: schema,
          ),
        ),
      );

      setState(() {
        _structuredData = result.structuredData;
        _rawResponse = result.text;
        _isLoading = false;
      });

      // Scroll to bottom to show results
      Future.delayed(const Duration(milliseconds: 100), () {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Widget _buildInfoSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.surfaceCard.withOpacity(0.8),
            AppColors.surfaceCard.withOpacity(0.4),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.accentCyan.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                color: AppColors.accentCyan.withOpacity(0.8),
                size: 28,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Apa itu Structured Output (JSON)?',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Structured Output adalah cara memaksa LLM untuk menghasilkan output dalam format JSON yang terstruktur sesuai schema yang kita tentukan, bukan teks bebas.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildComparisonSection(),
        ],
      ),
    ).animate().fadeIn(duration: 600.ms);
  }

  Widget _buildComparisonSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Perbandingan: Dengan vs Tanpa Structured Output',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: AppColors.accentCyan,
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 12),
        _buildComparisonCard(
          '📝 TANPA Structured Output',
          'Output bisa apa saja - tidak konsisten!\n\nHasil bisa berupa paragraf panjang dengan format yang berubah-ubah setiap request.',
          false,
        ),
        const SizedBox(height: 8),
        _buildComparisonCard(
          '✅ DENGAN Structured Output',
          'Output SELALU format JSON sesuai schema!\n\nData siap dipakai langsung di UI yang terstruktur.',
          true,
        ),
      ],
    );
  }

  Widget _buildComparisonCard(
      String title, String description, bool isPositive) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isPositive
            ? AppColors.accentGreen.withOpacity(0.1)
            : AppColors.accentPink.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isPositive
              ? AppColors.accentGreen.withOpacity(0.3)
              : AppColors.accentPink.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color:
                      isPositive ? AppColors.accentGreen : AppColors.accentPink,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildExampleSelector() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard.withOpacity(0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.textMuted.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pilih Contoh:',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppColors.accentCyan,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _examples.map((example) {
              final isSelected = example['name'] == _selectedExample;
              return ChoiceChip(
                label: Text(example['name']!),
                selected: isSelected,
                onSelected: (selected) {
                  if (selected) {
                    setState(() {
                      _selectedExample = example['name']!;
                      _loadExample();
                    });
                  }
                },
                backgroundColor: AppColors.surfaceCard,
                selectedColor: AppColors.accentCyan.withOpacity(0.2),
                labelStyle: TextStyle(
                  color:
                      isSelected ? AppColors.accentCyan : AppColors.textPrimary,
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSchemaDisplay() {
    final example = _examples.firstWhere((e) => e['name'] == _selectedExample);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard.withOpacity(0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.textMuted.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.code_rounded,
                color: AppColors.accentCyan.withOpacity(0.8),
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Schema JSON:',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: AppColors.accentCyan,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const Spacer(),
              IconButton(
                icon: Icon(
                  Icons.copy_rounded,
                  color: AppColors.accentCyan.withOpacity(0.8),
                  size: 16,
                ),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: example['schema']!));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Schema copied to clipboard'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              example['schema']!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontFamily: 'monospace',
                    fontSize: 12,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultsSection() {
    if (_isLoading) {
      return Container(
        padding: const EdgeInsets.all(32),
        child: const Center(
          child: CircularProgressIndicator(
            color: AppColors.accentCyan,
          ),
        ),
      );
    }

    if (_error != null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.accentPink.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.accentPink.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  color: AppColors.accentPink,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'Error:',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: AppColors.accentPink,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _error!,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      );
    }

    if (_structuredData != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStructuredDataCard(),
          if (_rawResponse != null) ...[
            const SizedBox(height: 16),
            _buildRawResponseCard(),
          ],
        ],
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildStructuredDataCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.accentGreen.withOpacity(0.1),
            AppColors.accentGreen.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.accentGreen.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.check_circle_outline_rounded,
                color: AppColors.accentGreen,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Structured Data (JSON):',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: AppColors.accentGreen,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const Spacer(),
              IconButton(
                icon: Icon(
                  Icons.copy_rounded,
                  color: AppColors.accentGreen.withOpacity(0.8),
                  size: 16,
                ),
                onPressed: () {
                  Clipboard.setData(ClipboardData(
                      text: const JsonEncoder.withIndent('  ')
                          .convert(_structuredData!)));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('JSON copied to clipboard'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              const JsonEncoder.withIndent('  ').convert(_structuredData!),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontFamily: 'monospace',
                    fontSize: 12,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRawResponseCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard.withOpacity(0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.textMuted.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.text_fields_rounded,
                color: AppColors.accentCyan.withOpacity(0.8),
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Raw Response:',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: AppColors.accentCyan,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const Spacer(),
              IconButton(
                icon: Icon(
                  Icons.copy_rounded,
                  color: AppColors.accentCyan.withOpacity(0.8),
                  size: 16,
                ),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: _rawResponse!));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Raw response copied to clipboard'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              _rawResponse!,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPromptSection(ModelService modelService) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard.withOpacity(0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.textMuted.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.model_training_rounded,
                color: AppColors.accentCyan.withOpacity(0.8),
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Pilih Model LLM:',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: AppColors.accentCyan,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.textMuted.withOpacity(0.2),
              ),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedModelId,
                isExpanded: true,
                dropdownColor: AppColors.surfaceCard,
                icon: Icon(
                  Icons.arrow_drop_down_rounded,
                  color: AppColors.accentCyan,
                ),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textPrimary,
                    ),
                items: ModelService.structuredOutputModels.map((model) {
                  final isSelected = model.id == _selectedModelId;
                  final isLoaded = modelService.isLLMLoaded &&
                      RunAnywhere.currentModelId == model.id;
                  return DropdownMenuItem<String>(
                    value: model.id,
                    child: Row(
                      children: [
                        if (isLoaded)
                          Container(
                            padding: const EdgeInsets.all(4),
                            margin: const EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              color: AppColors.accentGreen.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Icon(
                              Icons.check_rounded,
                              size: 12,
                              color: AppColors.accentGreen,
                            ),
                          ),
                        Expanded(
                          child: Text(
                            model.name,
                            style: TextStyle(
                              color: isSelected
                                  ? AppColors.accentCyan
                                  : AppColors.textPrimary,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                        Text(
                          '~${(model.memoryRequirement / 1000000000).toStringAsFixed(1)}GB',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppColors.textMuted,
                                  ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedModelId = value;
                    });
                    modelService.setCurrentLLMModel(value);
                  }
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Builder(
                  builder: (context) {
                    final isCurrentModelLoaded = modelService.isLLMLoaded &&
                        RunAnywhere.currentModelId == _selectedModelId;
                    final isLoading = modelService.isLLMLoading ||
                        modelService.isLLMDownloading;

                    return OutlinedButton.icon(
                      onPressed: isLoading || isCurrentModelLoaded
                          ? null
                          : () => modelService
                              .downloadAndLoadLLMById(_selectedModelId),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            vertical: 16, horizontal: 20),
                        side: BorderSide(
                          color: isCurrentModelLoaded
                              ? AppColors.accentGreen.withOpacity(0.5)
                              : AppColors.accentCyan.withOpacity(0.5),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: isLoading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.accentCyan,
                              ),
                            )
                          : Icon(
                              isCurrentModelLoaded
                                  ? Icons.check_circle_rounded
                                  : Icons.download_rounded,
                              size: 20,
                              color: isCurrentModelLoaded
                                  ? AppColors.accentGreen
                                  : AppColors.accentCyan,
                            ),
                      label: Text(
                        isLoading
                            ? 'Loading...'
                            : isCurrentModelLoaded
                                ? 'Loaded'
                                : 'Load Model',
                        style: TextStyle(
                          color: isCurrentModelLoaded
                              ? AppColors.accentGreen
                              : isLoading
                                  ? AppColors.textMuted
                                  : AppColors.accentCyan,
                        ),
                      ),
                    );
                  },
                ),
              )
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'Prompt:',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppColors.accentCyan,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _promptController,
            maxLines: 3,
            style: Theme.of(context).textTheme.bodyMedium,
            decoration: InputDecoration(
              hintText: 'Masukkan prompt...',
              hintStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textMuted,
                  ),
              filled: true,
              fillColor: AppColors.surfaceCard,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.all(16),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _generateStructuredOutput,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accentCyan,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Generate Structured Output',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.primaryDark,
              Color(0xFF0F1629),
              AppColors.primaryMid,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const CustomAppBar(
                title: 'Structured Output (JSON)',
                subtitle: 'Memaksa LLM menghasilkan JSON terstruktur',
              ),
              Expanded(
                child: Consumer<ModelService>(
                  builder: (context, modelService, child) {
                    if (!modelService.isLLMLoaded) {
                      return ModelLoaderWidget(
                        title: 'LLM Model Required',
                        subtitle:
                            'Download and load the language model to generate structured output',
                        icon: Icons.data_object_rounded,
                        accentColor: AppColors.accentCyan,
                        isDownloading: modelService.isLLMDownloading,
                        isLoading: modelService.isLLMLoading,
                        progress: modelService.llmDownloadProgress,
                        onLoad: () => modelService.downloadAndLoadLLM(),
                      );
                    }

                    return SingleChildScrollView(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildInfoSection(),
                          const SizedBox(height: 24),
                          _buildExampleSelector(),
                          const SizedBox(height: 16),
                          _buildSchemaDisplay(),
                          const SizedBox(height: 24),
                          _buildPromptSection(modelService),
                          const SizedBox(height: 24),
                          _buildResultsSection(),
                          const SizedBox(height: 40),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
