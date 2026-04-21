import 'dart:convert';
import 'dart:io';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'config_service.dart';
import 'logger_service.dart';

class AIService {
  /// ✅ Standardized extraction method for both products and medicines
  Future<Map<String, dynamic>> extractStructuredData({
    required String imagePath,
    String? rawText,
    String? barcode,
  }) async {
    LoggerService.start('AI_PROCESS', 'Initializing Gemini Vision Engine');

    final apiKey = ConfigService.geminiApiKey;
    
    // Check if the key is effectively empty or still the placeholder
    if (apiKey.isEmpty) {
      LoggerService.error('AI_PROCESS', 'Gemini API Key is empty!');
      return _emptyResult();
    }

    try {
      final model = GenerativeModel(
        model: 'gemini-1.5-flash',
        apiKey: apiKey,
        generationConfig: GenerationConfig(
          responseMimeType: 'application/json',
        ),
        systemInstruction: Content.system("""
### ROLE
You are an intelligent Pharmaceutical and Product Label Data Extraction Engine.

### TASK
Analyze the image and extract structured information.

### EXTRACTION APPROACH
Extract only what is clearly visible. If a field is not visible, return "".

### STRUCTURE
1. PRIMARY FIELDS: brand, manufacturer, mrp, batch, expiry, name.
2. DYNAMIC FIELDS (extraData): All other info like quantity, ingredients, category, mfg_date.

### OUTPUT FORMAT (STRICT JSON)
{
  "brand": "",
  "name": "",
  "manufacturer": "",
  "mrp": "",
  "batch": "",
  "expiry": "YYYY-MM-DD",
  "extraData": {}
}
"""),
      );

      final imageBytes = await File(imagePath).readAsBytes();
      
      final prompt = [
        Content.multi([
          TextPart("Extract data. OCR Hint: ${rawText ?? ''}. Barcode Hint: ${barcode ?? ''}"),
          DataPart('image/jpeg', imageBytes),
        ])
      ];

      final response = await model.generateContent(prompt);
      
      if (response.text != null) {
        LoggerService.success('AI_PROCESS', 'Gemini response received');
        print("[AI_DEBUG] Raw Response: ${response.text}");
        
        String cleanJson = response.text!.replaceAll("```json", "").replaceAll("```", "").trim();
        final Map<String, dynamic> result = jsonDecode(cleanJson);
        
        return {
          "brand": result['brand'] ?? "",
          "name": result['name'] ?? "",
          "manufacturer": result['manufacturer'] ?? "",
          "mrp": result['mrp'] ?? "",
          "batch": result['batch'] ?? "",
          "expiry": result['expiry'] ?? "",
          "extraData": jsonEncode(result['extraData'] ?? {}),
        };
      }
    } catch (e) {
      LoggerService.error('AI_PROCESS', 'Gemini Error: $e');
      print("[AI_DEBUG] Exception Details: $e");
    }
    
    return _emptyResult();
  }

  Map<String, dynamic> _emptyResult() {
    return {
      "brand": "",
      "name": "",
      "manufacturer": "",
      "mrp": "",
      "batch": "",
      "expiry": "",
      "extraData": "{}",
    };
  }

  /// Helper to get stats for the UI
  Map<String, dynamic> getExtractionStats(Map<String, dynamic> data) {
    int count = 0;
    if (data['brand'].toString().isNotEmpty) count++;
    if (data['name'].toString().isNotEmpty) count++;
    if (data['mrp'].toString().isNotEmpty) count++;
    if (data['batch'].toString().isNotEmpty) count++;
    if (data['expiry'].toString().isNotEmpty) count++;
    
    return {
      "method": "Gemini AI",
      "fields_found": count,
      "has_extra": data['extraData'] != "{}",
    };
  }
}
