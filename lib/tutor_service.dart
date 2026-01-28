import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

class TutorService {
  final String _apiKey = 'your_actual_key_here';
  final String _url = 'https://api.groq.com/openai/v1/chat/completions';

  // Requirements & starting instructions for each medium
  final Map<String, Map<String, dynamic>> mediaData = {
    'Sketching': {
      'items': ['HB, 2B, 4B Pencils', 'Eraser', 'Blending Stump'],
      'start': 'Begin by lightly sketching the basic geometric shapes of the subject.'
    },
    'Pastel': {
      'items': ['Soft Pastels', 'Toned Paper', 'Fixative Spray'],
      'start': 'Block in the broadest areas of color first, avoiding fine details.'
    },
    'Watercolor': {
      'items': ['Watercolor Set', 'Round Brushes', '300gsm Paper'],
      'start': 'Tape down your paper and start with a very light "wash" for the background.'
    },
  };

  Future<Map<String, dynamic>> getFeedback({
    required Uint8List goal,
    required Uint8List paper,
    required String medium,
    String? userQuestion,
  }) async {
    final response = await http.post(
      Uri.parse(_url),
      headers: {'Authorization': 'Bearer $_apiKey', 'Content-Type': 'application/json'},
      body: jsonEncode({
        "model": "meta-llama/llama-4-scout-17b-16e-instruct",
        "messages": [{
          "role": "user",
          "content": [
            {
              "type": "text",
              "text": "You are a professional $medium tutor. Analyze the goal (Image 1) and the student's paper (Image 2). "
                  "If a userQuestion is provided: '$userQuestion', answer it first. "
                  "Otherwise, provide a review, a 1-5 star rating, 3 potential problems/solutions, and the next instruction. "
                  "Return ONLY JSON: {'review': '...', 'rating': 4, 'problems': [{'issue': '...', 'solution': '...'}], 'next_instruction': '...'}"
            },
            {"type": "image_url", "image_url": {"url": "data:image/jpeg;base64,${base64Encode(goal)}"}},
            {"type": "image_url", "image_url": {"url": "data:image/jpeg;base64,${base64Encode(paper)}"}}
          ]
        }],
        "response_format": {"type": "json_object"}
      }),
    );
    return jsonDecode(jsonDecode(response.body)['choices'][0]['message']['content']);
  }
}